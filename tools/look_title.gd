extends SceneTree
## Pictures of the place behind the menu, without the menu.
##   tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_title.gd -- out=<prefix> [towns=naples,iquitos,kinshasa] [hero=carmela] [quality=1] [clock=4]
func _initialize() -> void:
	var o := {"towns": "naples,iquitos,kinshasa", "hero": "carmela", "quality": "1", "clock": "4", "out": "title"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	await process_frame
	root.disable_3d = true
	Scenery.view_quality(root, int(o.quality))
	var s: TitleScene
	for t: String in o.towns.split(","):
		var from := Time.get_ticks_msec()
		if s == null:
			s = TitleScene.new()
			root.add_child(s)
			s.build(int(o.quality), t)
			s.show_hero(o.hero)
		else:
			s.show_town(t)
			while s.town != t or s.veil > 0.0:
				s._process(0.1)
		var took := Time.get_ticks_msec() - from
		s.set_process(false)
		s.clock = float(o.clock)
		for i in 12:
			s._process(0.05)
		await process_frame
		root.disable_3d = false
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s.png" % [o.out, t])
		root.disable_3d = true
		print("TITLE %s built in %d ms, %d objects" % [t, took, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	quit()
