class_name Landmarks extends Node3D
## The places that tell you where you are: eleven corners of the city, the aqueduct where the harbour channel starts, bridges, the
## yards of both pizzerias, and what stands around the boss pits. Everything here stands on ground nobody can walk on; spot() moves
## a piece if the map ever changes under it.

static var _mesh: Dictionary = {}
static var mat: ShaderMaterial
static var _like: Dictionary = {}          # name -> the same material with a setting of its own

## homes   key, where, which way it faces (degrees, -90 = toward the camera), the room it needs
## court, garden   what stands round the two boss pits: key, where, which way
## moored  boats on the open water
const PLACES := {
	"naples": {
		"homes": [
			["funicular", Vector2(53, 24.5), -84.0, 3.4], ["friggitoria", Vector2(33, 28), -72.0, 2.8], ["limonata", Vector2(106.5, 24), -98.0, 2.9], ["campanile", Vector2(126.5, 28), -104.0, 2.2],
			["castle", Vector2(33, 71.5), -78.0, 3.1], ["boat0", Vector2(53, 77), -76.0, 3.6], ["majolica", Vector2(126, 71.5), -100.0, 3.3], ["boat1", Vector2(106, 77), -104.0, 3.6],
			["lighthouse", Vector2(70.5, 60.5), -60.0, 2.3], ["presepe", Vector2(90.5, 22), -95.0, 3.2], ["cornicello", Vector2(89.5, 60.5), -110.0, 2.5]],
		"court": [["lava0", Vector2(72.5, 21.5), 10.0], ["lava1", Vector2(87.6, 21.0), 80.0], ["lava2", Vector2(71.5, 37.0), 200.0], ["lava0", Vector2(88.2, 37.0), 130.0], ["lava1", Vector2(74.2, 39.8), 30.0], ["lava2", Vector2(86.0, 40.5), 20.0]],
		"garden": [["quay0", Vector2(73.5, 62.5), -60.0], ["quay1", Vector2(87.0, 63.5), -120.0], ["quay1", Vector2(72.8, 77.0), -40.0], ["quay0", Vector2(87.8, 78.0), 200.0]],
		"moored": [["boat0", Vector2(24, 99.5), -78.0], ["boat1", Vector2(47, 101.5), -100.0], ["boat1", Vector2(73, 100.5), -64.0], ["boat0", Vector2(86, 101.5), -112.0], ["boat1", Vector2(120, 99.2), -84.0], ["boat0", Vector2(139, 102.0), -60.0]]},
	"iquitos": {
		"homes": [
			["ironhouse", Vector2(64, 5.4), -84.0, 3.1], ["lookout", Vector2(74.5, 5.2), -70.0, 2.2], ["ironhouse", Vector2(97, 5.4), -98.0, 3.1], ["lookout", Vector2(110, 5.4), -110.0, 2.2],
			["lupuna", Vector2(70, 40), -80.0, 3.2], ["maloca", Vector2(90, 40.2), -98.0, 3.4], ["juane", Vector2(72, 59), -76.0, 2.8], ["paiche", Vector2(88.5, 59), -90.0, 2.4],
			["maloca", Vector2(17, 16), -60.0, 3.8], ["lupuna", Vector2(142.5, 16), -110.0, 4.0], ["maloca", Vector2(38, 72), -84.0, 3.4], ["juane", Vector2(121.5, 72.5), -100.0, 3.0]],
		"court": [["boa1", Vector2(72.6, 33), -40.0], ["boa1", Vector2(87.6, 33), -140.0]],
		"garden": [["boa0", Vector2(72.6, 75), -50.0], ["boa0", Vector2(87.6, 75), -130.0], ["boa1", Vector2(75, 62), -75.0], ["boa1", Vector2(85.2, 62), -105.0]],
		"moored": [["lancha", Vector2(66, 97.5), -92.0], ["lancha", Vector2(103, 99), -86.0], ["lilies0", Vector2(78, 95), 20.0], ["lilies1", Vector2(86, 96.5), 140.0], ["lilies0", Vector2(52, 96.5), 70.0], ["lilies1", Vector2(117, 95.5), 10.0], ["boat0", Vector2(38, 99.5), -78.0], ["boat1", Vector2(126, 99.2), -100.0]]},
	"kinshasa": {
		"homes": [
			["tower", Vector2(68, 43.6), -84.0, 3.6], ["shoe", Vector2(92, 43.6), -96.0, 3.4], ["robot", Vector2(63, 48.2), -70.0, 1.6], ["robot", Vector2(97, 48.2), -112.0, 1.6],
			["station", Vector2(60, 76), -88.0, 4.4], ["watertower", Vector2(71, 64), -80.0, 2.9], ["station", Vector2(100, 76), -92.0, 4.4], ["bandstand", Vector2(89, 64), -100.0, 3.2],
			["bandstand", Vector2(62, 21), -80.0, 3.4], ["hippo", Vector2(98, 21), -98.0, 2.8], ["shoe", Vector2(44, 21.6), -80.0, 3.2], ["tower", Vector2(116, 21.6), -96.0, 3.6],
			["hippo", Vector2(76, 19), -84.0, 2.4], ["robot", Vector2(84, 18.6), -96.0, 1.8], ["watertower", Vector2(18, 85), -70.0, 3.4], ["bandstand", Vector2(142, 85), -110.0, 3.6]],
		"court": [["rocks0", Vector2(70.4, 37.6), 20.0], ["rocks1", Vector2(74.6, 41.0), 130.0], ["rocks0", Vector2(89.6, 26.4), 200.0], ["rocks1", Vector2(73.0, 24.8), 60.0], ["rocks1", Vector2(89.4, 37.6), -60.0]],
		"garden": [["signal0", Vector2(74.0, 65.2), -84.0], ["signal0", Vector2(86.0, 65.2), -96.0], ["signal1", Vector2(74.2, 79.2), -70.0], ["signal1", Vector2(85.8, 79.2), -110.0]],
		"moored": [["barge", Vector2(6.5, 25.4), -96.0], ["barge", Vector2(154, 25.4), -84.0], ["hyac0", Vector2(14.5, 27.6), 20.0], ["hyac1", Vector2(12.5, 23.8), 140.0], ["hyac1", Vector2(146, 27.4), 70.0], ["hyac0", Vector2(148, 23.6), 10.0]]},
}
const SOURCE := Vector2(80, 5.4)       # Naples: the aqueduct the channel falls from

var town := "naples"
var map: GameMap
var bobbing: Array[MeshInstance3D] = []       # boats on the water
var clearings: Array = []      # [where, radius]: no houses here

static func mesh(key: String) -> ArrayMesh:
	if _mesh.has(key):
		return _mesh[key]
	var f := FileAccess.open("res://art/landmarks/%s.bin" % key, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var n := int(head.verts)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = Sculpts.floats(f, head, n, 3).to_vector3_array()
	arr[Mesh.ARRAY_NORMAL] = Sculpts.floats(f, head, n, 3).to_vector3_array()
	arr[Mesh.ARRAY_COLOR] = Sculpts.floats(f, head, n, 4).to_color_array()
	arr[Mesh.ARRAY_TEX_UV] = Sculpts.floats(f, head, n, 2).to_vector2_array()
	arr[Mesh.ARRAY_TEX_UV2] = Sculpts.floats(f, head, n, 2).to_vector2_array()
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

## The same look with its own moss or light, for everything that shares the name. Settings for each single object would be simpler, but a
## browser has room for only 256 objects with those, and the crowd needs them.
static func like(name_: String) -> ShaderMaterial:
	if not _like.has(name_):
		_like[name_] = material().duplicate()
	return _like[name_]

## Every landmark material there is, for what changes them all.
static func materials() -> Array:
	return [material()] + _like.values()

func put(key: String, p: Vector2, y: float, yaw: float, size := Vector3.ONE, look: ShaderMaterial = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(key)
	mi.material_override = look if look else material()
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
				if e.x >= 0 and e.y >= 0 and e.x < GameMap.W and e.y < GameMap.H and map.on_street(e):
					ok = false
					break
			if ok and q.distance_to(p) < bd:
				bd = q.distance_to(p)
				best = q
	if bd == INF:
		push_warning("No room for a landmark near %s" % p)
	return best

## Decides where everything goes. Runs before the ground is sculpted, so terraces can be cut for it.
func plan(map_: GameMap) -> void:
	map = map_
	town = map.town
	var here: Dictionary = PLACES[town]
	for h: Array in here.homes:
		clearings.append([spot(map, h[1], h[3]), h[3], 0.2, h])
	for h: Array in here.court + here.garden:
		clearings.append([spot(map, h[1], 1.0), 1.4, 0.2, h])
	if town == "naples":
		clearings.append([SOURCE + Vector2(0, -1.0), 8.0, -1.0, null])

func build(ground: Callable) -> void:
	for c: Array in clearings:
		if c[3] == null:
			continue
		put(c[3][0], c[0], ground.call(c[0]) - 0.02, c[3][2])
	for m: Array in PLACES[town].moored:
		bobbing.append(put(m[0], m[1], -1.36, m[2]))
	if town == "naples":
		put("source", SOURCE, -0.10, -90.0)
	like("kerb").set_shader_parameter("mossy", 0.6)
	for b: Array in map.bridges:
		for s: float in [-1.0, 1.0]:
			put("kerb", b[0] + b[1] * s * 3.0, 0.0, -90.0 * s + 90.0 - rad_to_deg(b[1].angle()), Vector3(1.45, 1, 1), like("kerb"))
	for team in 2:
		set_power(team, 1.0)
		var down := Vector2(0, map.core[0].y - 50.0)          # the walls were laid out round Naples' base
		var f := func(p: Vector2) -> Vector2: return p + down if team == 0 else GameMap.mirror(p + down)
		put("gate%d" % team, f.call(Vector2(-3.6, 46.5)), 0.1, -48.0 if team == 0 else -132.0, Vector3.ONE, like("side%d" % team))
		# The wall follows the edge of the base. Each stretch carries a lamp at its far end.
		var line := [Vector2(9.6, 31.6), Vector2(6.6, 33.2), Vector2(3.6, 35.0), Vector2(1.0, 37.4), Vector2(1.0, 40.6), Vector2(1.0, 43.8), Vector2(1.0, 47.0), Vector2(1.0, 50.2), Vector2(1.0, 53.4), Vector2(1.0, 56.6), Vector2(1.0, 59.8), Vector2(1.0, 62.6), Vector2(3.6, 65.0), Vector2(6.6, 66.9), Vector2(9.8, 68.3)]
		for i in line.size() - 1:
			var a: Vector2 = f.call(line[i])
			var b: Vector2 = f.call(line[i + 1])
			var d := b - a
			put("wall%d" % team, (a + b) * 0.5, 0.0, 90.0 - rad_to_deg(d.angle()), Vector3(1, 1, d.length() / 3.2), like("side%d" % team))

var clock := 0.0
func _process(dt: float) -> void:
	clock += dt
	var t := clock
	for i in bobbing.size():
		bobbing[i].position.y = -1.36 + 0.05 * sin(t * 1.1 + i * 2.0)
		bobbing[i].rotation.x = 0.035 * sin(t * 0.9 + i * 1.3)

## The gate and walls of a side go dark when it loses its Great Oven.
func set_power(team: int, k: float) -> void:
	like("side%d" % team).set_shader_parameter("power", k)
