class_name Paving extends MeshInstance3D
## What lies on the streets: drawings in chalk, manhole covers, gutters. Only to look at. One mesh, one draw call.
const PER_ROW := 4
const ROWS := 3
var scn: Scenery
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var taken: Array[Vector3] = []        # x, z and radius of what is already there

func build(s: Scenery) -> void:
	scn = s
	rng.seed = 33
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# ironwork first: covers out in the street, gutters along the kerbs
	if s.map.town == "naples":      # the other two have no drains to cover
		_scatter(26, 0.52, 0.9, 13.0, [8, 9, 8, 9, 11], true)
		_scatter(20, 0.46, 0.55, 12.0, [10], true)
	_scatter(24, 1.15, 1.5, 11.0, [0, 1, 2, 3, 4, 5, 6, 7] if s.map.town == "naples" else [0, 1, 2, 3, 4, 5, 6], false)      # the last one is the volcano
	mesh = st.commit()
	material_override = Fx.shader_mat("paving")
	(material_override as ShaderMaterial).set_shader_parameter("sheet", preload("res://art/chalk.png"))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Puts `n` of these on open, level street with `room` to spare on every side and at least `apart` between two of a kind.
func _scatter(n: int, half: float, room: float, apart: float, cells: Array, iron: bool) -> void:
	var mine: Array[Vector2] = []
	var i := 0
	for go in 4000:
		if mine.size() >= n:
			return
		var p := Vector2(rng.randf_range(6.0, GameMap.W - 6.0), rng.randf_range(5.0, GameMap.H - 7.0))
		if not _open(p, room) or mine.any(func(q: Vector2) -> bool: return q.distance_to(p) < apart) or taken.any(func(q: Vector3) -> bool: return Vector2(q.x, q.y).distance_to(p) < q.z + half):
			continue
		mine.append(p)
		taken.append(Vector3(p.x, p.y, half))
		# Chalk is drawn to be read from the south, more or less, which is where the camera is
		_lay(p, half, rng.randf_range(-0.45, 0.45) if not iron else rng.randf() * TAU, cells[i % cells.size()], iron)
		i += 1

func _open(p: Vector2, room: float) -> bool:
	if minf(p.distance_to(scn.map.mountain_pit), p.distance_to(scn.map.siren_pit)) < 10.0:
		return false
	if scn.map.town != "naples" and range(3).all(func(l: int) -> bool: return scn.map.lane_dist(l, p) > 3.0):       # nobody draws on clay
		return false
	for k in 9:
		var q := p + (Vector2.from_angle(k * TAU / 8.0) * room if k > 0 else Vector2.ZERO)
		var h := scn.height_at(q)
		if scn.dist_at(q) > 0.05 or h < -0.03 or h > 0.10:
			return false
	return true

func _lay(p: Vector2, half: float, yaw: float, cell: int, iron: bool) -> void:
	const N := 4                    # a small grid, so that it follows the ground
	@warning_ignore("integer_division")
	var from := Vector2(cell % PER_ROW, cell / PER_ROW)
	var at := func(x: int, y: int) -> void:
		var u := Vector2(float(x) / N, float(y) / N)
		var q := p + ((u - Vector2(0.5, 0.5)) * 2.0 * half).rotated(yaw)
		st.set_normal(Vector3.UP)
		st.set_uv((from + u.clampf(0.004, 0.996)) / Vector2(PER_ROW, ROWS))
		st.set_uv2(Vector2(1.0 if iron else 0.0, 0.0))
		st.add_vertex(Vector3(q.x, maxf(scn.height_at(q), -0.02) + (0.030 if iron else 0.025), q.y))
	for y in N:
		for x in N:
			for c: Array in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
				at.call(x + c[0], y + c[1])
