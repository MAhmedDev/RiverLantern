extends SceneTree
## Measures how the controls feel in the real match view: delay from a click to the first visible change, how long a turn takes,
## how evenly the hero moves on screen, and how far the camera trails. Works headless.
## godot --headless --path . --fixed-fps 60 -s tools/look_feel.gd -- hero=carmela seed=3 fps=60
var main: Node
var g: Node
var fps := 60.0
var log_ := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fps="): fps = float(a.split("=")[1])
	main = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	_run()

var missed := 0
func click(p: Vector2, button := 2) -> void:
	p = root.get_final_transform() * p          # events arrive in window pixels, which differ from the view's when there is no display
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = button as MouseButton
		b.pressed = down
		b.position = p
		b.global_position = p
		Input.parse_input_event(b)
	Input.flush_buffered_events()

func view() -> UnitView:
	return g.views[g.me.id]

func spot() -> Vector2:
	return Vector2(view().position.x, view().position.z)

func note(k: String, v: float) -> void:
	if not log_.has(k): log_[k] = []
	log_[k].append(v)

func _run() -> void:
	while main.match_view == null or main.match_view.hud == null or main.match_view.cam == null:
		await process_frame
	g = main.match_view
	g.hud.shop_open = false
	var w: World = g.world
	var me: Unit = g.me
	w.brains.clear()
	for h in w.heroes:
		if h != me: h.pos = Vector2(150, 50); h.prev = h.pos
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	me.pos = Vector2(60, 50)
	me.prev = me.pos
	w.cmd_stop(me)
	for i in int(fps): await process_frame
	var px: float = (g.screen_of(me.pos + Vector2(1, 0)) - g.screen_of(me.pos)).length()
	# Clicks at random moments within a step, from a standstill, then reversing and turning at a run
	for round_ in 14:
		var heading := Vector2(1, 0) if round_ % 2 == 0 else Vector2(-1, 0)
		await one("start", me.pos + heading.rotated(rng.randf_range(-0.5, 0.5)) * 6.0, px)
		for i in rng.randi_range(18, 34): await process_frame
		await one("reverse", me.pos - heading * 6.0, px)
		for i in rng.randi_range(18, 34): await process_frame
		await one("side", me.pos + Vector2(0, 3.0 if round_ % 4 < 2 else -3.0), px)
		for i in rng.randi_range(18, 34): await process_frame
		w.cmd_stop(me)
		me.pos = Vector2(60, 50)
		me.prev = me.pos
		me.goal = me.pos
		for i in int(fps * 0.6) + rng.randi_range(0, 5): await process_frame
	# A long straight run: is the motion even, and where is the hero on the screen?
	w.cmd_move(me, me.pos + Vector2(24, 0))
	for i in int(fps * 1.5): await process_frame
	var last := spot()
	var sp: Array[float] = []
	var at: Array[float] = []
	var foc: Vector2 = g.focus
	var cam_sp: Array[float] = []
	for i in int(fps * 2.0):
		await process_frame
		sp.append(spot().distance_to(last) * fps)
		cam_sp.append((g.focus - foc).length() * fps)
		foc = g.focus
		last = spot()
		at.append(g.screen_of(spot()).x)
	print("AIM    %d clicks landed more than a unit from where they were aimed" % missed)
	print("RUN    drawn speed %.3f  uneven %.1f%%   hero on screen wobbles %.2f px   camera speed uneven %.1f%%   camera centre is %.2f units ahead of the hero" % [mean(sp), 100.0 * dev(sp) / mean(sp), dev(at), 100.0 * dev(cam_sp) / mean(cam_sp), g.focus.x - spot().x])
	print("LAG    drawn position is %.3f units (%.0f ms) from the rules' newest position while running" % [me.pos.x - spot().x, 1000.0 * (me.pos.x - spot().x) / me.ms_now])
	for k: String in log_:
		print("%-22s mean %6.1f   worst %6.1f" % [k, mean(log_[k]), (log_[k] as Array).max()])
	quit()

func mean(a: Array) -> float:
	return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxf(1.0, a.size())

func dev(a: Array) -> float:
	var m := mean(a)
	return sqrt(a.reduce(func(x: float, y: float) -> float: return x + (y - m) * (y - m), 0.0) / maxf(1.0, a.size()))

## Clicks at a place and follows what can be seen, frame by frame. Times are from the click to the END of the frame that shows it.
func one(name_: String, dest: Vector2, px: float) -> void:
	await process_frame
	var p0 := spot()
	var run0 := Vector2.ZERO
	var prev := p0
	await process_frame
	run0 = spot() - prev
	prev = spot()
	var yaw0 := view().yaw
	var sp0: Vector2 = g.screen_of(dest)
	var from := spot()
	click(sp0)
	if g.me.goal.distance_to(dest) > 1.0: missed += 1                          # this frame's nodes have not run yet, as with a real mouse event
	var ms := 1000.0 / fps
	var turned := -1.0
	var moved := -1.0
	var faced := -1.0
	var want := -(dest - from).angle()
	for f in int(fps * 0.8):
		await process_frame             # the frame with the click has now been drawn
		var t := (f + 1) * ms
		var free := from + run0 * (f + 1)            # where it would have been without the click
		if moved < 0.0 and (spot() - free).length() * px >= 1.0: moved = t
		if turned < 0.0 and absf(wrapf(view().yaw - yaw0, -PI, PI)) > 0.035: turned = t
		if faced < 0.0 and absf(wrapf(view().yaw - want, -PI, PI)) < 0.17: faced = t
	if moved > 0.0: note(name_ + ": first px moved", moved)
	if turned > 0.0: note(name_ + ": first turn", turned)
	if faced > 0.0: note(name_ + ": facing it", faced)
