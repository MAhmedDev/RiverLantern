extends SceneTree
## Many pictures of the map from one run, so scenery can be judged without loading the game again for each.
## tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_map.gd -- watch=1 seed=3 skip=150 out=/dir spots=bridge:80,50,25:0.5+bay:80,70,24
##   spots   name:x,y,zoom[:dusk 0-1]   joined with +      hud=0 hides the interface      freeze=1 stops the match while the pictures are taken      quality=0-2
func _initialize() -> void:
	var o := {"out": "", "spots": "", "hud": "1"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	RenderingServer.render_loop_enabled = false      # nothing is drawn until a picture is wanted
	while main.match_view == null:
		await process_frame
	if o.has("beasts"):                       # every animal and both bosses at home from the start
		for c: Dictionary in main.match_view.world.camps:
			c.at = 0.0
	while main.match_view == null or main.match_view.world.t < float(o.get("skip", "0")):
		if main.match_view:
			main.match_view.speed = 8.0
		await process_frame
	main.match_view.speed = 0.0 if o.has("freeze") else 1.0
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
			RenderingServer.render_loop_enabled = i > 10
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [o.out, f[0]])
		RenderingServer.render_loop_enabled = false
		var cost := []
		for kind in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			cost.append("%dk triangles in %d draws" % [RenderingServer.viewport_get_render_info(root.get_viewport_rid(), kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.viewport_get_render_info(root.get_viewport_rid(), kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		print("saved %s   picture %s, shadows %s" % [f[0], cost[0], cost[1]])
	quit()
