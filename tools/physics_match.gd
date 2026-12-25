extends SceneTree
## Plays bot matches and counts what a player would see as bad physics: overlaps, stuck units, pops and jitter.
## godot --headless --path . -s tools/physics_match.gd -- [seed=1] [n=1] [max=20]

func _init() -> void:
	var o := {"seed": "1", "n": "1", "max": "20", "dawn": "hard", "dusk": "hard"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var map := GameMap.new()
	var sim: GDScript = load("res://tools/sim_match.gd")
	for i in int(o.n):
		print("PHYS ", JSON.stringify(_play(map, sim, int(o.seed) + i, [o.dawn, o.dusk], float(o.max) * 60.0)))
	quit()

func _play(map: GameMap, sim: GDScript, seed_value: int, levels: Array, max_t: float) -> Dictionary:
	var w: World = sim.setup(map, seed_value, levels)
	var c := {"hero_s": 0.0, "minion_s": 0.0, "hh_over": 0.0, "hm_over": 0.0, "mm_over": 0.0, "ht_over": 0.0, "mm_deep": 0.0, "hero_wall": 0.0, "minion_wall": 0.0,
		"hero_stuck": 0, "minion_stuck": 0, "hero_pop": 0, "minion_pop": 0, "hero_nudged": 0.0, "minion_flip": 0, "hero_flip": 0, "idle_drift": 0.0, "fight_s": 0.0, "crowded": 0.0}
	var last := {}      # id -> last displacement
	var pos := {}       # id -> last position
	var still := {}     # id -> seconds without progress
	var usec := 0
	var steps := 0
	while w.winner < 0 and w.t < max_t:
		var before := {}
		for l: Array in [w.heroes, w.minions]:
			for u: Unit in l:
				if u.alive:
					before[u.id] = [u.pos, u.dash_left > 0.0, u.order, u.windup_target != null or u.casting(), u.path_i < u.path.size(), u.rooted(w.t)]
		var t0 := Time.get_ticks_usec()
		w.step()
		usec += Time.get_ticks_usec() - t0
		steps += 1
		var jumped := {}
		for e in w.events:
			if e.t in ["blink", "recalled", "respawn", "dash"]:
				jumped[e.u.id] = true
		w.events.clear()
		for l: Array in [w.heroes, w.minions]:
			for u: Unit in l:
				if not u.alive or not before.has(u.id) or jumped.has(u.id):
					last.erase(u.id)
					continue
				var b: Array = before[u.id]
				var hero := u.kind == Unit.Kind.HERO
				var d: Vector2 = u.pos - b[0]
				var len_ := d.length()
				var full := u.ms_now * World.DT
				var k := "hero" if hero else "minion"
				c[k + "_s"] += World.DT
				if not map.walkable(u.pos):
					c[k + "_wall"] += World.DT
				if b[1] or u.dash_left > 0.0:
					last.erase(u.id)
					continue
				if len_ > full * 1.35 + 0.002:
					c[k + "_pop"] += 1
				if hero and b[3] and len_ > 0.004:
					c.hero_nudged += World.DT
				if hero and u.order == Unit.Order.IDLE and b[2] == Unit.Order.IDLE:
					c.idle_drift += len_
				var o: Vector2 = last.get(u.id, Vector2.ZERO)
				if len_ > 0.01 and o.length() > 0.01 and d.dot(o) < -0.2 * len_ * o.length():
					c[k + "_flip"] += 1
				last[u.id] = d
				# Trying to walk but getting nowhere for half a second.
				var trying: bool = b[4] and not b[3] and not b[5] and u.path_i < u.path.size() if hero else (u.target == null and u.windup_target == null and not b[5])
				if trying and len_ < full * 0.3:
					still[u.id] = still.get(u.id, 0.0) + World.DT
					if absf(still[u.id] - 0.5) < World.DT * 0.5:
						c[k + "_stuck"] += 1
				else:
					still[u.id] = 0.0
		if w.tick % 7 == 0:
			_overlaps(w, c, World.DT * 7.0)
	var hm: float = c.hero_s / 60.0
	var mm: float = c.minion_s / 60.0
	var r := {"seed": seed_value, "minutes": snappedf(w.t / 60.0, 0.1), "ms_step": snappedf(usec / 1000.0 / steps, 0.001),
		"hero_overlap_%": 100.0 * c.hh_over / c.hero_s, "allies_covering_each_other_in_fights_%": 100.0 * c.crowded / maxf(1.0, c.fight_s), "hero_in_minion_%": 100.0 * c.hm_over / c.hero_s, "hero_in_tower_%": 100.0 * c.ht_over / c.hero_s,
		"minion_overlap_%": 100.0 * c.mm_over / c.minion_s, "minion_deep_%": 100.0 * c.mm_deep / c.minion_s,
		"hero_wall_%": 100.0 * c.hero_wall / c.hero_s, "minion_wall_%": 100.0 * c.minion_wall / c.minion_s,
		"hero_stuck": c.hero_stuck, "minion_stuck": c.minion_stuck, "hero_pops_min": c.hero_pop / hm, "minion_pops_min": c.minion_pop / mm,
		"hero_nudged_while_acting_%": 100.0 * c.hero_nudged / c.hero_s, "hero_flips_min": c.hero_flip / hm, "minion_flips_min": c.minion_flip / mm, "idle_drift_min": c.idle_drift / hm}
	for k: String in r:
		if r[k] is float:
			r[k] = snappedf(r[k], 0.001)
	w.dispose()
	return r

## Share of time a unit spends sunk into another by more than a quarter of their combined size (deep: half).
func _overlaps(w: World, c: Dictionary, dt: float) -> void:
	var heroes := w.heroes.filter(func(u: Unit) -> bool: return u.alive)
	for i in heroes.size():
		var a: Unit = heroes[i]
		var hit := false
		for b: Unit in heroes:
			if b != a and a.pos.distance_to(b.pos) < 0.75 * (a.radius + b.radius):
				hit = true
		c.hh_over += dt if hit else 0.0
		if w.t - a.last_hero_hit < 2.0:
			c.fight_s += dt
			for b: Unit in heroes:
				if b != a and b.team == a.team and ((a.pos - b.pos) * Vector2(1.0, 0.7)).length() < 1.3:
					c.crowded += dt
					break
		hit = false
		for m in w.minions:
			if m.alive and absf(m.pos.x - a.pos.x) < 1.0 and a.pos.distance_to(m.pos) < 0.75 * (a.radius + m.radius):
				hit = true
		c.hm_over += dt if hit else 0.0
		for s in w.structures:
			if s.alive and a.pos.distance_to(s.pos) < 0.75 * (a.radius + s.radius):
				c.ht_over += dt
	for l in 3:
		var all: Array = w.lane_minions[l][0] + w.lane_minions[l][1]
		for a: Unit in all:
			if not a.alive:
				continue
			var worst := 1.0
			for b: Unit in all:
				if b != a and b.alive and absf(b.pos.x - a.pos.x) < 1.2:
					worst = minf(worst, a.pos.distance_to(b.pos) / (a.radius + b.radius))
			if worst < 0.75:
				c.mm_over += dt
			if worst < 0.5:
				c.mm_deep += dt
