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

func toggle_shop() -> void:
	shop_open = not shop_open
	game.sfx.play("click")

func escape() -> void:
	if shop_open:
		shop_open = false
	elif result < 0:
		menu_open = not menu_open
		game.paused = menu_open

func number(e: Dictionary) -> void:
	var me := game.me
	if e.has("gold"):
		numbers.append({"pos": e.pos, "s": "+%d" % e.amount, "c": Color(1.0, 0.85, 0.35), "t": 0.0, "z": 16, "dx": 0.0})
		return
	if e.has("heal"):
		if e.v == me or e.u == me:
			numbers.append({"pos": e.v.pos, "s": "+%d" % e.amount, "c": Color(0.5, 1.0, 0.55), "t": 0.0, "z": 15, "dx": randf_range(-14, 14)})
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
	if not quick.is_empty():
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
	var x := (size.x + 700.0 if shop_open and game.me else size.x) * 0.5
	if not news.is_empty() and game.intro <= 0.0:
		var n := news[0]
		var a := clampf(minf(n.t * 6.0, (n.dur - n.t) * 3.0), 0, 1)
		var wide := serif.get_string_size(n.s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x * 0.5 + 60.0
		var dark := Color(0.05, 0.04, 0.07, 0.55 * a)
		var none := Color(dark, 0.0)
		for s: float in [-1.0, 1.0]:                       # a strip that fades out to both sides
			draw_polygon(PackedVector2Array([Vector2(x, 72), Vector2(x + s * wide, 72), Vector2(x + s * wide, 106), Vector2(x, 106)]), PackedColorArray([dark, none, none, dark]))
		txt(Vector2(x, 97), n.s, 24, Color(n.c, a), 1, serif, 6)
	if not quick.is_empty():
		txt(Vector2(x, size.y - 222), quick.s, 18, Color(quick.c, clampf((quick.dur - quick.t) * 5.0, 0, 1)), 1, font, 5)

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
	hints.tick(dt)
	_pass_news(dt)

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if game == null or game.cam == null:
		return
	begin()
	hover_slot = -1
	var t0 := Time.get_ticks_usec()
	if result >= 0 and Time.get_ticks_msec() * 0.001 >= curtain and not scores and not show_board and not menu_open:
		_paper()
		return
	_top()
	_feed()
	if game.me:
		_team()
	if game.me:
		_dock()
	else:
		txt(Vector2(size.x * 0.5, size.y - 20), "Watching bots   -   speed x%s   (+ and - to change, arrow keys to look around, Tab for scores)" % str(game.speed), 15, PAPER, 1)
	_minimap()
	_chat()
	_news()
	if game.me and not game.me.alive and result < 0:
		txt(Vector2(size.x * 0.5, size.y * 0.33), "Back in %d" % ceili(game.me.respawn_at - game.world.t), 26, Color(1, 0.8, 0.7), 1, serif, 6)
		txt(Vector2(size.x * 0.5, size.y * 0.33 + 26), "You can shop while you wait (P)", 14, DIM, 1)
	if game.me and game.me.recall_end > 0.0:
		var f := 1.0 - (game.me.recall_end - game.world.t) / World.RECALL_TIME
		var r := Rect2(size.x * 0.5 - 130, size.y - 190, 260, 12)
		bar(r, f, Color(0.95, 0.80, 0.45))
		txt(r.position + Vector2(130, -6), "Returning home", 14, PAPER, 1)
	if result >= 0 and Time.get_ticks_msec() * 0.001 < curtain and not show_board:
		txt(Vector2(size.x * 0.5, size.y * 0.26), _verdict(), 76, _verdict_hue(), 1, serif, 14)
		txt(Vector2(size.x * 0.5, size.y * 0.26 + 38), "%s's Great Oven has gone cold" % Game.TEAM[1 - game.world.winner], 20, PAPER, 1, serif, 6)
	elif show_board or result >= 0:
		_board()
	if hints.now != "" and not modal() and result < 0:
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
	draw_rect(Rect2(c.x - wide * 0.5, c.y, wide, 570), Color(0.06, 0.05, 0.08, 0.86 * a))
	draw_rect(Rect2(c.x - wide * 0.5, c.y, wide, 570), Color(BRASS, 0.8 * a), false, 1.5)
	txt(c + Vector2(0, 46), "Tonight", 34, Color(1.0, 0.82, 0.48, a), 1, serif, 7)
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
			draw_rect(r, Color(Heroes.DB[u.key].color.darkened(0.6), shade.a))
			if portraits.has(u.key):
				draw_texture_rect(portraits[u.key], r, false, shade)
			draw_rect(r, Color(1.0, 0.85, 0.5, shade.a) if u == game.me else Color(Game.TEAM_COLOR[u.team], 0.8 * shade.a), false, 3.0 if u == game.me else 1.5)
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
		return Color(0.35, 0.90, 0.40)
	if game.me == null:
		return Game.TEAM_COLOR[u.team]
	return Color(0.32, 0.62, 1.0) if u.team == game.my_team else Color(0.95, 0.28, 0.24)

func _top() -> void:
	var w := game.world
	var c := size.x * 0.5
	panel(Rect2(c - 170, 0, 340, 46))
	txt(Vector2(c - 66, 33), str(w.team_kills[0]), 26, Game.TEAM_COLOR[0], 1, serif)
	txt(Vector2(c + 66, 33), str(w.team_kills[1]), 26, Game.TEAM_COLOR[1], 1, serif)
	@warning_ignore("integer_division")
	txt(Vector2(c, 29), "%d:%02d" % [int(w.t) / 60, int(w.t) % 60], 19, PAPER, 1)
	for team in 2:
		var x := c - 162 if team == 0 else c + 162
		txt(Vector2(x, 20), "%d put out" % w.towers_down[1 - team], 11, DIM, 0 if team == 0 else 2)
		var s := ""
		if w.siren_stacks[team] > 0: s += "Song x%d " % w.siren_stacks[team]
		txt(Vector2(x, 36), s, 11, Color(0.6, 1.0, 0.8), 0 if team == 0 else 2)
		s = ""                                             # what runs out: under the panel, from the middle outwards
		if w.t < w.mountain_until[team]: s = "Lava %ds  " % int(w.mountain_until[team] - w.t)
		if w.t < w.mad_until[team]: s += "Quick hands %ds  " % int(w.mad_until[team] - w.t)
		if w.t < w.fear_until[team]: s += "Hands afraid %ds" % int(w.fear_until[team] - w.t)
		txt(Vector2(c - 12 if team == 0 else c + 12, 62), s.strip_edges(), 12, Color(1.0, 0.86, 0.45), 2 if team == 0 else 0)
	if game.me:
		draw_rect(Rect2(6, 5, 132, 46), Color(0.05, 0.05, 0.08, 0.55))
		txt(Vector2(12, 24), "%d / %d / %d" % [game.me.kills, game.me.deaths, game.me.assists], 18)
		txt(Vector2(12, 44), "%d minions   %d fps" % [game.me.cs, Engine.get_frames_per_second()], 13, DIM)

## Allies down the left edge: face, level, health and mana, and a small flame that lights when their ultimate is ready.
## Kept to a narrow strip so it hides as little of the ground as possible.
func _team() -> void:
	var w := game.world
	var y := 74.0
	for h in w.heroes:
		if h.team != game.my_team or h == game.me:
			continue
		var r := Rect2(10, y, 46, 46)
		panels.append(Rect2(7, y - 3, 52, 66))
		draw_rect(Rect2(7, y - 3, 52, 64), Color(0.05, 0.05, 0.08, 0.7))
		_face(r, h, not h.alive)
		if not h.alive:
			txt(r.get_center() + Vector2(0, 8), str(ceili(h.respawn_at - w.t)), 22, Color(1.0, 0.75, 0.65), 1)
		draw_rect(Rect2(r.end - Vector2(18, 15), Vector2(18, 15)), Color(0.05, 0.05, 0.08, 0.9))
		txt(r.end - Vector2(9, 3), str(h.level), 12, PAPER, 1, null, 0)
		bar(Rect2(10, y + 48, 46, 6), h.hp_frac() if h.alive else 0.0, Color(0.30, 0.78, 0.35) if h.hp_frac() > 0.35 else Color(0.95, 0.45, 0.25))
		bar(Rect2(10, y + 55, 46, 4), h.mana / maxf(1.0, h.max_mana) if h.alive else 0.0, Color(0.28, 0.48, 0.95))
		if h.rank(3) > 0:
			var wait := h.cd[3] - w.t
			var q := Vector2(56, y + 2)
			if wait <= 0.0 and h.alive:
				dot(q, 9.0 + sin(clock * 5.0) * 1.0, Color(1.0, 0.75, 0.3, 0.30))
				dot(q, 6.0, Color(0.05, 0.05, 0.08, 0.95))
				dot(q, 4.5, Color(1.0, 0.82, 0.42))
			elif wait > 0.0:
				dot(q, 9.0, Color(0.05, 0.05, 0.08, 0.9))
				txt(q + Vector2(0, 4), str(ceili(wait)), 10, DIM, 1, null, 0)
		y += 70.0

func _face(r: Rect2, u: Unit, gray := false) -> void:
	draw_rect(r, Heroes.DB[u.key].color.darkened(0.65))
	if portraits.has(u.key):
		draw_texture_rect(portraits[u.key], r, false, Color(0.4, 0.4, 0.45) if gray else Color.WHITE)
	draw_rect(r, _hue(u), false, 1.5)

func _feed() -> void:
	var y := 58.0
	for f in feed:
		var a := clampf(7.0 - f.t, 0, 1)
		var x := size.x - 190.0
		draw_rect(Rect2(x, y, 180, 32), Color(0.05, 0.05, 0.08, 0.7 * a))
		if f.u:
			_face(Rect2(x + 4, y + 2, 28, 28), f.u)
		else:
			txt(Vector2(x + 6, y + 21), "Oven" if f.by and f.by.kind == Unit.Kind.TOWER else "The city", 13)
		txt(Vector2(x + 90, y + 21), "felled" + ("  +%d" % f.n if f.n > 0 else ""), 13, Color(1, 0.85, 0.6, a), 1)
		_face(Rect2(x + 148, y + 2, 28, 28), f.v, true)
		y += 36.0

func _chat() -> void:
	var y := size.y - 170.0
	for i in range(chat_lines.size() - 1, -1, -1):
		var l := chat_lines[i]
		var a := clampf(9.0 - l.t, 0, 1)
		txt(Vector2(14, y), l.name + ":", 14, Color(0.5, 1.0, 0.6, a) if l.me else Color(0.55, 0.78, 1.0, a))
		txt(Vector2(20 + font.get_string_size(l.name + ":", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, y), l.s, 14, Color(1, 1, 1, a))
		y -= 20.0

func _dock() -> void:
	var u := game.me
	var w := game.world
	var c := size.x * 0.5
	var r := Rect2(c - 400, size.y - 118, 800, 118)
	panel(r)
	var hc: Color = Heroes.DB[u.key].color
	# portrait, level, experience
	var pr := Rect2(r.position + Vector2(10, 10), Vector2(86, 86))
	_face(pr, u, not u.alive)
	bar(Rect2(pr.position + Vector2(0, 90), Vector2(86, 6)), u.xp / w.xp_needed(u.level) if u.level < World.MAX_LEVEL else 1.0, Color(0.75, 0.55, 1.0))
	dot(pr.end - Vector2(8, 8), 14, INK)
	txt(pr.end - Vector2(8, 2), str(u.level), 15, PAPER, 1)
	# stats
	var st := [["Attack", roundi(u.ad)], ["Ability", roundi(u.ap)], ["Armor", roundi(u.armor)], ["Resist", roundi(u.mr)], ["Speed", roundi(u.ms_now * 100)], ["Rate", "%.2f" % u.aspd_now]]
	for i in 6:
		@warning_ignore("integer_division")
		var q := r.position + Vector2(106 + (i / 3) * 74, 28 + (i % 3) * 24)
		txt(q, st[i][0], 10, DIM, 0, null, 0)
		txt(q + Vector2(38, 1), str(st[i][1]), 13, PAPER, 0, null, 0)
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
			txt(br.get_center() + Vector2(0, 7), ("%d" % ceili(left)) if left > 1.0 else "%.1f" % left, 19, Color.WHITE, 1)
		draw_rect(br, Color.WHITE if u.next_slot == i else (BRASS if ok else Color(0.3, 0.3, 0.33)), false, 2.0)   # white: pressed early, about to happen
		txt(br.position + Vector2(4, 14), names[i], 12, PAPER)
		if i < 4:
			for k in (3 if i == 3 else 5):
				draw_rect(Rect2(br.position + Vector2(4 + k * 10, s + 3), Vector2(7, 4)), Color(1.0, 0.82, 0.4) if k < u.ranks[i] else Color(0.25, 0.25, 0.28))
			if u.can_rank(i):
				var up := Rect2(br.position + Vector2(s * 0.5 - 14, -36 - absf(sin(clock * 4.0)) * 3.0), Vector2(28, 26))
				panels.append(up)
				button(up, "+", _rank.bind(i), true, 20)
		if br.has_point(mouse()):
			hover_slot = i
			tip = {"title": a.name + ("  (rank %d)" % u.rank(i) if i < 4 else ""), "body": ability_text(u.key, i, u), "pos": Vector2(br.get_center().x, r.position.y), "right": "%d mana   %.0fs" % [Heroes.val(a.mana, maxi(1, u.rank(i))), Heroes.val(a.cd, maxi(1, u.rank(i))) * 100.0 / (100.0 + (u.haste if i < 4 else 0.0))]}
	# bars
	var hb := Rect2(r.position + Vector2(262, 84), Vector2(338, 14))
	bar(hb, u.hp / maxf(u.max_hp, u.hp + u.shield), Color(0.30, 0.78, 0.35))
	if u.shield > 1.0:
		var tot := maxf(u.max_hp, u.hp + u.shield)
		draw_rect(Rect2(hb.position + Vector2(hb.size.x * u.hp / tot, 0), Vector2(hb.size.x * u.shield / tot, hb.size.y)), Color(0.9, 0.9, 0.95, 0.9))
	txt(hb.get_center() + Vector2(0, 5), "%d / %d" % [u.hp, u.max_hp], 12, Color.WHITE, 1)
	if u.hp < u.max_hp and u.alive:
		txt(Vector2(hb.end.x - 5, hb.end.y - 3), "+%.1f" % u.hreg, 11, Color(0.80, 1.0, 0.80, 0.9), 2)
	var mb := Rect2(hb.position + Vector2(0, 16), Vector2(338, 11))
	bar(mb, u.mana / u.max_mana, Color(0.28, 0.48, 0.95))
	txt(mb.get_center() + Vector2(0, 4), "%d / %d" % [u.mana, u.max_mana], 10, Color.WHITE, 1)
	if u.mana < u.max_mana and u.alive:
		txt(Vector2(mb.end.x - 5, mb.end.y - 2), "+%.1f" % u.mreg, 10, Color(0.80, 0.90, 1.0, 0.9), 2)
	# items and gold
	for i in 6:
		@warning_ignore("integer_division")
		var ir := Rect2(r.position + Vector2(616 + (i % 3) * 42, 10 + (i / 3) * 42), Vector2(38, 38))
		if i < u.items.size():
			stamp(ir, "item_icon", [u.items[i]])
			if ir.has_point(mouse()):
				tip = {"title": Items.DB[u.items[i]].name, "body": Items.describe(u.items[i]), "pos": Vector2(ir.get_center().x, r.position.y)}
		else:
			draw_rect(ir, Color(0.1, 0.1, 0.13))
		draw_rect(ir, Color(0.4, 0.34, 0.26), false, 1.0)
	var can := w.can_shop(u)
	button(Rect2(r.position + Vector2(616, 94), Vector2(122, 20)), "%d gold  (P)" % int(u.gold), toggle_shop, shop_open or (can and int(clock * 2) % 2 == 0 and u.gold > 900), 13)
	var pd: Dictionary = Heroes.DB[u.key].passive
	if pr.has_point(mouse()):
		tip = {"title": pd.name + "  (passive)", "body": pd.desc + "\n\nPractice: " + Heroes.DB[u.key].trick, "pos": Vector2(pr.get_center().x, r.position.y)}
	txt(r.position + Vector2(748, 30), "Recall", 11, DIM)
	button(Rect2(r.position + Vector2(746, 36), Vector2(44, 30)), "B", func() -> void: w.cmd_recall(u), u.recall_end > 0.0)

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
	map_rect = Rect2(size - ms - Vector2(8, 8), ms)
	panel(map_rect.grow(4))
	draw_texture_rect(map_tex, map_rect, false)
	if game.me and fog_shade:
		draw_texture_rect(fog_shade, map_rect, false)
	var k := ms / Vector2(GameMap.W, GameMap.H)
	for sc in w.scooters:
		if sc.s > 0.0:
			draw_circle(map_rect.position + sc.pos * k, 2.2, Color(1.0, 0.86, 0.3))
	for l in w.cafes:
		var p: Vector2 = map_rect.position + l.pos * k
		dot(p, 3.6, Color(0, 0, 0, 0.7))
		dot(p, 2.6, Game.TEAM_COLOR[l.team] if l.team >= 0 else Color(0.45, 0.45, 0.48))
	for c in w.camps:
		if w.t >= c.at and c.unit != null:
			var p: Vector2 = map_rect.position + c.pos * k
			var boss: bool = c.side == 2
			draw_circle(p, 5.0 if boss else 2.0, Color(0.55, 1.0, 0.7) if c.type == "siren" else (Color(0.6, 0.8, 1.0) if c.type == "mountain" else Color(0.85, 0.75, 0.4)))
	if w.lotto.lane >= 0:
		tile(map_rect.position + World.LOTTO_SPOTS[w.lotto.lane] * k, 9.0 + 1.5 * sin(w.t * 6.0) * float(not w.lotto.open), w.lotto.n)
	for side in 2:
		if w.baskets.pair >= 0 and w.baskets.left[side]:
			var p: Vector2 = map_rect.position + World.basket_spot(w.baskets.pair, side) * k
			draw_circle(p, 4.6, Color(0, 0, 0, 0.7))
			draw_circle(p, 3.6, Color(0.86, 0.60, 0.28))
			draw_circle(p, 1.9, Color(1.0, 0.95, 0.85))
	for x: Dictionary in w.taxis:
		var p: Vector2 = map_rect.position + w.taxi_at(x) * k
		draw_rect(Rect2(p - Vector2(4.0, 2.6), Vector2(8.0, 5.2)), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(p - Vector2(3.0, 1.6), Vector2(6.0, 3.2)), Color(1.0, 0.80, 0.16))
	if w.order.spot >= 0:
		pizza(map_rect.position + World.ORDER_SPOTS[w.order.spot] * k, 7.5 + sin(w.t * 5.0))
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
		if h.alive and game.shown(h):
			var p := map_rect.position + h.pos * k
			_face(Rect2(p - Vector2(8, 8), Vector2(16, 16)), h)
	for g in pings:
		draw_arc(map_rect.position + g.pos * k, 4.0 + fmod(g.t * 14.0, 14.0), 0, TAU, 20, Color(0.5, 0.95, 1.0), 2.0)
	var tl := game.ground_at(Vector2.ZERO)
	var br := game.ground_at(size)
	var vr := Rect2(map_rect.position + Vector2(game.ground_at(Vector2(0, size.y * 0.5)).x, tl.y) * k, Vector2(game.ground_at(Vector2(size.x, size.y * 0.5)).x - game.ground_at(Vector2(0, size.y * 0.5)).x, br.y - tl.y) * k)
	draw_rect(vr.abs().intersection(map_rect), Color(1, 1, 1, 0.6), false, 1.0)

## A first-time explanation, low on the left where nothing else lives.
func _hint() -> void:
	var a := clampf(minf(hints.age * 4.0, (Hints.SHOW - hints.age) * 2.0), 0.0, 1.0)
	var l: Array = Hints.TEXT[hints.now]
	var h := font.get_multiline_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, 316, 14).y
	var r := Rect2(20.0 - 30.0 * (1.0 - a), size.y - 340.0 - h, 348, h + 48.0)
	panel(r, Color(INK, 0.90 * a), Color(BRASS, a), false)
	txt(r.position + Vector2(16, 26), l[0], 17, Color(BRASS.lightened(0.25), a), 0, serif)
	wrap_text(r.position + Vector2(16, 47), l[1], 316, 14, Color(PAPER, a))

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

func _board() -> void:
	var w := game.world
	var r := Rect2(size.x * 0.5 - 430, size.y * 0.5 - 235 - (30 if result >= 0 else 0), 860, 456 if result < 0 else 536)
	panel(r, Color(0.06, 0.06, 0.1, 0.96))
	if result >= 0:
		txt(r.position + Vector2(430, -24), _verdict(), 58, _verdict_hue(), 1, serif, 10)
	for team in 2:
		var y := r.position.y + 28 + team * 200
		txt(Vector2(r.position.x + 20, y), Game.TEAM[team], 18, Game.TEAM_COLOR[team], 0, serif)
		for i in 5:
			txt(Vector2(r.position.x + [330, 420, 490, 570, 660][i], y), ["K / D / A", "Minions", "Gold", "Damage", "Items"][i], 12, DIM, 1 if i < 4 else 0)
		y += 12
		for h in w.heroes:
			if h.team != team:
				continue
			if h == game.me:
				draw_rect(Rect2(r.position.x + 12, y, 836, 32), Color(1, 1, 1, 0.07))
			_face(Rect2(r.position.x + 18, y + 2, 28, 28), h, not h.alive)
			txt(Vector2(r.position.x + 56, y + 21), "%d" % h.level, 14, BRASS)
			txt(Vector2(r.position.x + 82, y + 21), h.name + ("" if h.alive else "   (%d)" % ceili(h.respawn_at - w.t)), 15, PAPER if h.alive else DIM)
			txt(Vector2(r.position.x + 330, y + 21), "%d / %d / %d" % [h.kills, h.deaths, h.assists], 14, PAPER, 1)
			txt(Vector2(r.position.x + 420, y + 21), str(h.cs), 14, PAPER, 1)
			txt(Vector2(r.position.x + 490, y + 21), str(int(h.gold_earned)) if game.me == null or team == game.my_team or result >= 0 else "-", 14, PAPER, 1)
			txt(Vector2(r.position.x + 570, y + 21), str(int(h.dmg_heroes)), 14, PAPER, 1)
			for i in h.items.size():
				stamp(Rect2(r.position.x + 660 + i * 31, y + 2, 28, 28), "item_icon", [h.items[i]])
			y += 33
	if result >= 0:
		if prizes.is_empty():
			prizes = _prizes()
		for i in prizes.size():
			var q := r.position + Vector2(20 + i * 276.0, 414)
			card(Rect2(q, Vector2(268, 60)))
			_face(Rect2(q + Vector2(6, 6), Vector2(48, 48)), prizes[i].u, false)
			txt_fit(q + Vector2(64, 25), prizes[i].title, 196, 15, Color(1.0, 0.85, 0.45), serif)
			txt_fit(q + Vector2(64, 46), prizes[i].why, 198, 12)
		if painted:
			txt(r.position + Vector2(20, 511), "New on the stall: %s, painted" % game.me.name, 15, Color(1.0, 0.85, 0.45), 0, serif)
		button(Rect2(r.position + Vector2(330, 490), Vector2(200, 32)), "Back to menu", func() -> void: leave.emit(), true)
		button(Rect2(r.position + Vector2(640, 490), Vector2(200, 32)), "Tomorrow's paper", func() -> void: scores = false)

var prizes: Array[Dictionary] = []
var painted := false          # first win with this hero: their figure on the stall gets its paint

## title, reason, what is counted, how many it takes
const PRIZES := [["Lives by the dream book", "drew %d numbers", "lotto", 2], ["Employee of the month", "delivered %d pizzas", "order", 2], ["Never looks both ways", "met %d scooters", "bonk", 2],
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
			out.append({"u": best, "title": k[0], "why": best.name + ": " + k[1] % most})
		if out.size() == 3:
			break
	return out

func _shop() -> void:
	var u := game.me
	var w := game.world
	var r := Rect2(60, 70, 640, size.y - 260)
	panel(r, Color(0.07, 0.07, 0.1, 0.97))
	var can := w.can_shop(u)
	txt(r.position + Vector2(20, 30), "The Corner Shop", 22, BRASS, 0, serif)
	txt(r.position + Vector2(620, 28), "%d gold" % int(u.gold), 18, Color(1, 0.85, 0.4), 2)
	txt(r.position + Vector2(620 - font.get_string_size("%d gold" % int(u.gold), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x - 18, 28), "" if can else "Go home to buy (B)", 13, Color(1, 0.6, 0.5), 2)
	var tabs := ["Your build", "Attack", "Magic", "Defense", "Basics", "Parts"]
	for i in 6:
		button(Rect2(r.position + Vector2(20 + i * 101, 44), Vector2(97, 26)), tabs[i], _tab.bind(i), shop_tab == i, 13)
	var ids: Array = []
	match shop_tab:
		0:
			_build_path(r, u, can)
		5: ids = Items.DB.keys().filter(func(k: String) -> bool: return Items.is_part(k) and not Items.DB[k].has("starter"))
		4: ids = Items.DB.keys().filter(func(k: String) -> bool: return k.begins_with("boots") or Items.DB[k].has("starter"))
		_:
			var want: Array = [["ad", "aspd"], ["ap"], ["armor", "mr", "hp"]][shop_tab - 1]
			ids = Items.DB.keys().filter(func(k: String) -> bool:
				if Items.is_part(k) or k.begins_with("boots"):
					return false
				for s: String in want:
					if Items.DB[k].stats.has(s):
						return shop_tab != 3 or not (Items.DB[k].stats.has("ad") or Items.DB[k].stats.has("ap"))
				return false)
	@warning_ignore("integer_division")
	var rows := (ids.size() + 1) / 2
	var tall := clampf((r.size.y - 84 - 56) / maxf(1.0, rows) - 5.0, 44.0, 72.0)
	var good := _good_buy(u) if can else ""
	for i in ids.size():
		var id: String = ids[i]
		@warning_ignore("integer_division")
		var q := r.position + Vector2(20 + (i % 2) * 303, 84 + (i / 2) * (tall + 5.0))
		var ir := Rect2(q, Vector2(297, tall))
		if ir.end.y > r.end.y - 8:
			break
		var cost := Items.price(id, u.items)
		var afford := can and u.gold >= cost
		var hov := ir.has_point(mouse())
		var pic := tall - 8.0
		var tx := q.x + pic + 13.0
		draw_rect(ir, Color(0.22, 0.18, 0.14) if hov else Color(0.12, 0.12, 0.15))
		draw_rect(ir, Color(1.0, 0.85, 0.4) if id == good else (BRASS if afford else Color(0.28, 0.27, 0.28)), false, 2.4 if id == good else 1.2)
		item_icon(Rect2(q + Vector2(4, 4), Vector2(pic, pic)), id, afford or u.items.has(id))
		txt(Vector2(tx, q.y + 18), Items.DB[id].name + ("  (owned)" if u.items.has(id) else ""), 14, PAPER if afford or hov else Color(0.76, 0.74, 0.71))
		if tall > 58.0:
			txt(Vector2(tx, q.y + 35), _in_short(id, ir.end.x - tx - 6.0), 11, DIM)
		txt(Vector2(tx, ir.end.y - 9), str(cost), 14, Color(1, 0.85, 0.4) if u.gold >= cost else Color(0.85, 0.48, 0.42))
		if id == good:
			txt(Vector2(tx + 44, ir.end.y - 9), "a good buy now", 11, Color(1.0, 0.85, 0.4))
		var from := ""
		var parts: Array = Items.DB[id].get("from", [])
		var had := u.items.duplicate()
		for k in parts.size():                               # what it is made of; bright if you have it already
			var c: String = parts[k]
			from += ("\nMade of: " if from == "" else ", ") + Items.DB[c].name
			var got := had.has(c)
			had.erase(c)
			item_icon(Rect2(ir.end - Vector2((parts.size() - k) * 24.0 + 2.0, 26.0), Vector2(21, 21)), c, got)
		if hov:
			tip = {"title": Items.DB[id].name, "body": Items.describe(id) + from, "pos": Vector2(60 + 640 + 175, ir.position.y), "right": str(cost)}
		hot(ir, _buy.bind(id))
	txt(Vector2(r.position.x + 20, r.end.y - 14), "Click any picture to buy it.  Right-click below to sell for 70%.", 12, DIM)
	for i in u.items.size():
		var ir := Rect2(r.position.x + 366 + i * 43, r.end.y - 46, 38, 38)
		stamp(ir, "item_icon", [u.items[i]])
		draw_rect(ir, BRASS, false, 1.0)
		if ir.has_point(mouse()):
			tip = {"title": Items.DB[u.items[i]].name, "body": Items.describe(u.items[i]), "pos": Vector2(60 + 640 + 175, ir.position.y), "right": "sell %d" % int(Items.DB[u.items[i]].cost * 0.7)}
		hot(ir, func() -> void: pass, _sell.bind(i))

## The stats of an item on one line, as many as fit.
func _in_short(id: String, width: float) -> String:
	var s := ""
	for line in Items.describe(id).split("\n"):
		if not line.begins_with("+"):
			break
		var longer := line if s == "" else s + ", " + line.trim_prefix("+")
		if font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > width:
			break
		s = longer
	return s

## One row for each item of the usual build, in order: the item, what is still to pay, and the parts it is made of. Every piece can be bought here.
func _build_path(r: Rect2, u: Unit, can: bool) -> void:
	var build := Items.build_of(u)
	var goal := Items.next_of(u, build)
	var good := _good_buy(u) if can else ""
	var rows := build.filter(func(k: String) -> bool: return k != "boots")
	if u.level > 1 or not u.items.is_empty():
		rows = rows.filter(func(k: String) -> bool: return not Items.DB[k].has("starter") or u.items.has(k))
	var tall := clampf((r.size.y - 84 - 56) / rows.size() - 5.0, 48.0, 74.0)
	for i in rows.size():
		var id: String = rows[i]
		var q := r.position + Vector2(20, 84 + i * (tall + 5.0))
		var row := Rect2(q, Vector2(600, tall))
		var own := u.items.has(id)
		draw_rect(row, Color(0.20, 0.16, 0.12) if id == goal else Color(0.12, 0.12, 0.15))
		draw_rect(row, Color(1.0, 0.85, 0.4) if id == goal else Color(0.28, 0.27, 0.28), false, 1.8 if id == goal else 1.0)
		var pic := tall - 10.0
		_piece(Rect2(q + Vector2(5, 5), Vector2(pic, pic)), id, u, own, can, id == good, false)
		var tx := q.x + pic + 15.0
		txt(Vector2(tx, q.y + 19), Items.DB[id].name, 14, PAPER if not own else Color(0.62, 0.86, 0.60))
		if tall > 56.0:
			txt(Vector2(tx, q.y + 35), _in_short(id, 285.0 - pic), 11, DIM)
		var left := Items.price(id, u.items)
		if own:
			txt(Vector2(tx, row.end.y - 9), "yours", 13, Color(0.62, 0.86, 0.60))
		else:
			txt(Vector2(tx, row.end.y - 9), str(left), 14, Color(1, 0.85, 0.4) if u.gold >= left else Color(0.85, 0.48, 0.42))
			if left < int(Items.DB[id].cost):
				txt(Vector2(tx + 40, row.end.y - 9), "of %d" % Items.DB[id].cost, 11, DIM)
			elif id == goal:
				txt(Vector2(tx + 40, row.end.y - 9), "next", 11, Color(1.0, 0.85, 0.4))
		var parts: Array = Items.DB[id].get("from", [])
		var had: Array = [] if own else u.items.duplicate()
		var x := q.x + 322.0
		for k in parts.size():
			var c: String = parts[k]
			var have := had.has(c)
			had.erase(c)
			if k > 0:
				txt(Vector2(x - 9, q.y + tall * 0.5 + 5), "+", 15, DIM, 1)
			_piece(Rect2(x, q.y + 5, 34, 34), c, u, have or own, can, c == good and id == goal, true)
			txt(Vector2(x + 17, row.end.y - 5), str(Items.DB[c].cost), 11, DIM, 1)
			var y := x + 38.0
			for d: String in Items.DB[c].get("from", []):
				var got := had.has(d)
				had.erase(d)
				_piece(Rect2(y, q.y + 11, 24, 24), d, u, got or have or own, can, d == good and id == goal, true)
				txt(Vector2(y + 12, row.end.y - 5), str(Items.DB[d].cost), 10, DIM, 1)
				y += 27.0
			x = y + 16.0

## A picture of an item that can be pointed at and bought.
func _piece(b: Rect2, id: String, u: Unit, own: bool, can: bool, good: bool, small: bool) -> void:
	var left := Items.price(id, u.items)
	item_icon(b, id, own or (can and u.gold >= left))
	var c := Color(0.45, 0.80, 0.45) if own else (Color(1.0, 0.85, 0.4) if good else (BRASS if can and u.gold >= left else Color(0.28, 0.27, 0.28)))
	draw_rect(b, c, false, 2.4 if good or own else 1.2)
	if b.has_point(mouse()):
		draw_rect(b, Color(1, 1, 1, 0.14))
		tip = {"title": Items.DB[id].name, "body": Items.describe(id) + ("\nClick to buy" if can and u.gold >= left and small else ""), "pos": Vector2(60 + 640 + 175, b.position.y), "right": str(left)}
	hot(b, _buy.bind(id))

## The next thing in the usual order that can be paid for now: the item itself or a part of it.
func _good_buy(u: Unit) -> String:
	var goal := Items.next_of(u, Items.build_of(u))
	return "" if goal == "" else Items.step_to(goal, u.items, u.gold)

func _tab(i: int) -> void:
	shop_tab = i
	game.sfx.play("click")

func _buy(id: String) -> void:
	if not game.world.buy(game.me, id):
		var why := "Go home to buy"
		if game.world.can_shop(game.me):
			why = "Not enough gold" if game.me.gold < Items.price(id, game.me.items) else "No free item slot"
		note(why, Color(1, 0.75, 0.6))

func _sell(i: int) -> void:
	if game.world.sell(game.me, i):
		game.sfx.play("gold")

func _menu() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.5))
	var r := Rect2(size.x * 0.5 - 330, size.y * 0.5 - 220, 660, 440)
	panel(r, Color(0.07, 0.07, 0.1, 0.98))
	txt(r.position + Vector2(330, 42), "Paused", 28, BRASS, 1, serif)
	var keys := [["Right click", "move / attack"], ["Q W E R", "abilities"], ["Ctrl + Q W E R", "learn an ability"], ["D / F", "blink / mend"], ["A, then click", "attack-move"], ["X", "attack-move at the pointer"], ["S", "stop"], ["B", "return home"], ["P", "shop"], ["G or Alt + click", "call allies to a spot"], ["Space", "center on yourself"], ["Y", "lock / unlock camera"], ["Tab", "scores"], ["Mouse wheel", "zoom"], ["1 2 3 4", "speak with your hands"]]
	for i in keys.size():
		txt(r.position + Vector2(40, 78 + i * 20), keys[i][0], 14, BRASS)
		txt(r.position + Vector2(180, 78 + i * 20), keys[i][1], 14)
	var x := r.position.x + 400
	var s := game.settings
	button(Rect2(x, r.position.y + 70, 220, 34), "Resume", escape, true)
	button(Rect2(x, r.position.y + 114, 220, 30), "Cast on: %s" % ("key release" if s.get("cast_on_release", false) else "key press"), _flip.bind("cast_on_release"), false, 13)
	button(Rect2(x, r.position.y + 150, 220, 30), "Edge scrolling: %s" % ("on" if s.get("edge_pan", true) else "off"), _flip.bind("edge_pan"), false, 13)
	button(Rect2(x, r.position.y + 186, 220, 30), "Sound: %d%%" % roundi(s.get("sound", 0.8) * 100), _step.bind("sound"), false, 13)
	button(Rect2(x, r.position.y + 222, 220, 30), "Music: %d%%" % roundi(s.get("music", 0.4) * 100), _step.bind("music"), false, 13)
	button(Rect2(x, r.position.y + 258, 220, 30), "Graphics: %s" % Menu.GRAPHICS[int(s.get("quality", 1))], _graphics, false, 13)
	button(Rect2(x, r.position.y + 330, 220, 30), "Hints: %s" % ("on" if s.get("hints", true) else "off"), _hints, false, 13)
	button(Rect2(x, r.position.y + 294, 220, 30), "Camera kick on hits: %s" % ("on" if s.get("camera_kick", true) else "off"), _flip.bind("camera_kick"), false, 13)
	button(Rect2(x, r.position.y + 370, 220, 34), "Leave match", func() -> void: leave.emit())

## Off, or on and told from the beginning again.
func _hints() -> void:
	game.settings["hints"] = not game.settings.get("hints", true)
	game.settings["seen"] = []
	hints.now = ""
	game.sfx.play("click")

func _graphics() -> void:
	game.settings.quality = (int(game.settings.get("quality", 1)) + 1) % 3
	game.scenery.restyle(game.settings.quality)
	game.sfx.play("click")

func _flip(k: String) -> void:
	game.settings[k] = not game.settings.get(k, k in ["edge_pan", "camera_kick"])
	game.sfx.play("click")

func _step(k: String) -> void:
	game.settings[k] = fposmod(snappedf(game.settings.get(k, 0.8 if k == "sound" else 0.4) + 0.2, 0.2), 1.2)
	game.sfx.set_levels(game.settings.get("sound", 0.8), game.settings.get("music", 0.4))
	game.sfx.play("click")
