class_name Overlay extends Ui
## Health bars and damage numbers: everything on screen that has to keep up with moving units. Drawn under the panels.
const HAND := preload("res://art/hands.png")
var hud: Hud
var paper := StyleBoxFlat.new()

func _ready() -> void:
	paper.set_corner_radius_all(9)
	paper.set_border_width_all(1)

func _draw() -> void:
	if hud.game == null or hud.game.cam == null:
		return
	var t0 := Time.get_ticks_usec()
	_cups()
	_balconies()
	_taxis()
	_lotto()
	_order()
	_dens()
	_coat()
	_bars()
	for n in hud.numbers:
		var p: Vector2 = hud.game.screen_of(n.pos, 1.8)
		if n.has("word"):                                            # beside whoever it is about, clear of name, bar and figures
			p += Vector2(56.0, -8.0 - 30.0 * n.t)
		elif n.get("v") and n.v.kind == Unit.Kind.HERO:              # stays below the bar: that is where one looks to see who is nearly down
			p += Vector2(n.dx, 16.0 - 32.0 * n.t)
		else:
			p += Vector2(n.dx, -46.0 * n.t - 8.0 + (18.0 if n.get("gold", false) else 0.0))      # what it paid, under the blow that earned it
		txt(p, n.s, n.z, Color(n.c.r, n.c.g, n.c.b, clampf(2.2 - n.t * 2.3, 0, 1)), 0 if n.has("word") else 1)
	hud.game.lap["bars"] = Time.get_ticks_usec() - t0
	hud.game.cost["bars"] = lerpf(hud.game.cost.get("bars", 0.0), Time.get_ticks_usec() - t0, 0.05)

## Over each den: who lives there and what it pays, or how long until it is back.
func _dens() -> void:
	var game := hud.game
	if game.world.camps.is_empty():
		return
	for d in game.dens.list:
		var c := game.world.camps[d.i]
		if c.unit != null and game.shown(c.unit) and c.unit.hp < c.unit.max_hp:
			continue                                   # its health bar is there now
		var wait := game.dens.due(d.i) - game.world.t
		var p := game.screen_of(d.at, 3.9 if wait <= 0.0 else 0.4)
		if not Rect2(Vector2(-40, -40), size + Vector2(80, 80)).has_point(p):
			continue
		if wait <= 0.0:
			p.y += 2.0 * sin(game.world.t * 2.0 + d.i)
			hud_face(p, 19.0, c.type)
			if d.times > 0:                            # how often it has been beaten: it comes back stronger
				dot(p + Vector2(15, -13), 10.0, Dens.HUE[c.type].darkened(0.55))
				txt(p + Vector2(15, -8), str(d.times + 1), 13, PAPER, 1)
			_food(p + Vector2(-46, 31), 12.0, World.FOOD[c.type])
			slab(Rect2(p + Vector2(-33, 21), Vector2(66, 19)), Color(0.03, 0.06, 0.15, 0.88), Dens.HUE[c.type].darkened(0.2), 1.0, 9.0)
			txt(p + Vector2(0, 35), "%d gold" % game.dens.worth(d), 13, Color(1.0, 0.88, 0.5), 1)
		elif wait < World.CAMP_RESPAWN:
			hud_face(p, 15.0, c.type, true)
			slab(Rect2(p + Vector2(-20, 17), Vector2(40, 19)), Color(0.03, 0.06, 0.15, 0.88), Color(0.4, 0.4, 0.45), 1.0, 9.0)
			txt(p + Vector2(0, 31), "%d" % ceili(wait), 13, PAPER, 1)

func hud_face(p: Vector2, r: float, kind: String, gray := false) -> void:
	round_face(p, r, hud.portraits.get(TownWords.model(hud.game.world.map.town, kind)), Dens.HUE[kind].darkened(0.62), Dens.HUE[kind].lightened(0.15) if not gray else Color(0.45, 0.45, 0.5), Color(0.5, 0.5, 0.55) if gray else Color.WHITE)

## Over the man with the coat: what he has, what he wants for it, and how long he stays.
func _coat() -> void:
	var game := hud.game
	var w := game.world
	if w.coat.spot < 0:
		return
	var p := game.screen_of(w.coat_pos() + Vector2(0, -0.7), 3.3)
	if not Rect2(Vector2(-60, -60), size + Vector2(120, 120)).has_point(p):
		return
	var r := Rect2(p - Vector2(19, 44), Vector2(38, 38))
	draw_arc(r.get_center(), 28.0, -PI * 0.5, -PI * 0.5 + TAU * clampf((w.coat.until - w.t) / World.COAT_STAYS, 0.0, 1.0), 36, CoatMan.WARM, 4.0, true)
	item_icon(r, w.coat.item)
	edge(r)
	var cost := w.coat_price(game.me) if game.me else ceili(Items.DB[w.coat.item].cost * (1.0 - World.COAT_OFF))
	slab(Rect2(p + Vector2(-40, -4), Vector2(80, 20)), Color(0.03, 0.06, 0.15, 0.9), CoatMan.WARM.darkened(0.2), 1.0, 9.0)
	txt(p + Vector2(0, 11), "%d gold" % cost, 13, Color(1.0, 0.88, 0.5) if game.me == null or game.me.gold >= cost else Color(0.75, 0.70, 0.66), 1)

func _food(p: Vector2, r: float, kind: String) -> void:
	round_face(p, r, hud.portraits.get(TownWords.model(hud.game.world.map.town, kind)), Color(0.10, 0.17, 0.33), Larder.HUE[kind])

var lift: Dictionary = {}      # how far each hero's bar is raised to clear the ones in front

## Stacks the bars of heroes standing together, nearest at the bottom, sliding rather than jumping.
func _lift_bars() -> void:
	var list: Array = []
	for u: Unit in hud.game.world.heroes:
		if u.alive and hud.game.shown(u):
			list.append([hud.game.screen_of(hud.game.drawn_at(u), 2.8), u])
		else:
			lift.erase(u.id)
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y > b[0].y)
	var taken: Array[Rect2] = []
	for e: Array in list:
		var r := Rect2(e[0] - Vector2(54, 28), Vector2(108, 38))      # with the lights under the bar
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
		lift[id] = lerpf(lift.get(id, 0.0), y0 - r.position.y, 1.0 - exp(-get_process_delta_time() * 12.0))

func _bars() -> void:
	_lift_bars()
	var view := Rect2(Vector2(-60, -40), size + Vector2(120, 80))
	for l: Array in [hud.game.world.minions, hud.game.world.monsters, hud.game.world.structures, hud.game.world.heroes]:
		for u: Unit in l:
			if not u.alive or not hud.game.shown(u):
				continue
			var hero := u.kind == Unit.Kind.HERO
			if not hero and u.kind != Unit.Kind.MINION and u.hp >= u.max_hp and u.kind != Unit.Kind.TOWER and u.kind != Unit.Kind.CORE:
				continue
			var h := 2.8 if hero else (1.5 if u.kind == Unit.Kind.MINION else (7.0 if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE else (4.6 if u.radius > 1.4 else 3.9)))
			if u.kind == Unit.Kind.MINION:
				var v: UnitView = hud.game.views.get(u.id)
				if v and v.baked < UnitView.FLY:                  # still in the air on its way from the oven
					continue
			var pos := hud.game.drawn_at(u)
			var p := hud.game.screen_of(pos, h)
			if not view.has_point(p):
				continue
			var c := hud._hue(u)
			if not hero:
				var w := 34.0 if u.kind == Unit.Kind.MINION else 92.0
				var r := Rect2(p - Vector2(w * 0.5, 3), Vector2(w, 4.5 if u.kind == Unit.Kind.MINION else 7.0))
				bar(r, u.hp_frac(), c.darkened(0.1))
				var hunter := hud.game.me
				if u.kind == Unit.Kind.MONSTER and hunter and hunter.role == "alleys":      # up to here the slipper finishes it
					var blow := Heroes.slipper(hunter.level)
					var now := hunter.ready(5, hud.game.world.t)
					var x := r.position.x + r.size.x * minf(1.0, blow / u.max_hp)
					draw_line(Vector2(x, r.position.y - 3), Vector2(x, r.end.y + 3), Color(1.0, 0.86, 0.40) if now else Color(0.6, 0.6, 0.6), 2.0)
					if now and u.hp <= blow:
						draw_rect(r.grow(2.5), Color(1.0, 0.86, 0.40), false, 2.0)
						txt(p - Vector2(0, 24 if u.name != "" else 10), "F", 17, Color(1.0, 0.90, 0.5), 1)
				if u.kind == Unit.Kind.MINION and hud.game.me and u.team != hud.game.my_team and u.hp <= hud.game.me.ad * 100.0 / (100.0 + u.armor):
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
			if u.stunned(hud.game.world.t): note = "CHARMED" if u.charmed > hud.game.world.t else "STUNNED"
			elif u.rooted(hud.game.world.t): note = "ROOTED"
			elif u.recall_end > 0.0: note = "going home"
			elif u.unseen: note = "UNSEEN"
			if note != "":
				txt(r2.position + Vector2(w2 * 0.5, -19), note, 12, Color(1, 0.9, 0.4), 1)
			if u == hud.game.me:
				_eye(Vector2(lv.position.x - 17.0, r2.position.y + 7.0))
			for i in u.bag.size():                             # what they carry: worth fighting for
				_food(Vector2(r2.end.x + 12.0 + i * 17.0, r2.position.y + 6.0), 9.0, u.bag[i])
			_bubble(u, r2.position + Vector2(w2 * 0.5, -20 if note == "" else -34))

var _open := 0.0               # 1: the enemy sees us
var _blink := 0.0

## Beside our own bar: an open eye while the other side can see us, a closed one while we are hidden.
func _eye(p: Vector2) -> void:
	var on := hud.game.world.sees(1 - hud.game.my_team, hud.game.me)
	var dt := get_process_delta_time()
	if on and _open <= 0.0:
		_blink = 1.0
	_blink = maxf(0.0, _blink - dt * 2.0)
	_open = move_toward(_open, 1.0 if on else 0.0, dt * 6.0)
	var col := Color(0.62, 0.78, 0.95).lerp(Color(1.0, 0.42, 0.26), _open)
	draw_circle(p, 13.0 + 5.0 * _blink, Color(0.03, 0.05, 0.12, 0.85), true, -1.0, true)
	draw_arc(p, 13.0 + 5.0 * _blink, 0.0, TAU, 32, Color(col, 0.9), 1.5, true)
	var lid := PackedVector2Array()
	for i in 13:                                       # the upper lid comes down over the lower one
		var x := i / 6.0 - 1.0
		lid.append(p + Vector2(x * 8.5, lerpf(3.2, -5.2, _open) * (1.0 - x * x)))
	draw_polyline(lid, col, 2.0, true)
	var low := PackedVector2Array()
	for i in 13:
		var x := i / 6.0 - 1.0
		low.append(p + Vector2(x * 8.5, 4.6 * (1.0 - x * x)))
	draw_polyline(low, col, 2.0, true)
	if _open > 0.5:
		draw_circle(p + Vector2(0, -0.2), 3.0, col, true, -1.0, true)
	else:
		for x: float in [-5.0, 0.0, 5.0]:              # lashes
			draw_line(p + Vector2(x, 4.5 - absf(x) * 0.25), p + Vector2(x * 1.25, 8.0 - absf(x) * 0.3), col, 1.5, true)

## What a hero has just said, in a small paper bubble over the bar.
func _bubble(u: Unit, p: Vector2) -> void:
	var b: Dictionary = hud.game.bubbles.get(u.id, {})
	if b.is_empty():
		return
	var age: float = hud.game.world.t - b.t
	var stay := 2.6 + 0.05 * maxf(0.0, str(b.s).length() - 24)      # long enough to be read
	if age > stay:
		hud.game.bubbles.erase(u.id)
		return
	var a := clampf(age * 8.0, 0.0, 1.0) * clampf((stay - age) * 4.0, 0.0, 1.0)
	var w := font.get_string_size(b.s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18.0
	var tall := 74.0 if b.has("hand") else 22.0
	var r := Rect2(p - Vector2(w * 0.5, tall + 2.0 + 4.0 * a), Vector2(w, tall))
	paper.bg_color = Color(0.98, 0.95, 0.87, 0.94 * a)
	paper.border_color = Color(0.25, 0.16, 0.12, 0.8 * a)
	draw_style_box(paper, r)
	draw_colored_polygon(PackedVector2Array([Vector2(p.x - 5, r.end.y - 1), Vector2(p.x + 5, r.end.y - 1), Vector2(p.x, r.end.y + 6)]), Color(0.98, 0.95, 0.87, 0.94 * a))
	if b.has("hand"):                                  # the hand shakes a little: it means it
		var shake: float = sin(age * 15.0) * 3.5 * clampf(1.6 - age, 0.0, 1.0)
		var off := Vector2(shake, 0) if b.hand > 0 else Vector2(0, shake)
		draw_texture_rect_region(HAND, Rect2(Vector2(p.x - 26, r.position.y + 1) + off, Vector2(52, 52)), Rect2(b.hand * 96, 0, 96, 96), Color(1, 1, 1, a))
	txt(Vector2(p.x, r.end.y - 6), b.s, 13, Color(0.20, 0.12, 0.10, a), 1, null, 0)

## The number over the lottery table, how far along the draw is, and how long until it starts.
func _lotto() -> void:
	var w := hud.game.world
	var l := w.lotto
	if l.lane < 0:
		return
	var at: Vector2 = hud.game.world.map.lotto_spots[l.lane]
	var p := hud.game.screen_of(at + Vector2(0, -3.1), 2.9)
	if not Rect2(Vector2(-40, -40), hud.size + Vector2(80, 80)).has_point(p):
		return
	_draw_number(p, l)
	var words: String = Lines.NUMBERS[l.n][0]
	if not l.open:
		words += " in %d" % ceili(l.at - w.t)
	txt(p + Vector2(0, -32), words, 14, Color(1.0, 0.90, 0.62), 1)

## Over the man in the boat: what he wants and how much longer he will wait for it.
func _order() -> void:
	var d := hud.game.delivery
	if not d.waiting():
		return
	var p := hud.game.screen_of(d.berth(), 2.6)
	if not Rect2(Vector2(-40, -40), hud.size + Vector2(80, 80)).has_point(p):
		return
	var o := hud.game.world.order
	pizza(p, 17.0)
	draw_arc(p, 21.5, -PI * 0.5, -PI * 0.5 + TAU * clampf((o.until - hud.game.world.t) / World.ORDER_STAYS, 0.0, 1.0), 32, Color(1.0, 0.86, 0.45), 4.0, true)
	txt(p + Vector2(0, -30), Delivery.WANTS[d.want], 14, Color(1.0, 0.90, 0.62), 1)

func _draw_number(p: Vector2, l: Dictionary) -> void:
	tile(p, 20.0, l.n)
	if l.progress > 0.0 and hud.game._seen(hud.game.world.map.lotto_spots[l.lane]):
		draw_arc(p, 25.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(l.progress / World.LOTTO_TIME, 0.0, 1.0), 32, Game.TEAM_COLOR[l.by], 5.0, true)

## What the grandmothers call down from their balconies.
func _balconies() -> void:
	for h in hud.game.panaro.homes:
		var age: float = hud.game.world.t - h.since
		if age > 5.0 or age < 0.0:
			continue
		var p := hud.game.screen_of(h.foot, h.floor + h.high + 1.5)
		if Rect2(Vector2.ZERO, hud.size).has_point(p):
			txt(p, h.words, 14, Color(1.0, 0.92, 0.74, clampf((5.0 - age) * 2.0, 0.0, 1.0)), 1)

## What the water taxis offer.
func _taxis() -> void:
	var game := hud.game
	for line in game.taxi.boats.size():
		var s := game.taxi.says(line)
		if s.is_empty():
			continue
		# on a card, below the boat while we sit in it (the health bar is above), otherwise over the boatman's head
		var p: Vector2 = game.cam.unproject_position(s[1] + (Vector3(0, 0, 2.3) if game.me.boat == line else Vector3(0, 3.3, 0)))
		var wide := get_theme_default_font().get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26.0
		var card := Rect2(p - Vector2(wide * 0.5, 15), Vector2(wide, 30))
		if Rect2(Vector2.ZERO, hud.size).encloses(card):
			paper.bg_color = Color(0.05, 0.08, 0.16, 0.88)
			paper.border_color = Color(Taxi.GOLD, 0.8)
			draw_style_box(paper, card)
			txt(p + Vector2(0, 6), s[0], 17, Color(1.0, 0.95, 0.82), 1)

## A golden saucer: the next one is paid for.
func _saucer(p: Vector2) -> void:
	dot(p, 9.6, Color(0, 0, 0, 0.6))
	draw_texture_rect(_hoop_tex(), Rect2(p - Vector2(9.2, 9.2), Vector2(18.4, 18.4)), false, Color(1.0, 0.82, 0.32))

## Cups waiting at the bars on screen, and how soon the next is ready.
func _cups() -> void:
	for l in hud.game.world.cafes:
		if l.team < 0 and l.paid < 0 or not hud.game._seen(l.pos):
			continue
		var p := hud.game.screen_of(l.pos, 4.0)
		if not Rect2(Vector2(-20, -20), hud.size + Vector2(40, 40)).has_point(p):
			continue
		if l.team < 0:                                 # shut, but somebody has paid for a coffee here
			_saucer(p)
			dot(p, 5.4, Color(0.97, 0.95, 0.90))
			dot(p, 3.7, Color(0.30, 0.15, 0.07))
			continue
		for i in World.CAFE_CUPS:
			var c := p + Vector2((i - 1) * 15.0, 0)
			var full: bool = i < l.cups
			dot(c, 6.6, Color(0, 0, 0, 0.6))
			dot(c, 5.4, Color(0.97, 0.95, 0.90) if full else Color(0.30, 0.28, 0.27, 0.8))
			if i == 0 and l.paid >= 0:
				_saucer(c)
			if full:
				dot(c, 3.7, Color(0.30, 0.15, 0.07))
			elif i == l.cups:
				draw_arc(c, 5.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(l.brewed / World.CAFE_BREW, 0.0, 1.0), 14, Color(0.95, 0.72, 0.42), 1.8, true)
