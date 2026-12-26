extends SceneTree
## Loads every script once, also the tools no other test touches: a name that is gone breaks them silently.
## godot --headless --path . -s tools/compile_test.gd
func _initialize() -> void:
	var n := 0
	var bad := 0
	for d: String in ["ai", "data", "sim", "tools", "view"]:
		for f in DirAccess.get_files_at("res://" + d):
			if f.ends_with(".gd"):
				n += 1
				var s: GDScript = load("res://%s/%s" % [d, f])
				if s == null or not s.can_instantiate():
					bad += 1
					print("FAIL %s/%s does not compile" % [d, f])
	if bad == 0:
		print("PASS all %d scripts compile" % n)
	quit()
