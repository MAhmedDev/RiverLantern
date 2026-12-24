class_name Fight extends RefCounted
## Predicts how a fight would go by playing it out in half-second steps:
## both sides focus the easiest target, late arrivals join late, towers and minions join in.

const STEP := 0.5
const STEPS := 18

static func auto_dps(u: Unit) -> float:
	var up := 0.85 if u.atk_range > 3.0 else 0.7
	return u.ad * u.aspd_now * (1.0 + 0.75 * u.crit) * up

## Damage a hero can deliver quickly with abilities that are (or seem to be) off cooldown.
static func burst(w: World, brain: TeamBrain, u: Unit) -> float:
	var sum := 0.0
	var mana := u.mana
	for s in 4:
		if u.ranks[s] == 0 or not brain.ability_up(u, s):
			continue
		var cost := u.mana_cost(s)
		if cost > mana:
			continue
		mana -= cost
		sum += u.ability_damage(s) * (0.7 if u.ability(s).kind in ["line", "blast"] else 0.9)
	return sum

static func control(brain: TeamBrain, u: Unit) -> float:
	var c := 0.0
	for s in 4:
		if u.ranks[s] > 0 and brain.ability_up(u, s):
			var a := u.ability(s)
			c += a.get("stun", 0.0) + a.get("root", 0.0) * 0.6 + (0.3 if a.has("slow") else 0.0)
	return c

static func resist(u: Unit, phys_share: float) -> float:
	var a := 100.0 / (100.0 + u.armor)
	var m := 100.0 / (100.0 + u.mr)
	return lerpf(m, a, phys_share)

## Returns margin in [-1, 1]: positive means `mine` comes out ahead. Also expected survivors.
static func estimate(w: World, brain: TeamBrain, mine: Array[Unit], foes: Array[Unit], center: Vector2) -> Dictionary:
	if foes.is_empty():
		return {"margin": 1.0, "mine_left": 1.0, "foes_left": 0.0}
	if mine.is_empty():
		return {"margin": -1.0, "mine_left": 0.0, "foes_left": 1.0}
	var side := [mine, foes]
	var hp := [PackedFloat32Array(), PackedFloat32Array()]
	var full := [0.0, 0.0]
	var dps := [PackedFloat32Array(), PackedFloat32Array()]
	var bur := [PackedFloat32Array(), PackedFloat32Array()]
	var late := [PackedFloat32Array(), PackedFloat32Array()]
	var cc := [0.0, 0.0]
	var extra := [0.0, 0.0]
	for i in 2:
		var arr: Array[Unit] = side[i]
		var team := arr[0].team
		for u in arr:
			var seen_hp := u.hp if u.team == brain.team or w.sees(brain.team, u) else brain.last_hp(u)
			var ehp := (seen_hp + u.shield) / resist(u, 0.55)
			for s in 4:
				var a := u.ability(s)
				if u.ranks[s] > 0 and (a.has("shield") or a.has("heal") or a.has("ally_heal")) and brain.ability_up(u, s):
					ehp += Heroes.val(a.get("shield", a.get("heal", a.get("ally_heal", 0.0))), u.ranks[s]) * 1.2
			hp[i].append(ehp)
			full[i] += (u.max_hp / resist(u, 0.55)) * 0.35 + ehp * 0.65
			dps[i].append(auto_dps(u))
			bur[i].append(burst(w, brain, u))
			late[i].append(maxf(0.0, (u.pos.distance_to(center) - 7.0) / maxf(2.0, u.ms_now)))
			cc[i] += control(brain, u)
		for s in w.structures:
			if s.alive and s.team == team and s.kind == Unit.Kind.TOWER and s.pos.distance_to(center) < World.TOWER_RANGE + 1.0:
				extra[i] += s.ad * s.aspd * 1.35
		for l in 3:
			for m: Unit in w.lane_minions[l][team]:
				if m.alive and m.pos.distance_to(center) < 7.0:
					extra[i] += m.ad * m.aspd * 0.4
	var start := [0.0, 0.0]
	for i in 2:
		for x in hp[i]:
			start[i] += x
	# Crowd control removes part of the other side's damage early in the fight.
	var lock := [clampf(cc[1] * 0.10 / mine.size(), 0.0, 0.45), clampf(cc[0] * 0.10 / foes.size(), 0.0, 0.45)]
	for k in STEPS:
		var now := k * STEP
		var out := [extra[0] * STEP, extra[1] * STEP]
		for i in 2:
			for j in hp[i].size():
				if hp[i][j] <= 0.0 or now < late[i][j]:
					continue
				var since: float = now - late[i][j]
				var d: float = dps[i][j] * STEP + (bur[i][j] / 5.0 if since < 2.5 else bur[i][j] * 0.035)
				out[i] += d * (1.0 - (lock[i] if since < 3.0 else 0.0))
		for i in 2:
			var dmg: float = out[1 - i]
			while dmg > 0.0:
				var pick := -1
				for j in hp[i].size():
					if hp[i][j] > 0.0 and now >= late[i][j] - 0.5 and (pick < 0 or hp[i][j] < hp[i][pick]):
						pick = j
				if pick < 0:
					break
				var took := minf(dmg, hp[i][pick])
				hp[i][pick] -= took
				dmg -= took
		var alive := [0, 0]
		for i in 2:
			for x in hp[i]:
				if x > 0.0:
					alive[i] += 1
		if alive[0] == 0 or alive[1] == 0:
			break
	var left := [0.0, 0.0]
	for i in 2:
		for x in hp[i]:
			left[i] += maxf(0.0, x)
		left[i] /= maxf(1.0, start[i])
	return {"margin": clampf(left[0] - left[1], -1.0, 1.0), "mine_left": left[0], "foes_left": left[1]}
