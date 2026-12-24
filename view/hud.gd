class_name Hud extends Ui
## Everything on screen during a match.
var game: MatchView
var numbers: Array[Dictionary] = []
var feed: Array[Dictionary] = []
var chat_lines: Array[Dictionary] = []
var banner: Dictionary = {}
var pings: Array[Dictionary] = []
var show_board := false
var shop_open := false
var shop_tab := 0
var menu_open := false
var result := -1
var hover_slot := -1
var map_tex: ImageTexture
var map_rect := Rect2()
var portraits: Dictionary = {}
var clock := 0.0
var gold_flash := 0.0

signal leave

func _ready() -> void:
	var m := game.world.map
	var img := Image.create_empty(GameMap.W, GameMap.H, false, Image.FORMAT_RGB8)
	for y in GameMap.H:
		for x in GameMap.W:
			var i := y * GameMap.W + x
			var south := clampf((y - 38.0) / 24.0, 0.0, 1.0)
			var c := Color(0.10, 0.08, 0.08).lerp(Color(0.05, 0.10, 0.09), south)
			if m.walk[i]: c = Color(0.40, 0.29, 0.16).lerp(Color(0.18, 0.31, 0.22), south)
			if m.road[i]: c = Color(0.55, 0.50, 0.44)
			if m.water[i]: c = Color(0.17, 0.38, 0.44)
			if m.reeds[i]: c = c.darkened(0.35)
			img.set_pixel(x, y, c)
	map_tex = ImageTexture.create_from_image(img)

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
	banner = {"s": s, "c": c, "t": 0.0, "dur": dur}

func chat(u: Unit, s: String) -> void:
	chat_lines.append({"name": u.name if u else "", "s": s, "t": 0.0, "me": u == game.me})
	if chat_lines.size() > 6:
		chat_lines.pop_front()

func ping(p: Vector2) -> void:
	pings.append({"pos": p, "t": 0.0})

func show_result(won: bool) -> void:
	result = 1 if won else 0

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
	for l: Array in [numbers, feed, chat_lines, pings]:
		for n: Dictionary in l:
			n.t += dt
	numbers = numbers.filter(func(n: Dictionary) -> bool: return n.t < 0.95)
	feed = feed.filter(func(n: Dictionary) -> bool: return n.t < 7.0)
	chat_lines = chat_lines.filter(func(n: Dictionary) -> bool: return n.t < 9.0)
	pings = pings.filter(func(n: Dictionary) -> bool: return n.t < 3.0)
	if not banner.is_empty():
		banner.t += dt
		if banner.t > banner.dur:
			banner = {}

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if game == null or game.cam == null:
		return
	begin()
	hover_slot = -1
	var t0 := Time.get_ticks_usec()
	_bars()
	for n in numbers:
		var p: Vector2 = game.screen_of(n.pos, 1.8) + Vector2(n.dx, -46.0 * n.t - 8.0)
		txt(p, n.s, n.z, Color(n.c.r, n.c.g, n.c.b, clampf(2.2 - n.t * 2.3, 0, 1)), 1)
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
	if not banner.is_empty():
		var a := clampf(minf(banner.t * 6.0, (banner.dur - banner.t) * 3.0), 0, 1)
		txt(Vector2(size.x * 0.5, size.y * 0.21), banner.s, 32, Color(banner.c.r, banner.c.g, banner.c.b, a), 1, serif, 7)
	if game.me and not game.me.alive and result < 0:
		txt(Vector2(size.x * 0.5, size.y * 0.33), "Back in %d" % ceili(game.me.respawn_at - game.world.t), 26, Color(1, 0.8, 0.7), 1, serif, 6)
		txt(Vector2(size.x * 0.5, size.y * 0.33 + 26), "You can shop while you wait (P)", 14, DIM, 1)
	if game.me and game.me.recall_end > 0.0:
		var f := 1.0 - (game.me.recall_end - game.world.t) / World.RECALL_TIME
		var r := Rect2(size.x * 0.5 - 130, size.y - 190, 260, 12)
		bar(r, f, Color(0.95, 0.80, 0.45))
		txt(r.position + Vector2(130, -6), "Returning home", 14, PAPER, 1)
	if show_board or result >= 0:
		_board()
	if shop_open and game.me:
		_shop()
	if menu_open:
		_menu()
	draw_tip()
	game.cost["hud"] = lerpf(game.cost.get("hud", 0.0), Time.get_ticks_usec() - t0, 0.05)

func _hue(u: Unit) -> Color:
	if u.team == 2:
		return Color(0.95, 0.70, 0.30)
	if u == game.me:
		return Color(0.35, 0.90, 0.40)
	if game.me == null:
		return Game.TEAM_COLOR[u.team]
	return Color(0.32, 0.62, 1.0) if u.team == game.my_team else Color(0.95, 0.28, 0.24)

var lift: Dictionary = {}      # how far each hero's bar is raised to clear the ones in front

## Stacks the bars of heroes standing together, nearest at the bottom, sliding rather than jumping.
func _lift_bars() -> void:
	var list: Array = []
	for u: Unit in game.world.heroes:
		if u.alive and game.shown(u):
			list.append([game.screen_of(u.prev.lerp(u.pos, clampf(game.acc / World.DT, 0, 1)), 2.8), u])
		else:
			lift.erase(u.id)
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y > b[0].y)
	var taken: Array[Rect2] = []
	for e: Array in list:
		var r := Rect2(e[0] - Vector2(54, 28), Vector2(108, 32))
		var y0 := r.position.y
		for i in 5:
			var hit := false
			for t in taken:
				if t.intersects(r):
					r.position.y = t.position.y - r.size.y - 1.0
					hit = true
			if not hit:
				break
		taken.append(r)
		var id: int = e[1].id
		lift[id] = lerpf(lift.get(id, 0.0), y0 - r.position.y, 0.18)

func _bars() -> void:
	_lift_bars()
	var view := Rect2(Vector2(-60, -40), size + Vector2(120, 80))
	for l: Array in [game.world.minions, game.world.monsters, game.world.structures, game.world.heroes]:
		for u: Unit in l:
			if not u.alive or not game.shown(u):
				continue
			var hero := u.kind == Unit.Kind.HERO
			if not hero and u.kind != Unit.Kind.MINION and u.hp >= u.max_hp and u.kind != Unit.Kind.TOWER and u.kind != Unit.Kind.CORE:
				continue
			var h := 2.8 if hero else (1.5 if u.kind == Unit.Kind.MINION else (7.0 if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE else (4.6 if u.radius > 1.4 else 1.9)))
			var pos := u.prev.lerp(u.pos, clampf(game.acc / World.DT, 0, 1)) if u.kind != Unit.Kind.TOWER else u.pos
			var p := game.screen_of(pos, h)
			if not view.has_point(p):
				continue
			var c := _hue(u)
			if not hero:
				var w := 34.0 if u.kind == Unit.Kind.MINION else 92.0
				var r := Rect2(p - Vector2(w * 0.5, 3), Vector2(w, 4.5 if u.kind == Unit.Kind.MINION else 7.0))
				bar(r, u.hp_frac(), c.darkened(0.1))
				if u.kind == Unit.Kind.MINION and game.me and u.team != game.my_team and u.hp <= game.me.ad * 100.0 / (100.0 + u.armor):
					draw_rect(r.grow(1.5), Color(1, 0.95, 0.7), false, 1.5)   # one hit will finish it
				if u.name != "" and u.kind == Unit.Kind.MONSTER:
					txt(p - Vector2(0, 8), u.name, 13, PAPER, 1)
				continue
			p.y -= lift.get(u.id, 0.0)
			var w2 := 86.0
			var r2 := Rect2(p - Vector2(w2 * 0.5 - 9, 12), Vector2(w2, 10))
			var total := maxf(u.max_hp, u.hp + u.shield)
			draw_rect(r2.grow(1.5), Color(0, 0, 0, 0.8))
			bar(r2, u.hp / total, c)
			if u.shield > 1.0:
				draw_rect(Rect2(r2.position + Vector2(w2 * u.hp / total, 0), Vector2(w2 * u.shield / total, 10)), Color(0.92, 0.92, 0.95))
			var k := 200.0
			while k < total:
				draw_line(r2.position + Vector2(w2 * k / total, 0), r2.position + Vector2(w2 * k / total, 5), Color(0, 0, 0, 0.55), 1.0)
				k += 200.0
			bar(Rect2(r2.position + Vector2(0, 11), Vector2(w2, 3)), u.mana / maxf(1, u.max_mana), Color(0.35, 0.55, 1.0))
			var lv := Rect2(r2.position + Vector2(-19, -1), Vector2(18, 16))
			draw_rect(lv, Color(0.08, 0.08, 0.12, 0.95))
			txt(lv.get_center() + Vector2(0, 5), str(u.level), 12, PAPER, 1, null, 0)
			txt(r2.position + Vector2(w2 * 0.5, -5), u.name, 12, Color(1, 1, 1, 0.9), 1)
			var note := ""
			if u.stunned(game.world.t): note = "STUNNED"
			elif u.rooted(game.world.t): note = "ROOTED"
			elif u.recall_end > 0.0: note = "returning"
			if note != "":
				txt(r2.position + Vector2(w2 * 0.5, -19), note, 12, Color(1, 0.9, 0.4), 1)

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
		txt(Vector2(x, 20), "%d towers" % w.towers_down[1 - team], 11, DIM, 0 if team == 0 else 2)
		var s := ""
		if w.mire_stacks[team] > 0: s += "Mire x%d " % w.mire_stacks[team]
		if w.t < w.king_until[team]: s += "King %ds" % int(w.king_until[team] - w.t)
		txt(Vector2(x, 36), s, 11, Color(0.6, 1.0, 0.8), 0 if team == 0 else 2)
	if game.me:
		txt(Vector2(12, 24), "%d / %d / %d" % [game.me.kills, game.me.deaths, game.me.assists], 18)
		txt(Vector2(12, 44), "%d minions   %d fps" % [game.me.cs, Engine.get_frames_per_second()], 13, DIM)

## Allies down the left edge: face, level, health and mana, and a small lantern that lights when their ultimate is ready.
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
				draw_circle(q, 9.0 + sin(clock * 5.0) * 1.0, Color(1.0, 0.75, 0.3, 0.30))
				draw_circle(q, 6.0, Color(0.05, 0.05, 0.08, 0.95))
				draw_circle(q, 4.5, Color(1.0, 0.82, 0.42))
			elif wait > 0.0:
				draw_circle(q, 9.0, Color(0.05, 0.05, 0.08, 0.9))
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
			txt(Vector2(x + 6, y + 21), "Tower" if f.by and f.by.kind == Unit.Kind.TOWER else "Wilds", 13)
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
	draw_circle(pr.end - Vector2(8, 8), 14, INK)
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
		ability_icon(br, a, hc if i < 4 else Color(0.95, 0.85, 0.5), learned)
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
			item_icon(ir, u.items[i])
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
	if game.me:
		# Fog as coarse dark tiles
		var cs := ms / Vector2(MatchView.FW, MatchView.FH)
		for y in MatchView.FH:
			var x := 0
			while x < MatchView.FW:
				if game.fog_goal[y * MatchView.FW + x] < 0.5:
					var x0 := x
					while x < MatchView.FW and game.fog_goal[y * MatchView.FW + x] < 0.5:
						x += 1
					draw_rect(Rect2(map_rect.position + Vector2(x0, y) * cs, Vector2((x - x0) * cs.x, cs.y)), Color(0.02, 0.03, 0.07, 0.52))
				else:
					x += 1
	var k := ms / Vector2(GameMap.W, GameMap.H)
	for l in w.lanterns:
		var p: Vector2 = map_rect.position + l.pos * k
		draw_circle(p, 3.6, Color(0, 0, 0, 0.7))
		draw_circle(p, 2.6, Game.TEAM_COLOR[l.team] if l.team >= 0 else Color(0.45, 0.45, 0.48))
	for c in w.camps:
		if w.t >= c.at and c.unit != null:
			var p: Vector2 = map_rect.position + c.pos * k
			var boss: bool = c.side == 2
			draw_circle(p, 5.0 if boss else 2.0, Color(0.55, 1.0, 0.7) if c.type == "mire" else (Color(0.6, 0.8, 1.0) if c.type == "king" else Color(0.85, 0.75, 0.4)))
	for c in w.camps:      # when each boss is due
		if c.side == 2 and c.unit == null and c.at - w.t < 600.0:
			var left: float = maxf(0.0, c.at - w.t)
			var p: Vector2 = map_rect.position + c.pos * k
			@warning_ignore("integer_division")
			txt(p + Vector2(0, 4), "%d:%02d" % [int(left) / 60, int(left) % 60], 11, Color(0.62, 1.0, 0.74) if c.type == "mire" else Color(0.66, 0.84, 1.0), 1)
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

func _board() -> void:
	var w := game.world
	var r := Rect2(size.x * 0.5 - 430, size.y * 0.5 - 235, 860, 440)
	panel(r, Color(0.06, 0.06, 0.1, 0.96))
	if result >= 0:
		txt(r.position + Vector2(430, -24), ("VICTORY" if result == 1 else "DEFEAT") if game.me else "%s WINS" % Game.TEAM[w.winner].to_upper(), 58, Color(1.0, 0.85, 0.45) if result == 1 or game.me == null else Color(0.75, 0.65, 0.95), 1, serif, 10)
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
				item_icon(Rect2(r.position.x + 660 + i * 31, y + 2, 28, 28), h.items[i])
			y += 33
	if result >= 0:
		button(Rect2(r.position + Vector2(330, 398), Vector2(200, 32)), "Back to menu", func() -> void: leave.emit(), true)

func _shop() -> void:
	var u := game.me
	var w := game.world
	var r := Rect2(60, 70, 640, size.y - 260)
	panel(r, Color(0.07, 0.07, 0.1, 0.97))
	var can := w.can_shop(u)
	txt(r.position + Vector2(20, 30), "Quartermaster", 22, BRASS, 0, serif)
	txt(r.position + Vector2(620, 28), "%d gold" % int(u.gold), 18, Color(1, 0.85, 0.4), 2)
	txt(r.position + Vector2(210, 28), "" if can else "Return to your fountain to buy (B)", 13, Color(1, 0.6, 0.5))
	var tabs := ["Suggested", "Attack", "Magic", "Defense", "Boots", "Parts"]
	for i in 6:
		button(Rect2(r.position + Vector2(20 + i * 101, 44), Vector2(97, 26)), tabs[i], _tab.bind(i), shop_tab == i, 13)
	var ids: Array = []
	match shop_tab:
		0:
			var key: String = Heroes.DB[u.key].style
			ids = Items.BUILDS["support_tank" if u.role == "support" and key == "tank" else key].duplicate()
			for id: String in ids.duplicate():
				for c: String in Items.DB[id].get("from", []):
					if not ids.has(c):
						ids.append(c)
		5: ids = Items.DB.keys().filter(func(k: String) -> bool: return not Items.DB[k].has("from"))
		4: ids = Items.DB.keys().filter(func(k: String) -> bool: return k.begins_with("boots"))
		_:
			var want: Array = [["ad", "aspd"], ["ap"], ["armor", "mr", "hp"]][shop_tab - 1]
			ids = Items.DB.keys().filter(func(k: String) -> bool:
				if not Items.DB[k].has("from") or k.begins_with("boots"):
					return false
				for s: String in want:
					if Items.DB[k].stats.has(s):
						return shop_tab != 3 or not (Items.DB[k].stats.has("ad") or Items.DB[k].stats.has("ap"))
				return false)
	for i in ids.size():
		var id: String = ids[i]
		@warning_ignore("integer_division")
		var q := r.position + Vector2(20 + (i % 2) * 303, 84 + (i / 2) * 50)
		var ir := Rect2(q, Vector2(297, 45))
		if ir.end.y > r.end.y - 8:
			break
		var cost := Items.price(id, u.items)
		var afford := can and u.gold >= cost
		var hov := ir.has_point(mouse())
		draw_rect(ir, Color(0.22, 0.18, 0.14) if hov else Color(0.12, 0.12, 0.15))
		draw_rect(ir, BRASS if afford else Color(0.28, 0.27, 0.28), false, 1.2)
		item_icon(Rect2(q + Vector2(4, 4), Vector2(37, 37)), id, afford or u.items.has(id))
		txt(q + Vector2(50, 19), Items.DB[id].name + ("  (owned)" if u.items.has(id) else ""), 14, PAPER if afford else DIM)
		txt(q + Vector2(50, 37), str(cost), 13, Color(1, 0.85, 0.4) if u.gold >= cost else Color(0.8, 0.45, 0.4))
		if hov:
			var from := ""
			for c: String in Items.DB[id].get("from", []):
				from += ("\nBuilt from: " if from == "" else ", ") + Items.DB[c].name
			tip = {"title": Items.DB[id].name, "body": Items.describe(id) + from, "pos": Vector2(ir.end.x + 175, ir.position.y), "right": str(cost)}
		hot(ir, _buy.bind(id))
	txt(Vector2(r.position.x + 20, r.end.y - 14), "Click to buy.  Right-click an item below to sell it for 70%.", 12, DIM)
	for i in u.items.size():
		var ir := Rect2(r.position.x + 366 + i * 43, r.end.y - 46, 38, 38)
		item_icon(ir, u.items[i])
		draw_rect(ir, BRASS, false, 1.0)
		if ir.has_point(mouse()):
			tip = {"title": Items.DB[u.items[i]].name, "body": Items.describe(u.items[i]), "pos": ir.position, "right": "sell %d" % int(Items.DB[u.items[i]].cost * 0.7)}
		hot(ir, func() -> void: pass, _sell.bind(i))

func _tab(i: int) -> void:
	shop_tab = i
	game.sfx.play("click")

func _buy(id: String) -> void:
	if not game.world.buy(game.me, id):
		var why := "Return to your fountain to buy"
		if game.world.can_shop(game.me):
			why = "Not enough gold" if game.me.gold < Items.price(id, game.me.items) else "No free item slot"
		announce(why, Color(1, 0.75, 0.6), 1.0)

func _sell(i: int) -> void:
	if game.world.sell(game.me, i):
		game.sfx.play("gold")

func _menu() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.5))
	var r := Rect2(size.x * 0.5 - 330, size.y * 0.5 - 220, 660, 440)
	panel(r, Color(0.07, 0.07, 0.1, 0.98))
	txt(r.position + Vector2(330, 42), "Paused", 28, BRASS, 1, serif)
	var keys := [["Right click", "move / attack"], ["Q W E R", "abilities"], ["Ctrl + Q W E R", "learn an ability"], ["D / F", "blink / mend"], ["A, then click", "attack-move"], ["X", "attack-move at the pointer"], ["S", "stop"], ["B", "return home"], ["P", "shop"], ["G or Alt + click", "call allies to a spot"], ["Space", "center on yourself"], ["Y", "lock / unlock camera"], ["Tab", "scores"], ["Mouse wheel", "zoom"]]
	for i in keys.size():
		txt(r.position + Vector2(40, 80 + i * 21), keys[i][0], 14, BRASS)
		txt(r.position + Vector2(180, 80 + i * 21), keys[i][1], 14)
	var x := r.position.x + 400
	var s := game.settings
	button(Rect2(x, r.position.y + 70, 220, 34), "Resume", escape, true)
	button(Rect2(x, r.position.y + 114, 220, 30), "Cast on: %s" % ("key release" if s.get("cast_on_release", false) else "key press"), _flip.bind("cast_on_release"), false, 13)
	button(Rect2(x, r.position.y + 150, 220, 30), "Edge scrolling: %s" % ("on" if s.get("edge_pan", true) else "off"), _flip.bind("edge_pan"), false, 13)
	button(Rect2(x, r.position.y + 186, 220, 30), "Sound: %d%%" % roundi(s.get("sound", 0.8) * 100), _step.bind("sound"), false, 13)
	button(Rect2(x, r.position.y + 222, 220, 30), "Music: %d%%" % roundi(s.get("music", 0.4) * 100), _step.bind("music"), false, 13)
	button(Rect2(x, r.position.y + 258, 220, 30), "Graphics: %s" % Menu.GRAPHICS[int(s.get("quality", 1))], _graphics, false, 13)
	button(Rect2(x, r.position.y + 340, 220, 34), "Leave match", func() -> void: leave.emit())

func _graphics() -> void:
	game.settings.quality = (int(game.settings.get("quality", 1)) + 1) % 3
	game.scenery.restyle(game.settings.quality)
	game.sfx.play("click")

func _flip(k: String) -> void:
	game.settings[k] = not game.settings.get(k, k == "edge_pan")
	game.sfx.play("click")

func _step(k: String) -> void:
	game.settings[k] = fposmod(snappedf(game.settings.get(k, 0.8 if k == "sound" else 0.4) + 0.2, 0.2), 1.2)
	game.sfx.set_levels(game.settings.get("sound", 0.8), game.settings.get("music", 0.4))
	game.sfx.play("click")
