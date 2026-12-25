extends SceneTree
## Lines creatures up in game light, one row for each thing they do. -- shot=/path.png keys=gatto,siren [acts=stand,walk,raise,hit,die] [gap=2.4] [zoom=1] [turn=-62] [low=0 for the match camera's angle, 1 for eye level]
const ACTS := {"stand": [0.0, 0.0, 1.0, 0.0], "walk": [1.3, 1.0, 1.0, 0.0], "raise": [0.0, 0.0, 0.33, 0.0], "hit": [0.0, 0.0, 0.5, 0.0], "die": [0.0, 0.0, 1.0, 0.42]}

func _initialize() -> void:
	var o := {"shot": "", "keys": "melee0,ranged0,siege0,gatto,gabbiano,granchio", "acts": "stand,walk,raise,hit,die", "gap": "2.4", "zoom": "1", "turn": "-62", "low": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	RenderingServer.render_loop_enabled = false
	var w := Node3D.new()
	root.add_child(w)
	Scenery.light(w, 1)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 90)
	fl.mesh = pm
	fl.material_override = Scenery.stone_mat("slab", 6.0, 0.0, false)
	w.add_child(fl)
	var keys: PackedStringArray = o.keys.split(",")
	var acts: PackedStringArray = o.acts.split(",")
	var gap := float(o.gap)
	for r in acts.size():
		for i in keys.size():
			var c := Creatures.spawn(keys[i])
			w.add_child(c)
			c.position = Vector3((i - (keys.size() - 1) * 0.5) * gap, 0, (r - (acts.size() - 1) * 0.5) * gap * 1.15)
			c.rotation_degrees.y = float(o.turn)
			var a: Array = ACTS[acts[r]]
			c.set_instance_shader_parameter("pose", Vector4(a[0], a[1], a[2], i * 0.21))
			c.set_instance_shader_parameter("state", Vector4(0, a[3], 1, 0))
	var cam := Camera3D.new()
	cam.fov = 34
	w.add_child(cam)
	await process_frame
	var far := maxf(keys.size() * gap / 1.05, acts.size() * gap * 1.75) / float(o.zoom)
	cam.look_at_from_position(Vector3(0, 0.75, 0.66) * far if o.low == "0" else Vector3(0, 0.22 * far, far), Vector3(0, gap * 0.25, 0))
	for i in 6:
		RenderingServer.render_loop_enabled = i > 3
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.shot)
	quit()
