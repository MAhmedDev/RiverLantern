class_name Menu extends Ui
## Title screen and hero selection.
var main: Node
var scene: TitleScene
var hover := ""
var spin := 0.0
const LEVELS := ["easy", "normal", "hard", "master"]
const GRAPHICS := ["Low", "High", "Ultra"]

func _ready() -> void:
	_set_scene()

func _set_scene() -> void:
	if scene:
		scene.queue_free()
	var q := int(main.settings.get("quality", 2))
	Scenery.view_quality(get_tree().root, q)
	scene = TitleScene.new()
	main.add_child(scene)
	scene.build(q)

func _exit_tree() -> void:
	if is_instance_valid(scene):
		scene.queue_free()

func _process(dt: float) -> void:
	spin += dt * 0.5
	scene.show_hero(main.settings.hero)
	queue_redraw()
	if going >= 0:
		wall.progress = maxf(wall.progress, Warmup.done() * 0.85 + main.faces * 0.15)
		if (wall.shown >= 1.0 and wall.t > 2.4) or Time.get_ticks_msec() > patience:
			main.start(going == 1)

var going := -1               # 0 a match, 1 watching one: chosen, and waiting until the browser is ready for it
var wall: LoadingScreen       # what is shown meanwhile
var patience := 0

func _go(watch: bool) -> void:
	if not OS.has_feature("web") and not main.opts.has("wall"):      # wall=1 shows it outside a browser too
		main.start(watch)
	elif going < 0:
		going = int(watch)
		TabGuard.hold(true)
		patience = Time.get_ticks_msec() + 60000
		wall = main.show_wall(main.settings.hero)
		get_viewport().disable_3d = true          # nobody sees the title any more
		visible = false

func _input(e: InputEvent) -> void:
	if going >= 0:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if click_at(e.position):
			get_viewport().set_input_as_handled()

func _draw() -> void:
	begin()
	if stalling:
		_stall()
		return
	var soft := Color(0.82, 0.84, 0.90)      # quieter than PAPER but still clear over scenery
	var s: Dictionary = main.settings
	_shade()
	txt(Vector2(48, 58), Game.TITLE, 34, Color(1.0, 0.82, 0.48), 0, serif, 8)
	txt(Vector2(50, 82), Game.TAGLINE, 14, soft)
	_hero(Rect2(40, 100, 470, size.y - 344), s.hero, soft)
	_match(Rect2(size.x - 432, 100, 392, 366), s, soft)
	var px := size.x - 432.0
	button(Rect2(px, 480, 392, 78), "PLAY", _go.bind(false), true, 32)
	button(Rect2(px, 568, 124, 38), "Watch bots", _go.bind(true))
	button(Rect2(px + 134, 568, 124, 38), "The stall", _visit.bind(true))
	if not OS.has_feature("web"):      # a browser tab closes itself
		button(Rect2(px + 268, 568, 124, 38), "Quit", func() -> void: get_tree().quit())
	_gallery(s.hero)
	draw_tip()

## Darker at the foot of the picture, where the gallery stands, and a little at the sides.
func _shade() -> void:
	var dark := Color(0.015, 0.03, 0.08)
	var y0 := size.y - 330.0
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, size.y - 150), Vector2(0, size.y - 150)]), PackedColorArray([Color(dark, 0), Color(dark, 0), Color(dark, 0.78), Color(dark, 0.78)]))
	draw_rect(Rect2(0, size.y - 150, size.x, 150), Color(dark, 0.78))
	for side in 2:
		var x0 := 0.0 if side == 0 else size.x
		var x1 := 620.0 if side == 0 else size.x - 560.0
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]), PackedColorArray([Color(dark, 0.55), Color(dark, 0), Color(dark, 0), Color(dark, 0.55)]))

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

## Who this is: their numbers at the start and how they grow, what they can do, what they buy.
func _hero(r: Rect2, key: String, soft: Color) -> void:
	var d: Dictionary = Heroes.DB[key]
	panel(r)
	var x := r.position.x + 30.0
	var w := r.size.x - 60.0
	var y := r.position.y + 50.0
	var big := 38
	while big > 22 and serif.get_string_size(d.name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > w - 150.0:
		big -= 1
	txt(Vector2(x, y), d.name, big, d.color.lightened(0.45), 0, serif, 6)
	txt(Vector2(r.end.x - 34, y - 14), Heroes.ROLE_NAMES[d.role], 14, BRASS.lightened(0.25), 2)
	txt(Vector2(r.end.x - 34, y + 4), String(d.style).capitalize(), 13, soft, 2)
	txt(Vector2(x, y + 24), d.title, 15, soft)
	wrap_text(Vector2(x, y + 48), d.blurb, w, 13, PAPER)
	y += 104.0
	for i in BASE.size():
		var k: String = BASE[i][0]
		var n: Variant = d[k]
		var v: float = n[0] if n is Array else n
		var lim := span(k)
		var half := w * 0.5 + 6.0
		var p := Vector2(x + (i % 2) * half, y + floorf(i / 2.0) * 25.0)
		if k == "range":
			draw_arc(p + Vector2(8, -5), 6.0, 0, TAU, 18, PAPER, 1.6, true)
			dot(p + Vector2(8, -5), 2.0, PAPER)
		else:
			sign_(Rect2(p.x, p.y - 13, 16, 16), k)
		bar(Rect2(p + Vector2(23, -9), Vector2(86, 7)), lerpf(0.18, 1.0, inverse_lerp(lim.x, lim.y, v)), PAPER if k == "range" else SIGN[k][1])
		txt(p + Vector2(116, 0), BASE[i][2] % (v * 100.0 if k == "ms" else v), 13, PAPER)
		if n is Array and n.size() > 1 and k != "aspd":
			txt(p + Vector2(152, 0), "+%s" % str(snappedf(n[1], 0.1)).trim_suffix(".0"), 11, soft)
		if Rect2(p + Vector2(0, -15), Vector2(half - 10, 22)).has_point(mouse()):
			tip = {"title": BASE[i][1], "body": "At level 1. The small number is added with every level." if n is Array else "The same at every level.", "pos": Vector2(r.end.x + 175, p.y - 10), "right": ""}
	y += 92.0
	# abilities: the picture under the pointer is explained below
	for i in 5:
		var b := Rect2(x + i * 60.0, y, 50, 50)
		if b.has_point(mouse()):
			telling = i
		if i == 0:
			slab(b, d.color.darkened(0.45))
			txt(b.get_center() + Vector2(0, 8), "P", 22, d.accent.lightened(0.3), 1, serif)
		else:
			ability_icon(b, key, i - 1, d.color)
		edge(b, Color(1.6, 1.6, 1.5) if telling == i else Color.WHITE)
		if i > 0:
			txt(b.position + Vector2(6, 15), "QWER"[i - 1], 12)
		hot(b, _tell.bind(i))
	var a: Dictionary = d.passive if telling == 0 else d.abilities[telling - 1]
	txt(Vector2(x, y + 74), ("Always: " if telling == 0 else "QWER"[telling - 1] + ":  ") + a.name, 16, Color(1.0, 0.88, 0.6), 0, serif)
	wrap_text(Vector2(x, y + 94), a.desc, w, 13, PAPER)
	if telling > 0 and Rect2(x + telling * 60.0, y, 50, 50).has_point(mouse()):
		tip = {"title": a.name, "body": ability_text(key, telling - 1), "pos": Vector2(r.end.x + 175, y)}
	# the build
	y += 152.0
	if y + 74.0 > r.end.y:
		return
	txt(Vector2(x, y), "What to buy, in order", 13, BRASS.lightened(0.25))
	var ids: Array = Items.OWN[key].filter(func(id: String) -> bool: return id != "boots")
	var step := w / ids.size()
	for i in ids.size():
		var b := Rect2(x + i * step, y + 10, 46, 46)
		item_icon(b, ids[i])
		edge(b)
		if b.has_point(mouse()):
			tip = {"title": Items.DB[ids[i]].name, "body": Items.describe(ids[i]), "pos": Vector2(r.end.x + 175, y - 40), "right": str(Items.DB[ids[i]].cost)}

func _tell(i: int) -> void:
	telling = i

func _match(r: Rect2, s: Dictionary, soft: Color) -> void:
	panel(r)
	var x := r.position.x + 28.0
	var w := r.size.x - 56.0
	var y := r.position.y + 40.0
	for row: Array in [["The other team", "enemy"], ["Your team", "ally"]]:
		txt(Vector2(x, y), row[0], 13, BRASS.lightened(0.25))
		for i in 4:
			button(Rect2(x + i * w / 4.0, y + 8, w / 4.0 - 6, 28), LEVELS[i].capitalize(), _choose.bind(row[1], LEVELS[i]), s[row[1]] == LEVELS[i], 13)
			if row[1] == "enemy" and Rect2(x + i * w / 4.0, y + 8, w / 4.0 - 6, 28).has_point(mouse()):
				tip = {"title": LEVELS[i].capitalize(), "body": ["Slow to react, misses last hits and skillshots. Good for learning.", "Plays the map sensibly, but can be outplayed.", "Quick, accurate, punishes mistakes and missing enemies.", "Reacts in a fifth of a second, dodges most skillshots, rarely wastes anything."][i] + "\nSame gold, damage and fog of war as you.", "pos": Vector2(r.position.x - 180, y - 20)}
		y += 58.0
	var two: Array = [["Your side", "side", [[Game.TEAM[0], 0], [Game.TEAM[1], 1]]], ["Match", "short", [["Full, 20 minutes", false], ["Quick, 13", true]]], ["Abilities go off when you", "cast_on_release", [["press the key", false], ["let go of it", true]]]]
	for row: Array in two:
		txt(Vector2(x, y), row[0], 13, BRASS.lightened(0.25))
		for i in 2:
			var v: Variant = row[2][i][1]
			button(Rect2(x + i * w / 2.0, y + 8, w / 2.0 - 6, 28), row[2][i][0], _choose.bind(row[1], v), (int(s.side) == v) if row[1] == "side" else s[row[1]] == v, 13)
		y += 54.0
	txt(Vector2(x, y + 4), "Graphics", 13, soft)
	for i in 3:
		button(Rect2(x + 78 + i * (w - 78) / 3.0, y - 14, (w - 78) / 3.0 - 6, 26), GRAPHICS[i], _graphics.bind(i), int(s.get("quality", 2)) == i, 12)

## Everybody, each in a window of their own, the five trades side by side.
func _gallery(chosen: String) -> void:
	var w := minf(96.0, (size.x - 80.0 - 4 * 22.0) / 15.0)
	var h := w * 148.0 / 118.0
	var x := (size.x - 15 * w - 4 * 22.0) * 0.5
	var y := size.y - h - 34.0
	for i in 5:
		var role: String = Heroes.ROLES[i]
		var who := Heroes.for_role(role)
		txt(Vector2(x + w * 1.5, y - 22), Heroes.ROLE_NAMES[role], 14, Color(1.0, 0.86, 0.56), 1, serif)
		for j in who.size():
			var key: String = who[j]
			var on := key == chosen
			var r := Rect2(x + j * w + 4, y, w - 8, (w - 8) * 148.0 / 118.0)
			var over := r.has_point(mouse())
			if on or over:
				r = r.grow_individual(4, 12 if on else 6, 4, 0)
			_window(r, key, on, over)
			hot(r, _pick.bind(key))
		x += w * 3 + 22.0

func _window(r: Rect2, key: String, on: bool, over: bool) -> void:
	var k := r.size.x / 118.0
	var c: Color = Heroes.DB[key].color
	var mid := Vector2(r.get_center().x, r.position.y + 57.0 * k)
	var rad := 50.0 * k
	var foot := r.end.y - 24.0 * k
	var pts := PackedVector2Array([Vector2(mid.x - rad, foot)])
	for i in 21:
		pts.append(mid + Vector2.from_angle(PI + PI * i / 20.0) * rad)
	pts.append(Vector2(mid.x + rad, foot))
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c.darkened(0.15 if on or over else 0.35).lerp(Color(0.02, 0.05, 0.13), clampf((p.y - r.position.y) / (foot - r.position.y), 0.0, 1.0) * 0.85))
	draw_polygon(pts, cols)
	if main.portraits.has(key):
		var side := foot - r.position.y + 6.0 * k
		var uvs := PackedVector2Array()
		for p in pts:
			uvs.append(Vector2(0.5 + (p.x - mid.x) / side * 0.94, (p.y - r.position.y - 4.0 * k) / side))
		draw_polygon(pts, PackedColorArray([Color.WHITE if on or over else Color(0.86, 0.86, 0.90)]), uvs, main.portraits[key])
	skin("arch_on" if on else "arch", r, Color.WHITE if on or over else Color(0.80, 0.80, 0.84))
	var words: String = Heroes.DB[key].name
	var z := 13
	while z > 9 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > r.size.x - 12.0:
		z -= 1
	txt(Vector2(mid.x, r.end.y - 13.0 * k + z * 0.36), words, z, PAPER if on else Color(0.12, 0.10, 0.12), 1, null, 3 if on else 0)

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
	telling = 0
	main.sfx.play("click")
