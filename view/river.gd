class_name River extends Node3D
## The river and everything on it: water, the falls it starts from, lily pads, and the paper lanterns that carry away every light
## that goes out. A fallen hero sets three lanterns on the water in its side's colour, a fallen tower seven.
const WATER_Y := -0.16
const MOST := 120              # lanterns on the water at once; the oldest make room
const AMBIENT := 16            # cream ones that are always there
const PER_HERO := 3
const PER_TOWER := 7
const CREAM := Color(1.0, 0.80, 0.52)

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
	_sheet(Vector2(64, 26), Vector3(80, WATER_Y, 110))
	_falls()
	_pads()
	_lanterns()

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

# ---------------------------------------------------------------- Mother Mire's garden

func _pads() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	for i in n:       # a round leaf with one notch, its rim turned up a little
		var a0 := 0.22 + (TAU - 0.44) * i / n
		var a1 := 0.22 + (TAU - 0.44) * (i + 1) / n
		for v: Array in [[0.0, 0.0], [a0, 1.0], [a1, 1.0]]:
			st.set_uv(Vector2(cos(v[0]), sin(v[0])) * float(v[1]))
			st.set_normal(Vector3(cos(v[0]) * -0.25 * float(v[1]), 1, sin(v[0]) * -0.25 * float(v[1])).normalized())
			st.add_vertex(Vector3(cos(v[0]) * float(v[1]), 0.035 * float(v[1]), sin(v[0]) * float(v[1])))
	var spots := []
	for i in 400:
		var a := rng.randf() * TAU
		var d := 3.6 + 4.2 * sqrt(rng.randf())
		var p := GameMap.SIREN_PIT + Vector2(cos(a), sin(a)) * d
		var r := rng.randf_range(0.24, 0.62)
		if absf(p.x - 80.0) < 2.3 and absf(p.y - GameMap.SIREN_PIT.y) > 4.0:      # leave the current open
			continue
		if spots.all(func(o: Array) -> bool: return p.distance_to(o[0]) > (r + float(o[1])) * 0.86):
			spots.append([p, r])
		if spots.size() >= 58:
			break
	var mm := _multi(st.commit(), _float_mat("pad"), spots.size(), AABB(Vector3(70, -1, 60), Vector3(20, 2, 20)))
	for i in spots.size():
		var r: float = spots[i][1]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * r), Vector3(spots[i][0].x, WATER_Y + 0.012 + 0.006 * (i % 4), spots[i][0].y)))
		mm.set_instance_color(i, Color(0.13, 0.27, 0.09).lerp(Color(0.24, 0.36, 0.10), rng.randf()).darkened(rng.randf() * 0.3))
		mm.set_instance_custom_data(i, Color(rng.randf(), 1.0 if r > 0.42 and rng.randf() < 0.4 else 0.0, 0, 0))

# ---------------------------------------------------------------- lanterns

## A folded paper lantern on a wooden float. Vertex colour alpha marks the lit paper.
static func paper_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(y0: float, r0: float, y1: float, r1: float, c0: Color, c1: Color) -> void:
		for i in 6:
			var a0 := TAU * i / 6.0
			var a1 := TAU * (i + 1) / 6.0
			var n := Vector3(cos((a0 + a1) * 0.5), (r0 - r1) / maxf(0.05, absf(y1 - y0)), sin((a0 + a1) * 0.5)).normalized()
			var q := [[Vector3(cos(a0) * r0, y0, sin(a0) * r0), c0], [Vector3(cos(a0) * r1, y1, sin(a0) * r1), c1], [Vector3(cos(a1) * r1, y1, sin(a1) * r1), c1], [Vector3(cos(a1) * r0, y0, sin(a1) * r0), c0]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_color(q[k][1])
				st.add_vertex(q[k][0])
	var wood := Color(0.30, 0.20, 0.12, 0.0)
	ring.call(-0.06, 0.24, 0.03, 0.27, wood, wood)
	ring.call(0.03, 0.27, 0.045, 0.18, wood, wood)
	ring.call(0.045, 0.185, 0.24, 0.245, Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.85))
	ring.call(0.24, 0.245, 0.44, 0.165, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.55))
	ring.call(0.44, 0.18, 0.47, 0.165, wood, wood)
	ring.call(0.46, 0.165, 0.42, 0.0, Color(1, 1, 1, 1.0), Color(1, 1, 1, 1.0))
	return st.commit()

func _lanterns() -> void:
	var paper := paper_mesh()
	var lm := _float_mat("lantern")
	var gm := _float_mat("lantern_glow")
	gm.render_priority = 2
	var flat := PlaneMesh.new()
	flat.size = Vector2(1, 1)
	flat.subdivide_depth = 1
	var all := AABB(Vector3(70, -1, 0), Vector3(20, 3, 100))
	boats = _multi(paper, lm, MOST, all)
	glows = _multi(flat, gm, MOST, all)
	var south := AABB(Vector3(50, -1, 92), Vector3(60, 3, 32))
	lake = _multi(paper, lm, MOST, south)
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

## Lanterns that have reached the Stillwater stay there, so by the end it holds everyone who fell.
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
