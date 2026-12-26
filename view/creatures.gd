class_name Creatures extends RefCounted
## Loads what tools/make_creatures.py sculpts: kitchen hands, street animals, bosses, oven towers, the Great Ovens, coffee bars, the scooter.
## People who look different in every city: name-iquitos is who does that in Iquitos.
const NATIVES := ["sweeper", "signora", "player", "musician", "supporter", "strillone", "kid_a", "kid_b", "taxi", "customer"]
static var town := "naples"
static var _mesh: Dictionary = {}
static var _mat: Dictionary = {}

const LOOK := {
	"melee": {"bob": 0.055, "leg_swing": 0.85, "grain": 1.6}, "ranged": {"bob": 0.045, "leg_swing": 0.7, "grain": 1.6}, "siege": {"bob": 0.02, "grain": 1.4},
	"gatto": {"beast": 1.0, "bob": 0.07, "leg_swing": 0.55}, "gabbiano": {"beast": 1.0, "bob": 0.12, "leg_swing": 0.6}, "granchio": {"beast": 1.0, "bob": 0.03, "leg_swing": 0.35},
	"siren": {"bob": 0.05, "leg_swing": 0.0, "grain": 0.6}, "mountain": {"bob": 0.10, "leg_swing": 0.45, "grain": 0.55},
	"tigrillo": {"beast": 1.0, "bob": 0.07, "leg_swing": 0.55}, "lobo": {"beast": 1.0, "bob": 0.08, "leg_swing": 0.60}, "motelo": {"beast": 1.0, "bob": 0.02, "leg_swing": 0.30},
	"yacumama": {"beast": 1.0, "bob": 0.04, "leg_swing": 0.0, "grain": 0.6}, "isla": {"beast": 1.0, "bob": 0.04, "leg_swing": 0.32, "grain": 0.6}, "goat": {"beast": 1.0, "bob": 0.08, "leg_swing": 0.60}, "shoebill": {"beast": 1.0, "bob": 0.05, "leg_swing": 0.45}, "pangolin": {"beast": 1.0, "bob": 0.05, "leg_swing": 0.45},
	"mokele": {"beast": 1.0, "bob": 0.04, "leg_swing": 0.0, "grain": 0.6}, "engine": {"beast": 1.0, "bob": 0.05, "leg_swing": 0.30, "grain": 0.6}, "minibus": {}, "buspark": {"building": 1.0}, "busload": {"building": 1.0, "leg_swing": 0.0, "bob": 0.02},
	"mototaxi": {}, "motopark": {"building": 1.0}, "aboard": {"building": 1.0, "leg_swing": 0.0, "bob": 0.02},
	"tower": {"building": 1.0, "moss": 0.12, "grain": 0.75}, "core": {"building": 1.0, "moss": 0.08, "grain": 0.7}, "post": {"building": 1.0}, "lotto": {"building": 1.0},
	"baker": {"building": 1.0, "leg_swing": 0.7, "bob": 0.03}, "customer": {"building": 1.0}, "taxi": {"building": 1.0}, "p_box": {}, "p_whistle": {}, "p_wave": {}, "p_parcel": {}, "p_rose": {}, "p_heart": {}, "p_spout": {}, "p_lick": {}, "p_tongue": {}, "p_news": {}, "p_coat": {}, "p_paw": {}, "p_reach": {}, "lights": {}, "lamp_r": {}, "lamp_a": {}, "lamp_g": {}, "zebra": {}, "glove": {}, "sweeper": {"building": 1.0, "leg_swing": 0.1, "bob": 0.01}, "signora": {"building": 1.0, "leg_swing": 0.0, "bob": 0.0}, "panaro": {"building": 1.0}, "player": {"building": 1.0, "hip": 0.26}, "musician": {"building": 1.0, "leg_swing": 0.15, "bob": 0.03}, "zampognaro": {"building": 1.0, "leg_swing": 0.12, "bob": 0.03}, "supporter": {"building": 1.0, "leg_swing": 0.2}, "scooter": {}, "strillone": {"building": 1.0, "leg_swing": 0.0, "bob": 0.02}, "tourist": {"building": 1.0, "leg_swing": 0.0, "bob": 0.01}, "kid": {"building": 1.0, "leg_swing": 0.95, "bob": 0.10}, "parked": {"building": 1.0}, "riders": {"building": 1.0, "leg_swing": 0.0, "bob": 0.025}, "chandelier": {}, "drum": {}, "hoof": {},
	"p_cheese": {}, "p_ball": {}, "p_tomato": {}, "p_calzone": {}, "p_cutter": {}, "p_rocket": {}, "p_shard": {}, "p_writ": {}, "p_keys": {}, "p_card": {}, "p_note": {}, "p_lemon": {}, "coatman": {"building": 1.0}, "brick": {}, "p_mozzarella": {}, "p_anchovies": {}, "p_clams": {}, "piano": {}, "horn": {}, "haunt": {}, "pot": {}}

## Kitchen hands come in three faces each, so that a wave looks like a crew.
static func hand(kind: String, team: int, n: int) -> String:
	return "%s%d%s" % [kind, team, ["", "b", "c"][n % 3] if kind != "siege" else ""]

static func exists(key: String) -> bool:
	return FileAccess.file_exists("res://art/creatures/%s.bin" % key)

## Reads every model once (a tenth of a second), so that no first wave or boss makes a match stutter.
static func warm() -> void:
	var foreign := TownWords.models_elsewhere(town)
	for f: String in DirAccess.get_files_at("res://art/creatures"):
		if f.ends_with(".bin") and (not f.contains("-") or f.ends_with("-%s.bin" % town)) and not foreign.has(f.trim_suffix(".bin")):
			_load(f.trim_suffix(".bin"))

## Every model that warm() has read.
static func keys() -> Array:
	return _mesh.keys()

static func _load(key: String) -> Dictionary:
	if _mesh.has(key):
		return _mesh[key]
	var f := FileAccess.open("res://art/creatures/%s.bin" % key, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var n := int(head.verts)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = Sculpts.floats(f, head, n, 3).to_vector3_array()
	arr[Mesh.ARRAY_NORMAL] = Sculpts.floats(f, head, n, 3).to_vector3_array()
	arr[Mesh.ARRAY_COLOR] = Sculpts.floats(f, head, n, 4).to_color_array()
	arr[Mesh.ARRAY_TEX_UV] = Sculpts.floats(f, head, n, 2).to_vector2_array()
	arr[Mesh.ARRAY_TEX_UV2] = Sculpts.floats(f, head, n, 2).to_vector2_array()
	arr[Mesh.ARRAY_CUSTOM1] = Sculpts.floats(f, head, n, 4).to_float32_array()
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(int(head.tris) * 12).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	m.custom_aabb = m.get_aabb().grow(0.6)   # limbs reach past the resting shape
	_mesh[key] = {"mesh": m, "hip": head.hip, "top": head.top, "fires": head.get("fires", [])}
	return _mesh[key]

static var _still: Dictionary = {}        # the same materials without settings for each single object
static var _plain: Shader

## For what never strikes, walks or gets hurt. A browser has room for only 256 objects with settings of their own, so those are for the others.
static func still(key: String) -> ShaderMaterial:
	var own := material(key)
	if not _still.has(own):
		if _plain == null:
			_plain = Shader.new()
			_plain.code = own.shader.code.replace("instance uniform", "uniform")
		var sm: ShaderMaterial = own.duplicate()
		sm.shader = _plain
		_still[own] = sm
	return _still[own]

static func material(key: String) -> ShaderMaterial:
	key = key.get_slice("-", 0)
	var base := key.get_slice("_", 0) if key.begins_with("riders_") or key.begins_with("scooter_") or key.begins_with("kid_") or key.begins_with("parked") or key.begins_with("mototaxi") or key.begins_with("motopark") or key.begins_with("aboard_") or key.begins_with("minibus") or key.begins_with("buspark") or key.begins_with("busload_") else key.rstrip("bc").rstrip("01") if key.begins_with("melee") or key.begins_with("ranged") else key.trim_suffix("0").trim_suffix("1")
	if not _mat.has(base):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://view/creature.gdshader")
		for t: Array in [["cloth_n", "cloth_normal"], ["metal_n", "metal_normal"], ["metal_o", "metal_orm"], ["rock_a", "rock_albedo"], ["rock_n", "rock_normal"], ["noise_tex", "noise"]]:
			sm.set_shader_parameter(t[0], Scenery.tex(t[1]))
		sm.set_shader_parameter("hip", _load(key).hip)
		var fires := PackedVector3Array()          # where each fire stands and how high it burns, for the shader to colour it from foot to tip
		for fire: Array in _load(key).fires:
			fires.append(Vector3(fire[0], fire[1], fire[2]))
		fires.resize(6)
		sm.set_shader_parameter("fires", fires)
		var look: Dictionary = LOOK[base]
		for k: String in look:
			sm.set_shader_parameter(k, look[k])
		_mat[base] = sm
	return _mat[base]

static func spawn(key: String, never_moves := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _load(key + "-" + town if town != "naples" and key in NATIVES else key).mesh
	mi.material_override = still(key) if never_moves else material(key)
	return mi

## How high its tallest fire burns.
static func flame(key: String) -> float:
	var most := 0.0
	for f: Array in _load(key).fires:
		most = maxf(most, f[2])
	return most

static func top(key: String) -> float:
	return _load(key).top
