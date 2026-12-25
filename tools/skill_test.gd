extends SceneTree
## Measures how much each kind of skill is worth: two scripted players with the same hero, level and gold
## fight on open ground, and differ only in what they know how to do.
## godot --headless --path . -s tools/skill_test.gd -- [hero=carmela,...] [n=8] [level=9] [foe=concetta] [mode=solo|top|total|timing|kite|bots|all]
##
##   solo    a beginner with one added skill, against a plain beginner
##   top     an expert, against an expert who lacks that one skill
##   total   an expert against a beginner
##   timing  moving between attacks at the right moment, too early and too late, against standing still
##   kite    a ranged hero against a melee one (foe=concetta) who walks straight in: standing still, stepping, and expert
##   bots    an expert and a beginner against the bots of every difficulty
##
## Each pairing is played n times on both sides. "win" is the share won, "lead" the average difference in health
## left at the end, as a share of full health (+1 is a win without a scratch). "landed" and "suffered" are the
## shares of aimed abilities (shots and areas) that hit, thrown by the first player and by the other one.
## "tricks" is how often the first player's combination came off, per fight.

const SKILLS := ["step", "dodge", "aim", "trick", "early"]
const SAYS := {"step": "moves between attacks", "dodge": "sidesteps what can be seen coming", "aim": "aims where the other is heading instead of where they are",
	"trick": "uses the hero's own combination", "early": "presses the next key before the last cast ends"}
const REACT := 0.25
var map := GameMap.new()

func _init() -> void:
	var o := {"hero": ",".join(Heroes.DB.keys()), "n": "8", "level": "9", "mode": "all", "foe": "concetta"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var list: PackedStringArray = o.hero.split(",")
	var n := int(o.n)
	var lv := int(o.level)
	var none := {}
	var expert := {}
	for s: String in SKILLS:
		expert[s] = true
	for h in list:
		if o.mode in ["all", "total"]:
			_report(h, "total", "expert", pair(h, lv, n, expert, none))
		for s: String in SKILLS:
			if o.mode in ["all", "solo"]:
				_report(h, "solo", s, pair(h, lv, n, {s: true}, none))
			if o.mode in ["all", "top"]:
				var without := expert.duplicate()
				without.erase(s)
				_report(h, "top", s, pair(h, lv, n, expert, without))
		if o.mode in ["all", "timing"]:
			for off: float in [-0.12, -0.05, 0.0, 0.10, 0.25]:
				_report(h, "timing", "%+.2f" % off, pair(h, lv, n, {"step": true, "off": off}, none))
		if o.mode in ["all", "kite"] and Heroes.DB[h].range > 3.0:
			_report(h, "kite", "stands", pair(h, lv, n, none, none, o.foe))
			_report(h, "kite", "steps", pair(h, lv, n, {"step": true}, none, o.foe))
			_report(h, "kite", "expert", pair(h, lv, n, expert, none, o.foe))
		if o.mode in ["all", "bots"]:
			for l: String in ["easy", "normal", "hard", "master"]:
				_report(h, "bots", "expert:" + l, pair(h, lv, n, expert, {"bot": l}))
				_report(h, "bots", "beginner:" + l, pair(h, lv, n, none, {"bot": l}))
	quit()

func _report(hero: String, mode: String, what: String, r: Dictionary) -> void:
	print("SKILL ", JSON.stringify({"hero": hero, "mode": mode, "what": what, "win": snappedf(r.win, 0.01), "lead": snappedf(r.lead, 0.01), "secs": snappedf(r.secs, 0.1), "dealt": snappedf(r.dealt, 0.01), "landed": snappedf(r.landed, 0.01), "suffered": snappedf(r.suffered, 0.01), "tricks": snappedf(r.tricks, 0.1)}))

## Average result for player a against player b, playing both sides.
func pair(hero: String, level: int, n: int, a: Dictionary, b: Dictionary, foe := "") -> Dictionary:
	var win := 0.0
	var lead := 0.0
	var secs := 0.0
	var dealt := 0.0
	var thrown := [0.001, 0.001]
	var hit := [0.0, 0.0]
	var tricks := 0.0
	for i in n * 2:
		var side := i % 2
		var other := foe if foe != "" else hero
		@warning_ignore("integer_division")
		var r := duel([hero, other] if side == 0 else [other, hero], level, 100 + i / 2, [a, b] if side == 0 else [b, a])
		var d: float = r.left[side] - r.left[1 - side]
		win += 1.0 if d > 0.0 else (0.5 if d == 0.0 else 0.0)
		lead += d
		secs += r.secs
		tricks += r.tricks[side]
		for k in 2:
			thrown[k] += r.thrown[side if k == 0 else 1 - side]
			hit[k] += r.hit[side if k == 0 else 1 - side]
		dealt += float(r.dmg[side]) / maxf(1.0, float(r.dmg[0]) + float(r.dmg[1]))
	return {"win": win / (n * 2), "lead": lead / (n * 2), "secs": secs / (n * 2), "dealt": dealt / (n * 2), "landed": hit[0] / thrown[0], "suffered": hit[1] / thrown[1], "tricks": tricks / (n * 2)}

func duel(keys: Array, level: int, seed_value: int, who: Array) -> Dictionary:
	var w := World.new(seed_value, map)
	w.next_wave = INF
	for c in w.camps:
		c.at = INF
	for s in w.structures:
		if s.kind == Unit.Kind.TOWER:
			s.alive = false
	var players: Array = []
	var mid := Vector2(80, 50)
	var turn := w.rng.randf_range(-0.6, 0.6)
	for team in 2:
		w.brains.append(TeamBrain.new(w, team, {"aggression": 5.0}))
	for team in 2:
		var u := w.add_hero(keys[team], team, not who[team].has("bot"))
		u.level = level
		u.points = level
		w.recalc(u)
		u.hp = u.max_hp
		u.mana = u.max_mana
		u.pos = w.map.clamp_walk(mid + Vector2(5.0 if team else -5.0, 0).rotated(turn))
		u.prev = u.pos
		u.goal = u.pos
	for team in 2:
		if who[team].has("bot"):
			w.brains[team].add_bot(w.heroes[team], who[team].bot)
			players.append(null)
		else:
			players.append(Hand.new(w, w.heroes[team], w.heroes[1 - team], who[team], mid))
	var out := {"left": [], "dmg": [], "thrown": [0, 0], "hit": [0, 0], "tricks": [0, 0]}
	var counted: Dictionary = {}
	while w.t < 60.0 and w.heroes[0].alive and w.heroes[1].alive:
		for p: Hand in players:
			if p:
				p.play()
		w.step()
		for e in w.events:
			if e.t in ["trick", "refract"]:
				out.tricks[e.u.team] += 1
			elif e.t == "cast" and e.slot < 4 and e.u.ability(e.slot).kind in ["line", "blast"]:
				out.thrown[e.u.team] += 1
				counted[[e.u.team, e.slot]] = false
			elif e.t == "dmg" and e.slot >= 0 and e.u != null and e.v.kind == Unit.Kind.HERO and not counted.get([e.u.team, e.slot], true):
				counted[[e.u.team, e.slot]] = true
				out.hit[e.u.team] += 1
		w.events.clear()
	out["secs"] = w.t
	for u in w.heroes:
		out.left.append(u.hp_frac() if u.alive else 0.0)
		out.dmg.append(u.dmg_heroes)
	for p: Hand in players:
		if p:
			p.drop()
	w.dispose()
	return out

## A scripted player. Everyone can click the enemy and press keys; "can" lists what else they know.
class Hand extends RefCounted:
	var w: World
	var me: Unit
	var foe: Unit
	var can: Dictionary
	var mid: Vector2
	var rng := RandomNumberGenerator.new()
	var hands_free := 0.0          # a person cannot press keys faster than this allows
	var stepping := 0.0
	var swung := 0.0               # when the last swing landed
	var was_swinging := false
	var move_after := 0.0
	var side := 1.0
	var saw: Dictionary = {}       # threat id -> when it was first seen
	var dodging := 0.0
	var cast_due := -9.0
	var drift := Vector2.ZERO      # where the other one is really heading, once sidesteps are averaged out
	var attention: Array[float] = [0.0, 0.0, 0.0, 0.0]    # nobody presses a key the instant it comes up

	func _init(w_: World, me_: Unit, foe_: Unit, can_: Dictionary, mid_: Vector2) -> void:
		w = w_
		me = me_
		foe = foe_
		can = can_
		mid = mid_
		rng.seed = w.rng.randi() + me.id
		for i in 4:
			attention[i] = rng.randf_range(0.0, 1.0)
		while me.points > 0:
			var done := false
			for s: int in [3] + Bot.SKILL_ORDER[me.key]:
				if (me.ranks[s] == 0 or s == 3 or me.ranks.slice(0, 3).min() > 0) and w.rank_up(me, s):
					done = true
					break
			if not done:
				break

	func drop() -> void:
		w = null
		me = null
		foe = null

	func play() -> void:
		var t := w.t
		if not me.alive or not foe.alive:
			return
		drift = drift.lerp(foe.vel.limit_length(foe.ms_now), 0.10)
		var swinging := me.windup_target != null
		if was_swinging and not swinging:
			swung = t
			move_after = t + maxf(0.0, rng.randfn(0.03, 0.02) + maxf(0.0, can.get("off", 0.0)))
		was_swinging = swinging
		if can.has("trick") and me.key == "rosaria" and _hit_coming(0.3):
			w.cmd_cast(me, 2, me.pos, me)      # instant, so it fits into anything else
		if can.has("dodge") and _dodge():
			return
		if t < dodging or t < hands_free or me.stunned(t):
			return
		if me.casting() or me.dash_left > 0.0:
			if can.has("early") or can.has("trick"):
				_press(true)
			elif not can.has("early"):
				hands_free = t + rng.randf_range(0.12, 0.25)      # notices the cast is over, then acts
			return
		var early_break: bool = can.get("off", 0.0) < 0.0 and swinging and me.windup_end - t <= -float(can.off)
		if swinging and not early_break:
			return
		if me.hp_frac() < 0.35 and me.ready(5, t):
			w.cmd_cast(me, 5, me.pos)
		if not swinging and _press(false):
			return
		_walk_and_swing(early_break)

	func _reach() -> float:
		return w.attack_reach(me, foe)

	func _walk_and_swing(breaking: bool) -> void:
		var t := w.t
		var d := me.pos.distance_to(foe.pos)
		if not can.has("step"):
			w.cmd_attack(me, foe)
			return
		var ready := t >= me.atk_ready - 0.02 and not (can.has("dodge") and _threatened())
		if ready and not breaking:
			w.cmd_attack(me, foe)
			return
		if t < move_after and not breaking:
			return
		if t < stepping:
			return
		stepping = t + rng.randf_range(0.10, 0.22)
		if me.atk_range < 3.0:
			# Up close, stay on them: walk where they are going.
			var gap := 2.3 if me.key == "ciuccio" and can.has("trick") else 1.4
			w.cmd_move(me, foe.pos + foe.vel * 0.25 + (me.pos - foe.pos).normalized() * gap)
			return
		var away := (me.pos - foe.pos) / maxf(0.1, d)
		var want := _reach() - 0.4
		if rng.randf() < 0.3 or me.pos.distance_to(mid) > 9.0:
			side = signf((mid - me.pos).dot(away.orthogonal())) if me.pos.distance_to(mid) > 6.0 else -side
			if side == 0.0:
				side = 1.0
		var go := away.orthogonal() * side
		if foe.atk_range < 3.0:
			go = away * (1.5 if d < want else -0.5) + go * 0.5
		else:
			go += away * clampf(want - d, -1.0, 1.0)
		w.cmd_move(me, me.pos + go.normalized() * 1.6)

	func _aim(slot: int) -> Vector2:
		if me.ability(slot).kind == "dash" and me.atk_range > 3.0:      # hop away from trouble, or sideways
			var away := (me.pos - foe.pos).normalized()
			return me.pos + (away if foe.atk_range < 3.0 else away.orthogonal() * side) * 4.5
		if not can.has("aim") or foe.stunned(w.t) or foe.rooted(w.t):
			return foe.pos
		var a := me.ability(slot)
		var wait: float = a.get("cast", 0.0) + a.get("delay", 0.0)
		if a.has("speed"):
			wait += maxf(0.0, me.pos.distance_to(foe.pos) - 1.0) / a.speed
		return foe.pos + drift * wait

	## Something aimed is on its way: finish moving before committing to anything.
	func _threatened() -> bool:
		if foe.casting() and _watches_cast() and foe.ability(foe.cast_slot).kind in ["line", "dash", "blast"]:
			return true
		for s in w.shots:
			if s.team != me.team and s.homing == null and not s.hit.has(me.id) and (me.pos - s.pos).dot(s.dir) > 0.0 and _follows(s):
				return true
		return false

	func _press(during: bool) -> bool:
		var t := w.t
		var d := me.pos.distance_to(foe.pos)
		for slot: int in [3, 0, 1, 2]:
			if me.next_slot == slot or me.ranks[slot] == 0 or me.mana < me.mana_cost(slot) or me.cd[slot] - t > (0.2 if can.has("early") else 0.0):
				continue
			if me.cd[slot] > 0.0 and t < me.cd[slot] + attention[slot] and not can.has("trick") or t < attention[slot]:
				continue
			var a := me.ability(slot)
			var fits := false
			match a.kind:
				"line": fits = d < a.range * 0.9
				"blast": fits = d < a.range + a.radius * 0.3
				"nova": fits = d < a.radius * 0.85
				"cone": fits = d < a.range * 0.9
				"zone": fits = d < a.radius * 0.7
				"dash": fits = (d < a.range and d > 1.5) if me.atk_range < 3.0 else (foe.atk_range < 3.0 and d < 3.2)
				"buff": fits = d < _reach() + 1.0
				"ally": fits = me.hp_frac() < 0.75
			if can.has("trick"):
				fits = _trick(slot, a, d, fits)
			if not fits:
				continue
			if can.has("dodge") and a.get("cast", 0.0) > 0.0 and _threatened():
				continue
			if during and me.dash_left > 0.0 and not can.has("trick"):
				continue
			if during and not can.has("early") and me.dash_left <= 0.0:
				continue
			if w.cmd_cast(me, slot, _aim(slot), me):
				if me.next_slot == slot:
					return false        # remembered for later: keep moving meanwhile
				attention[slot] = rng.randf_range(0.0, 0.8)
				hands_free = t + (0.08 if can.has("early") else 0.15)
				return true
		return false

	## What a practised player does with this hero.
	func _trick(slot: int, a: Dictionary, d: float, fits: bool) -> bool:
		var t := w.t
		var fresh := t - swung < 0.2 or me.atk_ready - t > 0.5 / me.aspd_now      # the weapon was just used
		var dashing := me.dash_left > 0.0
		if a.has("reset"):
			if a.kind == "dash" and foe.atk_range < 3.0:
				return d < 3.5 and fresh      # a hop away is worth more than an early one
			return fresh and d < _reach() + (1.5 if a.kind == "dash" else 0.3) and (a.kind != "nova" or fits)
		if dashing:
			var land := (me.pos + me.dash_dir * me.dash_left).distance_to(foe.pos)
			return land < a.get("range", 0.0) * 0.8 if a.kind == "cone" else (land < a.radius * 0.7 if a.kind == "nova" else fits)
		var patient := t - maxf(me.cd[slot], 1.0) < 0.6       # worth holding for a moment, not for long
		match me.key:
			"gennaro", "munaciello":
				return fits and not (slot == 0 and me.ready(2, t) and d > 2.5)      # save the swing for the charge
			"ciuccio":
				return fits and (slot != 0 or d > a.range * a.tip[0] - 0.1 or not patient)
			"fiammetta":
				return fits and not (slot == 0 and me.ready(1, t) and patient)      # crystal first
			"pasquale":
				return fits and (slot != 1 or foe.rooted(t) or me.cd[2] - t > 2.0)     # bind, then thunder
			"gaetano":
				return fits and not (slot == 0 and me.ready(1, t) and patient)      # hook first
			"sasa":
				return fits and not (slot == 2 and me.ready(0, t) and patient)      # squirt first
			"assunta":
				return fits and not (slot == 2 and me.ready(1, t) and patient)      # salt on the ground, then the push
			"rosaria", "pulcinella":
				if a.kind == "ally" and a.has("shield"):
					return fits and not a.get("catch", false)
				if a.has("extend"):
					return fits and (foe.stunned(t) or me.cd[0] - t > 2.0)
		return fits

	func _hit_coming(within: float) -> bool:
		for s in w.shots:
			if s.team != me.team:
				var gap := s.pos.distance_to(me.pos) / s.speed
				if gap < within and gap > 0.05 and (s.homing == me or (s.dir.dot((me.pos - s.pos).normalized()) > 0.95)):
					return w.t - s.born > 0.1
		return false

	## Leaves the path of whatever was seen at least a quarter of a second ago.
	func _dodge() -> bool:
		var t := w.t
		if me.casting() or me.stunned(t) or me.rooted(t) or me.dash_left > 0.0 or t < dodging:
			return false
		var line := func(from: Vector2, dir: Vector2, width: float, speed: float, wait: float, reach: float) -> bool:
			var v: Vector2 = me.pos - from
			var along := v.dot(dir)
			if along < -0.2 or along > reach + 0.5:
				return false
			var off := v.dot(dir.orthogonal())
			var need: float = width + me.radius + 0.1 - absf(off)
			if need <= 0.0:
				return false
			var time := wait + along / speed
			if need / me.ms_now > time + 0.05:
				return false
			return _leave(dir.orthogonal() * (1.0 if off >= 0.0 else -1.0), need, time)
		if foe.casting() and _watches_cast():
			var a := foe.ability(foe.cast_slot)
			if a.kind in ["line", "dash"] and a.get("width", 0.0) > 0.0:
				if line.call(foe.pos, (foe.cast_aim - foe.pos).normalized(), a.width, a.speed, maxf(0.0, foe.cast_end - t), a.range):
					return true
			elif a.kind in ["nova", "cone"] and me.atk_range > 3.0:
				var gap: float = a.get("radius", a.range if a.has("range") else 0.0) + me.radius + 0.1 - me.pos.distance_to(foe.pos)
				if gap > 0.0 and gap / me.ms_now < foe.cast_end - t + 0.05:
					return _leave((me.pos - foe.pos).normalized(), gap, foe.cast_end - t)
		for s in w.shots:
			if s.team != me.team and s.homing == null and _follows(s) and not s.hit.has(me.id):
				if line.call(s.pos, s.dir, s.width, s.speed, 0.0, s.left):
					return true
		for z in w.zones:
			if z.team != me.team and _seen("z%d" % z.id) and (z.burst or not z.follow):
				var out := (me.pos - z.pos).normalized() if me.pos.distance_to(z.pos) > 0.05 else Vector2.UP
				var gap := z.radius + me.radius + 0.1 - me.pos.distance_to(z.pos)
				if gap > 0.0 and (not z.burst or gap / me.ms_now < z.at - t + 0.05):
					return _leave(out, gap, z.at - t)
		return false

	func _watches_cast() -> bool:
		cast_due = foe.cast_end
		return _seen("c%.2f" % foe.cast_end)

	## Whoever saw the wind-up is already watching for the shot that comes out of it.
	func _follows(s: Shot) -> bool:
		var from_cast: bool = absf(s.born - cast_due) < 0.07 and w.t - float(saw.get("c%.2f" % cast_due, w.t)) >= REACT
		return from_cast or _seen("s%d" % s.id)

	func _seen(id: String) -> bool:
		if not saw.has(id):
			saw[id] = w.t
		return w.t - float(saw[id]) >= REACT

	func _leave(dir: Vector2, need: float, time: float) -> bool:
		if me.windup_target != null and (me.windup_end - w.t + need / me.ms_now < time or me.windup_end - w.t < 0.1):
			return false      # there is time to finish the swing, or it is as good as done
		w.cmd_move(me, me.pos + dir * (need + 0.3))
		dodging = w.t + clampf(need / me.ms_now, 0.06, 0.6)
		return true
