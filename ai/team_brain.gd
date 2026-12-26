class_name TeamBrain extends RefCounted
## Team-level intelligence. Remembers what the team has seen, guesses where missing enemies
## are, tracks enemy cooldowns, and hands every bot a job once per second.
## It only ever reads enemies that are visible, plus what a player could see on a scoreboard.

const DEFAULTS := {
	"aggression": 0.0,      # bias toward taking fights
	"retreat_hp": 0.34,     # health fraction where bots start backing off
	"gank_need": 0.46,      # score a gank must reach
	"boss_need": 0.50,      # score a neutral objective must reach
	"siege_bias": 0.0,      # extra eagerness to group and push towers
	"harass_need": 0.10,    # fight margin wanted before trading in lane
	"recall_gold": 1150.0,  # gold in pocket that makes a trip home worthwhile
	"threat_care": 0.55,    # how much unseen enemies limit forward positioning
	"dive_care": 0.55,      # reluctance to fight under enemy towers
	"group_time": 780.0,    # when laning gives way to grouping
}

var world: World
var team := 0
var w: Dictionary = {}
var bots: Array[Bot] = []
var seen: Dictionary = {}          # enemy id -> {pos, t, hp}
var enemy_cds: Dictionary = {}     # enemy id -> [ready times by slot]
var habits: Dictionary = {}        # enemy id -> {k, n}: how targets move once a skillshot is coming
var lane_info: Array[Dictionary] = [{}, {}, {}]
var camp_eta: Array[float] = []
var plan := {"type": "lanes", "score": 0.0, "since": 0.0, "key": "lanes"}
var doubt: Dictionary = {}       # misjudgement per option; weaker teams misread the map more
var doubt_at := 0.0
var doubt_size := 0.02
var rally := {"pos": Vector2.ZERO, "until": -1.0}
var said: Dictionary = {}
var order: Dictionary = {}         # what the player asked for: {"type", "until", ...}, see ask()
var replies: Array[Dictionary] = []
var missing_since: Dictionary = {}

func _init(world_: World, team_: int, weights: Dictionary = {}) -> void:
	world = world_
	team = team_
	w = DEFAULTS.duplicate()
	w.merge(weights, true)
	for c in world.camps:
		camp_eta.append(c.at)
	for l in 3:
		lane_info[l] = {"contact": world.map.lane_len[l] * 0.5, "mine": 0, "foes": 0, "my_front": 0.0, "foe_front": world.map.lane_len[l]}
	_observe()

func dispose() -> void:
	for b in bots:
		b.dispose()
	bots.clear()
	world = null

func add_bot(u: Unit, difficulty: String) -> Bot:
	var b := Bot.new(self, u, difficulty)
	bots.append(b)
	var sum := 0.0
	for x in bots:
		sum += x.skill.noise
	doubt_size = 0.9 * sum / bots.size()
	return b

func say(u: Unit, text: String, gap := 25.0) -> void:
	var k := "%d:%s" % [u.id if u else 0, text]
	if world.t - float(said.get(k, -999.0)) < gap:
		return
	said[k] = world.t
	world.emit({"t": "say", "team": team, "u": u, "text": text})

# ---------------------------------------------------------------- knowledge

func note_cast(u: Unit, slot: int) -> void:
	if not enemy_cds.has(u.id):
		enemy_cds[u.id] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	enemy_cds[u.id][slot] = world.t + u.cd_max[slot]

func ability_up(u: Unit, slot: int) -> bool:
	if u.team == team:
		return u.ready(slot, world.t)
	return not enemy_cds.has(u.id) or world.t >= enemy_cds[u.id][slot]

func last_hp(u: Unit) -> float:
	if seen.has(u.id):
		return minf(u.max_hp, seen[u.id].hp + u.max_hp * 0.004 * (world.t - seen[u.id].t))
	return u.max_hp

func last_pos(u: Unit) -> Vector2:
	if world.sees(team, u):
		return u.pos
	return seen[u.id].pos if seen.has(u.id) else world.map.fountain[u.team]

func unseen_for(u: Unit) -> float:
	if world.sees(team, u):
		return 0.0
	return world.t - (seen[u.id].t if seen.has(u.id) else 0.0)

## Expected number of enemy heroes who could reach p within `horizon` seconds.
func threat(p: Vector2, horizon := 3.0) -> float:
	var sum := 0.0
	for h in world.heroes:
		if h.team == team or not h.alive:
			continue
		var age := unseen_for(h)
		var d := last_pos(h).distance_to(p)
		var reach := h.ms * horizon + 6.0
		if age <= 0.0:
			sum += clampf(1.0 - (d - 7.0) / reach, 0.0, 1.0)
		else:
			var roam := h.ms * minf(age, 25.0)
			if d < roam + reach:
				# The longer they are missing, the more places they could be.
				sum += clampf((reach + 8.0) / (roam + reach), 0.12, 0.8)
	return sum

func _observe() -> void:
	var t := world.t
	for h in world.heroes:
		if h.team == team:
			continue
		if not h.alive:
			# Death timers are public, so the respawn point and time are known.
			seen[h.id] = {"pos": world.map.fountain[h.team], "t": maxf(t, h.respawn_at), "hp": h.max_hp}
		elif world.sees(team, h):
			seen[h.id] = {"pos": h.pos, "t": t, "hp": h.hp}
	for i in world.camps.size():
		var c := world.camps[i]
		for h in world.heroes:
			if h.team == team and h.alive and h.pos.distance_to(c.pos) < 9.0:
				camp_eta[i] = t if c.unit != null else c.at
				break
		if c.side == 2 and t < c.at:
			camp_eta[i] = c.at   # boss timers are announced to everyone
	for l in 3:
		var length := world.map.lane_len[l]
		var info := lane_info[l]
		var mine := 0
		var foes := 0
		var mf := 0.0
		var ff := length
		for m: Unit in world.lane_minions[l][team]:
			if m.alive:
				mine += 1
				mf = maxf(mf, rel(l, m.lane_pos))
		for m: Unit in world.lane_minions[l][1 - team]:
			if m.alive and world.sees(team, m):
				foes += 1
				ff = minf(ff, rel(l, m.lane_pos))
		info.mine = mine
		info.foes = foes
		info.my_front = mf
		info.foe_front = ff
		var mt := world.next_structure(team, l)
		var et := world.next_structure(1 - team, l)
		info.my_tower = rel(l, world.map.lane_s(l, mt.pos))
		info.foe_tower = rel(l, world.map.lane_s(l, et.pos))
		if mine > 0 and foes > 0:
			info.contact = (mf + ff) * 0.5 if ff > mf else minf(mf, (mf + ff) * 0.5)
		elif foes > 0:
			info.contact = ff
		elif mine > 0:
			info.contact = minf(mf + 1.0, info.foe_tower - 1.0)
		else:
			info.contact = clampf(length * 0.5, info.my_tower + 2.0, maxf(info.my_tower + 3.0, info.foe_tower - 12.0))

## Lane distance measured from this team's own core.
func rel(lane: int, s: float) -> float:
	return s if team == 0 else world.map.lane_len[lane] - s

func rel_point(lane: int, r: float) -> Vector2:
	return world.map.lane_point(lane, r if team == 0 else world.map.lane_len[lane] - r)

# ---------------------------------------------------------------- strategy

func think() -> void:
	if world.tick % 6 == team * 3:
		_observe()
	if world.tick % 30 == 10 + team * 5 and world.yard == null:      # nobody to give orders to in practice
		_strategize()
	for b in bots:
		b.think()
	for r in replies:
		if world.t >= r.at and r.u.alive:
			say(r.u, r.text, 0.0)
	replies = replies.filter(func(r: Dictionary) -> bool: return world.t < r.at)

func _available(b_only := false) -> Array[Unit]:
	var out: Array[Unit] = []
	for h in world.heroes:
		if h.team == team and h.alive and h.hp_frac() > 0.45 and not (b_only and h.is_player):
			out.append(h)
	return out

func _living_foes() -> Array[Unit]:
	var out: Array[Unit] = []
	for h in world.heroes:
		if h.team != team and h.alive:
			out.append(h)
	return out

func laning() -> bool:
	if world.t > w.group_time * (0.5 if world.quick else 1.0):
		return false
	return world.towers_down[0] + world.towers_down[1] < 4

## Scores every option for the whole team, then picks one and sees it through. The current plan gets a
## head start that fades, so the team changes its mind for good reasons and not for small ones.
func _strategize() -> void:
	var t := world.t
	var options := {}
	var mine := _available()
	var foes := _living_foes()
	var dead_foes := 5 - foes.size()
	var dead_mine := 0
	for h in world.heroes:
		if h.team == team and not h.alive:
			dead_mine += 1
	var edge := (dead_foes - dead_mine) * 0.13
	var overall := 1.0 if foes.is_empty() else (0.0 if mine.is_empty() else _team_odds(mine, foes))
	# --- neutral bosses
	for idx: int in [12, 13]:
		var c := world.camps[idx]
		if t < camp_eta[idx] or mine.is_empty():
			continue
		var king: bool = c.type == "mountain"
		var near := 0
		var foe_near := 0
		for u in mine:
			near += 1 if u.pos.distance_to(c.pos) < 48.0 else 0
		for h in foes:
			foe_near += 1 if last_pos(h).distance_to(c.pos) < 40.0 else 0
		var need := 4 if king else 3
		if near < need or (king and mine[0].level < 9):
			continue
		var score: float = (0.56 if king else 0.50) + 0.32 * overall + edge + (near - foe_near) * 0.06
		if score > w.boss_need:
			options["boss%d" % idx] = {"type": "boss", "camp": idx, "pos": c.pos, "score": score, "need": need}
	# --- pushing
	if (not laning() or dead_foes >= 2) and mine.size() >= 2:
		var middle := Vector2.ZERO
		for u in mine:
			middle += u.pos / mine.size()
		for l in 3:
			var target := world.next_structure(1 - team, l)
			var info := lane_info[l]
			var tier := target.tier if target.kind == Unit.Kind.TOWER else 5
			var progress: float = clampf(info.contact / maxf(1.0, info.foe_tower), 0.0, 1.0)
			var travel := middle.distance_to(rel_point(l, info.contact)) / 3.6
			var score: float = 0.42 + 0.05 * tier + 0.26 * overall + edge * 1.4 + 0.20 * progress + (1.0 - target.hp_frac()) * 0.18 - travel * 0.004 + w.siege_bias
			if t < world.mountain_until[team]:
				score += 0.18
			# Fallen enemies are only worth chasing the clock for if we can arrive before they return.
			if dead_foes >= 2 and tier >= 3:
				var back := INF
				for h in world.heroes:
					if h.team != team and not h.alive:
						back = minf(back, h.respawn_at - t)
				if back > travel + 6.0:
					score += 0.25
			options["siege%d" % l] = {"type": "siege", "lane": l, "score": score, "pos": target.pos}
	# --- defending
	for l in 3:
		var info := lane_info[l]
		var tower := world.next_structure(team, l)
		var attackers := 0
		for h in foes:
			if world.sees(team, h) and h.pos.distance_to(tower.pos) < 17.0:
				attackers += 1
		var tier := tower.tier if tower.kind == Unit.Kind.TOWER else 5
		var pressed: bool = info.foes >= 3 and info.foe_front < info.my_tower + 9.0
		if attackers >= 2 or (attackers >= 1 and pressed and tier >= 2) or (pressed and tier >= 3):
			var score: float = 0.44 + 0.06 * attackers + 0.08 * tier + 0.22 * overall + (0.30 if tier >= 3 else 0.0)
			# Trading an outer tower for more elsewhere beats walking into a lost fight.
			if overall < -0.35 and tier < 2:
				score -= 0.25
			options["defend%d" % l] = {"type": "defend", "lane": l, "score": score, "pos": tower.pos, "attackers": maxi(1, attackers)}
	if t >= doubt_at:
		doubt_at = t + 9.0
		doubt.clear()
	var best := {"type": "lanes", "score": 0.5, "key": "lanes"}
	for k: String in options:
		var o: Dictionary = options[k]
		if not doubt.has(k):
			doubt[k] = world.rng.randfn() * doubt_size
		o.key = k
		o.value = o.score + doubt[k]
		if k == plan.get("key", ""):
			o.value += 0.20 * clampf(1.5 - (t - plan.since) / 40.0, 0.0, 1.0)
		if o.value > best.get("value", best.score):
			best = o
	if world.t < order.get("until", -1.0):
		if order.type == "follow":
			rally = {"pos": order.who.pos, "until": t + 1.5} if order.who.alive else rally
		elif order.has("plan") and (order.plan.type != "boss" or world.camps[order.plan.camp].unit != null):
			best = order.plan.duplicate()
	if best.key != plan.get("key", "lanes"):
		best.since = t
		if not best.has("asked"):
			_announce(best)
	else:
		best.since = plan.since
	plan = best
	_assign()

const ORDERS := ["Group with me", "Take a big monster", "Push this street", "Defend", "Fall back"]

## The player asks the team for something. They answer, and refuse what would only get them killed.
func ask(n: int, who: Unit) -> void:
	var t := world.t
	var near: Array[Bot] = []
	for b in bots:
		if b.me.alive:
			near.append(b)
	near.sort_custom(func(x: Bot, y: Bot) -> bool: return x.me.pos.distance_squared_to(who.pos) < y.me.pos.distance_squared_to(who.pos))
	if near.is_empty():
		return
	var mine := _available()
	var odds := 1.0 if _living_foes().is_empty() else (-1.0 if mine.is_empty() else _team_odds(mine, _living_foes()))
	order = {}
	rally.until = -1.0
	var lane := 0
	for l in 3:
		if world.map.lane_dist(l, who.pos) < world.map.lane_dist(lane, who.pos):
			lane = l
	match n:
		0:
			order = {"type": "follow", "who": who, "until": t + 25.0}
			rally = {"pos": who.pos, "until": t + 2.0}
			_answer(near, who.pos, "On my way.")
		1:
			var idx := -1
			for i: int in [12, 13]:
				if world.camps[i].unit != null and (idx < 0 or world.camps[i].pos.distance_to(who.pos) < world.camps[idx].pos.distance_to(who.pos)):
					idx = i
			if idx < 0:
				_reply(near[0], "Neither of them is there yet.")
			elif odds < -0.45 or mine.size() < 3:
				_reply(near[0], "Not now, we would lose that.")
			else:
				order = {"type": "boss", "until": t + 45.0, "plan": {"type": "boss", "camp": idx, "pos": world.camps[idx].pos, "need": 3, "score": 1.0, "key": "asked", "asked": true}}
				_answer(near, world.camps[idx].pos, "Yes, to %s." % TownWords.say(world.map.town, world.camps[idx].type), 90.0)
		2:
			if odds < -0.55:
				_reply(near[0], "Not now, we would lose that.")
			else:
				order = {"type": "siege", "until": t + 40.0, "plan": {"type": "siege", "lane": lane, "pos": world.next_structure(1 - team, lane).pos, "score": 1.0, "key": "asked", "asked": true}}
				_answer(near, who.pos, "Pushing %s." % world.map.lane_names[lane], 90.0)
		3:
			order = {"type": "defend", "until": t + 25.0, "plan": {"type": "defend", "lane": lane, "pos": world.next_structure(team, lane).pos, "attackers": 4, "score": 1.0, "key": "asked", "asked": true}}
			_answer(near, world.next_structure(team, lane).pos, "Coming to defend %s." % world.map.lane_names[lane], 90.0)
		4:
			var tower := world.next_structure(team, lane)
			rally = {"pos": world.map.clamp_walk(tower.pos + (world.map.fountain[team] - tower.pos).normalized() * 3.0), "until": t + 12.0}
			_answer(near, who.pos, "Falling back.")

## Come to this place, for a while.
func call_to(p: Vector2) -> void:
	order = {}
	rally = {"pos": p, "until": world.t + 14.0}
	var near: Array[Bot] = []
	for b in bots:
		if b.me.alive:
			near.append(b)
	near.sort_custom(func(x: Bot, y: Bot) -> bool: return x.me.pos.distance_squared_to(p) < y.me.pos.distance_squared_to(p))
	_answer(near, p, "On my way.")

## The nearest two say yes; those who are hurt say so. If nobody can come, the nearest says that.
func _answer(near: Array[Bot], p: Vector2, yes: String, far := 60.0) -> void:
	var n := 0
	for b in near:
		if b.me.pos.distance_to(p) > far or n >= 2:
			continue
		_reply(b, yes if b.me.hp_frac() > 0.4 else "I am too hurt for that.", 0.5 + 0.6 * n)
		n += 1
	if n == 0 and not near.is_empty():
		_reply(near[0], "I am too far away.")

func _reply(b: Bot, text: String, after := 0.5) -> void:
	replies.append({"u": b.me, "text": text, "at": world.t + after})

func _plan_valid() -> bool:
	if plan.type == "boss":
		return world.camps[plan.camp].unit != null or world.t < camp_eta[plan.camp]
	return true

func _team_odds(mine: Array[Unit], foes: Array[Unit]) -> float:
	var a := 0.0
	var b := 0.0
	for u in mine:
		a += strength(u, u.hp)
	for u in foes:
		b += strength(u, last_hp(u))
	return clampf((a - b) / maxf(1.0, maxf(a, b)) * 1.6, -1.0, 1.0)

func strength(u: Unit, hp: float) -> float:
	return sqrt(maxf(1.0, hp / Fight.resist(u, 0.55)) * (Fight.auto_dps(u) + Fight.burst(world, self, u) * 0.22 + 20.0))

func _announce(p: Dictionary) -> void:
	var speaker: Unit = bots[0].me if bots.size() > 0 else null
	for b in bots:
		if b.me.alive:
			speaker = b.me
			break
	match p.type:
		"boss":
			say(speaker, "Group up, taking %s." % TownWords.say(world.map.town, world.camps[p.camp].type))
		"siege":
			say(speaker, "Push %s together." % world.map.lane_names[p.lane], 45.0)
		"defend":
			say(speaker, "Defend %s!" % world.map.lane_names[p.lane], 30.0)

func _assign() -> void:
	var t := world.t
	var free: Array[Bot] = []
	for b in bots:
		if b.me.alive:
			free.append(b)
	var player: Unit = null
	for h in world.heroes:
		if h.team == team and h.is_player and h.alive:
			player = h
	if t < rally.until:
		for b in free.duplicate():
			if b.me.hp_frac() > 0.4 and b.me.pos.distance_to(rally.pos) < 60.0:
				b.set_job({"type": "rally", "pos": rally.pos})
				free.erase(b)
	match plan.type:
		"boss":
			for b in free.duplicate():
				if b.me.hp_frac() > 0.4 and (b.role != "steps" or world.camps[plan.camp].type == "mountain" or b.me.pos.distance_to(plan.pos) < 25.0):
					b.set_job({"type": "boss", "camp": plan.camp, "pos": plan.pos, "need": plan.need})
					free.erase(b)
		"siege":
			for b in free.duplicate():
				# The laner on the Steps keeps a side lane busy unless the push can end the game.
				var split: bool = b.role == "steps" and plan.lane != 0 and plan.score < 0.95 and world.lane_front_tower(1 - team, 0) != null
				if not split and b.me.hp_frac() > 0.4:
					b.set_job({"type": "lane", "lane": plan.lane, "push": true, "group": true})
					free.erase(b)
		"defend":
			var sent := 0
			free.sort_custom(func(x: Bot, y: Bot) -> bool: return x.me.pos.distance_to(plan.pos) < y.me.pos.distance_to(plan.pos))
			for b in free.duplicate():
				if sent < int(plan.attackers) + 1 or plan.score > 0.95:
					b.set_job({"type": "lane", "lane": plan.lane, "push": false, "group": true})
					free.erase(b)
					sent += 1
	if laning():
		for b in free:
			if b.role == "alleys":
				b.set_job({"type": "alleys"})
			else:
				b.set_job({"type": "lane", "lane": Heroes.ROLE_LANE[b.role], "push": false})
		return
	# Everyone left over collects farm: spread across lanes that have enemy minions to kill.
	var taken := {}
	if player:
		for l in 3:
			if world.map.lane_dist(l, player.pos) < 6.0:
				taken[l] = 1
	for b in free:
		if b.role == "alleys" and _camp_for(b) >= 0:
			b.set_job({"type": "alleys"})
			continue
		var bl := 0
		var bs := -INF
		for l in 3:
			var p := rel_point(l, lane_info[l].contact)
			var risk := threat(p, 3.0)
			var s: float = lane_info[l].foes * 0.5 - b.me.pos.distance_to(p) * 0.045 - int(taken.get(l, 0)) * 2.2 - maxf(0.0, risk - 0.8) * 1.2
			if b.job.get("type", "") == "lane" and b.job.get("lane", -1) == l:
				s += 1.0
			if b.role == "support":
				s += int(taken.get(l, 0)) * 3.0   # supports accompany someone
			if s > bs:
				bs = s
				bl = l
		taken[bl] = int(taken.get(bl, 0)) + 1
		b.set_job({"type": "lane", "lane": bl, "push": true})

func _camp_for(b: Bot) -> int:
	return b.pick_camp()

# ---------------------------------------------------------------- learning how a target dodges

## After a skillshot lands or misses, compare where the target ended up with where they were heading.
func learn_dodge(id: int, k: float) -> void:
	var h: Dictionary = habits.get(id, {"k": 0.85, "n": 0})
	h.n = mini(h.n + 1, 30)
	h.k = lerpf(h.k, clampf(k, -1.0, 1.0), 1.0 / minf(12.0, 3.0 + h.n))
	habits[id] = h

func lead_factor(id: int) -> float:
	if not habits.has(id):
		return 0.85
	return habits[id].k

## True when a living tower of their own covers this enemy.
func _enemy_tower_guard(f: Unit) -> bool:
	for s in world.structures:
		if s.alive and s.team == f.team and s.kind == Unit.Kind.TOWER and s.pos.distance_to(last_pos(f)) < World.TOWER_RANGE + 0.5:
			return true
	return false
