extends SceneTree
## Lines the sculpts up in game lighting. -- shot=/path.png [keys=a,b] [face=1] [act=run|attack|cast] [light=1: match models] [shader=/file: try another shader]
func _initialize() -> void:
	var o := {"shot": "", "keys": "gennaro,concetta,nunzia,ciuccio,fiammetta,pasquale,carmela,gaetano,rosaria,pulcinella", "face": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	var w := Node3D.new()
	root.add_child(w)
	Scenery.light(w, 1)
	var keys: PackedStringArray = o.keys.split(",")
	var close: bool = o.face == "1"
	var cols := mini(5, keys.size())
	for i in keys.size():
		var s := Rig.make(keys[i], not o.has("light"))
		if o.has("shader"):
			var sh := Shader.new()
			sh.code = FileAccess.get_file_as_string(o.shader)
			s.mat.shader = sh
		w.add_child(s)
		@warning_ignore("integer_division")
		s.position = Vector3((i % cols - (cols - 1) * 0.5) * (0.62 if close else 2.1), 0, -2.6 * (1 - i / cols) if keys.size() > 5 else 0.0)
		s.rotation_degrees.y = -62
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fl.mesh = pm
	fl.material_override = Scenery.stone_mat("cobble", 4.0, 0.2, false)
	w.add_child(fl)
	var c := Camera3D.new()
	w.add_child(c)
	c.fov = 30
	c.position = Vector3(0, 3.6, 9.6 if cols > 3 else 6.0)
	if close:
		c.fov = 16
		c.position = Vector3(0, 1.75, 5.2)
	await process_frame
	c.look_at(Vector3(0, 1.45, 0) if close else Vector3(0, 1.0 if keys.size() <= 5 else 0.75, -1.2 if keys.size() > 5 else 0.0))
	var act: String = o.get("act", "")
	RenderingServer.render_loop_enabled = false                # nothing to see until the pose is reached
	for i in int(o.get("frames", "40")):
		for r in w.get_children():
			if r is Rig:
				if act == "run": r.speed = 3.5
				if act == "attack" and i == 30: r.attack(0.3)
				if act == "cast" and i == 30: r.cast(3, 0.3)
				r.animate(1.0 / 60.0)
		await process_frame
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.shot)
	quit()
