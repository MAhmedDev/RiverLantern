extends SceneTree
## Step 1 of the pictures on the loading screen (tools/make_loading.sh): poses every hero and photographs them twice, in light and as the
## direction and distance of each surface, from which step 2 draws the ink. Those in DRAWN are taken apart into plain pictures instead: the paint
## without light, weave or grime; what each spot is made of; and which way and how far off each surface is.   -- out=<folder> [only=carmela,mimi] [size=3600]
const DRAWN := ["rosaria"]          # the new way of drawing, liked by the user "for now"; the others are photographed in light and then flattened
const POSE := {        # what they are doing ("" is their own way of standing, RigStyle.IDLE), how many seconds in, how far they turn to us, and which ability it is
	"gennaro": ["", 0.0, -56], "concetta": ["", 0.0, -54], "nunzia": ["line", 0.30, -58, 0], "ciuccio": ["", 0.0, -52], "fiammetta": ["line", 0.56, -60, 0],
	"pasquale": ["blast", 0.52, -58, 1], "carmela": ["", 0.0, -56], "gaetano": ["attack", 0.33, -48], "rosaria": ["", 0.0, -60], "pulcinella": ["", 0.0, -60],
	"totonno": ["", 0.0, -52], "munaciello": ["zone", 0.36, -60, 0], "assunta": ["", 0.0, -56], "mimi": ["", 0.0, -60], "sasa": ["", 0.0, -56], "signal": ["", 0.0, -58], "ngubu": ["", 0.0, -60], "pelejo": ["", 0.0, -58], "bufeo": ["", 0.0, -40], "kapi": ["", 0.0, -56]}
const SHAPE := "ALBEDO = pow(vec3(NORMAL.xy * 0.5 + 0.5, clamp((-VERTEX.z - 5.0) / 4.0, 0.0, 1.0)), vec3(2.2));"
const WHOLE := "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { ALBEDO = pow(vec3(NORMAL.xy * 0.5 + 0.5, clamp((-VERTEX.z - 5.0) / 4.0, 0.0, 1.0)), vec3(2.2)); }"
const STUFF := "ALBEDO = pow(vec3(floor(surf.z + 0.5) / 10.0, COLOR.a, surf.y), vec3(2.2));"          # kind as in view/hero.gdshader, contact shade, metal
const PAINT := "if (floor(surf.z + 0.5) != 0.0) { c = deep(c); } ALBEDO = c;"

## The heroes' own shader up to where it has the paint, prints included, and then something else instead of light.
static func _plain(end: String) -> Shader:
	var code := FileAccess.get_file_as_string("res://view/hero.gdshader")
	code = code.replace("render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;", "render_mode unshaded, cull_disabled;")
	var at := code.find("	vec3 d = vec3(0.0); float k = 0.0;")
	assert(at > 0)
	var s := Shader.new()
	s.code = code.left(at) + end + "\n}\n"
	return s

func _init() -> void:
	_go()

func _go() -> void:
	await process_frame
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var n := int(o.get("size", "3600"))
	var marks := {}
	for key: String in (Array(o.only.split(",")) if o.has("only") else Heroes.DB.keys()):
		seed(7)
		var vp := SubViewport.new()
		vp.size = Vector2i(n, n)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.fov = 28
		cam.look_at_from_position(Vector3(0, 0.75, 6.4), Vector3(0, 1.36, 0))      # from a little below: they are heroes
		var m := Rig.make(key, true)
		vp.add_child(m)
		m.clock = 1.0
		for i in 40:
			m.animate(0.03)
		var p: Array = POSE[key]
		if p[0] == "attack":
			m.attack(0.4)
		elif p[0] != "":
			m.cast(p[3], 0.5, p[0])
		for i in int(p[1] / 0.03):
			m.animate(0.03)
		m.rotation_degrees.y = p[2]
		m.force_update_transform()
		if m.glow_light:
			m.glow_light.visible = false
		for t: Array in [[Vector3(-30, 52, 0), 1.9, Color(1.0, 0.90, 0.76)], [Vector3(-6, 14, 0), 0.75, Color(1.0, 0.94, 0.88)], [Vector3(-10, -128, 0), 1.7, Color(0.45, 0.68, 1.0)], [Vector3(-25, 150, 0), 1.0, Color(1.0, 0.55, 0.30)]]:
			var l := DirectionalLight3D.new()
			l.rotation_degrees = t[0]
			l.light_energy = t[1]
			l.light_color = t[2]
			vp.add_child(l)
		var we := WorldEnvironment.new()
		var e := Environment.new()
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.55, 0.60, 0.95)
		e.ambient_light_energy = 0.62
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		we.environment = e
		vp.add_child(we)
		var head := cam.unproject_position(m.transform * (m.sk.get_bone_global_pose(m.id.head).origin + Vector3(0.03, 0.05, 0)))
		marks[key] = [head.x / n, head.y / n]
		if key in DRAWN:
			e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			for pass_: Array in [["paint", PAINT], ["stuff", STUFF], ["shape", SHAPE]]:
				var sh := _plain(pass_[1])
				for g: GeometryInstance3D in vp.find_children("*", "GeometryInstance3D", true, false):
					if g.material_override is ShaderMaterial:
						(g.material_override as ShaderMaterial).shader = sh
				for i in 2:
					await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_png("%s/%s_%s.png" % [o.out, key, pass_[0]])
		else:
			for i in 3:
				await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s_light.png" % [o.out, key])
			var sh := Shader.new()
			sh.code = WHOLE
			var sm := ShaderMaterial.new()
			sm.shader = sh
			e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			for g: GeometryInstance3D in vp.find_children("*", "GeometryInstance3D", true, false):
				g.material_override = sm
			for i in 2:
				await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s_shape.png" % [o.out, key])
		vp.queue_free()
		print("posed ", key)
	var f := FileAccess.open(o.out + "/heads.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(marks))
	quit()
