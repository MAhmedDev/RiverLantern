extends SceneTree
## Pictures of short-lived things in a real match: impacts with their debris, bubbles, a falling oven, the end.
## -- out=/dir only=scraps|bubble|oven|tower|end|birds|ride|quay|boats|lotto|order|folk|bulbs|ults|taxi|hint (hint needs hero=carmela instead of watch=1) [skip=60: match time, which the game jumps to at once] [seed=2]      (one picture a run, so that several can run at once)
func _initialize() -> void:
	var o := {"out": "", "skip": "0", "only": "scraps"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.match_view == null:                   # the portraits need drawn frames
		await process_frame
	RenderingServer.render_loop_enabled = false
	while main.match_view.world.t < float(o.skip):
		await process_frame
	var g: MatchView = main.match_view
	g.speed = 1.0
	g.locked = false
	var w := g.world
	g.zoom = 20.0
	match o.only:
		"scraps":                                # every hero's debris, on the square in front of the west oven
			g.focus = Vector2(40, 50)
			await _wait(3)
			var i := 0
			for k: String in Heroes.DB:
				@warning_ignore("integer_division")
				var p := Vector2(31 + (i % 5) * 4.6, 46.5 + (i / 5) * 6.0)
				g.fx.burst(p, 1.9, Heroes.DB[k].color)
				g.fx.scraps(p, k, 12, 5.6, 0.8)
				i += 1
			await _shot(0.4, "%s/scraps.png" % o.out)
		"taxi":                                  # at the steps, just off, at the volcano (line 0) or the harbour (line 1), and arriving
			var line := int(o.get("line", "1"))
			var u: Unit = w.heroes[int(o.get("who", "0"))]
			w.brains.clear()
			for l in 2:                         # is there water under the whole boat, all the way?
				var c := w.map.taxi_ways[l]
				var worst := [-9.0, Vector2.ZERO]
				for i in int(c.get_baked_length() / 0.5):
					var p := c.sample_baked(i * 0.5)
					var way := (c.sample_baked(i * 0.5 + 0.5) - p).normalized()
					for q: Vector2 in [p, p + way * 1.7, p - way * 1.7, p + way.orthogonal() * 0.75, p - way.orthogonal() * 0.75]:
						if g.scenery.height_at(q) > worst[0] and i > 2 and i * 0.5 < c.get_baked_length() - 1.5:
							worst = [g.scenery.height_at(q), q]
				print("taxi %d: highest ground under the boat %.2f at %s (water stands at %.2f)" % [l, worst[0], worst[1], River.WATER_Y])
			g.zoom = 25.0
			u.pos = w.map.settle(w.taxis[line].pos + Vector2(0, 4.0 if line == 0 else -4.0))
			u.prev = u.pos
			g.focus = u.pos
			w.cmd_board(u, line)
			await _shot(0.35, "%s/taxi%d_0.png" % [o.out, line])
			for i in 3:
				var until: float = [7.0, 16.0, 27.0][i]
				Engine.time_scale = 1.0
				RenderingServer.render_loop_enabled = false
				w.cmd_move(u, w.map.taxi_ways[line].sample_baked(until))
				var by := w.t + 8.0
				while w.t < by and (u.boat < 0 or w.taxis[line].pos.distance_to(w.map.taxi_ways[line].sample_baked(until)) > 1.5):
					g.focus = u.pos
					await process_frame
				await _on(0.0, "%s/taxi%d_%d.png" % [o.out, line, i + 1])
		"bubble":
			g.focus = w.heroes[0].pos
			g._said.clear()
			for u in w.heroes:
				g.say(u, "kill", 1.0)
			await _shot(0.3, "%s/bubble.png" % o.out)
		"oven":                                  # a wave comes out: the peel in, the crew in the air, on its feet, away
			g.zoom = 17.0
			g.focus = Vector2(20.5, 51.0)
			w.t = w.next_wave - 1.6
			await _shot(1.0, "%s/oven0.png" % o.out)
			for i in 5:
				await _on([0.95, 0.25, 0.3, 0.4, 0.9][i], "%s/oven%d.png" % [o.out, i + 1])
		"tower":
			for s in w.structures:
				if s.kind == Unit.Kind.TOWER and s.alive:
					g.focus = s.pos
					w._kill(null, s)
					break
			await _shot(1.35, "%s/tower.png" % o.out)
		"birds":                                 # one flock on the ground, one going up
			var flock: Pigeons = null
			for c in g.get_children():
				if c is Pigeons:
					flock = c
			g.zoom = 15.0
			var f: Dictionary = flock.flocks[int(o.get("flock", "0"))]
			g.focus = f.pos
			await _shot(0.5, "%s/birds0.png" % o.out)
			f.away = true
			f.t = 0.0
			await _on(0.8, "%s/birds1.png" % o.out)
		"ride":                                  # Nunzia's Wheelie, early and late in the dash
			for u in w.heroes:
				if u.key == "nunzia":
					u.pos = Vector2(40, 50)
					u.prev = u.pos
					u.dash_slot = 2
					u.dash_dir = Vector2(0.8, 0.6)
					u.dash_left = 7.0
					g.zoom = 13.0
					g.focus = u.pos + u.dash_dir * 3.0
			await _shot(0.12, "%s/ride0.png" % o.out)
			await _on(0.18, "%s/ride1.png" % o.out)
		"quay":                                  # the riders go off the end of it
			var road := w.map.shortcuts[1]
			for i in 3:
				w.scooters.append({"id": 9000 + i, "side": 1, "s": road.get_baked_length() - 9.0 - 4.0 * i, "pos": road.sample_baked(road.get_baked_length() - 9.0 - 4.0 * i), "dir": Vector2.DOWN, "hit": []})
			g.zoom = 18.0
			g.focus = road.sample_baked(road.get_baked_length()) - Vector2(0, 5)
			await _shot(0.55, "%s/quay0.png" % o.out)
			await _on(0.35, "%s/quay1.png" % o.out)
		"boats":                                 # the little boats in the channel, by day and as the lamps come on
			g.zoom = 11.0
			g.focus = Vector2(80, 60)
			await _shot(0.3, "%s/boats0.png" % o.out)
			g.focus = Vector2(80, 97)
			await _on(0.3, "%s/boats1.png" % o.out)
		"lotto":                                 # the table with somebody at it, and the draw
			w.lotto = {"at": w.t, "lane": int(o.get("lane", "1")), "n": 46, "open": true, "by": 0, "progress": 0.6}
			w.heroes[0].pos = World.LOTTO_SPOTS[w.lotto.lane] + Vector2(0.4, 0.8)
			w.heroes[0].prev = w.heroes[0].pos
			g.zoom = 17.0
			g.focus = World.LOTTO_SPOTS[w.lotto.lane]
			await _shot(1.0, "%s/lotto0.png" % o.out)
			await _on(1.4, "%s/lotto1.png" % o.out)
		"order":                                 # the hungry man in his boat, and a pizza on its way to him
			w.order = {"at": w.t, "spot": int(o.get("spot", "1")), "until": w.t + 50.0}
			var way: Vector2 = World.ORDER_SPOTS[w.order.spot]
			for i in 2:
				w.heroes[i * 5].pizza = true
				w.heroes[i * 5].pos = way + Vector2(4.6 * (i * 2 - 1), 5.0 - i * 2.0)
				w.heroes[i * 5].prev = w.heroes[i * 5].pos
			g.zoom = float(o.get("near", "15"))
			g.focus = way
			g.delivery.up = 1.0
			await _shot(0.9, "%s/order0.png" % o.out)
		"folk":                                  # the neighbours, at rest and cheering
			g.zoom = 14.0
			var f: Dictionary = g.neighbours.folk[int(o.get("who", "0"))]
			print("FOLK ", g.neighbours.folk.size(), " ", g.neighbours.folk.map(func(q: Dictionary) -> String: return "%s(%d,%d)" % [q.kind, q.at.x, q.at.y]))
			g.focus = f.at
			await _shot(0.5, "%s/folk0.png" % o.out)
			g.neighbours.cheer(f.at)
			await _on(1.0, "%s/folk1.png" % o.out)
		"bulbs":                                 # strings of lights over a lane
			g.zoom = 20.0
			print("BULBS ", g.scenery.city.festoons.size(), g.scenery.city.festoons)
			g.focus = g.scenery.city.festoons[int(o.get("who", "2"))]
			await _shot(0.3, "%s/bulbs0.png" % o.out)
			g.focus = g.scenery.city.festoons[int(o.get("who", "2")) + 9]
			await _on(0.3, "%s/bulbs1.png" % o.out)
		"ults":                                  # five heroes use their fourth ability on empty ground; who=1 for the other five
			g.zoom = 24.0
			g.focus = Vector2(float(o.get("mid", "80")), 50)
			var first := int(o.get("who", "0")) * 5
			var keys: Array = Heroes.DB.keys().slice(first, first + 5)
			for u in w.heroes:
				var i := keys.find(u.key)
				u.pos = Vector2(66.5 + i * 6.4, 50.0) if i >= 0 else Vector2(8, 50)
				u.prev = u.pos
				if i >= 0:
					u.level = 11
					u.ranks[3] = 2
					u.mana = 900.0
					u.team = 0
					w.cast(u, 3, u.pos + Vector2(3.4, 2.0))
			await _shot(float(o.get("late", "0.55")), "%s/ults0.png" % o.out)
			await _on(0.6, "%s/ults1.png" % o.out)
		"hint":
			g.locked = true
			g.hud.shop_open = false
			g.settings["seen"] = []
			g.hud.hints.tell(o.get("tell", "horn"))
			await _shot(1.0, "%s/hint.png" % o.out)
		"end":
			g.focus = Vector2(130, 50)
			w._kill(null, w.cores[1])
			await _shot(2.4, "%s/end0.png" % o.out)
			for u in w.heroes.slice(2, 5):
				g.tally["coffee"][u.id] = 6
				g.tally["bonk"][u.id] = 4
			await _on(5.0, "%s/end1.png" % o.out)
	quit()

func _wait(n: int) -> void:
	for i in n:
		await process_frame

## A second picture, some time after the last one.
func _on(secs: float, path: String) -> void:
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = false
	await _shot(secs, path)

## Lets the match run for some seconds unseen, then holds the moment still while it is drawn.
func _shot(secs: float, path: String) -> void:
	var t := 0.0
	while t < secs:
		await process_frame
		t += root.get_process_delta_time()
	Engine.time_scale = 0.0001
	RenderingServer.render_loop_enabled = true
	await _wait(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
