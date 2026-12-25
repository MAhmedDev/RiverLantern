extends SceneTree
## Checks that motion is even at high frame rates, although the match steps only 30 times a second.
## godot --headless --fixed-fps 144 --path . -s tools/motion_test.gd        (also 60, 120, 240)
##
## A hero walks along a lane with the camera locked, then a projectile flies. "Unevenness" is how much the distance moved per
## frame varies, as a share of the average: 0% is perfectly smooth, 100% means every other frame stands still.
var g: MatchView

func _initialize() -> void:
	_run()

func _uneven(a: PackedFloat32Array) -> float:
	var mean := 0.0
	for v in a:
		mean += v
	mean /= a.size()
	var s := 0.0
	for v in a:
		s += (v - mean) * (v - mean)
	return 100.0 * sqrt(s / a.size()) / maxf(0.00001, mean)

func _run() -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	main.opts = {"hero": "carmela"}
	root.add_child(main)
	while main.match_view == null or main.match_view.hud == null:
		await process_frame
	g = main.match_view
	var w := g.world
	w.brains.clear()
	w.next_wave = INF
	for h in w.heroes:
		if h != g.me:
			h.pos = Vector2(8, 46)
	g.me.pos = Vector2(40, 50)
	g.me.prev = g.me.pos
	g.focus = g.me.pos
	w.cmd_move(g.me, Vector2(74, 50))
	for i in 200:
		await process_frame
	var hero := PackedFloat32Array()
	var cam := PackedFloat32Array()
	var place := PackedFloat32Array()
	var last: Vector3 = g.views[g.me.id].position
	var last_cam := g.cam.position
	for i in 150:
		await process_frame
		var p: Vector3 = g.views[g.me.id].position
		hero.append(Vector2(p.x - last.x, p.z - last.z).length())
		cam.append(Vector2(g.cam.position.x - last_cam.x, g.cam.position.z - last_cam.z).length())
		place.append(p.x - g.cam.position.x)
		last = p
		last_cam = g.cam.position
	var lo := place[0]
	var hi := place[0]
	for v in place:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	print("MOTION %d frames a second: hero uneven %.1f%%, camera uneven %.1f%%, hero wanders on screen by %.4f units" % [roundi(1.0 / root.get_process_delta_time()), _uneven(hero), _uneven(cam), hi - lo])
	g.me.ranks[0] = 1
	g.me.mana = 999.0
	w.cast(g.me, 0, g.me.pos + Vector2(20, 0))
	while w.shots.is_empty():
		await process_frame
	await process_frame
	await process_frame
	var id := w.shots[0].id
	var fly := PackedFloat32Array()
	var was := 0.0
	while g.shot_views.has(id) and is_instance_valid(g.shot_views[id]) and w.shots.size() and w.shots[0].id == id:
		var x: float = g.shot_views[id].position.x
		if was > 0.0:
			fly.append(x - was)
		was = x
		await process_frame
	if fly.size() > 6:
		print("MOTION projectile uneven %.1f%% over %d frames" % [_uneven(fly.slice(1, -3)), fly.size()])
	quit()
