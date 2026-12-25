extends SceneTree
## Writes the notices that must travel with a build: Godot's own licence and those of the libraries inside it.
func _init() -> void:
	var f := FileAccess.open("res://build/LICENCES.txt", FileAccess.WRITE)
	f.store_string("RiverLantern is made with Godot Engine.\n\n" + Engine.get_license_text() + "\n\nGodot includes these libraries:\n")
	for c: Dictionary in Engine.get_copyright_info():
		f.store_string("\n" + c.name + "\n")
		for p: Dictionary in c.parts:
			f.store_string("  Copyright " + "; ".join(PackedStringArray(p.copyright)) + "\n  Licence: " + p.license + "\n")
	var all := Engine.get_license_info()
	for k: String in all:
		f.store_string("\n\n---- " + k + " ----\n\n" + all[k])
	quit()
