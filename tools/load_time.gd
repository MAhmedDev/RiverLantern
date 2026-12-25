extends SceneTree
## Where the time goes from launch to the title screen, and from Play to the match.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/load_time.gd -- [parts=1]
##
## Times are the main thread's own milliseconds where possible (see tools/cpu_profile.gd), then wall time in brackets.
## parts=1 times the loaders one by one instead of running the game.
const Clock := preload("res://tools/cpu_profile.gd")
var t0 := 0
var c0 := 0

func lap(what: String) -> void:
	var t := Time.get_ticks_usec()
	var c := Clock.clock()[0]
	print("LOAD %-34s %7.0f ms  (%.0f)" % [what, (c - c0) / 1000.0, (t - t0) / 1000.0])
	t0 = Time.get_ticks_usec()
	c0 = Clock.clock()[0]

func _initialize() -> void:
	lap("engine start")
	if "parts=1" in OS.get_cmdline_user_args():
		_parts()
	else:
		_game()

func _game() -> void:
	var began := Time.get_ticks_usec()
	var main: Node = load("res://view/main.tscn").instantiate()
	lap("scripts")
	root.add_child(main)
	await RenderingServer.frame_post_draw
	lap("first picture on screen")
	while main.menu == null:
		await process_frame
	lap("title scene built")
	await _frames("title")
	print("LOAD launch to title, all together %.2f s" % ((Time.get_ticks_usec() - began) / 1e6))
	var wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - wait < 12000 and not ("_warmed_up" in main and main._warmed_up and not is_instance_valid(main._warmed)):      # a player choosing a hero
		await process_frame
	lap("(choosing a hero)")
	began = Time.get_ticks_usec()
	main.opts = {"seed": "3", "auto": "1"}
	main.start()
	lap("Play: building the match")
	await _frames("match")
	print("LOAD play to match, all together %.2f s" % ((Time.get_ticks_usec() - began) / 1e6))
	quit()

## The first frames, then the slowest of the next two seconds, with the shader pipelines built in them.
func _frames(what: String) -> void:
	var list := PackedStringArray()
	var p := Clock._pipelines()
	for i in 3:
		var a := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		list.append("%.0f ms, %d new pipelines" % [(Time.get_ticks_usec() - a) / 1000.0, Clock._pipelines() - p])
		p = Clock._pipelines()
	lap(what + ": first three frames")
	print("LOAD    ", " | ".join(list))
	var stop := Time.get_ticks_msec() + 2000
	var worst := 0.0
	var n := 0
	while Time.get_ticks_msec() < stop:
		var a := Time.get_ticks_usec()
		await process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - a) / 1000.0)
		n += 1
	print("LOAD     next two seconds: %d frames, slowest %.0f ms, %d new pipelines" % [n, worst, Clock._pipelines() - p])

func _parts() -> void:
	for n: String in ["cobble_albedo", "cobble_normal", "cobble_orm", "ridge_albedo", "ridge_normal", "ridge_orm", "marsh_albedo", "marsh_normal", "marsh_orm", "rock_albedo", "rock_normal", "rock_orm", "bark_albedo", "bark_normal", "bark_orm", "foliage", "noise", "cloth_normal", "metal_normal", "metal_orm", "ripples_normal"]:
		Scenery.tex(n)
	lap("21 textures")
	for k: String in Heroes.DB:
		Sculpts.data(k)
	lap("10 heroes, match models")
	Sculpts.data("tamsin_hi")
	lap("1 hero, close-up model")
	for k: String in Heroes.DB:
		Rig.make(k).free()
	lap("10 rigs")
	for f in DirAccess.get_files_at("res://art/creatures"):
		if f.ends_with(".bin"):
			Creatures._load(f.get_basename())
	lap("22 creatures")
	var map := GameMap.new()
	lap("map grid")
	var mask := Image.create_empty(GameMap.W, GameMap.H, false, Image.FORMAT_RGBA8)
	var s := Scenery.new()
	root.add_child(s)
	s.map = map
	s.quality = 1
	s.rng.seed = 4
	Scenery.light(s, 1)
	s.sun = s.get_node("Sun")
	lap("light")
	s.places = Landmarks.new()
	s.places.plan(map)
	lap("scenery: where landmarks go")
	s._sculpt()
	lap("scenery: ground heights")
	s._ground(ImageTexture.create_from_image(mask))
	lap("scenery: ground mesh")
	s.add_child(s.places)
	s.places.build(s.height_at)
	lap("scenery: landmarks")
	s.river = River.new()
	s.add_child(s.river)
	s.river.build(1)
	lap("scenery: river")
	s._plant()
	lap("scenery: plants")
	s._air()
	lap("scenery: leaves and fireflies")
	quit()
