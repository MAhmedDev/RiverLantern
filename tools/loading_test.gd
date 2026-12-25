extends SceneTree
## Presses PLAY twice, the way a player does, and checks that the loading page comes, moves, and leaves a running match behind.
## tools/screen.sh godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/loading_test.gd
func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	main.opts = {"seed": "3"}                  # so that nothing is written to the player's settings
	for i in 40:
		await process_frame
	var page: GDScript = load("res://view/loading.gd")
	for n in 2:
		var t0 := Time.get_ticks_msec()
		main.play()
		var pictures := 0
		var far := {}
		while Time.get_ticks_msec() - t0 < 60000 and (page.page != null or pictures < 5):
			await process_frame
			pictures += 1
			if page.page:
				far[snappedf(page.page.shown_, 0.05)] = true
		for i in 40:
			await process_frame
		var m: MatchView = main.match_view
		var good: bool = page.page == null and far.size() >= 4 and m != null and m.built and m.world.t > 0.2 and m.views.size() >= 10 and not root.disable_3d
		print("%s  PLAY %d: a loading page, then a match  %d ms, %d pictures, %d steps of the pizza" % ["PASS" if good else "FAIL", n + 1, Time.get_ticks_msec() - t0, pictures, far.size()])
		main.leave()
		for i in 10:
			await process_frame
	quit()
