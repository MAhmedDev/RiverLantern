extends SceneTree
## Checks that a seed always gives the same match, whatever else is going on in the program.
## godot --headless --path . -s tools/same_match.gd -- [seed=1] [n=3] [minutes=12]
##
## Each seed is played four ways and compared once a second, unit by unit:
##   plain, again with a fresh map, with events switched off, and in turns with a different match running beside it.
## Prints SAME or DIFFERENT per seed. The exit code is 1 if anything differed.
const Match := preload("res://tools/sim_match.gd")

func _init() -> void:
	var o := {"seed": "1", "n": "3", "minutes": "12"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var ticks := int(float(o.minutes) * 60.0 / World.DT)
	var bad := 0
	var map := GameMap.new()
	for i in int(o.n):
		var s := int(o.seed) + i
		var first := run(map, s, ticks)
		var ways := {"fresh map": run(GameMap.new(), s, ticks), "no events": run(map, s, ticks, false), "beside another match": run(map, s, ticks, true, s + 1000)}
		var ok := true
		for k: String in ways:
			var at := compare(first, ways[k])
			if at != "":
				ok = false
				print("DIFFERENT seed %d, %s: %s" % [s, k, at])
		if ok:
			print("SAME seed %d: 4 runs of %d checks, last hash %d" % [s, first.size(), hash(first[-1])])
		else:
			bad += 1
	quit(1 if bad else 0)

static func shot(w: World) -> Dictionary:
	var d := {"match": [w.t, w.winner, w.next_id, w.shots.size(), w.zones.size(), w.rng.state]}
	for l: Array in [w.heroes, w.minions, w.monsters, w.structures]:
		for u: Unit in l:
			d["%s %d" % [u.key, u.id]] = [u.pos, u.hp, u.mana, u.gold, u.xp, u.level, u.order, u.vis_mask, u.atk_ready, u.effects.size()]
	return d

static func run(map: GameMap, s: int, ticks: int, events := true, beside := 0) -> Array:
	var w := Match.setup(map, s, ["hard", "normal"])
	w.record_events = events
	var other: World = Match.setup(map if not beside else GameMap.new(), beside, ["easy", "master"]) if beside else null
	var out: Array = []
	for i in ticks:
		if w.winner >= 0:
			break
		w.step()
		w.events.clear()
		if other:
			other.step()
			other.events.clear()
		if i % 30 == 0:
			out.append(shot(w))
	w.dispose()
	if other:
		other.dispose()
	return out

static func compare(a: Array, b: Array) -> String:
	if a.size() != b.size():
		return "%d checks against %d" % [a.size(), b.size()]
	for i in a.size():
		if hash(a[i]) == hash(b[i]) and a[i] == b[i]:
			continue
		for k: String in a[i]:
			if not b[i].has(k) or a[i][k] != b[i][k]:
				return "first at %.0f s, %s: %s against %s" % [a[i]["match"][0], k, str(a[i][k]), str(b[i].get(k, "missing"))]
		return "at %.0f s, extra units" % a[i]["match"][0]
	return ""
