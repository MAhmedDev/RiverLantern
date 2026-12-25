class_name Landmarks extends Node3D
## The places that tell you where you are: ten homes, the dam where the river starts, bridges, both gates, and what stands around
## the boss pits. Everything here stands on ground nobody can walk on; spot() moves a piece if the map ever changes under it.

static var _mesh: Dictionary = {}
static var mat: ShaderMaterial

## key, where, which way it faces (degrees, -90 = toward the camera), room it needs, height of the terrace under it
const HOMES := [
	["mill", Vector2(53, 24.5), -72.0, 3.4, 0.7], ["kiln", Vector2(33, 28), -75.0, 3.3, 0.6], ["window", Vector2(106.5, 24), -98.0, 3.2, 0.7], ["weather", Vector2(126.5, 28), -108.0, 2.6, 0.7],
	["stagtree", Vector2(33, 71.5), -80.0, 2.4, 0.6], ["butts", Vector2(53, 77), -76.0, 3.6, 0.35], ["bell", Vector2(126, 71.5), -58.0, 3.2, 0.35], ["boat", Vector2(106, 77), -104.0, 3.6, 0.35],
	["lamphouse", Vector2(70.5, 60.5), -60.0, 2.8, 0.5], ["briar", Vector2(90.5, 22), -95.0, 3.4, 0.5]]
const COURT := [["pillar0", Vector2(72.5, 21.5), 10.0], ["pillar1", Vector2(87.6, 21.0), 80.0], ["pillar2", Vector2(71.5, 37.0), 200.0], ["pillar0", Vector2(88.2, 37.0), 130.0], ["pillar1", Vector2(74.2, 39.8), 30.0], ["pillar2", Vector2(86.0, 40.5), 20.0]]
const GARDEN := [["lotus", Vector2(73.5, 62.5), 0.0], ["lotus", Vector2(87.0, 63.5), 60.0], ["lotus", Vector2(72.8, 77.0), 25.0], ["lotus", Vector2(87.8, 78.0), 80.0]]
const BRIDGES := [12.0, 50.0, 88.0]
const SOURCE := Vector2(80, 5.4)

var spinners: Array = []       # [node, axis, turns per second]
var sides: Array = [[], []]    # what goes dark when a side loses its Great Lantern
var clearings: Array = []      # [where, radius]: no trees here

static func mesh(key: String) -> ArrayMesh:
	if _mesh.has(key):
		return _mesh[key]
	var f := FileAccess.open("res://art/landmarks/%s.bin" % key, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var n := int(head.verts)
	var floats := func(c: int) -> PackedFloat32Array: return f.get_buffer(n * c * 4).to_float32_array()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = Sculpts._v3(floats.call(3))
	arr[Mesh.ARRAY_NORMAL] = Sculpts._v3(floats.call(3))
	var c: PackedFloat32Array = floats.call(4)
	var col := PackedColorArray()
	col.resize(n)
	for i in n:
		col[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = Sculpts._v2(floats.call(2))
	arr[Mesh.ARRAY_TEX_UV2] = Sculpts._v2(floats.call(2))
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(int(head.tris) * 12).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mesh[key] = m
	return m

static func material() -> ShaderMaterial:
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load("res://view/landmark.gdshader")
		for t: Array in [["rock_a", "rock_albedo"], ["rock_n", "rock_normal"], ["metal_n", "metal_normal"], ["bark_n", "bark_normal"], ["noise_tex", "noise"]]:
			mat.set_shader_parameter(t[0], Scenery.tex(t[1]))
	return mat

func put(key: String, p: Vector2, y: float, yaw: float, size := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(key)
	mi.material_override = material()
	mi.position = Vector3(p.x, y, p.y)
	mi.rotation_degrees.y = yaw
	mi.scale = size
	if key.begins_with("wall") or key == "kerb":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## The nearest place to p where a round thing of radius r fits without touching ground people walk on.
static func spot(map: GameMap, p: Vector2, r: float) -> Vector2:
	var best := p
	var bd := INF
	for y in range(-8, 9):
		for x in range(-8, 9):
			var q := p + Vector2(x, y) * 0.5
			var ok := true
			for i in 13:
				var e := q + (Vector2.from_angle(TAU * i / 12.0) * r if i < 12 else Vector2.ZERO)
				if e.x >= 0 and e.y >= 0 and e.x < GameMap.W and e.y < GameMap.H and map.walkable(e):
					ok = false
					break
			if ok and q.distance_to(p) < bd:
				bd = q.distance_to(p)
				best = q
	if bd == INF:
		push_warning("No room for a landmark near %s" % p)
	return best

## Decides where everything goes. Runs before the ground is sculpted, so terraces can be cut for it.
func plan(map: GameMap) -> void:
	for h: Array in HOMES:
		clearings.append([spot(map, h[1], h[3]), h[3], h[4], h])
	for h: Array in COURT + GARDEN:
		clearings.append([spot(map, h[1], 1.0), 1.4, 0.15, h])
	clearings.append([SOURCE + Vector2(0, -1.0), 8.0, -1.0, null])

func build(ground: Callable) -> void:
	for c: Array in clearings:
		if c[3] == null:
			continue
		var key: String = c[3][0]
		var m := put(key, c[0], ground.call(c[0]) - 0.02, c[3][2])
		match key:
			"mill":
				var sails := put("mill_sails", Vector2.ZERO, 0, 0)
				sails.reparent(m, false)
				sails.position = Vector3(2.45, 5.62, 0)
				spinners.append([sails, Vector3.RIGHT, 0.045])
			"weather":
				var cups := put("weather_cups", Vector2.ZERO, 0, 0)
				cups.reparent(m, false)
				cups.position = Vector3(1.45, 6.75, -1.45)
				spinners.append([cups, Vector3.UP, 0.7])
	put("source", SOURCE, -0.10, -90.0)
	for y: float in BRIDGES:
		for s: float in [-1.0, 1.0]:
			put("kerb", Vector2(80, y + s * 3.2), 0.0, 90.0, Vector3(1.45, 1, 1)).set_instance_shader_parameter("mossy", 0.25)
	for team in 2:
		var f := func(p: Vector2) -> Vector2: return p if team == 0 else GameMap.mirror(p)
		sides[team].append(put("gate%d" % team, f.call(Vector2(-3.6, 46.5)), 0.1, -48.0 if team == 0 else -132.0))
		# The wall follows the edge of the base. Each stretch carries a lamp at its far end.
		var line := [Vector2(9.6, 31.6), Vector2(6.6, 33.2), Vector2(3.6, 35.0), Vector2(1.0, 37.4), Vector2(1.0, 40.6), Vector2(1.0, 43.8), Vector2(1.0, 47.0), Vector2(1.0, 50.2), Vector2(1.0, 53.4), Vector2(1.0, 56.6), Vector2(1.0, 59.8), Vector2(1.0, 62.6), Vector2(3.6, 65.0), Vector2(6.6, 66.9), Vector2(9.8, 68.3)]
		for i in line.size() - 1:
			var a: Vector2 = f.call(line[i])
			var b: Vector2 = f.call(line[i + 1])
			var d := b - a
			sides[team].append(put("wall%d" % team, (a + b) * 0.5, 0.0, 90.0 - rad_to_deg(d.angle()), Vector3(1, 1, d.length() / 3.2)))

func _process(dt: float) -> void:
	for s: Array in spinners:
		(s[0] as Node3D).rotate_object_local(s[1], TAU * s[2] * dt)

func set_power(team: int, k: float) -> void:
	for m: MeshInstance3D in sides[team]:
		m.set_instance_shader_parameter("power", k)
