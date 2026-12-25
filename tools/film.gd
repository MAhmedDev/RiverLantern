extends SceneTree
## The camera for the trailer. Everything filmed is the game itself, drawn at the highest preset.
## Filming:  xvfb-run -a -s "-screen 0 3840x2160x24" godot --path . --resolution 3840x2160 --fixed-fps 60 -s tools/film.gd -- out=/folder [fps=60] [only=bay]
##           One picture per frame, named after its shot. (Godot's own movie writer is tied to the size of the project's window.)
## Looking for places:  tools/screen.sh godot --path . --resolution 1600x900 -s tools/film.gd -- scout=/folder
var main: Node
var opts := {}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()

func _go() -> void:
	main = load("res://view/main.tscn").instantiate()
	main.opts = {"seed": "3", "quality": "2", "natale": "0"}
	City.feast = 0
	root.add_child(main)
	for i in 30:
		await process_frame
	if opts.has("scout"):
		await _scout(opts.scout)
	else:
		await _opening()
	quit()

func _snap(to: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(to, 0.92)

func _scout(dir: String) -> void:
	main.menu.hide()
	var t: TitleScene = main.menu.scene
	t.set_process(false)
	if t.hero: t.hero.visible = false
	var n := 0
	for v: Array in [[Vector3(-7, 3.2, -8), Vector3(2, 0, -60), 40.0], [Vector3(10, 6, -12), Vector3(-10, -2, -60), 32.0], [Vector3(0, 1.0, -11), Vector3(6, 2, -80), 50.0], [Vector3(-14, 9, 2), Vector3(4, -3, -40), 36.0]]:
		t.cam.position = v[0]; t.cam.look_at(v[1]); t.cam.fov = v[2]
		await _snap("%s/t%d.jpg" % [dir, n]); n += 1
	main.start(true)
	var g: MatchView = main.match_view
	g.intro = 0.0
	g.hud.visible = false
	g.aware.visible = false
	g.scenery.hour_override = float(opts.get("hour", "0.25"))
	for i in 30 * 40:
		g.world.step()
	n = 0
	for v: Array in [[Vector3(80, 2.2, 112), Vector3(80, 3, 60), 45.0], [Vector3(47, 5, 116), Vector3(60, 3, 60), 35.0], [Vector3(24, 14, 108), Vector3(18, 3, 50), 35.0], [Vector3(24, 3.0, 62), Vector3(16, 6, 50), 40.0],
			[Vector3(20, 2.0, 58.5), Vector3(15.6, 6, 50), 45.0], [Vector3(80, 9, 66), Vector3(80, 3, 20), 40.0], [Vector3(92, 3.0, 50.0), Vector3(80, 1.5, 47), 45.0], [Vector3(40, 22, 100), Vector3(80, 0, 20), 40.0]]:
		g.filming = func(_dt: float) -> void:
			g.cam.position = v[0]; g.cam.look_at(v[1]); g.cam.fov = v[2]; g.cam.far = 400.0
			g.focus = Vector2(v[1].x, v[1].z)
			g.scenery.frame(g.cam, 60.0)
		await _snap("%s/m%d.jpg" % [dir, n]); n += 1

# ---------------------------------------------------------------- the opening

var jobs: Array[int] = []
var words: Label
var shade: TextureRect
var g: MatchView

func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)

## Runs one shot: `move` gets 0 to 1. `say` comes up in the middle of it.
func _shot(name: String, secs: float, move: Callable, say := "") -> void:
	if opts.has("only") and opts.only != name:
		return
	words.text = say
	words.modulate.a = 0.0
	shade.modulate.a = 0.0
	for i in 12:                                    # let shadows, sky and fog settle on the first picture
		move.call(0.0)
		await process_frame
	var n := roundi(secs * float(opts.get("fps", "60")))
	for i in n:
		var u := i / float(n - 1)
		move.call(u)
		words.modulate.a = smoothstep(0.12, 0.30, u) * (1.0 - smoothstep(0.90, 0.99, u)) if say != "" else 0.0
		shade.modulate.a = words.modulate.a
		await RenderingServer.frame_post_draw
		var pic := root.get_texture().get_image()
		var to := "%s/%s_%04d.jpg" % [opts.out, name, i]
		jobs.append(WorkerThreadPool.add_task(func() -> void: pic.save_jpg(to, 0.96)))
		if jobs.size() > 6:                          # a few at a time, so the memory does not fill up
			WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
		await process_frame
	while not jobs.is_empty():
		WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
	print("FILM %s %d" % [name, n])

func _look(cam: Camera3D, at: Vector3, to: Vector3, fov: float) -> void:
	cam.position = at
	cam.look_at(to)
	cam.fov = fov

func _opening() -> void:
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
	layer.add_child(shade)
	words = Label.new()
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	words.offset_bottom = -90.0
	words.add_theme_font_override("font", load("res://art/fonts/NotoSerif-Bold.ttf"))
	words.add_theme_font_size_override("font_size", 92)
	words.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	words.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.75))
	words.add_theme_constant_override("shadow_outline_size", 22)
	words.add_theme_constant_override("shadow_offset_x", 0)
	words.add_theme_constant_override("shadow_offset_y", 4)
	layer.add_child(words)
	main.menu.hide()
	var t: TitleScene = main.menu.scene
	t.set_process(false)
	if t.hero:
		t.hero.visible = false
	var cat := Creatures.spawn("gatto")
	t.add_child(cat)
	cat.position = Vector3(-3.0, 0.76, -7.2)
	cat.rotation.y = 1.9
	cat.scale = Vector3.ONE * 0.6
	await _shot("bay", 3.4, func(u: float) -> void:
		var k := lerpf(u, _ease(u), 0.6)
		_look(t.cam, Vector3(-4.35, 1.30, -4.9).lerp(Vector3(-3.4, 4.1, -15.0), k), Vector3(3.0, 3.2, -60).lerp(Vector3(11, 5.0, -80), k), 40.0))
	main.start(true)
	g = main.match_view
	g.intro = 0.0
	g.hud.visible = false
	g.aware.visible = false
	g.pointer.process_mode = Node.PROCESS_MODE_DISABLED
	await _match_shot("green", 38.0, 2.4, 0.62, 0.62, func(u: float) -> Array:
		_kindle(0, u, 0.22)
		var k := 1.0 - pow(1.0 - u, 1.6)
		return [Vector3(10.5, 4.6, 69.0).lerp(Vector3(11.5, 3.2, 63.5), k), Vector3(17.6, 5.6, 50.0), 38.0])
	await _match_shot("red", 61.0, 2.0, 0.66, 0.66, func(u: float) -> Array:
		_kindle(1, u, 0.12)
		var k := 1.0 - pow(1.0 - u, 1.6)
		return [Vector3(149.5, 4.6, 69.0).lerp(Vector3(148.5, 3.2, 63.5), k), Vector3(142.4, 5.6, 50.0), 38.0], "Two pizzerias.")
	await _match_shot("river", 66.0, 2.2, 0.72, 1.0, func(u: float) -> Array:
		_kindle(0, 1.0, 0.0)
		_kindle(1, 1.0, 0.0)
		var k := _ease(u)
		return [Vector3(80.0, 5.5, 68.0).lerp(Vector3(80.0, 15.0, 82.0), k), Vector3(80.0, 3.0, 40.0).lerp(Vector3(80.0, 3.5, 32.0), k), 42.0], "One Naples.")

## The Great Oven catches at `when`, the others after it, the nearest first.
func _kindle(team: int, u: float, when: float) -> void:
	for v: UnitView in g.views.values():
		if v.unit.team != team or not (v.unit.kind in [Unit.Kind.CORE, Unit.Kind.TOWER]):
			continue
		var home := Vector2(16.0 if team == 0 else 144.0, 50.0)
		var late := 0.0 if v.unit.kind == Unit.Kind.CORE else 0.10 + 0.012 * v.unit.pos.distance_to(home)
		var x := (u - when - late) / 0.16
		v.kindle(0.0 if x <= 0.0 else minf(x, 1.0) + 0.35 * sin(PI * clampf(x * 0.7, 0.0, 1.0)))

## `at`: the second of the match it is filmed at. `path` gives [place, what it looks at, lens]. The hour goes from `h0` to `h1`.
func _match_shot(name: String, at: float, secs: float, h0: float, h1: float, path: Callable, say := "") -> void:
	if opts.has("only") and opts.only != name:
		return
	while g.world.t < at:
		g.world.step()
		g.world.events.clear()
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
		for v: UnitView in g.views.values():          # no outline round whatever the mouse happens to be over
			if v.unit.kind in [Unit.Kind.CORE, Unit.Kind.TOWER]:
				v.mob.material_overlay = null
	await _shot(name, secs, func(u: float) -> void: now[0] = u, say)
