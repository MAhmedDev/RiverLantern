extends SceneTree
## Moves through the city on its own and writes down what a player would trip over. Run all three parts with tools/stroll.sh.
##
## town=naples|iquitos|kinshasa    goes with every part
## part=walk team=0|1 [every=4]    one hero walks to every corner of the map, without a screen: places they stick, never reach or crawl through
## part=look hour=0|1 out=/dir [spots=12,27+29,27]     the camera looks at every street while time stands still and moves by a hair. Whatever changes then
##                                 is flicker. Pictures go to `out` for tools/stroll_flicker.py
## part=ride                       the camera crosses the city during a match: frames in which the game's own work takes too long, and where
##
## Lines starting STROLL are findings: STROLL <kind> <x>,<y> <how bad> <words>. Lines starting DONE say how much was covered.
const Clock := preload("res://tools/cpu_profile.gd")
const SLOW := 12.0          # ms of the game's own work in one frame; 16.7 is all there is at 60 frames a second
const RIDE := [Vector2(8, 50), Vector2(20, 14), Vector2(80, 8), Vector2(140, 14), Vector2(152, 50), Vector2(80, 50), Vector2(80, 30), Vector2(80, 72),
	Vector2(40, 50), Vector2(20, 86), Vector2(80, 92), Vector2(140, 86), Vector2(110, 50), Vector2(50, 30), Vector2(110, 70), Vector2(80, 50)]

func _initialize() -> void:
	var o := {"part": "walk", "team": "0", "every": "4", "hour": "0", "out": "", "spots": "", "town": "naples"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	match o.part:
		"walk": _walk(int(o.team), int(o.every), o.town)
		"look": _look(float(o.hour), o.out, o.spots)
		"ride": _ride()

func say(kind: String, p: Vector2, bad: float, words: String) -> void:
	print("STROLL %s %.0f,%.0f %.2f %s" % [kind, p.x, p.y, bad, words])

func _walk(team: int, every: int, town: String) -> void:
	var map := GameMap.new(town)
	var w := World.new(1, map)
	# an empty city: nobody marches, drives, calls or fights
	w.next_wave = INF
	w.traffic_at = INF
	w.lotto.at = INF
	w.order.at = INF
	w.baskets.at = INF
	for c in w.camps:
		c.at = INF
	var u := w.add_hero("carmela", team)
	var goals: Array[Vector2] = []
	@warning_ignore("integer_division")
	var half := every / 2
	for y in range(half, GameMap.H, every):
		for x in range(half, GameMap.W, every):
			var p := Vector2(x, y)
			if map.walkable(p) and map.room(p) >= GameMap.BODY and not (w.structures + w.bars).any(func(v: Unit) -> bool: return v.pos.distance_to(p) < v.radius + 1.0):
				goals.append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(goals.size() - 1, 0, -1):          # a fixed shuffle: long walks in every direction, the same each time
		var j := rng.randi_range(0, i)
		var g := goals[i]
		goals[i] = goals[j]
		goals[j] = g
	var metres := 0.0
	for goal in goals:
		if not u.alive:
			say("died", u.pos, 1.0, "the walker died on an empty map")
			break
		var from := u.pos
		w.cmd_move(u, goal)
		w.step()
		var due := map.toil(from, u.path) / maxf(0.1, minf(u.ms_now, u.ms))      # not the quick feet from home, which wear off
		var best := INF
		var idle := 0.0
		var t0 := w.t
		var stuck := false
		while u.path_i < u.path.size() and w.t - t0 < due * 2.0 + 5.0:
			var was := u.pos
			w.step()
			u.hp = 100000.0                            # ovens still throw things, harder with every hit
			w.events.clear()
			metres += was.distance_to(u.pos)
			var left := map.toil(u.pos, u.path.slice(u.path_i))
			idle = 0.0 if left < best - 0.02 else idle + World.DT
			best = minf(best, left)
			if idle > 1.0 and not stuck:
				stuck = true
				say("stuck", u.pos, idle, "no progress for a second on the way from %.0f,%.0f to %.0f,%.0f" % [from.x, from.y, goal.x, goal.y])
			if map.room(u.pos) < -0.15:
				say("in_wall", u.pos, -map.room(u.pos), "standing inside a wall")
		if u.pos.distance_to(goal) > 1.0:
			say("unreached", goal, u.pos.distance_to(goal), "asked to go here from %.0f,%.0f, ended at %.1f,%.1f" % [from.x, from.y, u.pos.x, u.pos.y])
		elif w.t - t0 > due * 1.25 + 1.0:
			say("slow", goal, (w.t - t0) / maxf(0.1, due), "took %.1f s, the route needs %.1f s, from %.0f,%.0f" % [w.t - t0, due, from.x, from.y])
	print("DONE walk team %d: %d places, %.1f km" % [team, goals.size(), metres / 1000.0])
	quit()

func _match() -> MatchView:
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	while main.match_view == null or main.match_view.world.t < float(main.opts.get("skip", "0")):
		await process_frame
	var g: MatchView = main.match_view
	g.locked = false
	return g

func _look(hour: float, out: String, spots: String) -> void:
	var g: MatchView = await _match()
	g.hud.visible = false
	g.speed = 0.0
	g.zoom = 25.0
	g.scenery.hour_override = hour
	for i in 60:
		await process_frame
	Engine.time_scale = 0.0                            # also stops water, leaves and flames
	var n := 0
	var places: Array[Vector2i] = []
	for y in range(10, 100, 17):
		for x in range(12, 160, 17):
			places.append(Vector2i(x, y))
	if spots != "":
		places.clear()
		for one in spots.split("+"):
			places.append(Vector2i(int(one.get_slice(",", 0)), int(one.get_slice(",", 1))))
	for p in places:
		var x := p.x
		var y := p.y
		for i in 8:                                    # let the new place settle
			g.focus = Vector2(x, y)
			await process_frame
		var f := FileAccess.open("%s/%d_%d.raw" % [out, x, y], FileAccess.WRITE)
		for i in 6:                                    # two at rest, then four steps of 4 mm
			g.focus = Vector2(x + maxi(0, i - 1) * 0.004, y)
			await RenderingServer.frame_post_draw
			await process_frame
			g.focus = Vector2(x + maxi(0, i - 1) * 0.004, y)
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_L8)
			if i == 0:
				f.store_32(im.get_width())
				f.store_32(im.get_height())
			f.store_buffer(im.get_data())
			if i == 0:
				root.get_texture().get_image().save_jpg("%s/%d_%d.jpg" % [out, x, y], 0.85)
		f.close()
		n += 1
	print("DONE look hour %.1f: %d places" % [hour, n])
	quit()

func _ride() -> void:
	var g: MatchView = await _match()
	g.zoom = 25.0
	g.focus = RIDE[0]
	for i in 30:
		await process_frame
	# Drawn in full but never handed to a screen: on a virtual screen that copy costs more than the game itself (see tools/frame_profile.gd)
	RenderingServer.render_loop_enabled = false
	for i in 30:
		await process_frame
		RenderingServer.force_draw(false, root.get_process_delta_time())
	var frames := 0
	var slow := 0
	var total := 0.0
	var c0 := Clock.clock()[0]
	var built := Clock._pipelines()
	for i in range(1, RIDE.size()):
		var a: Vector2 = RIDE[i - 1]
		var b: Vector2 = RIDE[i]
		var n := ceili(a.distance_to(b) / 0.5)
		for k in n:
			g.focus = a.lerp(b, float(k) / n)
			await process_frame
			RenderingServer.force_draw(false, root.get_process_delta_time())
			var c := Clock.clock()[0]
			var ms := (c - c0) / 1000.0
			c0 = c
			var made := Clock._pipelines() - built
			built += made
			frames += 1
			total += ms
			if ms > SLOW:
				slow += 1
				var worst := ""
				for part: String in g.lap:
					if worst == "" or g.lap[part] > g.lap[worst]:
						worst = part
				say("stutter", g.focus, ms, "ms in one frame, most in '%s' (%.1f ms), %d shaders built, match time %.0f s" % [worst, g.lap.get(worst, 0) / 1000.0, made, g.world.t])
	print("DONE ride: %d frames, %.1f ms on average, %d over %.0f ms" % [frames, total / frames, slow, SLOW])
	quit()
