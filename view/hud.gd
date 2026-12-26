class_name Hud extends Ui
## Everything on screen during a match.
var game: MatchView
var numbers: Array[Dictionary] = []
var feed: Array[Dictionary] = []
var chat_lines: Array[Dictionary] = []
var news: Array[Dictionary] = []      # what the whole city should hear, one after another; the first is showing
var quick: Dictionary = {}            # a short word to the player, shown at once above the abilities
var pings: Array[Dictionary] = []
var show_board := false
var shop_open := false
var shop_tab := 0
var menu_open := false
var result := -1
var curtain := 0.0             # when the final board may cover the view (engine seconds)
var hover_slot := -1
var map_tex: ImageTexture
var map_rect := Rect2()
var portraits: Dictionary = {}
var clock := 0.0
var over: Overlay
var fog_shade: ImageTexture

var hints := Hints.new()

signal leave

func _ready() -> void:
	hints.game = game
	var m := game.world.map
	var img := Image.create_empty(GameMap.W, GameMap.H, false, Image.FORMAT_RGB8)
	for y in GameMap.H:
		for x in GameMap.W:
			var i := y * GameMap.W + x
			var c := Color(0.36, 0.18, 0.12) if y < 95 else Color(0.09, 0.30, 0.44)      # roofs, and the bay
			if m.walk[i]: c = Color(0.36, 0.33, 0.31)
			if m.road[i]: c = Color(0.58, 0.54, 0.48)
			if m.water[i]: c = Color(0.12, 0.38, 0.50)
			if m.reeds[i]: c = Color(0.72, 0.74, 0.76)
			img.set_pixel(x, y, c)
	map_tex = ImageTexture.create_from_image(img)
	over = Overlay.new()
	over.hud = self
	over.show_behind_parent = true
	add_child(over)

## Called every frame, for what is tied to moving heroes. MatchView asks for the panels about 30 times a second.
func refresh() -> void:
	over.queue_redraw()

## The hidden part of the minimap, rebuilt whenever sight is worked out again.
func shade(seen: PackedFloat32Array) -> void:
	var b := PackedByteArray()
	b.resize(seen.size() * 2)
	for i in seen.size():
		if seen[i] < 0.5:
			b[i * 2 + 1] = 133
	var img := Image.create_from_data(MatchView.FW, MatchView.FH, false, Image.FORMAT_LA8, b)
	if fog_shade == null:
		fog_shade = ImageTexture.create_from_image(img)
	else:
		fog_shade.update(img)

func modal() -> bool:
	return menu_open or shop_open

var talking := false            # the list of what one can ask of the team is open

func toggle_shop() -> void:
	shop_open = not shop_open

func escape() -> void:
	if talking:
		talking = false
	elif shop_open:
		shop_open = false
	elif result < 0:
		menu_open = not menu_open
		game.paused = menu_open

## What has hurt the player lately: [when, hero key or "", kind of unit, ability slot or -1, how much]. Read once they have fallen.
const LATELY := 12.0
var hurts: Array = []
var fell := {}

func _hurt(e: Dictionary) -> void:
	var from: Unit = e.u
	hurts.append([game.world.t, from.key if from and from.kind == Unit.Kind.HERO else "", from.kind if from else -1, e.slot, float(e.amount)])
	while hurts[0][0] < game.world.t - LATELY:
		hurts.pop_front()

## Puts the blows together by who and with what, the heaviest first.
func _sum_up(by: Unit) -> void:
	var sums := {}
	var all := 0.0
	var first: float = game.world.t
	for h: Array in hurts:
		if h[0] < game.world.t - LATELY:
			continue
		var k := [h[1], h[2] if h[1] == "" else 0, h[3]]
		sums[k] = sums.get(k, 0.0) + h[4]
		all += h[4]
		first = minf(first, h[0])
	var list: Array = sums.keys()
	list.sort_custom(func(a: Array, b: Array) -> bool: return sums[a] > sums[b])
	fell = {"by": by.key if by and by.kind == Unit.Kind.HERO else "", "name": by.name if by and by.kind == Unit.Kind.HERO else ("An oven" if by and by.kind == Unit.Kind.TOWER else "The city"),
		"all": all, "time": game.world.t - first, "wait": maxf(1.0, game.me.respawn_at - game.world.t), "list": list.slice(0, 4).map(func(k: Array) -> Array: return [k[0], k[1], k[2], sums[k]])}
	hurts.clear()

## While the player waits to come back: who it was, with what, and how long it takes. One strip, so that the fight can still be watched.
func _fallen() -> void:
	var r := Rect2(size.x * 0.5 - 300, 122, 600, 92)
	panels.append(r)
	slab(r, Color(0.05, 0.08, 0.17, 0.93), Color(0.62, 0.26, 0.24), 1.5, 12.0)
	var left := maxf(0.0, game.me.respawn_at - game.world.t)
	var o := Vector2(r.end.x - 48, r.get_center().y)
	draw_arc(o, 31.0, 0.0, TAU, 48, Color(0.16, 0.21, 0.38), 5.0, true)
	draw_arc(o, 31.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - clampf(left / fell.get("wait", 1.0), 0.0, 1.0)), 48, Color(0.45, 0.90, 0.52), 5.0, true)
	txt(o + Vector2(0, 9), str(ceili(left)), 25, PAPER, 1, serif, 0)
	button(Rect2(r.end.x - 176, r.position.y + 29, 82, 34), "Shop (P)", toggle_shop, false, 14)
	if fell.is_empty():
		return
	var x := r.position.x + 48
	if fell.by != "":
		round_face(Vector2(x, r.get_center().y), 31.0, portraits.get(fell.by), Heroes.DB[fell.by].color.darkened(0.45), Game.foe(Color(0.95, 0.28, 0.24)))
		x += 44.0
	else:
		x -= 28.0
	txt(Vector2(x, r.position.y + 27), "Felled by", 12, SOFT_, 0, null, 0)
	txt_fit(Vector2(x, r.position.y + 51), fell.name, 132.0, 19, PAPER, serif)
	txt(Vector2(x, r.position.y + 73), "%d in %d s" % [int(fell.all), maxi(1, ceili(fell.time))], 13, Color(1.0, 0.62, 0.52), 0, null, 0)
	x = r.position.x + 230
	for h: Array in fell.list:
		var box := Rect2(x, r.position.y + 13, 42, 42)
		var what := "Blows"
		if h[0] == "" or h[2] == 6:
			what = "Brick" if h[2] == 6 else {Unit.Kind.TOWER: "Oven", Unit.Kind.CORE: "Oven", Unit.Kind.MINION: "Hands", Unit.Kind.MONSTER: "Animal"}.get(h[1], "Street")
			slab(box, Color(0.20, 0.13, 0.16), Color(0.55, 0.36, 0.32), 1.0, 7.0)
			txt(box.get_center() + Vector2(0, 4), what, 11, PAPER, 1, null, 0)
		else:
			if h[2] >= 0:
				ability_icon(box, h[0], h[2], Color.WHITE)
				what = Heroes.DB[h[0]].abilities[h[2]].name if h[2] < 4 else "Slipper"
			else:
				slab(box, Color(0.20, 0.13, 0.16), Color(0.55, 0.36, 0.32), 1.0, 7.0)
				sign_(box.grow(-8), "ad")
			if h[0] != fell.by:                                  # somebody helped
				round_face(box.end - Vector2(4, 4), 9.0, portraits.get(h[0]), Heroes.DB[h[0]].color.darkened(0.45), Game.foe(Color(0.95, 0.28, 0.24)))
		txt(Vector2(box.get_center().x, r.position.y + 76), str(int(h[3])), 13, Color(1.0, 0.82, 0.45), 1, null, 0)
		if box.has_point(get_local_mouse_position()):
			var who: String = Heroes.DB[h[0]].name + ": " if h[0] != "" else ""
			tip = {"title": who + what, "body": "%d of the %d damage you took in your last %d seconds." % [int(h[3]), int(fell.all), maxi(1, ceili(fell.time))], "pos": Vector2(box.get_center().x, r.end.y - 14)}
		x += 47.0

func number(e: Dictionary) -> void:
	var me := game.me
	if me != null and e.get("v") == me and e.has("type"):
		_hurt(e)
	if e.has("gold"):
		numbers.append({"gold": true, "pos": e.pos, "s": "+%d" % e.amount, "c": Color(1.0, 0.90, 0.30), "t": 0.0, "z": 16, "dx": 0.0})
		return
	if e.has("heal"):
		if e.v == me or e.u == me:
			numbers.append({"v": e.v, "pos": e.v.pos, "s": "+%d" % e.amount, "c": Color(0.5, 1.0, 0.55), "t": 0.0, "z": 15, "dx": randf_range(-14, 14)})
		return
	if me != null and e.v != me and e.u != me:
		return
	if e.amount < 1.0 or (me == null and e.v.kind != Unit.Kind.HERO):
		return
	for n in numbers:
		if n.get("v") == e.v and n.get("type") == e.type and n.t < 0.35 and not e.crit:
			n.sum += e.amount
			n.s = "%d" % n.sum
			n.z = maxi(n.z, 17 if n.sum > 90 else 14)
			n.t = minf(n.t, 0.12)
			return
	var c := Color(1.0, 0.72, 0.42) if e.type == "phys" else Color(0.72, 0.68, 1.0)
	if e.v == me:
		c = Color(1.0, 0.35, 0.30)
	numbers.append({"v": e.v, "type": e.type, "sum": e.amount, "pos": e.v.pos, "s": "%d%s" % [e.amount, "!" if e.crit else ""], "c": c, "t": 0.0, "z": 21 if e.crit else (17 if e.amount > 90 else 14), "dx": randf_range(-30, -8) if e.type == "phys" else randf_range(8, 30)})
	if numbers.size() > 60:
		numbers.pop_front()

func feed_kill(e: Dictionary) -> void:
	feed.append({"u": e.u, "by": e.by, "v": e.v, "n": e.assists.size(), "t": 0.0})
	if feed.size() > 6:
		feed.pop_front()
	if e.v == game.me:
		_sum_up(e.u if e.u else e.by)
		announce("You have fallen", Color(1, 0.45, 0.4))
	elif e.u == game.me:
		announce("You took down %s" % e.v.name, Color(0.6, 1.0, 0.65), 1.8)

func announce(s: String, c := Color.WHITE, dur := 2.6) -> void:
	news.append({"s": s, "c": c, "t": 0.0, "dur": dur, "since": game.world.t})
	if news.size() > 4:
		news.remove_at(1)

func note(s: String, c := Color.WHITE, dur := 1.0) -> void:
	quick = {"s": s, "c": c, "t": 0.0, "dur": dur}

## Moves the news on: what is showing makes room sooner when more is waiting, and nothing stale is read out.
func _pass_news(dt: float) -> void:
	if not quick.is_empty() and tip.is_empty():             # a tip that is being read comes first
		quick.t += dt
		if quick.t > quick.dur:
			quick = {}
	if news.is_empty() or game.intro > 0.0:
		return
	news[0].t += dt
	if news[0].t > (news[0].dur if news.size() == 1 else minf(news[0].dur, 1.8)):
		news.pop_front()
		while not news.is_empty() and game.world.t - news[0].since > 8.0:
			news.pop_front()

func _news() -> void:
	var x := (size.x + 76.0 + SHOP_W if shop_open and game.me else size.x) * 0.5
	if not news.is_empty() and game.intro <= 0.0:
		var n := news[0]
		var a := clampf(minf(n.t * 6.0, (n.dur - n.t) * 3.0), 0, 1)
		var wide := serif.get_string_size(n.s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x * 0.5 + 60.0
		var dark := Color(0.05, 0.04, 0.07, 0.55 * a)
		var none := Color(dark, 0.0)
		for s: float in [-1.0, 1.0]:                       # a strip that fades out to both sides
			draw_polygon(PackedVector2Array([Vector2(x, 80), Vector2(x + s * wide, 80), Vector2(x + s * wide, 114), Vector2(x, 114)]), PackedColorArray([dark, none, none, dark]))
		var big := 24
		while big > 14 and serif.get_string_size(n.s, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 2.0 * (size.x - x) - 20.0:
			big -= 1
		txt(Vector2(x, 105), n.s, big, Color(n.c, a), 1, serif, 6)
	if not quick.is_empty():
		txt(Vector2(x, size.y - (222 if game.me == null or game.me.picks <= 0 or shop_open else 300)), quick.s, 18, Color(quick.c, clampf((quick.dur - quick.t) * 5.0, 0, 1)), 1, font, 5)

func chat(u: Unit, s: String) -> void:
	chat_lines.append({"name": u.name if u else "", "s": s, "t": 0.0, "me": u == game.me})
	if chat_lines.size() > 6:
		chat_lines.pop_front()

func ping(p: Vector2) -> void:
	pings.append({"pos": p, "t": 0.0})

var flash := 0.0            # the photographer's
var scores := false         # at the end: the board instead of the paper

func show_result(won: bool) -> void:
	result = 1 if won else 0
	curtain = Time.get_ticks_msec() * 0.001 + 5.0

func minimap_point(p: Vector2) -> Vector2:
	if not map_rect.has_point(p):
		return Vector2.INF
	return (p - map_rect.position) / map_rect.size * Vector2(GameMap.W, GameMap.H)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var right: bool = e.button_index == MOUSE_BUTTON_RIGHT
		var mp := minimap_point(e.position)
		if mp != Vector2.INF and not menu_open and result < 0:
			if right and game.me:
				game.world.cmd_move(game.me, mp)
			elif not right:
				if e.alt_pressed and game.me:
					game.rally(mp)
				else:
					game.locked = false
					game.focus = mp
			get_viewport().set_input_as_handled()
			return
		if click_at(e.position, right):
			get_viewport().set_input_as_handled()
		elif e.alt_pressed and not right and game.me:
			game.rally(game.ground_at(e.position))
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mp := minimap_point(e.position)
		if mp != Vector2.INF:
			game.focus = mp

func _process(dt: float) -> void:
	clock += dt
	flash = maxf(flash - dt * 2.5, 0.0)
	for l: Array in [numbers, feed, chat_lines, pings]:
		for n: Dictionary in l:
			n.t += dt
	numbers = numbers.filter(func(n: Dictionary) -> bool: return n.t < 0.95)
	feed = feed.filter(func(n: Dictionary) -> bool: return n.t < 7.0)
	chat_lines = chat_lines.filter(func(n: Dictionary) -> bool: return n.t < 9.0)
	pings = pings.filter(func(n: Dictionary) -> bool: return n.t < 3.0)
	if not show_board:                    # a tip waits while the scores are open
		hints.tick(dt)
	_pass_news(dt)

# ---------------------------------------------------------------- drawing

## How large the panels at the edges are drawn, chosen in the settings.
func scale_of() -> float:
	return SettingsPage.panel_size(game.settings) / 100.0

func _draw() -> void:
	if game == null or game.cam == null:
		return
	begin()
	hover_slot = -1
	var t0 := Time.get_ticks_usec()
	if result >= 0 and Time.get_ticks_msec() * 0.001 >= curtain and not scores and not show_board and not menu_open:
		_paper()
		return
	shrink(scale_of())                       # what is always there; pages one opens to read keep their size
	_top()
	_feed()
	if game.me:
		_team()
		_dock()
		if game.me.recall_end > 0.0:
			var f := 1.0 - (game.me.recall_end - game.world.t) / World.RECALL_TIME
			var r := Rect2(page.x * 0.5 - 130, page.y - (190.0 if game.me.picks <= 0 else 166.0 + 150.0 / unit), 260, 12)
			bar(r, f, Color(0.95, 0.80, 0.45))
			txt(r.position + Vector2(130, -6), "Going home", 14, PAPER, 1)
	_minimap()
	unshrink()
	map_rect = Rect2(map_rect.position * scale_of(), map_rect.size * scale_of())
	if game.me:
		if game.me.picks > 0 and result < 0 and not shop_open:
			_choice(game.me)
		if game.world.yard and not modal():
			_yard(game.world.yard)
	else:
		txt(Vector2(size.x * 0.5, size.y - 20), "Watching bots   -   speed x%s   (+ and - to change, arrow keys to look around, Tab for scores)" % str(game.speed), 15, PAPER, 1)
	_chat()
	if result < 0 or Time.get_ticks_msec() * 0.001 < curtain:      # the final board has its own headline there
		_news()
	if game.me and not game.me.alive and result < 0 and not modal() and not show_board:
		_fallen()
	if result >= 0 and Time.get_ticks_msec() * 0.001 < curtain and not show_board:
		txt(Vector2(size.x * 0.5, size.y * 0.26), _verdict(), 76, _verdict_hue(), 1, serif, 14)
		txt(Vector2(size.x * 0.5, size.y * 0.26 + 38), "%s's Great Oven has gone cold" % Game.TEAM[1 - game.world.winner], 20, PAPER, 1, serif, 6)
	elif show_board or result >= 0:
		_board()
	if hints.now != "" and not modal() and result < 0 and not show_board:
		_hint()
	if game.intro > 0.0:
		_tonight()
	if shop_open and game.me:
		_shop()
	if menu_open:
		_menu()
	draw_tip()
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.92, flash * flash * 0.85))
	game.lap["hud"] = Time.get_ticks_usec() - t0
	game.cost["hud"] = lerpf(game.cost.get("hud", 0.0), Time.get_ticks_usec() - t0, 0.05)

## Who plays whom tonight, while the camera comes down: one row for each place in the team. A click or a key puts it away.

func _tonight() -> void:
	var p := 1.0 - game.intro
	var a := clampf(minf(p * 7.0, (1.0 - p) * 7.0), 0.0, 1.0)
	var c := Vector2(size.x * 0.5, 128)
	var wide := 940.0
	skin("panel", Rect2(c.x - wide * 0.5, c.y, wide, 570), Color(1, 1, 1, a))
	txt(c + Vector2(0, 46), "Tonight", 34, Color(1.0, 0.78, 0.40, a), 1, serif, 7)
	for t in 2:
		txt(c + Vector2(-250 if t == 0 else 250, 46), Game.TEAM[t], 26, Color(Game.TEAM_COLOR[t].lightened(0.15), a), 1, serif, 6)
	for i in 5:
		var role: String = Heroes.ROLES[i]
		var late := clampf((p * 7.0 - 0.25 * i) * 1.4, 0.0, 1.0)            # they come in one row after another
		var slide := 90.0 * pow(1.0 - late, 3.0)
		var y := c.y + 78 + i * 96.0
		txt(Vector2(c.x, y + 48), role.capitalize(), 14, Color(BRASS.lightened(0.25), a * late), 1)
		for u in game.world.heroes:
			if u.role != role or u.team > 1:
				continue
			var s := -1.0 if u.team == 0 else 1.0
			var r := Rect2(c.x + s * (wide * 0.5 - 64 + slide) - 42, y, 84, 84)
			var shade := Color(1, 1, 1, a * late)
			round_face(r.get_center(), 42, portraits.get(u.key), Color(Heroes.DB[u.key].color.darkened(0.45), shade.a), Color(1.0, 0.85, 0.5, shade.a) if u == game.me else Color(Game.TEAM_COLOR[u.team], 0.9 * shade.a), shade)
			var x := c.x + s * (wide * 0.5 - 122 + slide)
			_beside(Vector2(x, y + 38), u.name, 21, Color(PAPER if u != game.me else Color(1.0, 0.88, 0.55), shade.a), s, serif)
			_beside(Vector2(x, y + 60), Heroes.DB[u.key].title + ("  -  you" if u == game.me else ""), 13, Color(0.80, 0.76, 0.72, shade.a), s, font)

## Text that starts (left half) or ends (right half) at a point.
func _beside(p: Vector2, s: String, size_: int, c: Color, side: float, f: Font) -> void:
	if side > 0.0:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	txt(p, s, size_, c, 0, f)

func _hue(u: Unit) -> Color:
	if u.team == 2:
		return Color(0.95, 0.70, 0.30)
	if u == game.me:
		return Game.you(Color(0.35, 0.90, 0.40))
	if game.me == null:
		return Game.TEAM_COLOR[u.team]
	return Game.friend(Color(0.32, 0.62, 1.0)) if u.team == game.my_team else Game.foe(Color(0.95, 0.28, 0.24))

func _top() -> void:
	var w := game.world
	var c := page.x * 0.5
	panels.append(Rect2(c - 210, 0, 420, 78))
	skin("top", Rect2(c - 210, -12, 420, 78))
	txt(Vector2(c - 72, 25), str(w.team_kills[0]), 29, Color.WHITE, 1, serif, 5)
	txt(Vector2(c + 72, 25), str(w.team_kills[1]), 29, Color.WHITE, 1, serif, 5)
	@warning_ignore("integer_division")
	txt(Vector2(c, 28), "%d:%02d" % [int(w.t) / 60, int(w.t) % 60], 19, PAPER, 1, serif, 0)
	for team in 2:
		var x := c - 192 if team == 0 else c + 192
		txt(Vector2(x, 14), ("%d oven out" if w.towers_down[1 - team] == 1 else "%d ovens out") % w.towers_down[1 - team], 11, PAPER, 0 if team == 0 else 2)
		var s := ""
		if w.siren_stacks[team] > 0: s += "%s x%d " % [TownWords.say(game.world.map.town, "song"), w.siren_stacks[team]]
		txt(Vector2(x, 28), s, 11, Color(0.75, 1.0, 0.86), 0 if team == 0 else 2)
		var runs := []                                     # what runs out: small cards under the panel, from the middle outwards
		if w.t < w.mountain_until[team]: runs.append([TownWords.say(game.world.map.town, "lava"), w.mountain_until[team] - w.t])
		if w.t < w.kitchens[team].until: runs.append(["Pizza", w.kitchens[team].until - w.t])
		if w.t < w.mad_until[team]: runs.append(["Quick hands", w.mad_until[team] - w.t])
		if w.t < w.fear_until[team]: runs.append(["Hands afraid", w.fear_until[team] - w.t])
		var out := 52.0
		for one: Array in runs:
			var left := "%d" % int(one[1])
			var wide := font.get_string_size(one[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 44.0          # as wide for 9 seconds as for 99
			var r := Rect2(c - out - wide if team == 0 else c + out, 37, wide, 20)
			var blink: bool = one[1] < 5.0 and fmod(clock, 0.6) < 0.3
			slab(r, Color(0.05, 0.08, 0.17, 0.90), Game.TEAM_COLOR[team].lerp(PAPER, 0.7 if blink else 0.0), 1.5, 6.0)
			txt(Vector2(r.position.x + 8, 51), one[0], 12, PAPER, 0, null, 0)
			txt(Vector2(r.end.x - 7, 51), left, 13, Color(1.0, 0.86, 0.45), 2, null, 0)
			out += wide + 4.0
	if game.me:
		skin("tip", Rect2(8, 6, 150, 44))
		txt(Vector2(20, 25), "%d / %d / %d" % [game.me.kills, game.me.deaths, game.me.assists], 18, PAPER, 0, serif)
		txt(Vector2(20, 42), "%d minions" % game.me.cs, 12, DIM)
	if game.settings.get("fps", true):
		var n := Engine.get_frames_per_second()
		txt(Vector2(146, 42) if game.me else Vector2(16, 24), "%d fps" % n, 12, Color(0.6, 1.0, 0.65) if n >= 58 else (Color(1.0, 0.85, 0.4) if n >= 40 else Color(1.0, 0.5, 0.42)), 2 if game.me else 0)

## Allies down the left edge: face, level, health and mana, and a small flame that lights when their ultimate is ready.
## Kept to a narrow strip so it hides as little of the ground as possible.
func _team() -> void:
	var w := game.world
	var y := 74.0
	for h in w.heroes:
		if h.team != game.my_team or h == game.me:
			continue
		var r := Rect2(12, y, 46, 46)
		panels.append(Rect2(7, y - 3, 60, 66))
		_face(r, h, not h.alive)
		if not h.alive:
			txt(r.get_center() + Vector2(0, 8), str(ceili(h.respawn_at - w.t)), 23, Color(1.0, 0.80, 0.70), 1, serif, 5)
		dot(r.end - Vector2(5, 7), 10.0, Color(0.03, 0.05, 0.11))
		dot(r.end - Vector2(5, 7), 8.6, Color(0.20, 0.27, 0.48))
		txt(r.end - Vector2(5, 3), str(h.level), 12, PAPER, 1, serif, 0)
		slab(Rect2(10, y + 49, 50, 14), Color(0.03, 0.06, 0.14, 0.9), Color.TRANSPARENT, 0.0, 4.0)
		bar(Rect2(12, y + 51, 46, 6), h.hp_frac() if h.alive else 0.0, Color(0.30, 0.78, 0.35) if h.hp_frac() > 0.35 else Color(0.95, 0.45, 0.25))
		bar(Rect2(12, y + 58, 46, 3), h.mana / maxf(1.0, h.max_mana) if h.alive else 0.0, Color(0.28, 0.48, 0.95))
		if h.rank(3) > 0:
			var wait := h.cd[3] - w.t
			var q := Vector2(58, y + 6)
			if wait <= 0.0 and h.alive:
				dot(q, 9.0 + sin(clock * 5.0) * 1.0, Color(1.0, 0.75, 0.3, 0.30))
				dot(q, 6.0, Color(0.05, 0.05, 0.08, 0.95))
				dot(q, 4.5, Color(1.0, 0.82, 0.42))
			elif wait > 0.0:
				dot(q, 9.0, Color(0.05, 0.05, 0.08, 0.9))
				txt(q + Vector2(0, 4), str(ceili(wait)), 10, DIM, 1, null, 0)
		y += 70.0

## Practice: who steps in, how strong, what the others may do, and what the last exchange was worth.
func _yard(y: Yard) -> void:
	var r := Rect2(12, 158, 232, 252)
	panels.append(r)
	slab(r, Color(0.05, 0.08, 0.17, 0.92), Color(0.24, 0.31, 0.52), 1.5, 10.0)
	var x := r.position.x + 10
	var all: Array = Heroes.DB.keys()
	var i := all.find(game.me.key)
	button(Rect2(x, r.position.y + 10, 30, 34), "<", game.swap.bind(all[posmod(i - 1, all.size())]), false, 18)
	button(Rect2(r.end.x - 40, r.position.y + 10, 30, 34), ">", game.swap.bind(all[(i + 1) % all.size()]), false, 18)
	txt(Vector2(r.get_center().x, r.position.y + 33), game.me.name, 17, PAPER, 1, serif, 0)
	txt(Vector2(x, r.position.y + 72), "Level", 13, DIM, 0, null, 0)
	for k in Yard.LEVELS.size():
		button(Rect2(x + 48 + k * 41, r.position.y + 54, 38, 27), str(Yard.LEVELS[k]), y.raise.bind(Yard.LEVELS[k]), y.level == Yard.LEVELS[k], 14)
	var rows := [["Abilities", "at once" if y.free else "as in a match", y.free, func() -> void: y.free = not y.free],
		["Rivals", "hit back" if y.fierce else "stand still", y.fierce, func() -> void: y.fierce = not y.fierce],
		["Kitchen hands", "marching" if y.hands else "at home", y.hands, func() -> void: y.march(not y.hands)]]
	for k in rows.size():
		var at := r.position.y + 90 + k * 32
		txt(Vector2(x, at + 19), rows[k][0], 13, DIM, 0, null, 0)
		button(Rect2(x + 98, at, 114, 27), rows[k][1], rows[k][3], rows[k][2], 13)
	var top := r.position.y + 192
	draw_line(Vector2(x, top), Vector2(r.end.x - 10, top), Color(0.24, 0.31, 0.52), 1.0)
	txt(Vector2(x, top + 20), "Last exchange", 12, DIM, 0, null, 0)
	var time := maxf(y.last - y.since, 0.0)
	if y.dealt > 0.0:
		txt(Vector2(x, top + 47), str(int(y.dealt)), 26, Color(1.0, 0.82, 0.45), 0, serif, 0)
		txt(Vector2(r.end.x - 10, top + 45), "in %.1f s,  %d a second" % [time, int(y.dealt / maxf(time, 1.0))], 13, PAPER, 2, null, 0)
	else:
		txt(Vector2(x, top + 45), "hit somebody", 13, SOFT_, 0, null, 0)

const SOFT_ := Color(0.76, 0.82, 0.95)

func _face(r: Rect2, u: Unit, gray := false) -> void:
	round_face(r.get_center(), r.size.x * 0.5, portraits.get(u.key), Heroes.DB[u.key].color.darkened(0.45), _hue(u), Color(0.66, 0.66, 0.72) if gray else Color.WHITE)

func _feed() -> void:
	var y := 58.0 if not shop_open else 122.0 / unit          # the news moves over beside the shop, to where this list begins
	for f in feed:
		var a := clampf(7.0 - f.t, 0, 1)
		var x := page.x - 190.0
		slab(Rect2(x, y, 180, 32), Color(0.05, 0.08, 0.17, snappedf(0.88 * a, 0.05)), Color(Color(0.42, 0.52, 0.80), snappedf(0.6 * a, 0.05)), 1.0, 10.0)
		if f.u:
			_face(Rect2(x + 4, y + 2, 28, 28), f.u)
		else:
			txt(Vector2(x + 6, y + 21), "Oven" if f.by and f.by.kind == Unit.Kind.TOWER else "The city", 13)
		txt(Vector2(x + 90, y + 21), "felled" + ("  +%d" % f.n if f.n > 0 else ""), 14, Color(BRASS, a), 1, serif)
		_face(Rect2(x + 148, y + 2, 28, 28), f.v, true)
		if spying:                                       # tools/look_text.gd: no text may lie on a face either
			_note(Rect2(x + 148, y + 2, 28, 28), "[face of %s]" % f.v.name)
		y += 36.0

func _chat() -> void:
	var y := size.y - 170.0
	if game.me and result < 0 and not modal():
		if talking:
			var n := TeamBrain.ORDERS.size()
			var r := Rect2(12, y - 12 - n * 32.0, 232, n * 32.0 + 12.0)
			panel(r, Color(0.04, 0.07, 0.17, 0.95))
			for i in n:
				button(Rect2(r.position + Vector2(7, 7 + i * 32), Vector2(218, 28)), "%d   %s" % [i + 1, TeamBrain.ORDERS[i]], game.ask.bind(i), false, 14)
			y = r.position.y - 12.0
		else:
			txt(Vector2(14, y + 24), "Enter: ask your team", 13, Color(PAPER, 0.75))
	for i in range(chat_lines.size() - 1, -1, -1):
		var l := chat_lines[i]
		var a := clampf(9.0 - l.t, 0, 1)
		txt(Vector2(14, y), l.name + ":", 14, Color(0.5, 1.0, 0.6, a) if l.me else Color(0.55, 0.78, 1.0, a))
		txt(Vector2(20 + font.get_string_size(l.name + ":", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, y), l.s, 14, Color(1, 1, 1, a))
		y -= 20.0

func _dock() -> void:
	var u := game.me
	var w := game.world
	var c := page.x * 0.5
	var whole := Rect2(c - 388, page.y - 136, 776, 136)
	panels.append(whole)
	if spying:
		frames.append(whole)
	skin("dock", Rect2(whole.position, Vector2(776, 150)))
	var r := Rect2(whole.position + Vector2(28, 19), Vector2(716, 118))
	var hc: Color = Heroes.DB[u.key].color
	# portrait on its plate, level, experience round the rim
	var pc := whole.position + Vector2(62, 60)
	var pr := Rect2(pc - Vector2(47, 47), Vector2(94, 94))
	panels.append(Rect2(pc - Vector2(64, 74), Vector2(128, 140)))
	round_face(pc, 47, portraits.get(u.key), hc.darkened(0.25), Color.TRANSPARENT, Color.WHITE if u.alive else Color(0.4, 0.4, 0.45))
	skin("medal", Rect2(pc - Vector2(66, 66), Vector2(132, 132)))
	var grown := u.xp / w.xp_needed(u.level) if u.level < World.MAX_LEVEL else 1.0
	draw_arc(pc, 45.5, PI * 0.5, PI * 0.5 + TAU * grown, 40, AQUA, 4.0, true)
	dot(pc + Vector2(44, 44), 18.5, Color(0.03, 0.05, 0.11))
	dot(pc + Vector2(44, 44), 16.5, Color(0.93, 0.26, 0.17))
	txt(pc + Vector2(44, 50.5), str(u.level), 18, Color.WHITE, 1, serif)
	# stats
	var st := [["ad", "%d" % roundi(u.ad)], ["armor", "%d" % roundi(u.armor)], ["aspd", "%.2f" % u.aspd_now], ["ap", "%d" % roundi(u.ap)], ["mr", "%d" % roundi(u.mr)], ["ms", "%d" % roundi(u.ms_now * 100)], ["crit", "%d%%" % roundi(u.crit * 100)], ["haste", "%d" % roundi(u.haste)], ["ls", "%d%%" % roundi(u.lifesteal * 100)]]
	for i in 9:
		@warning_ignore("integer_division")
		var q := r.position + Vector2(108 + (i / 3) * 49, 32 + (i % 3) * 27)
		var ok_: bool = i < 6 or not str(st[i][1]).begins_with("0")
		sign_(Rect2(q + Vector2(0, -12), Vector2(14, 14)), st[i][0], Color.TRANSPARENT if ok_ else Color(0.4, 0.46, 0.6))
		txt(q + Vector2(18, 0), st[i][1], 13, PAPER if ok_ else Color(0.45, 0.51, 0.66), 0, serif, 0)
	var over_stats := Rect2(r.position + Vector2(102, 14), Vector2(146, 90))
	if over_stats.has_point(mouse()):
		var many := ""
		for k: Array in [["Attack damage", "%d" % roundi(u.ad)], ["Ability power", "%d" % roundi(u.ap)], ["Armor", "%d  (%d%% less physical damage)" % [roundi(u.armor), roundi(100.0 - 10000.0 / (100.0 + u.armor))]], ["Magic resist", "%d  (%d%% less magic damage)" % [roundi(u.mr), roundi(100.0 - 10000.0 / (100.0 + u.mr))]],
			["Attacks per second", "%.2f" % u.aspd_now], ["Move speed", "%d" % roundi(u.ms_now * 100)], ["Critical chance", "%d%%" % roundi(u.crit * 100)], ["Ability haste", "%d" % roundi(u.haste)], ["Life steal", "%d%%" % roundi(u.lifesteal * 100)], ["Health per second", "%.1f" % u.hreg], ["Mana per second", "%.1f" % u.mreg]]:
			many += ("" if many == "" else "\n") + k[0] + ":  " + k[1]
		tip = {"title": u.name + ", level %d" % u.level, "body": many, "pos": Vector2(over_stats.get_center().x, whole.position.y)}
	# abilities
	var x := r.position.x + 262
	var names := ["Q", "W", "E", "R", "D", "F"]
	for i in 6:
		var s := 56.0 if i < 4 else 40.0
		var br := Rect2(x, r.position.y + 12 + (0 if i < 4 else 16), s, s)
		x += s + 7
		var a := u.ability(i)
		var learned := u.rank(i) > 0
		var left := u.cd[i] - w.t
		var ok := learned and left <= 0.0 and u.mana >= u.mana_cost(i)
		ability_icon(br, u.key, i, hc if i < 4 else Color(0.95, 0.85, 0.5), learned)
		if learned and u.mana < u.mana_cost(i):
			draw_rect(br, Color(0.1, 0.2, 0.6, 0.45))
		if left > 0.0 and learned:
			_sweep(br, left / u.cd_max[i])
			txt(br.get_center() + Vector2(0, 7), ("%d" % ceili(left)) if left > 1.0 else "%.1f" % left, 23 if i < 4 else 17, Color.WHITE, 1, serif, 6)
		edge(br, Color(1.7, 1.7, 1.7) if u.next_slot == i else (Color.WHITE if ok else Color(0.5, 0.55, 0.7)))   # white: pressed early, about to happen
		_cap(br.position + Vector2(-3, -4), names[i])
		if i < 4:
			for k in u.toppings[i].size():
				_small_topping(Rect2(br.end - Vector2(17 + k * 20, 18), Vector2(20, 20)), u.toppings[i][k])
			for k in (3 if i == 3 else 5):
				draw_rect(Rect2(br.position + Vector2(s * 0.5 + (k - (1.5 if i == 3 else 2.5)) * 11.0 + 1.0, s + 5), Vector2(9, 4)), BRASS if k < u.ranks[i] else Color(0.17, 0.23, 0.42))
			if u.can_rank(i):
				var up := Rect2(br.position + Vector2(s * 0.5 - 14, -54 - absf(sin(clock * 4.0)) * 3.0), Vector2(28, 26))
				panels.append(up)
				button(up, "+", _rank.bind(i), true, 20)
		if br.has_point(mouse()):
			hover_slot = i
			tip = {"title": a.name + ("  (rank %d)" % u.rank(i) if i < 4 else ""), "body": ability_text(u.key, i, u), "pos": Vector2(br.get_center().x, whole.position.y), "right": "%d mana   %.0fs" % [Heroes.val(a.mana, maxi(1, u.rank(i))), Heroes.val(a.cd, maxi(1, u.rank(i))) * 100.0 / (100.0 + (u.haste if i < 4 else 0.0))]}
	# bars
	var hb := Rect2(r.position + Vector2(262, 82), Vector2(338, 15))
	bar(hb, u.hp / maxf(u.max_hp, u.hp + u.shield), Color(0.30, 0.78, 0.35))
	if u.shield > 1.0:
		var tot := maxf(u.max_hp, u.hp + u.shield)
		draw_rect(Rect2(hb.position + Vector2(hb.size.x * u.hp / tot, 0), Vector2(hb.size.x * u.shield / tot, hb.size.y)), Color(0.9, 0.9, 0.95, 0.9))
	for k in range(1, int(u.max_hp / 200.0) + 1):      # a notch for every 200 health
		var nx := hb.position.x + hb.size.x * k * 200.0 / maxf(u.max_hp, u.hp + u.shield)
		if nx < hb.end.x - 2.0:
			draw_line(Vector2(nx, hb.position.y), Vector2(nx, hb.position.y + hb.size.y * 0.45), Color(0, 0, 0, 0.45), 1.0)
	skin("tube", hb.grow(2))
	txt(hb.get_center() + Vector2(0, 5), "%d / %d" % [u.hp, u.max_hp], 13, Color.WHITE, 1, serif, 4)
	if u.hp < u.max_hp and u.alive:
		txt(Vector2(hb.end.x - 5, hb.end.y - 3), "+%.1f" % u.hreg, 11, Color(0.80, 1.0, 0.80, 0.9), 2)
	var mb := Rect2(hb.position + Vector2(0, 19), Vector2(338, 11))
	bar(mb, u.mana / u.max_mana, Color(0.28, 0.48, 0.95))
	skin("tube", mb.grow(2))
	txt(mb.get_center() + Vector2(0, 4), "%d / %d" % [u.mana, u.max_mana], 11, Color.WHITE, 1, serif, 3)
	if u.mana < u.max_mana and u.alive:
		txt(Vector2(mb.end.x - 5, mb.end.y - 2), "+%.1f" % w.mana_back(u), 10, Color(0.80, 0.90, 1.0, 0.9), 2)
		if u.passive() == "solar" and w.mana_back(u) > u.mreg:
			txt(Vector2(mb.position.x + 6, mb.end.y - 2), "Sun x2" if w.t < w.sunset else "Lamp x3", 10, Color(1.0, 0.86, 0.40), 0)
	# items and gold
	for i in 6:
		@warning_ignore("integer_division")
		var ir := Rect2(r.position + Vector2(615 + (i % 3) * 42, 15 + (i / 3) * 41), Vector2(37, 37))
		if i < u.items.size():
			item_icon(ir, u.items[i])
			edge(ir)
			if ir.has_point(mouse()):
				tip = {"title": Items.DB[u.items[i]].name, "body": Items.describe(u.items[i]), "pos": Vector2(ir.get_center().x, whole.position.y)}
		else:
			skin("empty", ir.grow(1))
	var can := w.can_shop(u)
	button(Rect2(r.position + Vector2(613, 96), Vector2(124, 20)), "%d gold" % int(u.gold), toggle_shop, shop_open or (can and int(clock * 2) % 2 == 0 and u.gold > 900), 13)
	var pd: Dictionary = Heroes.DB[u.key].passive
	if pr.has_point(mouse()):
		tip = {"title": pd.name + "  (passive)", "body": pd.desc + "\n\nPractice: " + Heroes.DB[u.key].trick, "pos": Vector2(pr.get_center().x + 90, whole.position.y - 12)}
	if not shop_open:
		_next_up(Rect2(whole.position + Vector2(570, -37), Vector2(200, 34)), u)
		_basket(Rect2(whole.position + Vector2(570, -76), Vector2(200, 36)), u)
		_deal(u)
		if u.brick:
			_brick(Rect2(whole.position + Vector2(662, -115), Vector2(108, 36)))

func _small_topping(r: Rect2, id: String) -> void:
	draw_rect(r.grow(1.5), Color(0.03, 0.04, 0.09))
	topping_icon(r, id)

## Levels 4, 8 and 12: one of three toppings for an ability. The cards wait as long as they have to; keys 1 to 3 or a click.
var _choosing := 0.0
func _choice(u: Unit) -> void:
	var k := scale_of()                      # full size, for there is something to read; they stand on the dock, left of the basket
	var whole := Vector2(size.x * 0.5 + 182.0 * k - 640.0, size.y - 136.0 * k)
	var out := 1.0 - pow(1.0 - clampf((clock - _choosing) * 4.0, 0.0, 1.0), 3.0)
	for i in u.offered.size():
		var id: String = u.offered[i][0]
		var slot: int = u.offered[i][1]
		var t: Dictionary = Toppings.DB[id]
		var r := Rect2(whole + Vector2(i * 211.0, -150.0 + (1.0 - out) * 60.0), Vector2(205, 116))
		var over := r.has_point(mouse())
		if over:
			r.position.y -= 3.0
			tip = {"title": u.ability(slot).name + " with " + t.name, "body": ability_text(u.key, slot, u) + "\n\n" + t.name + ": " + t.desc, "pos": Vector2(r.get_center().x, r.position.y - 4), "color": (t.color as Color).lightened(0.3)}
		panels.append(r)
		button(r, "", game.pick_topping.bind(i))
		slab(r, Color(0.05, 0.08, 0.17, 0.97 * out) if not over else Color(0.09, 0.14, 0.27, 0.98), Color(t.color, out), 2.5 if over else 1.6, 8.0)
		var pic := Rect2(r.position + Vector2(10, 11), Vector2(46, 46))
		topping_icon(pic, id)
		edge(pic)
		txt_fit(r.position + Vector2(66, 27), t.name, 132, 16, PAPER, serif)
		var on := Rect2(r.position + Vector2(66, 34), Vector2(22, 22))
		ability_icon(on, u.key, slot, t.color)
		draw_rect(on, Color(0.03, 0.04, 0.09), false, 1.5)
		txt_fit(r.position + Vector2(94, 50), "on " + ["Q", "W", "E", "R"][slot], 100, 14, BRASS, serif)
		wrap_text(r.position + Vector2(11, 74), t.desc, 186, 12, Color(PAPER, 0.92))
		_cap(r.position + Vector2(-4, -5), str(i + 1))

func food_face(p: Vector2, r: float, kind: String) -> void:
	round_face(p, r, portraits.get(kind), Color(0.10, 0.17, 0.33), Larder.HUE[kind])

## What the player carries, and how far the team's pizza is.
func _basket(at: Rect2, u: Unit) -> void:
	var k: Dictionary = game.world.kitchens[u.team]
	var eating: bool = k.until > game.world.t
	panels.append(at)
	slab(at, Color(0.05, 0.14, 0.32, 0.95), GOLD if eating else Color(BRASS, 0.7), 1.5 if eating else 1.0, 6.0)
	var y := at.get_center().y
	for i in World.BAG:
		var p := Vector2(at.position.x + 20 + i * 27, y)
		if i < u.bag.size():
			food_face(p, 12.5, u.bag[i])
		else:
			dot(p, 11.0, Color(0.30, 0.40, 0.60, 0.55))
			dot(p, 9.5, Color(0.04, 0.09, 0.22))
	draw_line(Vector2(at.position.x + 95, at.position.y + 7), Vector2(at.position.x + 95, at.end.y - 7), Color(BRASS, 0.5), 1.0)
	var o := Vector2(at.position.x + 116, y)
	pizza(o, 12.0)
	if eating:
		draw_arc(o, 14.5, -PI * 0.5, -PI * 0.5 + TAU * (k.until - game.world.t) / World.PIZZA_TIME, 32, GOLD, 3.0, true)
		txt(Vector2(at.position.x + 138, y + 5), "%d s" % ceili(k.until - game.world.t), 14, GOLD)
	else:
		for i in World.BAG:
			var p := Vector2(at.position.x + 143 + i * 20, y)
			if i < k.in.size():
				food_face(p, 9.0, k.in[i])
			else:
				dot(p, 8.0, Color(0.30, 0.40, 0.60, 0.55))
				dot(p, 6.8, Color(0.04, 0.09, 0.22))
	if at.has_point(mouse()):
		var has_ := "Nothing in your bag." if u.bag.is_empty() else "You carry: " + Larder.told(u.bag, World.TASTE) + "."
		var team_ := ("The pizza gives everybody " + Larder.told(k.on) + ".") if eating else "%d of %d by the oven." % [k.in.size(), World.BAG]
		tip = {"title": "Ingredients", "body": has_ + "\n" + team_ + "\n\nThe animals in the alleys have them. Three brought to your Great Oven make a pizza for the whole team. If you fall, you drop yours.", "pos": Vector2(at.get_center().x, at.position.y - 4)}

## What the man with the coat has under it, for whoever stands in front of him.
func _deal(u: Unit) -> void:
	var w := game.world
	if w.coat.spot < 0 or not u.alive or u.pos.distance_to(w.coat_pos()) > World.COAT_R + 0.4:
		return
	var id: String = w.coat.item
	var no := w.coat_no(u)
	var r := Rect2(page.x * 0.5 - 190, page.y - (306.0 if u.picks <= 0 else 236.0 + 150.0 / unit), 380, 78)
	panels.append(r)
	panel(r, Color(0.07, 0.07, 0.1, 0.97))
	item_icon(Rect2(r.position + Vector2(15, 15), Vector2(48, 48)), id)
	edge(Rect2(r.position + Vector2(15, 15), Vector2(48, 48)))
	txt(r.position + Vector2(76, 34), Items.DB[id].name, 17, PAPER, 0, serif)
	var full := str(Items.price(id, u.items))
	txt(r.position + Vector2(76, 58), full, 14, DIM)
	var wide := font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_line(r.position + Vector2(74, 53), r.position + Vector2(78 + wide, 53), Color(1.0, 0.45, 0.35), 2.0)
	txt(r.position + Vector2(86 + wide, 59), "%d gold" % w.coat_price(u), 17, GOLD)
	button(Rect2(r.end - Vector2(126, 56), Vector2(110, 34)), {"": "Buy  (T)", "have": "You have one", "gold": "Too dear", "room": "No room"}.get(no, ""), game.deal, no == "", 14, no == "")
	if Rect2(r.position, Vector2(240, 78)).has_point(mouse()):
		tip = {"title": Items.DB[id].name, "body": Items.describe(id), "pos": Vector2(r.get_center().x, r.position.y - 4)}

func _brick(at: Rect2) -> void:
	panels.append(at)
	slab(at, Color(0.05, 0.14, 0.32, 0.95), Color(0.95, 0.42, 0.22), 1.5, 6.0)
	draw_rect(Rect2(at.position + Vector2(9, 11), Vector2(26, 14)), Color(0.72, 0.26, 0.15))
	for i in 2:
		draw_line(at.position + Vector2(9 + 13 * i, 11 + 7 * i), at.position + Vector2(9 + 13 * i, 18 + 7 * i), Color(0.86, 0.80, 0.70), 1.5)
	draw_line(at.position + Vector2(9, 18), at.position + Vector2(35, 18), Color(0.86, 0.80, 0.70), 1.5)
	txt(at.position + Vector2(44, 23), "T: throw", 13, PAPER)
	if at.has_point(mouse()):
		tip = {"title": "Brick", "body": "One throw. It hits the first enemy for %d damage and stuns for %.2f s." % [int(Heroes.BRICK.dmg[0]), Heroes.BRICK.stun], "pos": Vector2(at.get_center().x, at.position.y - 4)}

func _rank(i: int) -> void:
	if game.world.rank_up(game.me, i):
		game.sfx.play("click")

func _sweep(r: Rect2, f: float) -> void:
	var pts := PackedVector2Array([r.get_center()])
	var n := 24
	for i in n + 1:
		var a := -PI / 2 + TAU * (1.0 - f) + TAU * f * i / n
		var d := Vector2.from_angle(a)
		pts.append(r.get_center() + d * (r.size.x * 0.5 / maxf(absf(d.x), absf(d.y))))
	if f > 0.01:
		draw_colored_polygon(pts, Color(0, 0, 0, 0.68))

func _minimap() -> void:
	var w := game.world
	var ms := Vector2(304, 190)
	map_rect = Rect2(page - ms - Vector2(16, 16), ms)
	panels.append(map_rect.grow(12))
	draw_rect(map_rect, Color(0.04, 0.10, 0.22))
	draw_texture_rect(map_tex, map_rect, false)
	if game.me and fog_shade:
		draw_texture_rect(fog_shade, map_rect, false)
	var k := ms / Vector2(GameMap.W, GameMap.H)
	for sc in w.scooters:
		if sc.s > 0.0:
			dot(map_rect.position + sc.pos * k, 2.2, Color(1.0, 0.86, 0.3))
	for l in w.cafes:
		var p: Vector2 = map_rect.position + l.pos * k
		dot(p, 3.6, Color(0, 0, 0, 0.7))
		dot(p, 2.6, Game.TEAM_COLOR[l.team] if l.team >= 0 else Color(0.45, 0.45, 0.48))
	for i in w.camps.size():
		var c: Dictionary = w.camps[i]
		var p: Vector2 = map_rect.position + c.pos * k
		if c.side == 2:
			if w.t >= c.at and c.unit != null:
				dot(p, 5.0, Color(0.55, 1.0, 0.7) if c.type == "siren" else Color(0.6, 0.8, 1.0))
		elif game.dens.due(i) <= w.t:
			round_face(p, 7.5, portraits.get(TownWords.model(w.map.town, c.type)), Dens.HUE[c.type].darkened(0.62), Dens.HUE[c.type].lightened(0.15), Color.WHITE, 0.16)
		else:
			dot(p, 3.2, Color(0, 0, 0, 0.7))
			dot(p, 2.2, Color(Dens.HUE[c.type].darkened(0.45), 0.9))
	if w.lotto.lane >= 0:
		tile(map_rect.position + w.map.lotto_spots[w.lotto.lane] * k, 9.0 + 1.5 * sin(w.t * 6.0) * float(not w.lotto.open), w.lotto.n)
	for side in 2:
		if w.baskets.pair >= 0 and w.baskets.left[side]:
			var p: Vector2 = map_rect.position + w.basket_spot(w.baskets.pair, side) * k
			dot(p, 4.6, Color(0, 0, 0, 0.7))
			dot(p, 3.6, Color(0.86, 0.60, 0.28))
			dot(p, 1.9, Color(1.0, 0.95, 0.85))
	for f in w.food:
		if game._seen(f.pos):
			food_face(map_rect.position + f.pos * k, 6.5, f.kind)
	if w.coat.spot >= 0:
		var p: Vector2 = map_rect.position + w.coat_pos() * k
		round_face(p, 10.0 + sin(w.t * 5.0), portraits.get("coatman"), Color(0.30, 0.05, 0.08), CoatMan.WARM, Color.WHITE, 0.16)
	for x: Dictionary in w.taxis:
		var p: Vector2 = map_rect.position + w.taxi_at(x) * k
		draw_rect(Rect2(p - Vector2(4.0, 2.6), Vector2(8.0, 5.2)), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(p - Vector2(3.0, 1.6), Vector2(6.0, 3.2)), Color(1.0, 0.80, 0.16))
	if w.order.spot >= 0:
		pizza(map_rect.position + w.map.order_spots[w.order.spot] * k, 7.5 + sin(w.t * 5.0))
	for c in w.camps:      # when each boss is due
		if c.side == 2 and c.unit == null and c.at - w.t < 600.0:
			var left: float = maxf(0.0, c.at - w.t)
			var p: Vector2 = map_rect.position + c.pos * k
			@warning_ignore("integer_division")
			txt(p + Vector2(0, 4), "%d:%02d" % [int(left) / 60, int(left) % 60], 11, Color(0.62, 1.0, 0.74) if c.type == "siren" else Color(0.66, 0.84, 1.0), 1)
	for m in w.minions:
		if m.alive and game.shown(m):
			draw_rect(Rect2(map_rect.position + m.pos * k - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), _hue(m))
	for s in w.structures:
		if s.alive:
			var p := map_rect.position + s.pos * k
			var z := 4.0 if s.kind == Unit.Kind.TOWER else 6.5
			draw_rect(Rect2(p - Vector2(z, z), Vector2(z, z) * 2.0), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(p - Vector2(z - 1, z - 1), Vector2(z - 1, z - 1) * 2.0), _hue(s))
	for h in w.heroes:
		if h.alive and h.inside == null and game.shown(h):
			var p := map_rect.position + h.pos * k
			_face(Rect2(p - Vector2(8, 8), Vector2(16, 16)), h)
	for g in pings:
		draw_arc(map_rect.position + g.pos * k, 4.0 + fmod(g.t * 14.0, 14.0), 0, TAU, 20, Color(0.5, 0.95, 1.0), 2.0)
	var tl := game.ground_at(Vector2.ZERO)
	var br := game.ground_at(size)
	var vr := Rect2(map_rect.position + Vector2(game.ground_at(Vector2(0, size.y * 0.5)).x, tl.y) * k, Vector2(game.ground_at(Vector2(size.x, size.y * 0.5)).x - game.ground_at(Vector2(0, size.y * 0.5)).x, br.y - tl.y) * k)
	draw_rect(vr.abs().intersection(map_rect), Color(1, 1, 1, 0.6), false, 1.0)
	skin("map", map_rect.grow(12))

## A first-time explanation, low on the left where nothing else lives.
func _hint() -> void:
	var a := clampf(minf(hints.age * 4.0, (Hints.SHOW - hints.age) * 2.0), 0.0, 1.0)
	var l: Array = Hints.text(hints.now, game.world.map.town)
	var says: String = l[1].replace("Ctrl", TabGuard.learn)
	var h := font.get_multiline_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, 316, 14).y
	var r := Rect2(20.0 - 30.0 * (1.0 - a), size.y - 340.0 - h, 348, h + 48.0)
	panel(r, Color(INK, 0.90 * a), Color(BRASS, a), false)
	txt(r.position + Vector2(16, 26), l[0], 17, Color(BRASS.lightened(0.25), a), 0, serif)
	wrap_text(r.position + Vector2(16, 47), says, 316, 14, Color(PAPER, a))

func _verdict() -> String:
	return ("VICTORY" if result == 1 else "DEFEAT") if game.me else "%s WINS" % Game.TEAM[game.world.winner].to_upper()

func _verdict_hue() -> Color:
	return Color(1.0, 0.85, 0.45) if result == 1 or game.me == null else Color(0.75, 0.65, 0.95)

## Tomorrow's paper: it comes spinning in, then lies still.
func _paper() -> void:
	var f := clampf((Time.get_ticks_msec() * 0.001 - curtain) / 0.7, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.06, 0.62 * f))
	var p := Vector2(size.x * 0.5 - 400, size.y * 0.5 - 430).round()
	var late := "LATE NEWS: a painted figure of %s is on the stall from today." % game.me.name if painted else ""
	if f < 1.0:
		var k := 1.0 - pow(1.0 - f, 3.0)
		draw_set_transform(size * 0.5, (1.0 - k) * -7.0, Vector2.ONE * maxf(k, 0.02))
		game.paper.draw(self, p - size * 0.5, maxi(1, int(game.settings.get("played", 1))), late)
		draw_set_transform(Vector2.ZERO)
		return
	game.paper.draw(self, p, maxi(1, int(game.settings.get("played", 1))), late)
	button(Rect2(p + Vector2(190, 818), Vector2(200, 34)), "The scores", func() -> void: scores = true)
	button(Rect2(p + Vector2(410, 818), Vector2(200, 34)), "Back to menu", func() -> void: leave.emit(), true)

const BOARD_W := 1120.0
const BOARD_ROW := 58.0

## Both sides face to face, whoever has the same place in the team on the same row. Held with Tab, and at the end of the match.
func _board() -> void:
	var w := game.world
	var sides: Array[Array] = [[], []]
	for h in w.heroes:
		if h.team < 2:
			sides[h.team].append(h)
	for side in sides:
		side.sort_custom(func(a: Unit, b: Unit) -> bool: return Heroes.ROLES.find(a.role) < Heroes.ROLES.find(b.role))
	var rows := maxi(sides[0].size(), sides[1].size())
	var tall := 104.0 + rows * BOARD_ROW + (122.0 if result >= 0 else 0.0)
	var r := Rect2(roundf(size.x * 0.5 - BOARD_W * 0.5), roundf(maxf(150.0, size.y * 0.5 - 310.0)) + (14.0 if result >= 0 else 0.0), BOARD_W, tall)
	var c := r.get_center().x
	panel(r, Color(0.06, 0.06, 0.1, 0.96))
	awning(r)
	r.position.y += 24.0
	if result >= 0:
		txt(Vector2(c, r.position.y - 40), _verdict(), 58, _verdict_hue(), 1, serif, 10)
	for team in 2:
		_board_head(Rect2(r.position.x if team == 0 else c, r.position.y, BOARD_W * 0.5, 74), team, sides[team])
		var y := r.position.y + 96.0
		for h: Unit in sides[team]:
			_board_row(Rect2(r.position.x + 8.0 if team == 0 else c + 3.0, y, BOARD_W * 0.5 - 11.0, BOARD_ROW - 3.0), h)
			y += BOARD_ROW
	mark(Rect2(c - 11, r.position.y + 34, 22, 22), "sword", Color(PAPER, 0.75))
	draw_line(Vector2(c, r.position.y + 70), Vector2(c, r.position.y + 92 + rows * BOARD_ROW), Color(0.36, 0.45, 0.74, 0.55), 1.0)
	if result < 0:
		skin("medal", Rect2(c - 31, r.position.y - 33, 62, 62))
		stamp(Rect2(c - 22, r.position.y - 24, 44, 44), "crest", [])
		return
	if prizes.is_empty():
		prizes = _prizes()
	var foot := r.position.y + 104.0 + rows * BOARD_ROW
	for i in prizes.size():
		var q := Vector2(r.position.x + 20 + i * 364.0, foot)
		card(Rect2(q, Vector2(352, 60)))
		_face(Rect2(q + Vector2(6, 6), Vector2(48, 48)), prizes[i].u, false)
		txt_fit(q + Vector2(66, 25), prizes[i].title, 278, 15, Color(1.0, 0.85, 0.45), serif)
		txt_fit(q + Vector2(66, 46), prizes[i].why, 278, 12)
	if painted:
		txt(Vector2(r.position.x + 20, foot + 97), "New on the stall: %s, painted" % game.me.name, 15, Color(1.0, 0.85, 0.45), 0, serif)
	button(Rect2(c - 100, foot + 76, 200, 32), "Back to menu", func() -> void: leave.emit(), true)
	button(Rect2(r.end.x - 220, foot + 76, 200, 32), "Tomorrow's paper", func() -> void: scores = false)

## What nobody may know during a match: how rich the others are.
func _open_books(team: int) -> bool:
	return game.me == null or team == game.my_team or result >= 0

static func _short(n: float) -> String:
	return str(int(n)) if n < 9999.5 else "%.1fk" % (n / 1000.0)

## One side's half of the head: its name on the outside, what it has done together, its kills in the middle.
func _board_head(a: Rect2, team: int, side: Array) -> void:
	var w := game.world
	var s := 1.0 if team == 0 else -1.0                  # from the outside inwards
	var out := a.position.x if team == 0 else a.end.x
	var hue: Color = Game.TEAM_COLOR[team]
	var y := a.position.y
	var wash := Color(hue, 0.20)
	var none := Color(hue, 0.0)
	draw_polygon(PackedVector2Array([Vector2(out + s * 5, y + 5), Vector2(out + s * 420, y + 5), Vector2(out + s * 420, y + 73), Vector2(out + s * 5, y + 73)]), PackedColorArray([wash, none, none, wash]))
	draw_line(Vector2(out + s * 6, y + 73), Vector2(out + s * 557, y + 73), Color(hue, 0.55), 1.5)
	_beside(Vector2(out + s * 20, y + (35 if _open_books(team) else 45)), Game.TEAM[team], 23, hue.lightened(0.1), -s, serif)
	if _open_books(team):
		var all := 0.0
		for h: Unit in side:
			all += h.gold_earned
		_beside(Vector2(out + s * 20, y + 56), "%s gold" % _short(all), 13, GOLD, -s, font)
	var town: String = w.map.town
	var did := [["oven", w.towers_down[1 - team], "Ovens out"], ["song", w.siren_stacks[team], TownWords.say(town, "song")], ["mountain", game.paper.mountains[team], TownWords.say(town, "lava")]]
	for i in 3:
		var x := out + s * (228.0 + i * 88.0)
		var lit: bool = did[i][1] > 0
		mark(Rect2(x - 25, y + 17, 22, 22), did[i][0], hue.lightened(0.35) if lit else Color(0.42, 0.49, 0.68))
		txt(Vector2(x + 3, y + 36), str(did[i][1]), 21, PAPER if lit else DIM, 0, serif)
		txt(Vector2(x, y + 57), did[i][2], 11, DIM, 1, null, 0)
	txt(Vector2(out + s * 510.0, y + 58), str(w.team_kills[team]), 38, hue.lightened(0.12), 1, serif, 5)
	var l := a.position.x + (8.0 if team == 0 else 3.0)
	for k: Array in [[230.0, "K / D / A"], [314.0, "Minions"], [447.0, "Items"]]:
		txt(Vector2(l + k[0], y + 90), k[1], 11, DIM, 1, null, 0)

func _board_row(a: Rect2, h: Unit) -> void:
	var w := game.world
	var p := a.position
	var mine := h == game.me
	var back := Color(0.20, 0.28, 0.50) if mine else (Color(0.13, 0.18, 0.33) if h.alive else Color(0.03, 0.04, 0.09))
	slab(a, Color(back.lerp(Game.TEAM_COLOR[h.team], 0.10 if h.alive else 0.04), 0.75), BRASS if mine else Color.TRANSPARENT, 1.5 if mine else 0.0, 7.0)
	var ink := PAPER if h.alive else DIM
	# who, and how long until they are back
	var face := Rect2(p + Vector2(8, 5), Vector2(44, 44))
	_face(face, h, not h.alive)
	if not h.alive:
		dot(face.get_center(), 22.0, Color(0.02, 0.03, 0.08, 0.55))
		txt(face.get_center() + Vector2(0, 7), str(maxi(0, ceili(h.respawn_at - w.t))), 21, Color(1.0, 0.72, 0.60), 1, serif, 5)
	dot(p + Vector2(50, 44), 10.5, Color(0.03, 0.05, 0.11))
	dot(p + Vector2(50, 44), 9.0, Color(0.20, 0.27, 0.48))
	txt(p + Vector2(50, 48), str(h.level), 12, PAPER, 1, serif, 0)
	if h.team == game.my_team and game.me and h.alive and h.rank(3) > 0 and h.cd[3] <= w.t:      # their fourth ability is ready
		dot(p + Vector2(11, 12), 6.5, Color(0.03, 0.05, 0.11))
		dot(p + Vector2(11, 12), 4.8, Color(1.0, 0.82, 0.42))
	txt_fit(p + Vector2(68, 24), h.name, 116, 16, (Color(1.0, 0.88, 0.55) if mine else PAPER) if h.alive else DIM, serif)
	var x := p.x + 68.0
	for on: Array in h.toppings:
		for id: String in on:
			var t := Rect2(x, p.y + 31, 18, 18)
			topping_icon(t, id)
			if t.has_point(mouse()):
				tip = {"title": Toppings.DB[id].name, "body": Toppings.DB[id].desc, "pos": Vector2(t.get_center().x, t.position.y)}
			x += 21.0
	# how it goes
	if h.streak >= 2 and result < 0:                    # what ending their run pays, as in World
		var pay := str(int(300.0 + minf(h.streak, 7) * 90.0))
		mark(Rect2(p + Vector2(209, 3), Vector2(12, 12)), "coin", GOLD)
		txt(p + Vector2(224, 13), pay, 11, GOLD, 0, null, 0)
	txt(p + Vector2(230, 32), "%d / %d / %d" % [h.kills, h.deaths, h.assists], 17, ink, 1, serif)
	txt(p + Vector2(230, 48), "%s damage" % _short(h.dmg_heroes), 12, SOFT_ if h.alive else DIM, 1, null, 0)
	txt(p + Vector2(314, 32), str(h.cs), 17, ink, 1, serif)
	if _open_books(h.team):
		txt(p + Vector2(314, 48), "%s gold" % _short(h.gold_earned), 12, Color(GOLD, 0.95 if h.alive else 0.6), 1, null, 0)
	for i in 6:
		var q := Rect2(p + Vector2(351 + i * 32.5, 12), Vector2(30, 30))
		if i >= h.items.size():
			slab(q, Color(0.03, 0.05, 0.12, 0.75), Color(0.22, 0.29, 0.50, 0.55), 1.0, 5.0)
			continue
		item_icon(q, h.items[i], h.alive)
		if q.has_point(mouse()):
			tip = {"title": Items.DB[h.items[i]].name, "body": Items.describe(h.items[i]), "pos": Vector2(q.get_center().x, q.position.y)}

var prizes: Array[Dictionary] = []
var painted := false          # first win with this hero: their figure on the stall gets its paint

## title, reason, what is counted, how many it takes
const PRIZES := [["Lives by the dream book", "drew %d numbers", "lotto", 2], ["Employee of the month", "delivered %d pizzas", "order", 2], ["Never looks both ways", "hit by %d {vehicles}", "bonk", 2],
	["Will not sleep tonight", "drank %d coffees", "coffee", 4], ["Everybody's grandchild", "emptied %d baskets", "basket", 3], ["A friend to strangers", "%d paid coffees drunk", "paid", 2], ["Helps everybody", "%d assists", "assists", 5], ["The talk of the street", "%d damage dealt", "dmg_heroes", 1],
	["Always first at the table", "%d kitchen hands", "cs", 1], ["Best on the night", "%d kills", "kills", 1]]

## Three small honours for the end of the match, the rarest first, each to somebody else.
func _prizes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var t := game.tally
	for k: Array in PRIZES:
		var best: Unit = null
		var most := 0
		for h in game.world.heroes:
			var n: int = int(h.get(k[2])) if k[2] in h else int(t.get(k[2], {}).get(h.id, 0))
			if n > most and out.all(func(p: Dictionary) -> bool: return p.u != h):
				most = n
				best = h
		if best and most >= int(k[3]):
			out.append({"u": best, "title": k[0], "why": best.name + ": " + k[1].format({"vehicles": TownWords.say(game.world.map.town, "vehicles")}) % most})
		if out.size() == 3:
			break
	return out

const SHOP_W := 900.0
const FILTERS := ["", "ad", "ap", "aspd", "crit", "armor", "mr", "hp", "mana", "haste", "ls"]
const GOLD := Color(1.0, 0.85, 0.4)
var shop_pick := ""           # the item shown on the right
var shop_filter := ""         # only items that give this

## The shop: what suits this hero or everything there is on the left, the chosen item and all it is made of on the right.
func _shop() -> void:
	var u := game.me
	var can := game.world.can_shop(u)
	var r := Rect2(76, 88, SHOP_W, size.y - 282)
	panel(r, Color(0.07, 0.07, 0.1, 0.97))
	var build := Items.build_of(u)
	var goal := Items.next_of(u, build)
	awning(r)
	txt(r.position + Vector2(34, 60), "The Corner Shop", 23, Color(1.0, 0.86, 0.5), 0, serif)
	button(Rect2(r.position + Vector2(256, 38), Vector2(150, 28)), "%s's build" % u.name if u.name.length() < 13 else "Your build", _tab.bind(0), shop_tab == 0, 14)
	button(Rect2(r.position + Vector2(412, 38), Vector2(110, 28)), "All items", _tab.bind(1), shop_tab == 1, 14)
	if not can:
		txt(Vector2(r.position.x + 330, r.end.y - 32), "Go home to buy", 14, Color(1, 0.6, 0.5))
	var left := Rect2(r.position + Vector2(18, 78), Vector2(SHOP_W - 36 if shop_tab == 0 else 566.0, r.size.y - 78 - 76))
	if shop_tab == 0:
		_build_tree(left, u, build, goal, can)
	else:
		if shop_pick == "":
			shop_pick = goal if goal != "" else String(build[-1])
		_all_items(left, u, can)
		draw_line(r.position + Vector2(598, 44), Vector2(r.position.x + 598, r.end.y - 20), Color(BRASS, 0.45), 1.0)
		_detail(Rect2(r.position + Vector2(612, 40), Vector2(270, r.size.y - 58)), u, can)
	# what you carry, and your gold
	var foot := r.end.y - 66
	draw_line(Vector2(left.position.x, foot), Vector2(left.end.x, foot), Color(BRASS, 0.45), 1.0)
	for i in 6:
		var ir := Rect2(r.position.x + 36 + i * 46, foot + 9, 40, 40)
		if i >= u.items.size():
			skin("empty", ir.grow(1))
			continue
		var id: String = u.items[i]
		item_icon(ir, id)
		edge(ir)
		if ir.has_point(mouse()):
			tip = {"title": Items.DB[id].name, "body": Items.describe(id) + "\nRight-click to sell", "pos": Vector2(76 + SHOP_W + 175, ir.position.y), "right": "sell %d" % int(Items.DB[id].cost * 0.7)}
		hot(ir, _pick.bind(id), _sell.bind(i))
	if can:
		button(Rect2(r.position.x + 330, foot + 14, 104, 30), "Undo (Z)", undo, false, 14, game.world.can_undo(u))
	txt(Vector2(left.end.x - 22, foot + 25), "%d gold" % int(u.gold), 19, GOLD, 2)
	txt(Vector2(left.end.x - 22, foot + 43), "Right-click an item to buy", 11, DIM, 2)

func _heading(p: Vector2, s: String, wide: float) -> void:
	txt(p, s, 13, Color(0.86, 0.74, 0.48))
	var x := p.x + font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10.0
	draw_line(Vector2(x, p.y - 4), Vector2(p.x + wide, p.y - 4), Color(BRASS, 0.28), 1.0)

## An item on the shelf: its picture with the price under it. Left-click shows it, right-click or a second click buys it.
func _shelf(b: Rect2, id: String, u: Unit, can: bool, good := false, own := false, cost := true) -> void:
	var left := 0 if own else Items.price(id, u.items)
	var pay := u.gold >= left
	item_icon(b, id, own or pay)
	edge(b, Color(0.42, 1.25, 0.8) if own else (Color(1.6, 1.6, 1.5) if good or id == shop_pick else Color.WHITE if pay else Color(0.55, 0.6, 0.75)))
	if b.has_point(mouse()):
		draw_rect(b, Color(1, 1, 1, 0.14))
		tip = {"title": Items.DB[id].name, "body": Items.describe(id), "pos": Vector2(76 + SHOP_W + 175, b.position.y), "right": str(left)}
	if cost:
		txt(Vector2(b.get_center().x, b.end.y + 14), "owned" if own else str(left), 12, Color(0.62, 0.86, 0.60) if own else (GOLD if pay else Color(0.72, 0.70, 0.68)), 1)
	hot(b, _buy.bind(id) if id == shop_pick and can else _pick.bind(id), _buy.bind(id))

## The whole build as a tree, from left to right in the order to buy it: every item with its parts below it. Under it the one thing to buy now.
func _build_tree(a: Rect2, u: Unit, build: Array, goal: String, can: bool) -> void:
	var good := _good_buy(u)
	var rows := build.filter(func(k: String) -> bool: return k != "boots" and not Items.DB[k].has("starter"))
	var wide := a.size.x / rows.size()
	var y := a.position.y
	var focus: String = goal if rows.has(goal) else (rows[0] if goal != "" else "")
	var had := u.items.duplicate()
	var line := Color(BRASS, 0.75)
	for i in rows.size():
		var id: String = rows[i]
		var own := u.items.has(id)
		var x := a.position.x + wide * (i + 0.5)
		if id == focus:
			slab(Rect2(x - wide * 0.5 + 3, y, wide - 6, 236), Color(0.10, 0.25, 0.50, 0.75), GOLD, 1.5)
		var p := Rect2(x - 29, y + 24, 58, 58)
		txt(Vector2(x, y + 17), "have it" if own else ("NEXT" if id == focus else str(i + 1)), 13, Color(0.62, 0.86, 0.60) if own else (GOLD if id == focus else DIM), 1)
		if i > 0:                                        # an arrow from the one before
			var m := Vector2(x - wide * 0.5, p.get_center().y)
			draw_line(m - Vector2(26, 0), m + Vector2(22, 0), line, 2.0)
			draw_colored_polygon(PackedVector2Array([m + Vector2(30, 0), m + Vector2(20, -6), m + Vector2(20, 6)]), line)
		var parts: Array = Items.DB[id].get("from", [])
		var bus := p.end.y + 36.0
		if not parts.is_empty():
			draw_line(Vector2(x, bus - 3), Vector2(x, bus), line, 1.5)
		var gap := minf(66.0, (wide - 10.0) / maxf(1.0, parts.size()))
		if parts.size() > 1:
			draw_line(Vector2(x - gap * (parts.size() - 1) * 0.5, bus), Vector2(x + gap * (parts.size() - 1) * 0.5, bus), line, 1.5)
		for k in parts.size():
			var c: String = parts[k]
			var px := x + (k - (parts.size() - 1) * 0.5) * gap
			var got := own or (id == focus and had.has(c))
			if id == focus:
				had.erase(c)
			draw_line(Vector2(px, bus), Vector2(px, bus + 6), line, 1.5)
			_shelf(Rect2(px - 17, bus + 6, 34, 34), c, u, can, c == good and id == focus, got)
			var small: Array = Items.DB[c].get("from", [])
			var g2 := minf(30.0, gap / maxf(1.0, small.size()))
			for j in small.size():
				var sx := px + (j - (small.size() - 1) * 0.5) * g2
				var have := got or (id == focus and had.has(small[j]))
				if id == focus and not got:
					had.erase(small[j])
				draw_line(Vector2(sx, bus + 57), Vector2(sx, bus + 62), line, 1.5)
				_shelf(Rect2(sx - 13, bus + 62, 26, 26), small[j], u, can, small[j] == good and id == focus, have, false)
		_shelf(p, id, u, can, id == good, own)
		var words: String = Items.DB[id].name
		var z := 13
		while z > 10 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > wide - 10.0:
			z -= 1
		txt(Vector2(x, p.end.y + 29), words, z, PAPER, 1)
	# the one thing to do now
	y += 246.0
	var id := shop_pick if shop_pick != "" else (good if good != "" else goal)
	var box := Rect2(a.position.x + 3, y, a.size.x - 6, 98)
	slab(box, Color(0.08, 0.20, 0.42, 0.9), GOLD if id == good else Color(BRASS, 0.6), 2.0 if id == good else 1.0)
	if id == "":
		txt(box.position + Vector2(18, 42), "The build is finished.", 18, GOLD, 0, serif)
		txt(box.position + Vector2(18, 66), "Anything else is a question of taste: look under All items.", 13, PAPER)
	else:
		var left := Items.price(id, u.items)
		item_icon(Rect2(box.position + Vector2(12, 11), Vector2(76, 76)), id, true)
		edge(Rect2(box.position + Vector2(12, 11), Vector2(76, 76)))
		var tx := box.position.x + 104
		var head: String = "BUY NOW" if id == good and can else ("READY: GO HOME AND BUY" if id == good else ("SAVE UP FOR" if shop_pick == "" else "CHOSEN"))
		txt(Vector2(tx, y + 20), head, 12, GOLD)
		txt(Vector2(tx, y + 42), Items.DB[id].name, 19, PAPER, 0, serif)
		stat_line(Vector2(tx, y + 63), id, 430.0, 13)
		var why: String = "A part of " + Items.DB[focus].name + "." if focus != "" and id != focus and id in _all_parts(focus) else String(Items.DB[id].get("desc", ""))
		while font.get_string_size(why, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > 520.0:
			why = why.trim_suffix("...").rsplit(" ", true, 1)[0] + "..."
		txt(Vector2(tx, y + 84), why, 12, Color(0.80, 0.82, 0.88))
		var pay := can and u.gold >= left
		button(Rect2(box.end.x - 206, y + 24, 190, 48), "Buy for %d" % left if u.gold >= left else "%d gold to go" % ceili(left - u.gold), _buy.bind(id), pay, 17, pay)
	# what they do to you, and what starts a match
	y += 114.0
	var low := a.end.y - y
	if low < 62.0:
		return
	var size_ := minf(46.0, low - 32.0)
	var hurt := _threat(u)
	_heading(Vector2(a.position.x + 6, y + 6), "Hurt by their %s damage? Swap one of these in" % ("magic" if hurt == "mr" else "physical"), 470)
	var help := Items.DB.keys().filter(func(k: String) -> bool: return Items.DB[k].stats.has(hurt) and not Items.is_part(k))
	for i in mini(help.size(), 7):
		_shelf(Rect2(a.position.x + 8 + i * (size_ + 16), y + 15, size_, size_), help[i], u, can, false, u.items.has(help[i]))
	_heading(Vector2(a.position.x + 500, y + 6), "To start with", a.size.x - 506)
	var first := Items.DB.keys().filter(func(k: String) -> bool: return Items.DB[k].has("starter") or k == "boots")
	for i in first.size():
		_shelf(Rect2(a.position.x + 502 + i * (size_ + 16), y + 15, size_, size_), first[i], u, can, first[i] == good, u.items.has(first[i]))

## Every part of an item, and the parts of those.
func _all_parts(id: String) -> Array:
	var out := []
	for c: String in Items.DB[id].get("from", []):
		out.append(c)
		out.append_array(_all_parts(c))
	return out

## Over the bag while you play: the next thing to buy, how far the money goes, and a call when it is enough.
func _next_up(at: Rect2, u: Unit) -> void:
	var goal := Items.next_of(u, Items.build_of(u))
	if goal == "":
		return
	var step := Items.step_to(goal, u.items, u.gold)
	var ready_ := step != ""
	var id := step if ready_ else goal
	panels.append(at)
	slab(at, Color(0.05, 0.14, 0.32, 0.95), GOLD if ready_ else Color(BRASS, 0.7), 1.5 if ready_ else 1.0, 6.0)
	item_icon(Rect2(at.position + Vector2(3, 3), Vector2(at.size.y - 6, at.size.y - 6)), id)
	var words: String = Items.DB[id].name
	var z := 12
	while z > 10 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > at.size.x - at.size.y - 8.0:
		z -= 1
	txt(at.position + Vector2(at.size.y + 3, 14), words, z, PAPER)
	var cost := Items.price(id, u.items)
	if ready_:
		txt(at.position + Vector2(at.size.y + 3, 28), "%d: buy it now" % cost if game.world.can_shop(u) else "%d: go home" % cost, 11, GOLD)
	else:
		bar(Rect2(at.position + Vector2(at.size.y + 3, 21), Vector2(at.size.x - at.size.y - 12, 7)), u.gold / maxf(1.0, cost), GOLD)
	if at.has_point(mouse()):
		tip = {"title": words, "body": Items.describe(id) + ("" if id == goal else "\nA part of " + Items.DB[goal].name), "pos": Vector2(at.get_center().x, at.position.y - 4), "right": str(cost)}
	hot(at, toggle_shop)

## "mr" if most of what the other team deals is magic, otherwise "armor".
func _threat(u: Unit) -> String:
	var sum := {"mr": 0.0, "armor": 0.0}
	for h in game.world.heroes:
		if h.team != u.team:
			sum["mr" if Heroes.DB[h.key].style in ["mage", "healer"] or h.key == "ciuccio" else "armor"] += 300.0 + h.dmg_heroes
	return "mr" if sum["mr"] > sum["armor"] else "armor"

## Everything, from the cheap to the dear, with a column of signs that leave only what gives that.
func _all_items(a: Rect2, u: Unit, can: bool) -> void:
	var tall := minf(34.0, a.size.y / FILTERS.size())
	for i in FILTERS.size():
		var f: String = FILTERS[i]
		var b := Rect2(a.position + Vector2(4, i * tall + 2), Vector2(30, tall - 4))
		var on := shop_filter == f
		slab(b, Color(0.10, 0.26, 0.52) if on or b.has_point(mouse()) else Color(0.04, 0.09, 0.20), GOLD if on else Color(BRASS, 0.35), 1.0, 5.0)
		if f == "":
			txt(b.get_center() + Vector2(0, 4), "All", 11, PAPER, 1)
		else:
			var z := minf(17.0, tall - 8.0)
			sign_(Rect2(b.get_center() - Vector2(z, z) * 0.5, Vector2(z, z)), f)
			if b.has_point(mouse()):
				tip = {"title": String(Items.STAT_LABEL[f]).capitalize(), "body": "Show only items that give this.", "pos": Vector2(76 + SHOP_W + 175, b.position.y), "right": ""}
		hot(b, _sieve.bind(f))
	var groups := {"To start with, and boots": [], "Parts": [], "Half-way": [], "Finished": []}
	for id: String in Items.DB:
		var d: Dictionary = Items.DB[id]
		if shop_filter != "" and not d.stats.has(shop_filter):
			continue
		var g := "Finished"
		if d.has("starter") or id.begins_with("boots"):
			g = "To start with, and boots"
		elif Items.is_part(id):
			g = "Half-way" if d.has("from") else "Parts"
		groups[g].append(id)
	var room := a.size.x - 50.0
	var z := 48.0
	while z > 24.0:                      # as large as fits
		var need := 0.0
		for g: String in groups:
			if not groups[g].is_empty():
				need += 22.0 + ceilf(groups[g].size() / floorf(room / (z + 13.0))) * (z + 21.0)
		if need <= a.size.y:
			break
		z -= 1.0
	var per := int(room / (z + 13.0))
	var good := _good_buy(u) if can else ""
	var y := a.position.y
	for g: String in groups:
		var ids: Array = groups[g]
		if ids.is_empty():
			continue
		ids.sort_custom(func(p: String, q: String) -> bool: return Items.DB[p].cost < Items.DB[q].cost)
		_heading(Vector2(a.position.x + 46, y + 14), g, room)
		y += 22.0
		for i in ids.size():
			@warning_ignore("integer_division")
			_shelf(Rect2(a.position.x + 48 + (i % per) * (z + 13.0), y + (i / per) * (z + 21.0), z, z), ids[i], u, can, ids[i] == good)
		y += ceilf(ids.size() / float(per)) * (z + 21.0)

## The chosen item: what it grows into, the tree of its parts, what it gives, and a button to buy it.
func _detail(a: Rect2, u: Unit, can: bool) -> void:
	var id := shop_pick
	var mid := a.get_center().x
	var into := Items.DB.keys().filter(func(k: String) -> bool: return id in Items.DB[k].get("from", []))
	var y := a.position.y + 14.0
	_heading(Vector2(a.position.x, y), "Builds into" if not into.is_empty() else ("Made of" if Items.DB[id].has("from") else "The item"), a.size.x)
	y += 10.0
	if not into.is_empty():
		for i in mini(into.size(), 8):
			_shelf(Rect2(a.position.x + 2 + i * 33.5, y, 28, 28), into[i], u, can, false, false, false)
		y += 40.0
	var had := u.items.duplicate()
	var top := Rect2(mid - 25, y, 50, 50)
	var parts: Array = Items.DB[id].get("from", [])
	var line := Color(BRASS, 0.8)
	if not parts.is_empty():
		var w := a.size.x / parts.size()
		var bus := y + 72.0
		draw_line(Vector2(mid, top.end.y), Vector2(mid, bus), line, 1.5)
		if parts.size() > 1:
			draw_line(Vector2(a.position.x + w * 0.5, bus), Vector2(a.end.x - w * 0.5, bus), line, 1.5)
		for k in parts.size():
			var c: String = parts[k]
			var x := a.position.x + w * (k + 0.5)
			var own := had.has(c)
			had.erase(c)
			draw_line(Vector2(x, bus), Vector2(x, bus + 8), line, 1.5)
			_shelf(Rect2(x - 19, bus + 8, 38, 38), c, u, can, false, own)
			var sub_: Array = Items.DB[c].get("from", [])
			if sub_.is_empty():
				continue
			var gap := minf(36.0, w / sub_.size())
			var y2 := bus + 72.0
			draw_line(Vector2(x, y2 - 7), Vector2(x, y2), line, 1.5)
			if sub_.size() > 1:
				draw_line(Vector2(x - gap * (sub_.size() - 1) * 0.5, y2), Vector2(x + gap * (sub_.size() - 1) * 0.5, y2), line, 1.5)
			for j in sub_.size():
				var x2 := x + (j - (sub_.size() - 1) * 0.5) * gap
				var got := own or had.has(sub_[j])
				if not own:
					had.erase(sub_[j])
				draw_line(Vector2(x2, y2), Vector2(x2, y2 + 6), line, 1.5)
				_shelf(Rect2(x2 - 14, y2 + 6, 28, 28), sub_[j], u, can, false, got)
	_shelf(top, id, u, can, true)
	y += 66.0
	if not parts.is_empty():
		y += 72.0
		if parts.any(func(c: String) -> bool: return Items.DB[c].has("from")):
			y += 54.0
	y += 18.0
	draw_line(Vector2(a.position.x, y - 14), Vector2(a.end.x, y - 14), Color(BRASS, 0.28), 1.0)
	var words: String = Items.DB[id].name
	txt(Vector2(a.position.x + 2, y + 8), words, 18 if serif.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < a.size.x else 15, Color(1.0, 0.90, 0.66), 0, serif)
	y += 28.0
	var low := a.end.y - 46.0
	var n := 0
	for k: String in SIGN:
		if Items.DB[id].stats.has(k) and y + (n / 2) * 20.0 < low:
			var v: float = Items.DB[id].stats[k]
			var p := Vector2(a.position.x + 2 + (n % 2) * 135, y + (n / 2) * 20.0)
			sign_(Rect2(p.x, p.y - 12, 15, 15), k)
			txt(p + Vector2(20, 0), SIGN[k][2] % roundi(v / 3.4 * 100.0 if k == "ms" else (v * 100.0 if v < 1.0 else v)) + " " + SHORT.get(k, ""), 12, PAPER)
			n += 1
	@warning_ignore("integer_division")
	y += (n + 1) / 2 * 20.0 + 4.0
	if Items.DB[id].has("desc"):
		var say := ""
		for word: String in String(Items.DB[id].desc).split(" "):
			if font.get_string_size(say + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > a.size.x - 4.0:
				if y < low:
					txt(Vector2(a.position.x + 2, y), say, 12, Color(0.80, 0.80, 0.84))
				y += 16.0
				say = word
			else:
				say = word if say == "" else say + " " + word
		if y < low:
			txt(Vector2(a.position.x + 2, y), say, 12, Color(0.80, 0.80, 0.84))
	var left := Items.price(id, u.items)
	button(Rect2(a.position.x + 20, a.end.y - 42, a.size.x - 40, 34), "Buy for %d" % left, _buy.bind(id), can and u.gold >= left, 16, can and u.gold >= left)

const SHORT := {"ad": "attack", "ap": "power", "aspd": "attack speed", "crit": "critical", "armor": "armor", "mr": "magic resist", "hp": "health", "mana": "mana", "ms": "move speed", "haste": "haste", "ls": "life steal", "apen": "armor pen.", "mpen": "magic pen."}

func _pick(id: String) -> void:
	shop_pick = id
	game.sfx.play("click")

func _sieve(f: String) -> void:
	shop_filter = f
	game.sfx.play("click")

## The next thing in the usual order that can be paid for now: the item itself or a part of it.
func _good_buy(u: Unit) -> String:
	var goal := Items.next_of(u, Items.build_of(u))
	return "" if goal == "" else Items.step_to(goal, u.items, u.gold)

func _tab(i: int) -> void:
	shop_tab = i
	shop_pick = ""
	game.sfx.play("click")

func _buy(id: String) -> void:
	if game.world.buy(game.me, id):
		shop_pick = ""                # on to the next thing in the build
	else:
		var why := "Go home to buy"
		if game.world.can_shop(game.me):
			why = "Not enough gold" if game.me.gold < Items.price(id, game.me.items) else "No free item slot"
		note(why, Color(1, 0.75, 0.6))

func _sell(i: int) -> void:
	if game.world.sell(game.me, i):
		game.sfx.play("gold")

func undo() -> void:
	if game.world.undo(game.me):
		shop_pick = ""
		game.sfx.play("gold")
	elif shop_open:
		note("Nothing to undo", Color(1, 0.75, 0.6), 1.0)

func _menu() -> void:
	SettingsPage.draw(self, game.get_parent(), escape, self)
