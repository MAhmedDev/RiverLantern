class_name TitleScene extends Node3D
## The place behind the title screen: a hilltop shrine at sunset, with the chosen hero standing in it.
var cam: Camera3D
var hero: Rig
var key := ""
var clock := 0.0
var nudge := Vector2.ZERO
var marchers: Array[MeshInstance3D] = []
var flame: OmniLight3D
var kit: Scenery          # borrowed for its plants and drifting leaves
var nz := FastNoiseLite.new()

static func hill(n: FastNoiseLite, x: float, z: float) -> float:
	var near := n.get_noise_2d(x * 3.0, z * 3.0) * 0.22 * smoothstep(1.6, 5.0, Vector2(x, z).length())
	var drop := -7.5 * smoothstep(5.0, 24.0, -z) - 2.0 * smoothstep(7.0, 20.0, absf(x))
	return near + drop + n.get_noise_2d(x + 50.0, z) * 2.2 * smoothstep(5.0, 16.0, -z)

func build(quality: int) -> void:
	nz.seed = 12
	nz.frequency = 0.05
	var env := Scenery.light(self, quality)
	env.volumetric_fog_density = 0.0045
	env.volumetric_fog_anisotropy = 0.75
	env.ambient_light_energy = 0.75
	env.tonemap_exposure = 1.12
	var sun: DirectionalLight3D = get_node("Sun")
	sun.rotation_degrees = Vector3(-9.0, 180.0 + 24.0, 0)
	sun.light_energy = 3.0
	sun.light_color = Color(1.0, 0.62, 0.34)
	sun.directional_shadow_max_distance = 40.0
	sun.light_volumetric_fog_energy = 0.9
	kit = Scenery.new()
	add_child(kit)
	kit._air()
	kit.leaves.position = Vector3(-6, 6, -4)
	kit.flies.position = Vector3(0, 0.8, -15)
	kit.flies.amount_ratio = 0.7
	_ground()
	_ranges()
	_plants()
	_props()
	var face := SpotLight3D.new()       # soft light from the shrine so the face is not lost against the sun
	face.light_color = Color(1.0, 0.86, 0.70)
	face.light_energy = 7.5
	face.spot_range = 12.0
	face.spot_angle = 30.0
	face.shadow_enabled = quality > 0
	add_child(face)
	face.look_at_from_position(Vector3(2.6, 3.6, 5.6), Vector3(0, 1.1, 0))
	var cool := OmniLight3D.new()
	cool.light_color = Color(0.42, 0.52, 1.0)
	cool.light_energy = 1.6
	cool.omni_range = 9.0
	cool.position = Vector3(-3.6, 2.4, 2.6)
	add_child(cool)
	cam = Camera3D.new()
	cam.fov = 33
	cam.far = 400
	add_child(cam)
	cam.make_current()
	_aim()

func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 90
	for y in n + 1:
		for x in n + 1:
			var p := Vector2((x / float(n) - 0.5) * 70.0, 12.0 - y / float(n) * 60.0)
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(p.x, hill(nz, p.x, p.y), p.y))
	for y in n:
		for x in n:
			var i := y * (n + 1) + x
			for k: int in [i, i + n + 1, i + 1, i + 1, i + n + 1, i + n + 2]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Scenery.stone_mat("ridge", 3.4, 0.25, false)
	mi.material_override.render_priority = 0
	add_child(mi)
	var pave := MeshInstance3D.new()       # worn round of paving under the hero
	var disc := CylinderMesh.new()
	disc.top_radius = 1.95
	disc.bottom_radius = 2.15
	disc.height = 0.5
	disc.radial_segments = 40
	pave.mesh = disc
	pave.position.y = -0.225
	pave.material_override = Scenery.stone_mat("cobble", 2.6, 0.45, false)
	add_child(pave)

func _ranges() -> void:
	var cols := [[Color(0.085, 0.075, 0.13), Color(0.34, 0.27, 0.34)], [Color(0.17, 0.14, 0.23), Color(0.56, 0.42, 0.44)], [Color(0.33, 0.25, 0.34), Color(0.80, 0.60, 0.52)], [Color(0.56, 0.42, 0.44), Color(0.98, 0.78, 0.62)]]
	for k in 4:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := -48.0 - k * 42.0
		var wide := 90.0 + k * 75.0
		var rough := FastNoiseLite.new()
		rough.seed = 71 + k * 5
		rough.frequency = 0.017 / (1.0 + k * 0.5)
		rough.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		rough.fractal_octaves = 5
		var seg := 220
		var prev := Vector3.ZERO
		for i in seg + 1:
			var x := lerpf(-wide, wide, i / float(seg))
			var h := -10.0 + (rough.get_noise_1d(x + 640.0 + k * 233.0) * 0.5 + 0.5) * (9.0 + k * 9.0) + k * 3.5
			var p := Vector3(x, h, z)
			if i > 0:
				var u0 := (i - 1) / float(seg)
				var u1 := i / float(seg)
				var b0 := Vector3(prev.x, -26, z)
				var b1 := Vector3(x, -26, z)
				var t0 := (prev.y + 26.0) / (30.0 + k * 14.0)
				var t1 := (h + 26.0) / (30.0 + k * 14.0)
				for v: Array in [[b0, u0, 0.0], [prev, u0, t0], [p, u1, t1], [b0, u0, 0.0], [p, u1, t1], [b1, u1, 0.0]]:
					st.set_uv(Vector2(v[1], v[2]))
					st.add_vertex(v[0])
			prev = p
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var sm := Fx.shader_mat("ridge")
		sm.set_shader_parameter("top", cols[k][0])
		sm.set_shader_parameter("mist", cols[k][1])
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _scatter(mesh: Mesh, spots: Array, shadow := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i][0])
		mm.set_instance_color(i, spots[i][1])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _at(x: float, z: float, s: float, r: RandomNumberGenerator, sink := 0.04) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, hill(nz, x, z) - sink, z))

func _plants() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var leaf := kit.leaf_mat(false, 0.10)
	var grass := kit.leaf_mat(true, 0.16)
	for m: ShaderMaterial in [leaf, grass]:
		m.set_shader_parameter("use_fog", false)
	var bark := Scenery.stone_mat("bark", 1.6, 0.4, false)
	var rock := Scenery.stone_mat("rock", 2.2, 0.8, false)
	var tufts := [[], []]
	var ferns := []
	for i in 5200:
		var x := r.randf_range(-16, 16)
		var z := r.randf_range(-13, 6.5)
		var d := Vector2(x, z).length()
		if d < 2.05 or (d < 3.0 and r.randf() < 0.5):
			continue
		tufts[i % 2].append([_at(x, z, r.randf_range(0.7, 1.7), r), Color(0.50, 0.36, 0.11).lerp(Color(0.20, 0.30, 0.09), r.randf()).darkened(r.randf() * 0.3)])
		if i % 30 == 0:
			ferns.append([_at(x, z, r.randf_range(0.7, 1.2), r), Color(0.68, 0.34, 0.09).darkened(r.randf() * 0.3)])
	_scatter(Scenery.tuft_mesh(11, 13, 0.36, 0.022, 0.17, grass), tufts[0])
	_scatter(Scenery.tuft_mesh(12, 10, 0.27, 0.02, 0.2, grass), tufts[1])
	_scatter(Scenery.fern_mesh(leaf), ferns, true)
	var red := Color(0.86, 0.24, 0.05)
	_scatter(Scenery.tree_mesh(1, 5.2, 2.6, bark, leaf), [[_at(-6.6, -4.4, 1.25, r, 0.1), red], [_at(9.6, -9.5, 1.3, r, 0.1), Color(0.95, 0.46, 0.08)], [_at(-12.5, -9.0, 1.35, r, 0.1), Color(0.90, 0.55, 0.10)]], true)
	var pines := []
	for i in 26:
		var x := r.randf_range(9.0, 27.0) * (1.0 if i % 2 else -1.0)
		pines.append([_at(x, r.randf_range(-30, -12), r.randf_range(0.9, 1.6), r, 0.1), Color(0.10, 0.17, 0.09)])
	_scatter(Scenery.pine_mesh(4, 6.5, 1.9, bark, leaf), pines, true)
	var rocks := []
	for p: Vector3 in [Vector3(-3.4, -2.2, 0.9), Vector3(3.6, -2.8, 1.1), Vector3(-4.6, 0.6, 0.6), Vector3(4.6, 0.2, 0.7), Vector3(2.6, 2.4, 0.35), Vector3(-2.7, 2.0, 0.4), Vector3(0.6, -4.4, 0.8)]:
		rocks.append([_at(p.x, p.y, p.z, r, 0.15), Color(1.0, 0.94, 0.88)])
	_scatter(Scenery.boulder_mesh(21, rock), rocks, true)

func _props() -> void:
	var place := func(k: String, x: float, z: float, yaw: float, s: float) -> MeshInstance3D:
		var m := Creatures.spawn(k)
		m.position = Vector3(x, hill(nz, x, z), z)
		m.rotation.y = yaw
		m.scale = Vector3.ONE * s
		add_child(m)
		return m
	var post: MeshInstance3D = place.call("post", -2.55, -1.1, 0.35, 1.0)
	post.set_instance_shader_parameter("flame_tint", Color(1.0, 0.66, 0.24))
	flame = OmniLight3D.new()
	flame.light_color = Color(1.0, 0.62, 0.25)
	flame.light_energy = 3.0
	flame.omni_range = 7.0
	flame.shadow_enabled = false
	flame.position = post.position + Vector3(0.1, 2.05, 0.3)
	add_child(flame)
	place.call("tower0", 7.4, -8.5, -2.2, 1.0)
	for t: Array in [[-13.0, -44.0, 0.8], [6.5, -46.0, 0.75], [17.0, -42.0, 0.85]]:      # the other side's lights across the valley
		var tw: MeshInstance3D = place.call("tower1", t[0], t[1], 0.6, t[2])
		tw.position.y = maxf(tw.position.y, -8.0)
		var l := OmniLight3D.new()
		l.light_color = Game.TEAM_COLOR[1]
		l.light_energy = 6.0
		l.omni_range = 12.0
		l.position = tw.position + Vector3(0, 3.4, 1.0)
		add_child(l)
	for i in 7:
		var m: MeshInstance3D = place.call("melee0" if i % 3 != 2 else "ranged0", 0, 0, 0, 1.1)
		marchers.append(m)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).get_shader_parameter("building"):
			var sm: ShaderMaterial = m.material_override.duplicate()
			sm.set_shader_parameter("building", 0.0)
			m.material_override = sm

func show_hero(k: String) -> void:
	if k == key:
		return
	key = k
	if hero:
		hero.queue_free()
	hero = Rig.make(k, true)
	hero.scale = Vector3.ONE * (0.92 if k == "ciuccio" else 1.0)
	hero.position.y = 0.03
	add_child(hero)
	hero.cast(3, 0.35)

func _aim() -> void:
	var side := Vector3(sin(clock * 0.13) * 0.16 + nudge.x * 0.22, sin(clock * 0.17) * 0.05 - nudge.y * 0.10, 0)
	cam.position = Vector3(-0.35, 1.62, 7.3) + side
	cam.look_at(Vector3(-0.62, 1.24, 0) + side * 0.35)

func _process(dt: float) -> void:
	clock += dt
	var vp := get_viewport().get_visible_rect().size
	nudge = nudge.lerp((get_viewport().get_mouse_position() / vp - Vector2(0.5, 0.5)).clampf(-0.5, 0.5) * 2.0, minf(1.0, dt * 2.0))
	_aim()
	if hero:
		hero.rotation.y = -1.12 + sin(clock * 0.31) * 0.20
		hero.animate(dt)
	flame.light_energy = 3.0 + 0.4 * sin(clock * 11.0) * sin(clock * 7.3)
	for i in marchers.size():      # a patrol crossing the slope behind the shrine
		var x := fposmod(clock * 0.55 - i * 1.15 + 9.0, 26.0) - 13.0
		var z := -5.6 - (i % 2) * 0.7 + sin(x * 0.3) * 0.5
		marchers[i].position = Vector3(x, hill(nz, x, z), z)
		marchers[i].set_instance_shader_parameter("pose", Vector4(clock * 4.6 + i, 0.55, 1.0, i * 0.13))
