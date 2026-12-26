extends SceneTree
## Small staged situations with a known right answer, for rules that are easy to break and hard to notice in a match.
## godot --headless --path . -s tools/rules_test.gd        Exit code: how many are wrong.
const Match := preload("res://tools/sim_match.gd")
var bad := 0

func ok(what: String, good: bool, extra := "") -> void:
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, extra])
	bad += 0 if good else 1

## A world with ten heroes and nobody at the controls.
func world(first := "") -> World:
	var w := World.new(7)
	for role: String in Heroes.ROLES:
		var two := Heroes.pair(role, w.rng, [first])
		for team in 2:
			w.add_hero(two[team], team)
	w.next_wave = INF
	return w

func _init() -> void:
	_tower()
	_mountain()
	_area()
	_crossing()
	_ferry()
	_branch()
	_puddle()
	_rumour()
	_steps()
	_taxi()
	_vanish_aboard()
	_knocked()
	_wade()
	_hunt()
	_cook()
	_bargain()
	_toppings()
	_last_resort()
	_undo()
	_pavement()
	_rested()
	_orders()
	for n in 3:                                      # the first, second and third hero of every place
		_dash(n)
	quit(bad)

## Levels 4, 8 and 12 bring a topping: three different ones to choose from, and each does what its card says.
func _toppings() -> void:
	var w := world("gennaro")
	var g: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.key == "gennaro")[0]
	var foe: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team != g.team)[0]
	var got := {}
	while g.level < World.MAX_LEVEL:
		w.gain_xp(g, 50.0)
		if g.picks > got.size() + 0 and not got.has(g.level):
			got[g.level] = g.offered.size()
	ok("a topping at levels 4, 8 and 12", got.keys() == Toppings.AT and g.picks == 3, str(got))
	var twice := 0
	for n in 60:
		var o := Toppings.offers(g, w.luck)
		if o.size() != 3 or o[0][0] == o[1][0] or o[1][0] == o[2][0] or o[0][0] == o[2][0] or (o[0][1] == o[1][1] and o[1][1] == o[2][1]):
			twice += 1
	ok("three different toppings, not all for one key", twice == 0)
	g.ranks = [5, 5, 5, 3]
	var before := g.ability(0)
	g.offered = [["basil", 0], ["truffle", 0], ["mozzarella", 0]]
	ok("choosing one puts it on", w.top(g, 0) and g.toppings[0] == ["basil"] and g.picks == 2)
	ok("basil: sooner again, and only that ability", is_equal_approx(Heroes.val(g.ability(0).cd, 5), Heroes.val(before.cd, 5) * 0.82) and g.ability(1) == Heroes.ability("gennaro", 1))
	ok("no card, no topping", not w.top(g, 9) and g.picks == 2)
	g.pos = Vector2(80, 50)
	foe.pos = g.pos + Vector2(1.5, 0)
	g.toppings[0] = ["mozzarella", "garlic", "chilli", "anchovy"]
	g.hp = 300.0
	w._top_hit(g, 0, foe, 100.0)
	w._update_hero(foe)
	ok("anchovies heal, mozzarella slows, garlic weakens", is_equal_approx(g.hp, 320.0) and foe.ms_now < foe.ms and foe.jinx_until > w.t, "%.0f" % g.hp)
	var one := _helping(false)
	var two := _helping(true)
	ok("a second helping: once more, with 40% of it", absf(two / one - 1.4) < 0.03, "%.2f times the damage" % (two / one))
	w.dispose()

## How much a blast does to somebody who stands still, without and with a second helping.
func _helping(again: bool) -> float:
	for k: String in Heroes.DB:
		for slot in 3:
			var a := Heroes.ability(k, slot)
			if k == "fiammetta" or a.kind != "blast" or not a.has("dmg") or a.has("stun"):      # her passive adds to every second hit
				continue
			var w := world(k)
			var u: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.key == k)[0]
			var v: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team != u.team)[0]
			for h in w.heroes:
				h.pos = w.map.fountain[h.team]
			u.pos = Vector2(78, 50)
			v.pos = Vector2(82, 50)
			v.max_hp = 9000.0
			v.hp = 9000.0
			v.hreg = 0.0
			u.mana = 999.0
			u.ranks[slot] = 1
			u.toppings[slot] = ["seconds"] if again else []
			for i in 15:
				w.step()
			v.hp = 9000.0
			w.cast(u, slot, v.pos)
			for i in 90:
				v.stun_until = w.t + 1.0
				u.stun_until = w.t + 1.0 if i > 40 else u.stun_until
				w.step()
			var hurt := 9000.0 - v.hp
			w.dispose()
			return maxf(hurt, 0.01)
	return 0.01

## The items that come to the rescue do it once, and garlic makes healing weaker.
func _last_resort() -> void:
	var w := world()
	var u: Unit = w.heroes[0]
	var foe: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team != u.team)[0]
	u.items.assign(["second_slice"])
	w.recalc(u)
	w.damage(foe, u, 99999.0, "true", {})
	var once := u.alive and u.hp > 0.0
	w.damage(foe, u, 99999.0, "true", {})
	ok("the second slice saves you once", once and not u.alive)
	foe.items.assign(["garlic"])
	w.recalc(foe)
	var v: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team == u.team and h.alive)[0]
	v.hp = 200.0
	w.heal(v, v, 100.0, true)
	var whole := v.hp - 200.0
	w.damage(foe, v, 10.0, "magic", {})
	v.hp = 200.0
	w.heal(v, v, 100.0, true)
	ok("garlic breath makes healing a third weaker", absf((v.hp - 200.0) / whole - 0.65) < 0.02, "%.0f instead of %.0f" % [v.hp - 200.0, whole])
	w.dispose()
## What was bought or sold by mistake can be taken back in full, until the hero leaves home.
func _undo() -> void:
	var w := world()
	var u := w.heroes[0]
	w.step()
	u.gold = 3000.0
	u.items.assign(["boots"])
	var cheap: String = Items.DB.keys().filter(func(k: String) -> bool: return not Items.DB[k].has("from") and Items.DB[k].cost < 900 and k != "boots" and not Items.DB[k].has("starter"))[0]
	w.buy(u, cheap)
	var less := u.gold
	w.sell(u, 0)
	ok("undo gives a sale back", w.undo(u) and u.items == ["boots", cheap] and is_equal_approx(u.gold, less))
	ok("undo gives a purchase back in full", w.undo(u) and u.items == ["boots"] and is_equal_approx(u.gold, 3000.0) and not w.undo(u))
	w.buy(u, cheap)
	u.pos = w.map.fountain[u.team] + (w.map.core[0] - w.map.fountain[0]).normalized() * 20.0 * (1.0 if u.team == 0 else -1.0)
	w.step()
	u.pos = w.map.fountain[u.team]
	w.step()
	ok("no undo after leaving home", not w.undo(u) and u.items.has(cheap))

## The pavement is for walking on, the same on both halves, and never leads through a block into another street.
func _pavement() -> void:
	var m := GameMap.new()
	var open := 0
	var odd := 0
	for y in GameMap.H:
		for x in GameMap.W:
			var i := y * GameMap.W + x
			open += int(m.walk[i] == 1 and m.street[i] == 0)
			odd += int(m.walk[i] != m.walk[y * GameMap.W + GameMap.W - 1 - x])
	ok("one can walk on the pavement, alike on both halves", open > 900 and odd == 0, "%d m2, %d uneven" % [open, odd])

## Whoever comes from home walks faster, until the first blow.
func _rested() -> void:
	var w := world()
	var u := w.heroes[0]
	var foe: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team != u.team)[0]
	w.t = 100.0
	w.step()
	u.pos = w.map.core[u.team]
	w.step()
	var quick := u.ms_now
	w.damage(foe, u, 10.0, "phys", {})
	w.step()
	ok("quick feet from home, until the first blow", quick > u.ms * 1.7 and u.ms_now < u.ms * 1.05, "%.2f then %.2f" % [quick, u.ms_now])

## The team does what the player asks, answers, and says no when it would only lose.
func _orders() -> void:
	var w := Match.setup(GameMap.new(), 5, ["hard", "hard"])
	while w.t < 200.0:
		w.step()
	var b: TeamBrain = w.brains[0]
	var me: Unit = b.bots[2].me
	b.bots.remove_at(2)                              # that one is played by us
	var said := []
	b.ask(0, me)
	for i in 75:
		w.step()
		for e in w.events:
			if e.t == "say" and e.team == 0:
				said.append(e.text)
		w.events.clear()
	ok("group with me: they come and say so", b.bots.any(func(x: Bot) -> bool: return x.job.type == "rally") and not said.is_empty(), str(said))
	var down := 0
	for h in w.heroes:                               # three of theirs are out of it: now is the time
		if h.team == 1 and down < 3:
			h.alive = false
			h.respawn_at = w.t + 60.0
			down += 1
	b.ask(2, me)
	for i in 45:
		w.step()
	ok("push: the team plan is the one asked for", b.plan.get("asked", false) and b.plan.type == "siege" and b.bots.any(func(x: Bot) -> bool: return x.job.get("push", false)), str(b.plan.type))
	for h in w.heroes:
		if h.team == 0:
			h.hp = h.max_hp * 0.1
	b.ask(1, me)
	ok("no big monster when it is not there or cannot be won", b.order.is_empty() and not b.replies.is_empty(), b.replies[0].text)

## The slipper is for those who work the alleys, hits animals and never heroes, and an animal comes back stronger and pays guests less.
func _hunt() -> void:
	var w := world()
	var pro: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.role == "alleys" and h.team == 0)[0]
	var guest: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.role == "carry" and h.team == 0)[0]
	var foe: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team == 1)[0]
	ok("only the alleys get the slipper", pro.ability(5).kind == "smite" and guest.ability(5).kind == "mend")
	while w.t < World.CAMP_FIRST + 2.0:
		w.step()
	var first: Array[float] = []
	var got := {}
	for n in 3:
		var c := w.camps[0]
		while c.unit == null:
			w.step()
		var m: Unit = c.unit
		first.append(m.max_hp)
		var who: Unit = [pro, guest, pro][n]
		for h in w.heroes:
			h.pos = w.map.fountain[h.team]
		who.pos = m.pos + Vector2(2, 0)
		foe.pos = m.pos + Vector2(2.5, 0.5)
		for i in 15:                              # long enough to be seen
			w.step()
		var gold := who.gold
		var xp := who.xp
		var level := who.level
		if n == 0:
			var before := foe.hp
			who.cd[5] = 0.0
			var hp := m.hp
			ok("the slipper takes the animal, not the hero beside it", w.cast(who, 5, foe.pos) and foe.hp == before and absf(hp - m.hp - Heroes.slipper(who.level)) < 1.0, "%.0f off" % (hp - m.hp))
			who.cd[5] = 0.0
			w.monsters.map(func(o: Unit) -> void: if o != m: o.alive = false)
			ok("the slipper needs something to hit", not w.cast(guest, 5, m.pos) or guest.ability(5).kind == "mend")
		w.damage(who, m, 99999.0, "true", {})
		got[n] = [who.gold - gold, who.xp - xp if who.level == level else -1.0, m.bounty]
	ok("an animal comes back stronger each time", first[1] > first[0] * 1.08 and first[2] > first[1] * 1.05, "%.0f, %.0f, %.0f" % first)
	ok("those who work the alleys are paid more", absf(got[0][0] / got[0][2] - 1.0) < 0.02 and absf(got[1][0] / got[1][2] - World.GUEST) < 0.02, "%.0f and %.0f gold" % [got[0][0], got[1][0]])
	w.dispose()

## An animal's ingredient goes into the bag, helps a little, falls with its carrier, and three by the oven help everybody for a while.
func _cook() -> void:
	var w := world()
	var u: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team == 0)[0]
	var mate: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team == 0)[1]
	var foe: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team == 1)[0]
	while w.camps[0].unit == null:
		w.step()
	var m: Unit = w.camps[0].unit
	u.pos = m.pos + Vector2(2, 0)
	w.damage(u, m, 99999.0, "true", {})
	ok("a beaten animal gives its ingredient", u.bag.size() == 1 and u.bag[0] == World.FOOD[m.key], str(u.bag))
	u.bag.assign(["mozzarella", "anchovies", "clams"])
	w.recalc(u)
	var carrying := u.max_hp
	u.pos = w.map.clamp_walk(Vector2(60, 40))
	foe.pos = w.map.fountain[1]
	for h in w.heroes:
		if h != u:
			h.pos = w.map.fountain[h.team]
	w._kill(null, u)
	ok("who falls drops the ingredients", u.bag.is_empty() and w.food.size() == 3, "%d lying there" % w.food.size())
	w.recalc(u)
	ok("carrying mozzarella gives health", carrying > u.max_hp * 1.02, "%.0f to %.0f" % [u.max_hp, carrying])
	foe.pos = w.food[0].pos
	w._update_food()
	ok("a rival can pick them up", not foe.bag.is_empty() and w.food.size() < 3)
	w.food.clear()
	foe.bag.clear()
	var plain := [mate.max_hp, mate.haste]
	w.recalc(mate)
	mate.bag.assign(["mozzarella", "anchovies", "clams"])
	mate.pos = w.map.core[0] + Vector2(-4.5, 0)
	w._update_food()
	w.t += World.BAKING + 0.1
	w._update_food()
	var fed := [mate.max_hp, mate.haste]
	ok("three by the oven feed the whole team", mate.bag.is_empty() and w.kitchens[0].in.is_empty() and w.kitchens[0].until > w.t and fed[0] > plain[0] * 1.045 and fed[1] >= plain[1] + World.SLICE_HASTE - 0.1, "health %.0f to %.0f" % [plain[0], fed[0]])
	w.t = w.kitchens[0].until + 0.1
	w._update_food()
	ok("and then it is eaten up", absf(mate.max_hp - plain[0]) < 0.5, "%.0f, before %.0f" % [mate.max_hp, plain[0]])
	w.dispose()

## The man with the coat sells one thing under the price to whoever comes first, now and then it is a brick, and a brick stuns.
func _bargain() -> void:
	var w := world()
	var u: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team == 0)[0]
	var foe: Unit = w.heroes.filter(func(h: Unit) -> bool: return h.team == 1)[0]
	var halves := []
	for h in w.heroes:
		h.gold = 5000.0
	for n in 2:
		w.t = w.coat.at + 0.1
		w._update_coat()
		halves.append(w.coat_pos().x < GameMap.W * 0.5)
		if n == 0:
			var id: String = w.coat.item
			var cost := w.coat_price(u)
			w.coat.trick = false
			ok("he is out of reach from home", not w.coat_buy(u) and u.items.is_empty())
			u.pos = w.coat_pos()
			ok("he sells for less than the shop", w.coat_buy(u) and u.items.has(id) and absf(5000.0 - u.gold - cost) < 0.5 and cost < Items.DB[id].cost * 0.71, "%s for %d, not %d" % [id, cost, Items.DB[id].cost])
			ok("whoever comes first", w.coat.spot < 0 and not w.coat_buy(u))
	ok("one time on each half", halves[0] != halves[1])
	u.pos = w.coat_pos()
	u.items.clear()
	u.gold = 5000.0
	w.coat.trick = true
	ok("a brick costs only his fee", w.coat_buy(u) and u.brick and u.items.is_empty() and absf(5000.0 - World.COAT_FEE - u.gold) < 0.5)
	u.pos = w.map.clamp_walk(Vector2(80, 50))
	foe.pos = u.pos + Vector2(4, 0)
	foe.prev = foe.pos
	var hp := foe.hp
	ok("one throw", w.throw_brick(u, foe.pos) and not w.throw_brick(u, foe.pos))
	for i in 12:
		w._update_shots()
	ok("a brick hurts and stuns", foe.hp < hp and foe.stunned(w.t), "%.0f off" % (hp - foe.hp))
	w.dispose()

## From the water beside each bridge a hero climbs straight onto it, wherever they stand.
func _steps() -> void:
	var w := world()
	var h := w.heroes[0]
	h.max_hp = 1e6
	var worst := 0.0
	for y: float in [50.0, 88.0, 12.0]:
		for from: Vector2 in [Vector2(77, 6), Vector2(80, 6), Vector2(83, 6), Vector2(77, -6), Vector2(80, -6), Vector2(83, -6)]:
			for to: Vector2 in [Vector2(76, 0), Vector2(80, 0), Vector2(84, 0)]:
				h.hp = h.max_hp
				h.pos = w.map.settle(Vector2(from.x, y + from.y))
				var a := h.pos
				w.cmd_move(h, Vector2(to.x, y + to.y))
				var went := 0.0
				for i in 300:
					var b := h.pos
					w.step()
					went += b.distance_to(h.pos)
					if h.pos.distance_to(h.goal) < 0.3:
						break
				worst = maxf(worst, went / a.distance_to(h.goal))
	ok("out of the water straight onto a bridge", worst < 1.35, "longest way %.2f of the shortest" % worst)

## Water slows a hero by a quarter, a bridge does not, and a way round it is taken when it is quicker.
func _wade() -> void:
	var w := world()
	var h := w.heroes[0]
	var took: Array[float] = []
	for y: float in [50.0, 63.0]:
		h.pos = w.map.settle(Vector2(78, y))
		w.cmd_move(h, Vector2(81.5, y))
		w.step()
		var a := h.pos
		for i in 15:
			w.step()
		took.append(a.distance_to(h.pos))
	ok("wading is slower than walking", absf(took[1] / took[0] - GameMap.WADE) < 0.03, "%.2f of the usual speed" % (took[1] / took[0]))
	var worst := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 300:
		var a := w.map.settle(Vector2(rng.randf_range(62, 98), rng.randf_range(8, 92)))
		var b := w.map.settle(Vector2(rng.randf_range(62, 98), rng.randf_range(8, 92)))
		var way := w.map.find_path(0, a, b)
		if w.map.walk_line(a, b):
			worst = maxf(worst, w.map.toil(a, way) - w.map.toil(a, PackedVector2Array([b])))
	ok("never a slower way than straight ahead", worst < 0.6, "worst %.2f" % worst)

## Knocked aside on the way, behind a corner too, a hero finds the way again without a new order.
func _knocked() -> void:
	var w := world()
	var h := w.heroes[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var lost: Array = []
	for i in 60:
		h.pos = w.map.settle(Vector2(rng.randf_range(30, 130), rng.randf_range(12, 88)))
		var to := w.map.settle(Vector2(rng.randf_range(30, 130), rng.randf_range(12, 88)))
		w.cmd_move(h, to)
		var most := w.t + w.map.toil(h.pos, h.path) / 3.0 + 8.0
		var knock := w.t + rng.randf_range(1.0, 5.0)
		while w.t < most and h.order == Unit.Order.MOVE:
			h.hp = h.max_hp
			w.step()
			if w.t >= knock:
				knock = INF
				w.shove(h, Vector2.from_angle(rng.randf() * TAU) * 3.5)
		if h.order == Unit.Order.MOVE or h.pos.distance_to(to) > 2.0:      # the very spot may be taken
			lost.append(h.pos.round())
	ok("knocked aside, a hero still arrives", lost.is_empty(), "%d of 60 did not, at %s" % [lost.size(), lost])

## Get in, steer with the usual order to move, get out by going ashore.
## Pelejo and Bufeo vanish out of a boat: the boat is free again, and they come down on their feet where the ability says.
func _vanish_aboard() -> void:
	for who: String in ["pelejo", "bufeo"]:
		var w := World.new(7)
		var me := w.add_hero(who, 0)
		w.add_hero("gennaro", 1)
		w.next_wave = INF
		w.t = World.TAXI_FIRST + 1.0
		var x: Dictionary = w.taxis[0]
		w._enter_taxi(x, me)
		w._steer(x, w.map.taxi_ways[0].sample_baked(14.0))
		for i in 15:
			w.step()
		me.ranks[3] = 1
		me.mana = me.max_mana
		var from := me.pos
		w._fire(me, 3, from + Vector2(6, 0), null)
		var free: bool = me.inside == me and me.boat < 0 and x.rider == null
		var to := me.drop_to
		var stop := w.t + 5.0
		while me.inside != null and w.t < stop:
			w.step()
		ok("%s vanishes out of a boat and lands on his feet" % who, free and me.inside == null and me.boat < 0 and w.map.walkable(me.pos) and me.pos.distance_to(to) < 0.5, "%s, meant %s" % [me.pos, to])
		w.dispose()

func _taxi() -> void:
	for line in 2:
		var side: String = ["north", "south"][line]
		var w := world()
		var h := w.heroes[line]
		var x: Dictionary = w.taxis[line]
		while w.t < World.TAXI_FIRST:
			w.step()
		var run := func(until: Callable, most: float) -> bool:
			var stop := w.t + most
			while w.t < stop and not until.call():
				w.step()
			return until.call()
		h.pos = w.map.settle(Vector2(80, 50))
		w.cmd_board(h, line)
		var t0 := w.t
		ok("%s boat: one order to get in" % side, run.call(func() -> bool: return h.boat == line, 4.0), "%.1f s" % (w.t - t0))
		var out := w.map.taxi_ways[line].sample_baked(14.0)
		w.cmd_move(h, out)
		run.call(func() -> bool: return x.way.is_empty(), 6.0)
		ok("%s boat: goes where one points on the water and stays there" % side, h.boat == line and h.pos.distance_to(out) < 0.5 and h.pos == x.pos, str(h.pos))
		w.cmd_stop(h)
		w.step()
		ok("%s boat: S does not throw anybody out" % side, h.boat == line)
		var lane := Vector2(66, [12.0, 88.0][line])
		w.cmd_move(h, lane)
		t0 = w.t
		run.call(func() -> bool: return h.boat < 0, 8.0)
		var bank := h.pos
		ok("%s boat: a point on land takes it to the bank" % side, h.boat < 0 and absf(bank.y - lane.y) < 9.0, "out at %s after %.1f s" % [bank, w.t - t0])
		ok("%s boat: and the way goes on ashore" % side, run.call(func() -> bool: return h.pos.distance_to(lane) < 0.5, 8.0), str(h.pos))
		ok("%s boat: goes home by itself" % side, run.call(func() -> bool: return x.pos.distance_to(x.home) < 0.5, World.TAXI_BACK + 8.0), str(x.pos))
		h.pos = w.map.settle(x.home + Vector2(0, 1.5))
		w.cmd_board(h, line)
		run.call(func() -> bool: return h.boat == line, 3.0)
		w.cmd_move(h, out)
		for i in 45:
			w.step()
		w.shove(h, Vector2(1.5, 0))
		for i in 15:
			w.step()
		ok("%s boat: a knock ends the ride" % side, h.boat < 0 and x.rider == null and w.map.walkable(h.pos), str(h.pos))
		# from anywhere on this water to anywhere in the city: there is a way, it keeps to the water, and it does not land at the wrong end
		var lost := 0
		var dry := 0
		var worst := 0.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var cells: Array = []
		for i in GameMap.W * GameMap.H:
			if w.map.floats(GameMap._middle(i), line):
				cells.append(GameMap._middle(i))
		for i in 250:
			var a: Vector2 = cells[rng.randi() % cells.size()]
			var b := w.map.settle(Vector2(rng.randf_range(20, 140), rng.randf_range(10, 90)))
			var to := w.map.sail(line, a, b)
			if to.way.is_empty():
				lost += 1
				continue
			var end: Vector2 = to.way[-1]
			var at := a
			for p: Vector2 in to.way:
				for k in 9:
					if w.map.deep[w.map.cell(at.lerp(p, k / 8.0))] == 0:
						dry += 1
				at = p
			var best := INF
			for c: Vector2 in cells:
				best = minf(best, c.distance_to(b))
			worst = maxf(worst, end.distance_to(b) - best)
		ok("%s boat: every place can be headed for" % side, lost == 0 and dry == 0 and worst < 16.0, "%d places on the water, no way %d, over land %d, farthest from the nearest bank %.1f" % [cells.size(), lost, dry, worst])

func _tower() -> void:
	var w := world()
	var h := w.heroes[0]
	var s: Unit = w.structures.filter(func(x: Unit) -> bool: return x.team != h.team and x.tier == 0 and x.lane == 1)[0]
	h.max_hp = 100000.0
	h.hp = h.max_hp
	h.hreg = 0.0
	h.pos = w.map.clamp_walk(s.pos + Vector2(-5, 0))
	var hits: Array[float] = []
	for i in 300:
		w.step()
		for e in w.events:
			if e.t == "dmg" and e.v == h and e.u == s:
				hits.append(e.amount)
		w.events.clear()
	var plain := s.ad * w.mitigation(s, h, "phys")
	var got := hits.slice(0, 5).map(func(x: float) -> float: return snappedf(x / plain, 0.01))
	ok("tower: first shot on a hero has no bonus", hits.size() > 0 and absf(hits[0] / plain - 1.0) < 0.02, "shots as multiples of the basic damage: %s" % str(got))
	w.dispose()

func _mountain() -> void:
	var w := world()
	var h := w.heroes[0]
	var before := h.ad
	w.mountain_until[h.team] = w.t + 2.0
	w.recalc(h)
	var during := h.ad
	for i in 120:
		w.step()
	ok("The Mountain's strength ends on time", during > before and is_equal_approx(h.ad, before), "attack %.1f before, %.1f during, %.1f two seconds after it should end" % [before, during, h.ad])
	w.dispose()

func _area() -> void:
	for key: String in Heroes.DB:
		for slot in 4:
			var a := Heroes.ability(key, slot)
			if a.kind != "zone":
				continue
			var w := world(key)
			var u: Unit = w.heroes.filter(func(x: Unit) -> bool: return x.key == key)[0]
			var v: Unit = w.heroes.filter(func(x: Unit) -> bool: return x.team != u.team)[0]
			u.ranks[slot] = 1
			u.mana = 9999.0
			u.pos = Vector2(80, 50)
			v.pos = Vector2(81, 50)
			for x: Unit in [u, v]:
				x.prev = x.pos
				x.goal = x.pos
			v.max_hp = 100000.0
			v.hp = v.max_hp
			w.cast(u, slot, v.pos)
			var sum := 0.0
			for i in 30 * 9:
				v.pos = u.pos + Vector2(1, 0)
				w.step()
				for e in w.events:
					if e.t == "dmg" and e.v == v and e.slot == slot:
						sum += e.amount / w.mitigation(u, v, a.get("type", "magic"))
				w.events.clear()
			var want: float = w._ability_power(u, slot, "dps") * a.dur
			ok("%s's area deals its damage per second for its whole time" % key, absf(sum / want - 1.0) < 0.05, "%.0f of %.0f" % [sum, want])
			w.dispose()

## Bufeo: a puddle under his feet makes the next ability free and stronger, whoever is charmed comes closer, and the wave takes him away for a second.
func _puddle() -> void:
	var w := World.new(7)
	var me := w.add_hero("bufeo", 0)
	var foe := w.add_hero("gennaro", 1)
	w.next_wave = INF
	w.t = 100.0
	var p := w.map.landing(Vector2(80, 50), Vector2.RIGHT, 0.5)
	me.pos = p
	foe.pos = p + Vector2(6, 0)
	for i in 4:
		me.ranks[i] = 1
	me.mana = me.max_mana
	w._status(me)
	var dry := w._ability_power(me, 1, "dmg")
	var full := me.mana_cost(1)
	w.cast(me, 0, foe.pos)
	w._status(me)
	var paid := me.max_mana - me.mana
	me.cast_slot = -1
	var free := me.mana_cost(1)
	w.cast(me, 1, foe.pos)
	ok("wet shoes: the next ability is free and hits 12% harder", absf(paid - 45.0) < 3.0 and full == 60.0 and free == 0.0 and absf(me.max_mana - me.mana - paid) < 3.0 and is_equal_approx(w._ability_power(me, 1, "dmg") / dry, 1.12), str([paid, full, free]))
	me.cast_slot = -1
	me.pos = p + Vector2(-3, 0)
	w._status(me)
	var left := me.wet
	me.pos = p
	w._status(me)
	var back := me.wet
	w.t += 4.1
	w._status(me)
	ok("only in the puddle, and only until it is dry", not left and back and not me.wet, str([left, back, me.wet]))
	for i in 40000:
		me.pos = Vector2(i % 200, i / 200) * 0.8
		if w.map.wading(me.pos) and w.map.walkable(me.pos):
			break
	w._status(me)
	ok("the river counts as a puddle", w.map.wading(me.pos) and me.wet, str(me.pos))
	me.pos = p
	w._fire(me, 2, foe.pos, null)
	for i in 50:
		w._update_shots()
		w._step_shoves()
		w.t += World.DT
	ok("asked to dance: comes closer, of his own accord as it were", foe.pos.x < p.x + 5.0 and foe.pos.x > p.x + 3.5, "%.2f m" % (foe.pos.x - p.x))
	foe.hp = foe.max_hp
	foe.pos = p + Vector2(3, 0)
	w._fire(me, 3, foe.pos, null)
	var hp := me.hp
	w.damage(foe, me, 300.0, "true", {})
	var since := w.t
	while me.inside != null and w.t < since + 5.0:
		w._update_mouths()
		w.t += World.DT
	ok("collected by the river: hits all round, untouchable for a second, back in the same place", foe.hp < foe.max_hp and me.hp == hp and absf(w.t - since - 1.0) < 0.1 and me.pos.distance_to(p) < 0.6, "%.2f s, %.2f m" % [w.t - since, me.pos.distance_to(p)])
	w.dispose()

## Pelejo: slows and the river do nothing to him, he is faster unseen, and between two branches nothing reaches him.
func _branch() -> void:
	var w := World.new(7)
	var me := w.add_hero("pelejo", 0)
	var foe := w.add_hero("gennaro", 1)
	w.next_wave = INF
	w.t = 100.0
	var p := w.map.landing(Vector2(80, 50), Vector2.RIGHT, 0.5)
	me.pos = p
	w.add_effect(me, Unit.Fx.SLOW, 2.0, 0.5, foe)
	me.vis_mask = 3
	w._status(me)
	var seen := me.ms_now / me.ms
	me.vis_mask = 1
	w._status(me)
	ok("slowed by half: seen, and unseen", is_equal_approx(seen, 1.0) and is_equal_approx(me.ms_now / me.ms, 1.2), str([seen, me.ms_now / me.ms]))
	foe.pos = p + Vector2(6, 0)
	me.ranks[0] = 1
	me.ranks[3] = 1
	me.mana = me.max_mana
	w._fire(me, 0, foe.pos, null)
	for i in 40:
		w._update_shots()
		w._step_shoves()
		w.t += World.DT
	ok("signed for: pulled close, not past him", foe.pos.distance_to(me.pos) < 2.4 and foe.pos.x > me.pos.x, "%.2f m" % foe.pos.distance_to(me.pos))
	foe.hp = foe.max_hp
	foe.pos = w.map.settle(p + Vector2(12, 2))
	var hp := me.hp
	w._fire(me, 3, foe.pos, null)
	w.damage(foe, me, 500.0, "true", {})
	w.add_effect(me, Unit.Fx.STUN, 2.0, 1.0, foe)
	me.is_player = true
	w.cmd_stop(me)
	me.vis_mask = 3
	ok("in the trees nothing reaches him", me.inside == me and me.hp == hp and not me.stunned(w.t) and not w.can_target(foe, me) and not w.sees(1, me) and not w.can_act(me), "")
	var since := w.t
	while me.inside != null and w.t < since + 5.0:
		w._update_zones()
		w._update_mouths()
		w.t += World.DT
	ok("down after a second, on top of them", absf(w.t - since - float(me.ability(3).delay)) < 0.1 and me.pos.distance_to(foe.pos) < 0.5 and foe.stunned(w.t) and foe.hp < foe.max_hp and w.map.walkable(me.pos), "after %.2f s, %.2f m away" % [w.t - since, me.pos.distance_to(foe.pos)])
	me.mana = me.max_mana
	w._fire(me, 3, Vector2(-40, 50), null)
	while me.inside != null:
		w._update_mouths()
		w.t += World.DT
	ok("aimed outside the city he still lands in it", w.map.walkable(me.pos), str(me.pos))
	w.dispose()

## Ngubu: the river does not slow him or friends beside him; and a friend in his mouth cannot be seen, hit, stunned or pushed.
func _ferry() -> void:
	var w := World.new(7)
	var me := w.add_hero("ngubu", 0)
	var friend := w.add_hero("carmela", 0)
	var foe := w.add_hero("gennaro", 1)
	w.next_wave = INF
	w.t = 100.0
	var wet := Vector2.INF
	for x in range(10, 150):
		for y in range(10, 90):
			if wet == Vector2.INF and w.map.wading(Vector2(x, y)):
				wet = Vector2(x, y)
	var pace := func(u: Unit, away: float) -> float:
		friend.pos = wet
		foe.pos = wet
		me.pos = wet + Vector2(away, 0)
		w._status(u)
		return u.ms_now / u.ms
	ok("the river: with him, without him, and a foe", [roundi(pace.call(friend, 2.0) * 100.0), roundi(pace.call(friend, 12.0) * 100.0), roundi(pace.call(foe, 2.0) * 100.0)] == [115, 75, 75], str([pace.call(friend, 2.0), pace.call(friend, 12.0), pace.call(foe, 2.0)]))
	var p := w.map.landing(Vector2(80, 50), Vector2.RIGHT, 0.5)
	me.pos = p
	friend.pos = p + Vector2(2, 0)
	foe.pos = p + Vector2(3, 0)
	me.ranks[1] = 1
	me.mana = me.max_mana
	foe.hp = foe.max_hp
	friend.hp = 200.0
	friend.vis_mask = 3
	ok("he does not swallow himself", w._passenger(me, me.pos, me, 3.5) == friend, "")
	ok("he takes a friend", w.cast(me, 1, friend.pos, friend), "")
	for i in 6:
		w._update_hero(me)
		w.t += World.DT
	w._update_mouths()
	ok("in the mouth", friend.inside == me and me.holds == friend and friend.pos == me.pos, "")
	w.damage(foe, friend, 5000.0, "true", {})
	w.add_effect(friend, Unit.Fx.STUN, 2.0, 1.0, foe)
	w.shove(friend, Vector2(5, 0))
	ok("nothing reaches them there", friend.hp == 200.0 and not friend.stunned(w.t) and not w.can_target(foe, friend) and not w._hittable(1, me.pos, 5.0).has(friend) and not w.shoved.has(friend), "health %.0f" % friend.hp)
	ok("and they can do nothing", not w.can_act(friend) and not w.cast(friend, 4, foe.pos), "")
	var since := w.t
	while friend.inside != null and w.t < since + 5.0:
		w._update_mouths()
		w.t += World.DT
	ok("out again after two seconds, with a shield", absf(w.t - since - float(me.ability(1).carry)) < 0.2 and friend.effects.any(func(x: Unit.Effect) -> bool: return x.kind == Unit.Fx.SHIELD) and me.holds == null and friend.pos.distance_to(me.pos) < 2.5, "after %.2f s" % (w.t - since))
	friend.is_player = true
	w._swallow(me, friend, 1)
	w.cmd_stop(friend)
	ok("S lets a player out at once", friend.inside == null and me.holds == null, "")
	w._swallow(me, friend, 1)
	w.damage(foe, me, 99999.0, "true", {})
	w._update_mouths()
	ok("when he falls, his guest is free", friend.inside == null and friend.alive, "")
	w.dispose()

## Signal: mana by day, by night and by the lamp of a coffee bar; and a crossing that stops everybody once and hurries friends along.
func _crossing() -> void:
	var w := World.new(7)
	var me := w.add_hero("signal", 0)
	var friend := w.add_hero("carmela", 0)
	var foe := w.add_hero("gennaro", 1)
	w.next_wave = INF
	var spot: Vector2 = w.cafes[0].pos
	var gain := func(at: float, team: int, away: float) -> float:
		w.t = at
		w.cafes[0].team = team
		me.pos = spot + Vector2(away, 0)
		return w._sunshine(me)
	ok("Signal's mana: twice by day, once by night, three times by the lamp", [gain.call(100.0, -1, 0.0), gain.call(900.0, -1, 2.0), gain.call(900.0, 1, 2.0), gain.call(900.0, 0, 2.0), gain.call(900.0, 0, 30.0)] == [2.0, 1.0, 1.0, 3.0, 1.0], "")
	w.t = 100.0
	var p := w.map.landing(Vector2(80, 50), Vector2.RIGHT, 0.5)
	for h: Unit in [me, friend, foe]:
		h.pos = p
		h.prev = p
		h.ranks[1] = 1
	foe.hp = foe.max_hp
	var a := me.ability(1)
	w._add_zone(me, 1, p, a.radius, w.t + float(a.dur), false, false).next_tick = w.t
	var held := 0.0
	var fast := 0.0
	for i in roundi((float(a.dur) + 0.5) / World.DT):
		w._update_zones()
		held += World.DT if foe.rooted(w.t) else 0.0
		fast += World.DT if friend.effects.any(func(x: Unit.Effect) -> bool: return x.kind == Unit.Fx.HASTE and x.until > w.t) else 0.0
		w.t += World.DT
	ok("the crossing stops a foe once", absf(held - float(a.root)) < 0.1, "held %.2f s" % held)
	ok("the crossing hurries a friend as long as it is there", fast > float(a.dur) - 0.2, "for %.2f s" % fast)
	ok("the crossing does not stop friends", not friend.rooted(w.t - 2.5), "")
	w.dispose()

func _dash(n: int) -> void:
	# A hero stunned halfway through a dash across a wall must not be left standing inside it.
	var stuck := 0
	var tried := 0
	var w := World.new(7)
	for role: String in Heroes.ROLES:
		w.add_hero(Heroes.for_role(role)[n], 0)
	w.next_wave = INF
	for h in w.heroes:
		for slot in 4:
			var a := h.ability(slot)
			if a.kind != "dash":
				continue
			for k in 400:
				var p := Vector2(20 + (k * 37) % 120, 10 + (k * 53) % 80)
				if not w.map.walkable(p):
					continue
				h.alive = true
				h.pos = p
				h.prev = p
				h.ranks[slot] = 1
				h.mana = 9999.0
				h.cd[slot] = 0.0
				h.stun_until = -1.0
				h.root_until = -1.0
				h.cast_slot = -1
				h.dash_left = 0.0
				if not w.cast(h, slot, p + Vector2.from_angle(k * 0.7) * 6.0):
					continue
				for i in 40:
					w._update_hero(h)
					w.t += World.DT
					if h.dash_left > 0.0 and not w.map.walkable(h.pos):
						tried += 1
						w.add_effect(h, Unit.Fx.STUN, 1.0, 1.0, null)
						w._update_hero(h)
						if not w.map.walkable(h.pos):
							stuck += 1
						break
	ok("a stun during a dash over a wall does not leave the hero in the wall", stuck == 0, "%d of %d" % [stuck, tried])
	w.dispose()

## Kapi: not to be seen when he stands still off the street, nobody can pick him out behind the paper, and the coat comes off.
func _rumour() -> void:
	var w := World.new(7)
	var me := w.add_hero("kapi", 0)
	var foe := w.add_hero("gennaro", 1)
	w.next_wave = INF
	w.t = 100.0
	var spot := Vector2.ZERO
	for i in 40000:
		var q := Vector2(i % 200, i / 200) * 0.8
		if q.x < w.map.W - 8 and q.y < w.map.H - 4 and w.map.room(q) > 0.8 and w._off_the_street(q) and w.map.reed_at(q) == 0 and w.map.reed_at(q + Vector2(4, 0)) == 0 and w.map.room(q + Vector2(4, 0)) > 0.8 and w.map.clear_line(q, q + Vector2(4, 0)):
			spot = q
			break
	me.pos = spot
	foe.pos = spot + Vector2(4, 0)
	for i in 4:
		me.ranks[i] = 1
	me.mana = me.max_mana
	var look := func(secs: float) -> bool:
		for i in int(secs / World.DT):
			w.t += World.DT
			w._status(me)
		w._update_vision(1)
		return w.sees(1, me)
	var first: bool = look.call(1.0)
	var later: bool = look.call(1.5)
	foe.pos = spot + Vector2(1.5, 0)
	var close: bool = look.call(0.1)
	foe.pos = spot + Vector2(4, 0)
	var street := w.map.lane_point(1, 30.0)
	me.pos = street
	foe.pos = w.map.settle(street + Vector2(4, 0))
	var open: bool = look.call(3.0)
	ok("stands still in the alleys: gone after 2s, unless somebody comes within 2m; never in the street", spot != Vector2.ZERO and first and not later and close and open, str([spot, first, later, close, open]))
	me.pos = spot
	foe.pos = spot + Vector2(4, 0)
	look.call(2.5)
	var a := w.damage(me, foe, 100.0, "true", {})
	var b := w.damage(me, foe, 100.0, "true", {})
	ok("the first hit out of nowhere is worth 20% more, the second is not", is_equal_approx(a / b, 1.2), str([a, b]))
	w._update_vision(1)
	look.call(0.1)
	var before := w.can_target(foe, me)
	w.cast(me, 2, foe.pos)
	var during := w.can_target(foe, me)
	var hp := me.hp + me.shield
	w.damage(foe, me, 50.0, "true", {})
	var hurt := me.hp + me.shield < hp
	w.t += 1.6
	var after := w.can_target(foe, me)
	me.paper = w.t + 1.0
	w._start_attack(me, foe)
	ok("behind the paper nobody can pick him out, until 1.5s are over or he strikes", before and not during and hurt and after and w.can_target(foe, me), str([before, during, hurt, after]))
	me.windup_target = null
	w._status(me)
	var slow := me.aspd_now
	w._fire(me, 3, foe.pos, null)
	w._status(me)
	var fast := me.aspd_now
	foe.stun_until = -1.0
	w._fire(me, 3, foe.pos, null)
	ok("coat off: everybody near is dizzy, and he strikes 30% faster for 5s", foe.stunned(w.t) and fast > slow * 1.2 and absf(me.bare - w.t - 5.0) < 0.01, "%.2f to %.2f" % [slow, fast])
	foe.pos = spot + Vector2(4, 0)
	foe.push = Vector2.ZERO
	w._fire(me, 1, foe.pos, null)
	for i in 40:
		w._update_shots()
		w._step_shoves()
		w.t += World.DT
	ok("the tongue brings them back to the hooves", foe.pos.distance_to(spot) < 2.6, "%.2f m" % foe.pos.distance_to(spot))
	w.dispose()
