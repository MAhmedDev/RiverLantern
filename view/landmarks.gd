class_name Landmarks extends Node3D
## The places that tell you where you are: eleven corners of the city, the aqueduct where the harbour channel starts, bridges, the
## yards of both pizzerias, and what stands around the boss pits. Everything here stands on ground nobody can walk on; spot() moves
## a piece if the map ever changes under it.

static var _mesh: Dictionary = {}
static var mat: ShaderMaterial

## key, where, which way it faces (degrees, -90 = toward the camera), room it needs, height of the terrace under it
const HOMES := [
	["funicular", Vector2(53, 24.5), -84.0, 3.4], ["friggitoria", Vector2(33, 28), -72.0, 2.8], ["limonata", Vector2(106.5, 24), -98.0, 2.9], ["campanile", Vector2(126.5, 28), -104.0, 2.2],
	["castle", Vector2(33, 71.5), -78.0, 3.1], ["boat0", Vector2(53, 77), -76.0, 3.6], ["majolica", Vector2(126, 71.5), -100.0, 3.3], ["boat1", Vector2(106, 77), -104.0, 3.6],
	["lighthouse", Vector2(70.5, 60.5), -60.0, 2.3], ["presepe", Vector2(90.5, 22), -95.0, 3.2], ["cornicello", Vector2(89.5, 60.5), -110.0, 2.5]]
const COURT := [["lava0", Vector2(72.5, 21.5), 10.0], ["lava1", Vector2(87.6, 21.0), 80.0], ["lava2", Vector2(71.5, 37.0), 200.0], ["lava0", Vector2(88.2, 37.0), 130.0], ["lava1", Vector2(74.2, 39.8), 30.0], ["lava2", Vector2(86.0, 40.5), 20.0]]
const GARDEN := [["quay0", Vector2(73.5, 62.5), -60.0], ["quay1", Vector2(87.0, 63.5), -120.0], ["quay1", Vector2(72.8, 77.0), -40.0], ["quay0", Vector2(87.8, 78.0), 200.0]]
const MOORED := [["boat0", Vector2(24, 99.5), -78.0], ["boat1", Vector2(47, 101.5), -100.0], ["boat1", Vector2(73, 100.5), -64.0], ["boat0", Vector2(86, 101.5), -112.0], ["boat1", Vector2(120, 99.2), -84.0], ["boat0", Vector2(139, 102.0), -60.0]]
const BRIDGES := [12.0, 50.0, 88.0]
const SOURCE := Vector2(80, 5.4)

var bobbing: Array[MeshInstance3D] = []       # boats on the water
var sides: Array = [[], []]    # what goes dark when a side loses its Great Oven
var clearings: Array = []      # [where, radius]: no houses here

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
	else:
		Sculpts.shade(mi)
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
		clearings.append([spot(map, h[1], h[3]), h[3], 0.2, h])
	for h: Array in COURT + GARDEN:
		clearings.append([spot(map, h[1], 1.0), 1.4, 0.2, h])
	clearings.append([SOURCE + Vector2(0, -1.0), 8.0, -1.0, null])

func build(ground: Callable) -> void:
	for c: Array in clearings:
		if c[3] == null:
			continue
		put(c[3][0], c[0], ground.call(c[0]) - 0.02, c[3][2])
	for m: Array in MOORED:
		bobbing.append(put(m[0], m[1], -1.36, m[2]))
	put("source", SOURCE, -0.10, -90.0)
	for y: float in BRIDGES:
		for s: float in [-1.0, 1.0]:
			put("kerb", Vector2(80, y + s * 3.0), 0.0, 90.0, Vector3(1.45, 1, 1)).set_instance_shader_parameter("mossy", 0.6)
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

func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in bobbing.size():
		bobbing[i].position.y = -1.36 + 0.05 * sin(t * 1.1 + i * 2.0)
		bobbing[i].rotation.x = 0.035 * sin(t * 0.9 + i * 1.3)

func set_power(team: int, k: float) -> void:
	for m: MeshInstance3D in sides[team]:
		m.set_instance_shader_parameter("power", k)
