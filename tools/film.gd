extends SceneTree
## The camera for the trailer: everything filmed is the game itself. One shot per run, so several can be filmed side by side.
##   xvfb-run -a -s "-screen 0 2560x1440x24" godot --path . --resolution 2560x1440 --fixed-fps 240 -s tools/film.gd -- only=bay out=/folder
## It draws 240 pictures a second and keeps three out of four; blending each three gives 60 a second with the blur of a real camera.
## With sound=1 no pictures are kept: add --fixed-fps 60 --write-movie x.avi and the shot's sounds are in that film, from the frame printed.
## hero=nunzia seed=3 alone plays that match and lists its best fights with that hero in them.
## small=1 keeps ten pictures only, for a quick look. The shots are those in SHOTS and FIGHTS.
const SHOTS := {
	"bay": 5.89, "green": 2.95, "red": 2.95, "city": 3.88,
	"card": 2.6}
## Real fights, found by playing whole matches: who the player's hero is, the match, the second, the middle, the hour of the day.
const FIGHTS := {
	"south": ["gaetano", 7, 353.5, Vector2(79, 82), 0.12], "square": ["nunzia", 3, 803.0, Vector2(80, 42), 0.50],
	"bridge": ["carmela", 5, 836.5, Vector2(80, 46), 0.75], "home": ["gaetano", 7, 921.5, Vector2(25, 48), 0.95],
	"north": ["sasa", 9, 1076.5, Vector2(87, 12), 0.50], "west": ["ciuccio", 8, 913.0, Vector2(61, 52), 0.90]}

var main: Node
var opts := {}
var g: MatchView
var words: Label
var shade: TextureRect
var jobs: Array[int] = []
var secs := 1.0

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()

func _go() -> void:
	var shot: String = opts.get("only", "find")
	secs = SHOTS.get(shot, 3.25)
	main = load("res://view/main.tscn").instantiate()
	main.opts = {"seed": "3", "quality": "2", "natale": "0"}
	City.feast = 0
	if FIGHTS.has(shot):
		main.opts.merge({"hero": FIGHTS[shot][0], "seed": str(FIGHTS[shot][1]), "auto": "1"}, true)
	if shot == "find":
		main.opts.merge({"hero": opts.hero, "seed": opts.seed, "auto": "1"}, true)
	root.add_child(main)
	main.sfx.set_levels(0.8, 0.0)
	main.settings.fps = false                       # it would show how fast the filming goes, not the game
	Engine.max_fps = 0
	_letters()
	for i in 30:
		await process_frame
	match shot:
		"bay", "card":
			await _terrace(shot)
		"green", "red", "city":
			main.menu.hide()
			main.start(true)
			await _ready_match()
			g.hud.visible = false
			g.aware.visible = false
			await call("_" + shot)
		"find":
			await _ready_match()
			_find()
		_:
			await _ready_match()
			await _fight(FIGHTS[shot])
	quit()

func _ready_match() -> void:
	while main.match_view == null or not main.match_view.built:
		await process_frame
	g = main.match_view
	g.intro = 0.0
	g.pointer.process_mode = Node.PROCESS_MODE_DISABLED
	Input.warp_mouse(Vector2(3, 3))

func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)

## Starts and stops gently, but moves evenly in between.
func _glide(u: float) -> float:
	return lerpf(u, _ease(u), 0.45)

## Runs the shot: `move` gets 0 to 1. `say` comes up in the middle of it.
func _shot(move: Callable, say := "") -> void:
	words.text = say
	for i in 90:                                    # let shadows, sky and fog settle on the first picture
		move.call(0.0)
		await process_frame
	var fps := 60 if opts.has("sound") else 240
	var n := roundi(secs * 60.0) * fps / 60
	var kept := 0
	print("FILM %s from %d, %d pictures" % [opts.only, Engine.get_frames_drawn(), n])
	for i in n:
		var u := i / float(n - 1)
		move.call(u)
		words.modulate.a = smoothstep(0.10, 0.28, u) * (1.0 - smoothstep(0.86, 0.97, u)) if say != "" else 0.0
		if say != "":
			shade.modulate.a = words.modulate.a
		var keep: bool = i % (n / 10) == 0 if opts.has("small") else i % 4 < 3
		if keep and not opts.has("sound"):
			await RenderingServer.frame_post_draw
			var pic := root.get_texture().get_image()
			var to := "%s/%s_%05d.jpg" % [opts.out, opts.only, kept]
			kept += 1
			jobs.append(WorkerThreadPool.add_task(func() -> void: pic.save_jpg(to, 0.95)))
			if jobs.size() > 4:                          # a few at a time, so the memory does not fill up
				WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
		await process_frame
	while not jobs.is_empty():
		WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
	print("FILM done")

func _look(cam: Camera3D, at: Vector3, to: Vector3, fov: float) -> void:
	cam.position = at
	cam.look_at(to)
	cam.fov = fov

func _letters() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	shade = TextureRect.new()                       # a little dark behind the words
	var ramp := GradientTexture2D.new()
	ramp.fill_to = Vector2(0, 1)
	ramp.gradient = Gradient.new()
	ramp.gradient.set_color(0, Color(0.05, 0.03, 0.10, 0.0))
	ramp.gradient.set_color(1, Color(0.05, 0.03, 0.10, 0.78))
	shade.texture = ramp
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.62
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.modulate.a = 0.0
	layer.add_child(shade)
	words = _text(layer, 92, Color(1.0, 0.94, 0.82))
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	words.offset_bottom = -90.0

func _text(into: Node, size: int, c: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://art/fonts/NotoSerif-Bold.ttf"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.75))
	l.add_theme_constant_override("shadow_outline_size", 22)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 4)
	into.add_child(l)
	return l

# ---------------------------------------------------------------- the shots

func _terrace(shot: String) -> void:
	main.menu.hide()
	var t: TitleScene = main.menu.scene
	t.set_process(false)
	if t.hero:
		t.hero.visible = false
	if shot == "card":
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		words.get_parent().add_child(box)
		var pic := TextureRect.new()
		pic.texture = Menu.EMBLEM
		pic.custom_minimum_size = Vector2(0, 330)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(pic)
		var two := HBoxContainer.new()
		two.alignment = BoxContainer.ALIGNMENT_CENTER
		two.add_theme_constant_override("separation", 0)
		box.add_child(two)
		_text(two, 150, Color(0.52, 0.86, 0.50)).text = "River"
		_text(two, 150, Color(1.0, 0.50, 0.30)).text = "Rivals"
		shade.anchor_top = 0.0
		shade.texture.gradient.set_color(0, Color(0.10, 0.04, 0.12, 0.22))
		shade.texture.gradient.set_color(1, Color(0.08, 0.03, 0.12, 0.62))
		await _shot(func(u: float) -> void:
			box.modulate.a = smoothstep(0.04, 0.24, u)
			shade.modulate.a = 1.0
			_look(t.cam, Vector3(-3.4, 4.1, -15.0).lerp(Vector3(-3.2, 4.5, -16.2), u), Vector3(8.0, 6.5, -80), 40.0))
		return
	var cat := Creatures.spawn("gatto")
	t.add_child(cat)
	cat.position = Vector3(-3.0, 0.76, -7.2)
	cat.rotation.y = 1.9
	cat.scale = Vector3.ONE * 0.6
	await _shot(func(u: float) -> void:
		var k := lerpf(u, _ease(u), 0.7)
		_look(t.cam, Vector3(-4.35, 1.30, -4.9).lerp(Vector3(-3.4, 4.1, -14.0), k), Vector3(3.0, 3.2, -60).lerp(Vector3(9, 5.0, -80), k), 40.0))

func _green() -> void:
	await _match_shot(38.0, 0.55, 0.55, func(u: float) -> Array:
		_kindle(0, u, 0.12)
		return [Vector3(10.8, 4.2, 67.0).lerp(Vector3(11.6, 3.5, 63.6), _glide(u)), Vector3(17.6, 5.6, 50.0), 38.0])

func _red() -> void:
	await _match_shot(61.0, 0.62, 0.62, func(u: float) -> Array:
		_kindle(1, u, 0.06)
		return [Vector3(153.0, 14.5, 66.5).lerp(Vector3(149.0, 13.0, 67.0), _glide(u)), Vector3(142.0, 2.8, 50.5), 40.0], "Two pizzerias.")

func _city() -> void:
	await _match_shot(66.0, 0.35, 0.85, func(u: float) -> Array:
		var k := _glide(u)
		return [Vector3(80.0, 9.0, 74.0).lerp(Vector3(80.0, 19.0, 88.0), k), Vector3(80.0, 3.0, 40.0).lerp(Vector3(80.0, 2.0, 38.0), k), 42.0], "One Naples.")

## The Great Oven catches at `when`, the others after it, the nearest first.
func _kindle(team: int, u: float, when: float) -> void:
	for v: UnitView in g.views.values():
		if v.unit.team != team or not (v.unit.kind in [Unit.Kind.CORE, Unit.Kind.TOWER]):
			continue
		var home := Vector2(16.0 if team == 0 else 144.0, 50.0)
		var late := 0.0 if v.unit.kind == Unit.Kind.CORE else 0.10 + 0.012 * v.unit.pos.distance_to(home)
		var x := (u - when - late) / 0.16
		v.kindle(0.0 if x <= 0.0 else minf(x, 1.0) + 0.35 * sin(PI * clampf(x * 0.7, 0.0, 1.0)))

## The match plays on; the camera moves by `path`, which gives [place, what it looks at, lens]. The hour goes from `h0` to `h1`.
func _match_shot(at: float, h0: float, h1: float, path: Callable, say := "") -> void:
	_run_to(at)
	var now := [0.0]
	g.filming = func(_dt: float) -> void:
		var p: Array = path.call(now[0])
		var far: float = clampf((p[0] as Vector3).distance_to(p[1]), 24.0, 60.0)
		g.focus = Vector2(p[1].x, p[1].z)
		g.scenery.hour_override = lerpf(h0, h1, _ease(now[0]))
		g.scenery.frame(g.cam, far)
		g.cam.near = 0.2
		g.cam.far = 500.0
		_look(g.cam, p[0], p[1], p[2])
	await _shot(func(u: float) -> void: now[0] = u, say)

func _run_to(at: float) -> void:
	while g.world.t < at:
		g.world.events.clear()
		g.world.step()
	g.world.events.clear()

## Real play from the player's own camera, which drifts after the middle of the fight.
func _fight(f: Array) -> void:
	_run_to(f[2])
	var eye := [_middle(f[3]), Vector2.ZERO]
	g.zoom = 19.5
	g.filming = func(dt: float) -> void:
		var goal := _middle(eye[0])
		var pull: Vector2 = (goal - eye[0]) * 2.2 - eye[1] * 3.0            # a soft spring: the camera never jumps
		eye[1] += pull * dt
		eye[0] += eye[1] * dt
		g.focus = eye[0]
		g.scenery.hour_override = f[4]
		g.cam.position = Vector3(g.focus.x, g.zoom * 0.84, g.focus.y + g.zoom * 0.58)
		g.cam.look_at(Vector3(g.focus.x, 0, g.focus.y - 0.2))
		g.scenery.frame(g.cam, g.zoom)
	await _shot(func(_u: float) -> void: pass)

func _middle(at: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for h in g.world.heroes:
		if h.alive and h.pos.distance_to(at) < 13.0:
			sum += h.pos
			n += 1
	return sum / n if n > 0 else at

func _find() -> void:
	var w := g.world
	var me := g.me
	var rows := []
	var t0 := Time.get_ticks_msec()
	while w.t < 1100.0 and w.winner < 0 and Time.get_ticks_msec() - t0 < 60000:
		w.events.clear()
		w.step()
		var side := [0, 0]
		var mid := Vector2.ZERO
		var dead := 0
		for h in w.heroes:
			if not h.alive:
				dead += 1
			elif me.alive and h.pos.distance_to(me.pos) < 9.0:
				side[h.team] += 1
				mid += h.pos
		var n: int = side[0] + side[1]
		rows.append([w.t, (n + mini(side[0], side[1]) * 1.5) if side[0] and side[1] else 0.0, mid / maxi(n, 1), dead, w.events.size()])
	var out := []
	var long := 98                                 # as many steps as a fight on film
	for i in range(30, rows.size() - long, 15):
		var sum := 0.0
		var busy := 0
		for k in long:
			sum += rows[i + k][1]
			busy += rows[i + k][4]
		var fell := 0
		for k in range(15, long - 15):
			fell += maxi(0, rows[i + k][3] - rows[i + k - 1][3])
		out.append([sum / long + fell * 2.5 + busy * 0.012, rows[i][0], rows[i + long / 2][2], sum / long, fell, busy])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var said := []
	for r: Array in out:
		if said.size() < 5 and not said.any(func(x: float) -> bool: return absf(x - r[1]) < 9.0):
			said.append(r[1])
			print("FIGHT %s %s  score %.1f  second %.1f  at %s  crowd %.1f  fell %d  events %d" % [opts.hero, opts.seed, r[0], r[1], r[2].round(), r[3], r[4], r[5]])
