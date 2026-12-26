extends SceneTree
## Step 1 of the pictures on the loading screen (tools/make_loading.sh), the streets: stands in the real city in the evening and photographs what is
## near and what is far apart, so that they can slide past each other.   -- hero=carmela auto=1 natale=0 quality=1 seed=3 out=<folder> [only=moka,steps] [rough=4: smaller, to try a place]
const VIEWS := {        # where, height, which way (degrees), how far up, how wide, and from how many metres on it counts as far
	"wheel": [14, 60, 1.7, 38, 11, 44, 15], "ovens": [30, 50, 1.7, 38, 12, 46, 17], "street": [50, 52, 1.8, -90, 8, 40, 22], "moka": [85, 68, 1.8, 33, 11, 46, 21],
	"alley": [40, 14, 1.7, 35, 13, 48, 13], "steps": [40, 14, 1.8, -100, 7, 42, 20], "seafront": [60, 84, 1.8, -72, 10, 46, 16], "corner": [100, 88, 1.7, -34, 12, 44, 16],
	"market": [110, 50, 1.6, -36, 8, 38, 19],
	"iq_malecon": [50, 15, 1.8, -84, 10, 46, 18], "iq_iron": [62, 15, 1.7, -14, 14, 50, 12], "iq_island": [66, 47, 1.7, -30, 9, 46, 16], "iq_pier": [56, 106, 2.4, -44, 6, 46, 16],
	"iq_hut": [44, 78, 1.7, 40, 10, 48, 14],
	"ki_tower": [58, 50, 1.7, -52, 16, 50, 14], "ki_shoe": [46, 29.5, 1.9, 10, 13, 50, 12], "ki_station": [57, 87, 1.7, -14, 11, 46, 14], "ki_stage": [84.5, 72.5, 1.7, -28, 13, 50, 12],
	"ki_hippo": [79, 28, 1.8, 20, 13, 50, 12]}

func _init() -> void:
	_go()

func _go() -> void:
	await process_frame
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.match_view == null:
		await process_frame
	var mv: MatchView = main.match_view
	for i in 3:
		await process_frame
	mv.set_process(false)
	mv.scenery.hour_override = 0.3
	mv.scenery._hour(0.3)
	var clear := Image.create_empty(160, 50, false, Image.FORMAT_L8)
	clear.fill(Color.WHITE)
	RenderingServer.global_shader_parameter_set("fog_tex", ImageTexture.create_from_image(clear))
	for r: Rig in mv.find_children("*", "Rig", true, false):
		r.visible = false
	for p in ["leaves", "flies"]:
		mv.scenery.get(p).visible = false
	var env: Environment = mv.get_world_3d().environment
	var bare: Environment = env.duplicate()
	bare.background_mode = Environment.BG_COLOR
	bare.background_color = Color.BLACK
	bare.ambient_light_source = env.ambient_light_source
	root.disable_3d = true          # only the pictures themselves are drawn
	for name: String in (Array(main.opts.only.split(",")) if main.opts.has("only") else VIEWS.keys()):
		var v: Array = VIEWS[name]
		for far in [true, false]:
			var vp := SubViewport.new()
			vp.size = Vector2i(2880, 2160) / int(main.opts.get("rough", "1"))
			vp.world_3d = mv.get_world_3d()
			vp.msaa_3d = Viewport.MSAA_4X
			vp.transparent_bg = not far
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(vp)
			var c := Camera3D.new()
			vp.add_child(c)
			c.position = Vector3(v[0], v[2], v[1])
			c.rotation_degrees = Vector3(v[4], v[3], 0)
			c.fov = v[5]
			c.near = v[6] if far else 0.4
			c.far = 400.0 if far else float(v[6])
			if not far:
				c.environment = bare
			for i in 3:
				await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s_%s.png" % [main.opts.out, name, "far" if far else "near"])
			vp.queue_free()
		print("seen ", name)
	quit()
