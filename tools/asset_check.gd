extends SceneTree
## Fails if a texture would reach the graphics card uncompressed or without mipmaps: slow, and it shimmers. Both are the project's
## import defaults, but a texture that already has an .import file keeps whatever that file says.
## godot --headless --path . -s tools/asset_check.gd
const FINE_UNCOMPRESSED := ["noise.png"]      # drives smooth gradients, where compression blocks would show

func _init() -> void:
	var bad := 0
	var bytes := 0
	var dirs := ["res://art"]
	while dirs.size():
		var d: String = dirs.pop_back()
		for s in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + s)
		for f in ResourceLoader.list_directory(d):
			if f.get_extension() not in ["png", "webp", "jpg"]:
				continue
			var t := load(d + "/" + f) as Texture2D
			var img := t.get_image() if t else null
			if img == null:
				continue
			bytes += img.get_data_size()
			if not img.has_mipmaps() or not (img.is_compressed() or f in FINE_UNCOMPRESSED):
				print("FAIL  texture %s/%s: %s" % [d, f, "no mipmaps" if not img.has_mipmaps() else "not compressed"])
				bad += 1
	print("%s  textures, %.0f MB in all" % ["FAIL" if bad else "PASS", bytes / 1048576.0])
	quit(bad)
