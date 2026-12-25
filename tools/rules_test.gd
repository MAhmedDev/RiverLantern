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
	for n in 3:                                      # the first, second and third hero of every place
		_dash(n)
	quit(bad)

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
