extends SceneTree
## What the graphics card is asked to draw from a few places on the map: triangles and draw calls, in the picture and in the shadows.
## Needs no graphics card, because it counts instead of timing. A minute or so on a virtual screen.
## tools/screen.sh godot --path . --resolution 320x180 --audio-driver Dummy -s tools/draw_count.gd -- [natale=0/1] [quality=1]
const SPOTS := {"middle": Vector2(80, 50), "our oven": Vector2(16, 50), "top lane": Vector2(57, 20), "seafront": Vector2(66, 86), "far mid": Vector2(104, 46), "corner": Vector2(130, 84), "east steps": Vector2(110, 22)}

func _initialize() -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	main.opts = {"seed": "3"}
	root.add_child(main)
	for i in 3:
		await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("quality="):
			main.settings.quality = int(a.get_slice("=", 1))
	while main.menu == null:              # the portraits are taken first
		await process_frame
	main.start(true)
	for i in 3:
		await process_frame
	var v: MatchView = main.match_view
	while v.world.t < 60.0:
		v.world.step()
	v.world.events.clear()
	v.intro = 0.0
	v.paused = true
	var vp := root.get_viewport_rid()
	var all := [0, 0, 0, 0]
	for k: String in SPOTS:
		v.locked = false
		v.focus = SPOTS[k]
		v.zoom = 25.0
		for i in 3:
			v.focus = SPOTS[k]
			await process_frame
		await RenderingServer.frame_post_draw
		var n: Array[int] = []
		for pass_: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			for what: int in [RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]:
				n.append(RenderingServer.viewport_get_render_info(vp, pass_, what))
		for i in 4:
			all[i] += n[i]
		print("COUNT %-11s %8d triangles %5d calls   shadows %8d triangles %5d calls" % [k, n[0], n[1], n[2], n[3]])
	print("COUNT %-11s %8d triangles %5d calls   shadows %8d triangles %5d calls" % ["mean", all[0] / SPOTS.size(), all[1] / SPOTS.size(), all[2] / SPOTS.size(), all[3] / SPOTS.size()])
	quit()
