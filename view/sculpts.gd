class_name Sculpts extends RefCounted
## Loads the sculpted characters made by tools/make_heroes.py.
static var _cache: Dictionary = {}
static var _mat: ShaderMaterial

static var _fine: ShaderMaterial

static func material(fine := false) -> ShaderMaterial:
	if fine and _fine == null:
		_fine = material().duplicate()
		_fine.shader = load("res://view/hero.gdshader")
	if fine:
		return _fine
	if _mat == null:
		_mat = ShaderMaterial.new()
		var sh := Shader.new()   # match version: no skin glow-through, which costs a full-screen pass
		sh.code = (load("res://view/hero.gdshader") as Shader).code.replace("SSS_STRENGTH = 0.35;", "")
		_mat.shader = sh
		_mat.set_shader_parameter("cloth_n", Scenery.tex("cloth_normal"))
		_mat.set_shader_parameter("metal_n", Scenery.tex("metal_normal"))
		_mat.set_shader_parameter("metal_o", Scenery.tex("metal_orm"))
		_mat.set_shader_parameter("noise_tex", Scenery.tex("noise"))
	return _mat

static func exists(key: String) -> bool:
	return FileAccess.file_exists("res://art/heroes/%s.bin" % key)

static func data(key: String) -> Dictionary:
	if _cache.has(key):
		return _cache[key]
	var f := FileAccess.open("res://art/heroes/%s.bin" % key, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var n := int(head.verts)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var floats := func(c: int) -> PackedFloat32Array: return f.get_buffer(n * c * 4).to_float32_array()
	arr[Mesh.ARRAY_VERTEX] = _v3(floats.call(3))
	arr[Mesh.ARRAY_NORMAL] = _v3(floats.call(3))
	var c: PackedFloat32Array = floats.call(4)
	var col := PackedColorArray()
	col.resize(n)
	for i in n:
		col[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = _v2(floats.call(2))
	arr[Mesh.ARRAY_TEX_UV2] = _v2(floats.call(2))
	arr[Mesh.ARRAY_CUSTOM0] = floats.call(4)
	arr[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array()
	arr[Mesh.ARRAY_WEIGHTS] = floats.call(4)
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(int(head.tris) * 12).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache[key] = {"mesh": m, "bones": head.bones, "ink": head.get("ink", [])}
	return _cache[key]

static func _v3(a: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	@warning_ignore("integer_division")
	o.resize(a.size() / 3)
	for i in o.size():
		o[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return o

static func _v2(a: PackedFloat32Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	@warning_ignore("integer_division")
	o.resize(a.size() / 2)
	for i in o.size():
		o[i] = Vector2(a[i * 2], a[i * 2 + 1])
	return o

## A skeleton with the skinned mesh attached. Bones have no rest rotation, so poses are plain local rotations.
static func spawn(key: String, fine := false) -> Skeleton3D:
	var d := data(key + ("_hi" if fine and exists(key + "_hi") else ""))
	var sk := Skeleton3D.new()
	var at: Array[Vector3] = []
	for b: Dictionary in d.bones:
		var i := sk.add_bone(b.name)
		var p := Vector3(b.at[0], b.at[1], b.at[2])
		at.append(p)
		var par := int(b.parent)
		if par >= 0:
			sk.set_bone_parent(i, par)
		sk.set_bone_rest(i, Transform3D(Basis(), p - (at[par] if par >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	var mi := MeshInstance3D.new()
	mi.name = "mesh"
	mi.mesh = d.mesh
	mi.material_override = material(fine).duplicate()
	if d.ink:
		(mi.material_override as ShaderMaterial).set_shader_parameter("ink", Color(d.ink[0], d.ink[1], d.ink[2]))
	sk.add_child(mi)
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	return sk
