extends SceneTree
## What the title screen costs on this card, and which preset a first start would choose. Needs the card to itself.
## XDG_DATA_HOME=$PWD/tmp/settings_test xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --audio-driver Dummy -s tools/preset_test.gd -- [quality=1]
func _initialize() -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	main.opts = {"pick": "tamsin"}
	root.add_child(main)
	await process_frame
	while main.portraits.size() < 10 or not main._asked.is_empty() or not main._queue.is_empty():
		await process_frame
	for q in [1, 2, 0, 1]:
		main.settings.quality = q
		main.menu._set_scene()
		var ms: float = await main.measure_title()
		print("PRESET title at %s on %s: %.2f ms%s" % [root.size, ["Low", "High", "Ultra"][q], ms, "  -> a first start would choose " + ["Low", "High", "Ultra"][main.quality_for(ms)] if q == 1 else ""])
	quit()
