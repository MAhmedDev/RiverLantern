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

## Waits in match time while a match is running, so that a slow computer does not change the result.
func wait(s: float) -> void:
	var g: MatchView = main.match_view
	if g == null or g.world == null or g.paused or g.over:
		await create_timer(s).timeout
		return
	var stop := g.world.t + s
	var limit := Time.get_ticks_msec() + int(s * 10000.0) + 1000
	while is_instance_valid(g) and g.world and g.world.t < stop and not g.paused and not g.over and Time.get_ticks_msec() < limit:
		await process_frame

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

## Clicks a button of a page by what is written on it, with the mouse; n: which one, if several say the same.
func _press(ui: Ui, label: String, n := 0) -> void:
	Ui.spying = true
	ui.queue_redraw()
	await process_frame
	await process_frame
	Ui.spying = false
	var found := Ui.noted.filter(func(t: Array) -> bool: return t[0] == ui and t[2] == label)
	if n < found.size():
		await mouse(found[n][1].get_center(), 1)
		await process_frame
	else:
		print("no button says ", label)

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

## Waits until something is true, up to a limit in seconds of match time. Returns whether it came true.
func until(what: Callable, limit := 1.5) -> bool:
	var w: World = main.match_view.world
	var stop := w.t + limit
	var real := Time.get_ticks_msec() + int(limit * 10000.0) + 1000
	while not what.call():
		if w.t > stop or Time.get_ticks_msec() > real:
			return false
		await process_frame
	return true

## A right click with no travel time before it.
func click_now(p: Vector2) -> void:
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_RIGHT
		b.pressed = down
		b.position = p
		b.global_position = p
		Input.parse_input_event(b)

func press(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)

## Timing of keys and attacks: early presses, orders during casts and dashes, breaking off a swing.
func _hands(g: MatchView, me: Unit, w: World) -> void:
	var ranks := me.ranks.duplicate()
	var fresh := func() -> void:
		me.cd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		me.mana = me.max_mana
		me.atk_ready = 0.0
		w.cmd_stop(me)
	me.ranks = [1, 1, 1, 0]
	var spot := Vector2(70, 50)
	me.pos = spot
	me.prev = spot
	await wait(0.4)
	fresh.call()
	await mouse(g.screen_of(me.pos + Vector2(4, 0)))
	press(KEY_Q)
	await until(me.casting)
	await mouse(g.screen_of(me.pos + Vector2(-4, 0)), 2)
	await wait(0.8)
	check("move ordered during a cast starts after it", me.pos.x < spot.x - 1.0 and me.cd[0] > w.t, "%.1f units" % (spot.x - me.pos.x))
	fresh.call()
	press(KEY_Q)
	await until(me.casting)
	press(KEY_E)
	await until(func() -> bool: return me.cd[2] > w.t)
	check("key pressed during a cast goes off after it", me.cd[0] > w.t and me.cd[2] > w.t)
	await wait(0.5)
	fresh.call()
	me.cd[0] = w.t + 0.15
	press(KEY_Q)
	await wait(0.5)
	check("key pressed 150 ms early is kept", me.cd[0] > w.t + 1.0)
	await wait(0.3)
	fresh.call()
	me.cd[0] = w.t + 0.9
	press(KEY_Q)
	await wait(1.3)
	check("key pressed far too early is not kept", me.cd[0] < w.t)
	fresh.call()
	me.stun_until = w.t + 0.12
	press(KEY_Q)
	await wait(0.5)
	check("key pressed 120 ms before a stun ends is kept", me.cd[0] > w.t + 1.0)
	await wait(0.3)
	fresh.call()
	await mouse(g.screen_of(me.pos + Vector2(4, 0)))
	var from := me.pos
	press(KEY_Q)
	await until(me.casting)
	press(KEY_D)
	await until(func() -> bool: return me.pos.distance_to(from) > 2.0, 0.2)
	var kept := me.casting()
	await until(func() -> bool: return not w.shots.is_empty(), 0.5)
	check("Blink works during a cast and carries it along", kept and me.pos.distance_to(from) > 2.0 and not w.shots.is_empty() and w.shots[0].pos.distance_to(from) > 2.0, "%.1f units" % me.pos.distance_to(from))
	await wait(0.4)
	fresh.call()
	await mouse(g.screen_of(me.pos + Vector2(4, 0)))
	press(KEY_E)
	await until(func() -> bool: return me.dash_left > 0.0)
	press(KEY_Q)
	var both: bool = await until(func() -> bool: return me.casting() and me.dash_left > 0.0, 0.3)
	check("wind-up overlaps a dash", both)
	await wait(0.6)
	fresh.call()
	from = me.pos
	press(KEY_E)
	await until(func() -> bool: return me.dash_left > 0.0)
	await mouse(g.screen_of(me.pos + Vector2(0, 4)), 2)
	await wait(0.9)
	check("move ordered during a dash starts after it", me.pos.y > from.y + 1.0, "%.1f units" % (me.pos.y - from.y))
	# A dummy to hit
	var foe: Unit = null
	for b: Bot in w.brains[1].bots.duplicate():
		if foe == null:
			foe = b.me
			w.brains[1].bots.erase(b)
	w.cmd_stop(foe)
	me.pos = spot
	me.prev = spot
	foe.pos = spot + Vector2(4.5, 0)
	foe.prev = foe.pos
	foe.max_hp = 9000.0
	foe.hp = 9000.0
	await wait(0.4)
	fresh.call()
	click_now(g.screen_of(foe.pos, 0.9))
	await until(func() -> bool: return me.windup_target == foe)
	var began := w.t
	click_now(g.screen_of(me.pos + Vector2(-3, 0)))
	await until(func() -> bool: return me.windup_target == null)
	var cost := me.atk_ready - w.t
	await wait(0.4)
	check("moving during a wind-up breaks off the attack", me.windup_target == null and me.swung_at < began and cost > 0.1 and cost < 0.6, "weapon back in %.2f s" % cost)
	me.pos = spot
	me.prev = spot
	await wait(0.3)
	fresh.call()
	var back := g.screen_of(me.pos + Vector2(-3, 0))
	await mouse(g.screen_of(foe.pos + Vector2(-1.5, 1.0)))
	fresh.call()
	press(KEY_X)      # the pointer is on open ground, but the dummy is in reach and closest to it
	var swung: bool = await until(func() -> bool: return me.windup_target == foe, 0.6)
	check("X attacks what is closest to the pointer", swung, "order %d, distance %.1f, pointer %.1f from it, seen %s" % [me.order, me.pos.distance_to(foe.pos), g.ground_at(root.get_mouse_position()).distance_to(foe.pos), w.sees(0, foe)])
	await until(func() -> bool: return me.windup_target == null)
	var landed := me.swung_at > w.t - 0.3
	click_now(back)
	await until(func() -> bool: return me.ms_now > me.ms * 1.2, 0.3)
	var quick := me.ms_now > me.ms * 1.2
	await wait(0.6)
	check("moving right after the wind-up keeps the attack and quickens the step", landed and quick and me.pos.x < spot.x - 0.5, "landed %s, quick %s" % [landed, quick])
	me.atk_ready = w.t + 5.0
	press(KEY_E)
	await until(func() -> bool: return me.cd[2] > w.t)
	check("Backstep readies the weapon", me.atk_ready <= w.t)
	await wait(0.5)
	fresh.call()
	me.ranks.assign(ranks)
	foe.pos = w.map.fountain[1]
	foe.prev = foe.pos
	w.recalc(foe)
	foe.hp = foe.max_hp

## The water taxi with the mouse alone, and with a finger that is slow to let go.
func _boat(g: MatchView, me: Unit, w: World) -> void:
	var was := me.pos
	var x: Dictionary = w.taxis[1]
	while w.t < World.TAXI_FIRST + 1.0:
		w.step()
	w.events.clear()
	x.rider = null
	x.pos = x.home
	x.way = PackedVector2Array()
	me.last_hurt = -9.0
	me.hp = me.max_hp
	me.pos = w.map.settle(x.home + Vector2(1.5, -3.5))
	me.prev = me.pos
	g.locked = true
	await wait(0.4)
	await slow_click(g.screen_of(x.pos, 0.5))
	check("a slow right click on the boat gets in", await until(func() -> bool: return me.boat == 1, 3.0), "hail %d, %.1f from it" % [me.hail, me.pos.distance_to(x.pos)])
	await wait(0.2)
	await slow_click(g.screen_of(x.home + Vector2(0.4, 3.6)))
	await wait(1.2)
	check("a click on the water steers it", me.boat == 1 and me.pos.y > x.home.y + 2.0, str(me.pos))
	var shore := w.map.settle(Vector2(74, 63))
	await slow_click(g.screen_of(shore))
	check("a click on land gets out and walks on", await until(func() -> bool: return me.boat < 0 and me.pos.distance_to(shore) < 1.2, 5.0), "boat %d, at %s, wanted %s" % [me.boat, me.pos, shore])
	me.pos = was
	me.prev = was
	await key(KEY_S)
	await wait(0.2)

## Down, a quarter of a second, up.
func slow_click(p: Vector2) -> void:
	await mouse(p)
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_RIGHT
		b.button_mask = MOUSE_BUTTON_MASK_RIGHT if down else 0 as MouseButtonMask
		b.pressed = down
		b.position = p
		b.global_position = p
		Input.parse_input_event(b)
		if down:
			await wait(0.25)
	await process_frame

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
	# The big button on the first page buys what the build asks for; a right click on the shelf buys anything.
	var gold := me.gold
	hud._tab(0)
	await process_frame
	await process_frame
	var big := hud.buttons.filter(func(b: Dictionary) -> bool: return b.rect.size.is_equal_approx(Vector2(190, 48)))
	await mouse(big[0].rect.get_center() if not big.is_empty() else Vector2.ZERO, 1)
	check("the big button buys an item", me.items.size() == 1 and me.gold < gold, str(me.items))
	hud._tab(1)
	await process_frame
	await process_frame
	gold = me.gold
	var tile := hud.buttons.filter(func(b: Dictionary) -> bool: return b.get("right", Callable()).is_valid() and b.right.get_bound_arguments() == ["tomato"])
	await mouse(tile[0].rect.get_center() if not tile.is_empty() else Vector2.ZERO, 2)
	check("a right click buys from the shelf", me.items.has("tomato") and me.gold < gold, str(me.items))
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
	await _hands(g, me, w)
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
	for m: Unit in w.lane_minions[1][1]:
		if m.alive and (not foe.alive or m.hp > foe.hp):
			foe = m
	var hp := foe.hp
	click_now(g.screen_of(foe.pos, 0.4))
	await until(func() -> bool: return me.order == Unit.Order.ATTACK, 0.3)
	check("right click targets a minion", me.order == Unit.Order.ATTACK and me.target != null, me.target.key if me.target else "none")
	await until(func() -> bool: return foe.hp < hp or not foe.alive, 3.0)
	check("attack deals damage", foe.hp < hp or not foe.alive, "%s, order %d, distance %.1f" % [me.target.key if me.target else "no target", me.order, me.pos.distance_to(foe.pos)])
	await key(KEY_A)
	await mouse(g.screen_of(me.pos + Vector2(2, 0)), 1)
	check("A + click attack-moves", me.order in [Unit.Order.AMOVE, Unit.Order.ATTACK])
	# The man with the coat: T buys, and throws what he sold
	var kept := [me.pos, me.gold, me.items.duplicate()]
	me.items.clear()
	me.gold = 4000.0
	w.coat.merge({"spot": 0, "item": "red_horn", "trick": true, "until": w.t + 30.0}, true)
	me.pos = w.coat_pos()
	await key(KEY_T)
	check("T buys from the man with the coat", me.brick and me.gold > 3900.0 and me.gold < 4000.0, "%.0f gold left" % me.gold)
	await mouse(g.screen_of(me.pos + Vector2(-3, 0)))
	await key(KEY_T)
	check("T throws the brick", not me.brick)
	me.pos = kept[0]
	me.gold = kept[1]
	me.items.assign(kept[2])
	w.recalc(me)
	await wait(0.2)
	await _boat(g, me, w)
	# Orders to the team: Enter opens the list, a number picks
	await key(KEY_ENTER)
	var opened: bool = g.hud.talking
	await key(KEY_1)
	check("Enter and 1 ask the team to group", opened and not g.hud.talking and (w.brains[0] as TeamBrain).order.get("type", "") == "follow")
	# Undo in the shop
	kept = [me.pos, me.gold, me.items.duplicate()]
	me.pos = w.map.fountain[me.team]
	await wait(0.1)
	me.gold = 3000.0
	me.items.clear()
	w.buy(me, "boots")
	await key(KEY_Z)
	check("Z takes back a purchase", me.items.is_empty() and me.gold >= 3000.0)
	me.pos = kept[0]
	me.gold = kept[1]
	me.items.assign(kept[2])
	w.recalc(me)
	await wait(0.2)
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
	await _press(hud, "Screen")
	await _press(hud, ">", 0)
	var stepped := int(g.settings.quality) == (was + 1) % 3 and env.ssao_enabled == (int(g.settings.quality) == 2)
	await _press(hud, ">", 0)
	await _press(hud, ">", 0)
	check("graphics change on the settings page", stepped and int(g.settings.quality) == was and env.ssao_enabled == (was == 2))
	await _press(hud, "Game")
	var size0 := SettingsPage.panel_size(g.settings)
	await _press(hud, ">", 0)
	check("the panels change size", SettingsPage.panel_size(g.settings) != size0 and size0 == 80, "%d, was %d" % [SettingsPage.panel_size(g.settings), size0])
	await _press(hud, "<", 0)
	await key(KEY_ESCAPE)
	await wait(0.2)
	check("Esc resumes", not g.paused and w.t > t0)
	me.pos = Vector2(40, 50)
	me.prev = me.pos
	await key(KEY_S)
	await key(KEY_B)
	for z: int in SettingsPage.SIZES:           # the small map and the shop button answer where they are drawn, in every size
		g.settings["hud"] = z
		await wait(0.2)
		g.focus = Vector2(40, 50)
		await mouse(hud.map_rect.position + hud.map_rect.size * Vector2(0.75, 0.5), 1)
		var there := g.focus.distance_to(Vector2(GameMap.W * 0.75, GameMap.H * 0.5)) < 2.0
		me.gold = floorf(me.gold) + 0.01       # so that the words on the button stay the same while we look for it
		await _press(hud, "%d gold" % int(me.gold))
		check("small map and shop button at %d%%" % z, there and hud.shop_open, "camera at %s, shop %s" % [g.focus, hud.shop_open])
		hud.shop_open = false
	g.settings.erase("hud")
	g.locked = true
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
