extends SceneTree
## Pictures of the title and the choice of hero, without waiting for the 3D title to be drawn over and over.
##   tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_menu.gd -- out=<prefix> [pick=carmela,sasa] [faces=0] [do=<Menu method>,<argument>] [at=800x400: where the pointer is]
## [keep=<folder>]: portraits and the terrace are kept there as pictures; the second run then takes a few seconds and shows the kept terrace.
func _initialize() -> void:
	var o := {"pick": "carmela"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	root.disable_3d = true
	var main: Node = load("res://view/main.tscn").instantiate()
	var kept: String = o.get("keep", "")
	var had := kept != "" and FileAccess.file_exists(kept + "/terrace.png")
	main.opts = {"seed": "4", "bare": "1"} if had or o.get("faces", "1") == "0" else {"seed": "4"}
	root.add_child(main)
	while main.menu == null or main.faces < 1.0:
		await process_frame
	if had:
		for f in DirAccess.get_files_at(kept):
			if f != "terrace.png":
				main.portraits[f.get_basename()] = ImageTexture.create_from_image(Image.load_from_file(kept + "/" + f))
		var behind := TextureRect.new()
		behind.texture = ImageTexture.create_from_image(Image.load_from_file(kept + "/terrace.png"))
		behind.set_anchors_preset(Control.PRESET_FULL_RECT)
		behind.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var under := CanvasLayer.new()
		under.layer = -5
		under.add_child(behind)
		root.add_child(under)
	elif kept != "":
		DirAccess.make_dir_recursive_absolute(kept)
		for k: String in main.portraits:
			(main.portraits[k] as ImageTexture).get_image().save_png("%s/%s.png" % [kept, k])
		main.menu.visible = false
		main.menu.scene.show_hero(o.pick.get_slice(",", 0))
		root.disable_3d = false
		for i in 14:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(kept + "/terrace.png")
		main.menu.visible = true
		root.disable_3d = true
	if o.has("at"):
		var p: PackedStringArray = o.at.split("x")
		Ui.finger = Vector2(float(p[0]), float(p[1]))
	if o.has("do"):
		var d: PackedStringArray = o.do.split(",")
		main.menu.callv(d[0], Array(d.slice(1)))
	for k: String in o.pick.split(","):
		main.settings.hero = k
		await process_frame
		root.disable_3d = kept != ""
		for i in int(o.get("wait", "3" if kept != "" else "14")):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s.png" % [o.out, k])
		root.disable_3d = true
	quit()
