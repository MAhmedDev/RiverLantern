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

func build(quality: int) -> void:
	rng.seed = 11
	water = ShaderMaterial.new()
	water.shader = load("res://view/water.gdshader")
	water.set_shader_parameter("ripples", Scenery.tex("ripples_normal"))
	water.set_shader_parameter("noise_tex", Scenery.tex("noise"))
	water.set_shader_parameter("mirror_steps", 20 if quality > 1 else 0)
	_sheet(Vector2(26, 91), Vector3(80, WATER_Y, 51.5))
	_sheet(Vector2(240, 46), Vector3(80, WATER_Y, 118))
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
	sm.shader = load("res://view/%s.gdshader" % shader)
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

## A lamp-fishing boat. Vertex colour alpha marks the lit lamp.
static func boat_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		for p: Vector3 in [a, b, c]:
			st.set_normal(n)
			st.set_color(col)
			st.add_vertex(p)
	var hull := Color(1, 1, 1, 0.0)
	var wood := Color(0.20, 0.12, 0.07, 0.0)
	var rim := func(a: float, k: float) -> Vector3: return Vector3(cos(a) * 0.46 * k, 0.10 + 0.13 * pow(absf(cos(a)), 4.0), sin(a) * 0.19 * k)
	var keel := func(a: float) -> Vector3: return Vector3(cos(a) * 0.32, -0.07, sin(a) * 0.09)
	for i in 14:
		var a0 := TAU * i / 14.0
		var a1 := TAU * (i + 1) / 14.0
		tri.call(rim.call(a0, 1.0), rim.call(a1, 1.0), keel.call(a1), hull)
		tri.call(rim.call(a0, 1.0), keel.call(a1), keel.call(a0), hull)
		tri.call(rim.call(a0, 1.0), rim.call(a0, 0.86), rim.call(a1, 0.86), wood)
		tri.call(rim.call(a0, 1.0), rim.call(a1, 0.86), rim.call(a1, 1.0), wood)
		tri.call(rim.call(a0, 0.86), Vector3(0, 0.02, 0), rim.call(a1, 0.86), wood)
	var ring := func(c: Vector3, r0: float, y1: float, r1: float, col: Color) -> void:
		for i in 6:
			var a0 := TAU * i / 6.0
			var a1 := TAU * (i + 1) / 6.0
			var p := [c + Vector3(cos(a0) * r0, 0, sin(a0) * r0), c + Vector3(cos(a1) * r0, 0, sin(a1) * r0), c + Vector3(cos(a1) * r1, y1, sin(a1) * r1), c + Vector3(cos(a0) * r1, y1, sin(a0) * r1)]
			tri.call(p[0], p[2], p[1], col)
			tri.call(p[0], p[3], p[2], col)
	ring.call(Vector3(-0.30, 0.10, 0), 0.016, 0.34, 0.013, wood)
	ring.call(Vector3(-0.30, 0.40, 0), 0.045, 0.11, 0.075, Color(1, 1, 1, 1))
	ring.call(Vector3(-0.30, 0.51, 0), 0.095, 0.05, 0.01, wood)
	return st.commit()

func _boats() -> void:
	var hull := boat_mesh()
	var lm := _float_mat("lantern")
	var gm := _float_mat("lantern_glow")
	gm.render_priority = 2
	var flat := PlaneMesh.new()
	flat.size = Vector2(1, 1)
	flat.subdivide_depth = 1
	var all := AABB(Vector3(70, -1, 0), Vector3(20, 3, 100))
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
	var d := Color(clock, y, rng.randf_range(-1.0, 1.0), rng.randf())
	for mm: MultiMesh in [boats, glows]:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) if mm == boats else Basis(), Vector3(80, WATER_Y, 50)))
		mm.set_instance_color(i, Color(c.r, c.g, c.b, 1.0))
		mm.set_instance_custom_data(i, d)

## Boats that have reached the bay stay there, so by the end it is full of lamps.
func _moor(c: Color) -> void:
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
