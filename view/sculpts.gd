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

## Numbers from a model file, `width` for each of its n points. The browser version keeps them in 16 bits (see tools/web_project.py).
static func floats(f: FileAccess, head: Dictionary, n: int, width: int) -> PackedByteArray:
	if not head.get("half", false):
		return f.get_buffer(n * width * 4)
	var im := Image.create_from_data(n, width, false, Image.FORMAT_RH, f.get_buffer(n * width * 2))      # images know how to do this quickly
	im.convert(Image.FORMAT_RF)
	return im.get_data()

static func data(key: String) -> Dictionary:
	if _cache.has(key):
		return _cache[key]
	var f := FileAccess.open("res://art/heroes/%s.bin" % key, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var n := int(head.verts)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = floats(f, head, n, 3).to_vector3_array()
	arr[Mesh.ARRAY_NORMAL] = floats(f, head, n, 3).to_vector3_array()
	arr[Mesh.ARRAY_COLOR] = floats(f, head, n, 4).to_color_array()
	arr[Mesh.ARRAY_TEX_UV] = floats(f, head, n, 2).to_vector2_array()
	arr[Mesh.ARRAY_TEX_UV2] = floats(f, head, n, 2).to_vector2_array()
	arr[Mesh.ARRAY_CUSTOM0] = floats(f, head, n, 4).to_float32_array()
	arr[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array()
	arr[Mesh.ARRAY_WEIGHTS] = floats(f, head, n, 4).to_float32_array()
	arr[Mesh.ARRAY_INDEX] = f.get_buffer(int(head.tris) * 12).to_int32_array()
	var m := ArrayMesh.new()
	var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {} if key.ends_with("_hi") else lods(arr, format), format)
	_cache[key] = {"mesh": m, "bones": head.bones, "ink": head.get("ink", [])}
	return _cache[key]

## Simpler versions of a mesh, which the engine takes, in the picture and in the shadows, where the difference is smaller than a pixel.
## Heroes halve at the usual zoom. Towers, landmarks and kitchen hands gain nothing: their first step is already off by 3 to 10 cm.
static func lods(arr: Array, format: int) -> Dictionary:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", format)
	im.generate_lods(25.0, 60.0, [])
	var out := {}
	for i in mini(4, im.get_surface_lod_count(0)):
		out[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
	return out

static var _shades: Dictionary = {}               # mesh -> its stand-in
static var _waiting: Array[MeshInstance3D] = []

## For things that stand still: the shadow is cast by a plain stand-in with a quarter of the triangles. A shadow does not show bricks.
## The stand-ins are made by cast_shades(), all together.
static func shade(mi: MeshInstance3D) -> void:
	var dark := MeshInstance3D.new()
	dark.name = "shade"
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(dark)
	_waiting.append(dark)

static func cast_shades() -> void:
	if _waiting.is_empty():
		return
	_waiting = _waiting.filter(func(d: Variant) -> bool: return is_instance_valid(d))
	var todo: Array[Array] = []                    # [mesh, its arrays, the few triangles]
	for d in _waiting:
		var m: ArrayMesh = (d.get_parent() as MeshInstance3D).mesh
		if not _shades.has(m):
			_shades[m] = ArrayMesh.new()
			todo.append([m, m.surface_get_arrays(0), PackedInt32Array()])
	if not todo.is_empty():                        # half a second one after another, so they are shared out over the cores
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: _simplify(todo[i]), todo.size()))
	for t in todo:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = t[1][Mesh.ARRAY_VERTEX]
		a[Mesh.ARRAY_INDEX] = t[2]
		(_shades[t[0]] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for d in _waiting:
		d.mesh = _shades[(d.get_parent() as MeshInstance3D).mesh]
	_waiting.clear()

static func _simplify(t: Array) -> void:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, t[1])
	im.generate_lods(25.0, 60.0, [])
	var n := im.get_surface_lod_count(0)
	t[2] = im.get_surface_lod_indices(0, mini(1, n - 1)) if n > 0 else t[1][Mesh.ARRAY_INDEX]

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
		if key == "ciuccio" and b.name == "prop":
			par = sk.find_bone("head")      # his lower jaw. In the file it hangs on the right hand, like everybody's tool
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
