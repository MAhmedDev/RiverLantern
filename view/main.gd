extends Node
## Entry point: menu, hero selection, starting and ending matches.
##
## Test options (after --): pick=maren (menu only) quality=0-2 hero=tamsin auto=1 enemy=hard ally=hard skip=120 shot=/path.png quit=1

const SAVE := "user://settings.json"
const HABITS := "user://how_you_dodge.json"
var settings := {"hero": "tamsin", "enemy": "normal", "ally": "hard", "side": 0, "sound": 0.8, "music": 0.4, "cast_on_release": false, "quality": 1, "edge_pan": true, "shadows": true,
	"screen": "window", "window_size": [1600, 900], "render_scale": 100, "vsync": "on", "fps_cap": 0}
var sfx: Sfx
var menu: Menu
var match_view: MatchView
var portraits: Dictionary = {}
var habits := {}
var opts := {}

func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	_load()
	apply_display()
	sfx = Sfx.new()
	add_child(sfx)
	sfx.set_levels(settings.sound, settings.music)
	if opts.has("hero") or opts.has("watch"):
		await _make_portraits()
		settings.merge({"hero": opts.get("hero", "tamsin"), "enemy": opts.get("enemy", "hard"), "ally": opts.get("ally", "hard")}, true)
		start(opts.has("watch"))
		await _test_run()
	else:
		show_menu()
		_prepare()
		await get_tree().process_frame      # the title first, then the faces, one by one
		await _make_portraits()
		if opts.has("shot"):
			await get_tree().create_timer(1.0).timeout
			await _snap(opts.shot)
			get_tree().quit()

var field: GameMap          # the battlefield grid, the same in every match, made while the title screen shows
var _job := -1

## Does the slow, unseen half of building a match on another processor core.
func _prepare() -> void:
	if field == null and _job < 0:
		_job = WorkerThreadPool.add_task(func() -> void:
			var m := GameMap.new()
			Scenery.prepare(m)
			field = m, false, "prepare the battlefield")

func _exit_tree() -> void:
	_finish_preparing()

func _finish_preparing() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1

func _load() -> void:
	if FileAccess.file_exists(SAVE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			settings.merge(d, true)
	settings.side = int(settings.side)
	settings.quality = int(opts.get("quality", settings.quality))
	# Numbers come back from the file as decimals, and a file edited by hand may hold anything.
	settings.fps_cap = int(settings.fps_cap)
	settings.render_scale = int(settings.render_scale)
	settings.window_size = [int(settings.window_size[0]), int(settings.window_size[1])] if settings.window_size is Array and settings.window_size.size() == 2 else [1600, 900]
	for k: String in CHOICES:
		if not CHOICES[k].has(settings[k]):
			settings[k] = {"screen": "window", "window_size": [1600, 900], "render_scale": 100, "vsync": "on", "fps_cap": 0}[k]
	if opts.has("pick"):
		settings.hero = opts.pick
	if FileAccess.file_exists(HABITS):
		var h: Variant = JSON.parse_string(FileAccess.get_file_as_string(HABITS))
		if h is Dictionary:
			habits = h

func _save() -> void:
	if not opts.is_empty():
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))
	if not habits.is_empty():
		var g := FileAccess.open(HABITS, FileAccess.WRITE)
		if g:
			g.store_string(JSON.stringify(habits))

# ---------------------------------------------------------------- screen, resolution, vertical sync, frame cap
#
# For the menus:  for r in main.display_rows():  button(..., "%s: %s" % [r.label, r.value], main.display_step.bind(r.key))
#   display_rows()            what to show, in order: [{"key", "label", "value"}, ...]. Rows that make no sense right now are left out.
#   display_step(key, dir)    next choice (dir = -1: previous), applied and saved at once
#   set_display(key, value)   a particular choice from CHOICES
#   toggle_fullscreen()       what F11 and Alt + Enter do

const CHOICES := {
	"screen": ["window", "borderless", "fullscreen"],
	"window_size": [[1280, 720], [1600, 900], [1920, 1080], [2560, 1440], [3440, 1440], [3840, 2160]],
	"render_scale": [100, 85, 77, 67, 59, 50],
	"vsync": ["on", "fast", "off"],
	"fps_cap": [0, 60, 120, 144, 165, 240]}
const SCREEN_NAMES := {"window": "Window", "borderless": "Borderless", "fullscreen": "Fullscreen"}
const VSYNC_NAMES := {"on": "On", "fast": "Fast (no tearing, no wait)", "off": "Off"}

func display_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"key": "screen", "label": "Screen", "value": SCREEN_NAMES[settings.screen]}]
	if settings.screen == "window":
		out.append({"key": "window_size", "label": "Window size", "value": "%d x %d" % [settings.window_size[0], settings.window_size[1]]})
	out.append({"key": "render_scale", "label": "3D resolution", "value": "%d%%" % settings.render_scale})
	out.append({"key": "vsync", "label": "Vertical sync", "value": VSYNC_NAMES[settings.vsync]})
	out.append({"key": "fps_cap", "label": "Frame rate limit", "value": "None" if settings.fps_cap == 0 else str(settings.fps_cap)})
	return out

func display_step(key: String, dir := 1) -> void:
	var list: Array = CHOICES[key]
	if key == "window_size":      # only sizes that fit on this screen
		var room := DisplayServer.screen_get_size(get_window().current_screen)
		list = list.filter(func(v: Array) -> bool: return v[0] <= room.x and v[1] <= room.y)
	if not list.is_empty():
		set_display(key, list[posmod(list.find(settings[key]) + dir, list.size())])

func set_display(key: String, value: Variant) -> void:
	settings[key] = value
	apply_display(key)
	_save()

func toggle_fullscreen() -> void:
	set_display("screen", "borderless" if settings.screen == "window" else "window")

## Puts the choices into effect. Without a key, all of them. Test runs keep the window they were given on the command line.
func apply_display(key := "") -> void:
	Scenery.render_scale = settings.render_scale / 100.0
	Scenery.view_quality(get_tree().root, int(settings.quality))
	if not opts.is_empty() or DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = int(settings.fps_cap)
	DisplayServer.window_set_vsync_mode({"on": DisplayServer.VSYNC_ENABLED, "fast": DisplayServer.VSYNC_MAILBOX, "off": DisplayServer.VSYNC_DISABLED}[settings.vsync])
	if key in ["", "screen", "window_size"]:
		var w := get_window()
		var mode: Window.Mode = {"window": Window.MODE_WINDOWED, "borderless": Window.MODE_FULLSCREEN, "fullscreen": Window.MODE_EXCLUSIVE_FULLSCREEN}[settings.screen]
		if w.mode != mode:
			w.mode = mode
		if mode == Window.MODE_WINDOWED and (key != "" or w.size == Vector2i(1600, 900)):      # a size given with --resolution wins
			w.size = Vector2i(settings.window_size[0], settings.window_size[1])
			w.move_to_center()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		toggle_fullscreen()

# ---------------------------------------------------------------- portraits

func _make_portraits() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for key: String in Heroes.DB:
		var vp := SubViewport.new()
		vp.size = Vector2i(160, 160)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var m := Rig.make(key)
		vp.add_child(m)
		for i in 40:
			m.animate(0.03)
		m.rotation_degrees.y = -58
		var c := Camera3D.new()
		vp.add_child(c)
		var at := Vector3(0, 1.62, 0)
		m.force_update_transform()
		at = m.transform * (m.sk.get_bone_global_pose(m.id.head).origin + Vector3(0.03, 0.05, 0))
		c.fov = {"hobb": 21.0, "brannoc": 16.0, "osk": 14.0}.get(key, 12.5)
		c.position = at + Vector3(0, 0.35, 3.4)
		c.look_at(at)
		var l := DirectionalLight3D.new()
		l.rotation_degrees = Vector3(-35, 30, 0)
		l.light_energy = 1.6
		vp.add_child(l)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.7, 0.72, 0.9)
		env.environment.ambient_light_energy = 0.7
		vp.add_child(env)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		portraits[key] = ImageTexture.create_from_image(vp.get_texture().get_image())
		vp.queue_free()

func show_menu() -> void:
	menu = Menu.new()
	menu.main = self
	var layer := CanvasLayer.new()
	layer.name = "MenuLayer"
	add_child(layer)
	layer.add_child(menu)

func start(watch := false) -> void:
	_save()
	if has_node("MenuLayer"):
		get_node("MenuLayer").queue_free()
		menu = null
	_finish_preparing()
	var world := World.new(int(opts.get("seed", str(randi()))), field)
	field = world.map
	var side: int = settings.side
	var levels := [settings.ally, settings.enemy] if side == 0 else [settings.enemy, settings.ally]
	for team in 2:
		world.brains.append(TeamBrain.new(world, team, _weights()))
	var me: Unit = null
	for role: String in Heroes.ROLES:
		var two := Heroes.for_role(role)
		if world.rng.randf() < 0.5:
			two.reverse()
		if not watch and two.has(settings.hero) and two[side] != settings.hero:
			two.reverse()
		for team in 2:
			var mine: bool = not watch and two[team] == settings.hero
			var u := world.add_hero(two[team], team, mine and not opts.has("auto"))
			if mine:
				me = u
			if not mine or opts.has("auto"):
				world.brains[team].add_bot(u, levels[team])
	if me and habits.has("k"):
		# Enemy bots remember how you tended to dodge in earlier matches.
		world.brains[1 - side].habits[me.id] = {"k": float(habits.k), "n": int(habits.n)}
	match_view = MatchView.new()
	match_view.main = self
	match_view.setup(world, me, settings, sfx)
	if opts.is_empty() or opts.has("intro"):
		match_view.intro = 1.0
	add_child(match_view)
	match_view.hud.portraits = portraits
	match_view.hud.leave.connect(leave)
	match_view.finished.connect(_remember)
	if me and me.is_player:
		match_view.hud.shop_open = match_view.intro <= 0.0
		match_view.hud.announce("Learn an ability and buy a first item", Color(1, 0.9, 0.7), 4.0)

func _weights() -> Dictionary:
	if FileAccess.file_exists("res://data/ai_weights.json"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/ai_weights.json"))
		if d is Dictionary:
			return d
	return {}

func _remember(world: World) -> void:
	if match_view.me and match_view.me.is_player:
		var h: Dictionary = world.brains[1 - match_view.my_team].habits.get(match_view.me.id, {})
		if not h.is_empty():
			habits = h
	_save()

func leave() -> void:
	_remember(match_view.world)
	match_view.world.dispose()
	match_view.queue_free()
	match_view = null
	show_menu()

# ---------------------------------------------------------------- automated checks

func _test_run() -> void:
	var w := match_view.world
	var until := float(opts.get("skip", "0"))
	while w.t < until and w.winner < 0:
		w.step()
		if w.t < until - 1.0:
			w.events.clear()
	match_view.focus = match_view.me.pos if match_view.me else Vector2(80, 50)
	if opts.has("until"):      # run on to a moment worth looking at: tower = a tower picks a hero, fight = six heroes together
		var p := _seek(w, opts.until)
		match_view.locked = false
		match_view.focus = p
	if opts.has("zoom"):
		match_view.zoom = float(opts.zoom)
	if opts.has("at"):
		var p: PackedStringArray = opts.at.split(",")
		match_view.locked = false
		match_view.focus = Vector2(float(p[0]), float(p[1]))
	if opts.has("shop"):
		match_view.hud.shop_open = true
	if opts.has("board"):
		match_view.hud.show_board = true
	if opts.has("pause"):
		match_view.hud.escape.call_deferred()
	if opts.has("shot"):
		await get_tree().create_timer(float(opts.get("wait", "2"))).timeout
		await _snap(opts.shot)
		print("fps %d  cpu_frame_ms %.2f  draw_calls %d  prims %d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		print("cost_us ", match_view.cost)
		if opts.has("quit"):
			get_tree().quit()

func _seek(w: World, what: String) -> Vector2:
	var stop := w.t + 900.0
	while w.t < stop and w.winner < 0:
		w.step()
		w.events.clear()
		if what == "tower":
			for s in w.structures:
				if s.alive and s.kind == Unit.Kind.TOWER and s.target and s.target.kind == Unit.Kind.HERO and s.target.hp_frac() > 0.5:
					return (s.pos + s.target.pos) * 0.5
		else:
			for h in w.heroes:
				var near := w.heroes.filter(func(o: Unit) -> bool: return o.alive and h.alive and o.pos.distance_to(h.pos) < 7.0)
				var mine := near.filter(func(o: Unit) -> bool: return o.team == h.team).size()
				if near.size() >= 6 and mine >= 2 and near.size() - mine >= 2:
					return h.pos
	return Vector2(80, 50)

func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
