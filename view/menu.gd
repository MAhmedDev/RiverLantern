class_name Menu extends Ui
## Title screen and hero selection.
var main: Node
var scene: TitleScene
var hover := ""
var spin := 0.0
const LEVELS := ["easy", "normal", "hard", "master"]
const GRAPHICS := ["Low", "High", "Ultra"]
const POSTERS := {"naples": preload("res://art/towns/naples.webp"), "iquitos": preload("res://art/towns/iquitos.webp"), "kinshasa": preload("res://art/towns/kinshasa.webp")}
var home := "naples"          # whose heroes the cards show
var soon := ""                # a hero who is only drawn so far, being looked at in place of the one picked
var drawings := {}            # the drawings of those
var due := ""                 # the city that is being built, or was last

func _ready() -> void:
	home = Heroes.home(main.settings.hero)
	_set_scene()

func _set_scene() -> void:
	if scene:
		scene.queue_free()
	var q := int(main.settings.get("quality", 2))
	Scenery.view_quality(get_tree().root, q)
	scene = TitleScene.new()
	main.add_child(scene)
	scene.build(q, _backdrop())

## The city behind the heroes. "Surprise me" gives nothing away.
func _backdrop() -> String:
	var t: String = main.town()
	return "naples" if main.settings.town == "any" or not main.arrived else t

func _exit_tree() -> void:
	if is_instance_valid(scene):
		scene.queue_free()

func _process(dt: float) -> void:
	spin += dt * 0.5
	_prepare()
	scene.show_hero(main.settings.hero)
	scene.show_town(_backdrop())
	if main.sfx.town != scene.town:
		main.sfx.around(scene.town)
	queue_redraw()
	if going >= 0:
		wall.progress = maxf(wall.progress, minf(Warmup.done() * 0.85 + main.faces * 0.15, 1.0 if City.ready_for(main.town()) else 0.9))
		if (wall.shown >= 1.0 and wall.t > 2.4) or (Time.get_ticks_msec() > patience and (main.arrived or main.town() == "naples")):
			main.start(going == 1, going == 2)

## The city that is picked gets built meanwhile. A browser has no other core for that: there it waits until the loading screen hides it.
func _prepare() -> void:
	var t: String = main.town()
	Warmup.town(main, t)
	if OS.has_feature("web") and (going < 0 or wall.t < 1.3 or not (main.arrived or t == "naples")):
		return
	if due != t:
		due = t
		City.plan(t)
	City.tend()

var going := -1               # 0 a match, 1 watching one, 2 practice: chosen, and waiting until the browser is ready for it
var wall: LoadingScreen       # what is shown meanwhile
var patience := 0

func _go(what: int) -> void:
	if soon != "" and what != 1:
		_meet("")
		return
	if not OS.has_feature("web") and not main.opts.has("wall") and City.ready_for(main.town()):      # wall=1 shows it outside a browser every time
		main.start(what == 1, what == 2)
	elif going < 0:
		going = what
		TabGuard.hold(true)
		patience = Time.get_ticks_msec() + 60000
		wall = main.show_wall(main.settings.hero)
		get_viewport().disable_3d = true          # nobody sees the title any more
		visible = false

func _input(e: InputEvent) -> void:
	if going >= 0:
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT and click_at(e.position):
			get_viewport().set_input_as_handled()
		elif e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP] and not stalling and not setting:
			_step_hero(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif e is InputEventKey and e.pressed and setting:
		if e.keycode == KEY_ESCAPE:
			_settings(false)
	elif e is InputEventKey and e.pressed and not stalling:
		match e.keycode:
			KEY_RIGHT: _walk_grid(Vector2i(1, 0))
			KEY_LEFT: _walk_grid(Vector2i(-1, 0))
			KEY_DOWN: _walk_grid(Vector2i(0, 1))
			KEY_UP: _walk_grid(Vector2i(0, -1))
			KEY_ENTER, KEY_KP_ENTER:
				if not e.alt_pressed and not e.echo:
					_go(0)

var setting := false          # the settings are open

func _settings(on: bool) -> void:
	setting = on
	main.sfx.play("click")

const LOGO := preload("res://art/logo.webp")
const SOFT := Color(0.76, 0.82, 0.95)      # quieter than PAPER but still clear over scenery

func _draw() -> void:
	begin()
	if scene.veil > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.09, smoothstep(0.0, 1.0, scene.veil)))
	if stalling:
		_stall()
		return
	if setting:
		SettingsPage.draw(self, main, _settings.bind(false))
		return
	var s: Dictionary = main.settings
	_shade()
	draw_texture_rect(LOGO, Rect2(30, 14, 330, 330.0 * LOGO.get_height() / LOGO.get_width()), false)
	var who: String = soon if soon != "" else s.hero
	_tabs(Rect2(36, 180, 470, 32))
	_roster(Rect2(36, 218, 470, size.y - 542), who)
	_places(Rect2(36, size.y - 288, 470, 252), s.town)
	if soon != "":
		_drawing(who)
	_between(who)
	_hero(Rect2(size.x - 496, 72, 460, size.y - 214), who)
	if soon == "":
		button(Rect2(size.x - 496, size.y - 126, 318, 90), "PLAY", _go.bind(0), true, 46)
		var yard := Rect2(size.x - 168, size.y - 126, 132, 90)
		button(yard, "Practice", _go.bind(2), false, 21)
		if yard.has_point(mouse()):
			tip = {"title": "Practice", "body": "Three rivals who stand still and get up again. Abilities come back at once, every level and all the gold are yours, and you can change heroes on the spot.", "pos": Vector2(yard.position.x - 120, yard.position.y)}
	else:
		button(Rect2(size.x - 496, size.y - 126, 460, 90), "Back to " + Heroes.DB[s.hero].name, _meet.bind(""), false, 28)
	_corner(s)
	_rules(s)
	draw_tip()

## The side things, small, along the top right.
func _corner(_s: Dictionary) -> void:
	var row: Array = [["The stall", _visit.bind(true), "A figure of everybody you have won with."], ["Watch bots", _go.bind(1), "Ten computer players, and you in the stands."],
		["Settings", _settings.bind(true), "Graphics, sound, keys and the size of the panels."]]
	if not OS.has_feature("web"):      # a browser tab closes itself
		row.append(["Quit", func() -> void: get_tree().quit(), ""])
	var x := size.x - 36.0
	row.reverse()
	for b: Array in row:
		var w := serif.get_string_size(b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 30.0
		var r := Rect2(x - w, 24, w, 32)
		button(r, b[0], b[1], false, 14)
		if b[2] != "" and r.has_point(mouse()):
			tip = {"title": b[0].get_slice(":", 0), "body": b[2], "pos": Vector2(r.get_center().x, 40)}
		x -= w + 8.0

## How the match is played: one key for each choice, a click takes the next.
func _rules(s: Dictionary) -> void:
	var levels := "Same gold, damage and fog of war as you, on every level."
	var row: Array = [["Rivals", String(s.enemy).capitalize(), "enemy", LEVELS, "The computer players against you.\nEasy: slow to react, misses last hits and skillshots.\nNormal: plays the map sensibly, but can be outplayed.\nHard: quick, accurate, punishes mistakes.\nMaster: reacts in a fifth of a second and rarely wastes anything.\n" + levels],
		["Friends", String(s.ally).capitalize(), "ally", LEVELS, "The computer players on your side. " + levels], ["Side", Game.TEAM[int(s.side)], "side", [0, 1], "Margherita starts in the west, Marinara in the east."],
		["Length", "13 min" if s.short else "20 min", "short", [false, true], "A quick match starts later in the evening, with more gold for everybody."], ["Cast on", "release" if s.cast_on_release else "press", "cast_on_release", [false, true], "Abilities go off when you press the key, or when you let go of it: then you see first where they land."]]
	var room := size.x - 496.0 - 506.0 - 36.0
	var w := (room - 4 * 8.0) / 5.0
	for i in 5:
		var r := Rect2(524 + i * (w + 8.0), size.y - 92, w, 56)
		var over := r.has_point(mouse())
		slab(r, Color(0.13, 0.19, 0.36, 0.96) if over else Color(0.05, 0.08, 0.17, 0.90), Color(0.42, 0.52, 0.80) if over else Color(0.24, 0.31, 0.52), 1.0, 10.0)
		if spying:
			frames.append(r)
		txt(r.position + Vector2(w * 0.5, 20), row[i][0], 11, SOFT, 1, null, 0)
		var z := 19
		while z > 12 and serif.get_string_size(row[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w - 12.0:
			z -= 1
		txt(r.position + Vector2(w * 0.5, 43), row[i][1], z, PAPER, 1, serif, 0)
		var all: Array = row[i][3]
		hot(r, _choose.bind(row[i][2], all[(all.find(s[row[i][2]]) + 1) % all.size()]))
		if over:
			tip = {"title": row[i][0], "body": row[i][4], "pos": Vector2(r.get_center().x, r.position.y)}

## Whose heroes: one tab for each city.
func _tabs(r: Rect2) -> void:
	var w := (r.size.x - 16.0) / 3.0
	for i in 3:
		var t: String = Towns.ORDER[i]
		var b := Rect2(r.position + Vector2(i * (w + 8.0), 0), Vector2(w, r.size.y))
		var over := b.has_point(mouse())
		if spying:
			frames.append(b)
		slab(b, Color(0.90, 0.24, 0.16) if home == t else Color(0.13, 0.19, 0.36, 0.96) if over else Color(0.05, 0.08, 0.17, 0.90), Color(1.0, 0.62, 0.40) if home == t else Color(0.24, 0.31, 0.52), 1.0, 9.0)
		txt(b.get_center() + Vector2(0, 5), "From " + Towns.DB[t].name, 15, PAPER if home == t or over else SOFT, 1, serif, 0)
		hot(b, _open.bind(t))
		if over:
			tip = {"title": "From " + Towns.DB[t].name, "body": _who_plays(t), "pos": Vector2(b.get_center().x, b.end.y + 96)}

static func _ready_from(t: String) -> Array:
	return Heroes.DB.keys().filter(func(k: String) -> bool: return Heroes.home(k) == t)

static func _who_plays(t: String) -> String:
	var can := _ready_from(t).map(func(k: String) -> String: return Heroes.DB[k].name)
	if t == "naples":
		return "Everybody here plays in every city."
	if can.is_empty():
		return "Drawn, but not built yet: who they are and what they will be able to do."
	return "%s can play, in every city. The others are drawn, but not built yet." % " and ".join(can)

func _open(t: String) -> void:
	home = t
	soon = "" if not _ready_from(t).is_empty() else _all()[0]      # whoever is chosen stays so until a card is clicked
	telling = 0
	main.sfx.play("click")

## Where the match is played: a picture of every city, or one drawn by lot.
func _places(r: Rect2, chosen: String) -> void:
	txt(r.position + Vector2(0, 18), "Where to play", 17, BRASS, 0, serif, 5)
	var any := Rect2(r.end.x - 132, r.position.y - 4, 132, 28)
	var on := chosen == "any"
	slab(any, Color(0.90, 0.24, 0.16) if on else Color(0.13, 0.19, 0.36, 0.96) if any.has_point(mouse()) else Color(0.05, 0.08, 0.17, 0.90), Color(1.0, 0.62, 0.40) if on else Color(0.24, 0.31, 0.52), 1.0, 9.0)
	if spying:
		frames.append(any)
	txt(any.get_center() + Vector2(0, 5), "Surprise me", 14, PAPER, 1, serif, 0)
	hot(any, _choose.bind("town", "any"))
	var w := (r.size.x - 16.0) / 3.0
	for i in 3:
		var t: String = Towns.ORDER[i]
		var b := Rect2(r.position + Vector2(i * (w + 8.0), 34), Vector2(w, r.size.y - 34.0))
		var over := b.has_point(mouse())
		var mine := chosen == t
		if spying:
			frames.append(b)
		if mine or over:
			b = b.grow(3 if mine else 2)
		var pic: Texture2D = POSTERS[t]
		var part := Vector2(b.size.x / b.size.y, 1.0) * pic.get_height() * (1.0 if t == "naples" else 0.66)      # the two bosses fill theirs
		draw_texture_rect_region(pic, b.grow(-3), Rect2(pic.get_size() * Vector2(0.5, 0.5 if t == "naples" else 0.53) - part * 0.5, part), Color.WHITE if mine or over or on else Color(0.76, 0.79, 0.90))
		var foot := Rect2(b.position.x + 3, b.end.y - 37, b.size.x - 6, 34)
		draw_rect(foot, Color(0.90, 0.24, 0.16) if mine else Color(0.04, 0.06, 0.14, 0.92))
		txt(foot.get_center() + Vector2(0, 6), Towns.DB[t].name, 18, Color.WHITE if mine else PAPER, 1, serif, 0)
		slab(b, Color.TRANSPARENT, Color(1.0, 0.80, 0.44) if mine else PAPER if over else Color(0.30, 0.38, 0.60), 3.0, 8.0)
		hot(b, _choose.bind("town", t))
		if over:
			var words: Dictionary = TownWords.OF[t]
			tip = {"title": Towns.DB[t].name, "body": "%s\n\n%s\n\nLanes: %s.\nBosses: %s and %s." % [words.tagline, words.layout, ", ".join(Towns.DB[t].lane_names), words.siren, words.mountain], "pos": Vector2(r.end.x + 190, b.end.y - 60)}

## Somebody who is only drawn so far: the drawing hangs in front of the terrace.
func _drawing(key: String) -> void:
	var mid := (506.0 + size.x - 496.0) * 0.5
	var tall := minf(size.y - 330.0, (size.x - 1150.0) * 1.25)
	var r := Rect2(mid - tall * 0.4, 80.0 + (size.y - 330.0 - tall) * 0.5, tall * 0.8, tall)
	slab(r.grow(16), Color(0, 0, 0, 0.28), Color.TRANSPARENT, 0.0, 12.0)
	slab(r.grow(9), Color(0.97, 0.94, 0.86), Color.TRANSPARENT, 0.0, 5.0)
	draw_texture_rect(_art(key), r, false)
	var w := 196.0
	slab(Rect2(mid - w * 0.5, r.end.y - 18, w, 34), Color(0.90, 0.24, 0.16), Color(0.97, 0.94, 0.86), 2.0, 8.0)
	txt(Vector2(mid, r.end.y + 5), "Still to come", 18, Color.WHITE, 1, serif, 0)

func _art(key: String) -> Texture2D:
	if not drawings.has(key):
		drawings[key] = load("res://art/cast/%s.webp" % key)
	return drawings[key]

func _meet(key: String) -> void:
	soon = key
	home = Heroes.home(key if key != "" else main.settings.hero)
	telling = 0
	main.sfx.play("click")

## Left and right of the figure on the terrace: whoever comes before and after.
func _between(who: String) -> void:
	var y := size.y * 0.5 - 60.0
	for side in 2:
		var r := Rect2(530 if side == 0 else size.x - 496 - 24 - 52, y, 52, 84)
		var over := r.has_point(mouse())
		slab(r, Color(0.05, 0.08, 0.17, 0.85 if over else 0.55), Color(0.42, 0.52, 0.80, 0.9 if over else 0.5), 1.0, 12.0)
		var m := r.get_center()
		var d := (1.0 if side == 1 else -1.0) * 9.0
		draw_polyline(PackedVector2Array([m + Vector2(-d * 0.6, -15), m + Vector2(d * 0.7, 0), m + Vector2(-d * 0.6, 15)]), PAPER if over else SOFT, 5.0, true)
		hot(r, _step_hero.bind(side * 2 - 1))
	var d_: Dictionary = Heroes.about(who)
	var c := Vector2((506.0 + size.x - 496.0) * 0.5, size.y - 130.0)
	var big := 54
	while big > 26 and serif.get_string_size(d_.name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > size.x - 1070.0:
		big -= 1
	txt(c - Vector2(0, 24), d_.name, big, Color(1.0, 0.95, 0.84), 1, serif, 14)
	txt(c + Vector2(0, 2), d_.title, 19, Color(d_.color).lightened(0.42), 1, serif, 7)

## Darker at the foot of the picture and at the sides, where everything is written.
func _shade() -> void:
	var dark := Color(0.015, 0.03, 0.09)
	var y0 := size.y - 330.0
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([Color(dark, 0), Color(dark, 0), Color(dark, 0.80), Color(dark, 0.80)]))
	for side in 2:
		var x0 := 0.0 if side == 0 else size.x
		var x1 := 700.0 if side == 0 else size.x - 640.0
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]), PackedColorArray([Color(dark, 0.82), Color(dark, 0), Color(dark, 0), Color(dark, 0.82)]))

const BASE := [["hp", "Health", "%d"], ["ad", "Attack", "%d"], ["aspd", "Attack speed", "%.2f"], ["armor", "Armor", "%d"], ["mr", "Magic resist", "%d"], ["ms", "Move speed", "%d"], ["range", "Reach", "%.1f"]]
var telling := 0                 # which ability is explained: 0 the passive, 1 to 4 Q to R
static var _span: Dictionary = {}

## The least and the most any hero has of a number, so that a bar means something.
static func span(k: String) -> Vector2:
	if not _span.has(k):
		var v := Vector2(INF, -INF)
		for h: String in Heroes.DB:
			var n: Variant = Heroes.DB[h][k]
			var x: float = n[0] if n is Array else n
			v = Vector2(minf(v.x, x), maxf(v.y, x))
		_span[k] = v
	return _span[k]

## Who this is: what they can do, their numbers at the start and how they grow, what they buy.
func _hero(r: Rect2, key: String) -> void:
	var d: Dictionary = Heroes.about(key)
	panel(r)
	var x := r.position.x + 26.0
	var w := r.size.x - 52.0
	var y := r.position.y + 24.0
	var c: Color = d.color
	x = _chip(Vector2(x, y), Heroes.TRADES[d.role], c) + 8.0
	x = _chip(Vector2(x, y), String(d.style).capitalize(), Color(0.30, 0.40, 0.66)) + 8.0
	x = r.position.x + 26.0
	y += 48.0
	y += wrap_text(Vector2(x, y), d.blurb, w, 14, PAPER) + 14.0
	# abilities: the one under the pointer is explained below
	for i in 5:
		var b := Rect2(x + i * (w - 64.0) / 4.0, y, 64, 64)
		if b.has_point(mouse()):
			telling = i
		if i == 0:
			slab(b, c.darkened(0.45))
			if soon != "":
				draw_texture_rect_region(_art(key), b.grow(-3), Rect2(100, 40, 440, 440))
			elif main.portraits.has(key):
				var p: Texture2D = main.portraits[key]
				draw_texture_rect_region(p, b.grow(-3), Rect2(p.get_width() * 0.14, p.get_height() * 0.05, p.get_width() * 0.72, p.get_height() * 0.72))
		elif soon != "":
			_picture(b, _art("abilities"), Heroes.coming().keys().find(key) * 4 + i - 1, true)
		else:
			ability_icon(b, key, i - 1, c)
		edge(b, Color(1.5, 1.2, 0.72) if telling == i else Color.WHITE)
		if i > 0:
			_cap(b.position + Vector2(-3, -5), "QWER"[i - 1])
		hot(b, _tell.bind(i))
	y += 92.0
	var a: Dictionary = d.passive if telling == 0 else d.abilities[telling - 1]
	txt(Vector2(x, y), a.name, 19, BRASS, 0, serif)
	if telling == 0:
		txt(Vector2(x + w, y - 1), "always", 12, SOFT, 2)
	y += 22.0
	wrap_text(Vector2(x, y), a.desc, w, 13, PAPER)
	if telling > 0 and Rect2(x + telling * (w - 64.0) / 4.0, y - 114.0, 64, 64).has_point(mouse()):
		tip = {"title": a.name, "body": ability_text(key, telling - 1), "pos": Vector2(r.position.x - 175, y - 90)}
	y = r.position.y + 334.0
	for i in BASE.size():
		var k: String = BASE[i][0]
		var n: Variant = d[k]
		var v: float = n[0] if n is Array else n
		var lim := span(k)
		var half := w * 0.5 + 8.0
		var p := Vector2(x + (i % 2) * half, y + floorf(i / 2.0) * 26.0)
		if k == "range":
			draw_arc(p + Vector2(8, -5), 6.0, 0, TAU, 18, PAPER, 1.6, true)
			dot(p + Vector2(8, -5), 2.0, PAPER)
		else:
			sign_(Rect2(p.x, p.y - 13, 16, 16), k)
		var hue: Color = PAPER if k == "range" else SIGN[k][1]
		var b := Rect2(p + Vector2(24, -8), Vector2(80, 6))
		slab(b, Color(0.03, 0.05, 0.11), Color.TRANSPARENT, 0.0, 3.0)
		slab(Rect2(b.position, Vector2(b.size.x * lerpf(0.18, 1.0, clampf(inverse_lerp(lim.x, lim.y, v), 0.0, 1.0)), 6)), hue, Color.TRANSPARENT, 0.0, 3.0)
		txt(p + Vector2(112, 0), BASE[i][2] % (v * 100.0 if k == "ms" else v), 14, PAPER, 0, serif, 0)
		if n is Array and n.size() > 1 and k != "aspd":
			txt(p + Vector2(153, 0), "+%s" % str(snappedf(n[1], 0.1)).trim_suffix(".0"), 11, SOFT, 0, null, 0)
		if Rect2(p + Vector2(0, -15), Vector2(half - 10, 22)).has_point(mouse()):
			tip = {"title": BASE[i][1], "body": "At level 1. The small number is added with every level." if n is Array else "The same at every level.", "pos": Vector2(r.position.x - 175, p.y - 10), "right": ""}
	y += 124.0
	if soon != "":
		txt(Vector2(x, y), "Worth knowing", 14, BRASS, 0, serif)
		y += 21.0
		y += wrap_text(Vector2(x, y), d.trick, w, 13, PAPER) + 16.0
		txt(Vector2(x, y), "Where they stand", 14, BRASS, 0, serif)
		wrap_text(Vector2(x, y + 21), "Drawn and written. The numbers are first guesses: nobody has played them yet.", w, 13, PAPER)
		return
	if y + 74.0 > r.end.y:
		return
	txt(Vector2(x, y), "What to buy, in order", 14, BRASS, 0, serif)
	var ids: Array = Items.OWN[key].filter(func(id: String) -> bool: return id != "boots")
	var step := w / ids.size()
	for i in ids.size():
		var b := Rect2(x + i * step, y + 14, 46, 46)
		item_icon(b, ids[i])
		edge(b)
		if b.has_point(mouse()):
			tip = {"title": Items.DB[ids[i]].name, "body": Items.describe(ids[i]), "pos": Vector2(r.position.x - 175, y - 40), "right": str(Items.DB[ids[i]].cost)}
	y += 92.0
	if y + 50.0 > r.end.y:
		return
	txt(Vector2(x, y), "Try this", 14, BRASS, 0, serif)
	wrap_text(Vector2(x, y + 21), d.trick, w, 13, PAPER)

## A small coloured label; returns where it ends.
func _chip(p: Vector2, s: String, c: Color) -> float:
	var w := serif.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 22.0
	slab(Rect2(p, Vector2(w, 25)), c.darkened(0.30), c.lightened(0.10), 1.0, 8.0)
	txt(p + Vector2(11, 18), s, 14, Color.WHITE, 0, serif, 3)
	return p.x + w

func _tell(i: int) -> void:
	telling = i

## Everybody from one city: one column for each place in the team, in every column whoever plays there.
func _roster(r: Rect2, chosen: String) -> void:
	var w := (r.size.x - 4 * 8.0) / 5.0
	var h := minf(w * 1.22, (r.size.y - 30.0) / 3.0 - 8.0)
	for i in 5:
		var role: String = Heroes.ROLES[i]
		var x := r.position.x + i * (w + 8.0)
		var mine: bool = Heroes.about(chosen).role == role
		txt(Vector2(x + w * 0.5, r.position.y + 14), Heroes.TRADES[role], 15, BRASS if mine else SOFT, 1, serif, 5)
		var who := Heroes.at_home(home, role)
		for j in who.size():
			_card(Rect2(x, r.position.y + 24 + j * (h + 8.0), w, h), who[j], who[j] == chosen)

func _card(r: Rect2, key: String, on: bool) -> void:
	var over := r.has_point(mouse())
	var c: Color = Heroes.about(key).color
	if spying:
		frames.append(r)
	if on or over:
		r = r.grow(3 if on else 2)
	var inside := r.grow(-r.size.x * 0.045)
	draw_polygon(PackedVector2Array([inside.position, Vector2(inside.end.x, inside.position.y), inside.end, Vector2(inside.position.x, inside.end.y)]), PackedColorArray([c.lightened(0.10), c, c.darkened(0.72), c.darkened(0.72)]))
	var foot := 21.0
	var see := Vector2(inside.size.x, inside.size.y - foot * 0.4)
	var tint := Color.WHITE if on or over else Color(0.84, 0.86, 0.94)
	if not Heroes.DB.has(key):
		draw_texture_rect_region(_art(key), Rect2(inside.position, see), Rect2(40, 14, 560, 560 * see.y / see.x), tint)
	elif main.portraits.has(key):
		var p: Texture2D = main.portraits[key]
		var wide := minf(1.0, see.x / see.y) * 0.92
		draw_texture_rect_region(p, Rect2(inside.position, see), Rect2(Vector2(p.get_width() * (0.5 - wide * 0.5), p.get_height() * 0.02), Vector2(p.get_width() * wide, p.get_width() * wide * see.y / see.x)), tint)
	draw_rect(Rect2(inside.position.x, inside.end.y - foot, inside.size.x, foot), Color(0.90, 0.24, 0.16) if on else Color(0.04, 0.06, 0.14, 0.92))
	var words: String = Heroes.about(key).get("short", Heroes.about(key).name)
	var z := 14
	while z > 9 and serif.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > inside.size.x - 6.0:
		z -= 1
	txt(Vector2(inside.get_center().x, inside.end.y - foot * 0.5 + z * 0.33), words, z, Color.WHITE if on else PAPER, 1, serif, 0)
	var rim := r.size * Vector2(6.0 / 72.0, 6.0 / 88.0)
	draw_texture_rect(SKINS.card[0], Rect2(r.position - rim, r.size + rim * 2.0), false, Color(1.25, 0.86, 0.42) if on else (Color.WHITE if over else Color(0.42, 0.50, 0.74)))
	hot(r, _look_at.bind(key))

func _look_at(key: String) -> void:
	if Heroes.DB.has(key):
		_pick(key)
	else:
		_meet(key)

## Everybody on the cards in the order of the columns, for the arrows beside the figure and the mouse wheel.
func _all() -> Array:
	var out := []
	for role: String in Heroes.ROLES:
		out.append_array(Heroes.at_home(home, role))
	return out

func _step_hero(by: int) -> void:
	var all := _all()
	_look_at(all[posmod(all.find(soon if soon != "" else main.settings.hero) + by, all.size())])

func _walk_grid(to: Vector2i) -> void:
	var now: String = soon if soon != "" else main.settings.hero
	var role: String = Heroes.about(now).role
	var row := Heroes.at_home(home, role).find(now)
	var next := Heroes.at_home(home, Heroes.ROLES[posmod(Heroes.ROLES.find(role) + to.x, 5)])
	_look_at(next[mini(row, next.size() - 1)] if to.x != 0 else next[posmod(row + to.y, next.size())])

var stalling := false

func _visit(yes: bool) -> void:
	stalling = yes
	scene.visit(yes, main.settings.won)
	main.sfx.play("click")

## The stall in San Gregorio Armeno: a figure of everybody you have won with.
func _stall() -> void:
	var won: Dictionary = main.settings.won
	panel(Rect2(36, 30, 384, 270), Color(0.05, 0.045, 0.08, 0.72))
	txt(Vector2(60, 84), "San Gregorio", 44, Color(1.0, 0.82, 0.48), 0, serif, 8)
	txt(Vector2(60, 132), "Armeno", 44, Color(1.0, 0.82, 0.48), 0, serif, 8)
	wrap_text(Vector2(62, 172), "Win a match with somebody and the crib makers paint their figure.", 290, 17, PAPER)
	var painted := won.size()
	wrap_text(Vector2(62, 250), "%d of %d painted" % [painted, Heroes.DB.size()] if painted < Heroes.DB.size() else "All of them! The whole street has come to look.", 290, 22, BRASS.lightened(0.3))
	button(Rect2(60, 808, 220, 44), "Back to the terrace", _visit.bind(false), true)
	if scene.swing < 0.92 or scene.stall == null:
		return
	var order := Stall.roster()
	for i in order.size():
		var k := order[i]
		var p := scene.figure_at(i) * (size / get_viewport().get_visible_rect().size)
		var n := int(won.get(k, 0))
		var name_: String = Heroes.DB[k].name
		var r := Rect2(p + Vector2(-62, -150), Vector2(124, 170))
		var on := r.has_point(mouse())
		txt(p + Vector2(0, 15), name_, 14, Color(1.0, 0.97, 0.88) if on else Color(1.0, 0.86, 0.55) if n > 0 else Color(0.72, 0.68, 0.64), 1, serif)
		if on:                                          # always told in the same place, where it hides nobody
			tip = {"title": name_ + ", " + Heroes.DB[k].title, "body": ("Won once." if n == 1 else "Won %d times." % n) if n > 0 else "Bare clay. Win a match with %s to have it painted." % name_, "pos": Vector2(201, 296)}
		hot(r, _choose_here.bind(k))
	draw_tip()

## Picking a figure picks the hero.
func _choose_here(k: String) -> void:
	_visit(false)
	_pick(k)

func _graphics(q: int) -> void:
	_choose("quality", q)
	_set_scene()

func _choose(k: String, v: Variant) -> void:
	main.settings[k] = v
	main.sfx.play("click")

func _pick(k: String) -> void:
	main.settings.hero = k
	soon = ""
	home = Heroes.home(k)
	telling = 0
	main.sfx.play("click")
