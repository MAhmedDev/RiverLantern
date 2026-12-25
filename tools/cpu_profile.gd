extends SceneTree
## What a frame costs the processor while a match runs, and which frames hitch and why.
## tools/screen.sh godot --path . --resolution 640x360 --audio-driver Dummy -s tools/cpu_profile.gd -- hero=carmela auto=1 seed=2 skip=600
##
## On a computer that draws with its processor use --headless instead of tools/screen.sh: the script times stay true, "draw" means nothing.
##
## A quick look, half a minute: skip=300 secs=15 top=8
##
## skip=600       match time to jump to before measuring      secs=40   real seconds to measure
## quality=1      graphics preset                             fps=60    pace, so nothing waits for the graphics card
## until=fight    run on to the first big hero fight          top=12    how many of the slowest frames to list
##
## Time spent queueing behind other programs is taken out (Linux counts it per thread), so a busy computer adds noise but not much
## error. "cpu_ms_per_frame" is the main thread's own running time, the most trustworthy single number.
##
## The window is tiny and frames are handed to the card but not to a screen, so the times are the processor's own:
##   game  = match step, animation, effects, fog, HUD (everything in script)      draw = engine preparing the frame
## The first line of output that starts with CPU is JSON; HITCH lines describe the slowest frames.

class Mark extends Node:
	var on: Callable
	func _process(_dt: float) -> void:
		on.call()

var opts := {}
var main: Node
var g: MatchView
var t_first := 0
var t_done := 0
var q_first := 0
var q_done := 0
var kinds := {}        # events seen this frame
var warm_events := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	main = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	_run()

## [microseconds this thread has run, microseconds it has waited for a processor]
static func clock() -> Array[int]:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if f == null:
		return [0, 0]
	var v := f.get_line().split(" ")
	@warning_ignore("integer_division")
	return [int(v[0]) / 1000, int(v[1]) / 1000]

static func _pipelines() -> int:
	var n := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(k)
	return n

func _stat(a: Array) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var sum := 0.0
	for v: float in s:
		sum += v
	var n := s.size()
	return {"mean": snappedf(sum / n, 0.01), "med": snappedf(s[n >> 1], 0.01), "p95": snappedf(s[int(n * 0.95)], 0.01), "p99": snappedf(s[int(n * 0.99)], 0.01), "max": snappedf(s[n - 1], 0.01)}

func _fight(w: World) -> bool:
	for h in w.heroes:
		if h.alive:
			var n := [0, 0]
			for o in w.heroes:
				if o.alive and o.pos.distance_to(h.pos) < 11.0:
					n[o.team] += 1
			if n[0] >= 3 and n[1] >= 3:
				g.locked = false
				g.focus = h.pos
				return true
	return false

func _run() -> void:
	await process_frame
	while main.match_view == null or main.match_view.hud == null:
		await process_frame
	g = main.match_view
	g.speed = 0.0
	var w := g.world
	while w.t < float(opts.get("skip", "0")) and w.winner < 0:
		w.step()
		w.events.clear()
	if opts.get("until", "") == "fight":
		while w.winner < 0 and not _fight(w):
			w.step()
			w.events.clear()
	if opts.has("quality"):
		g.scenery.restyle(int(opts.quality))
	RenderingServer.render_loop_enabled = false
	Engine.max_fps = int(opts.get("fps", "60"))
	var first := Mark.new()
	first.process_priority = -9999
	first.on = func() -> void:
		q_first = clock()[1]
		t_first = Time.get_ticks_usec()
	root.add_child(first)
	var last := Mark.new()
	last.process_priority = 9999
	last.on = func() -> void: (func() -> void:      # deferred, so it runs after the HUD has drawn
		t_done = Time.get_ticks_usec()
		q_done = clock()[1]).call_deferred()
	root.add_child(last)
	if not opts.has("cold"):
		for i in 90:       # let views and the camera settle with the match stopped, so the first frames do not count as hitches
			await process_frame
			RenderingServer.force_draw(false, 1.0 / 60.0)
	g.speed = 1.0
	var rows: Array = []
	var from := w.t
	var stop := Time.get_ticks_msec() + int(float(opts.get("secs", "40")) * 1000.0)
	var mem0 := OS.get_static_memory_usage()
	var pipes := _pipelines()
	var nodes := get_node_count()
	await process_frame
	var ran := clock()[0]
	while Time.get_ticks_msec() < stop and w.winner < 0:
		var q := clock()[1]
		var a := Time.get_ticks_usec()
		RenderingServer.force_draw(false, 1.0 / 60.0)
		var b := Time.get_ticks_usec()
		var q2 := clock()[1]
		var tick := w.tick
		await process_frame      # game code ran between t_first and t_done, after the drawing above
		var p := _pipelines()
		var n := get_node_count()
		var row := {"t": snappedf(w.t, 0.01), "game": (t_done - t_first - (q_done - q_first)) / 1000.0, "draw": (b - a - (q2 - q)) / 1000.0, "queued": (q_done - q_first + q2 - q) / 1000.0, "steps": w.tick - tick, "pipes": p - pipes, "nodes": n - nodes, "stage": g.lap.duplicate()}
		row["all"] = row.game + row.draw
		rows.append(row)
		pipes = p
		nodes = n
	var out := {"frames": rows.size(), "match_from": snappedf(from, 0.1), "match_to": snappedf(w.t, 0.1), "cpu_ms_per_frame": snappedf((clock()[0] - ran) / 1000.0 / rows.size(), 0.01), "static_mem_mb": [snappedf(mem0 / 1048576.0, 0.1), snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)]}
	for k: String in ["all", "game", "draw"]:
		out[k] = _stat(rows.map(func(r: Dictionary) -> float: return r[k]))
	var stage := {}
	for k: String in g.lap:
		var v := rows.map(func(r: Dictionary) -> float: return r.stage.get(k, 0) / 1000.0)
		if k == "sim":      # frames without a match step would hide what a step costs
			v = rows.filter(func(r: Dictionary) -> bool: return r.steps > 0).map(func(r: Dictionary) -> float: return r.stage.get(k, 0) / 1000.0)
		stage[k] = _stat(v)
	out["stage"] = stage
	var over := {}
	for lim: float in [8.3, 12.0, 16.7, 25.0]:
		over[str(lim)] = rows.filter(func(r: Dictionary) -> bool: return r.all > lim).size()
	out["frames_over_ms"] = over
	print("CPU ", JSON.stringify(out))
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.all > y.all)
	for i in mini(int(opts.get("top", "12")), rows.size()):
		var r: Dictionary = rows[i]
		print("HITCH %.1f ms  game %.1f  draw %.1f  (queued %.1f)  match %.2f  steps %d  new pipelines %d  nodes %+d  %s" % [r.all, r.game, r.draw, r.queued, r.t, r.steps, r.pipes, r.nodes, str(r.stage)])
	RenderingServer.render_loop_enabled = true
	quit()
