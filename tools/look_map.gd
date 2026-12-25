extends SceneTree
## Many pictures of the map from one run, so scenery can be judged without loading the game again for each.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_map.gd -- watch=1 seed=3 skip=150 out=/dir spots=causeway:80,50,25:0.5+mire:80,70,24
##   spots   name:x,y,zoom[:dusk 0-1]   joined with +      hud=0 hides the interface      quality=0-2
func _initialize() -> void:
	var o := {"out": "", "spots": "", "hud": "1"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.match_view == null or main.match_view.world.t < float(o.get("skip", "0")):
		await process_frame
	var g: MatchView = main.match_view
	g.locked = false
	g.hud.visible = o.hud != "0"
	for s: String in o.spots.split("+"):
		var f := s.split(":")
		var p := f[1].split(",")
		g.focus = Vector2(float(p[0]), float(p[1]))
		g.zoom = float(p[2])
		g.scenery.hour_override = float(f[2]) if f.size() > 2 else -1.0
		for i in 14:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [o.out, f[0]])
		print("saved ", f[0])
	quit()
