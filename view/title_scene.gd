class_name TitleScene extends Node3D
## The place behind the title screen: a terrace over the rooftops at sunset, with the bay, the volcano and the chosen hero.
var cam: Camera3D
var hero: Rig
var key := ""
var clock := 0.0
var nudge := Vector2.ZERO
var marchers: Array[MeshInstance3D] = []
var flame: OmniLight3D
var stall: Stall
var at_stall := false
var swing := 0.0           # 0 on the terrace, 1 in front of the stall
const STALL := Vector3(14.5, 0, 3.0)
var kit: Scenery          # borrowed for its drifting leaves
var fx: Fx                # on the last night of the year: rockets over the rooftops
var piper: MeshInstance3D
var next_rocket := 1.0

## The terrace, then the drop to the rooftops, which step down to the bay and rise again at both sides.
static func hill(x: float, z: float) -> float:
	if z > -7.6:
		return 0.0
	return -4.6 - 0.085 * (-z - 7.6) + 2.6 * smoothstep(9.0, 26.0, absf(x))

func build(quality: int) -> void:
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
	if City.capodanno():
		((env.sky as Sky).sky_material as ShaderMaterial).set_shader_parameter("night", 1.0)
		sun.light_energy = 0.55
		sun.light_color = Color(0.55, 0.62, 1.0)
		sun.light_volumetric_fog_energy = 0.3
		env.ambient_light_energy = 0.62
		fx = Fx.new()
		add_child(fx)
	if Scenery.plain:
		Scenery.in_screen_colours(sun, 0.5, 1.4)
	kit = Scenery.new()
	add_child(kit)
	kit._air()
	kit.leaves.position = Vector3(-6, 6, -4)
	kit.leaves.amount_ratio = 0.3
	kit.flies.position = Vector3(0, 0.8, -22)
	kit.flies.amount_ratio = 0.25
	_terrace()
	_bay()
	_town()
	_props()
	var face := SpotLight3D.new()       # soft light from the bar so the face is not lost against the sun
	face.light_color = Color(1.0, 0.86, 0.70)
	face.light_energy = 7.5
	face.spot_range = 12.0
	face.spot_angle = 30.0
	face.shadow_enabled = quality > 0 and not Scenery.plain      # in WebGL this shadow falls on the hero in dark bands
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

func _terrace() -> void:
	var floor_ := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(44, 22)
	floor_.mesh = pl
	floor_.position = Vector3(0, 0, 3.4)
	floor_.material_override = Scenery.stone_mat("slab", 3.4, 0.0, false)
	add_child(floor_)
	var disc := CylinderMesh.new()       # a round of worn stone under the hero
	disc.top_radius = 1.95
	disc.bottom_radius = 2.10
	disc.height = 0.10
	disc.radial_segments = 48
	var pave := MeshInstance3D.new()
	pave.mesh = disc
	pave.position.y = -0.03
	pave.material_override = Scenery.stone_mat("cobble", 2.6, 0.0, false)
	add_child(pave)

## Coastline, volcano and water. The volcano is one flat silhouette, as it looks from the city at this hour.
func _bay() -> void:
	var sea := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(620, 330)
	sea.mesh = pl
	sea.position = Vector3(0, -12.0, -205)
	sea.material_override = Fx.shader_mat("bay")
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var rough := FastNoiseLite.new()
	rough.seed = 5
	rough.frequency = 0.035
	rough.fractal_octaves = 4
	var volcano := func(x: float) -> float:
		var cone := 39.0 / (1.0 + pow(absf(x - 16.0) / 31.0, 1.75)) - 7.0 * exp(-pow((x - 16.0) / 4.6, 2.0))
		var old := 27.0 / (1.0 + pow(absf(x + 22.0) / 24.0, 2.0))
		return maxf(cone, old) + rough.get_noise_1d(x * 2.0) * 2.2 - 6.5
	var hills := func(x: float) -> float: return -9.0 + (rough.get_noise_1d(x * 0.6 + 400.0) + 0.55) * 17.0 * smoothstep(40.0, 120.0, absf(x))
	var dark := 0.22 if City.capodanno() else 1.0
	_range(volcano, -215.0, 230.0, Color(0.27, 0.19, 0.31) * dark, Color(0.86, 0.50, 0.42).lerp(Color(0.13, 0.10, 0.20), 1.0 - dark), 0.55, City.natale())
	_range(hills, -150.0, 170.0, Color(0.15, 0.11, 0.20) * dark, Color(0.52, 0.32, 0.36).lerp(Color(0.09, 0.07, 0.15), 1.0 - dark), 1.0)
	var smoke := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(64, 40)
	smoke.mesh = q
	smoke.position = Vector3(-7.0, 41.0, -214.0)
	var plume := Fx.shader_mat("plume")
	plume.set_shader_parameter("night", 1.0 if City.capodanno() else 0.0)
	smoke.material_override = plume
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)

func _range(shape: Callable, z: float, wide: float, top: Color, mist: Color, lights: float, snow := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 260
	for i in seg + 1:
		var u := i / float(seg)
		var x := lerpf(-wide, wide, u)
		var h: float = shape.call(x)
		st.set_uv(Vector2(u, 0.0))
		st.add_vertex(Vector3(x, -14.0, z))
		st.set_uv(Vector2(u, clampf((h + 14.0) / 44.0, 0.0, 1.0)))
		st.add_vertex(Vector3(x, h, z))
	for i in seg:
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sm := Fx.shader_mat("ridge")
	sm.set_shader_parameter("top", top)
	sm.set_shader_parameter("mist", mist)
	sm.set_shader_parameter("lights", lights)
	sm.set_shader_parameter("snow", 0.85 if snow else 0.0)
	sm.set_shader_parameter("snow_light", 0.34 if City.capodanno() else 1.0)
	sm.set_shader_parameter("wide", wide * 2.0)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _town() -> void:
	var c := City.new()
	c.rng.seed = 8
	c.ground = func(p: Vector2) -> float: return hill(p.x, p.y)
	c.street = func(_p: Vector2) -> float: return 9.0
	# rooftops, lowest in the middle so the water shows
	var z := -14.0
	while z > -62.0:
		var x := -44.0 + c.rng.randf() * 3.0
		while x < 44.0:
			var w := c.rng.randi_range(3, 6)
			if c.rng.randf() < 0.88:
				var side := smoothstep(7.0, 20.0, absf(x + w * 0.5))
				var top := 1.15 + 0.035 * (z + 14.0) + side * 3.0 + c.rng.randf() * 0.7      # just under the horizon, seen from up here
				c._house(Rect2(x, z, w, c.rng.randi_range(3, 5)), top - hill(x + w * 0.5, z + 2.0) + 0.45)
			x += w + (0.15 if c.rng.randf() < 0.6 else 1.1)
		z -= 5.6
	c._open(Vector2(6.0, -30.0))
	c._box(Vector2(6.0, -30.0), Vector2(2.6, 2.6), -8.0, 0.3, Color(0.90, 0.72, 0.46), City.WALL, -1, Color.BLACK, 0.0, 0.3)
	c._dome(Vector2(6.0, -30.0), 2.3, 0.3, Color(0.90, 0.72, 0.46))
	# the terrace: balustrade, pots, a table for two, washing, bulbs on a wire
	c._open(Vector2.ZERO)
	var stone := Color(0.86, 0.80, 0.70)
	c._box(Vector2(0, -7.2), Vector2(21, 0.17), 0.0, 0.10, stone)
	c._box(Vector2(0, -7.2), Vector2(21, 0.20), 0.66, 0.76, stone)
	for i in 105:
		c._turned(Vector2(-20.8 + i * 0.4, -7.2), 0.10, [[0.0, 0.07], [0.10, 0.06], [0.24, 0.10], [0.42, 0.05], [0.56, 0.08]], 7, stone)
	for i in 9:
		var p := Vector2(-20.0 + i * 5.0, -7.2)
		c._box(p, Vector2(0.26, 0.26), 0.0, 0.92, stone)
		c._pot(p, 0.92, 0.22)
	for p: Vector2 in [Vector2(3.4, -2.6), Vector2(4.4, -1.6), Vector2(-4.6, -3.4)]:
		c._pot(p, 0.0, 0.34, 0.85)
	for p: Vector2 in [Vector2(2.6, -1.9), Vector2(-3.7, -2.5), Vector2(-1.7, -4.4)]:
		c._pot(p, 0.0, 0.24)
	c._table(Vector2(1.75, -3.7), 0.0)
	c._table(Vector2(4.1, -4.9), 0.0, Color(0.76, 0.10, 0.06))
	c._line(Vector2(2.6, -5.9), Vector2(8.6, -5.6), 0.0, 1.75, City.CLOTH)
	var poles := [Vector3(-8.0, 3.5, -4.6), Vector3(-2.6, 3.9, -6.6), Vector3(3.0, 3.7, -6.6), Vector3(8.4, 3.4, -4.8)]
	var bulbs := [Color(1.0, 0.74, 0.26), Color(1.0, 0.12, 0.06), Color(1.0, 0.92, 0.72), Color(0.08, 0.72, 0.20)] if City.natale() else [Color(1.0, 0.74, 0.40)]
	for p: Vector3 in poles:
		c._bar(Vector3(p.x, 0, p.z), p, 0.04, Color(0.22, 0.20, 0.20), City.STEEL)
	for k in 3:
		var a: Vector3 = poles[k]
		var b: Vector3 = poles[k + 1]
		var was := a
		for i in range(1, 15):
			var t := i / 14.0
			var q := a.lerp(b, t) - Vector3(0, 0.75 * sin(PI * t), 0)
			c._bar(was, q, 0.008, Color(0.12, 0.11, 0.11))
			if i < 14:
				c._turned(Vector2(q.x, q.z), q.y - 0.13, [[0.0, 0.0], [0.04, 0.045], [0.09, 0.04], [0.13, 0.015]], 6, bulbs[i % bulbs.size()], City.GLOW)
			was = q
	var sm := c.finish(self)
	sm.set_shader_parameter("use_fog", false)
	sm.set_shader_parameter("dusk", 0.75)
	# the pine from every postcard of this view
	var bark := Scenery.stone_mat("bark", 1.6, 0.0, false)
	var leaf := kit.leaf_mat(false, 0.08)
	leaf.set_shader_parameter("use_fog", false)
	for t: Array in [[Vector3(-5.6, -0.1, -5.6), 1.0], [Vector3(12.5, -5.0, -13.0), 1.7], [Vector3(-13.0, -5.0, -16.0), 1.6]]:
		var pine := MeshInstance3D.new()
		pine.mesh = Scenery.umbrella_mesh(3, 5.6, 2.5, bark, leaf)
		pine.position = t[0]
		pine.scale = Vector3.ONE * float(t[1])
		pine.rotation.y = 1.0
		add_child(pine)

func _props() -> void:
	var place := func(k: String, x: float, z: float, yaw: float, s: float) -> MeshInstance3D:
		var m := Creatures.spawn(k)
		m.position = Vector3(x, 0, z)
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
	var vespa: MeshInstance3D = place.call("scooter", 2.75, -0.75, 2.5, 1.12)
	vespa.set_instance_shader_parameter("pose", Vector4(0, 0, 1, 0))
	place.call("gatto", 3.0, 0.55, 2.2, 0.55).set_instance_shader_parameter("pose", Vector4(0, 0, 1, 0.4))
	place.call("gabbiano", -5.0, -7.2, -0.9, 0.55).position.y = 0.95
	for i in 7:
		var m: MeshInstance3D = place.call(["melee0b", "ranged0c", "melee1c", "ranged1b"][i % 4], 0, 0, 0, 1.0)
		marchers.append(m)
	if City.natale():                  # a dressed tree by the balustrade, and somebody from the hills with bagpipes
		var tree := MeshInstance3D.new()
		tree.mesh = Landmarks.mesh("albero")
		tree.material_override = Landmarks.material().duplicate()
		tree.position = Vector3(-0.55, 0.12, -5.7)
		tree.scale = Vector3.ONE * 0.78
		add_child(tree)
		piper = place.call("zampognaro", -1.0, -2.7, -0.95, 1.3)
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
	var u := swing * swing * (3.0 - 2.0 * swing)
	cam.position = (Vector3(0.10, 1.50, 6.5) + side).lerp(STALL + Vector3(-0.62, 1.92, 6.0) + side * 0.6, u)
	cam.look_at((Vector3(0.10, 0.72, 0) + side * 0.35).lerp(STALL + Vector3(-0.62, 1.60, 0) + side * 0.2, u))

func visit(yes: bool, won: Dictionary) -> void:
	at_stall = yes
	if yes and stall == null:
		stall = Stall.new()
		stall.position = STALL
		add_child(stall)
		stall.build(won)

## Where on the screen a figure stands (its feet).
func figure_at(i: int) -> Vector2:
	return cam.unproject_position(STALL + stall.spots[i] + Vector3(0, -0.05, 0.34))

func _process(dt: float) -> void:
	clock += dt
	swing = move_toward(swing, 1.0 if at_stall else 0.0, dt * 0.9)
	var vp := get_viewport().get_visible_rect().size
	nudge = nudge.lerp((get_viewport().get_mouse_position() / vp - Vector2(0.5, 0.5)).clampf(-0.5, 0.5) * 2.0, minf(1.0, dt * 2.0))
	_aim()
	if hero:
		hero.rotation.y = -1.12 + sin(clock * 0.31) * 0.20
		hero.animate(dt)
	flame.light_energy = 3.0 + 0.4 * sin(clock * 11.0) * sin(clock * 7.3)
	if piper:
		piper.set_instance_shader_parameter("pose", Vector4(clock * 5.4, 0.55, 1.0, 0.3))
	if fx:
		next_rocket -= dt
		if next_rocket < 0.0:
			next_rocket = randf_range(0.35, 1.5)
			var deep := randf_range(-24.0, -13.0)
			var far := cam.position.z - deep
			fx.firework(Vector2(randf_range(-0.20, 0.20) * far - 0.5, deep), Botti.COLORS.pick_random(), 0.0, 1.4 + far * randf_range(0.13, 0.23), -2.5)
	for i in marchers.size():      # the kitchens going home together, off duty
		var x := fposmod(clock * 0.55 - i * 1.15 + 9.0, 26.0) - 13.0
		var z := -4.5 - (i % 2) * 0.6
		marchers[i].position = Vector3(x, 0, z)
		marchers[i].set_instance_shader_parameter("pose", Vector4(clock * 4.6 + i, 0.55, 1.0, i * 0.13))
