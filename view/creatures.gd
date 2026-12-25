class_name Creatures extends RefCounted
## Loads what tools/make_creatures.py sculpts: kitchen hands, street animals, bosses, oven towers, the Great Ovens, coffee bars, the scooter.
static var _mesh: Dictionary = {}
static var _mat: Dictionary = {}

const LOOK := {
	"melee": {"bob": 0.055, "leg_swing": 0.85, "grain": 1.6}, "ranged": {"bob": 0.045, "leg_swing": 0.7, "grain": 1.6}, "siege": {"bob": 0.02, "grain": 1.4},
	"gatto": {"beast": 1.0, "bob": 0.07, "leg_swing": 0.55}, "gabbiano": {"beast": 1.0, "bob": 0.12, "leg_swing": 0.6}, "granchio": {"beast": 1.0, "bob": 0.03, "leg_swing": 0.35},
	"siren": {"bob": 0.05, "leg_swing": 0.0, "grain": 0.6}, "mountain": {"bob": 0.10, "leg_swing": 0.45, "grain": 0.55},
	"tower": {"building": 1.0, "moss": 0.12, "grain": 0.75}, "core": {"building": 1.0, "moss": 0.08, "grain": 0.7}, "post": {"building": 1.0}, "lotto": {"building": 1.0},
	"customer": {"building": 1.0}, "p_box": {}, "sweeper": {"building": 1.0, "leg_swing": 0.1, "bob": 0.01}, "signora": {"building": 1.0, "leg_swing": 0.0, "bob": 0.0}, "panaro": {"building": 1.0}, "player": {"building": 1.0, "hip": 0.26}, "musician": {"building": 1.0, "leg_swing": 0.15, "bob": 0.03}, "zampognaro": {"building": 1.0, "leg_swing": 0.12, "bob": 0.03}, "supporter": {"building": 1.0, "leg_swing": 0.2}, "scooter": {}, "chandelier": {}, "drum": {}, "hoof": {},
	"p_cheese": {}, "p_ball": {}, "p_tomato": {}, "p_calzone": {}, "p_cutter": {}, "p_rocket": {}, "p_shard": {}, "p_writ": {}, "p_keys": {}, "p_card": {}, "p_note": {}, "p_lemon": {}, "piano": {}, "horn": {}, "haunt": {}, "pot": {}}

## Kitchen hands come in three faces each, so that a wave looks like a crew.
static func hand(kind: String, team: int, n: int) -> String:
	return "%s%d%s" % [kind, team, ["", "b", "c"][n % 3] if kind != "siege" else ""]

static func exists(key: String) -> bool:
	return FileAccess.file_exists("res://art/creatures/%s.bin" % key)

## Reads every model once (a tenth of a second), so that no first wave or boss makes a match stutter.
static func warm() -> void:
	for f: String in DirAccess.get_files_at("res://art/creatures"):
		if f.ends_with(".bin"):
			_load(f.trim_suffix(".bin"))

static func _load(key: String) -> Dictionary:
	if _mesh.has(key):
		return _mesh[key]
	var f := FileAccess.open("res://art/creatures/%s.bin" % key, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var n := int(head.verts)
	var floats := func(c: int) -> PackedFloat32Array: return f.get_buffer(n * c * 4).to_float32_array()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var pos: PackedFloat32Array = floats.call(3)
	arr[Mesh.ARRAY_VERTEX] = Sculpts._v3(pos)
	arr[Mesh.ARRAY_NORMAL] = Sculpts._v3(floats.call(3))
	var c: PackedFloat32Array = floats.call(4)
	var col := PackedColorArray()
	var rest := PackedFloat32Array()
	col.resize(n)
	rest.resize(n * 4)
	for i in n:
		col[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		for k in 3:
			rest[i * 4 + k] = pos[i * 3 + k]
	var limb: PackedFloat32Array
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = Sculpts._v2(floats.call(2))
	arr[Mesh.ARRAY_TEX_UV2] = Sculpts._v2(floats.call(2))
	limb = floats.call(4)
	for fire: Array in head.get("fires", []):          # how high each fire burns, for the shader to colour it from foot to tip
		for i in n:
			if int(limb[i * 4 + 3] + 0.005) == 7 and absf(limb[i * 4] - fire[0]) + absf(limb[i * 4 + 2] - fire[1]) < 0.001:
				rest[i * 4 + 3] = fire[2]
	arr[Mesh.ARRAY_CUSTOM0] = rest
	arr[Mesh.ARRAY_CUSTOM1] = limb
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(int(head.tris) * 12).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.custom_aabb = m.get_aabb().grow(0.6)   # limbs reach past the resting shape
	_mesh[key] = {"mesh": m, "hip": head.hip, "top": head.top}
	return _mesh[key]

static func material(key: String) -> ShaderMaterial:
	var base := key.rstrip("bc").rstrip("01") if key.begins_with("melee") or key.begins_with("ranged") else key.trim_suffix("0").trim_suffix("1")
	if not _mat.has(base):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://view/creature.gdshader")
		for t: Array in [["cloth_n", "cloth_normal"], ["metal_n", "metal_normal"], ["metal_o", "metal_orm"], ["rock_a", "rock_albedo"], ["rock_n", "rock_normal"], ["noise_tex", "noise"]]:
			sm.set_shader_parameter(t[0], Scenery.tex(t[1]))
		sm.set_shader_parameter("hip", _load(key).hip)
		var look: Dictionary = LOOK[base]
		for k: String in look:
			sm.set_shader_parameter(k, look[k])
		_mat[base] = sm
	return _mat[base]

static func spawn(key: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _load(key).mesh
	mi.material_override = material(key)
	return mi

static func top(key: String) -> float:
	return _load(key).top
