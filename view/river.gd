class_name River extends Node3D
## The harbour channel and everything on it: water, the aqueduct it falls from, and the little boats that go out at night with a lamp
## to fish. One is launched for every light that goes out: three in its side's colour for a fallen hero, seven for a tower.
const WATER_Y := -0.16
const MOST := 120              # boats on the water at once; the oldest make room
const AMBIENT := 16            # cream ones that are always there
const PER_HERO := 3
const PER_TOWER := 7
const CREAM := Color(1.0, 0.93, 0.80)

var water: ShaderMaterial
var float_mats: Array[ShaderMaterial] = []
var boats: MultiMesh
var glows: MultiMesh
var lake: MultiMesh
var lake_glows: MultiMesh
var next := 0
var settled := 0
var seen := [0, 0]             # lights lost by each side that are already on the water
var clock := 0.0
var rng := RandomNumberGenerator.new()

var town := "naples"

func build(quality: int, map: GameMap) -> void:
	town = map.town
	var look: Dictionary = Dress.OF[town]
	rng.seed = 11
	water = ShaderMaterial.new()
	water.shader = Dress.shader("water", town)
	water.set_shader_parameter("ripples", Scenery.tex("ripples_normal"))
	water.set_shader_parameter("noise_tex", Scenery.tex("noise"))
	water.set_shader_parameter("mirror_steps", 20 if quality > 1 else 0)
	for r: Rect2 in look.water:
		_sheet(r.size, Vector3(r.get_center().x, WATER_Y, r.get_center().y))
	if town == "naples":
		_falls()
	_boats()

func _sheet(size: Vector2, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = size
	mi.mesh = pl
	mi.material_override = water
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _falls() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/falls.gdshader")
	sm.set_shader_parameter("noise_tex", Scenery.tex("noise"))
	for x: float in [-3.33, 0.0, 3.33]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := [Vector3(0, 0.36, -0.2), Vector3(0, 0.38, 0.80), Vector3(0, 0.32, 0.98), Vector3(0, 0.12, 1.10), Vector3(0, -0.14, 1.18), Vector3(0, -0.13, 2.7)]
		for i in rows.size():
			for s: float in [-1.0, 1.0]:
				st.set_uv(Vector2(s * 0.5 + 0.5, [0.0, 0.22, 0.34, 0.46, 0.60, 1.0][i]))
				st.set_normal(Vector3.UP)
				st.add_vertex(rows[i] + Vector3(s * (0.88 if i < 5 else 1.5), 0, 0))
		for i in rows.size() - 1:
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.add_index(i * 2 + k)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = sm
		mi.position = Vector3(80 + x, 0, Landmarks.SOURCE.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sm.render_priority = 1
		add_child(mi)

func _float_mat(shader: String) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = Dress.shader(shader, town)
	sm.set_shader_parameter("noise_tex", Scenery.tex("noise"))
	float_mats.append(sm)
	return sm

func _multi(mesh: Mesh, mat: Material, n: int, box: AABB) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.custom_aabb = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm

# ---------------------------------------------------------------- boats

## A lamp-fishing boat with somebody in it. Vertex colour alpha marks the lit lamp; UV.x marks the hull, which the shader paints.
static func boat_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, paint := 0.0) -> void:
		for t: Array in [[a, b, c], [a, c, d]]:
			var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0])
			if n.length_squared() < 1e-12:
				continue
			for p: Vector3 in t:
				st.set_normal(n.normalized())
				st.set_color(col)
				st.set_uv(Vector2(paint, 0))
				st.add_vertex(p)
	var white := Color(1, 1, 1, 0)
	var wood := Color(0.62, 0.40, 0.22, 0)
	var rows := []                                       # at each step along the hull: rim, waist, keel, inner rim, floor
	const STEPS := 8
	for i in STEPS + 1:
		var x := 2.0 * i / STEPS - 1.0
		var w := 0.20 * (1.0 - pow(absf(x), 2.6)) + 0.004
		var top := 0.11 + 0.11 * pow(absf(x), 3.0)
		rows.append([Vector3(x * 0.50, top, w), Vector3(x * 0.485, top - 0.045, w * 0.98), Vector3(x * 0.40, -0.08, w * 0.35), Vector3(x * 0.45, top, w * 0.78), Vector3(x * 0.36, 0.015, w * 0.55)])
	var other := Vector3(1, 1, -1)
	for i in STEPS:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for side: Vector3 in [Vector3.ONE, other]:
			quad.call(a[0] * side, b[0] * side, b[1] * side, a[1] * side, white)
			quad.call(a[1] * side, b[1] * side, b[2] * side, a[2] * side, white, 1.0)
			quad.call(a[0] * side, b[0] * side, b[3] * side, a[3] * side, white)
			quad.call(a[3] * side, b[3] * side, b[4] * side, a[4] * side, wood)
		quad.call(a[4], b[4], b[4] * other, a[4] * other, wood.darkened(0.3))
	for x: float in [-0.12, 0.17]:
		quad.call(Vector3(x - 0.035, 0.085, -0.16), Vector3(x + 0.035, 0.085, -0.16), Vector3(x + 0.035, 0.085, 0.16), Vector3(x - 0.035, 0.085, 0.16), wood.lightened(0.25))
	var ring := func(c: Vector3, r0: float, y1: float, r1: float, col: Color) -> void:
		for i in 6:
			var u := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
			var v := Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0))
			quad.call(c + u * r0, c + v * r0, c + v * r1 + Vector3(0, y1, 0), c + u * r1 + Vector3(0, y1, 0), col)
	ring.call(Vector3(-0.32, 0.05, 0), 0.016, 0.39, 0.013, wood.darkened(0.5))
	ring.call(Vector3(-0.32, 0.40, 0), 0.045, 0.11, 0.075, Color(1, 1, 1, 1))
	ring.call(Vector3(-0.32, 0.51, 0), 0.095, 0.05, 0.0, wood.darkened(0.5))
	ring.call(Vector3(0.17, 0.085, 0), 0.075, 0.13, 0.050, white)                # the fisherman: shirt, face, straw hat
	ring.call(Vector3(0.17, 0.215, 0), 0.040, 0.05, 0.045, Color(0.80, 0.52, 0.36, 0))
	ring.call(Vector3(0.17, 0.255, 0), 0.100, 0.02, 0.050, Color(0.93, 0.74, 0.36, 0))
	ring.call(Vector3(0.17, 0.275, 0), 0.050, 0.04, 0.0, Color(0.93, 0.74, 0.36, 0))
	return st.commit()

func _boats() -> void:
	var hull := boat_mesh()
	var lm := _float_mat("lantern")
	var gm := _float_mat("lantern_glow")
	gm.render_priority = 2
	var flat := PlaneMesh.new()
	flat.size = Vector2(1, 1)
	flat.subdivide_depth = 1
	var all := AABB(Vector3(70, -1, 0), Vector3(20, 3, 100)) if town == "naples" else AABB(Vector3(0, -1, 0), Vector3(160, 3, 100))
	boats = _multi(hull, lm, MOST, all)
	glows = _multi(flat, gm, MOST, all)
	var south := AABB(Vector3(50, -1, 92), Vector3(60, 3, 32))
	lake = _multi(hull, lm, MOST, south)
	lake_glows = _multi(flat, gm, MOST, south)
	for i in MOST:
		for mm: MultiMesh in [boats, glows, lake, lake_glows]:
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(80, -9, 50)))
			mm.set_instance_color(i, Color(0, 0, 0, 0))
	for i in AMBIENT:
		_launch(i, CREAM, lerpf(8.0, 97.0, (i + rng.randf()) / AMBIENT))
	next = AMBIENT
	for i in 26:
		_moor(CREAM)

## custom data: when it was set down, where along the river, its place across the river, and a random number. The shader does the drifting.
func _launch(i: int, c: Color, y: float) -> void:
	if town == "kinshasa":
		y *= 1.6                                  # there the river runs along the longer side
	var d := Color(clock, y, rng.randf_range(-1.0, 1.0), rng.randf())
	for mm: MultiMesh in [boats, glows]:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) if mm == boats else Basis(), Vector3(80, WATER_Y, 50)))
		mm.set_instance_color(i, Color(c.r, c.g, c.b, 1.0))
		mm.set_instance_custom_data(i, d)

## Boats that have reached the bay stay there, so by the end it is full of lamps.
func _moor(c: Color) -> void:
	if not Dress.OF[town].bay:
		return
	var i := settled % MOST
	settled += 1
	var a := rng.randf() * TAU
	var r := sqrt(rng.randf())
	var p := Vector3(80.0 + cos(a) * r * 21.0, WATER_Y, 104.0 + sin(a) * r * 6.5)
	var d := Color(-1.0, 0.0, 0.0, rng.randf())
	for mm: MultiMesh in [lake, lake_glows]:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a) if mm == lake else Basis(), p))
		mm.set_instance_color(i, Color(c.r, c.g, c.b, 1.0))
		mm.set_instance_custom_data(i, d)

func lose_light(team: int, n: int) -> void:
	var c: Color = Game.TEAM_COLOR[team]
	for k in n:       # a few at a time set off from the north; a whole match's worth at once is a match joined late, so spread them out
		_launch(next, c, rng.randf_range(9.0, 34.0) if n <= PER_TOWER * 2 else rng.randf_range(9.0, 96.0))
		next = next + 1 if next + 1 < MOST else AMBIENT
	_moor(c)

func follow(world: World, dt: float, walkers: PackedVector4Array, dusk: float) -> void:
	if world:
		clock = world.t if absf(world.t - clock) > 0.5 else clock + dt * clampf(1.0 + (world.t - clock) * 2.0, 0.0, 2.0)
		for team in 2:
			var lost: int = world.team_kills[1 - team] * PER_HERO + world.towers_down[team] * PER_TOWER
			if lost > seen[team]:
				lose_light(team, mini(lost - seen[team], 60))
				seen[team] = lost
	else:
		clock += dt
	for m in float_mats:
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("dusk", dusk)
		m.set_shader_parameter("walkers", walkers)
	water.set_shader_parameter("dusk", dusk)
