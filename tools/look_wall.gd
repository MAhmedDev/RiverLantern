extends SceneTree
## A picture of the loading screen.   tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_wall.gd -- out=<file> [star=rosaria] [at=6: seconds in] [prog=0.45] [town=iquitos]
func _initialize() -> void:
	var o := {"star": "carmela", "at": "6", "prog": "0.45", "town": "naples"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	root.disable_3d = true
	LoadingScreen.show_town(o.town)
	var wall := LoadingScreen.new()
	wall.star = o.star
	root.add_child(wall)
	while not LoadingScreen.has(o.star):
		await process_frame
	for i in 60:
		await process_frame
	for i in int(float(o.at) * 30.0):
		wall.step(1.0 / 30.0) if wall.has_method("step") else await process_frame
		wall.progress = float(o.prog)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.out)
	quit()
