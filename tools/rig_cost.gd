extends SceneTree
## Processor time to animate one hero for one frame, in microseconds. godot --headless --path . -s tools/rig_cost.gd
func _initialize() -> void:
	await process_frame
	var rigs: Array[Rig] = []
	for k: String in Heroes.DB:
		var r := Rig.make(k)
		root.add_child(r)
		rigs.append(r)
	for pass_ in 2:
		var t0 := Time.get_ticks_usec()
		var n := 0
		for f in 400:
			for r in rigs:
				r.speed = 3.4 if f % 200 < 120 else 0.0
				if f % 90 == 30: r.attack(0.3)
				if f % 170 == 60: r.cast(3, 0.3)
				r.animate(1.0 / 60.0)
				n += 1
		if pass_ == 1:
			print("RIG %.0f us per hero per frame" % (float(Time.get_ticks_usec() - t0) / n))
	quit()
