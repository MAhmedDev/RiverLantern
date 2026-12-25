extends SceneTree
## The camera for the trailer: everything filmed is the game itself. One shot per run, so several can be filmed side by side.
##   xvfb-run -a -s "-screen 0 2560x1440x24" godot --path . --resolution 2560x1440 --fixed-fps 240 -s tools/film.gd -- only=bay out=/folder
## It draws 240 pictures a second and keeps three out of four; blending each three gives 60 a second with the blur of a real camera.
## With sound=1 no pictures are kept: add --fixed-fps 60 --write-movie x.avi and the shot's sounds are in that film, from the frame printed.
## hero=nunzia seed=3 alone plays that match and lists its best fights with that hero in them.
## small=1 keeps ten pictures only, for a quick look. The shots are those in SHOTS.
const SHOTS := {          # in this order, in pictures at 60 a second
	"steal": 180, "green": 118, "red": 118, "city": 235,
	"scooter": 94, "cheese": 82, "horn": 84, "chandelier": 72, "piano": 66, "hoof": 60, "brawl": 100,
	"fall": 150, "card": 180}
## Big moves from real matches: who the player's hero is, the match, the second it lands, the place, the hour of the day.
const MOVES := {
	"scooter": ["ciuccio", 8, 529.37, Vector2(75.0, 52.4), 0.55], "cheese": ["ciuccio", 8, 805.33, Vector2(88.9, 45.1), 0.60],
	"horn": ["assunta", 31, 871.53, Vector2(41.4, 50.4), 0.66], "chandelier": ["nunzia", 21, 373.43, Vector2(79.4, 50.6), 0.72],
	"piano": ["totonno", 4, 1030.83, Vector2(77.8, 45.5), 0.78], "hoof": ["totonno", 33, 1058.85, Vector2(77.4, 48.8), 0.86],
	"brawl": ["totonno", 33, 951.93, Vector2(23.4, 50.2), 0.94],
	"fall": ["fiammetta", 12, 1056.47, Vector2(144, 50), 0.85]}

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
	secs = SHOTS.get(shot, 60) / 60.0
	main = load("res://view/main.tscn").instantiate()
	main.opts = {"seed": "3", "quality": "2", "natale": "0"}
	City.feast = 0
	if MOVES.has(shot):
		main.opts.merge({"hero": MOVES[shot][0], "seed": str(MOVES[shot][1]), "auto": "1"}, true)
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
		"steal", "card":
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
			await call("_fall" if shot == "fall" else "_move", MOVES[shot])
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
func _shot(move: Callable, say := "", seen := Vector4(0.10, 0.28, 0.80, 0.94)) -> void:
	words.text = say
	if g:
		g.paused = true
	for i in 90:                                    # let shadows, sky and fog settle on the first picture
		move.call(0.0)
		await process_frame
	if g:
		g.paused = false
	var fps := 60 if opts.has("sound") else 240
	var n := roundi(secs * 60.0) * fps / 60
	var kept := 0
	print("FILM %s from %d, %d pictures" % [opts.only, Engine.get_frames_drawn(), n])
	for i in n:
		var u := i / float(n - 1)
		move.call(u)
		words.modulate.a = smoothstep(seen.x, seen.y, u) * (1.0 - smoothstep(seen.z, seen.w, u)) if say != "" else 0.0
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
		var far := _gull(t, 0.9)
		var night := ColorRect.new()
		night.color = Color(0.03, 0.02, 0.06, 0.0)
		night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		words.get_parent().add_child(night)
		await _shot(func(u: float) -> void:
			var hit := 1.0 - pow(1.0 - clampf(u / 0.075, 0.0, 1.0), 3.0)          # lands, a little too large, and settles
			box.pivot_offset = box.size * 0.5
			box.scale = Vector2.ONE * (lerpf(1.45, 1.0, hit) + 0.025 * u)
			box.modulate.a = clampf(u / 0.03, 0.0, 1.0)
			shade.modulate.a = 0.75
			night.color.a = smoothstep(0.86, 1.0, u)
			_fly(far, Vector3(-16.0, 9.0, -40).lerp(Vector3(19.0, 13.0, -52), u), Vector3(35, 4, -12), u * secs)
			_look(t.cam, Vector3(-3.4, 4.1, -15.0).lerp(Vector3(-3.0, 4.7, -17.0), u), Vector3(8.0, 6.5, -80), 40.0))
		return
	for c in t.get_children():                     # the gull that always sits there steps aside for one that can fly
		if c is MeshInstance3D and c.position.distance_to(Vector3(-4.5, 0.76, -7.2)) < 0.1:
			c.visible = false
	var cat := Creatures.spawn("gatto")
	t.add_child(cat)
	cat.rotation.y = 2.75
	var gull := _gull(t, 0.5)
	var rail := 0.76
	await _shot(func(u: float) -> void:
		var x := u * secs
		var creep := smoothstep(0.0, 0.75, x)                     # low and slow, a wait, then the leap
		var leap := clampf((x - 0.98) / 0.42, 0.0, 1.0)
		var land := smoothstep(1.40, 1.75, x)
		cat.position = Vector3(lerpf(-3.0, -3.25, creep) - 1.35 * leap, rail + 0.50 * sin(PI * leap), -7.2)
		cat.rotation.z = 0.40 * cos(PI * leap) * smoothstep(0.0, 0.12, leap) * (1.0 - smoothstep(0.9, 1.0, leap))
		var low := smoothstep(0.55, 0.9, x) * (1.0 - smoothstep(0.98, 1.04, x)) + 0.7 * smoothstep(0.92, 1.0, leap) * (1.0 - land)
		cat.scale = Vector3(1.0 + 0.10 * low, 1.0 - 0.24 * low, 1.0 + 0.06 * low) * 0.6
		cat.set_instance_shader_parameter("pose", Vector4(x * 9.0, 0.45 * creep * (1.0 - smoothstep(0.6, 0.8, x)) + 0.9 * sin(PI * leap), 1.0 if leap <= 0.0 else clampf(leap * 0.55, 0.0, 1.0) if leap < 1.0 else lerpf(0.55, 1.0, land), 0.4))
		var up := maxf(x - 0.92, 0.0)
		var at := Vector3(-4.35, rail, -7.2) + Vector3(0.35 * up + 1.15 * up * up, 1.7 * up - 0.12 * up * up, -0.9 * up - 2.9 * up * up)
		var way := Vector3(0.35 + 2.3 * up, 1.7 - 0.24 * up, -0.9 - 5.8 * up)
		if up <= 0.0:
			gull.position = at
			gull.rotation = Vector3(0, -0.35 + 0.25 * smoothstep(0.66, 0.86, x), 0)          # it looks round, too late
			gull.get_child(1).visible = false
			gull.get_child(2).visible = false
		else:
			gull.get_child(1).visible = true
			gull.get_child(2).visible = true
			_fly(gull, at, way, up)
		var k := pow(clampf((x - 1.05) / 1.95, 0.0, 1.0), 1.7)
		_look(t.cam, Vector3(-4.05, 1.42, -4.55).lerp(Vector3(-4.0, 1.45, -4.8), smoothstep(0.0, 1.2, x)).lerp(Vector3(-2.6, 4.3, -12.5), k),
			Vector3(-4.0, 1.40, -9.0).lerp(Vector3(-1.2, 2.6, -18.0), smoothstep(0.9, 1.9, x)).lerp(Vector3(2.5, 5.2, -34.0), k), 40.0))

## A gull with real wings: the animal in the game keeps its own folded. Children: the body, the left wing, the right wing.
func _gull(into: Node, size: float) -> Node3D:
	var all := Node3D.new()
	into.add_child(all)
	all.scale = Vector3.ONE * size
	all.add_child(Creatures.spawn("gabbiano"))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.08, 0.92, 0.20 * side)
		all.add_child(arm)
		_feather(arm, Vector3(0.0, 0.0, 0.34 * side), Vector3(0.24, 0.055, 0.42), 0.0, Color(0.62, 0.66, 0.72))
		for i in 5:
			_feather(arm, Vector3(-0.20, -0.015, (0.12 + 0.14 * i) * side), Vector3(0.24, 0.022, 0.085), 0.12 * side, Color(0.80, 0.82, 0.85))
		var hand := Node3D.new()
		hand.position = Vector3(0.02, 0.0, 0.70 * side)
		arm.add_child(hand)
		_feather(hand, Vector3(0.0, 0.0, 0.22 * side), Vector3(0.15, 0.040, 0.30), 0.10 * side, Color(0.58, 0.62, 0.69))
		for i in 6:
			var a := (0.15 + 0.24 * i) * side
			_feather(hand, Vector3(-0.10 - 0.040 * (5 - i), -0.012, (0.10 + 0.105 * i) * side), Vector3(0.075, 0.016, 0.30 - 0.018 * (5 - i)), -0.95 * side + a * 0.62, Color(0.55, 0.59, 0.66) if i < 3 else Color(0.10, 0.10, 0.12))
	return all

func _feather(into: Node3D, at: Vector3, size: Vector3, turn: float, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 1.0
	b.height = 2.0
	b.radial_segments = 20
	b.rings = 10
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.75
	m.material_override = mat
	m.position = at
	m.scale = size
	m.rotation.y = turn
	into.add_child(m)

func _fly(b: Node3D, at: Vector3, way: Vector3, t: float) -> void:
	b.position = at
	var size := b.scale.x
	var flat := Vector2(way.x, way.z)
	b.rotation = Vector3(0, -flat.angle(), atan2(way.y, flat.length()) * 0.6)
	b.scale = Vector3.ONE * size
	var beat := t * 17.0
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var arm: Node3D = b.get_child(k + 1)
		arm.rotation.x = -side * (0.12 + 0.62 * sin(beat))
		(arm.get_child(arm.get_child_count() - 1) as Node3D).rotation.x = -side * (-0.15 + 0.60 * sin(beat - 0.9))

func _green() -> void:
	var gull := _gull(root, 0.95)
	await _match_shot(38.0, 0.34, 0.34, func(u: float) -> Array:
		_kindle(0, u, 0.16)
		_fly(gull, Vector3(5.0, 7.4, 60.0).lerp(Vector3(33.0, 13.0, 42.0), u * 1.05 + 0.02), Vector3(28, 5.6, -18), u * secs)
		return [Vector3(10.6, 3.9, 66.5).lerp(Vector3(11.8, 3.6, 62.6), u), Vector3(17.4, 5.7, 50.0), 38.0], "Two pizzerias.", Vector4(0.45, 0.62, 2.0, 3.0))

func _red() -> void:
	await _match_shot(61.0, 0.40, 0.40, func(u: float) -> Array:
		_kindle(1, u, 0.05)
		return [Vector3(149.4, 3.9, 66.5).lerp(Vector3(148.2, 3.6, 62.6), u), Vector3(142.6, 5.7, 50.0), 38.0], "Two pizzerias.", Vector4(-1.0, -0.5, 0.80, 0.94))

## After the gull, over the roofs and down to the bridge where the two sides meet.
func _city() -> void:
	var gull := _gull(root, 1.0)
	await _match_shot(66.0, 0.42, 0.58, func(u: float) -> Array:
		var k := lerpf(u, u * u, 0.45)
		var me := Vector3(80.0, 21.0, 93.0).lerp(Vector3(80.0, 6.0, 68.5), k)
		var lead := lerpf(7.5, 13.0, u)
		_fly(gull, me + Vector3(1.9 * sin(u * 5.2 + 0.6), -2.6 - 0.3 * u, -lead), Vector3(1.2 * cos(u * 5.2 + 0.6), -0.9, -4.0), u * secs)
		return [me, Vector3(80.0, 3.0, 46.0).lerp(Vector3(80.0, 2.2, 42.0), k), 42.0], "One Naples.", Vector4(0.08, 0.22, 0.60, 0.74))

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
func _match_shot(at: float, h0: float, h1: float, path: Callable, say := "", seen := Vector4(0.10, 0.28, 0.80, 0.94)) -> void:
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
	await _shot(func(u: float) -> void: now[0] = u, say, seen)

func _run_to(at: float) -> void:
	while g.world.t < at:
		g.world.events.clear()
		g.world.step()
	g.world.events.clear()

## One big move as it happened in the match, seen from closer and lower than one plays. Only the health bars and numbers stay on the glass.
func _bare() -> void:
	g.me = null                                     # nobody's eyes: no fog of war, no panels of one player
	g.hud.self_modulate.a = 0.0
	g.aware.visible = false

func _move(f: Array) -> void:
	_run_to(f[2] - secs * 0.56)                    # it lands a little after the middle of the shot
	_bare()
	var at: Vector2 = f[3]
	var now := [0.0]
	g.filming = func(_dt: float) -> void:
		var far := lerpf(16.0, 13.6, _glide(now[0])) * (1.2 if opts.only == "brawl" else 1.0)
		g.focus = at
		g.scenery.hour_override = f[4]
		_look(g.cam, Vector3(at.x, far * 0.70, at.y + far * 0.74), Vector3(at.x, 1.3, at.y - 0.4), g.cam.fov)
		g.scenery.frame(g.cam, 24.0)
		g.cam.near = 0.5
	await _shot(func(u: float) -> void: now[0] = u)

## The other side's Great Oven goes out, at half the speed: the last moment of a match that was won.
func _fall(f: Array) -> void:
	_run_to(f[2] - 0.30)
	_bare()
	g.hud.over.visible = false
	var now := [0.0]
	g.filming = func(_dt: float) -> void:
		g.focus = Vector2(143, 50)
		g.scenery.hour_override = f[4]
		g.scenery.frame(g.cam, 30.0)
		_look(g.cam, Vector3(149.0, 3.4, 65.0).lerp(Vector3(148.2, 3.2, 62.2), now[0]), Vector3(142.8, 5.4, 50.0), 38.0)
		g.cam.near = 0.2
		g.cam.far = 500.0
	await _shot(func(u: float) -> void:
		Engine.time_scale = 0.5
		now[0] = u)

## Plays the match to its end and lists every big move that hit two heroes or felled one, and when the Great Oven went out.
func _find() -> void:
	var w := g.world
	var t0 := Time.get_ticks_msec()
	var open := []
	while w.winner < 0 and Time.get_ticks_msec() - t0 < 88000:
		w.events.clear()
		w.step()
		for e in w.events:
			if e.t == "cast" and e.slot == 3:
				open.append({"u": e.u, "at": w.t, "hit": {}, "fell": 0, "land": 0.0, "from": Vector2.ZERO, "spot": e.aim if e.get("aim") is Vector2 else e.u.pos})
			elif e.t == "dmg" and e.v.kind == Unit.Kind.HERO and e.slot == 3:
				for o in open:
					if o.u == e.u:
						if o.hit.is_empty():
							o.land = w.t
							o.spot = e.v.pos
							o.from = o.u.pos
						o.hit[e.v.key] = true
			elif e.t == "kill" and e.v.kind == Unit.Kind.HERO:
				for o in open:
					if o.hit.has(e.v.key):
						o.fell += 1
			elif e.t == "win":
				print("WIN %s %s team %d at %.2f" % [opts.hero, opts.seed, e.team, w.t])
		for o in open.filter(func(o: Dictionary) -> bool: return w.t > o.at + 3.0):
			if o.hit.size() + o.fell >= 2:
				var near: int = w.heroes.filter(func(h: Unit) -> bool: return h.alive and h.pos.distance_to(o.spot) < 10.0).size()
				print("MOVE %-11s hit %d fell %d near %2d gap %.1f  open %.1f  %s %s %.2f after %.2f  Vector2(%.1f, %.1f)" % [o.u.key, o.hit.size(), o.fell, near,
					o.from.distance_to(o.spot), _openness(o.spot), opts.hero, opts.seed, o.land, o.land - o.at, o.spot.x, o.spot.y])
			open.erase(o)
	print("END ", w.t)

func _openness(p: Vector2) -> float:
	var n := 0.0
	for y in range(-2, 5):
		for x in range(-3, 4):
			if g.world.map.on_street(p + Vector2(x, y) * 2.0):
				n += 1.0
	return n / 49.0
