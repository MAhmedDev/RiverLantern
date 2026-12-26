extends SceneTree
## Plays match after match and looks for impossible states, script errors and memory that never comes back.
## godot --headless --path . -s tools/soak.gd -- [n=6] [seed=1] [view=0] [speed=8] [secs=50] [quick=1: short matches] [town=iquitos] [wild=1] [rounds=3: how many are shown in `secs`]
##
## n matches are simulated in full. With view=1 one match is instead shown (without a screen) at `speed` for `secs` real seconds,
## then left and started again, which exercises the drawing code and the way back to the menu.
## With wild=1 one side is five players who press everything at random: casting on themselves, off the map and at friends, shopping, stopping halfway.
## Prints one line per match, a line per kind of problem with a count and the first example, and MEMORY lines.
const Match := preload("res://tools/sim_match.gd")
var found := {}
var inside := {}            # hero id -> checks in a row spent inside something solid

func _initialize() -> void:
	var o := {"n": "6", "seed": "1", "view": "0", "speed": "8", "secs": "50", "quick": "0", "wild": "0", "rounds": "3", "town": "naples"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if o.view == "1":
		_shown(o)
		return
	var map := GameMap.new(o.town)
	var levels := ["hard", "master", "normal", "easy"]
	for i in int(o.n):
		var s := int(o.seed) + i
		var w := Match.setup(map, s, [levels[i % 4], levels[(i + i / 4) % 4]]) if o.wild != "1" else _wild_setup(map, s)
		if o.quick == "1":
			w.hurry()
		while w.winner < 0 and w.t < 3600.0:
			if o.wild == "1":
				for h: Unit in w.heroes:
					if h.is_player and dice.randf() < 0.12:
						_wild(w, h)
			w.step()
			if w.tick % 5 == 0:
				check(w, s)
			w.events.clear()
		print("MATCH seed %d winner %d after %.1f min, %d units made" % [s, w.winner, w.t / 60.0, w.next_id])
		if w.winner < 0:
			note("match never ended", "seed %d" % s)
		w.dispose()
		inside.clear()
		w = null
		memory("after match %d" % (i + 1))
	if o.wild == "1":
		print("WILD ", did)
	report()

var dice := RandomNumberGenerator.new()
var did := {}

func _wild_setup(map: GameMap, s: int) -> World:
	dice.seed = s
	var w := World.new(s, map)
	for team in 2:
		w.brains.append(TeamBrain.new(w, team, {}))
	for role: String in Heroes.ROLES:
		var two := Heroes.pair(role, w.rng)
		w.add_hero(two[0], 0, true)
		w.brains[1].add_bot(w.add_hero(two[1], 1), "normal")
	return w

## One thing a player could do, sensible or not.
func _wild(w: World, u: Unit) -> void:
	var near := u.pos + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.0, 14.0)
	var any := Vector2(dice.randf_range(-60.0, 220.0), dice.randf_range(-60.0, 160.0))
	var goal: Vector2 = [near, near, any, u.pos, Vector2(80, 50)][dice.randi() % 5]
	var crowd: Array[Unit] = []
	crowd.append_array(w.heroes)
	crowd.append_array(w.minions)
	crowd.append_array(w.monsters)
	crowd.append_array(w.structures)
	var other := crowd[dice.randi() % crowd.size()]
	var close := crowd.filter(func(v: Unit) -> bool: return v.alive and v.pos.distance_to(u.pos) < 14.0)
	if close.size() and dice.randf() < 0.7:
		other = close[dice.randi() % close.size()]
	var what := dice.randi() % 14
	match what:
		0, 1: w.cmd_move(u, goal)
		2: w.cmd_attack_move(u, goal)
		3: w.cmd_attack(u, other)
		4: w.cmd_stop(u)
		5: w.cmd_recall(u)
		6:
			u.gold += 900.0
			var ids := Items.DB.keys()
			w.buy(u, ids[dice.randi() % ids.size()])
		7: w.sell(u, dice.randi_range(-1, 6))
		8, 9: w.rank_up(u, dice.randi() % 4)
		_:
			if u.ranks.max() == 0:
				w.rank_up(u, dice.randi() % 4)
			var slot := dice.randi() % 6
			if w.cast(u, slot, goal if dice.randf() < 0.6 else other.pos, other if dice.randf() < 0.5 else null):
				did["cast %s %d" % [u.key, slot]] = int(did.get("cast %s %d" % [u.key, slot], 0)) + 1

func memory(when: String) -> void:
	print("MEMORY %-18s %.1f MB, %d objects, %d nodes" % [when, OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])

func note(what: String, example: String) -> void:
	if not found.has(what):
		found[what] = [0, example]
	found[what][0] += 1

func report() -> void:
	for k: String in found:
		print("PROBLEM %s: %d times, first %s" % [k, found[k][0], found[k][1]])
	if found.is_empty():
		print("PROBLEM none")
	quit(1 if found.size() else 0)

func check(w: World, s: int) -> void:
	for h in w.heroes:                             # nobody may stand inside a bar or an oven for longer than it takes to be moved out
		var deep := false
		if h.alive and h.dash_left <= 0.0:
			for b: Unit in w.structures + w.bars:
				deep = deep or b.alive and h.pos.distance_to(b.pos) < b.radius + h.radius * 0.6
		inside[h.id] = int(inside.get(h.id, 0)) + 1 if deep else 0
		if inside[h.id] == 5:
			note("hero inside a building", "%s at %s, %.0f s, seed %d" % [h.key, h.pos, w.t, s])
	var at := "seed %d at %.1f s" % [s, w.t]
	for l: Array in [w.heroes, w.minions, w.monsters, w.structures]:
		for u: Unit in l:
			var who := "%s %s" % [at, u.key]
			if not u.pos.is_finite() or not is_finite(u.hp) or not is_finite(u.gold):
				note("not a number", who)
			if not u.alive:
				continue
			if u.hp > u.max_hp + 0.01:
				note("health above maximum", "%s %.1f of %.1f" % [who, u.hp, u.max_hp])
			if u.hp <= 0.0:
				note("alive without health", who)
			if u.mana < -0.01:
				note("mana below zero", "%s %.1f" % [who, u.mana])
			if u.gold < 0.0:
				note("gold below zero", who)
			if u.dash_left <= 0.0 and u.inside != u and w.map.room(u.pos) < -0.15:      # inside himself: up in the branches, between two of them (World._climb)
				note("%s inside a wall" % ["hero", "minion", "tower", "core", "monster"][u.kind], "%s at %s" % [who, u.pos])
			if u.shield < -0.01:
				note("shield below zero", who)
			if u.effects.size() > 40:
				note("effects piling up", "%s %d" % [who, u.effects.size()])
			if u.kind == Unit.Kind.HERO and u.items.size() > 6:
				note("too many items", who)
			if u.target and not u.target.alive and u.kind != Unit.Kind.HERO:
				if w.tick % 30 == 0 and u.target.hp <= 0.0 and u.windup_target == null and u.target.respawn_at > 0.0 and w.t > u.target.respawn_at - 1.0:
					note("aims at the dead", who)
	for h in w.heroes:
		var eaten: float = w.t - w.kitchens[h.team].until      # a team pizza is cleared away on every third step, so it may last two longer
		if h.alive and w.t >= w.mountain_until[h.team] and w.tick % 90 == h.id % 90 and (eaten < 0.0 or eaten > World.DT * 3.0):
			var had := h.ad
			var hp := h.hp
			var mana := h.mana
			w.recalc(h)
			if absf(h.ad - had) > 0.01:
				note("The Mountain's strength outlasts its time", "%s %s attack %.1f should be %.1f" % [at, h.key, had, h.ad])
			h.ad = had
			h.hp = hp
			h.mana = mana
	if w.shots.size() > 300 or w.zones.size() > 100:
		note("shots or areas piling up", at)

# ---------------------------------------------------------------- with the drawing code

func _shown(o: Dictionary) -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	for i in int(o.rounds):
		main.opts = {"seed": str(int(o.seed) + i), "auto": "1"}
		if main.menu == null and main.match_view == null:
			await process_frame
		main.start(i == 1)
		main.match_view.speed = float(o.speed)
		main.match_view.world.traffic_at = minf(main.match_view.world.traffic_at, 12.0)      # so the scooters are drawn as well
		var stop := Time.get_ticks_msec() + int(float(o.secs) * 1000.0 / float(o.rounds))
		var peak := 0
		while Time.get_ticks_msec() < stop:
			await process_frame
			peak = maxi(peak, get_node_count())
		print("MATCH shown, seed %d to %.1f min, at most %d nodes" % [int(o.seed) + i, main.match_view.world.t / 60.0, peak])
		var left: World = main.match_view.world
		var tick := left.tick
		main.leave()
		for k in 60:
			await process_frame
		if left.tick != tick:
			note("a match goes on after it was left", "%d steps" % (left.tick - tick))
		memory("back at menu %d" % (i + 1))
	report()
