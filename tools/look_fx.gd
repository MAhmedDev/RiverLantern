extends SceneTree
## Stages every projectile and effect side by side in game lighting. Run with --fixed-fps 60. -- shot=/path.png [at=0.12: seconds into the short effects]
func _initialize() -> void:
	var o := {"shot": "", "at": "0.12"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	var w := Node3D.new()
	root.add_child(w)
	Scenery.light(w, 2)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 60)
	fl.mesh = pm
	fl.material_override = Scenery.stone_mat("cobble", 5.0, 0.35, false)
	w.add_child(fl)
	var c := Camera3D.new()
	c.fov = 40
	w.add_child(c)
	await process_frame
	c.look_at_from_position(Vector3(0, 21, 15), Vector3(0, 0, 0.4))
	var mv := MatchView.new()
	var x := -11.0
	for k: String in ["concetta", "nunzia", "carmela", "gaetano", "fiammetta", "pasquale", "rosaria", "pulcinella"]:
		var s := Shot.new()
		s.src = Unit.new()
		s.src.kind = Unit.Kind.HERO
		s.src.key = k
		s.slot = 0
		s.width = {"concetta": 0.9, "pulcinella": 0.75, "pasquale": 0.8}.get(k, 0.65)
		var n := mv._make_shot(s)
		n.position = Vector3(x, 1, -5.0)
		w.add_child(n)
		s.slot = -1
		var b := mv._make_shot(s)
		b.position = Vector3(x, 1, -2.8)
		w.add_child(b)
		x += 3.2
	for t in 2:
		var s := Shot.new()
		s.src = Unit.new()
		s.src.kind = Unit.Kind.TOWER
		s.team = t
		var n := mv._make_shot(s)
		n.position = Vector3(-11 + t * 4, 1.5, -7.4)
		w.add_child(n)
		s.src.kind = Unit.Kind.MINION
		var b := mv._make_shot(s)
		b.position = Vector3(-2 + t * 3, 1, -7.4)
		w.add_child(b)
	var fx := Fx.new()
	w.add_child(fx)
	var z := Fx.disc_mesh(2.2, Color(0.45, 0.8, 1.0), 0.16, 0.03, 6.3, 1)
	z.position = Vector3(-10.5, 0.07, 1.6)
	z.material_override.set_shader_parameter("fill", 0.6)
	w.add_child(z)
	z = Fx.disc_mesh(2.2, Color(1.0, 0.35, 0.22), 0.16, 0.03, 6.3, 1)
	z.position = Vector3(-5.6, 0.07, 1.6)
	z.material_override.set_shader_parameter("fill", 0.4)
	w.add_child(z)
	z = Fx.disc_mesh(2.6, Heroes.DB.gennaro.color, 0.3, 0.03, 6.3, 2)
	z.position = Vector3(-0.4, 0.07, 1.6)
	w.add_child(z)
	RenderingServer.render_loop_enabled = false
	for i in 20:
		await process_frame
	fx.burst(Vector2(5.4, 1.6), 2.4, Heroes.DB.fiammetta.color)
	fx.cone(Vector2(9.0, 1.6), Vector2(1, 0), 4.2, 100, Heroes.DB.gennaro.color)
	fx.pillar(Vector2(-9, 6.6), Color(1.0, 0.85, 0.4), 4.0, 0.7)
	fx.ring(Vector2(-4, 6.6), 1.7, Heroes.DB.pulcinella.color)
	fx.sparks(Vector2(0, 6.6), Color(1.0, 0.75, 0.4), 9)
	fx.cone(Vector2(4, 6.6), Vector2(1, 0), 3.8, 120, Heroes.DB.ciuccio.accent)
	fx.burst(Vector2(10, 6.6), 1.9, Heroes.DB.pasquale.accent)
	var frames := maxi(3, int(float(o.at) * 60.0))
	for i in frames:
		RenderingServer.render_loop_enabled = i >= frames - 8
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.shot)
	quit()
