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
	var q := int(main.settings.get("quality", 1))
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

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if click_at(e.position):
			get_viewport().set_input_as_handled()

func _draw() -> void:
	begin()
	if stalling:
		_stall()
		return
	var soft := Color(0.80, 0.77, 0.74)      # quieter than PAPER but still clear over scenery
	var s: Dictionary = main.settings
	# Shade the sides so text reads over the scenery
	var dark := Color(0.03, 0.025, 0.06)
	for side in 2:
		var x0 := 0.0 if side == 0 else size.x
		var x1 := 860.0 if side == 0 else size.x - 720.0
		for i in 16:      # eased, so the two shades fade out instead of meeting in a visible line
			var a := Color(dark, 0.94 * pow(1.0 - i / 16.0, 1.9))
			var b := Color(dark, 0.94 * pow(1.0 - (i + 1) / 16.0, 1.9))
			var xa := lerpf(x0, x1, i / 16.0)
			var xb := lerpf(x0, x1, (i + 1) / 16.0)
			draw_polygon(PackedVector2Array([Vector2(xa, 0), Vector2(xb, 0), Vector2(xb, size.y), Vector2(xa, size.y)]), PackedColorArray([a, b, b, a]))
	txt(Vector2(60, 84), Game.TITLE, 56, Color(1.0, 0.82, 0.48), 0, serif, 8)
	txt(Vector2(64, 114), Game.TAGLINE, 17, soft)
	# Hero grid
	draw_rect(Rect2(44, 134, 660, 362), Color(0.05, 0.045, 0.08, 0.55))
	for i in 5:
		var role: String = Heroes.ROLES[i]
		var x := 60.0 + i * 128.0
		txt(Vector2(x + 58, 158), role.capitalize(), 15, BRASS.lightened(0.25), 1)
		var two := Heroes.for_role(role)
		for j in two.size():
			var key: String = two[j]
			var r := Rect2(x, 168 + j * 109, 116, 104)
			var on: bool = s.hero == key
			draw_rect(r, Heroes.DB[key].color.darkened(0.62 if on else 0.78))
			if main.portraits.has(key):
				draw_texture_rect(main.portraits[key], Rect2(r.position + Vector2(17, 3), Vector2(82, 82)), false)
			txt(r.position + Vector2(58, 98), Heroes.DB[key].name, 14, PAPER, 1)
			draw_rect(r, Color(1, 0.85, 0.5) if on else (BRASS if r.has_point(mouse()) else Color(0.3, 0.28, 0.28)), false, 3.0 if on else 1.5)
			hot(r, _pick.bind(key))
	# Selected hero
	var d: Dictionary = Heroes.DB[s.hero]
	var ix := 1140.0
	panel(Rect2(ix - 24, 74, size.x - ix - 4, 496), Color(0.05, 0.045, 0.08, 0.66))
	txt(Vector2(ix, 116), d.name, 34, d.color.lightened(0.35), 0, serif, 6)
	txt(Vector2(ix, 142), "%s   -   %s" % [d.title, Heroes.ROLE_NAMES[d.role]], 14, soft)
	wrap_text(Vector2(ix, 170), d.blurb, size.x - ix - 50, 14, PAPER)
	txt(Vector2(ix, 236), "Passive: " + d.passive.name, 15, BRASS)
	wrap_text(Vector2(ix, 255), d.passive.desc, size.x - ix - 50, 13, soft)
	for i in 4:
		var a: Dictionary = d.abilities[i]
		var r := Rect2(ix, 304 + i * 62, 50, 50)
		ability_icon(r, s.hero, i, d.color)
		draw_rect(r, BRASS, false, 1.5)
		txt(r.position + Vector2(4, 14), "QWER"[i], 12)
		txt(Vector2(ix + 62, r.position.y + 15), a.name, 15, PAPER)
		wrap_text(Vector2(ix + 62, r.position.y + 33), a.desc, size.x - ix - 110, 12, soft)
		if r.has_point(mouse()):
			tip = {"title": a.name, "body": ability_text(s.hero, i), "pos": r.position}
	# Match options
	panel(Rect2(60, 520, 628, 300), Color(0.05, 0.045, 0.08, 0.72))
	_row("Enemy bots", 536, "enemy")
	_row("Allied bots", 577, "ally")
	txt(Vector2(80, 638), "Your side", 15)
	for i in 2:
		button(Rect2(200 + i * 153, 618, 145, 30), Game.TEAM[i] + (" (left)" if i == 0 else " (right)"), _choose.bind("side", i), int(s.side) == i, 14)
	txt(Vector2(80, 679), "Match", 15)
	button(Rect2(200, 659, 145, 30), "Full evening", _choose.bind("short", false), not s.short, 14)
	button(Rect2(353, 659, 145, 30), "Quick bite", _choose.bind("short", true), s.short, 14)
	txt(Vector2(512, 679), "13 minutes or so" if s.short else "22 minutes or so", 13, soft)
	txt(Vector2(80, 720), "Cast on", 15)
	button(Rect2(200, 700, 110, 30), "Key press", _choose.bind("cast_on_release", false), not s.cast_on_release, 14)
	button(Rect2(318, 700, 150, 30), "Release (aim guide)", _choose.bind("cast_on_release", true), s.cast_on_release, 13)
	txt(Vector2(80, 761), "Graphics", 15)
	for i in 3:
		button(Rect2(200 + i * 118, 741, 110, 30), GRAPHICS[i], _graphics.bind(i), int(s.get("quality", 1)) == i, 14)
	wrap_text(Vector2(80, 794), "Bots play by your rules: same gold, damage and fog of war. " + {"easy": "Slow to react, misses last hits and skillshots. Good for learning.", "normal": "Plays the map sensibly, but can be outplayed.", "hard": "Quick, accurate, punishes mistakes and missing enemies.", "master": "Reacts in a fifth of a second, dodges most skillshots, rarely wastes anything."}[s.enemy], 590, 13, soft)
	button(Rect2(740, 724, 380, 74), "PLAY", func() -> void: main.start(), true, 30)
	button(Rect2(740, 808, 124, 40), "Watch bots", func() -> void: main.start(true))
	button(Rect2(868, 808, 124, 40), "The stall", _visit.bind(true))
	button(Rect2(996, 808, 124, 40), "Quit", func() -> void: get_tree().quit())
	draw_tip()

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

func _row(label: String, y: float, key: String) -> void:
	txt(Vector2(80, y + 20), label, 15)
	for i in 4:
		button(Rect2(200 + i * 118, y, 110, 30), LEVELS[i].capitalize(), _choose.bind(key, LEVELS[i]), main.settings[key] == LEVELS[i], 14)

func _graphics(q: int) -> void:
	_choose("quality", q)
	_set_scene()

func _choose(k: String, v: Variant) -> void:
	main.settings[k] = v
	main.sfx.play("click")

func _pick(k: String) -> void:
	main.settings.hero = k
	main.sfx.play("click")
