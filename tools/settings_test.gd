extends SceneTree
## Checks the display settings: every choice can be applied, is saved, and comes back after a restart.
## Run it twice, in a settings folder of its own so the player's file is never touched:
##   export XDG_DATA_HOME=$PWD/tmp/settings_test; rm -rf "$XDG_DATA_HOME"
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy -s tools/settings_test.gd        (changes and saves)
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy -s tools/settings_test.gd        (reads them back)
var bad := 0

func ok(what: String, good: bool, extra := "") -> void:
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, extra])
	bad += 0 if good else 1

func _initialize() -> void:
	_run()

func _run() -> void:
	if not OS.get_environment("XDG_DATA_HOME").contains("settings_test"):
		print("FAIL  set XDG_DATA_HOME first, see the top of this file")
		quit(1)
		return
	var again := FileAccess.file_exists("user://settings.json")
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.menu == null:
		await process_frame
	if again:
		ok("vertical sync came back", main.settings.vsync == "off" and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, main.settings.vsync)
		ok("frame cap came back", Engine.max_fps == 144, str(Engine.max_fps))
		ok("3D resolution came back", is_equal_approx(root.scaling_3d_scale, 0.67), str(root.scaling_3d_scale))
		ok("window size came back", root.size == Vector2i(1280, 720), str(root.size))
		quit(bad)
		return
	for r: Dictionary in main.display_rows():
		if r.key != "screen":
			main.set_display("screen", "window")
		var seen := {}
		for i in 8:
			main.display_step(r.key)
			await process_frame
			for q: Dictionary in main.display_rows():
				if q.key == r.key:
					seen[q.value] = true
		ok("choices of " + r.key, seen.size() >= 2, str(seen.keys()))
	main.set_display("screen", "window")
	main.set_display("window_size", [1280, 720])
	main.set_display("vsync", "off")
	main.set_display("fps_cap", 144)
	main.set_display("render_scale", 67)
	for i in 5:
		await process_frame
	ok("window size applies", root.size == Vector2i(1280, 720), str(root.size))
	main.toggle_fullscreen()
	ok("window size is hidden in fullscreen", main.display_rows().all(func(r: Dictionary) -> bool: return r.key != "window_size"))
	main.toggle_fullscreen()
	ok("saved", FileAccess.file_exists("user://settings.json"))
	quit(bad)
