class_name Bot extends RefCounted
## One computer-controlled hero. Each decision scores several modes and runs the best one:
##   fight, retreat, recall, job (lane / alleys / boss / rally), gank, cafe (open one), coffee (drink one), lotto (go and hold the table), order (take a pizza to the boat)
## Between decisions it handles fast reactions: dodging, kiting and spacing.

## No level gives bots extra stats, gold or vision. Only reactions, precision and judgement change.
## react: seconds before something new is acted on. tech: how often the hero's own combination is used when it fits.
## late: average delay before each attack while kiting; only bots below 0.2 step between attacks at all.
## slip: how often a swing at a hero is broken off by moving too early, the classic beginner's mistake.
const LEVELS := {
	"easy":   {"slip": 0.35, "tech": 0.0, "late": 0.30, "react": 0.60, "aim": 1.30, "farm": 0.45, "think": 0.32, "dodge": 0.10, "noise": 0.35, "gank": 0.12},
	"normal": {"slip": 0.10, "tech": 0.35, "late": 0.14, "react": 0.38, "aim": 0.70, "farm": 0.72, "think": 0.22, "dodge": 0.40, "noise": 0.18, "gank": 0.05},
	"hard":   {"slip": 0.02, "tech": 0.75, "late": 0.06, "react": 0.26, "aim": 0.32, "farm": 0.90, "think": 0.14, "dodge": 0.70, "noise": 0.08, "gank": 0.0},
	"master": {"slip": 0.0, "tech": 0.95, "late": 0.03, "react": 0.20, "aim": 0.10, "farm": 0.98, "think": 0.10, "dodge": 0.90, "noise": 0.03, "gank": 0.0},
}
const SKILL_ORDER := {
	"gennaro": [0, 1, 2], "concetta": [0, 1, 2], "nunzia": [0, 2, 1], "ciuccio": [0, 1, 2], "fiammetta": [0, 1, 2],
	"pasquale": [0, 1, 2], "carmela": [0, 1, 2], "gaetano": [0, 2, 1], "rosaria": [1, 2, 0], "pulcinella": [0, 1, 2],
	"totonno": [0, 1, 2], "munaciello": [0, 2, 1], "assunta": [0, 1, 2], "mimi": [0, 1, 2], "sasa": [1, 0, 2], "signal": [0, 2, 1], "ngubu": [0, 1, 2], "pelejo": [2, 0, 1], "bufeo": [0, 1, 2], "kapi": [0, 1, 2]}

var brain: TeamBrain
var world: World
var me: Unit
var role := ""
var style := ""
var skill: Dictionary
var level_name := "hard"
var job: Dictionary = {}
var mode := "job"
var next_think := 0.0
var next_micro := 0.0
var dodge_until := 0.0
var margin := 0.0
var foes: Array[Unit] = []
var friends: Array[Unit] = []
var margin_at := 0.0
var noise := 0.0
var crumbs := Vector2.ZERO    # where an ingredient lies that we are after
var larder := Vector2.ZERO    # under which balcony something is waiting for us
var cup := -1                  # the bar we are off to for a coffee
var gank: Dictionary = {}
var next_gank_check := 0.0
var shots_out: Array[Dictionary] = []
var move_goal := Vector2(-99, -99)
var move_at := -9.0
var rng := RandomNumberGenerator.new()
var strafe := 1.0
var tech := 0.0
var shoot_at := 0.0            # when the next attack will really be pressed; nobody is exactly on time
var dash_seen := -1.0          # the dash for which the follow-up has already been decided
var nerve := 0.0               # how readily this one bets everything on a fight
var bet: Dictionary = {}       # {"foe", "until", "n": enemies there when it was made}: no running any more
var bet_at := 0.0
var bolt := Vector2.INF        # where to, while somebody is close behind
var bolt_at := 0.0
var why := ""                  # reason for the latest attack order, for the farming report

func _init(brain_: TeamBrain, u: Unit, difficulty: String) -> void:
	brain = brain_
	world = brain.world
	me = u
	role = u.role
	style = Heroes.DB[u.key].style
	level_name = difficulty
	skill = LEVELS[difficulty]
	tech = brain.w.get("tech", skill.tech)
	rng.seed = world.rng.randi() + u.id * 7919
	next_think = rng.randf() * 0.3
	nerve = rng.randf() + float({"assassin": 0.35, "fighter": 0.25, "tank": 0.10, "marksman": 0.05, "mage": 0.0, "healer": -0.35}.get(style, 0.0))
	job = {"type": "alleys"} if role == "alleys" else {"type": "lane", "lane": Heroes.ROLE_LANE[role], "push": false}

func dispose() -> void:
	brain = null
	world = null
	me = null
	foes.clear()
	friends.clear()
	gank.clear()
	shots_out.clear()

func set_job(j: Dictionary) -> void:
	job = j

func ranged() -> bool:
	return me.atk_range > 3.0

func squishy() -> bool:
	return style in ["mage", "marksman", "healer"]

# ---------------------------------------------------------------- main loop

func think() -> void:
	var t := world.t
	if me.points > 0:
		_level_up()
	if not me.alive:
		if world.tick % 5 == 0:          # asked at every step here, unlike below
			_shop()
		mode = "job"
		gank = {}
		return
	if world.tick % 3 == me.id % 3:
		_check_shots_out()
		if _catch_hit() or _dodge():
			return
	if me.inside != null:
		return
	if me.dash_left > 0.0:
		_during_dash()
		return
	if t < dodge_until:
		return
	if t < next_think:
		return
	next_think = t + skill.think * rng.randf_range(0.8, 1.2)
	if world.in_fountain(me):
		_shop()
		if (me.hp_frac() < 0.92 or me.mana < me.max_mana * 0.85) and not _emergency():
			if me.pos.distance_to(world.map.fountain[me.team]) > 3.0:
				_go(world.map.fountain[me.team])
			return
	if me.stunned(t) or me.casting() or me.dash_left > 0.0:
		return
	_perceive()
	if me.holds != null and not foes.is_empty():      # a friend in the mouth: carry them out of it
		_go(_safe_spot())
		return
	_support_allies()
	if me.windup_target != null:
		if mode == "fight" and me.windup_target.kind == Unit.Kind.HERO and rng.randf() < skill.slip:
			_go(me.pos + _home_dir().rotated(rng.randf_range(-1.0, 1.0)) * 1.5, false)
		return
	_decide()
	if me.brick and _throw_brick():
		return
	match mode:
		"fight": _fight()
		"retreat": _retreat()
		"recall": _recall()
		"gank": _do_gank()
		"cafe": _do_cafe()
		"coffee": _go(world.cafes[cup].pos)
		"lotto": _do_lotto()
		"basket": _go(larder)
		"food": _go(crumbs)
		"coat": _do_coat()
		"order": _go(world.map.order_spots[world.order.spot])
		_: _do_job()

func _emergency() -> bool:
	return brain.plan.type == "defend" and brain.plan.score > 0.95 and me.hp_frac() > 0.55

func _perceive() -> void:
	foes = world.enemies_of(me.team, me.pos, 14.0)
	friends = world.allies_of(me.team, me.pos, 14.0)
	if world.t >= margin_at:
		margin_at = world.t + 0.25
		var all_foes := foes.duplicate()
		# Remember enemies who just stepped out of sight.
		for h in world.heroes:
			if h.team != me.team and h.alive and not world.sees(me.team, h):
				if brain.unseen_for(h) < 3.5 and brain.last_pos(h).distance_to(me.pos) < 12.0:
					all_foes.append(h)
		if all_foes.is_empty():
			margin = 1.0
		else:
			var typed: Array[Unit] = []
			typed.assign(all_foes)
			var center := me.pos.lerp(brain.last_pos(typed[0]), 0.5)
			margin = Fight.estimate(world, brain, friends, typed, center).margin
			noise = lerpf(noise, rng.randf_range(-1.0, 1.0) * skill.noise, 0.4)
			margin = clampf(margin + noise, -1.0, 1.0)

func _enemy_tower_at(p: Vector2, extra := 0.0) -> Unit:
	for s in world.structures:
		if s.alive and s.team != me.team and s.kind == Unit.Kind.TOWER and s.pos.distance_to(p) < World.TOWER_RANGE + extra:
			return s
	return null

func _own_tower_near(p: Vector2, r: float) -> bool:
	for s in world.structures:
		if s.alive and s.team == me.team and s.kind == Unit.Kind.TOWER and s.pos.distance_to(p) < r:
			return true
	return false

func _tower_covered(s: Unit) -> bool:
	# True when our minions are soaking the tower's shots.
	var n := 0
	for m in world.minions:
		if m.alive and m.team == me.team and m.pos.distance_to(s.pos) < World.TOWER_RANGE:
			n += 1
	return n >= 2 or (n >= 1 and s.target != null and s.target.kind == Unit.Kind.MINION and s.target.hp_frac() > 0.5)

# ---------------------------------------------------------------- choosing a mode

func _decide() -> void:
	var t := world.t
	var w := brain.w
	var hpf := me.hp_frac()
	var target := _pick_target()
	var scores := {"job": 0.45}
	var near := INF
	for f in foes:
		near = minf(near, f.pos.distance_to(me.pos))
	# --- fight
	if target:
		var d := target.pos.distance_to(me.pos)
		var kill := _kill_chance(target)
		var s: float = 0.40 + margin * 0.55 + kill * 0.45 + w.aggression
		if job.type == "lane" and brain.laning() and kill < 0.5:
			s -= 0.08 - clampf(margin - w.harass_need, -0.2, 0.3) * 0.6   # laning is mostly about farm
		if hpf < 0.3:
			s -= (0.3 - hpf) * 1.6 * (1.0 - kill)
		s -= maxf(0.0, d - 8.0) * 0.06
		var tw := _enemy_tower_at(target.pos)
		if tw and not (_tower_covered(tw) and target.last_hero_hit < t - 4.0):
			var shots := me.hp / maxf(1.0, tw.ad * 1.5 * world.mitigation(tw, me, "phys"))
			s -= w.dive_care * (1.0 - clampf((shots - 2.0) / 5.0, 0.0, 0.8)) * (1.0 - kill * 0.7)
		if job.type == "boss" or job.get("group", false):
			s += 0.10
		scores["fight"] = s
	# --- retreat
	var risk: float = brain.threat(me.pos, 2.5)
	var helpers := friends.size()
	var outnumbered := maxf(0.0, risk - helpers * 0.95)
	var care: float = w.threat_care
	var flee := 0.0
	if near < 13.0:
		flee = 0.38 - margin * 0.60 + maxf(0.0, w.retreat_hp - hpf) * 1.5
		if near > 9.0:
			flee -= (near - 9.0) * 0.07
		if squishy() and near < 3.5:
			flee += 0.08
	var forward := _forwardness()
	flee = maxf(flee, outnumbered * care * clampf(forward, 0.0, 1.0))
	if hpf < 0.22:
		flee = maxf(flee, 0.5 + 0.25 * minf(1.0, risk))
	for s in world.structures:
		if s.alive and s.team != me.team and s.target == me:
			var hits := me.hp / maxf(1.0, s.ad * 1.6 * world.mitigation(s, me, "phys"))
			flee = maxf(flee, 1.05 - clampf((hits - 2.0) * 0.1, 0.0, 0.35))
	if _own_tower_near(me.pos, 5.0) and hpf > 0.35:
		flee -= 0.25
	scores["retreat"] = flee
	_weigh_bet(target, near)
	if not bet.is_empty():
		scores["fight"] = maxf(scores.get("fight", 0.0), 1.15)
		scores["retreat"] = minf(flee, 0.3)
	# --- recall
	if t > 60.0 and not world.in_fountain(me):
		var need := 0.0
		if hpf < 0.42:
			need = 0.48 + (0.42 - hpf) * 1.2
		if me.mana < me.max_mana * 0.14 and (style == "mage" or style == "healer"):
			need = maxf(need, 0.5)
		var goal := _next_item()
		if goal != "" and me.gold >= Items.price(goal, me.items) and me.gold > w.recall_gold * 0.8:
			need = maxf(need, 0.5)
		elif me.gold > w.recall_gold * 1.6:
			need = maxf(need, 0.49)
		if me.bag.size() > 0 and world.kitchens[me.team].in.size() + me.bag.size() >= World.BAG:      # what is in the bag would finish a pizza
			need = maxf(need, 0.50 if role == "alleys" else 0.40) + 0.04
		if near < 15.0:
			need *= 0.4
		if (job.type == "boss" or job.get("group", false)) and hpf > 0.5:
			need *= 0.6
		# Leave when the lane is under control, not with a wave crashing into our tower.
		if job.type == "lane" and hpf > 0.35 and need < 0.6:
			var info := brain.lane_info[job.lane]
			if info.foes >= 3 and info.foe_front < info.my_tower + 8.0:
				need *= 0.7
		scores["recall"] = need
	# --- gank and roam
	if t >= next_gank_check:
		next_gank_check = t + (1.0 if role == "alleys" else 2.5)
		_consider_gank()
	if not gank.is_empty():
		scores["gank"] = gank.score
	# --- open a coffee bar on the way
	var li := _cafe_to_light()
	if li >= 0:
		scores["cafe"] = 0.47 + (0.06 if role in ["support", "alleys"] else 0.0)
	# --- a coffee before going back in
	cup = _coffee_near()
	if cup >= 0:
		scores["coffee"] = 0.50 + 0.25 * maxf(0.75 - hpf, 0.0) - 0.012 * me.pos.distance_to(world.cafes[cup].pos)
	# --- a basket on a rope
	var bite := _basket_worth()
	if bite > 0.0:
		scores["basket"] = bite
	# --- something good lying in the street
	var snack := _food_worth()
	if snack > 0.0:
		scores["food"] = snack
	# --- a bargain in the alley
	var deal := _coat_worth()
	if deal > 0.0:
		scores["coat"] = deal
	# --- the lottery
	var luck := _lotto_worth()
	if luck > 0.0:
		scores["lotto"] = luck
	# --- a pizza to deliver
	var tip := _order_worth()
	if tip > 0.0:
		scores["order"] = tip
	scores[mode] = float(scores.get(mode, -1.0)) + (0.07 if scores.has(mode) else 0.0)
	var best := "job"
	var bs := -INF
	for k: String in scores:
		if scores[k] > bs:
			bs = scores[k]
			best = k
	mode = best

## Hurt, with somebody close behind: run, or turn round and try to take them along? Not everybody decides the same way, nor the same way twice.
func _weigh_bet(foe: Unit, near: float) -> void:
	var t := world.t
	if not int(brain.w.get("bold", 3)) & 1:          # to compare with
		return
	if not bet.is_empty():
		var f: Unit = bet.foe
		if t < bet.until and f.alive and world.sees(me.team, f) and f.pos.distance_to(me.pos) < 9.0 and foes.size() <= bet.n:
			return
		bet = {}
		bet_at = t + 2.5
	if foe == null or t < bet_at or me.hp_frac() > 0.5 or near > 6.5:
		return
	bet_at = t + 0.8
	if rng.randf() > skill.tech + 0.15:
		return
	var hit := (Fight.burst(world, brain, me) * 0.8) * Fight.resist(foe, 0.55)
	var kill_in := maxf(0.4, (foe.hp + foe.shield - hit) / maxf(1.0, Fight.auto_dps(me) * Fight.resist(foe, 0.55))) + maxf(0.0, foe.pos.distance_to(me.pos) - world.attack_reach(me, foe)) / 3.5
	var pain := 0.0
	var blow := 0.0
	for f in foes:
		if f.pos.distance_to(me.pos) < 9.0:
			pain += Fight.auto_dps(f)
			blow += Fight.burst(world, brain, f) * 0.6
	var tower := _enemy_tower_at(foe.pos)
	if tower:
		pain += tower.ad * tower.aspd * 1.4
	for a in friends:                                    # somebody helps, or takes some of it
		if a != me and a.pos.distance_to(foe.pos) < 8.0:
			kill_in *= 0.65
			pain *= 0.75
	var mine := Fight.resist(me, 0.55)
	var fall_in := maxf(0.2, (me.hp + me.shield - blow * mine) / maxf(1.0, pain * mine))
	var odds := clampf(0.5 + (fall_in - kill_in) * 0.20, 0.0, 1.0)
	var out := 0.25 + (near - foe.atk_range) * 0.07 + (me.ms_now - foe.ms_now) * 0.15      # the chance to get away
	if me.ready(4, t):
		out += 0.25
	for s in 3:
		if me.ranks[s] > 0 and me.ready(s, t) and me.ability(s).kind == "dash":
			out += 0.15
	if _own_tower_near(me.pos, 11.0):
		out += 0.30
	out -= 0.15 * maxf(0.0, foes.size() - friends.size())
	if odds + nerve * 0.30 - clampf(out, 0.0, 1.0) * 0.55 + rng.randfn() * (0.05 + skill.noise) > 0.64 and odds > 0.44:
		bet = {"foe": foe, "until": t + clampf(kill_in + 1.5, 2.5, 5.0), "n": foes.size()}
		world.emit({"t": "bet", "u": me, "v": foe, "odds": odds})

## 0 near our own towers, 1 deep in enemy land.
func _forwardness() -> float:
	var x := me.pos.x if me.team == 0 else GameMap.W - me.pos.x
	return clampf((x - 40.0) / 50.0, 0.0, 1.0)

func _pick_target() -> Unit:
	var best: Unit = null
	var bs := -INF
	var reach := me.atk_range + (6.0 if not ranged() else 4.5)
	for f in foes:
		var d := f.pos.distance_to(me.pos)
		if d > maxf(reach, 9.5):
			continue
		var ehp := (f.hp + f.shield) / Fight.resist(f, 0.55)
		var s := 2.2 - ehp / 1400.0 - d * 0.10
		var st: String = Heroes.DB[f.key].style
		if st == "marksman" or st == "mage":
			s += 0.35
		elif st == "tank":
			s -= 0.35
		if f.stunned(world.t) or f.rooted(world.t):
			s += 0.4
		if d <= world.attack_reach(me, f):
			s += 0.45
		if _enemy_tower_at(f.pos):
			s -= 0.6
		# Focus the same target as nearby teammates.
		for b in brain.bots:
			if b != self and b.mode == "fight" and b.me.target == f:
				s += 0.22
		if me.target == f:
			s += 0.15
		if s > bs:
			bs = s
			best = f
	return best

## 0..1 estimate of whether we can finish f within about three seconds.
func _kill_chance(f: Unit) -> float:
	var dmg := 0.0
	for a in friends:
		var d := a.pos.distance_to(f.pos)
		if d > 10.0:
			continue
		var share := 1.0 if a == me else 0.7
		dmg += (Fight.burst(world, brain, a) + Fight.auto_dps(a) * (2.6 if d < a.atk_range + 2.0 else 1.4)) * share
	dmg *= Fight.resist(f, 0.55)
	return clampf((dmg / maxf(1.0, f.hp + f.shield) - 0.7) / 0.6, 0.0, 1.0)

# ---------------------------------------------------------------- fighting

func _fight() -> void:
	why = "fight"
	var target := _pick_target()
	if target == null:
		_do_job()
		return
	var d := target.pos.distance_to(me.pos)
	if _use_abilities(target, d):
		return
	if role != "alleys" and me.hp_frac() < 0.35 and me.ready(5, world.t) and d < 9.0:
		world.cast(me, 5, me.pos)
	if ranged():
		_kite(target, d)
	else:
		if d > 4.0 and style == "tank" and margin < 0.05 and friends.size() > 1 and _kill_chance(target) < 0.4:
			# Front line waits for the team instead of running in alone.
			var ahead := _team_center()
			if me.pos.distance_to(ahead) > 6.0:
				_go(ahead)
				return
		if _since_swing() <= World.STEP_WINDOW and d > 1.5 and _sharp() and target.vel.dot(target.pos - me.pos) > 0.0:
			_go(target.pos + target.vel * 0.3, false)      # stay on someone who is backing away
			return
		world.cmd_attack(me, target)

func _since_swing() -> float:
	return world.t - me.swung_at

func _team_center() -> Vector2:
	var c := Vector2.ZERO
	for f in friends:
		c += f.pos
	return c / maxf(1.0, friends.size())

## Attack whenever the weapon is ready, and use the time in between to keep good spacing.
func _kite(target: Unit, d: float) -> void:
	var t := world.t
	var reach := world.attack_reach(me, target)
	if t >= me.atk_ready - 0.03 and d <= reach + 0.2:
		if shoot_at < me.atk_ready:
			shoot_at = me.atk_ready + rng.randf() * 2.0 * skill.late
		if t >= shoot_at - 0.03:
			world.cmd_attack(me, target)
			return
	elif skill.late >= 0.2 and d <= reach:
		return      # beginners stand where they are
	elif _since_swing() <= World.STEP_WINDOW and not _sharp():
		return      # too slow for the quickstep this time
	var danger := Vector2.ZERO
	for f in foes:
		var fd := f.pos.distance_to(me.pos)
		var safe := (f.atk_range + 2.6) if f.atk_range < 3.0 else (4.2 if margin > 0.2 else 5.2)
		if fd < safe:
			danger += (me.pos - f.pos).normalized() * (safe - fd)
	if danger.length() > 0.2:
		var p := me.pos + danger.normalized() * 2.4
		if not world.map.walkable(p):
			p = me.pos + (danger.normalized() + _home_dir()).normalized() * 2.2
		_go(p, true)
	elif d > reach - 0.4:
		var tw := _enemy_tower_at(target.pos, -0.5)
		if tw and _kill_chance(target) < 0.6 and not _tower_covered(tw):
			return
		_go(target.pos, true)
	else:
		# In range and safe: sidestep so skillshots are harder to land.
		if rng.randf() < 0.25:
			strafe = -strafe
		var side := (target.pos - me.pos).normalized().orthogonal() * strafe
		_go(me.pos + side * 1.6, true)

func _home_dir() -> Vector2:
	return (world.map.fountain[me.team] - me.pos).normalized()

func _use_abilities(target: Unit, d: float) -> bool:
	var t := world.t
	var kill := _kill_chance(target)
	# Ultimates wait for a fight worth having.
	var big := kill > 0.35 or (foes.size() >= 2 and friends.size() >= 2 and margin > -0.5)
	var sharp := _sharp()
	for slot: int in ([3, 2, 1, 0] if sharp and me.key in ["fiammetta", "gaetano"] else [3, 2, 0, 1]):
		if not me.ready(slot, t):
			continue
		var a := me.ability(slot)
		if slot == 3 and not big:
			continue
		if sharp and not _worth_now(slot, a, target, d):
			continue
		if slot == 3 and target.hp < me.ability_damage(0) * 0.8 and foes.size() == 1:
			continue
		if mode != "fight" and brain.laning() and me.mana < me.max_mana * 0.45:
			continue
		match a.kind:
			"line", "blast":
				if a.get("drop", false):          # he lands where he strikes: only on somebody worth it, and not under their tower
					var tw := _enemy_tower_at(target.pos)
					if (tw == null or kill > 0.7) and d > 3.0 and (margin > -0.1 or kill > 0.5) and _try_skillshot(slot, target, 0.28):
						return true
				elif _try_skillshot(slot, target):
					return true
			"nova":
				var n := 0
				for f in foes:
					if _predict(f, a.get("cast", 0.0) + a.get("delay", 0.0)).distance_to(me.pos) < a.radius * 0.92:
						n += 1
				var hurt := 0
				if a.has("ally_heal"):
					for h in friends:
						if h.hp_frac() < 0.5 and h.pos.distance_to(me.pos) < a.radius:
							hurt += 1
				if a.has("extend") and sharp and n > 0 and not _any_stunned(a.radius) and me.cd[0] - t < 2.0 and me.ranks[0] > 0:
					continue      # the stun is coming; ring again on top of it
				if n >= (2 if slot == 3 and kill < 0.6 and foes.size() > 1 else 1) or hurt >= 2:
					return world.cast(me, slot, target.pos)
			"cone":
				if d < a.range * 0.9:
					return world.cast(me, slot, _predict(target, a.cast))
			"zone":
				if a.range > 0.0:
					if d < a.range:
						return world.cast(me, slot, _predict(target, a.cast + 0.1))
				elif d < a.radius * 0.8:
					return world.cast(me, slot, me.pos)
			"buff":
				if a.has("aspd") and d <= world.attack_reach(me, target) + 0.5:
					world.cast(me, slot, me.pos)
				elif a.has("shield") and (t - me.last_hurt < 0.8 or d < 3.5):
					world.cast(me, slot, me.pos)
				elif a.has("empower") and d < 7.0:
					world.cast(me, slot, me.pos)
			"dash":
				if squishy():
					if a.has("reset") and sharp and _just_swung() and d < world.attack_reach(me, target) + 1.0 and (margin > 0.0 or kill > 0.5):
						return world.cast(me, slot, _hop_spot(target, a.range))
					if kill > 0.75 and margin > 0.25 and d > world.attack_reach(me, target) and _enemy_tower_at(target.pos) == null:
						return world.cast(me, slot, me.pos + (target.pos - me.pos).normalized() * minf(a.range, d - me.atk_range * 0.8))
				elif d < a.range * 0.95 and d > 1.6 and (margin > -0.05 or kill > 0.5):
					var tw := _enemy_tower_at(target.pos)
					if tw == null or kill > 0.6 or _tower_covered(tw):
						return world.cast(me, slot, _predict(target, a.get("cast", 0.0) + d / a.speed))
	return false

# ---------------------------------------------------------------- combinations

## Whether this bot plays the finer points right now. Rolled per half second, so that weaker bots do it unevenly.
func _sharp() -> bool:
	return fposmod(sin(floorf(world.t * 2.0) * 12.9898 + me.id * 78.233) * 43758.5453, 1.0) < tech

func _just_swung() -> bool:
	return me.windup_target == null and me.atk_ready - world.t > 0.45 / me.aspd_now

func _any_stunned(r: float) -> bool:
	for f in foes:
		if f.stunned(world.t) and f.pos.distance_to(me.pos) < r:
			return true
	return false

## Holds abilities back for the moment they are worth most.
func _worth_now(slot: int, a: Dictionary, target: Unit, d: float) -> bool:
	var t := world.t
	if a.has("reset") and a.kind != "dash" and d <= world.attack_reach(me, target) + 0.3:
		return _just_swung()                              # attack, ability, attack
	if a.has("from_dash") and me.ranks[2] > 0 and me.ready(2, t) and d > 2.8 and d < 6.0:
		return false                                      # save the swing for the charge
	if a.has("tip") and d < a.range * a.tip[0] and t - me.cd[slot] < 0.6 and not target.stunned(t):
		return false
	if me.key == "pasquale" and slot == 1 and not target.rooted(t) and me.ranks[2] > 0 and me.cd[2] - t < 1.0:
		return false                                      # bind first, then thunder
	return true

## A sideways hop that keeps the target in reach and other enemies at a distance.
func _hop_spot(target: Unit, r: float) -> Vector2:
	var side := (target.pos - me.pos).normalized().orthogonal() * strafe
	var away := Vector2.ZERO
	for f in foes:
		if f.pos.distance_to(me.pos) < 4.5:
			away += (me.pos - f.pos).normalized()
	var p := me.pos + (side + away * 0.8).normalized() * r
	return p if world.map.walkable(p) else me.pos - (side - away * 0.8).normalized() * r

## Starts the next ability while still travelling, when it will reach someone on arrival.
func _during_dash() -> void:
	if dash_seen == me.dash_at or me.casting() or world.t - me.dash_at < 0.05:
		return
	dash_seen = me.dash_at
	if rng.randf() > tech:
		return
	foes = world.enemies_of(me.team, me.pos, 14.0)
	if mode != "fight" or foes.is_empty():
		return
	var land := me.pos + me.dash_dir * me.dash_left
	var kill := 0.0
	for slot: int in [3, 0]:
		if not me.ready(slot, world.t):
			continue
		var a := me.ability(slot)
		var r: float = a.radius * 0.75 if a.kind == "nova" else (a.range * 0.85 if a.kind == "cone" or a.has("from_dash") else 0.0)
		for f in foes:
			if f.pos.distance_to(land) < r:
				kill = maxf(kill, _kill_chance(f))
				if slot != 3 or kill > 0.35:
					world.cmd_cast(me, slot, f.pos)
					return

## Raises a shield just before a hit lands on an ally in range, if there was time to see it coming.
func _catch_hit() -> bool:
	if me.stunned(world.t):
		return false
	for slot in 4:
		var a := me.ability(slot)
		if not a.get("catch", false) or not me.ready(slot, world.t) or not _sharp():
			continue
		for s in world.shots:
			if s.team == me.team or s.src.kind != Unit.Kind.HERO or not world.sees(me.team, s.src):
				continue
			var seen_for := world.t - s.born + (s.src.windup() if s.homing else float(s.src.ability(s.slot).cast))
			if seen_for < skill.react:
				continue
			for h in world.allies_of(me.team, me.pos, a.range):
				var v := h.pos - s.pos
				var gap := v.length() / s.speed
				var aimed: bool = s.homing == h or (s.homing == null and absf(v.dot(s.dir.orthogonal())) < s.width + h.radius and v.dot(s.dir) > 0.0)
				if aimed and gap < 0.3 and (s.homing == null or h.hp_frac() < 0.6):
					return world.cast(me, slot, h.pos, h)
	return false

# ---------------------------------------------------------------- aiming

## Where a hero will be in `delay` seconds, using what we have learned about how they dodge.
func _predict(f: Unit, delay: float) -> Vector2:
	var t := world.t
	if f.stunned(t) or f.rooted(t):
		return f.pos
	var v := f.vel
	if v.length() > f.ms_now * 1.6:
		v = v.normalized() * f.ms_now   # ignore dashes and blinks
	if f.casting() or f.windup_target != null:
		v *= 0.3
	return f.pos + v * delay * brain.lead_factor(f.id)

func _hit_chance(f: Unit, delay: float, size: float) -> float:
	var t := world.t
	var held := maxf(f.stun_until, f.root_until) - t
	if held > 0.0:
		delay = maxf(0.0, delay - held)
	if f.casting():
		delay *= 0.75
	if f.windup_target != null:
		delay = maxf(0.0, delay - 0.6 * maxf(0.0, f.windup_end - t))      # rooted by its own swing
	var wiggle := maxf(0.0, delay - 0.28) * f.ms_now * 0.85
	return clampf(size / maxf(size, wiggle + 0.25), 0.0, 1.0)

func _try_skillshot(slot: int, f: Unit, need := -1.0) -> bool:
	var a := me.ability(slot)
	var delay: float = a.get("cast", 0.0)
	var p := f.pos
	var size := 0.0
	if a.kind == "line":
		size = a.width + f.radius
		for i in 3:
			p = _predict(f, delay + maxf(0.0, me.pos.distance_to(p) - 0.5) / a.speed)
		delay += me.pos.distance_to(p) / a.speed
		if me.pos.distance_to(p) > a.range + 0.3:
			return false
		if not a.get("pierce", false) and _blocked(p, a.width, f):
			return false
	else:
		size = a.radius * 0.85 + f.radius
		delay += a.delay
		p = _predict(f, delay)
		if me.pos.distance_to(p) > a.range + a.radius * 0.5:
			return false
		p = _cluster(p, a.radius)
	var chance := _hit_chance(f, delay, size)
	if need < 0.0:
		need = 0.45 if slot != 3 else 0.55
		if me.mana < me.max_mana * 0.35:
			need += 0.12
		if _kill_chance(f) > 0.6:
			need -= 0.15
	if chance < need:
		return false
	p += Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0)) * skill.aim * minf(1.2, delay)
	if not world.cast(me, slot, p):
		return false
	if f.vel.length() > 0.5 and not f.rooted(world.t):
		shots_out.append({"f": f, "at": world.t + delay, "from": f.pos, "v": f.vel.normalized(), "len": maxf(0.3, f.ms_now * delay)})
	return true

func _cluster(p: Vector2, r: float) -> Vector2:
	# Nudge area spells to also catch a second enemy when one is close.
	for f in foes:
		var q := f.pos
		if q.distance_to(p) > 0.3 and q.distance_to(p) < r * 1.5:
			return p.lerp(q, 0.35)
	return p

func _blocked(p: Vector2, width: float, f: Unit) -> bool:
	for l: Array in [world.minions, world.monsters, world.heroes]:
		for m: Unit in l:
			if m.alive and m.team != me.team and m != f:
				if m.pos.distance_to(me.pos) > me.pos.distance_to(p) + 1.0:
					continue
				var q := Geometry2D.get_closest_point_to_segment(m.pos, me.pos, p)
				if q.distance_to(m.pos) < width + m.radius and q.distance_to(p) > 1.0:
					return true
	return false

func _check_shots_out() -> void:
	var i := shots_out.size() - 1
	while i >= 0:
		var s := shots_out[i]
		if world.t >= s.at:
			var f: Unit = s.f
			if f.alive and world.sees(me.team, f):
				brain.learn_dodge(f.id, (f.pos - s.from).dot(s.v) / s.len)
			shots_out.remove_at(i)
		i -= 1

# ---------------------------------------------------------------- reactions

func _dodge() -> bool:
	var t := world.t
	if _dodge_charge():
		return true
	if world.shots.is_empty() and world.zones.is_empty() and world.scooters.is_empty():
		return false
	if me.casting() or me.stunned(t) or me.rooted(t) or me.dash_left > 0.0:
		return false
	for sc in world.scooters:
		var v: Vector2 = me.pos - sc.pos
		var along: float = v.dot(sc.dir)
		if sc.s < 0.0 or along < -0.5 or along > 9.0 or me.key == "nunzia" or not _notices(sc.id):
			continue
		var side: Vector2 = sc.dir.orthogonal()
		var off := v.dot(side)
		var need := World.SCOOTER_R + me.radius + 0.3 - absf(off)
		if need > 0.0:
			var way := side * (1.0 if off >= 0.0 else -1.0)
			_sidestep(way * (need + 0.4) if world.map.walkable(me.pos + way * (need + 0.3)) else -way * (absf(off) * 2.0 + need + 0.4), 0.25)
			return true
	for s in world.shots:
		if s.team == me.team or s.homing != null or t - s.born < skill.react:
			continue
		var v := me.pos - s.pos
		var along := v.dot(s.dir)
		if along < -0.3 or along > s.left + 0.5 or along > 14.0 or s.hit.has(me.id):
			continue
		var side := s.dir.orthogonal()
		var off := v.dot(side)
		var need := s.width + me.radius + 0.2 - absf(off)
		if need <= 0.0 or not _notices(s.id):
			continue
		if not s.pierce and _covered_by_minion(s):
			continue
		var time := along / s.speed
		var sgn := 1.0 if off >= 0.0 else -1.0
		var dir := side * sgn
		if not world.map.walkable(me.pos + dir * (need + 0.3)):
			dir = -dir
			need = s.width + me.radius + 0.2 + absf(off)
		if _swing_first(need, time, s.damage):
			continue
		if need / me.ms_now <= time + 0.06:
			_sidestep(dir * (need + 0.4), need / me.ms_now)
			return true
		if s.damage > me.hp * 0.2 or s.src.ability(s.slot).has("stun"):
			if _dash_toward(me.pos + dir * 4.0):
				return true
	for z in world.zones:
		if z.team == me.team or t - z.born < skill.react:
			continue
		var d := me.pos.distance_to(z.pos)
		var need := z.radius + me.radius + 0.2 - d
		if need <= 0.0 or not _notices(z.id):
			continue
		var out := (me.pos - z.pos) / d if d > 0.1 else -me.facing
		if not world.map.walkable(me.pos + out * need):
			out = (out + _home_dir()).normalized()
		var time := z.at - t
		if not z.burst and mode == "fight" and margin > 0.3:
			continue
		if z.burst and _swing_first(need, time, world._ability_power(z.src, z.slot, "dmg") if z.src.ability(z.slot).has("dmg") else 0.0):
			continue
		if not z.burst or need / me.ms_now <= time + 0.1:
			_sidestep(out * (need + 0.3), minf(0.5, need / me.ms_now))
			return true
		if z.src.ability(z.slot).has("stun") or z.src.ability(z.slot).has("root") or z.slot == 3:
			if _dash_toward(me.pos + out * 5.0):
				return true
	return false

## A wind-up is only broken off for something that hurts more than the attack would.
func _swing_first(need: float, time: float, cost: float) -> bool:
	if me.windup_target == null:
		return false
	var left := me.windup_end - world.t
	return left + need / me.ms_now < time or left < 0.08 or cost < me.ad * 1.2

## Charges are announced by a wind-up. Whoever stands in the way has that long to leave it.
func _dodge_charge() -> bool:
	var t := world.t
	if me.casting() or me.stunned(t) or me.rooted(t) or me.dash_left > 0.0:
		return false
	for f in foes:
		var slot := f.cast_slot if f.casting() else (f.dash_slot if f.dash_left > 0.0 else -1)
		if slot < 0 or not f.alive:
			continue
		var a := f.ability(slot)
		if a.kind != "dash" or not a.has("stun") or not world.sees(me.team, f):
			continue
		var wait := maxf(0.0, f.cast_end - t) if f.casting() else 0.0
		var known: float = a.cast - wait if f.casting() else a.cast + t - f.dash_at
		if known < skill.react or not _notices(int(f.cast_end * 30.0) + f.id):
			continue
		var dir := f.dash_dir if f.dash_left > 0.0 else (f.cast_aim - f.pos).normalized()
		var v := me.pos - f.pos
		var along := v.dot(dir)
		var off := v.dot(dir.orthogonal())
		var need: float = a.width + me.radius + 0.2 - absf(off)
		if need <= 0.0 or along < -0.2 or along > a.range + 0.8:
			continue
		var out := dir.orthogonal() * (1.0 if off >= 0.0 else -1.0)
		if not world.map.walkable(me.pos + out * (need + 0.3)):
			continue
		var time: float = wait + along / a.speed
		if _swing_first(need, time, 9999.0):
			continue
		if need / me.ms_now <= time + 0.06:
			_sidestep(out * (need + 0.3), need / me.ms_now)
			return true
		if _dash_toward(me.pos + out * 4.0):
			return true
	return false

## A given projectile is either noticed or not; the roll stays fixed for its lifetime.
func _notices(id: int) -> bool:
	return fposmod(sin(float(id * 131 + me.id * 977)) * 43758.5453, 1.0) < skill.dodge

func _covered_by_minion(s: Shot) -> bool:
	for m in world.minions:
		if m.alive and m.team == me.team:
			var v := m.pos - s.pos
			var along := v.dot(s.dir)
			if along > 0.0 and along < (me.pos - s.pos).dot(s.dir) - 0.5 and absf(v.dot(s.dir.orthogonal())) < s.width + m.radius - 0.1:
				return true
	return false

func _sidestep(offset: Vector2, dur: float) -> void:
	world.cmd_move(me, me.pos + offset)
	move_goal = Vector2(-99, -99)
	dodge_until = world.t + clampf(dur, 0.08, 0.6)

func _dash_toward(p: Vector2) -> bool:
	for slot in 4:
		if me.ranks[slot] > 0 and me.ability(slot).kind == "dash" and me.ready(slot, world.t):
			return world.cast(me, slot, p)
	return false

## Heals and shields go out no matter which mode we are in.
func _support_allies() -> void:
	var t := world.t
	for slot in 4:
		if me.ranks[slot] == 0 or not me.ready(slot, t):
			continue
		var a := me.ability(slot)
		if a.kind != "ally":
			continue
		var best: Unit = null
		var bs := 0.0
		for h in friends:
			if h.pos.distance_to(me.pos) > a.range or (a.has("carry") and (h == me or h.hp_frac() > 0.5 or me.hp_frac() < 0.25)):
				continue
			var hot := t - h.last_hurt < 1.0 and h.last_combat > t - 1.5
			var s := 0.0
			if a.has("heal"):
				s = (0.75 - h.hp_frac()) * (1.6 if hot else 0.8)
				if me.mana < me.max_mana * 0.4 and h.hp_frac() > 0.45:
					s -= 0.3
			elif hot:
				s = 0.35 + (1.0 - h.hp_frac()) * 0.6
			if h.role == "carry":
				s *= 1.25
			if s > bs:
				bs = s
				best = h
		if best and bs > 0.18:
			world.cast(me, slot, best.pos, best)
			return

# ---------------------------------------------------------------- retreating and going home

func _retreat() -> void:
	var t := world.t
	var chaser: Unit = null
	var cd := INF
	for f in foes:
		var d := f.pos.distance_to(me.pos)
		if d < cd:
			cd = d
			chaser = f
	if chaser and cd < 7.5:
		var away := (me.pos - chaser.pos).normalized()
		var run := (away * 0.6 + _home_dir()).normalized()
		for slot in 4:
			if me.ranks[slot] == 0 or not me.ready(slot, t):
				continue
			var a := me.ability(slot)
			if a.kind == "dash" and cd < 6.0:
				var p: Vector2 = me.pos + run * a.range
				if world.map.walkable(p) and world.cast(me, slot, p):
					return
			elif a.kind == "buff" and (a.has("haste") or a.has("shield")):
				world.cast(me, slot, me.pos)
			elif a.kind in ["line", "blast"] and slot != 3 and cd > 2.5 and (a.has("slow") or a.has("stun") or a.has("root")):
				if _try_skillshot(slot, chaser, 0.5):
					return
			elif a.get("drop", false) and me.hp_frac() < 0.35 and cd > 2.0:              # over the rooftops and gone
				if world.cast(me, slot, me.pos + run * a.range):
					return
			elif a.kind == "zone" and a.range > 0.0 and a.has("root") and cd > 1.5:      # stops whoever follows
				if world.cast(me, slot, _predict(chaser, a.cast + 0.2)):
					return
			elif a.kind == "nova" and cd < a.radius * 0.8 and (slot != 3 or me.hp_frac() < 0.35):
				if world.cast(me, slot, chaser.pos):
					return
		if role != "alleys" and me.hp_frac() < 0.4 and me.ready(5, t):
			world.cast(me, 5, me.pos)
		if me.hp_frac() < 0.24 and cd < 5.0 and me.ready(4, t) and me.hp_frac() > 0.02:
			if world.cast(me, 4, me.pos + run * 4.2):
				return
		# Ranged heroes can turn and shoot when the chaser cannot answer.
		if ranged() and chaser.atk_range < 3.0 and cd > chaser.atk_range + 2.2 and t >= me.atk_ready and cd < world.attack_reach(me, chaser) and me.hp_frac() > 0.3:
			world.cmd_attack(me, chaser)
			return
	_go(_way_out(chaser, cd), true)

## Good players do not run home in a straight line: they put a corner between themselves and whoever is after them.
func _way_out(chaser: Unit, cd: float) -> Vector2:
	var home := _safe_spot()
	if chaser == null or cd > 9.0 or tech < 0.7 or not int(brain.w.get("bold", 3)) & 2 or me.pos.distance_to(home) < 9.0:
		bolt = Vector2.INF
		return home
	if world.t < bolt_at:
		return bolt if bolt != Vector2.INF and me.pos.distance_to(bolt) > 1.5 else home
	bolt_at = world.t + 1.5
	bolt = Vector2.INF
	var ahead := _home_dir()
	var base := me.pos.distance_to(home)
	var best := 2.5
	for i in 7:
		var p := me.pos + ahead.rotated((i - 3) * 0.32) * (6.0 + 2.5 * rng.randf())
		if not world.map.walkable(p) or not world.map.clear_line(me.pos, p) or world.map.wet_way(me.pos, p) > 0.3 or _enemy_tower_at(p, 1.0):
			continue
		if world.map.clear_line(chaser.pos + (chaser.vel if chaser.vel.length() < 8.0 else Vector2.ZERO), p):
			continue                                   # no corner there: straight home is faster
		var s := base - p.distance_to(home)
		if s > best:
			best = s
			bolt = p
	return bolt if bolt != Vector2.INF else home

func _safe_spot() -> Vector2:
	# Closest friendly tower that is behind us, otherwise home.
	var home: Vector2 = world.map.fountain[me.team]
	var my_home := me.pos.distance_to(home)
	var best := home
	var bd := INF
	for s in world.structures:
		if s.alive and s.team == me.team and s.kind == Unit.Kind.TOWER and s.pos.distance_to(home) < my_home + 2.0:
			var d := s.pos.distance_to(me.pos)
			if d < bd:
				bd = d
				best = s.pos + (home - s.pos).normalized() * 3.0
	if bd < 4.0 and (me.hp_frac() < 0.3 or margin < -0.5):
		return home
	return best

func _recall() -> void:
	if me.recall_end > 0.0:
		return
	var home: Vector2 = world.map.fountain[me.team]
	if me.pos.distance_to(home) < 26.0:
		_go(home, true)
		return
	var risk := brain.threat(me.pos, 3.0)
	if risk < 0.75 and foes.is_empty() and world.t - me.last_hurt > 2.0:
		world.cmd_recall(me)
	elif _own_tower_near(me.pos, 4.0) and foes.is_empty():
		world.cmd_recall(me)
	else:
		_go(_safe_spot(), true)

# ---------------------------------------------------------------- jobs

func _go(p: Vector2, avoid := true) -> void:
	# Avoid re-pathing every think when the goal barely moved.
	if me.order == Unit.Order.MOVE and p.distance_to(move_goal) < 0.7 and world.t - move_at < 1.5:
		return
	if me.pos.distance_to(p) < 0.35:
		return
	var x := world.taxi_for(me, p) if me.boat < 0 else -1      # a boat is quicker?
	if x >= 0:
		if me.hail != x:
			world.cmd_board(me, x)
		return
	move_goal = p
	move_at = world.t
	world.cmd_move(me, p, avoid)

func _do_job() -> void:
	match job.type:
		"lane": _lane(job.lane, job.get("push", false), job.get("group", false))
		"alleys": _alleys()
		"boss": _boss()
		"rally":
			if me.pos.distance_to(job.pos) > 4.0:
				_go(job.pos)
			else:
				_clear_nearby()

func _lane(lane: int, push: bool, group: bool) -> void:
	var info := brain.lane_info[lane]
	var stand := _stand_point(lane, info, group)
	if me.pos.distance_to(stand) > 16.0:
		_go(stand)
		return
	if _farm(lane, push or group):
		return
	if _hit_structure(lane):
		return
	if _harass():
		return
	if me.pos.distance_to(stand) > 0.9:
		_go(stand)

func _stand_point(lane: int, info: Dictionary, group: bool) -> Vector2:
	var back := 3.7 if ranged() else 1.5
	if style == "healer" or role == "support" and ranged():
		back = 5.4
	if group and style == "tank":
		back = 1.2
	var r: float = info.contact - back
	# Never stand inside an enemy tower's range without cover.
	var et := world.next_structure(1 - me.team, lane)
	if et.kind == Unit.Kind.TOWER and not _tower_covered(et):
		r = minf(r, info.foe_tower - World.TOWER_RANGE - 1.5)
	# Unseen enemies pull us back toward our tower.
	var p := brain.rel_point(lane, r)
	var risk := brain.threat(p, 2.5)
	var help := world.allies_of(me.team, p, 12.0).size()
	if me.pos.distance_to(p) > 12.0:
		help += 1
	var over := risk - help * 0.95
	if over > 0.0 and r > info.my_tower + 3.0:
		r = lerpf(r, info.my_tower + 2.0, clampf(over * brain.w.threat_care * (1.4 - 0.5 * me.hp_frac()), 0.0, 1.0))
	r = maxf(r, minf(info.my_tower - 2.0, 14.0))
	var q := brain.rel_point(lane, r)
	var side := (brain.rel_point(lane, r + 1.0) - q).orthogonal()
	# Spread out so one area spell cannot hit the whole group.
	return world.map.clamp_walk(q + side * (float(me.id % 5) - 2.0) * (1.1 if group else 0.6))

func _my_hit(m: Unit) -> float:
	var d := me.ad
	if me.spellblade:
		d += Heroes.duly_noted(me.level, me.ap)
	for e in me.effects:
		if e.kind == Unit.Fx.EMPOWER:
			d += e.amount
	return d * 100.0 / (100.0 + maxf(0.0, m.armor * (1.0 - me.apen)))

func _farm(lane: int, push: bool) -> bool:
	var t := world.t
	var near: Array[Unit] = []
	for m: Unit in world.lane_minions[lane][1 - me.team]:
		if m.alive and world.sees(me.team, m) and m.pos.distance_to(me.pos) < me.atk_range + 6.0:
			near.append(m)
	if near.is_empty():
		return false
	var carry_here := false
	if role == "support" and brain.laning():
		for h in friends:
			if h.role == "carry" and h.pos.distance_to(me.pos) < 13.0:
				carry_here = true
	var windup := me.windup()
	var best: Unit = null
	var bv := -INF
	var soon: Unit = null
	for m in near:
		var d := m.pos.distance_to(me.pos)
		var walk := maxf(0.0, d - world.attack_reach(me, m)) / me.ms_now
		var eta := walk + windup + maxf(0.0, me.atk_ready - t) + (d / 22.0 if ranged() else 0.0)
		var hp_then := m.hp - m.dmg_rate * eta
		# Imperfect players misjudge damage; the error is fixed per minion.
		var slip: float = 1.0 + (1.0 - skill.farm) * 0.9 * sin(float(m.id * 37 + me.id))
		var hit: float = _my_hit(m) * slip
		if walk > 1.8 or (_enemy_tower_at(m.pos, 0.3) and not _tower_covered(_enemy_tower_at(m.pos, 0.3))):
			continue
		if hp_then <= hit and hp_then > -hit * 0.35 and not carry_here:
			var v := m.bounty - walk * 14.0
			if v > bv:
				bv = v
				best = m
		elif m.hp - m.dmg_rate * (eta + 1.0 / me.aspd_now + 0.25) <= hit and (soon == null or m.hp < soon.hp):
			soon = m   # will be ready to finish before another swing could recover
	if best:
		why = "last hit"
		world.cmd_attack(me, best)
		return true
	if not carry_here and me.mana > me.max_mana * 0.5 and _ability_last_hit(near):
		return true
	if carry_here:
		return false
	# Never waste the weapon on filler when a last hit is about to come up. Sloppy players do.
	if soon and skill.farm > 0.6 and (brain.laning() or near.size() < 5):
		# Hold position just inside range and wait for the last hit.
		if me.pos.distance_to(soon.pos) > world.attack_reach(me, soon) - 0.2:
			_go(soon.pos + (me.pos - soon.pos).normalized() * (me.atk_range - 0.2))
			return true
		if me.mana > me.max_mana * 0.6 and near.size() >= 4 and push and _wave_clear(near):
			return true
		return true
	var info := brain.lane_info[lane]
	var foe_laner := false
	for f in foes:
		if f.pos.distance_to(me.pos) < 13.0:
			foe_laner = true
	# Push when nobody contests, when told to, or when the enemy wave is about to outnumber ours.
	var shove: bool = push or not foe_laner or info.foes > info.mine + 2 or not brain.laning()
	if shove:
		if _wave_clear(near):
			return true
		if _harass():
			return true
		var pick: Unit = null
		var ps := INF
		for m in near:
			if _enemy_tower_at(m.pos, 0.3) and not _tower_covered(_enemy_tower_at(m.pos, 0.3)):
				continue
			var s := m.hp + maxf(0.0, m.pos.distance_to(me.pos) - me.atk_range) * 120.0
			if m == me.target:
				s -= 60.0
			if s < ps:
				ps = s
				pick = m
		if pick:
			if t >= me.atk_ready - 0.05:
				why = "shove"
				world.cmd_attack(me, pick)
			elif ranged() and not foes.is_empty():
				_go(_stand_point(lane, info, false))
			return true
	return false

## Finish a minion with an ability when the weapon is on cooldown or it is out of reach.
func _ability_last_hit(near: Array[Unit]) -> bool:
	if me.atk_ready - world.t < 0.35 or skill.farm < 0.6:
		return false
	for slot: int in [0, 1]:
		if not me.ready(slot, world.t):
			continue
		var a := me.ability(slot)
		if a.kind != "line" or a.get("count", 1) > 1:
			continue
		for m in near:
			var d := m.pos.distance_to(me.pos)
			var eta: float = a.cast + d / a.speed
			var hp_then := m.hp - m.dmg_rate * eta
			if d < a.range and hp_then > 10.0 and hp_then < me.ability_damage(slot) * 0.7 and not _blocked(m.pos, a.width, m):
				return world.cast(me, slot, m.pos)
	return false

## Area abilities on grouped minions when we can afford the mana.
func _wave_clear(near: Array[Unit]) -> bool:
	var saving := 0.55 if brain.laning() else 0.35
	if me.mana < me.max_mana * saving or near.size() < 3:
		return false
	for slot: int in [0, 1, 2]:
		if not me.ready(slot, world.t):
			continue
		var a := me.ability(slot)
		if not a.has("dmg"):
			continue
		match a.kind:
			"nova":
				var n := 0
				for m in near:
					if m.pos.distance_to(me.pos) < a.radius:
						n += 1
				if n >= 3:
					return world.cast(me, slot, me.pos)
			"cone", "line", "blast":
				if a.kind == "line" and not a.get("pierce", false):
					continue
				var best := 0
				var aim := Vector2.ZERO
				for m in near:
					if m.pos.distance_to(me.pos) > a.range:
						continue
					var n := 0
					for o in near:
						if a.kind == "blast":
							n += 1 if o.pos.distance_to(m.pos) < a.radius else 0
						elif a.kind == "line":
							var end: Vector2 = me.pos + (m.pos - me.pos).normalized() * float(a.range)
							n += 1 if o.pos.distance_to(Geometry2D.get_closest_point_to_segment(o.pos, me.pos, end)) < a.width + o.radius else 0
						else:
							n += 1 if o.pos.distance_to(me.pos) < a.range and absf((m.pos - me.pos).angle_to(o.pos - me.pos)) < deg_to_rad(a.angle * 0.5) else 0
					if n > best:
						best = n
						aim = m.pos
				if best >= 3:
					return world.cast(me, slot, aim)
	return false

## Short trades in lane: poke when it is cheap, step back otherwise.
func _harass() -> bool:
	if foes.is_empty() or me.hp_frac() < 0.4:
		return false
	var t := world.t
	var f := _pick_target()
	if f == null or _enemy_tower_at(f.pos, 1.0) or _enemy_tower_at(me.pos, 0.5):
		return false
	if margin < brain.w.harass_need - 0.25:
		return false
	var d := f.pos.distance_to(me.pos)
	if me.mana > me.max_mana * 0.5:
		for slot: int in [0, 1]:
			if me.ready(slot, t) and me.ability(slot).kind in ["line", "blast"] and _try_skillshot(slot, f, 0.55):
				return true
	if d <= world.attack_reach(me, f) and t >= me.atk_ready:
		var heat := 0
		for m: Unit in world.lane_minions[maxi(0, _lane_here())][1 - me.team]:
			if m.alive and m.pos.distance_to(me.pos) < 6.0:
				heat += 1
		if heat <= 3 or margin > 0.35:
			why = "trade"
			world.cmd_attack(me, f)
			return true
	return false

func _lane_here() -> int:
	return job.lane if job.type == "lane" else 1

func _hit_structure(lane: int) -> bool:
	var s := world.next_structure(1 - me.team, lane)
	if world.protected(s) or s.pos.distance_to(me.pos) > 14.0:
		return false
	if s.kind == Unit.Kind.TOWER and not _tower_covered(s):
		return false
	if s.target == me:
		return false
	var others := foes.size()
	if others > friends.size() and margin < 0.0:
		return false
	for slot in 3:
		var a := me.ability(slot)
		if me.ranks[slot] > 0 and a.has("aspd") and me.ready(slot, world.t) and s.pos.distance_to(me.pos) < me.atk_range + 1.0:
			world.cast(me, slot, me.pos)
	if world.t >= me.atk_ready - 0.05 or s.pos.distance_to(me.pos) > world.attack_reach(me, s):
		world.cmd_attack(me, s)
	return true

func _clear_nearby() -> void:
	for l in 3:
		if world.map.lane_dist(l, me.pos) < 8.0:
			if _farm(l, true) or _hit_structure(l):
				return

# ---------------------------------------------------------------- alleys, bosses, ganks, coffee bars

func pick_camp() -> int:
	var best := -1
	var bs := -INF
	for i in 12:
		var c := world.camps[i]
		var wait := brain.camp_eta[i] - world.t
		var d := me.pos.distance_to(c.pos)
		var travel := d / me.ms_now
		if wait > travel + 3.0:
			continue
		var s := 10.0 - travel - maxf(0.0, wait - travel) * 1.5
		if c.side != me.team:
			var risk := brain.threat(c.pos, 4.0)
			if risk > 0.6 or me.hp_frac() < 0.6:
				continue
			s -= 6.0
		elif brain.threat(c.pos, 2.0) > 1.5:
			s -= 8.0
		if job.get("camp", -1) == i:
			s += 3.0
		if s > bs:
			bs = s
			best = i
	return best

func _alleys() -> void:
	var i := pick_camp()
	if i < 0:
		# Nothing up: cover the nearest lane that could use a body.
		var bl := 1
		var bd := INF
		for l in 3:
			var p := brain.rel_point(l, brain.lane_info[l].contact - 8.0)
			var d := p.distance_to(me.pos)
			if d < bd:
				bd = d
				bl = l
		_lane(bl, not brain.laning(), false)
		return
	job["camp"] = i
	_attack_camp(i)

func _attack_camp(i: int) -> void:
	var c := world.camps[i]
	var m: Unit = c.unit
	if m == null or not world.sees(me.team, m):
		_go(c.pos + Vector2(1.5 if me.team == 1 else -1.5, 0))
		return
	if role == "alleys":
		_slipper(m)
	var d := m.pos.distance_to(me.pos)
	var stingy := 0.25 if i < 12 else 0.4
	if d < 6.0 and me.mana > me.max_mana * stingy:
		for slot: int in [0, 1, 2]:
			if not me.ready(slot, world.t):
				continue
			var a := me.ability(slot)
			if a.kind == "dash" and i >= 12:
				continue
			var fits: bool = (a.kind == "nova" and d < a.radius) or (a.kind == "cone" and d < a.range) or a.kind in ["line", "blast"] or (a.kind == "dash" and not squishy()) or (a.kind == "buff" and d < 3.5)
			if fits and world.cast(me, slot, m.pos):
				return
	world.cmd_attack(me, m)

## The slipper: a boss is kept for the last blow, and anybody who works the alleys may try to steal it. An ordinary animal gets
## it when it is dear or hurts, but never when a boss is due and it would be missed.
func _slipper(m: Unit) -> void:
	if not me.ready(5, world.t) or m.pos.distance_to(me.pos) > Heroes.SLIPPER.range + m.radius:
		return
	var blow := Heroes.slipper(me.level)
	if m.camp >= 12:
		# Nobody hits the exact moment: the level of play decides how well the last sliver is judged.
		var judged: float = m.hp * (1.0 + skill.noise * sin(world.t * 3.0 + me.id))
		if judged <= blow:
			world.cast(me, 5, m.pos, m)
		return
	for i in [12, 13]:
		var due := brain.camp_eta[i] - world.t
		if me.level >= 6 and due < 25.0 and job.type == "boss":
			return
	if m.hp <= blow or (m.hp > blow * 1.5 and me.hp_frac() < 0.6):
		world.cast(me, 5, m.pos, m)

func _boss() -> void:
	var i: int = job.camp
	var c := world.camps[i]
	var ready := 0
	for h in world.allies_of(me.team, c.pos, 13.0):
		if h.hp_frac() > 0.35:
			ready += 1
	var fighting: bool = c.unit != null and c.unit.hp < c.unit.max_hp * 0.98
	if ready >= int(job.need) or (fighting and ready >= int(job.need) - 1):
		if me.hp_frac() < 0.3 and c.unit != null and c.unit.target == me:
			_go(me.pos + (me.pos - c.pos).normalized() * 5.0)
			return
		_attack_camp(i)
	else:
		var p := world.map.gather(c.pos, me.team)
		if me.pos.distance_to(p) > 3.0:
			_go(p)

## Look for a lane where an enemy is out of position and arriving would win the fight.
func _consider_gank() -> void:
	if not gank.is_empty():
		var f: Unit = gank.target
		var ok: bool = f.alive and brain.unseen_for(f) < 4.0 and world.t < gank.until and me.hp_frac() > 0.4
		if ok and brain._enemy_tower_guard(f):
			ok = false
		if ok:
			return
		gank = {}
	if me.hp_frac() < 0.55 or me.level < (3 if role == "alleys" else 5) or role == "carry":
		return
	if job.type == "boss" or job.get("group", false):
		return
	if role in ["steps"] and brain.laning():
		return
	if job.type == "lane" and brain.lane_info[job.lane].foes >= 3:
		return   # do not abandon a wave to wander
	var best := {}
	var bs := -INF
	for f in world.heroes:
		if f.team == me.team or not f.alive or not world.sees(me.team, f):
			continue
		var d := f.pos.distance_to(me.pos)
		if d < 10.0 or d > (55.0 if role == "alleys" else 38.0) or brain._enemy_tower_guard(f):
			continue
		var travel := d / me.ms_now
		var depth := f.pos.x if f.team == 1 else GameMap.W - f.pos.x
		var over := clampf((110.0 - depth) / 60.0, 0.0, 1.0)   # how far they are from home
		var mine := world.allies_of(me.team, f.pos, 12.0)
		if not mine.has(me):
			mine.append(me)
		var theirs := world.enemies_of(me.team, f.pos, 12.0)
		var odds: float = Fight.estimate(world, brain, mine, theirs, f.pos).margin
		var cc := Fight.control(brain, me)
		var s: float = 0.30 + odds * 0.28 + over * 0.22 + (1.0 - f.hp_frac()) * 0.25 + minf(cc, 1.5) * 0.05 - travel * 0.016 - skill.gank
		if s > bs:
			bs = s
			best = {"target": f, "score": s, "until": world.t + travel + 7.0}
	if bs > brain.w.gank_need:
		gank = best
		gank.score = minf(0.68, bs + 0.05)
		var l := _closest_lane(best.target.pos)
		brain.say(me, "Coming to %s." % world.map.lane_names[l], 40.0)

func _closest_lane(p: Vector2) -> int:
	var bl := 0
	for l in 3:
		if world.map.lane_dist(l, p) < world.map.lane_dist(bl, p):
			bl = l
	return bl

func _do_gank() -> void:
	if gank.is_empty():
		_do_job()
		return
	var f: Unit = gank.target
	var p := brain.last_pos(f)
	# Approach from behind them so the way home is cut off.
	var home: Vector2 = world.map.fountain[f.team]
	var cut := p + (home - p).normalized() * 4.0
	if _enemy_tower_at(cut, 0.5) or me.pos.distance_to(p) < 9.0:
		cut = p
	_go(cut)

## One of our bars with a cup ready, when we could use it and the way there is quiet.
func _coffee_near() -> int:
	if me.hp_frac() > 0.72 and me.mana > me.max_mana * 0.35 or world.t < me.coffee_at or _emergency():
		return -1
	var best := -1
	var bd := 13.0 if foes.is_empty() else 5.0
	for i in world.cafes.size():
		var l := world.cafes[i]
		var d := me.pos.distance_to(l.pos)
		if l.team == me.team and l.cups > 0 and d < bd and brain.threat(l.pos, 2.0) < friends.size() + 0.4:
			bd = d
			best = i
	return best

## How much fetching the nearest basket is worth now; 0 for not at all.
func _basket_worth() -> float:
	var b := world.baskets
	if b.pair < 0 or not foes.is_empty() or _emergency() or job.type == "boss" or job.get("group", false):
		return 0.0
	var worth := 0.0
	for side in 2:
		var p := world.basket_spot(b.pair, side)
		var d := me.pos.distance_to(p)
		if not b.left[side] or d > (22.0 if role in ["support", "alleys"] else 14.0) or world.t + d / maxf(1.0, me.ms_now) > b.until or brain.threat(p, 2.0) > friends.size() + 0.3:
			continue
		var w := 0.53 + 0.22 * (1.0 - me.hp_frac()) - 0.008 * d
		for o in brain.bots:                       # one is enough
			if o != self and o.mode == "basket" and o.larder == p and o.me.pos.distance_to(p) < d:
				w = 0.0
		if w > worth:
			worth = w
			larder = p
	return worth

## How much picking up the nearest dropped ingredient is worth now; 0 for not at all. Only what lies close enough to be seen.
func _food_worth() -> float:
	if world.food.is_empty() or me.bag.size() >= World.BAG or not foes.is_empty() or me.hp_frac() < 0.35 or _emergency():
		return 0.0
	var best := 9.0
	for f in world.food:
		var d := me.pos.distance_to(f.pos)
		if d < best and brain.threat(f.pos, 2.0) <= friends.size() + 0.3:
			best = d
			crumbs = f.pos
	return 0.60 - 0.012 * best if best < 9.0 else 0.0

## How much walking to the man with the coat is worth now; 0 for not at all. Whether it is a brick, nobody can tell.
func _coat_worth() -> float:
	if world.coat.spot < 0 or not foes.is_empty() or me.hp_frac() < 0.45 or _emergency() or job.type == "boss" or job.get("group", false):
		return 0.0
	var id: String = world.coat.item
	if not Items.wants(me, id, _build()) or me.gold < world.coat_price(me) or me.items.size() - Items.uses(id, me.items).size() >= 6:
		return 0.0
	var p := world.coat_pos()
	var d := me.pos.distance_to(p)
	if d > (56.0 if role in ["support", "alleys"] else 46.0) or world.t + d * 1.15 / maxf(1.0, me.ms_now) > world.coat.until or brain.threat(p, 3.0) > friends.size() + 0.8:
		return 0.0
	return 0.63 - 0.002 * d

func _do_coat() -> void:
	if world.coat.spot < 0:
		_do_job()
	elif not world.coat_buy(me):
		_go(world.coat_pos())

## A brick is for the first rival hero who comes close enough to hit.
func _throw_brick() -> bool:
	var at: Unit = null
	var near := 7.0
	for f in foes:
		var d := f.pos.distance_to(me.pos)
		if d < near and not f.stunned(world.t):
			near = d
			at = f
	if at == null or rng.randf() > 0.25:
		return false
	var off: Vector2 = Vector2.from_angle(rng.randf() * TAU) * skill.aim * rng.randf()
	return world.throw_brick(me, at.pos + at.vel * (near / float(Heroes.BRICK.speed)) + off)

## How much going to the lottery table is worth now; 0 for not at all.
func _lotto_worth() -> float:
	var l := world.lotto
	if l.lane < 0 or me.hp_frac() < 0.45 or _emergency() or job.type == "boss" or job.get("group", false):
		return 0.0
	var p: Vector2 = world.map.lotto_spots[l.lane]
	var d := me.pos.distance_to(p)
	var reach := 46.0 if role in ["support", "alleys"] else (38.0 if job.type == "lane" and job.lane == l.lane else 24.0)
	var walk := d / maxf(1.0, me.ms_now)
	if d > reach or not l.open and world.t + walk < l.at - 1.5 or l.open and world.t + walk > l.at + World.LOTTO_STAYS:
		return 0.0
	if brain.threat(p, 3.0) > friends.size() + 1.8:      # too many of them there already
		return 0.0
	var worth := 0.64 + (0.05 if l.n == 46 or l.n == 90 else 0.0) - d * 0.003
	if l.n == 52 and me.hp_frac() < 0.75:
		worth += 0.05
	if l.open and l.by == me.team and d < World.LOTTO_R:      # nearly there: hold on
		worth += 0.12
	for b in brain.bots:                       # one or two are enough
		if b != self and b.mode == "lotto" and b.me.pos.distance_to(p) < d:
			worth -= 0.06
	return worth

## How much taking this pizza to the boat is worth now; 0 for not at all.
func _order_worth() -> float:
	if world.order.spot < 0 or not me.pizza or me.hp_frac() < 0.5 or _emergency() or job.type == "boss" or job.get("group", false):
		return 0.0
	var p: Vector2 = world.map.order_spots[world.order.spot]
	var d := me.pos.distance_to(p)
	if world.t + d * 1.15 / maxf(1.0, me.ms_now) > world.order.until or brain.threat(p, 3.0) > friends.size() + 1.6:
		return 0.0
	var worth := 0.64 - d * 0.001
	for b in brain.bots:                       # let the nearest one run
		if b != self and b.me.alive and b.me.pizza and b.mode == "order" and b.me.pos.distance_to(p) < d:
			worth -= 0.12
	return worth

func _do_lotto() -> void:
	if world.lotto.lane < 0:
		_do_job()
		return
	var p: Vector2 = world.map.lotto_spots[world.lotto.lane]
	if me.pos.distance_to(p) > 1.4:
		_go(p)

func _cafe_to_light() -> int:
	var t := world.t
	if not foes.is_empty() or me.hp_frac() < 0.45 or t < 40.0:
		return -1
	var reach := 9.0
	if role == "support":
		reach = 16.0
	elif role == "alleys":
		reach = 12.0
	if job.type == "boss" or job.get("group", false):
		reach = 5.0
	var best := -1
	var bd := reach
	for i in world.cafes.size():
		var l := world.cafes[i]
		if l.team == me.team and l.until - t > World.CAFE_BURN * 0.35:
			continue
		var d := me.pos.distance_to(l.pos)
		if d < bd and brain.threat(l.pos, 2.0) < friends.size() + 0.2:
			bd = d
			best = i
	return best

func _do_cafe() -> void:
	var i := _cafe_to_light()
	if i < 0:
		_do_job()
		return
	if me.pos.distance_to(world.cafes[i].pos) > 2.0:
		_go(world.cafes[i].pos)

# ---------------------------------------------------------------- growth

func _level_up() -> void:
	while me.picks > 0 and world.top(me, Toppings.best(me)):
		pass
	while me.points > 0:
		var pick := -1
		if me.can_rank(3):
			pick = 3
		else:
			var order: Array = SKILL_ORDER[me.key]
			for s: int in order:
				if me.ranks[s] == 0 and me.can_rank(s):
					pick = s
					break
			if pick < 0:
				for s: int in order:
					if me.can_rank(s):
						pick = s
						break
		if pick < 0 or not world.rank_up(me, pick):
			return

func _build() -> Array:
	var build: Array = Items.build_of(me).duplicate()
	# Compare how much physical and magic damage the enemy team is really dealing.
	var phys := 1.0
	var magic := 1.0
	var tanky := 0.0
	for h in world.heroes:
		if h.team != me.team:
			var share := 300.0 + h.dmg_heroes
			if Heroes.DB[h.key].style in ["mage", "healer"] or h.key == "ciuccio":
				magic += share
			else:
				phys += share
			tanky += h.armor
	if magic > phys * 1.15:
		var a := build.find("sea_urchin")
		var m := build.find("laundry_cape")
		if a >= 0 and m > a:
			build[a] = "laundry_cape"
			build[m] = "sea_urchin"
		var b := build.find("boots_guard")
		if b >= 0:
			build[b] = "boots_ward"
	# Someone over there heals a lot: something against it, third in line
	if world.heroes.any(func(h: Unit) -> bool: return h.team != me.team and (Heroes.DB[h.key].style == "healer" or h.lifesteal > 0.2)):
		if style in ["marksman", "assassin", "fighter"] and me.role != "carry" or me.key == "gaetano":
			build.insert(5, "garlic")
		elif style == "mage":
			build.insert(5, "burnt_moka")
	if style in ["assassin", "fighter"]:
		build.insert(6, "second_slice")
	if me.key == "pulcinella" or me.key == "rosaria":
		build.insert(5, "drum")
	if tanky / 5.0 > 75.0 and style in ["marksman", "assassin"]:
		build.erase("pizza_wheel")
		build.insert(4, "pizza_wheel")
	return build

func _next_item() -> String:
	return Items.next_of(me, _build())

func _shop() -> void:
	if not world.can_shop(me):
		return
	for guard in 8:
		var want := _next_item()
		if want == "" or not Items.get_to(world, me, want):
			return
