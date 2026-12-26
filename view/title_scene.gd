class_name TitleScene extends Node3D
## The place behind the title screen at sunset, with the chosen hero. Every city has its own (sets): in Naples a terrace over the rooftops with the
## bay and the volcano, in Iquitos a landing on the river, in Kinshasa a roof with the lights of the far bank. The stall, the light and the hero are the same.
var cam: Camera3D
var hero: Rig
var key := ""
var clock := 0.0
var nudge := Vector2.ZERO
var flame: OmniLight3D
var stall: Stall
var at_stall := false
var swing := 0.0           # 0 on the terrace, 1 in front of the stall
const STALL := Vector3(14.5, 0, 3.0)
var kit: Scenery          # borrowed for its drifting leaves
var fx: Fx                # on the last night of the year: rockets over the rooftops
var piper: MeshInstance3D
var next_rocket := 1.0
var town := "naples"      # which one is seen
var sets: Dictionary = {} # town -> everything that belongs to it
var put: Node3D           # the one being built, for add_child
var veil := 0.0           # 1 while one goes and the next comes; the menu draws it
var walkers: Dictionary = {}      # town -> what passes behind the hero
var wanted := "naples"
var lit: ShaderMaterial   # landmarks with their lamps on
var afloat: Array = []    # [node, height, how much it rocks]

## The terrace, then the drop to the rooftops, which step down to the bay and rise again at both sides.
static func hill(x: float, z: float) -> float:
	if z > -7.6:
		return 0.0
	return -4.6 - 0.085 * (-z - 7.6) + 2.6 * smoothstep(9.0, 26.0, absf(x))

func build(quality: int, town_ := "naples") -> void:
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
	_floor()
	town = town_
	wanted = town_
	_set_up(town_)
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

func _floor() -> void:
	flame = OmniLight3D.new()
	flame.light_color = Color(1.0, 0.62, 0.25)
	flame.light_energy = 3.0
	flame.omni_range = 7.0
	flame.shadow_enabled = false
	flame.position = Vector3(-2.45, 2.05, -0.8)
	add_child(flame)

## Builds the place for one city, all at once.
func _set_up(t: String) -> void:
	put = Node3D.new()
	add_child(put)
	sets[t] = put
	walkers[t] = []
	match t:
		"iquitos": _landing()
		"kinshasa": _rooftop()
		_:
			_terrace()
			_bay()
			_town()
			_props()
	for m: MeshInstance3D in put.find_children("*", "MeshInstance3D", true, false):
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).get_shader_parameter("building"):
			var sm: ShaderMaterial = m.material_override.duplicate()
			sm.set_shader_parameter("building", 0.0)
			m.material_override = sm

## Another city was picked: the view goes dark for a moment and comes back there.
func show_town(t: String) -> void:
	wanted = t

func _change(dt: float) -> void:
	if wanted == town:
		veil = move_toward(veil, 0.0, dt / 0.45)
		return
	veil = move_toward(veil, 1.0, dt / 0.22)
	if veil < 1.0:
		return
	sets[town].visible = false
	town = wanted
	if sets.has(town):
		sets[town].visible = true
	else:
		_set_up(town)

func _terrace() -> void:
	var floor_ := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(44, 22)
	floor_.mesh = pl
	floor_.position = Vector3(0, 0, 3.4)
	floor_.material_override = Scenery.stone_mat("slab", 3.4, 0.0, false)
	put.add_child(floor_)
	var disc := CylinderMesh.new()       # a round of worn stone under the hero
	disc.top_radius = 1.95
	disc.bottom_radius = 2.10
	disc.height = 0.10
	disc.radial_segments = 48
	var pave := MeshInstance3D.new()
	pave.mesh = disc
	pave.position.y = -0.03
	pave.material_override = Scenery.stone_mat("cobble", 2.6, 0.0, false)
	put.add_child(pave)

## Coastline, volcano and water. The volcano is one flat silhouette, as it looks from the city at this hour.
func _bay() -> void:
	var sea := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(620, 330)
	sea.mesh = pl
	sea.position = Vector3(0, -12.0, -205)
	sea.material_override = Fx.shader_mat("bay")
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put.add_child(sea)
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
	put.add_child(smoke)

func _range(shape: Callable, z: float, wide: float, top: Color, mist: Color, lights: float, snow := false, seg := 260) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
	put.add_child(mi)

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
	_bulbs(c, [Vector3(-8.0, 3.5, -4.6), Vector3(-2.6, 3.9, -6.6), Vector3(3.0, 3.7, -6.6), Vector3(8.4, 3.4, -4.8)], LIGHTS if City.natale() else [Color(1.0, 0.74, 0.40)])
	_done(c)
	# the pine from every postcard of this view
	var l := _leaves()
	var pine := Scenery.umbrella_mesh(3, 5.6, 2.5, l[0], l[1])
	for t: Array in [[Vector3(-5.6, -0.1, -5.6), 1.0], [Vector3(12.5, -5.0, -13.0), 1.7], [Vector3(-13.0, -5.0, -16.0), 1.6]]:
		_plant(pine, t[0], t[1], 1.0, Color(0.17, 0.32, 0.12))

func _place(k: String, x: float, z: float, yaw: float, s: float, y := 0.0) -> MeshInstance3D:
	var m := Creatures.spawn(k)
	m.position = Vector3(x, y, z)
	m.rotation.y = yaw
	m.scale = Vector3.ONE * s
	put.add_child(m)
	return m

func _lantern() -> void:
	_place("post", -2.55, -1.1, 0.35, 1.0).set_instance_shader_parameter("flame_tint", Color(1.0, 0.66, 0.24))

func _kitchens() -> void:
	for i in 7:
		walkers[put_town()].append(_place(["melee0b", "ranged0c", "melee1c", "ranged1b"][i % 4], 0, 0, 0, 1.0))

func put_town() -> String:
	return sets.find_key(put)

func _landmark(k: String, at: Vector3, yaw: float, s: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Landmarks.mesh(k)
	if lit == null:
		lit = Landmarks.material().duplicate()
		lit.set_shader_parameter("use_fog", false)
		lit.set_shader_parameter("dusk", 0.62)
	m.material_override = lit
	m.position = at
	m.rotation_degrees.y = yaw
	m.scale = Vector3.ONE * s
	put.add_child(m)
	return m

## Leaves take their colour from the crowd they are planted in, so a single tree is a crowd of one.
func _plant(mesh: Mesh, at: Vector3, s: float, yaw: float, col: Color) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at))
	mm.set_instance_color(0, col)
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	put.add_child(m)

func _water(y: float, z: float, silt: Color, k: float) -> void:
	var sea := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(620, 330)
	sea.mesh = pl
	sea.position = Vector3(0, y, z)
	var sm := Fx.shader_mat("bay")
	sm.set_shader_parameter("silt", silt)
	sm.set_shader_parameter("muddy", k)
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put.add_child(sea)

func _bulbs(c: City, poles: Array, colours: Array) -> void:
	for p: Vector3 in poles:
		c._bar(Vector3(p.x, 0, p.z), p, 0.04, Color(0.22, 0.20, 0.20), City.STEEL)
	for k in poles.size() - 1:
		var a: Vector3 = poles[k]
		var b: Vector3 = poles[k + 1]
		var was := a
		for i in range(1, 15):
			var t := i / 14.0
			var q := a.lerp(b, t) - Vector3(0, 0.75 * sin(PI * t), 0)
			c._bar(was, q, 0.008, Color(0.12, 0.11, 0.11))
			if i < 14:
				c._turned(Vector2(q.x, q.z), q.y - 0.13, [[0.0, 0.0], [0.04, 0.045], [0.09, 0.04], [0.13, 0.015]], 6, colours[i % colours.size()], City.GLOW)
			was = q

func _done(c: City) -> void:
	var sm := c.finish(put)
	sm.set_shader_parameter("use_fog", false)
	sm.set_shader_parameter("dusk", 0.75)

func _leaves() -> Array:
	var leaf := kit.leaf_mat(false, 0.08)
	leaf.set_shader_parameter("use_fog", false)
	return [Scenery.stone_mat("bark", 1.6, 0.0, false), leaf]

const LIGHTS := [Color(1.0, 0.74, 0.26), Color(1.0, 0.12, 0.06), Color(1.0, 0.92, 0.72), Color(0.08, 0.72, 0.20)]

## Iquitos: boards over the water where the boats come in. The river is wide enough to have a horizon; the other side is all forest.
func _landing() -> void:
	var night := City.capodanno()
	var dark := 0.22 if night else 1.0
	_water(-1.35, -172.0, Color(0.30, 0.20, 0.10), 0.45)
	var rough := FastNoiseLite.new()
	rough.seed = 11
	rough.frequency = 0.05
	rough.fractal_octaves = 5
	var far := func(x: float) -> float: return 2.3 + rough.get_noise_1d(x * 0.3) * 1.6 + absf(rough.get_noise_1d(x * 5.0 + 90.0)) * 2.6 + 3.2 * pow(maxf(0.0, rough.get_noise_1d(x * 1.7 + 700.0)), 2.0)      # crowns, and here and there one giant
	var near := func(x: float) -> float: return -6.0 + (rough.get_noise_1d(x * 1.2 + 300.0) * 2.4 + 9.0) * smoothstep(15.0, 34.0, absf(x + 4.0)) + absf(rough.get_noise_1d(x * 14.0)) * 2.4
	_range(far, -190.0, 230.0, Color(0.17, 0.20, 0.21) * dark, Color(0.66, 0.44, 0.38).lerp(Color(0.10, 0.09, 0.17), 1.0 - dark), 0.0, false, 900)
	_range(near, -84.0, 110.0, Color(0.10, 0.15, 0.11) * dark, Color(0.40, 0.30, 0.25).lerp(Color(0.05, 0.05, 0.09), 1.0 - dark), 0.25, false, 900)
	var c := CityIquitos.new()
	c.town = "iquitos"
	c.rng.seed = 5
	c.ground = func(_p: Vector2) -> float: return -1.35
	c.street = func(_p: Vector2) -> float: return 9.0
	c._open(Vector2.ZERO)
	for i in 80:                         # the boards, no two of the same tree, each nailed down where it ends
		var z := -7.2 + i * 0.235
		var x := -21.0 - c.rng.randf() * 3.0
		while x < 21.0:
			var long := c.rng.randf_range(2.6, 4.6)
			var tone := Color(0.36, 0.25, 0.16).lerp(Color(0.56, 0.46, 0.36), pow(c.rng.randf(), 1.5)).darkened(c.rng.randf() * 0.30)
			var y := -c.rng.randf() * 0.018
			c._box(Vector2(x + long * 0.5, z), Vector2(long * 0.5 - 0.008, 0.111), -0.10, y, tone)
			if absf(x) < 9.0:
				for e: float in [0.07, long - 0.07]:
					for w: float in [-0.055, 0.055]:
						c._box(Vector2(x + e, z + w), Vector2(0.009, 0.009), y, y + 0.004, Color(0.16, 0.13, 0.12))
			x += long
	c._box(Vector2(0, 2.0), Vector2(21.0, 9.4), -0.3, -0.12, Color(0.07, 0.05, 0.05))
	for i in 22:
		c._bar(Vector3(-20.6 + i * 1.96, -2.4, -7.3), Vector3(-20.6 + i * 1.96, 0.94, -7.3), 0.085, Color(0.30, 0.21, 0.14))
	c._bar(Vector3(-20.8, 0.86, -7.3), Vector3(20.8, 0.86, -7.3), 0.05, Color(0.44, 0.31, 0.20))
	c._bar(Vector3(-20.8, 0.46, -7.3), Vector3(20.8, 0.46, -7.3), 0.032, Color(0.40, 0.28, 0.18))
	for h: Array in [[Vector2(-7.6, -15.5), Vector2(1.7, 1.4)], [Vector2(-13.0, -19.0), Vector2(2.0, 1.5)], [Vector2(8.4, -15.0), Vector2(1.9, 1.5)], [Vector2(13.6, -18.4), Vector2(1.7, 1.4)], [Vector2(18.5, -14.0), Vector2(2.0, 1.6)], [Vector2(-19.0, -13.6), Vector2(1.9, 1.5)]]:
		c._stilts(h[0], h[1], 3.0, true)
	c._hammock(Vector3(2.2, 1.35, -4.9), Vector3(4.6, 1.35, -5.3), CityIquitos.HAMMOCK[0])
	for x: Array in [[2.2, -4.9], [4.6, -5.3]]:
		c._bar(Vector3(x[0], 0, x[1]), Vector3(x[0], 1.62, x[1]), 0.05, CityIquitos.WOOD)
	c._bananas(Vector2(3.5, -2.5), 0.0)
	c._bananas(Vector2(-4.3, -3.6), 0.0)
	c._crates(Vector2(-3.4, -5.4), 0.0)
	c._table(Vector2(4.7, -3.6), 0.0, Color(0.76, 0.10, 0.06))
	for p: Vector2 in [Vector2(2.7, -2.1), Vector2(-3.7, -2.5), Vector2(1.5, -5.6)]:
		c._pot(p, 0.0, 0.26, 0.5)
	_bulbs(c, [Vector3(-8.0, 3.4, -4.6), Vector3(-2.6, 3.8, -6.8), Vector3(3.0, 3.6, -6.8), Vector3(8.4, 3.3, -4.8)], LIGHTS if City.natale() else [Color(1.0, 0.74, 0.40)])
	_done(c)
	var ship := _landmark("lancha", Vector3(2.3, -1.3, -25.0), -58.0, 1.0)
	afloat.append([ship, -1.3, 0.012])
	afloat.append([_landmark("boat0", Vector3(-3.2, -1.3, -12.6), 20.0, 0.62), -1.3, 0.03])
	for q: Array in [[Vector3(-1.2, -1.38, -10.4), 20.0], [Vector3(3.4, -1.38, -11.0), 130.0], [Vector3(6.6, -1.38, -9.6), 70.0]]:
		_landmark("lilies0", q[0], q[1], 0.8)
	_landmark("lookout", Vector3(10.2, -1.6, -23.5), -96.0, 1.15)
	_landmark("lupuna", Vector3(-12.0, -1.6, -26.0), -80.0, 1.7)
	var l := _leaves()
	var palm := Plants.palm(5, 4.3, 1.75, l[0], l[1])
	var banana := Plants.banana(7, 1.7, l[0], l[1])
	for t: Array in [[palm, Vector3(-6.2, -0.5, -8.6), 1.15, 0.4], [palm, Vector3(12.2, -1.4, -12.0), 1.4, 2.0], [palm, Vector3(5.0, -0.9, -9.2), 1.0, 3.4], [banana, Vector3(-5.3, 0, -4.6), 1.1, 0.0], [banana, Vector3(6.4, 0, -4.4), 1.2, 1.0], [palm, Vector3(-15.0, -1.4, -22.0), 1.5, 1.0], [palm, Vector3(16.5, -1.4, -24.0), 1.7, 5.0]]:
		_plant(t[0], t[1], t[2], t[3], Color(0.11, 0.30, 0.045) if t[0] == palm else Color(0.17, 0.41, 0.050))
	_lantern()
	_place("mototaxi", 3.0, -0.9, 2.45, 1.0).set_instance_shader_parameter("pose", Vector4(0, 0, 1, 0))
	_place("tigrillo", 1.9, -4.0, 2.2, 0.55).set_instance_shader_parameter("pose", Vector4(0, 0, 1, 0.4))
	_kitchens()

## Kinshasa: a roof where the tables come out at six. Below it rusty roofs and mango trees, then the river, then the lights of the other bank.
func _rooftop() -> void:
	var night := City.capodanno()
	var dark := 0.22 if night else 1.0
	_water(-5.4, -205.0, Color(0.30, 0.17, 0.10), 0.55)
	var rough := FastNoiseLite.new()
	rough.seed = 23
	rough.frequency = 0.05
	var tall := RandomNumberGenerator.new()
	tall.seed = 4
	var blocks: Array[float] = []
	for i in 90:
		blocks.append((tall.randf_range(1.4, 4.0) + (tall.randf_range(2.0, 5.5) if tall.randf() < 0.20 else 0.0)) if tall.randf() < 0.80 else 0.8)
	var hills := func(x: float) -> float: return 2.0 + rough.get_noise_1d(x * 0.35) * 9.0
	var skyline := func(x: float) -> float: return -3.0 + blocks[clampi(int((x + 170.0) / 3.8), 0, 89)] * (1.0 - 0.55 * smoothstep(40.0, 130.0, absf(x - 12.0))) + 1.0
	_range(hills, -230.0, 250.0, Color(0.30, 0.20, 0.28) * dark, Color(0.80, 0.47, 0.38).lerp(Color(0.12, 0.10, 0.19), 1.0 - dark), 0.0)
	_range(skyline, -165.0, 170.0, Color(0.19, 0.13, 0.20) * dark, Color(0.46, 0.28, 0.30).lerp(Color(0.08, 0.06, 0.13), 1.0 - dark), 1.7, false, 2600)
	var c := CityKinshasa.new()
	c.town = "kinshasa"
	c.rng.seed = 12
	c.ground = func(p: Vector2) -> float: return hill(p.x, p.y)
	c.street = func(_p: Vector2) -> float: return 9.0
	var l := _leaves()
	var mango := Scenery.tree_mesh(9, 3.7, 1.75, l[0], l[1])
	var flame_tree := Scenery.umbrella_mesh(6, 3.5, 1.75, l[0], l[1])
	var palm := Plants.palm(5, 4.3, 1.75, l[0], l[1])
	var z := -13.0
	while z > -48.0:
		var x := -40.0 + c.rng.randf() * 3.0
		while x < 40.0:
			var w := c.rng.randf_range(3.2, 5.4)
			var at := Vector2(x + w * 0.5, z + 2.0)
			var half := Vector2(w * 0.5 - 0.3, c.rng.randf_range(1.3, 1.8))
			var side := smoothstep(7.0, 20.0, absf(at.x))
			var t := c.rng.randf()
			if at.distance_to(Vector2(3.7, -24.0)) > 5.0 and at.distance_to(Vector2(-8.6, -21.0)) > 4.0:
				c._open(at)
				if t < 0.16 + side * 0.24:
					c._flats(at, half, 5.2 + side * 2.4 + c.rng.randf())
				elif t < 0.80:
					c._home(at, half, 3.2)
				else:
					_plant(mango if t < 0.92 else flame_tree, Vector3(at.x, hill(at.x, at.y), at.y), c.rng.randf_range(1.0, 1.35), c.rng.randf() * TAU, Color(0.17, 0.36, 0.11) if t < 0.92 else Color(0.74, 0.17, 0.035))
			x += w + (0.2 if c.rng.randf() < 0.5 else 1.3)
		z -= 5.2
	c._open(Vector2.ZERO)
	var wall := Color(0.86, 0.72, 0.54)
	c._box(Vector2(0, 3.4), Vector2(21.5, 11.0), -0.4, 0.0, Color(0.50, 0.30, 0.22), City.PLAIN, City.TERRACE, Color(0.66, 0.40, 0.28))
	for i in 11:                          # where people dance: cement tiles in four colours, a star made of every four
		for k in 11:
			var p := Vector2(i - 5, k - 5) * 0.46 + Vector2(0, -0.1)
			var worn := 0.30 + c.rng.randf() * 0.16 - 0.14 * smoothstep(5.0, 1.0, Vector2(i - 5, k - 5).length())      # paler where the feet go
			var ground_ := Color(0.80, 0.66, 0.50).darkened(worn)
			if i % 10 == 0 or k % 10 == 0:          # the border
				c._box(p, Vector2(0.226, 0.226), -0.02, 0.012, Color(0.20, 0.30, 0.32).darkened(worn))
				c._box(p, Vector2(0.07, 0.07), 0.012, 0.014, Color(0.80, 0.66, 0.50).darkened(worn), City.PLAIN, -1, Color.BLACK, PI * 0.25)
				continue
			var flip := Vector2(1.0 if i % 2 else -1.0, 1.0 if k % 2 else -1.0)
			c._box(p, Vector2(0.226, 0.226), -0.02, 0.012, ground_)
			c._box(p, Vector2(0.105, 0.105), 0.012, 0.014, Color(0.24, 0.38, 0.40).darkened(worn), City.PLAIN, -1, Color.BLACK, PI * 0.25)
			c._box(p, Vector2(0.050, 0.050), 0.014, 0.016, Color(0.80, 0.56, 0.26).darkened(worn), City.PLAIN, -1, Color.BLACK, PI * 0.25)
			c._box(p + flip * 0.165, Vector2(0.055, 0.055), 0.012, 0.014, Color(0.62, 0.30, 0.20).darkened(worn))
			c._box(p - flip * 0.165, Vector2(0.055, 0.055), 0.012, 0.014, Color(0.34, 0.42, 0.30).darkened(worn))
	c._box(Vector2(0, -7.3), Vector2(21, 0.13), -0.2, 0.14, wall)      # a parapet of pierced blocks, painted once a year
	c._box(Vector2(0, -7.3), Vector2(21, 0.16), 0.74, 0.86, wall.lightened(0.15))
	for i in 84:
		var x := -20.75 + i * 0.5
		c._box(Vector2(x, -7.3), Vector2(0.05, 0.09), 0.14, 0.74, wall)
		c._bar(Vector3(x, 0.16, -7.3), Vector3(x + 0.5, 0.72, -7.3), 0.035, wall.darkened(0.06))
		c._bar(Vector3(x, 0.72, -7.3), Vector3(x + 0.5, 0.16, -7.3), 0.035, wall.darkened(0.06))
	c._parasol(Vector2(3.9, -4.6), 0.0, 1.25, 2.25, CityKinshasa.SHADE[0], Color(0.95, 0.91, 0.82))
	c._parasol(Vector2(-5.0, -4.9), 0.0, 1.15, 2.15, CityKinshasa.SHADE[2], CityKinshasa.SHADE[1])
	c._table(Vector2(3.9, -4.4), 0.0, Color(0.76, 0.10, 0.06))
	for q: Array in [[Vector2(3.2, -4.0), 1, 0.5], [Vector2(4.7, -4.1), 3, -0.6], [Vector2(-4.5, -4.1), 4, 0.4], [Vector2(-5.6, -4.3), 0, -0.3]]:
		c._seat(q[0], 0.0, CityKinshasa.SHADE[q[1]], q[2])
	c._music(Vector2(1.75, -5.7), 0.0)
	c._music(Vector2(-3.1, -5.9), 0.0)
	c._line(Vector2(5.4, -6.2), Vector2(10.4, -5.8), 0.0, 1.8, City.CLOTH)
	for p: Vector2 in [Vector2(2.7, -2.3), Vector2(-3.7, -2.5)]:
		c._tyre(p, 0.07, 0.30, CityKinshasa.SHADE[1])
		c._tyre(p, 0.20, 0.28, CityKinshasa.SHADE[2])
		c._bush(p, 0.44, 0.27, 0.8, Color(0.90, 0.30, 0.30))
	_bulbs(c, [Vector3(-8.0, 3.4, -4.6), Vector3(-2.6, 3.8, -6.8), Vector3(3.0, 3.6, -6.8), Vector3(8.4, 3.3, -4.8)], LIGHTS if City.natale() else [Color(1.0, 0.74, 0.40)])
	_done(c)
	_landmark("tower", Vector3(3.7, -4.6, -24.0), -84.0, 1.36)
	_landmark("watertower", Vector3(-8.6, hill(-8.6, -21.0), -21.0), -80.0, 1.25)
	_landmark("barge", Vector3(-9.0, -5.6, -78.0), 8.0, 1.5)
	_plant(palm, Vector3(11.5, hill(11.5, -13.5), -13.5), 1.7, 1.0, Color(0.11, 0.30, 0.045))
	_plant(palm, Vector3(-6.4, hill(-6.4, -12.0), -12.0), 1.35, 3.0, Color(0.11, 0.30, 0.045))
	_lantern()
	_place("goat", 2.95, -0.7, 2.5, 0.8).set_instance_shader_parameter("pose", Vector4(0, 0, 1, 0.2))
	_kitchens()

func _props() -> void:
	_lantern()
	var vespa: MeshInstance3D = _place("scooter", 2.75, -0.75, 2.5, 1.12)
	vespa.set_instance_shader_parameter("pose", Vector4(0, 0, 1, 0))
	_place("gatto", 3.0, 0.55, 2.2, 0.55).set_instance_shader_parameter("pose", Vector4(0, 0, 1, 0.4))
	_place("gabbiano", -5.0, -7.2, -0.9, 0.55).position.y = 0.95
	_kitchens()
	if City.natale():                  # a dressed tree by the balustrade, and somebody from the hills with bagpipes
		var tree := MeshInstance3D.new()
		tree.mesh = Landmarks.mesh("albero")
		tree.material_override = Landmarks.material().duplicate()
		tree.position = Vector3(-0.55, 0.12, -5.7)
		tree.scale = Vector3.ONE * 0.78
		put.add_child(tree)
		piper = _place("zampognaro", -1.0, -2.7, -0.95, 1.3)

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
	if piper and town == "naples":
		piper.set_instance_shader_parameter("pose", Vector4(clock * 5.4, 0.55, 1.0, 0.3))
	if fx:
		next_rocket -= dt
		if next_rocket < 0.0:
			next_rocket = randf_range(0.35, 1.5)
			var deep := randf_range(-24.0, -13.0)
			var far := cam.position.z - deep
			fx.firework(Vector2(randf_range(-0.20, 0.20) * far - 0.5, deep), Botti.COLORS.pick_random(), 0.0, 1.4 + far * randf_range(0.13, 0.23), -2.5)
	_change(dt)
	for a: Array in afloat:
		a[0].position.y = a[1] + sin(clock * 0.8 + a[1] * 9.0) * a[2] * 2.0
		a[0].rotation.z = sin(clock * 0.62) * a[2]
	var marchers: Array = walkers[town]
	for i in marchers.size():      # the kitchens going home together, off duty
		var x := fposmod(clock * 0.55 - i * 1.15 + 9.0, 26.0) - 13.0
		var z := -4.5 - (i % 2) * 0.6
		marchers[i].position = Vector3(x, 0, z)
		marchers[i].set_instance_shader_parameter("pose", Vector4(clock * 4.6 + i, 0.55, 1.0, i * 0.13))
