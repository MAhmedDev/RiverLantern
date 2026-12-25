extends SceneTree
## Drives the real game with synthetic mouse and keyboard events and checks that each control works.
## tools/screen.sh godot --path . -s tools/play_test.gd -- hero=carmela seed=3
const Sim := preload("res://tools/sim_match.gd")
var main: Node
var fails := 0

func _initialize() -> void:
	main = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	_run()

func check(label: String, ok: bool, extra := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, extra])
	if not ok:
		fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func mouse(p: Vector2, button := 0, alt := false) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.warp_mouse(p)
	Input.parse_input_event(m)
	await process_frame
	await process_frame
	if button > 0:
		for down: bool in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = button as MouseButton
			b.pressed = down
			b.position = p
			b.global_position = p
			b.alt_pressed = alt
			Input.parse_input_event(b)
			await process_frame
			await process_frame

func key(k: Key, ctrl := false, hold := 0.0) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		e.ctrl_pressed = ctrl
		Input.parse_input_event(e)
		await process_frame
		await process_frame
		if down and hold > 0.0:
			await wait(hold)

func _run() -> void:
	root.disable_3d = not "draw=1" in OS.get_cmdline_user_args()      # these check input and rules; draw=1 brings the picture back
	while main.match_view == null or main.match_view.hud == null or main.match_view.cam == null:
		await process_frame
	await wait(0.5)
	var g: MatchView = main.match_view
	var me := g.me
	var w := g.world
	var hud := g.hud
	check("player hero has no bot", me.is_player and w.brains[0].bots.size() == 4)
	check("shop opens at start", hud.shop_open)
	# Buy the cheapest suggested part by clicking its tile.
	var gold := me.gold
	hud._tab(5)
	await process_frame
	await process_frame
	await mouse(Vector2(60 + 120, 70 + 105), 1)
	check("click buys an item", me.items.size() == 1 and me.gold < gold, str(me.items))
	await key(KEY_P)
	check("P closes shop", not hud.shop_open)
	await key(KEY_Q, true)
	check("Ctrl+Q learns Q", me.ranks[0] == 1, str(me.ranks))
	var p0 := me.pos
	var dest := g.screen_of(me.pos + Vector2(7, 0))
	await mouse(dest, 2)
	await wait(1.2)
	check("right click moves", me.pos.distance_to(p0) > 1.5, "%.1f units" % me.pos.distance_to(p0))
	await key(KEY_S)
	var at := me.pos
	await wait(0.3)
	check("S stops", me.pos.distance_to(at) < 0.3)
	await mouse(g.screen_of(me.pos + Vector2(5, 0)))
	await key(KEY_Q)
	check("Q casts and starts cooldown", me.cd[0] > w.t)
	await wait(0.6)
	var before := me.pos
	await mouse(g.screen_of(me.pos + Vector2(4, 0)))
	var aimed := g.ground_at(root.get_mouse_position())
	await key(KEY_D)
	check("D blinks", me.pos.distance_to(before) > 2.5, "%.1f units, from %s aimed at %s, now %s, cooldown %.0f, casting %s, order %d" % [me.pos.distance_to(before), before, aimed, me.pos, me.cd[4] - w.t, me.casting(), me.order])
	# Drop next to the enemy wave and attack-move into it.
	w.gate_open[0][0] = false
	while w.t < 45.0:
		w.step()
	w.events.clear()
	var foe: Unit = w.lane_minions[1][1][0]
	me.pos = w.map.clamp_walk(foe.pos + Vector2(-4.5, 0))
	me.prev = me.pos
	for i in 10:
		await process_frame
	foe = w.lane_minions[1][1][0]
	var hp := foe.hp
	await mouse(g.screen_of(foe.pos, 0.4), 2)
	check("right click targets a minion", me.order == Unit.Order.ATTACK and me.target != null, me.target.key if me.target else "none")
	await wait(1.2)
	check("attack deals damage", foe.hp < hp or not foe.alive)
	await key(KEY_A)
	await mouse(g.screen_of(me.pos + Vector2(2, 0)), 1)
	check("A + click attack-moves", me.order in [Unit.Order.AMOVE, Unit.Order.ATTACK])
	# Rally allies
	await mouse(g.screen_of(me.pos + Vector2(-2, 0)))
	await key(KEY_G)
	await wait(1.3)
	var n := 0
	for b: Bot in w.brains[0].bots:
		if b.job.get("type", "") == "rally":
			n += 1
	check("G calls allies", n > 0, "%d bots responding" % n)
	# Minimap click moves the camera
	await mouse(hud.map_rect.position + hud.map_rect.size * Vector2(0.8, 0.5), 1)
	check("minimap click moves camera", g.focus.x > 100.0 and not g.locked, str(g.focus))
	await key(KEY_Y)
	check("Y locks camera", g.locked)
	await key(KEY_3)
	check("3 speaks with the hands", g.bubbles.get(me.id, {}).get("hand", -1) == 2, str(g.bubbles.get(me.id, {})))
	await key(KEY_1)
	check("one gesture at a time", g.bubbles.get(me.id, {}).get("hand", -1) == 2)
	await key(KEY_ESCAPE)
	var t0 := w.t
	await wait(0.3)
	check("Esc pauses", g.paused and is_equal_approx(w.t, t0))
	var env: Environment = g.scenery.get_node("Env").environment
	var was := int(g.settings.get("quality", 1))
	hud._graphics()
	var stepped := int(g.settings.quality) == (was + 1) % 3 and env.ssao_enabled == (int(g.settings.quality) == 2)
	hud._graphics()
	hud._graphics()
	check("graphics preset changes mid-match", stepped and int(g.settings.quality) == was and env.ssao_enabled == (was == 2))
	await key(KEY_ESCAPE)
	await wait(0.2)
	check("Esc resumes", not g.paused and w.t > t0)
	me.pos = Vector2(40, 50)
	me.prev = me.pos
	await key(KEY_S)
	await key(KEY_B)
	check("B starts returning home", me.recall_end > 0.0)
	hud.hints.now = ""
	g.settings["seen"] = []
	hud.hints.tell("horn")
	var told: String = hud.hints.now
	hud.hints.now = ""
	hud.hints.tell("horn")
	check("a hint is told once", told == "horn" and hud.hints.now == "")
	# End the match and go back to the menu.
	w.cores[1].hp = 1.0
	for s in w.structures:
		if s.team == 1 and s.tier == 3 and s.kind == Unit.Kind.TOWER:
			s.alive = false
	w.damage(me, w.cores[1], 5000.0, "true", {})
	await wait(0.5)
	check("destroying the Great Oven wins", hud.result == 1 and g.over)
	hud.curtain = 0.0
	await wait(0.3)
	var on_paper: Array = hud.buttons.duplicate()
	check("the paper is out and says who won", on_paper.size() == 2 and "Marinara" in str(g.paper.page.lead))
	on_paper[0].cb.call()
	await wait(0.2)
	check("the scores are behind it", hud.scores and hud.prizes.size() > 0)
	hud.leave.emit()
	await wait(0.5)
	check("returns to menu", main.menu != null and main.match_view == null)
	var bare := 0
	for i in 4:                       # easy bots think least often, and used to walk off with all their gold
		var home: World = Sim.setup(GameMap.new(), 40 + i, ["easy", "normal"])
		while home.t < 20.0:
			home.step()
			home.events.clear()
		bare += home.heroes.filter(func(h: Unit) -> bool: return h.items.is_empty()).size()
		home.dispose()
	check("bots shop before they leave home", bare == 0)
	print("DONE fails=%d" % fails)
	quit(1 if fails else 0)
