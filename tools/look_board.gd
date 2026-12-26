extends SceneTree
## Pictures of the scoreboard in one run: during a match (with toppings still to choose), in practice, and at the end; also the panels in three sizes, and the settings.
## tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/look_board.gd -- hero=gaetano seed=3 skip=900 quality=0 out=/folder
func _initialize() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.match_view == null or main.match_view.world.t < float(main.opts.get("skip", "0")):
		await process_frame
	var v: MatchView = main.match_view
	var hud: Hud = v.hud
	v.intro = 0.0
	v.paused = true
	v.me.picks = 1
	v.me.offered = Toppings.offers(v.me, v.world.luck)
	for h in v.world.heroes:                  # an ally whose fourth ability is ready
		if h.team == v.my_team and h != v.me and h.alive:
			h.ranks[3] = maxi(1, h.ranks[3])
			h.cd[3] = 0.0
			break
	for k: int in [100, 80, 70]:              # the panels at the edges, in three sizes
		main.settings.hud = k
		await _snap(out + "/hud_%d.png" % k)
	main.settings.hud = 80
	hud.menu_open = true
	for i in 4:
		SettingsPage.tab = i
		await _snap(out + "/settings_%d.png" % i)
	hud.menu_open = false
	hud.show_board = true
	await _snap(out + "/mid.png")
	var all := v.world.heroes.duplicate()
	v.world.heroes.assign(all.filter(func(h: Unit) -> bool: return h == v.me or h.role in (["support"] if h.team == v.my_team else ["steps", "mid", "carry"])))
	await _snap(out + "/practice.png")
	v.world.heroes.assign(all)
	hud.show_board = false
	v.world.winner = v.my_team
	hud.show_result(true)
	hud.curtain = 0.0
	hud.scores = true
	await _snap(out + "/end.png")
	quit()

func _snap(path: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
