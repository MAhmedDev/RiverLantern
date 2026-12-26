extends Node
## Entry point: menu, hero selection, starting and ending matches.
##
## Test options (after --): pick=rosaria (menu only) quality=0-2 hero=carmela auto=1 enemy=hard ally=hard skip=120 shot=/path.png quit=1 natale=0/1 capodanno=0/1 bench=1

const SAVE := "user://settings.json"
const HABITS := "user://how_you_dodge.json"
var settings := {"hero": "carmela", "town": "naples", "enemy": "normal", "ally": "hard", "side": 0, "sound": 0.8, "music": 0.5, "cast_on_release": false, "quality": 2, "best_look": true, "edge_pan": true, "shadows": true, "won": {}, "played": 0, "short": false,
	"screen": "window", "window_size": [1600, 900], "render_scale": 100, "vsync": "on", "fps_cap": 0}
var sfx: Sfx
var menu: Menu
var match_view: MatchView
var portraits: Dictionary = {}
var habits := {}
var counted := false      # this match is already in the record
var opts := {}
var faces := 1.0          # how many of the small portraits are made, 0 to 1

func _ready() -> void:
	randomize()
	var given := OS.get_cmdline_user_args()
	if OS.has_feature("web"):      # in a browser they stand in the address: ?hero=carmela&auto=1
		given.append_array(str(JavaScriptBridge.eval("location.search.slice(1)")).uri_decode().split("&", false))
	for a in given:
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.pathname")).ends_with("/loading"):
		opts.loading = "1"
	if opts.has("bench"):      # bench=1: how many pictures a second this computer manages, see bench.gd
		opts.merge({"hero": "carmela", "auto": "1", "skip": "150", "seed": "3"})
	if opts.has("natale"):     # natale=1: dressed for Christmas on any day, natale=0: never
		City.feast = int(opts.natale)
	if opts.has("capodanno"):  # the same for New Year's Eve
		City.last_night = int(opts.capodanno)
	_load()
	if opts.has("loading"):    # loading=1, in a browser /loading: nothing but the loading screen, over and over
		if OS.has_feature("web"):
			_fetch_later()
		_only_loading()
		return
	City.begin_early(town())
	apply_display()
	sfx = Sfx.new()
	add_child(sfx)
	sfx.set_levels(settings.sound, settings.music)
	if OS.has_feature("web"):
		_fetch_later()
	if opts.has("hero") or opts.has("watch"):
		while town() != "naples" and not arrived:
			await get_tree().process_frame
		await _make_portraits()
		settings.merge({"hero": opts.get("hero", "carmela"), "enemy": opts.get("enemy", "hard"), "ally": opts.get("ally", "hard")}, true)
		start(opts.has("watch"), opts.has("yard"))
		await _test_run()
		if opts.has("bench"):
			add_child(Bench.new(self))
	else:
		faces = 0.0
		show_menu()
		if OS.has_feature("web"):
			LoadingScreen.fine = int(settings.quality) > 0
			LoadingScreen.show_town(town())
			LoadingScreen.fetch(get_tree(), settings.hero)
		await get_tree().process_frame      # the title first, then the faces, one by one
		await Warmup.run(self)
		await _make_portraits()
		if opts.has("stall"):       # stall=carmela,sasa: look at the stall with these painted
			for k: String in opts.stall.split(","):
				settings.won[k] = 1
			menu._visit(true)
			await get_tree().create_timer(3.0).timeout
		if opts.has("shot"):
			await get_tree().create_timer(1.0).timeout
			await _snap(opts.shot)
			get_tree().quit()

var arrived := not OS.has_feature("web")      # everything is there, the other two cities as well
var lost := false                             # in a browser: the second part never came, so there is only Naples

## The browser version comes in two parts, so that the title is there sooner: the second holds most of the music and the city's sounds.
func _fetch_later() -> void:
	var web := HTTPRequest.new()
	web.download_chunk_size = 1 << 22      # it takes one chunk a frame, and the usual ones are tiny
	add_child(web)
	web.request(str(JavaScriptBridge.eval("new URL('later.pck', location.href).href")))
	var got: Array = await web.request_completed      # result, status, headers, body
	web.queue_free()
	if got[0] != HTTPRequest.RESULT_SUCCESS or got[1] != 200:
		lost = true
		push_warning("The second part did not arrive (%d, %d): the game goes on without most of its music." % [got[0], got[1]])
		return
	var f := FileAccess.open("/tmp/later.pck", FileAccess.WRITE)      # in memory, not among the player's saved files
	f.store_buffer(got[3])
	f.close()
	if ProjectSettings.load_resource_pack("/tmp/later.pck", false):
		arrived = true
		if sfx:
			sfx.arrived()
		print("The second part has arrived.")

func _load() -> void:
	if OS.has_feature("web"):      # until the player chooses: no telling what kind of computer this is
		settings.quality = 1
	for f: String in [SAVE, HABITS]:       # what was saved while the game was still called Spaccaforno
		var old := OS.get_user_data_dir().get_base_dir().path_join("Spaccaforno").path_join(f.get_file())
		if not FileAccess.file_exists(f) and FileAccess.file_exists(old):
			DirAccess.copy_absolute(old, ProjectSettings.globalize_path(f))
	if FileAccess.file_exists(SAVE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			settings.merge(d, true)
			if not d.has("best_look") and not OS.has_feature("web"):                       # saved before the best graphics became the usual ones
				settings.quality = 2
	settings.side = int(settings.side)
	settings.quality = int(opts.get("quality", settings.quality))
	# Numbers come back from the file as decimals, and a file edited by hand may hold anything.
	Game.apart = settings.get("apart") == true or opts.get("apart", "0") == "1"
	settings.fps_cap = int(settings.fps_cap)
	settings.render_scale = int(settings.render_scale)
	settings.window_size = [int(settings.window_size[0]), int(settings.window_size[1])] if settings.window_size is Array and settings.window_size.size() == 2 else [1600, 900]
	for k: String in CHOICES:
		if not CHOICES[k].has(settings[k]):
			settings[k] = {"screen": "window", "window_size": [1600, 900], "render_scale": 100, "vsync": "on", "fps_cap": 0}[k]
	if opts.has("pick"):
		settings.hero = opts.pick
	if not Heroes.DB.has(settings.hero):                     # saved by an older version with another cast
		settings.hero = "carmela"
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
	if TabGuard.web:      # the browser decides: full screen comes and goes by itself, see tab_guard.gd
		out[0].value = "Fullscreen" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "Window"
	elif settings.screen == "window":
		out.append({"key": "window_size", "label": "Window size", "value": "%d x %d" % [settings.window_size[0], settings.window_size[1]]})
	out.append({"key": "render_scale", "label": "3D resolution", "value": "%d%%" % settings.render_scale})
	out.append({"key": "vsync", "label": "Vertical sync", "value": VSYNC_NAMES[settings.vsync]})
	out.append({"key": "fps_cap", "label": "Frame rate limit", "value": "None" if settings.fps_cap == 0 else str(settings.fps_cap)})
	return out

func display_step(key: String, dir := 1) -> void:
	if key == "screen" and TabGuard.web:
		TabGuard.toggle_fullscreen()
		return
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
	if TabGuard.web:
		TabGuard.toggle_fullscreen()
		return
	set_display("screen", "borderless" if settings.screen == "window" else "window")

## Puts the choices into effect. Without a key, all of them. Test runs keep the window they were given on the command line.
func apply_display(key := "") -> void:
	Scenery.render_scale = settings.render_scale / 100.0
	Scenery.view_quality(get_tree().root, int(settings.quality))
	if not opts.is_empty() or DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = int(settings.fps_cap)
	DisplayServer.window_set_vsync_mode({"on": DisplayServer.VSYNC_ENABLED, "fast": DisplayServer.VSYNC_MAILBOX, "off": DisplayServer.VSYNC_DISABLED}[settings.vsync])
	if key in ["", "screen", "window_size"] and not TabGuard.web:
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
	if DisplayServer.get_name() == "headless" or opts.has("bare"):
		faces = 1.0
		return
	var beasts := {}            # sculpture -> which animal of the rules it is, for every city
	for t: String in Towns.ORDER:
		for k: String in Dens.KINDS:
			if Creatures.exists(TownWords.model(t, k)):
				beasts[TownWords.model(t, k)] = k
	var all: Array = Heroes.DB.keys() + beasts.keys() + World.FOOD.values() + ["coatman"]
	for key: String in all:
		faces = float(portraits.size()) / all.size()
		while menu and menu.wall and Warmup.done() < 1.0:      # a face whose shader is not ready would stop the wall of pictures
			await get_tree().process_frame
		var vp := SubViewport.new()
		vp.size = Vector2i(360, 360)
		vp.msaa_3d = Viewport.MSAA_4X
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var c := Camera3D.new()
		vp.add_child(c)
		var at := Vector3(0, 1.62, 0)
		if key in World.FOOD.values():
			var b := Creatures.spawn("p_" + key)
			b.rotation_degrees = Vector3(38, {"mozzarella": 20.0, "anchovies": 28.0, "clams": 12.0}[key], 0)
			vp.add_child(b)
			at = Vector3(0.03, 0.02, 0.04)
			c.fov = {"mozzarella": 16.5, "anchovies": 18.0, "clams": 21.0}[key]
		elif key == "coatman":
			var b := Creatures.spawn(key)
			b.rotation_degrees.y = -75
			vp.add_child(b)
			at = Vector3(0, 0.70, 0)
			c.fov = 6.6
		elif beasts.has(key):
			var b := Creatures.spawn(key)
			b.rotation_degrees.y = -62
			vp.add_child(b)
			at = {"gatto": Vector3(0.25, 1.05, 0.40), "gabbiano": Vector3(0.12, 1.0, 0.25), "granchio": Vector3(0.0, 0.50, 0.0), "tigrillo": Vector3(0.25, 1.0, 0.40), "lobo": Vector3(0.22, 0.78, 0.40), "motelo": Vector3(0.12, 0.62, 0.22)}.get(key, Vector3(0.25, 0.9, 0.4))
			c.fov = {"gatto": 24.0, "gabbiano": 26.0, "granchio": 34.0, "motelo": 30.0}.get(key, 25.0)
		else:
			var m := Rig.make(key)
			vp.add_child(m)
			for i in 40:
				m.animate(0.03)
			m.rotation_degrees.y = -58
			m.force_update_transform()
			at = m.transform * (m.sk.get_bone_global_pose(m.id.head).origin + {"ngubu": Vector3(0.18, 0.30, 0), "pelejo": Vector3(0.05, 0.16, 0), "bufeo": Vector3(0.24, 0.21, 0), "kapi": Vector3(0.16, 0.20, 0)}.get(key, Vector3(0.03, 0.05, 0)))      # his face sits high above the neck, behind a very large nose
			c.fov = {"ciuccio": 21.0, "gennaro": 16.0, "pulcinella": 14.0, "munaciello": 15.0, "ngubu": 20.5, "pelejo": 16.5, "bufeo": 19.0, "kapi": 20.0}.get(key, 12.5)
		c.position = at + Vector3(0, 0.35, 3.4)
		c.look_at(at)
		for t: Array in [[Vector3(-32, 38, 0), 1.9, Color(1.0, 0.90, 0.78)], [Vector3(-12, -140, 0), 2.2, Color(0.50, 0.72, 1.0)], [Vector3(-20, 150, 0), 1.0, Color(1.0, 0.62, 0.36)]]:
			var l := DirectionalLight3D.new()         # from the front, and an edge of light on either side
			l.rotation_degrees = t[0]
			l.light_energy = t[1]
			l.light_color = t[2]
			vp.add_child(l)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.7, 0.72, 0.9)
		env.environment.ambient_light_energy = 0.45
		env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
		vp.add_child(env)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		portraits[key] = ImageTexture.create_from_image(vp.get_texture().get_image())
		vp.queue_free()
	faces = 1.0

func _exit_tree() -> void:
	City.settle()

func show_menu() -> void:
	lot = Towns.ORDER[randi() % Towns.ORDER.size()]
	Creatures.town = "naples"
	sfx.surround(0.6, 0.25)
	sfx.corner("", 0.0)
	menu = Menu.new()
	menu.main = self
	var layer := CanvasLayer.new()
	layer.name = "MenuLayer"
	add_child(layer)
	layer.add_child(menu)

## The wall of pictures between Play and the match, in front of everything.
func show_wall(hero: String) -> LoadingScreen:
	var layer := CanvasLayer.new()
	layer.name = "WallLayer"
	layer.layer = 100
	add_child(layer)
	LoadingScreen.show_town(town())
	var wall := LoadingScreen.new()
	wall.star = hero
	layer.add_child(wall)
	wall.tree_exited.connect(layer.queue_free)
	return wall

func _only_loading() -> void:
	var at := LoadingScreen.ORDER.find(settings.hero)
	var tour := not opts.has("town")
	var stop := 0
	while true:
		if tour:                         # another city every time
			opts.town = Towns.ORDER[stop % 3]
			stop += 1
		var wall := show_wall(LoadingScreen.ORDER[at])
		while wall.shown < 1.0:          # about as long as a first visit takes, and as unevenly
			await get_tree().process_frame
			wall.progress = maxf(wall.progress, clampf((wall.t - 1.0) / 18.0 + 0.03 * sin(wall.t * 1.7), 0.0, 1.0))
		await get_tree().create_timer(0.6).timeout
		await wall.leave()
		if not opts.has("pick"):
			at = (at + 1) % LoadingScreen.ORDER.size()

func _lift(wall: LoadingScreen) -> void:
	for i in 6:                          # the first pictures of the match take longest
		await get_tree().process_frame
	wall.leave()

var lot: String = Towns.ORDER[randi() % Towns.ORDER.size()]      # where "surprise me" leads this time

## Where the next match is played: what the options say, or what was picked. A match started by the options alone is in Naples.
func town() -> String:
	if lost:
		return "naples"
	var t := str(opts.get("town", "naples" if opts.has("hero") or opts.has("watch") else settings.town))
	return t if Towns.DB.has(t) else lot if t == "any" else "naples"

func start(watch := false, practice := false) -> void:
	TabGuard.hold(false)
	_save()
	if menu and menu.wall:
		get_viewport().disable_3d = false
		_lift(menu.wall)
	counted = false
	if has_node("MenuLayer"):
		get_node("MenuLayer").queue_free()
		menu = null
	var world := World.new(int(opts.get("seed", str(randi()))), GameMap.new(town()))
	if not practice and (settings.short or opts.has("short")):
		world.hurry()
	if City.capodanno():
		world.sunset = 0.0      # dark long before midnight
	var side: int = settings.side
	var levels := [settings.ally, settings.enemy] if side == 0 else [settings.enemy, settings.ally]
	for team in 2:
		world.brains.append(TeamBrain.new(world, team, _weights()))
	var me: Unit = null
	if practice:
		me = Yard.new(world, settings.hero, side).me
	for role: String in Heroes.ROLES if not practice else []:
		var two := Heroes.pair(role, world.rng, [settings.hero] if not watch else Array(str(opts.get("roster", "")).split(",")))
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
	if opts.is_empty() and not practice or opts.has("intro"):
		match_view.intro = 1.0
	add_child(match_view)
	match_view.hud.portraits = portraits
	match_view.hud.leave.connect(leave)
	match_view.finished.connect(_remember)
	if practice:
		match_view.hud.announce("Practice: nobody moves until you say so", Color(1, 0.9, 0.7), 4.0)
	elif me and me.is_player:
		match_view.hud.shop_open = match_view.intro <= 0.0
		match_view.hud.announce("Learn an ability and buy a first item", Color(1, 0.9, 0.7), 4.0)

func _weights() -> Dictionary:
	if FileAccess.file_exists("res://data/ai_weights.json"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/ai_weights.json"))
		if d is Dictionary:
			return d
	return {}

func _remember(world: World) -> void:
	if world.yard:
		_save()
		return
	if match_view.me and match_view.me.is_player:
		var h: Dictionary = world.brains[1 - match_view.my_team].habits.get(match_view.me.id, {})
		if not h.is_empty():
			habits = h
		if world.winner >= 0 and not counted:
			counted = true
			settings.played = int(settings.played) + 1
			if world.winner == match_view.my_team:
				var k: String = match_view.me.key
				match_view.hud.painted = not settings.won.has(k)
				settings.won[k] = int(settings.won.get(k, 0)) + 1
	_save()

func leave() -> void:
	_remember(match_view.world)
	match_view.over = true                    # it is drawn once more before it goes, but a world put away must not take another step
	match_view.world.dispose()
	match_view.queue_free()
	match_view = null
	TabGuard.release()
	show_menu()

# ---------------------------------------------------------------- automated checks

func _test_run() -> void:
	var w := match_view.world
	var until := float(opts.get("skip", "0"))
	while w.t < until and w.winner < 0:
		w.step()
		match_view.paper.listen(w)
		if w.t < until - 1.0:
			w.events.clear()
	match_view.focus = match_view.me.pos if match_view.me else Vector2(80, 50)
	if opts.has("until"):      # run on to a moment worth looking at: tower = a tower picks a hero, fight = six heroes together
		var p := _seek(w, opts.until)
		match_view.locked = false
		match_view.focus = p
	if opts.has("hour"):       # 0 golden hour, 0.5 dusk, 1 night
		match_view.scenery.hour_override = float(opts.hour)
	if opts.has("rain"):       # rain=20: twenty seconds into a shower; rain=90: the streets are drying
		match_view.weather.starts = w.t - float(opts.rain)
	if opts.has("hand") and match_view.me:       # hand=0 to 3: speaks with that hand, and so does everybody near
		for h in w.heroes:
			if h == match_view.me or h.pos.distance_to(match_view.me.pos) < 14.0:
				match_view.gesture(h, (int(opts.hand) + (0 if h == match_view.me else h.id)) % 4, false)
	if opts.has("zoom"):
		match_view.zoom = float(opts.zoom)
	if opts.has("at"):
		var p: PackedStringArray = opts.at.split(",")
		match_view.locked = false
		match_view.focus = Vector2(float(p[0]), float(p[1]))
	if opts.has("shop"):
		match_view.hud.shop_open = true
		match_view.hud.shop_tab = int(opts.get("tab", "0"))
		match_view.hud.shop_pick = String(opts.get("pick", ""))
	if opts.has("board"):
		match_view.hud.show_board = true
	if opts.has("cards") and match_view.me:      # a topping still to be chosen
		match_view.me.picks = 1
		match_view.me.offered = Toppings.offers(match_view.me, w.luck)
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
	if what == "fall":              # until=fall: Marinara's oven goes out here and now, with whoever is near
		for s in w.structures:
			if s.team == 1 and s.kind == Unit.Kind.TOWER:
				s.alive = false
		for h in w.heroes:
			if h.team == 0 and h.alive:
				h.pos = w.cores[1].pos + Vector2(-5.5, h.id % 5 * 2.0 - 4.0)
		w.damage(w.heroes[0], w.cores[1], 99999.0, "true", {})
		return w.cores[1].pos
	var stop := w.t + (900.0 if what != "win" else 3600.0)
	while w.t < stop and w.winner < 0:
		w.step()
		match_view.paper.listen(w)
		if w.winner >= 0:           # until=win: the last moment of the match
			return w.cores[1 - w.winner].pos
		w.events.clear()
		if what == "win":
			continue
		if what == "camp":           # until=camp: somebody who works the alleys has an animal half beaten
			for m in w.monsters:
				if m.alive and m.camp < 12 and m.level > 2 and m.hp_frac() < 0.55 and m.target and m.target.role == "alleys" and m.target.team == match_view.my_team:
					return m.pos
		elif what == "food":         # until=food: one of ours has a bag worth stealing
			for h in w.heroes:
				if h.alive and h.team == match_view.my_team and h.bag.size() >= 2:
					return h.pos
		elif what == "coat":         # until=coat: the man with the coat is here, and we stand in front of him with money
			if w.coat.spot >= 0:
				if opts.has("coat"):          # coat=0 to 7: in this place
					w.coat.spot = int(opts.coat) % 4
					w.coat.east = int(opts.coat) > 3
				var mind: TeamBrain = w.brains[match_view.my_team]
				mind.bots.assign(mind.bots.filter(func(b: Bot) -> bool: return b.me != match_view.me))      # so that nobody buys for us
				w.cmd_stop(match_view.me)
				match_view.me.gold = maxf(match_view.me.gold, w.coat_price(match_view.me) + 80.0)
				match_view.me.pos = w.coat_pos() + Vector2(1.2, 1.4)
				return w.coat_pos()
		elif what == "home":         # until=home: we are on our way home, home=0 to 1: how far
			if w.t > 120.0 and match_view.me.alive and match_view.me.pos.distance_to(w.map.fountain[match_view.my_team]) > 40.0 and match_view.me.boat < 0 and match_view.me.pos.distance_to(Vector2(80, 50)) > 30.0:
				var mind: TeamBrain = w.brains[match_view.my_team]
				mind.bots.assign(mind.bots.filter(func(b: Bot) -> bool: return b.me != match_view.me))
				w.cmd_stop(match_view.me)
				match_view.me.recall_end = w.t + World.RECALL_TIME * (1.0 - float(opts.get("home", "0.6")))
				return match_view.me.pos
		elif what == "brick":        # until=brick: we have just thrown one at somebody
			for h in w.heroes:
				if w.t > 200.0 and h.alive and h.team != match_view.my_team and h.pos.distance_to(w.cores[h.team].pos) > 30.0 and not w.minions.any(func(m: Unit) -> bool: return m.alive and m.pos.distance_to(h.pos) < 12.0):
					var u := match_view.me
					u.pos = w.map.clamp_walk(h.pos + Vector2(-7.5, 1.0))
					u.brick = true
					u.stun_until = 0.0
					if w.throw_brick(u, h.pos):
						return (h.pos + u.pos) * 0.5
		elif what == "drop":         # until=drop: one of theirs falls here and now with two in the bag
			for h in w.heroes:
				if h.alive and h.team != match_view.my_team and h.bag.size() >= 2:
					match_view.me.pos = w.map.clamp_walk(h.pos + Vector2(-4, 1.5))
					w.damage(match_view.me, h, 99999.0, "true", {})
					return h.pos
		elif what == "oven":         # until=oven: a pizza is about to go into our Great Oven
			if w.kitchens[match_view.my_team].done > 0.0:
				return w.cores[match_view.my_team].pos
		elif what == "tower":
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
