class_name SettingsPage extends RefCounted
## Every setting on one page with four tabs. The title opens it from its corner, a match with Escape.
## Drawn by whichever of the two is showing (ui); hud is empty at the title.
const TABS := ["Game", "Screen", "Sound", "Controls"]
const SIZES := [70, 80, 90, 100]
const WIDE := 760.0
const TALL := 560.0
const LINE := Color(0.24, 0.31, 0.52)
static var tab := 0

static func draw(ui: Ui, main: Node, close: Callable, hud: Hud = null) -> void:
	ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color(0.01, 0.02, 0.06, 0.6))
	var r := Rect2(((ui.size - Vector2(WIDE, TALL)) * 0.5).round(), Vector2(WIDE, TALL))
	ui.panel(r, Color(0.07, 0.07, 0.1, 0.98))
	ui.txt(r.position + Vector2(32, 48), "Settings", 28, Ui.BRASS, 0, ui.serif)
	for i in TABS.size():
		ui.button(Rect2(r.position + Vector2(32 + i * 176.0, 68), Vector2(168, 34)), TABS[i], _open.bind(main, i), tab == i, 16)
	if tab == 3:
		_controls(ui, r)
	else:
		var rows: Array = [_game, _screen, _sound][tab].call(main, hud)
		for i in rows.size():
			_row(ui, main, Rect2(r.position + Vector2(32, 116 + i * 52.0), Vector2(WIDE - 64, 48)), rows[i])
	if hud:
		ui.button(Rect2(r.position + Vector2(32, TALL - 52), Vector2(200, 34)), "Leave match", func() -> void: hud.leave.emit())
	ui.button(Rect2(r.end - Vector2(232, 52), Vector2(200, 34)), "Resume" if hud else "Done", close, true)

static func _open(main: Node, i: int) -> void:
	tab = i
	main.sfx.play("click")

## One setting: what it is, a line about it, and its value between two arrows. A click on the value takes the next one.
static func _row(ui: Ui, main: Node, a: Rect2, row: Array) -> void:
	ui.draw_line(Vector2(a.position.x, a.end.y + 2), Vector2(a.end.x, a.end.y + 2), Color(LINE, 0.6), 1.0)
	ui.txt(a.position + Vector2(4, 20), row[0], 16, Ui.PAPER, 0, null, 0)
	ui.txt_fit(a.position + Vector2(4, 39), row[1], 386, 12, Ui.DIM)
	var step := func(dir: int) -> void:
		row[3].call(dir)
		main._save()
		main.sfx.play("click")
	var x := a.end.x - 290.0
	ui.button(Rect2(x, a.position.y + 7, 44, 34), "<", step.bind(-1), false, 16)
	ui.button(Rect2(a.end.x - 44, a.position.y + 7, 44, 34), ">", step.bind(1), false, 16)
	var mid := Rect2(x + 48, a.position.y + 8, 194, 32)
	ui.slab(mid, Color(0.03, 0.05, 0.12, 0.8), LINE, 1.0, 7.0)
	ui.hot(mid, step.bind(1))
	ui.txt(mid.get_center() + Vector2(0, 5), row[2], 14, Ui.PAPER, 1, null, 0)

static func _switch(s: Dictionary, k: String, usual: bool, name: String, about: String, yes := "On", no := "Off") -> Array:
	return [name, about, yes if s.get(k, usual) else no, func(_d: int) -> void: s[k] = not s.get(k, usual)]

static func panel_size(s: Dictionary) -> int:
	return clampi(int(s.get("hud", 80)), SIZES[0], SIZES[-1])

static func _game(main: Node, hud: Hud) -> Array:
	var s: Dictionary = main.settings
	return [
		["Size of the panels", "The bars, the small map and your abilities", "%d%%" % panel_size(s), func(d: int) -> void: s["hud"] = SIZES[posmod(SIZES.find(panel_size(s)) + d, SIZES.size())]],
		_switch(s, "cast_on_release", false, "Cast abilities", "On release shows the range while you hold the key", "On key release", "On key press"),
		_switch(s, "edge_pan", true, "Edge scrolling", "The camera moves when the mouse touches the edge"),
		_switch(s, "camera_kick", true, "Camera kick", "A small knock of the camera on heavy hits"),
		["You, friend, foe", "Yellow, blue and red suit every kind of colour blindness", "Yellow, blue, red" if Game.apart else "Green, blue, red", func(_d: int) -> void: _apart(s, hud)],
		["Hints", "Switched on again, they start from the beginning", "On" if s.get("hints", true) else "Off", func(_d: int) -> void: _hints(s, hud)],
		_switch(s, "fps", true, "Frame counter", "In the corner, top left")]

static func _screen(main: Node, hud: Hud) -> Array:
	var s: Dictionary = main.settings
	var about := {"screen": "F11 changes it at any time", "window_size": "Only sizes that fit your screen", "render_scale": "Lower is faster; texts stay sharp", "vsync": "Stops the picture from tearing", "fps_cap": "Frames a second at most"}
	var out := [["Graphics", "Low, High or Ultra", Menu.GRAPHICS[int(s.get("quality", 2))], func(d: int) -> void: _graphics(main, hud, posmod(int(s.get("quality", 2)) + d, 3))]]
	for q: Dictionary in main.display_rows():
		out.append([q.label, about.get(q.key, ""), q.value, func(d: int) -> void: main.display_step(q.key, d)])
	return out

static func _sound(main: Node, _hud: Hud) -> Array:
	var s: Dictionary = main.settings
	var out := []
	for k: Array in [["sound", "Sound", "Blows, voices, the street and the sea"], ["music", "Music", "The band"]]:
		out.append([k[1], k[2], "%d%%" % roundi(s[k[0]] * 100), func(d: int) -> void:
			s[k[0]] = posmod(roundi(s[k[0]] * 10.0) + d, 11) / 10.0
			main.sfx.set_levels(s.sound, s.music)])
	return out

static func _controls(ui: Ui, r: Rect2) -> void:
	var keys := [["Right click", "move or attack"], ["Q  W  E  R", "abilities"], [TabGuard.learn + " + Q W E R", "learn an ability"], ["D", "shortcut"], ["F", "espresso, or the slipper"], ["1  2  3", "choose a topping"], ["A, then click", "attack-move"], ["X", "attack-move at the pointer"], ["S", "stop"],
		["B", "go home"], ["P", "shop"], ["Z", "undo a purchase"], ["Enter", "ask your team"], ["Tab", "scores"], ["T", "buy from the coat, throw a brick"], ["G or Alt + click", "call allies to a spot"], ["1  2  3  4", "speak with your hands"], ["Space", "center on yourself"], ["Y", "lock or free the camera"], ["Mouse wheel", "zoom"]]
	for i in keys.size():
		@warning_ignore("integer_division")
		var p := r.position + Vector2(36 + (i / 9) * 354.0, 142 + (i % 9) * 38.0)
		ui.slab(Rect2(p + Vector2(0, -18), Vector2(122, 26)), Color(0.14, 0.20, 0.38), LINE, 1.0, 6.0)
		ui.txt(p + Vector2(61, 0), keys[i][0], 13, Ui.PAPER, 1, null, 0)
		ui.txt_fit(p + Vector2(134, 0), keys[i][1], 204, 14, Ui.PAPER)

static func _graphics(main: Node, hud: Hud, q: int) -> void:
	if hud:
		main.settings.quality = q
		hud.game.scenery.restyle(q)
	else:
		main.menu._graphics(q)

## Off, or on and told from the beginning again.
static func _hints(s: Dictionary, hud: Hud) -> void:
	s["hints"] = not s.get("hints", true)
	s["seen"] = []
	if hud:
		hud.hints.now = ""

## Colours that players with any kind of colour blindness can tell apart.
static func _apart(s: Dictionary, hud: Hud) -> void:
	Game.apart = not Game.apart
	s["apart"] = Game.apart
	if hud:
		for v: UnitView in hud.game.views.values():
			v.mark(hud.game.my_team)
