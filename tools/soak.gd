extends SceneTree
## Plays match after match and looks for impossible states, script errors and memory that never comes back.
## godot --headless --path . -s tools/soak.gd -- [n=6] [seed=1] [view=0] [speed=8] [secs=50]
##
## n matches are simulated in full. With view=1 one match is instead shown (without a screen) at `speed` for `secs` real seconds,
## then left and started again, which exercises the drawing code and the way back to the menu.
## Prints one line per match, a line per kind of problem with a count and the first example, and MEMORY lines.
const Match := preload("res://tools/sim_match.gd")
var found := {}

func _initialize() -> void:
	var o := {"n": "6", "seed": "1", "view": "0", "speed": "8", "secs": "50"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if o.view == "1":
		_shown(o)
		return
	var map := GameMap.new()
	var levels := ["hard", "master", "normal", "easy"]
	for i in int(o.n):
		var s := int(o.seed) + i
		var w := Match.setup(map, s, [levels[i % 4], levels[(i + i / 4) % 4]])
		while w.winner < 0 and w.t < 3600.0:
			w.step()
			if w.tick % 5 == 0:
				check(w, s)
			w.events.clear()
		print("MATCH seed %d winner %d after %.1f min, %d units made" % [s, w.winner, w.t / 60.0, w.next_id])
		if w.winner < 0:
			note("match never ended", "seed %d" % s)
		w.dispose()
		w = null
		memory("after match %d" % (i + 1))
	report()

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
			if u.dash_left <= 0.0 and not w.map.walkable(u.pos):      # cutting a corner by a fraction of a cell is harmless
				var deep := u.pos.distance_to(w.map.clamp_walk(u.pos))
				if deep > 1.0:
					note("%s inside a wall" % ["hero", "minion", "tower", "core", "monster"][u.kind], "%s at %s, %.1f deep" % [who, u.pos, deep])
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
		if w.t < w.king_until[h.team]:
			continue
		if h.alive and w.king_until[h.team] > 0.0 and w.t > w.king_until[h.team] + 1.0:
			var had := h.ad
			var hp := h.hp
			var mana := h.mana
			w.recalc(h)
			if absf(h.ad - had) > 0.01:
				note("King's strength outlasts its time", "%s %s attack %.1f should be %.1f" % [at, h.key, had, h.ad])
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
	for i in 3:
		main.opts = {"seed": str(int(o.seed) + i), "auto": "1"}
		if main.menu == null and main.match_view == null:
			await process_frame
		main.start(i == 1)
		main.match_view.speed = float(o.speed)
		var stop := Time.get_ticks_msec() + int(float(o.secs) * 1000.0 / 3.0)
		var peak := 0
		while Time.get_ticks_msec() < stop:
			await process_frame
			peak = maxi(peak, get_node_count())
		print("MATCH shown, seed %d to %.1f min, at most %d nodes" % [int(o.seed) + i, main.match_view.world.t / 60.0, peak])
		main.leave()
		for k in 60:
			await process_frame
		memory("back at menu %d" % (i + 1))
	report()
