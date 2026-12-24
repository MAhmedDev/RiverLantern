extends SceneTree
## Measures what a frame really costs, separately from getting it onto a screen.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/frame_profile.gd -- scene=lane seed=3 hero=tamsin auto=1 skip=240 quality=2
##
## scene=lane|fight|empty   lane: first full wave clash in mid after `skip`; fight: first big hero fight after `skip`; empty: bare 3D world
## quality=0|1|2            same meaning as the game's "quality" setting
## off=fog,ssao,...         after the baseline, switch these off one at a time, re-measuring the baseline between each (see _toggles)
## present=1                also measure with frames handed to the display, vsync on and off
## live=1                   also measure with the match running (otherwise the match is frozen, so blocks are comparable)
## passes=1                 per-pass GPU times; needs --gpu-profile before the "--"
## frames=200 warm=60       block length after settling         png=/path.png  picture of what was measured
##
## "nopresent" blocks draw with force_draw(swap_buffers=false): the whole frame is submitted to the GPU and the engine still waits
## for it two frames later, but nothing is copied to a window. So wall time there is the true frame time without a display.
## Lines starting PROFILE are JSON.

var opts := {}
var main: Node
var g: MatchView
var frames := 200
var warm := 60
var vp: RID
var t_pre := 0
var compiled := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	frames = int(opts.get("frames", "200"))
	warm = int(opts.get("warm", "60"))
	vp = root.get_viewport_rid()
	RenderingServer.frame_pre_draw.connect(func() -> void: t_pre = Time.get_ticks_usec())
	if opts.get("scene", "lane") == "empty":
		var c := Camera3D.new()
		root.add_child(c)
		c.make_current()
	else:
		main = load("res://view/main.tscn").instantiate()
		main.settings["quality"] = int(opts.get("quality", "2"))
		root.add_child(main)
	_run()

func say(d: Dictionary) -> void:
	print("PROFILE ", JSON.stringify(d))

# ---------------------------------------------------------------- scenes

func _heroes_near(w: World, p: Vector2, r: float) -> Array[int]:
	var n: Array[int] = [0, 0]
	for h in w.heroes:
		if h.alive and h.pos.distance_to(p) < r:
			n[h.team] += 1
	return n

## Steps the match until at least `want` heroes, three or more a side, stand within 11 units of one of them.
func _find_fight(w: World, want: int, until: float) -> Vector2:
	while w.t < until and w.winner < 0:
		w.step()
		w.events.clear()
		for h in w.heroes:
			if h.alive:
				var n := _heroes_near(w, h.pos, 11.0)
				if n[0] + n[1] >= want and mini(n[0], n[1]) >= 3:
					var c := Vector2.ZERO
					for o in w.heroes:
						if o.alive and o.pos.distance_to(h.pos) < 11.0:
							c += o.pos
					return c / float(n[0] + n[1])
	return Vector2.INF

## Steps the match until four or more minions a side stand within 9 units of each other in the middle lane.
func _find_wave(w: World, until: float) -> Vector2:
	while w.t < until and w.winner < 0:
		w.step()
		w.events.clear()
		for a: Unit in w.lane_minions[1][0]:
			if not a.alive:
				continue
			var n := [0, 0]
			var c := Vector2.ZERO
			for team in 2:
				for m: Unit in w.lane_minions[1][team]:
					if m.alive and m.pos.distance_to(a.pos) < 9.0:
						n[team] += 1
						c += m.pos
			if mini(n[0], n[1]) >= 4:
				return c / float(n[0] + n[1])
	return Vector2.INF

func _place() -> bool:
	var w := g.world
	if opts.get("scene", "lane") == "fight":
		var p := _find_fight(w, int(opts.get("want", "8")), float(opts.get("until", "1500")))
		if p == Vector2.INF:
			print("no fight found, t=%.0f winner=%d" % [w.t, w.winner])
			return false
		g.locked = false
		g.focus = p
		g.zoom = float(opts.get("zoom", "34"))
	else:
		var p := _find_wave(w, float(opts.get("until", "330")))
		if p == Vector2.INF:
			print("no wave clash found, t=%.0f winner=%d" % [w.t, w.winner])
			return false
		g.locked = false
		g.focus = p
		g.zoom = float(opts.get("zoom", "25"))
	var near := _heroes_near(w, g.focus, 14.0)
	var mins := 0
	for m in w.minions:
		if m.alive and m.pos.distance_to(g.focus) < 14.0:
			mins += 1
	var sum := 0.0
	for h in w.heroes:
		sum += h.pos.x * 3.1 + h.pos.y * 7.7 + h.hp
	say({"kind": "scene", "scene": opts.get("scene", "lane"), "quality": g.scenery.quality if g.scenery else -1, "match_t": w.t, "winner": w.winner, "focus": [g.focus.x, g.focus.y], "zoom": g.zoom, "heroes_near": near, "minions_near": mins, "state_sum": snappedf(sum, 0.001)})
	return true

# ---------------------------------------------------------------- measuring

func _stat(a: PackedFloat64Array) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var sum := 0.0
	for v in s:
		sum += v
	var n := s.size()
	return {"p10": snappedf(s[int(n * 0.10)], 0.001), "mean": snappedf(sum / n, 0.001), "med": snappedf(s[n >> 1], 0.001), "p95": snappedf(s[int(n * 0.95)], 0.001), "max": snappedf(s[n - 1], 0.001)}

func _pipelines() -> int:
	var n := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(k)
	return n

## One block of frames. Returns milliseconds: wall, script (all game code and node updates), draw (engine CPU side plus any waiting),
## vp_cpu and vp_gpu (the engine's own viewport timers), setup (engine work before viewports).
func measure(label: String, present: bool, extra := {}) -> Dictionary:
	RenderingServer.render_loop_enabled = present
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var began := Time.get_unix_time_from_system()
	var quiet := 0
	var count := _pipelines()
	var guard := 0
	while quiet < warm and guard < warm * 8:   # settle, and wait until no new shader pipelines are being built
		await process_frame
		if not present:
			RenderingServer.force_draw(false, root.get_process_delta_time())
		var c := _pipelines()
		quiet = quiet + 1 if c == count else 0
		count = c
		guard += 1
	var a := {"wall": PackedFloat64Array(), "script": PackedFloat64Array(), "draw": PackedFloat64Array(), "vp_cpu": PackedFloat64Array(), "vp_gpu": PackedFloat64Array(), "setup": PackedFloat64Array()}
	await process_frame
	var settled := Time.get_unix_time_from_system()
	var t0 := Time.get_ticks_usec()
	for i in frames:
		var t1 := t0
		if not present:
			RenderingServer.force_draw(false, root.get_process_delta_time())
			t1 = Time.get_ticks_usec()
		await process_frame
		var t2 := Time.get_ticks_usec()
		a.wall.append((t2 - t0) / 1000.0)
		if present:
			a.script.append((t_pre - t0) / 1000.0)
			a.draw.append((t2 - t_pre) / 1000.0)
		else:
			a.draw.append((t1 - t0) / 1000.0)
			a.script.append((t2 - t1) / 1000.0)
		a.vp_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		a.vp_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		a.setup.append(RenderingServer.get_frame_setup_time_cpu())
		t0 = t2
	var out := {"kind": "block", "label": label, "present": present, "frames": frames, "settle": guard, "from": snappedf(settled, 0.01), "to": snappedf(Time.get_unix_time_from_system(), 0.01), "settle_s": snappedf(settled - began, 0.01), "new_pipelines": _pipelines() - count, "size": [root.size.x, root.size.y]}
	for k: String in a:
		out[k] = _stat(a[k])
	out["draw_calls"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	out["prims"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	out["vram_mb"] = snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1)
	out["tex_mb"] = snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1)
	out["buf_mb"] = snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, 0.1)
	out.merge(extra, true)
	say(out)
	return out

## Averages the engine's GPU timestamps per pass (needs --gpu-profile). Time is from each mark to the next one.
func passes() -> void:
	RenderingServer.render_loop_enabled = false
	var rd := RenderingServer.get_rendering_device()
	var sums := {}
	var whole := 0.0
	for f in frames:
		await process_frame
		RenderingServer.force_draw(false, root.get_process_delta_time())
		var n := rd.get_captured_timestamps_count()
		if n > 1:
			whole += (rd.get_captured_timestamp_gpu_time(n - 1) - rd.get_captured_timestamp_gpu_time(0)) / 1000000.0
		for i in n - 1:
			var k := rd.get_captured_timestamp_name(i)
			sums[k] = sums.get(k, 0.0) + (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1000000.0
	var out := {}
	for k: String in sums:
		if sums[k] / frames >= 0.01:
			out[k] = snappedf(sums[k] / frames, 0.001)
	say({"kind": "passes", "whole_frame_gpu_ms": snappedf(whole / frames, 0.001), "passes": out})

# ---------------------------------------------------------------- one feature at a time

func _plants(k: String) -> Array:
	var out := []
	for n in g.scenery.get_children():
		if n is MultiMeshInstance3D:
			var m: Mesh = n.multimesh.mesh
			var sm := m.surface_get_material(0) as ShaderMaterial
			var kind := "rocks"
			if m.get_surface_count() == 2:
				kind = "trees"
			elif sm.shader.resource_path.ends_with("leaf.gdshader"):
				kind = "ferns" if not sm.get_shader_parameter("blades") else ("reeds" if float(sm.get_shader_parameter("wind")) > 0.2 else "grass")
			if kind == k:
				out.append(n)
	return out

func _terrain_or_water(water: bool) -> Array:
	var out := []
	for n in g.scenery.get_children():
		if n is MeshInstance3D and (n.material_override as ShaderMaterial).shader.resource_path.ends_with("water.gdshader") == water:
			out.append(n)
	return out

func _bodies(heroes_only: bool) -> Array:
	var out := []
	for v: UnitView in g.views.values():
		if v.unit.kind == Unit.Kind.HERO or not heroes_only:
			out.append(v.body)
			if v.halo:
				out.append(v.halo)
	return out

func _casts(list: Array, on: bool) -> void:
	for n: Node in list:
		if not n.has_meta("cast"):
			n.set_meta("cast", n.get("cast_shadow"))
		n.set("cast_shadow", n.get_meta("cast") if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

func _toggles() -> Dictionary:
	var env: Environment = g.scenery.get_node("Env").environment
	var sun := g.scenery.sun
	var was := {"soft": sun.light_angular_distance, "mode": sun.directional_shadow_mode, "blend": sun.directional_shadow_blend_splits, "msaa": root.msaa_3d}
	var show := func(list: Array, on: bool) -> void:
		for n: Node in list:
			n.set("visible", on)
	return {
		"fog": func(on: bool) -> void: env.volumetric_fog_enabled = on,
		"ssao": func(on: bool) -> void: env.ssao_enabled = on,
		"glow": func(on: bool) -> void: env.glow_enabled = on,
		"softsun": func(on: bool) -> void: sun.light_angular_distance = was.soft if on else 0.0,
		"splits2": func(on: bool) -> void: sun.directional_shadow_mode = was.mode if on else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"splits1": func(on: bool) -> void: sun.directional_shadow_mode = was.mode if on else DirectionalLight3D.SHADOW_ORTHOGONAL,
		"splitblend": func(on: bool) -> void: sun.directional_shadow_blend_splits = was.blend if on else false,
		"sunshadow": func(on: bool) -> void: sun.shadow_enabled = on,
		"msaa": func(on: bool) -> void: root.msaa_3d = was.msaa if on else Viewport.MSAA_DISABLED,
		"grass": func(on: bool) -> void: show.call(_plants("grass"), on),
		"ferns": func(on: bool) -> void: show.call(_plants("ferns"), on),
		"reeds": func(on: bool) -> void: show.call(_plants("reeds"), on),
		"trees": func(on: bool) -> void: show.call(_plants("trees"), on),
		"rocks": func(on: bool) -> void: show.call(_plants("rocks"), on),
		"water": func(on: bool) -> void: show.call(_terrain_or_water(true), on),
		"terrain": func(on: bool) -> void: show.call(_terrain_or_water(false), on),
		"heroes": func(on: bool) -> void: show.call(_bodies(true), on),
		"units": func(on: bool) -> void: show.call(_bodies(false), on),
		"particles": func(on: bool) -> void: show.call([g.scenery.leaves, g.scenery.flies], on),
		"treeshadow": func(on: bool) -> void: _casts(_plants("trees"), on),
		"reedshadow": func(on: bool) -> void: _casts(_plants("reeds"), on),
		"rockshadow": func(on: bool) -> void: _casts(_plants("rocks"), on),
		"groundshadow": func(on: bool) -> void: _casts(_terrain_or_water(false), on),
		"unitshadow": func(on: bool) -> void: _casts(g.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return not (n.get_parent() is Scenery)), on),
		"atlas2k": func(on: bool) -> void: RenderingServer.directional_shadow_atlas_set_size(4096 if on else 2048, true),
		"logic": func(on: bool) -> void: g.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED,
		"hud": func(on: bool) -> void: g.hud.visible = on,
		"scale77": func(on: bool) -> void: root.scaling_3d_scale = 1.0 if on else 0.77,
	}

# ---------------------------------------------------------------- run

func _run() -> void:
	await process_frame
	if main:
		while main.match_view == null or main.match_view.hud == null or main.match_view.cam == null:
			await process_frame
		g = main.match_view
		g.speed = 0.0   # freeze before the first drawn frame, so every run measures the same moment
		if not _place():
			quit(1)
			return
		if DisplayServer.get_name() == "headless":
			quit()
			return
		g.world.events.clear()
		for i in 60:   # let models and fog of war appear
			await process_frame
		var env: Environment = g.scenery.get_node("Env").environment
		say({"kind": "setup", "gpu": RenderingServer.get_video_adapter_name(), "method": RenderingServer.get_current_rendering_method(), "driver": RenderingServer.get_current_rendering_driver_name(), "display": DisplayServer.get_name(), "vsync": DisplayServer.window_get_vsync_mode(), "quality": g.scenery.quality, "ssao": env.ssao_enabled, "volumetric_fog": env.volumetric_fog_enabled, "sun_soft": g.scenery.sun.light_angular_distance, "shadow_mode": g.scenery.sun.directional_shadow_mode, "msaa_3d": root.msaa_3d, "match_t": g.world.t})
	var pm := opts.has("shown")   # shown=1: every block goes to the display, vsync off
	if pm:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await measure("base", pm)
	if opts.has("passes"):
		await passes()
	if opts.has("off"):
		var t := _toggles()
		for k: String in opts.off.split(","):
			t[k].call(false)
			await measure("off:" + k, pm)
			if opts.has("passes"):
				await passes()
			t[k].call(true)
			await measure("base", pm)
	if opts.has("present"):
		await measure("present_vsync_default", true, {"vsync": DisplayServer.window_get_vsync_mode()})
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		await measure("present_vsync_off", true, {"vsync": DisplayServer.window_get_vsync_mode()})
		await measure("base", false)
	if opts.has("png"):
		RenderingServer.render_loop_enabled = false
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(opts.png)
	if opts.has("live") and g:
		g.speed = 1.0
		await measure("live", false, {"match_t_from": g.world.t})
		say({"kind": "live_end", "match_t": g.world.t, "heroes_near": _heroes_near(g.world, g.focus, 14.0), "cost_us": g.cost})
	RenderingServer.render_loop_enabled = true
	quit()
