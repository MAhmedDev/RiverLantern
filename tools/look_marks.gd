extends SceneTree
## Landmarks side by side in the light of a match, each filling its own field, seen from the match angle.
## tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_marks.gd -- out=/path.png keys=ironhouse,lupuna [cols=4] [turn=0]
func _initialize() -> void:
	var o := {"out": "", "keys": "", "cols": "4", "turn": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var world := Node3D.new()
	root.add_child(world)
	Scenery.light(world, 1)
	RenderingServer.global_shader_parameter_set("fog_tex", ImageTexture.create_from_image(Image.create_from_data(1, 1, false, Image.FORMAT_L8, PackedByteArray([255]))))
	var keys: PackedStringArray = o.keys.split(",")
	var cols := int(o.cols)
	const STEP := 5.0
	for i in keys.size():
		var mi := MeshInstance3D.new()
		mi.mesh = Landmarks.mesh(keys[i])
		mi.material_override = Landmarks.material()
		var size := mi.mesh.get_aabb().size
		var k := 3.9 / maxf(maxf(size.x, size.z), size.y * 1.15)
		mi.scale = Vector3.ONE * k
		@warning_ignore("integer_division")
		mi.position = Vector3(80 + (i % cols - (cols - 1) * 0.5) * STEP, 0, 50 + (i / cols) * STEP * 1.25)
		mi.rotation_degrees.y = -90.0 + float(o.turn) - 18.0
		world.add_child(mi)
	var floor_ := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(90, 90)
	floor_.mesh = pl
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.24, 0.18)
	floor_.material_override = m
	floor_.position = Vector3(80, -0.02, 50)
	world.add_child(floor_)
	@warning_ignore("integer_division")
	var rows := (keys.size() + cols - 1) / cols
	var cam := Camera3D.new()
	cam.fov = 32.0
	world.add_child(cam)
	var mid := Vector3(80, 1.2, 50 + (rows - 1) * STEP * 0.62)
	var away := maxf(cols * STEP / 1.78, rows * STEP * 1.15) / (2.0 * tan(deg_to_rad(16.0))) + 2.0
	cam.look_at_from_position(mid + Vector3(0, sin(deg_to_rad(48.0)), cos(deg_to_rad(48.0))) * away, mid)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.out)
	quit()
