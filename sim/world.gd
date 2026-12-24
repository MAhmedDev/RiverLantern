class_name World extends RefCounted
## The complete game simulation. Has no dependency on rendering, so matches can run headless.
## Both the player and the bots act only through the cmd_* / cast / buy functions.

const DT := 1.0 / 30.0
const FIRST_WAVE := 20.0
const WAVE_EVERY := 30.0
static var minion_pace := 1.0   # damage minions deal to each other; lower leaves more time to finish them
const MAX_LEVEL := 18
const XP_RANGE := 15.0
const FOUNTAIN_R := 7.0
const TOWER_RANGE := 7.8
const RECALL_TIME := 7.0
const LANTERN_TIME := 2.0
const LANTERN_BURN := 110.0
const LANTERN_SIGHT := 11.0
const MIRE_FIRST := 300.0
const MIRE_RESPAWN := 270.0
const KING_FIRST := 780.0
const KING_RESPAWN := 330.0
const KING_BUFF := 150.0
const CAMP_FIRST := 35.0
const CAMP_RESPAWN := 95.0
## Timing rules, the same for the player and the bots.
const EARLY := 0.30            # a key pressed this much too early still counts
const SWING_GRACE := 0.07      # an order this close to the end of a wind-up lets the blow land first
const BROKEN_SWING := 0.25     # share of the attack interval lost by breaking off a wind-up
const STEP_WINDOW := 0.20      # a move ordered this soon after a swing lands is a quickstep: a short burst of speed
const STEP_SPEED := 0.35
const STEP_TIME := 0.60
const CATCH := 0.40            # a shield that soaks a hero's hit this soon after it appears was timed perfectly
const TOWER_NAMES := ["outer tower", "inner tower", "gate tower", "lantern tower"]

var map: GameMap
var rng := RandomNumberGenerator.new()
var t := 0.0
var tick := 0
var winner := -1
var next_id := 1
var heroes: Array[Unit] = []
var minions: Array[Unit] = []
var structures: Array[Unit] = []
var monsters: Array[Unit] = []
var shots: Array[Shot] = []
var zones: Array[Zone] = []
var cores: Array[Unit] = [null, null]
var by_id: Dictionary = {}
var lane_minions: Array = [[[], []], [[], []], [[], []]]   # [lane][team]
var next_wave := FIRST_WAVE
var wave_no := 0
var camps: Array[Dictionary] = []
var lanterns: Array[Dictionary] = []
var mire_stacks := [0, 0]
var king_until := [-1.0, -1.0]
var team_kills := [0, 0]
var towers_down := [0, 0]      # towers lost by each team
var gate_open := [[false, false, false], [false, false, false]]
var first_blood := false
var brains: Array = []
## Things that happened this step, for effects, sound and the kill feed. Consumer clears it.
var events: Array[Dictionary] = []
var record_events := true

func _init(seed_value: int = 1, shared_map: GameMap = null) -> void:
	rng.seed = seed_value
	map = shared_map if shared_map else GameMap.new()
	_build_structures()
	for i in 6:
		for side in 2:
			var p: Vector2 = GameMap.CAMPS_WEST[i]
			camps.append({"pos": p if side == 0 else GameMap.mirror(p), "type": ["boar", "toad", "shell"][i % 3], "at": CAMP_FIRST, "side": side, "unit": null, "idx": i})
	camps.append({"pos": GameMap.MIRE_PIT, "type": "mire", "at": MIRE_FIRST, "side": 2, "unit": null, "idx": 6})
	camps.append({"pos": GameMap.KING_PIT, "type": "king", "at": KING_FIRST, "side": 2, "unit": null, "idx": 7})
	for p: Vector2 in GameMap.LANTERNS:
		lanterns.append({"pos": p, "team": -1, "until": 0.0, "progress": 0.0, "by": -1})

func dispose() -> void:
	for l: Array in [heroes, minions, structures, monsters]:
		for u: Unit in l:
			u.clear_refs()
	for b: Object in brains:
		b.dispose()
	brains.clear()
	shots.clear()
	_fresh.clear()
	zones.clear()
	camps.clear()
	by_id.clear()

func emit(e: Dictionary) -> void:
	if record_events:
		events.append(e)

# ---------------------------------------------------------------- setup

func _new_unit(kind: int, team: int, pos: Vector2) -> Unit:
	var u := Unit.new()
	u.id = next_id
	next_id += 1
	u.kind = kind as Unit.Kind
	u.team = team
	u.pos = pos
	u.prev = pos
	u.goal = pos
	by_id[u.id] = u
	return u

func _build_structures() -> void:
	for team in 2:
		for lane in 3:
			var length := map.lane_len[lane]
			var fr := [0.40, 0.27, 0.135] if lane != 1 else [0.385, 0.25, 0.135]
			for tier in 3:
				var s: float = length * fr[tier]
				var a := map.lane_point(lane, s)
				var b := map.lane_point(lane, s + 0.5)
				var side := (b - a).normalized().orthogonal() * 3.0
				if lane == 2:
					side = -side
				var p := a + side
				if team == 1:
					p = GameMap.mirror(p)
				_add_tower(team, lane, tier, p)
		for dy: float in [-5.0, 5.0]:
			var q := Vector2(21.0, 50.0 + dy)
			_add_tower(team, -1, 3, q if team == 0 else GameMap.mirror(q))
		var core := _new_unit(Unit.Kind.CORE, team, GameMap.CORE[team])
		core.max_hp = 5200
		core.hp = core.max_hp
		core.hreg = 6
		core.armor = 30
		core.mr = 30
		core.radius = 2.0
		core.key = "core"
		core.sight = 12
		core.name = "Great Lantern"
		structures.append(core)
		cores[team] = core
	_refresh_danger()

func _add_tower(team: int, lane: int, tier: int, p: Vector2) -> void:
	var u := _new_unit(Unit.Kind.TOWER, team, map.clamp_walk(p))
	u.lane = lane
	u.tier = tier
	u.key = "tower"
	u.name = TOWER_NAMES[tier]
	u.max_hp = [3000.0, 3300.0, 3500.0, 3000.0][tier]
	u.hp = u.max_hp
	u.ad = [165.0, 185.0, 205.0, 205.0][tier]
	u.armor = 45
	u.mr = 45
	u.aspd = 0.83
	u.aspd_now = u.aspd
	u.atk_range = TOWER_RANGE - 0.5
	u.radius = 1.1
	u.sight = 12.5
	u.bounty = [130.0, 150.0, 170.0, 120.0][tier]
	structures.append(u)

func _refresh_danger() -> void:
	for team in 2:
		var list: Array = []
		for s in structures:
			if s.alive and s.team != team and s.kind == Unit.Kind.TOWER:
				list.append([s.pos, TOWER_RANGE + 1.0])
		list.append([GameMap.FOUNTAIN[1 - team], FOUNTAIN_R + 3.0])
		map.set_danger(team, list)

func add_hero(key: String, team: int, player := false) -> Unit:
	var u := _new_unit(Unit.Kind.HERO, team, GameMap.FOUNTAIN[team])
	var d: Dictionary = Heroes.DB[key]
	u.key = key
	u.name = d.name
	u.role = d.role
	u.atk_range = d.range
	u.is_player = player
	u.gold = 500
	u.radius = 0.55
	u.sight = 12.5
	u.items = []
	var n := 0
	for h in heroes:
		if h.team == team:
			n += 1
	u.pos = map.clamp_walk(GameMap.FOUNTAIN[team] + Vector2(1.5, 0).rotated(n * TAU / 5.0))
	u.prev = u.pos
	u.facing = Vector2.RIGHT if team == 0 else Vector2.LEFT
	recalc(u)
	u.hp = u.max_hp
	u.mana = u.max_mana
	heroes.append(u)
	return u

func recalc(u: Unit) -> void:
	var d: Dictionary = Heroes.DB[u.key]
	var l := u.level - 1
	var old_hp := u.max_hp
	var old_mana := u.max_mana
	var st := {"ad": 0.0, "ap": 0.0, "hp": 0.0, "mana": 0.0, "armor": 0.0, "mr": 0.0, "aspd": 0.0, "ms": 0.0, "crit": 0.0, "ls": 0.0, "haste": 0.0, "apen": 0.0, "mpen": 0.0, "hreg": 0.0, "mreg": 0.0}
	u.uniques = []
	var best_boots := 0.0
	for it in u.items:
		var item: Dictionary = Items.DB[it]
		for k: String in item.stats:
			if k == "ms" and it.begins_with("boots"):
				best_boots = maxf(best_boots, item.stats[k])
			else:
				st[k] += item.stats[k]
		if item.has("unique") and not u.uniques.has(item.unique):
			u.uniques.append(item.unique)
	var stacks: int = mire_stacks[u.team]
	var power := 1.0 + 0.05 * stacks + (0.15 if t < king_until[u.team] else 0.0)
	u.max_hp = (d.hp[0] + d.hp[1] * l + st.hp) * (1.0 + 0.03 * stacks)
	u.max_mana = d.mana[0] + d.mana[1] * l + st.mana
	u.ad = (d.ad[0] + d.ad[1] * l + st.ad) * power
	u.ap = st.ap * power * (1.2 if u.has_unique("amp") else 1.0)
	u.armor = d.armor[0] + d.armor[1] * l + st.armor
	u.mr = d.mr[0] + d.mr[1] * l + st.mr
	u.aspd = minf(2.5, d.aspd[0] * (1.0 + d.aspd[1] * l + st.aspd))
	u.ms = d.ms + st.ms + best_boots
	u.crit = minf(1.0, st.crit)
	u.lifesteal = st.ls
	u.haste = st.haste
	u.apen = st.apen
	u.mpen = st.mpen
	u.hreg = d.hreg * (1.0 + 0.09 * l) + st.hreg
	u.mreg = d.mreg * (1.0 + 0.06 * l) + st.mreg
	if u.max_hp > old_hp and u.alive:
		u.hp += u.max_hp - old_hp
	if u.max_mana > old_mana and u.alive:
		u.mana += u.max_mana - old_mana
	u.hp = minf(u.hp, u.max_hp)
	u.mana = minf(u.mana, u.max_mana)

# ---------------------------------------------------------------- queries

func sees(team: int, u: Unit) -> bool:
	return u.team == team or (u.vis_mask >> team) & 1 == 1

func hostile(a: Unit, b: Unit) -> bool:
	return a.team != b.team

func can_target(u: Unit, v: Unit) -> bool:
	return v != null and v.alive and v.team != u.team and (u.team == 2 or sees(u.team, v)) and not protected(v)

## Towers fall outside-in: an inner structure is immune until the one before it is gone.
func protected(s: Unit) -> bool:
	if s.kind == Unit.Kind.TOWER:
		if s.tier == 0:
			return false
		if s.tier == 3:
			return not (gate_open[s.team][0] or gate_open[s.team][1] or gate_open[s.team][2])
		for o in structures:
			if o.alive and o.team == s.team and o.lane == s.lane and o.tier == s.tier - 1 and o.kind == Unit.Kind.TOWER:
				return true
		return false
	if s.kind == Unit.Kind.CORE:
		for o in structures:
			if o.alive and o.team == s.team and o.tier == 3 and o.kind == Unit.Kind.TOWER:
				return true
	return false

func attack_reach(u: Unit, v: Unit) -> float:
	return u.atk_range + u.radius + v.radius - 0.5

func in_fountain(u: Unit) -> bool:
	return u.pos.distance_to(GameMap.FOUNTAIN[u.team]) < FOUNTAIN_R

func lane_front_tower(team: int, lane: int) -> Unit:
	for tier in 3:
		for s in structures:
			if s.alive and s.team == team and s.lane == lane and s.tier == tier and s.kind == Unit.Kind.TOWER:
				return s
	return null

func next_structure(team: int, lane: int) -> Unit:
	var s := lane_front_tower(team, lane)
	if s:
		return s
	var best: Unit = null
	for o in structures:
		if o.alive and o.team == team and o.tier == 3 and o.kind == Unit.Kind.TOWER:
			if best == null or o.hp < best.hp:
				best = o
	return best if best else cores[team]

func enemies_of(team: int, pos: Vector2, r: float, visible_only := true) -> Array[Unit]:
	var out: Array[Unit] = []
	for h in heroes:
		if h.alive and h.team != team and h.pos.distance_to(pos) < r and (not visible_only or sees(team, h)):
			out.append(h)
	return out

func allies_of(team: int, pos: Vector2, r: float) -> Array[Unit]:
	var out: Array[Unit] = []
	for h in heroes:
		if h.alive and h.team == team and h.pos.distance_to(pos) < r:
			out.append(h)
	return out

func xp_needed(level: int) -> float:
	return 180.0 + 100.0 * level

# ---------------------------------------------------------------- commands

func can_act(u: Unit) -> bool:
	return u.alive and not u.stunned(t) and not u.casting() and u.dash_left <= 0.0

func cmd_move(u: Unit, p: Vector2, avoid := false) -> void:
	if not u.alive:
		return
	u.recall_end = -1.0
	u.order = Unit.Order.MOVE
	u.order_at = t
	u.target = null
	if not _swing_lands(u):
		_cancel_windup(u)
		_quickstep(u)
	_path_to(u, p, avoid)

func cmd_attack(u: Unit, v: Unit) -> void:
	if not u.alive or not can_target(u, v):
		return
	if u.order == Unit.Order.ATTACK and u.target == v:
		return
	u.recall_end = -1.0
	if u.windup_target != v and not _swing_lands(u):
		_cancel_windup(u)
	u.order = Unit.Order.ATTACK
	u.order_at = t
	u.target = v
	u.repath_at = 0.0

func cmd_attack_move(u: Unit, p: Vector2) -> void:
	if not u.alive:
		return
	u.recall_end = -1.0
	u.order = Unit.Order.AMOVE
	u.order_at = t
	u.target = null
	_path_to(u, p, false)

func cmd_stop(u: Unit) -> void:
	u.recall_end = -1.0
	u.next_slot = -1
	u.order = Unit.Order.IDLE
	u.target = null
	u.path.clear()
	_cancel_windup(u)

func cmd_recall(u: Unit) -> void:
	if not can_act(u) or u.recall_end > 0.0:
		return
	cmd_stop(u)
	u.recall_end = t + RECALL_TIME
	emit({"t": "recall", "u": u})

func rank_up(u: Unit, slot: int) -> bool:
	if not u.can_rank(slot):
		return false
	u.ranks[slot] += 1
	u.points -= 1
	return true

func can_shop(u: Unit) -> bool:
	return not u.alive or in_fountain(u)

func buy(u: Unit, id: String) -> bool:
	var price := Items.price(id, u.items)
	if not can_shop(u) or u.gold < price:
		return false
	var kept := u.items.duplicate()
	for c: String in Items.DB[id].get("from", []):
		kept.erase(c)
	if kept.size() >= 6:
		return false
	kept.append(id)
	u.items = kept
	u.gold -= price
	recalc(u)
	emit({"t": "buy", "u": u, "item": id})
	return true

func sell(u: Unit, index: int) -> bool:
	if not can_shop(u) or index < 0 or index >= u.items.size():
		return false
	u.gold += floorf(Items.DB[u.items[index]].cost * 0.7)
	u.items.remove_at(index)
	recalc(u)
	return true

## Casts now if possible. If the key came slightly early (still casting, dashing, stunned, swinging
## or on cooldown for a moment), remembers it and casts at the first chance.
func cmd_cast(u: Unit, slot: int, aim: Vector2, tgt: Unit = null) -> bool:
	if cast(u, slot, aim, tgt):
		u.next_slot = -1
		return true
	if not u.alive or u.rank(slot) == 0 or u.mana < u.mana_cost(slot):
		return false
	var busy := 0.0
	if u.casting():
		busy = u.cast_end - t
	if u.dash_left > 0.0:
		busy = maxf(busy, u.dash_left / float(u.ability(u.dash_slot).speed))
	var wait := maxf(u.cd[slot], u.stun_until) - t
	if u.ability(slot).kind in ["dash", "blink"]:
		wait = maxf(wait, u.root_until - t)
	if wait > EARLY + busy:
		return false
	u.next_slot = slot
	u.next_aim = aim
	u.next_target = tgt
	u.next_until = t + EARLY + busy + DT
	return true

func _run_buffer(u: Unit) -> void:
	if u.next_slot < 0:
		return
	if u.windup_target != null:
		u.next_until = maxf(u.next_until, u.windup_end + DT * 2.0)   # the swing under way lands first
	elif t > u.next_until or cast(u, u.next_slot, u.next_aim, u.next_target):
		u.next_slot = -1

## Most abilities need the hero to be free. A wind-up may start during a dash, so that it is over sooner
## after landing. Abilities marked "anytime" work in the middle of another cast and carry it along.
func _can_start(u: Unit, a: Dictionary) -> bool:
	if can_act(u):
		return true
	if not u.alive or u.stunned(t):
		return false
	if a.get("anytime", false):
		return u.dash_left <= 0.0
	return u.dash_left > 0.0 and not u.casting() and a.kind != "dash"

func cast(u: Unit, slot: int, aim: Vector2, tgt: Unit = null) -> bool:
	if not u.ready(slot, t):
		return false
	var a := u.ability(slot)
	var kind: String = a.kind
	var ct: float = a.get("cast", 0.0)
	var breaks: bool = ct > 0.0 or a.has("reset") or not kind in ["buff", "ally", "mend"]   # instant blessings do not interrupt a swing
	if not _can_start(u, a) or (breaks and _swing_lands(u)):
		return false
	if (kind == "dash" or kind == "blink") and u.rooted(t):
		return false
	if kind == "ally":
		if tgt == null or not tgt.alive or tgt.team != u.team or tgt.pos.distance_to(u.pos) > a.range + 0.5:
			tgt = _pick_ally(u, aim, a.range)
	u.recall_end = -1.0
	if breaks:
		_cancel_windup(u)
	u.mana -= u.mana_cost(slot)
	var cool: float = Heroes.val(a.cd, u.rank(slot))
	if slot < 4:
		cool *= 100.0 / (100.0 + u.haste)
	u.cd[slot] = t + cool
	u.cd_max[slot] = cool
	if aim.distance_to(u.pos) > 0.05:
		u.facing = (aim - u.pos).normalized()
	if slot < 4 and u.passive() == "spellblade":
		u.spellblade = true
		u.atk_ready = minf(u.atk_ready, t)
	emit({"t": "cast", "u": u, "slot": slot, "aim": aim, "target": tgt})
	for b: Object in brains:
		if b.team != u.team and sees(b.team, u):
			b.note_cast(u, slot)
	if ct <= 0.0:
		_fire(u, slot, aim, tgt)
	else:
		u.cast_dash = u.dash_left > 0.0
		u.cast_slot = slot
		u.cast_end = t + ct
		u.cast_aim = aim
		u.cast_target = tgt
	return true

func _pick_ally(u: Unit, aim: Vector2, r: float) -> Unit:
	var best := u
	var bd := 2.5
	for h in heroes:
		if h.alive and h.team == u.team and h != u and h.pos.distance_to(u.pos) <= r + 0.5:
			var d := h.pos.distance_to(aim)
			if d < bd:
				bd = d
				best = h
	return best

# ---------------------------------------------------------------- main step

func step() -> void:
	if winner >= 0:
		return
	tick += 1
	t += DT
	if t >= next_wave:
		_spawn_wave()
		next_wave += WAVE_EVERY
	_update_camps()
	if tick % 6 == 0:
		_update_vision(0)
	elif tick % 6 == 3:
		_update_vision(1)
	if tick % 3 == 0:
		_update_lanterns(DT * 3.0)
	for b: Object in brains:
		b.think()
	for h in heroes:
		_update_hero(h)
	for m in minions:
		if m.alive:
			_update_minion(m)
	for m in monsters:
		if m.alive:
			_update_monster(m)
	for s in structures:
		if s.alive:
			_update_structure(s)
	_update_shots()
	_update_zones()
	if tick % 5 == 0:
		_separate()
	if tick % 15 == 0:
		_sweep()

func _sweep() -> void:
	minions = minions.filter(func(m: Unit) -> bool: return m.alive)
	monsters = monsters.filter(func(m: Unit) -> bool: return m.alive)
	for l in 3:
		for team in 2:
			lane_minions[l][team] = lane_minions[l][team].filter(func(m: Unit) -> bool: return m.alive)

func _status(u: Unit) -> void:
	# Movement tracking for prediction
	u.vel = (u.pos - u.prev) / DT
	u.prev = u.pos
	var slow := 0.0
	var haste := 0.0
	var asp := 0.0
	if not u.effects.is_empty():
		var sh := 0.0
		var i := u.effects.size() - 1
		while i >= 0:
			var e := u.effects[i]
			if t >= e.until:
				u.effects.remove_at(i)
			else:
				match e.kind:
					Unit.Fx.SLOW: slow = maxf(slow, e.amount)
					Unit.Fx.HASTE: haste = maxf(haste, e.amount)
					Unit.Fx.ASPD: asp += e.amount
					Unit.Fx.SHIELD: sh += e.amount
					Unit.Fx.DOT:
						if tick % 15 == 0:
							damage(e.src, u, e.amount * 0.5, "magic", {"dot": true})
							if not u.alive:
								return
			i -= 1
		u.shield = sh
	else:
		u.shield = 0.0
	u.ms_now = u.ms * (1.0 + haste) * (1.0 - slow)
	u.aspd_now = minf(2.5, u.aspd * (1.0 + asp))
	u.dmg_rate *= 0.965
	if tick % 15 == 0:
		if u.hp < u.max_hp and u.hreg > 0.0:
			u.hp = minf(u.max_hp, u.hp + u.hreg * 0.5)
		if u.mana < u.max_mana:
			u.mana = minf(u.max_mana, u.mana + u.mreg * 0.5)

func _update_hero(u: Unit) -> void:
	if t > 30.0:
		_gain_gold(u, 2.1 * DT)
	if not u.alive:
		if t >= u.respawn_at:
			_respawn(u)
		return
	_status(u)
	if not u.alive:
		return
	if tick % 30 == 0:
		if u.passive() == "regen" and t - u.last_combat > 5.0:
			heal(u, u, u.max_hp * 0.02, true)
		if in_fountain(u):
			u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.16)
			u.mana = minf(u.max_mana, u.mana + u.max_mana * 0.16)
		if u.pos.distance_to(GameMap.FOUNTAIN[1 - u.team]) < FOUNTAIN_R:
			damage(null, u, u.max_hp * 0.3, "true", {})
			if not u.alive:
				return
	if u.stunned(t):
		_cancel_windup(u, false)
		u.recall_end = -1.0
		if u.casting():
			u.cast_slot = -1
		u.dash_left = 0.0
		return
	if u.dash_left > 0.0:
		_step_dash(u)
		return
	if u.casting():
		if t >= u.cast_end:
			var s := u.cast_slot
			u.cast_slot = -1
			_fire(u, s, u.cast_aim, u.cast_target)
			u.cast_target = null
		return
	_run_buffer(u)
	if u.casting() or u.dash_left > 0.0:
		return
	if u.recall_end > 0.0:
		if t >= u.recall_end:
			u.recall_end = -1.0
			u.pos = map.clamp_walk(GameMap.FOUNTAIN[u.team])
			u.prev = u.pos
			u.goal = u.pos
			emit({"t": "recalled", "u": u})
		return
	_combat_step(u)

## Shared attack/move logic for heroes.
func _combat_step(u: Unit) -> void:
	if u.windup_target != null:
		if t >= u.windup_end:
			_release_attack(u)
		elif not u.windup_target.alive:
			_cancel_windup(u, false)
		return
	match u.order:
		Unit.Order.MOVE:
			if not _step_path(u):
				u.order = Unit.Order.IDLE
		Unit.Order.ATTACK:
			if not can_target(u, u.target):
				u.order = Unit.Order.IDLE
				u.target = null
				u.path.clear()
			else:
				_chase(u, u.target)
		Unit.Order.AMOVE:
			if u.target != null and (not can_target(u, u.target) or u.pos.distance_to(u.target.pos) > attack_reach(u, u.target) + 4.0):
				u.target = null
				_path_to(u, u.goal, false)
			if u.target == null and t >= u.next_scan:
				u.next_scan = t + 0.12
				u.target = _scan_target(u, attack_reach(u, u) + 1.5)
			if u.target != null:
				_chase(u, u.target)
			elif not _step_path(u):
				u.order = Unit.Order.IDLE
		Unit.Order.IDLE:
			if u.is_player and t >= u.next_scan:
				u.next_scan = t + 0.25
				var v := _scan_target(u, attack_reach(u, u))
				if v != null and v.kind != Unit.Kind.MONSTER:
					u.order = Unit.Order.AMOVE
					u.goal = u.pos
					u.path.clear()
					u.target = v

func _scan_target(u: Unit, r: float) -> Unit:
	var best: Unit = null
	var bs := INF
	for l: Array in [heroes, minions, monsters, structures]:
		for v: Unit in l:
			if not v.alive or v.team == u.team:
				continue
			var d := u.pos.distance_to(v.pos) - v.radius
			if d > r or not can_target(u, v):
				continue
			var s := d - (3.0 if v.kind == Unit.Kind.HERO else 0.0) + (4.0 if v.kind == Unit.Kind.MONSTER else 0.0)
			if s < bs:
				bs = s
				best = v
	return best

func _chase(u: Unit, v: Unit) -> void:
	var d := u.pos.distance_to(v.pos)
	if d <= attack_reach(u, v):
		u.path.clear()
		if t >= u.atk_ready:
			_start_attack(u, v)
		elif d > 0.05:
			u.facing = (v.pos - u.pos) / d
		return
	if t >= u.repath_at or u.path_i >= u.path.size():
		u.repath_at = t + (0.12 if d < 8.0 else 0.4)
		u.path = map.find_path(u.team, u.pos, v.pos)
		u.path_i = 0
	_step_path(u)

func _path_to(u: Unit, p: Vector2, avoid: bool) -> void:
	p = map.clamp_walk(p)
	u.goal = p
	u.path = map.find_path(u.team, u.pos, p, avoid)
	u.path_i = 0

func _step_path(u: Unit) -> bool:
	if u.path_i >= u.path.size():
		return false
	if u.rooted(t):
		return true
	var step := u.ms_now * DT
	while step > 0.0 and u.path_i < u.path.size():
		var d := u.path[u.path_i] - u.pos
		var l := d.length()
		if l <= step:
			u.pos = u.path[u.path_i]
			step -= l
			u.path_i += 1
		else:
			d /= l
			u.pos += d * step
			u.facing = d
			break
	return true

func _start_attack(u: Unit, v: Unit) -> void:
	u.windup_target = v
	u.windup_end = t + u.windup()
	u.atk_ready = t + 1.0 / u.aspd_now
	u.facing = (v.pos - u.pos).normalized()
	emit({"t": "attack", "u": u, "v": v})

## Breaking off your own swing costs the attack and a little time. A stun or a dead target only costs the attack.
func _cancel_windup(u: Unit, own_choice := true) -> void:
	if u.windup_target != null:
		u.windup_target = null
		u.atk_ready = t + (BROKEN_SWING / u.aspd_now if own_choice else 0.0)

## Moving off right after a swing gives a short burst of speed. Whoever stands and swings never gets it, and
## neither does whoever moves too early (the swing is lost) or too late.
func _quickstep(u: Unit) -> void:
	if t - u.swung_at <= STEP_WINDOW:
		u.swung_at = -9.0
		add_effect(u, Unit.Fx.HASTE, STEP_TIME, STEP_SPEED, u)
		emit({"t": "step", "u": u})

## True in the last instant of a wind-up, when a new order waits for the blow instead of cancelling it.
func _swing_lands(u: Unit) -> bool:
	return u.windup_target != null and u.windup_end - t <= minf(SWING_GRACE, 0.35 * u.windup())

func _release_attack(u: Unit) -> void:
	var v := u.windup_target
	u.windup_target = null
	if not v.alive:
		return
	if u.kind == Unit.Kind.HERO:
		u.swung_at = t
		if u.order == Unit.Order.MOVE:      # ordered in the last instant of the wind-up
			_quickstep(u)
	var crit := u.crit > 0.0 and v.kind != Unit.Kind.TOWER and v.kind != Unit.Kind.CORE and rng.randf() < u.crit
	var dmg := u.ad * ((2.15 if u.has_unique("critdmg") else 1.75) if crit else 1.0)
	var extra := 0.0
	var i := u.effects.size() - 1
	while i >= 0:
		if u.effects[i].kind == Unit.Fx.EMPOWER:
			extra += u.effects[i].amount
			u.effects.remove_at(i)
		i -= 1
	if u.atk_range > 3.0:
		var s := Shot.new()
		s.id = next_id
		next_id += 1
		s.src = u
		s.team = u.team
		s.pos = u.pos
		s.homing = v
		s.speed = 22.0 if u.kind == Unit.Kind.HERO else (16.0 if u.kind == Unit.Kind.TOWER else 13.0)
		s.damage = dmg
		s.crit = crit
		s.empowered = extra
		s.born = t
		shots.append(s)
	else:
		_attack_hit(u, v, dmg, crit, extra)

func _attack_hit(u: Unit, v: Unit, dmg: float, crit: bool, extra: float) -> void:
	if not v.alive:
		return
	dmg += extra
	var magic := 0.0
	if u.kind == Unit.Kind.HERO:
		match u.passive():
			"third_hit":
				u.hit_count += 1
				if u.hit_count % 3 == 0 and v.kind != Unit.Kind.TOWER and v.kind != Unit.Kind.CORE:
					dmg += minf(v.max_hp * 0.05, 200.0)
			"longshot":
				dmg *= 1.0 + 0.15 * clampf(u.pos.distance_to(v.pos) / 6.0, 0.0, 1.0)
			"burn":
				if v.kind == Unit.Kind.HERO:
					add_effect(v, Unit.Fx.DOT, 3.0, (18.0 + 0.15 * u.ad) / 3.0, u)
			"spellblade":
				if u.spellblade:
					u.spellblade = false
					magic += Heroes.duly_noted(u.level, u.ap)
		if u.has_unique("giant") and v.kind != Unit.Kind.TOWER and v.kind != Unit.Kind.CORE:
			dmg += minf(v.hp * 0.04, 120.0)
		if v.kind == Unit.Kind.TOWER or v.kind == Unit.Kind.CORE:
			dmg = maxf(dmg, u.ad * 0.5 + u.ap * 0.5 + 30.0)
	var dealt := damage(u, v, dmg, "phys", {"attack": true, "crit": crit})
	if magic > 0.0:
		damage(u, v, magic, "magic", {})
	if u.lifesteal > 0.0 and dealt > 0.0 and v.kind != Unit.Kind.TOWER:
		heal(u, u, dealt * u.lifesteal, true)
	if v.alive and v.kind == Unit.Kind.HERO and v.has_unique("thorns"):
		damage(v, u, 20.0 + v.armor * 0.12, "magic", {"dot": true})

# ---------------------------------------------------------------- abilities

func _ability_power(u: Unit, slot: int, field: String) -> float:
	var a := u.ability(slot)
	return Heroes.val(a[field], u.rank(slot)) + u.ad * a.get("ad", 0.0) + u.ap * a.get("ap", 0.0)

func _fire(u: Unit, slot: int, aim: Vector2, tgt: Unit) -> void:
	var a := u.ability(slot)
	var dir := (aim - u.pos).normalized() if aim.distance_to(u.pos) > 0.05 else u.facing
	var rk := u.rank(slot)
	match a.kind:
		"line":
			var n: int = a.get("count", 1)
			var spread := deg_to_rad(a.get("spread", 0.0))
			for i in n:
				var s := Shot.new()
				s.id = next_id
				next_id += 1
				s.src = u
				s.team = u.team
				s.pos = u.pos
				s.dir = dir.rotated((i / float(n - 1) - 0.5) * spread) if n > 1 else dir
				s.speed = a.speed
				s.width = a.width
				s.left = a.range
				s.slot = slot
				s.pierce = a.get("pierce", false)
				s.damage = _ability_power(u, slot, "dmg")
				s.born = t
				if i > 0:
					s.hit = shots[shots.size() - 1].hit   # fans share a hit list: one hit per target
				shots.append(s)
		"blast":
			var p := aim
			if p.distance_to(u.pos) > a.range:
				p = u.pos + dir * float(a.range)
			_add_zone(u, slot, p, a.radius, t + float(a.delay), true, false)
		"nova":
			if a.get("delay", 0.0) > 0.0:
				_add_zone(u, slot, u.pos, a.radius, t + float(a.delay), true, true)
			else:
				_burst(u, slot, u.pos, a.radius)
		"cone":
			var half := deg_to_rad(a.angle) * 0.5
			emit({"t": "cone", "u": u, "slot": slot, "dir": dir})
			for v in _hittable(u.team, u.pos, float(a.range)):
				if absf(dir.angle_to(v.pos - u.pos)) <= half or v.pos.distance_to(u.pos) < 1.0:
					var mult := 1.0
					if a.has("tip") and v.pos.distance_to(u.pos) >= a.range * a.tip[0]:
						mult = a.tip[1]
						_trick(u, v, "Tip")
					if a.has("from_dash") and u.cast_dash:
						mult *= a.from_dash
						_trick(u, v, "Running swing")
					_ability_hit(u, slot, v, _ability_power(u, slot, "dmg") * mult)
		"dash":
			if u.rooted(t):
				return       # caught during the wind-up
			u.dash_dir = dir
			u.dash_left = minf(a.range, maxf(1.5, aim.distance_to(u.pos)))
			if a.get("stop", false):
				u.dash_left = a.range
			u.dash_slot = slot
			u.dash_at = t
			u.order_at = -1.0
			u.dash_hit.clear()
			u.path.clear()
			if a.has("empower"):
				add_effect(u, Unit.Fx.EMPOWER, a.dur, Heroes.val(a.empower, rk) + u.ad * float(a.empower_ad), u)
			emit({"t": "dash", "u": u, "slot": slot})
		"buff":
			var dur: float = a.dur
			if a.has("shield"):
				add_effect(u, Unit.Fx.SHIELD, dur, Heroes.val(a.shield, rk) + u.max_hp * a.get("shield_hp", 0.0), u)
			if a.has("haste"):
				add_effect(u, Unit.Fx.HASTE, a.haste[1], a.haste[0], u)
			if a.has("aspd"):
				add_effect(u, Unit.Fx.ASPD, dur, Heroes.val(a.aspd, rk), u)
			if a.has("empower"):
				add_effect(u, Unit.Fx.EMPOWER, dur, Heroes.val(a.empower, rk) + u.ad * float(a.empower_ad), u)
			if a.has("heal"):
				heal(u, u, Heroes.val(a.heal, rk), false)
		"ally":
			var ally := tgt if tgt and tgt.alive else u
			var mult := 1.2 if u.has_unique("healpower") else 1.0
			if a.has("heal"):
				heal(u, ally, _ability_power(u, slot, "heal") * mult, false)
			if a.has("shield"):
				add_effect(ally, Unit.Fx.SHIELD, a.dur, (_ability_power(u, slot, "shield") + u.max_hp * a.get("shield_hp", 0.0)) * mult, u)
				if a.get("catch", false):
					ally.effects.back().catch_slot = slot
			if u.passive() == "kindle":
				add_effect(ally, Unit.Fx.HASTE, 2.0, 0.15, u)
			_credit_help(u, ally)
			emit({"t": "ally", "u": u, "v": ally, "slot": slot})
		"zone":
			var zp := u.pos if a.get("self", false) else aim
			var z := _add_zone(u, slot, zp, a.radius, t + float(a.dur), false, a.get("follow", false))
			z.next_tick = t
		"blink":
			var from := u.pos
			var to := u.pos + dir * minf(a.range, aim.distance_to(u.pos))
			u.pos = map.clamp_walk(to)
			u.prev = u.pos
			u.path.clear()
			u.repath_at = 0.0
			if u.order != Unit.Order.ATTACK:
				u.order = Unit.Order.IDLE
			emit({"t": "blink", "u": u, "from": from, "to": u.pos})
		"mend":
			var low: Unit = null
			for h in allies_of(u.team, u.pos, a.range):
				if h != u and (low == null or h.hp_frac() < low.hp_frac()):
					low = h
			for h: Unit in [u, low]:
				if h:
					heal(u, h, 80.0 + 15.0 * u.level, false)
					add_effect(h, Unit.Fx.HASTE, 1.5, 0.3, u)
			emit({"t": "ally", "u": u, "v": u, "slot": 5})
	if a.has("reset"):
		u.atk_ready = t       # attack, ability, attack: the ability readies the weapon at once

## Tells the view that a skilful detail came off, so that it can be shown.
func _trick(u: Unit, v: Unit, word: String) -> void:
	if v.kind == Unit.Kind.HERO:
		emit({"t": "trick", "u": u, "v": v, "word": word})

func _credit_help(u: Unit, ally: Unit) -> void:
	# Helping someone who is fighting counts toward assists on whoever they are hitting.
	if ally != u and t - ally.last_hero_hit < 4.0:
		for h in heroes:
			if h.team != u.team and h.hurt_by.has(ally.id) and t - float(h.hurt_by[ally.id]) < 4.0:
				h.hurt_by[u.id] = t

func _add_zone(u: Unit, slot: int, p: Vector2, r: float, at: float, burst: bool, follow: bool) -> Zone:
	var z := Zone.new()
	z.id = next_id
	next_id += 1
	z.src = u
	z.team = u.team
	z.pos = p
	z.radius = r
	z.slot = slot
	z.born = t
	z.at = at
	z.burst = burst
	z.follow = follow
	zones.append(z)
	return z

func _hittable(team: int, p: Vector2, r: float) -> Array[Unit]:
	var out: Array[Unit] = []
	for l: Array in [heroes, minions, monsters]:
		for v: Unit in l:
			if v.alive and v.team != team and v.pos.distance_to(p) < r + v.radius:
				out.append(v)
	return out

func _burst(u: Unit, slot: int, p: Vector2, r: float) -> void:
	var a := u.ability(slot)
	emit({"t": "burst", "u": u, "slot": slot, "pos": p, "r": r})
	var dmg := _ability_power(u, slot, "dmg") if a.has("dmg") else 0.0
	var landed := false
	for v in _hittable(u.team, p, r):
		var mult := 1.0
		if a.has("core") and v.pos.distance_to(p) <= r * a.core[0]:
			mult = a.core[1]
			_trick(u, v, "Direct hit")
		if a.has("extend") and v.stunned(t):
			v.stun_until += a.extend
			mult = 1.4
			_trick(u, v, "Ringing")
		landed = landed or v.kind == Unit.Kind.HERO
		_ability_hit(u, slot, v, dmg * mult)
		if a.has("heal_per") and v.kind == Unit.Kind.HERO:
			heal(u, u, Heroes.val(a.heal_per, u.rank(slot)), false)
	if landed and a.has("grinds") and u.hit_count % 3 < 2:
		u.hit_count += 1      # brings the every-third-attack bonus closer without wasting it
	if a.has("ally_heal"):
		var mult := 1.2 if u.has_unique("healpower") else 1.0
		for h in allies_of(u.team, p, r):
			heal(u, h, (Heroes.val(a.ally_heal, u.rank(slot)) + 0.4 * u.ap) * mult, false)
			add_effect(h, Unit.Fx.HASTE, 2.0, 0.15, u)
			_credit_help(u, h)

func _ability_hit(u: Unit, slot: int, v: Unit, dmg: float) -> void:
	var a := u.ability(slot)
	if v.kind == Unit.Kind.HERO and u.passive() == "combo":
		if float(u.combo_until.get(v.id, -1.0)) > t:
			dmg *= 1.15
			u.combo_until.erase(v.id)
		else:
			u.combo_until[v.id] = t + 4.0
	if v.kind == Unit.Kind.MINION:
		dmg *= 0.85
	if dmg > 0.0:
		damage(u, v, dmg, a.get("type", "magic"), {"slot": slot})
	if not v.alive:
		return
	if a.has("slow"):
		add_effect(v, Unit.Fx.SLOW, a.slow[1], a.slow[0], u)
	if a.has("stun"):
		add_effect(v, Unit.Fx.STUN, a.stun, 1.0, u)
	if a.has("root"):
		add_effect(v, Unit.Fx.ROOT, a.root, 1.0, u)
	if u.has_unique("chill") and v.kind == Unit.Kind.HERO:
		add_effect(v, Unit.Fx.SLOW, 1.0, 0.2, u)

func add_effect(v: Unit, kind: int, dur: float, amount: float, src: Unit) -> void:
	if v.kind == Unit.Kind.TOWER or v.kind == Unit.Kind.CORE:
		return
	if v.kind == Unit.Kind.MONSTER and (v.key == "mire" or v.key == "king") and kind in [Unit.Fx.STUN, Unit.Fx.ROOT, Unit.Fx.SLOW]:
		return
	match kind:
		Unit.Fx.STUN:
			v.stun_until = maxf(v.stun_until, t + dur)
			emit({"t": "stun", "u": v, "dur": dur})
		Unit.Fx.ROOT:
			v.root_until = maxf(v.root_until, t + dur)
			emit({"t": "root", "u": v, "dur": dur})
		_:
			if kind == Unit.Fx.DOT:
				for e in v.effects:
					if e.kind == Unit.Fx.DOT and e.src == src:
						e.until = t + dur
						return
			var e2 := Unit.Effect.new()
			e2.kind = kind
			e2.until = t + dur
			e2.amount = amount
			e2.src = src
			e2.born = t
			v.effects.append(e2)
			if kind == Unit.Fx.SHIELD:
				v.shield += amount

func _step_dash(u: Unit) -> void:
	var a := u.ability(u.dash_slot)
	var step := minf(u.dash_left, float(a.speed) * DT)
	var np := u.pos + u.dash_dir * step
	u.dash_left -= step
	if not map.walkable(np):
		# Dashes may cross thin walls if there is ground on the other side.
		var far := u.pos + u.dash_dir * (u.dash_left + step)
		if map.walkable(far) and u.dash_left < 4.0:
			np = u.pos + u.dash_dir * step
		else:
			u.dash_left = 0.0
			np = u.pos
	u.pos = np
	u.facing = u.dash_dir
	var w: float = a.get("width", 0.0)
	if w > 0.0 and a.has("dmg"):
		for v in _hittable(u.team, u.pos, w):
			if u.dash_hit.has(v.id):
				continue
			u.dash_hit.append(v.id)
			_ability_hit(u, u.dash_slot, v, _ability_power(u, u.dash_slot, "dmg"))
			if a.get("stop", false) and v.kind == Unit.Kind.HERO:
				u.dash_left = 0.0
				break
	if u.dash_left <= 0.001:
		u.dash_left = 0.0
		u.pos = map.clamp_walk(u.pos)
		_after_dash(u)

## Orders given during a dash start when it ends; a walk from before it is forgotten.
func _after_dash(u: Unit) -> void:
	if u.order_at >= u.dash_at and u.order in [Unit.Order.MOVE, Unit.Order.AMOVE]:
		_path_to(u, u.goal, false)
	else:
		u.goal = u.pos

var _fresh: Array[Shot] = []      # shots created while the list is being walked; they join on the next step

## A shot that passes through the heart of its owner's growing crystal fans out and flies on.
func _refract(s: Shot, a: Vector2, b: Vector2) -> void:
	var ab := s.src.ability(s.slot)
	if s.split or not ab.has("prism"):
		return
	for z in zones:
		if z.src == s.src and z.slot == ab.prism and z.burst and z.pos.distance_to(Geometry2D.get_closest_point_to_segment(z.pos, a, b)) < 1.4:
			s.split = true
			s.left += 3.0
			s.damage *= 1.25
			for turn: float in [-0.24, 0.24]:
				var c := Shot.new()
				c.id = next_id
				next_id += 1
				c.src = s.src
				c.team = s.team
				c.pos = b
				c.dir = s.dir.rotated(turn)
				c.speed = s.speed
				c.width = s.width
				c.left = s.left
				c.slot = s.slot
				c.damage = s.damage
				c.born = t
				c.split = true
				c.hit = s.hit         # one hit per target, however many shards reach it
				_fresh.append(c)
			emit({"t": "refract", "u": s.src, "pos": z.pos, "slot": s.slot})
			return

func _update_shots() -> void:
	var any_dead := false
	if not _fresh.is_empty():
		shots.append_array(_fresh)
		_fresh.clear()
	for s in shots:
		var step := s.speed * DT
		if s.homing != null:
			if not s.homing.alive:
				s.dead = true
				any_dead = true
				continue
			var d := s.homing.pos - s.pos
			if d.length() <= step + 0.2:
				s.dead = true
				any_dead = true
				_attack_hit(s.src, s.homing, s.damage, s.crit, s.empowered)
			else:
				s.dir = d.normalized()
				s.pos += s.dir * step
			continue
		var a := s.pos
		var b := s.pos + s.dir * step
		s.pos = b
		s.left -= step
		_refract(s, a, b)
		for l: Array in [heroes, minions, monsters]:
			for v: Unit in l:
				if not v.alive or v.team == s.team:
					continue
				var r := s.width + v.radius
				if absf(v.pos.x - b.x) > r + step or absf(v.pos.y - b.y) > r + step or s.hit.has(v.id):
					continue
				if v.pos.distance_to(Geometry2D.get_closest_point_to_segment(v.pos, a, b)) < r:
					s.hit.append(v.id)
					_ability_hit(s.src, s.slot, v, s.damage)
					emit({"t": "impact", "pos": v.pos, "u": s.src, "slot": s.slot})
					if not s.pierce:
						s.dead = true
						break
			if s.dead:
				break
		if s.left <= 0.0:
			s.dead = true
		any_dead = any_dead or s.dead
	if any_dead:
		shots = shots.filter(func(x: Shot) -> bool: return not x.dead)

func _update_zones() -> void:
	var any_dead := false
	for z in zones:
		if z.follow:
			if not z.src.alive:
				z.dead = true
				any_dead = true
				continue
			z.pos = z.src.pos
		if z.burst:
			if t >= z.at:
				z.dead = true
				any_dead = true
				_burst(z.src, z.slot, z.pos, z.radius)
		else:
			if t >= z.next_tick:
				z.next_tick += 0.5
				var dps := _ability_power(z.src, z.slot, "dps")
				for v in _hittable(z.team, z.pos, z.radius):
					_ability_hit(z.src, z.slot, v, dps * 0.5)
			if t >= z.at:
				z.dead = true
				any_dead = true
	if any_dead:
		zones = zones.filter(func(x: Zone) -> bool: return not x.dead)

# ---------------------------------------------------------------- damage, death, rewards

func mitigation(src: Unit, dst: Unit, type: String) -> float:
	if type == "true":
		return 1.0
	var r := dst.armor if type == "phys" else dst.mr
	if dst.kind == Unit.Kind.HERO:
		for h in heroes:
			if h.alive and h.team == dst.team and h.key == "osk" and h.pos.distance_to(dst.pos) < 7.0:
				r += 12.0
				break
	if src != null:
		r *= 1.0 - (src.apen if type == "phys" else src.mpen)
	return 100.0 / (100.0 + maxf(0.0, r))

func damage(src: Unit, dst: Unit, amount: float, type: String, info: Dictionary) -> float:
	if not dst.alive or amount <= 0.0 or protected(dst):
		return 0.0
	amount *= mitigation(src, dst, type)
	var structure := dst.kind == Unit.Kind.TOWER or dst.kind == Unit.Kind.CORE
	if src != null:
		if src.kind == Unit.Kind.HERO:
			if src.passive() == "execute" and dst.hp_frac() < 0.45:
				amount *= 1.14
			if dst.kind == Unit.Kind.MONSTER and src.role == "jungle":
				amount *= 1.35
			if structure and not _minions_near(src.team, dst.pos, TOWER_RANGE + 1.0):
				amount *= 0.35
		elif src.kind == Unit.Kind.MINION:
			if dst.kind == Unit.Kind.HERO:
				amount *= 0.65
			elif dst.kind == Unit.Kind.MINION:
				amount *= minion_pace
			elif structure:
				amount *= 1.0 if not src.empowered else 1.7
		elif src.kind == Unit.Kind.TOWER:
			if dst.kind == Unit.Kind.MINION:
				amount = dst.max_hp * {"melee": 0.45, "ranged": 0.7, "siege": 0.14}[dst.key]
			elif dst.kind == Unit.Kind.HERO:
				amount *= 1.0 + 0.4 * minf(src.heat, 3)
	# Shields soak first
	var left := amount
	if dst.shield > 0.0:
		for e in dst.effects:
			if e.kind == Unit.Fx.SHIELD and left > 0.0:
				var soak := minf(e.amount, left)
				e.amount -= soak
				left -= soak
				dst.shield -= soak
				if e.catch_slot >= 0 and src != null and src.kind == Unit.Kind.HERO and not info.has("dot"):
					if t - e.born <= CATCH:
						_caught(e, src)
					e.catch_slot = -1
	dst.hp -= left
	dst.last_hurt = t
	dst.dmg_rate += left * 1.05
	if dst.recall_end > 0.0:
		dst.recall_end = -1.0
	if src != null:
		if dst.kind == Unit.Kind.HERO:
			dst.last_combat = t
			if src.kind == Unit.Kind.HERO:
				dst.hurt_by[src.id] = t
				src.last_combat = t
				src.last_hero_hit = t
				src.dmg_heroes += amount
				_call_for_help(src, dst)
			if dst.passive() == "laststand" and t >= dst.passive_ready and dst.hp < dst.max_hp * 0.35 and dst.hp > 0.0:
				dst.passive_ready = t + 70.0
				add_effect(dst, Unit.Fx.SHIELD, 4.0, dst.max_hp * 0.18, dst)
		elif dst.kind == Unit.Kind.MONSTER:
			if dst.target == null or not dst.target.alive:
				dst.target = src
			if src.kind == Unit.Kind.HERO:
				src.last_combat = t
				if src.role == "jungle" and not info.has("dot"):
					heal(src, src, amount * 0.09, true)
		if src.kind == Unit.Kind.HERO:
			src.reveal_until = maxf(src.reveal_until, t + 0.8)
	emit({"t": "dmg", "v": dst, "u": src, "amount": amount, "type": type, "crit": info.get("crit", false), "slot": info.get("slot", -1)})
	if dst.hp <= 0.0:
		_kill(src, dst)
	return amount

## A perfectly timed shield dazzles the attacker and gives back half of the ability's remaining cooldown.
func _caught(e: Unit.Effect, attacker: Unit) -> void:
	var u := e.src
	add_effect(attacker, Unit.Fx.SLOW, 1.25, 0.35, u)
	u.cd[e.catch_slot] = t + maxf(0.0, u.cd[e.catch_slot] - t) * 0.5
	_trick(u, attacker, "Caught")

func _minions_near(team: int, p: Vector2, r: float) -> bool:
	for m in minions:
		if m.alive and m.team == team and m.pos.distance_to(p) < r:
			return true
	return false

## Hitting an enemy hero makes nearby enemy towers and minions turn on the attacker.
func _call_for_help(attacker: Unit, victim: Unit) -> void:
	for s in structures:
		if s.alive and s.team == victim.team and s.kind == Unit.Kind.TOWER and s.pos.distance_to(attacker.pos) < TOWER_RANGE and s.pos.distance_to(victim.pos) < TOWER_RANGE + 2.0:
			if s.target == null or s.target.kind != Unit.Kind.HERO:
				s.target = attacker
				s.heat = 0
	for l in 3:
		for m: Unit in lane_minions[l][victim.team]:
			if m.alive and m.pos.distance_to(attacker.pos) < 6.0 and m.pos.distance_to(victim.pos) < 8.0:
				if m.target == null or m.target.kind != Unit.Kind.HERO:
					m.target = attacker
					m.next_scan = t + 1.6

func heal(src: Unit, dst: Unit, amount: float, quiet: bool) -> void:
	if not dst.alive or amount <= 0.0:
		return
	var before := dst.hp
	dst.hp = minf(dst.max_hp, dst.hp + amount)
	if not quiet and dst.hp - before > 1.0:
		emit({"t": "heal", "v": dst, "u": src, "amount": dst.hp - before})

func _gain_gold(u: Unit, g: float) -> void:
	u.gold += g
	u.gold_earned += g

func gain_xp(u: Unit, x: float) -> void:
	if u.level >= MAX_LEVEL:
		return
	u.xp += x
	while u.level < MAX_LEVEL and u.xp >= xp_needed(u.level):
		u.xp -= xp_needed(u.level)
		u.level += 1
		u.points += 1
		recalc(u)
		emit({"t": "level", "u": u})

func _share_xp(team: int, p: Vector2, amount: float, include_dead_range := XP_RANGE) -> void:
	var near := allies_of(team, p, include_dead_range)
	if near.is_empty():
		return
	var split: float = [1.0, 1.0, 0.68, 0.49, 0.38, 0.31][near.size()]
	var each := amount * split
	for h in near:
		gain_xp(h, each)

func _kill(killer: Unit, v: Unit) -> void:
	v.hp = 0.0
	v.alive = false
	v.effects.clear()
	v.shield = 0.0
	v.target = null
	v.windup_target = null
	v.cast_slot = -1
	v.next_slot = -1
	v.dash_left = 0.0
	v.recall_end = -1.0
	match v.kind:
		Unit.Kind.MINION:
			by_id.erase(v.id)
			_share_xp(1 - v.team, v.pos, v.xp_value)
			if killer and killer.kind == Unit.Kind.HERO:
				killer.cs += 1
				_gain_gold(killer, v.bounty)
				emit({"t": "gold", "u": killer, "amount": v.bounty, "pos": v.pos})
			emit({"t": "die", "v": v})
		Unit.Kind.MONSTER:
			by_id.erase(v.id)
			_monster_down(killer, v)
			emit({"t": "die", "v": v})
		Unit.Kind.HERO:
			_hero_down(killer, v)
		Unit.Kind.TOWER:
			towers_down[v.team] += 1
			if v.tier == 2:
				gate_open[v.team][v.lane] = true
			for h in heroes:
				if h.team != v.team:
					_gain_gold(h, v.bounty)
			if killer and killer.kind == Unit.Kind.HERO:
				_gain_gold(killer, 150)
			_refresh_danger()
			emit({"t": "tower", "v": v, "u": killer})
		Unit.Kind.CORE:
			winner = 1 - v.team
			emit({"t": "win", "team": winner})

func _hero_down(killer: Unit, v: Unit) -> void:
	v.deaths += 1
	v.respawn_at = t + 6.0 + v.level * 1.9 + maxf(0.0, (t - 900.0) / 60.0)
	v.path.clear()
	v.order = Unit.Order.IDLE
	var scorer: Unit = killer if killer and killer.kind == Unit.Kind.HERO else null
	var helpers: Array[Unit] = []
	var latest := -1.0
	for id: int in v.hurt_by:
		var when: float = v.hurt_by[id]
		if t - when < 10.0:
			helpers.append(by_id[id])
			if scorer == null or ((killer == null or killer.kind != Unit.Kind.HERO) and when > latest):
				scorer = by_id[id]
				latest = when
	v.hurt_by.clear()
	var enemy := 1 - v.team
	if scorer:
		team_kills[enemy] += 1
		scorer.kills += 1
		scorer.streak += 1
		var worth := 300.0 + (minf(v.streak, 7) * 90.0 if v.streak >= 2 else 0.0)
		# Repeatedly dying without kills makes a hero worth less, which softens snowballs.
		if v.streak == 0:
			worth *= maxf(0.45, 1.0 - 0.09 * maxf(0.0, v.deaths - v.kills - 2.0))
		if not first_blood:
			first_blood = true
			worth += 100.0
		_gain_gold(scorer, worth)
		helpers.erase(scorer)
		for h in helpers:
			h.assists += 1
			_gain_gold(h, 160.0 / helpers.size() + 40.0)
		emit({"t": "gold", "u": scorer, "amount": worth, "pos": v.pos})
	_share_xp(enemy, v.pos, 110.0 + 42.0 * v.level, 18.0)
	emit({"t": "kill", "u": scorer, "v": v, "assists": helpers, "by": killer, "shutdown": v.streak >= 3})
	v.streak = 0

func _monster_down(killer: Unit, v: Unit) -> void:
	var c := camps[v.camp]
	c.unit = null
	var team := killer.team if killer and killer.team < 2 else -1
	if v.key == "mire":
		c.at = t + MIRE_RESPAWN
	elif v.key == "king":
		c.at = t + KING_RESPAWN
	else:
		c.at = t + CAMP_RESPAWN
	if team < 0:
		return
	if v.key == "mire" or v.key == "king":
		if v.key == "mire":
			mire_stacks[team] += 1
		else:
			king_until[team] = t + KING_BUFF
		for h in heroes:
			if h.team == team:
				_gain_gold(h, 100.0 if v.key == "mire" else 250.0)
				gain_xp(h, 120.0 if v.key == "mire" else 300.0)
				recalc(h)
		emit({"t": "objective", "key": v.key, "team": team, "u": killer})
	else:
		if killer.kind == Unit.Kind.HERO:
			killer.cs += 3
			_gain_gold(killer, v.bounty)
			emit({"t": "gold", "u": killer, "amount": v.bounty, "pos": v.pos})
		_share_xp(team, v.pos, v.xp_value)

func _respawn(u: Unit) -> void:
	u.alive = true
	u.pos = map.clamp_walk(GameMap.FOUNTAIN[u.team])
	u.prev = u.pos
	u.goal = u.pos
	u.stun_until = -1.0
	u.root_until = -1.0
	recalc(u)
	u.hp = u.max_hp
	u.mana = u.max_mana
	emit({"t": "respawn", "u": u})

# ---------------------------------------------------------------- minions, monsters, towers

func _spawn_wave() -> void:
	wave_no += 1
	var age := t / 90.0
	for team in 2:
		for lane in 3:
			var types := ["melee", "melee", "melee", "ranged", "ranged", "ranged"]
			if wave_no % 3 == 0 or t > 1200.0:
				types.insert(3, "siege")
			var strong: bool = gate_open[1 - team][lane]
			var king: bool = t < king_until[team]
			for i in types.size():
				var s := 6.0 - i * 1.3
				var length := map.lane_len[lane]
				var p := map.lane_point(lane, maxf(0.0, s) if team == 0 else length - maxf(0.0, s))
				var m := _new_unit(Unit.Kind.MINION, team, p + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8)))
				var ty: String = types[i]
				m.key = ty
				m.lane = lane
				m.max_hp = {"melee": 460.0 + 24.0 * age, "ranged": 290.0 + 13.0 * age, "siege": 880.0 + 55.0 * age}[ty]
				m.ad = {"melee": 12.0 + 0.9 * age, "ranged": 22.0 + 1.6 * age, "siege": 38.0 + 2.2 * age}[ty]
				m.atk_range = {"melee": 1.3, "ranged": 5.2, "siege": 5.8}[ty]
				m.aspd = {"melee": 1.0, "ranged": 0.67, "siege": 0.8}[ty]
				m.bounty = {"melee": 21.0, "ranged": 15.0, "siege": 58.0}[ty] + age * 0.35
				m.xp_value = {"melee": 62.0, "ranged": 32.0, "siege": 92.0}[ty]
				m.radius = 0.6 if ty == "siege" else 0.4
				m.sight = 9.5
				m.ms = 3.2
				if strong or king:
					m.empowered = true
					var k := 1.45 if (strong and king) else 1.25
					m.max_hp *= k
					m.ad *= k
				m.hp = m.max_hp
				m.aspd_now = m.aspd
				m.next_scan = t + rng.randf() * 0.3
				m.vis_mask = 1 << team
				minions.append(m)
				lane_minions[lane][team].append(m)

func _update_minion(m: Unit) -> void:
	_status(m)
	if not m.alive or m.stunned(t):
		m.windup_target = null
		return
	if m.windup_target != null:
		if t >= m.windup_end:
			_release_attack(m)
		return
	if m.target != null and (not m.target.alive or not sees(m.team, m.target) or m.pos.distance_to(m.target.pos) > 8.5):
		m.target = null
	if t >= m.next_scan:
		m.next_scan = t + 0.3
		if m.target == null or m.target.kind != Unit.Kind.MINION:
			m.target = _minion_target(m)
	if m.target != null:
		var d := m.target.pos - m.pos
		var l := d.length()
		if l <= attack_reach(m, m.target):
			if t >= m.atk_ready:
				_start_attack(m, m.target)
			return
		if not m.rooted(t):
			_minion_walk(m, d / l)
		return
	if m.rooted(t):
		return
	var s := map.lane_s(m.lane, m.pos) if (tick + m.id) % 8 == 0 else m.lane_pos
	m.lane_pos = s
	var ahead := map.lane_point(m.lane, s + (3.0 if m.team == 0 else -3.0))
	var dir := ahead - m.pos
	if dir.length() > 0.1:
		_minion_walk(m, dir.normalized())

func _minion_walk(m: Unit, dir: Vector2) -> void:
	var np := m.pos + dir * m.ms_now * DT
	if not map.walkable(np):
		np = map.clamp_walk(np)
	m.pos = np
	m.facing = dir

func _minion_target(m: Unit) -> Unit:
	var best: Unit = null
	var bd := 6.5
	for v: Unit in lane_minions[m.lane][1 - m.team]:
		if v.alive:
			var d := m.pos.distance_to(v.pos)
			if d < bd:
				bd = d
				best = v
	if best:
		return best
	for s in structures:
		if s.alive and s.team != m.team and m.pos.distance_to(s.pos) < 7.5 and not protected(s):
			return s
	bd = 5.5
	for h in heroes:
		if h.alive and h.team != m.team and sees(m.team, h):
			var d := m.pos.distance_to(h.pos)
			if d < bd:
				bd = d
				best = h
	return best

func _separate() -> void:
	for l in 3:
		var all: Array = lane_minions[l][0] + lane_minions[l][1]
		var n := all.size()
		for i in n:
			var a: Unit = all[i]
			if not a.alive:
				continue
			for j in range(i + 1, n):
				var b: Unit = all[j]
				var dx := a.pos.x - b.pos.x
				if dx > 0.9 or dx < -0.9:
					continue
				var dy := a.pos.y - b.pos.y
				if dy > 0.9 or dy < -0.9 or not b.alive:
					continue
				var dist := sqrt(dx * dx + dy * dy)
				var need := a.radius + b.radius
				if dist < need:
					var push := (need - dist) * 0.35
					var dir := Vector2(dx, dy) / dist if dist > 0.01 else Vector2.RIGHT.rotated(a.id)
					var pa := a.pos + dir * push
					var pb := b.pos - dir * push
					if map.walkable(pa):
						a.pos = pa
					if map.walkable(pb):
						b.pos = pb
	for i in heroes.size():
		var a := heroes[i]
		if not a.alive or a.dash_left > 0.0:
			continue
		for s in structures:
			if s.alive and a.pos.distance_to(s.pos) < s.radius + 0.4:
				a.pos = map.clamp_walk(s.pos + (a.pos - s.pos + Vector2(0.01, 0)).normalized() * (s.radius + 0.45))
		for j in range(i + 1, heroes.size()):
			var b := heroes[j]
			if b.alive and b.dash_left <= 0.0:
				var d := a.pos - b.pos
				var l2 := d.length()
				if l2 < 0.8:
					var dir := d / l2 if l2 > 0.01 else Vector2.UP
					a.pos = map.clamp_walk(a.pos + dir * 0.12)
					b.pos = map.clamp_walk(b.pos - dir * 0.12)

func _update_camps() -> void:
	if tick % 30 != 0:
		return
	for i in camps.size():
		var c := camps[i]
		if c.unit == null and t >= c.at:
			var m := _new_unit(Unit.Kind.MONSTER, 2, map.clamp_walk(c.pos))
			var age := t / 60.0
			m.key = c.type
			m.camp = i
			m.home = m.pos
			match m.key:
				"mire":
					m.name = "Mother Mire"
					m.max_hp = 3600 + 210 * age
					m.ad = 95 + 5 * age
					m.radius = 1.6
					m.armor = 25
					m.mr = 25
					m.atk_range = 2.6
				"king":
					m.name = "The Unlit King"
					m.max_hp = 5600 + 210 * age
					m.ad = 190 + 7 * age
					m.radius = 1.9
					m.armor = 60
					m.mr = 50
					m.atk_range = 3.0
				"boar":
					m.max_hp = 1050 + 70 * age
					m.ad = 58 + 3.2 * age
					m.bounty = 92 + age
					m.xp_value = 235 + 7 * age
					m.radius = 0.9
				"toad":
					m.max_hp = 900 + 60 * age
					m.ad = 50 + 2.8 * age
					m.bounty = 80 + age
					m.xp_value = 205 + 7 * age
					m.radius = 0.8
				"shell":
					m.max_hp = 1150 + 75 * age
					m.ad = 42 + 2.5 * age
					m.armor = 30
					m.bounty = 86 + age
					m.xp_value = 220 + 7 * age
					m.radius = 0.9
			m.hp = m.max_hp
			m.aspd = 0.65
			m.aspd_now = 0.65
			m.ms = 3.6
			m.sight = 0
			m.vis_mask = 0
			c.unit = m
			monsters.append(m)
			if m.key == "mire" or m.key == "king":
				emit({"t": "spawn", "key": m.key})

func _update_monster(m: Unit) -> void:
	_status(m)
	if not m.alive or m.stunned(t):
		m.windup_target = null
		return
	if m.windup_target != null:
		if t >= m.windup_end:
			_release_attack(m)
			if m.key == "king":
				for h in heroes:
					if h.alive and h.pos.distance_to(m.pos) < 5.0:
						damage(m, h, m.ad * 0.25, "magic", {})
		return
	var leash := 9.0
	if m.target != null and (not m.target.alive or m.target.pos.distance_to(m.home) > leash):
		m.target = null
		for h in heroes:
			if h.alive and h.pos.distance_to(m.pos) < 5.0 and h.last_combat > t - 2.0 and h.pos.distance_to(m.home) < leash:
				m.target = h
	if m.target == null:
		var d := m.home - m.pos
		if d.length() > 0.3:
			m.pos = map.clamp_walk(m.pos + d.normalized() * m.ms_now * DT)
			m.facing = d.normalized()
		if m.hp < m.max_hp and t - m.last_hurt > 2.0:
			m.hp = minf(m.max_hp, m.hp + m.max_hp * 0.12 * DT)
		return
	var to := m.target.pos - m.pos
	var l := to.length()
	if l <= attack_reach(m, m.target):
		if t >= m.atk_ready:
			_start_attack(m, m.target)
	elif not m.rooted(t):
		m.pos = map.clamp_walk(m.pos + to / l * m.ms_now * DT)
		m.facing = to / l

func _update_structure(s: Unit) -> void:
	if tick % 30 == 0 and s.kind == Unit.Kind.CORE and t - s.last_hurt > 8.0:
		s.hp = minf(s.max_hp, s.hp + s.hreg)
	s.dmg_rate *= 0.965
	if s.kind == Unit.Kind.CORE:
		return
	if s.windup_target != null:
		if t >= s.windup_end:
			if s.windup_target.kind == Unit.Kind.HERO:
				_release_attack(s)
				s.heat += 1
			else:
				_release_attack(s)
		return
	if s.target != null and (not s.target.alive or s.target.pos.distance_to(s.pos) > TOWER_RANGE + s.target.radius or not sees(s.team, s.target)):
		s.target = null
		s.heat = 0
	if s.target == null and t >= s.next_scan:
		s.next_scan = t + 0.2
		var bd := TOWER_RANGE
		for m in minions:
			if m.alive and m.team != s.team:
				var d := m.pos.distance_to(s.pos)
				if d < bd:
					bd = d
					s.target = m
		if s.target == null:
			for h in heroes:
				if h.alive and h.team != s.team:
					var d := h.pos.distance_to(s.pos)
					if d < bd:
						bd = d
						s.target = h
	if s.target != null and t >= s.atk_ready:
		_start_attack(s, s.target)

# ---------------------------------------------------------------- vision

func _update_lanterns(dt: float) -> void:
	for i in lanterns.size():
		var l := lanterns[i]
		if l.team >= 0 and t >= l.until:
			l.team = -1
			emit({"t": "lantern_out", "i": i})
		var near := [null, null]
		for h in heroes:
			if h.alive and h.pos.distance_to(l.pos) < 2.4:
				near[h.team] = h
		var who := -1
		if near[0] and not near[1]:
			who = 0
		elif near[1] and not near[0]:
			who = 1
		if who >= 0 and (l.team != who or l.until - t < LANTERN_BURN * 0.5):
			if l.by != who:
				l.by = who
				l.progress = 0.0
			l.progress += dt
			if l.progress >= LANTERN_TIME:
				l.team = who
				l.until = t + LANTERN_BURN
				l.progress = 0.0
				_gain_gold(near[who], 20.0)
				gain_xp(near[who], 25.0)
				emit({"t": "lantern", "i": i, "team": who, "u": near[who]})
		else:
			l.progress = maxf(0.0, float(l.progress) - dt)

func _update_vision(team: int) -> void:
	var bit := 1 << team
	var eyes: Array[Unit] = []
	for h in heroes:
		if h.team == team and h.alive:
			eyes.append(h)
	for s in structures:
		if s.team == team and s.alive:
			eyes.append(s)
	# One or two minions per clump are enough to light up a wave.
	for l in 3:
		var arr: Array = lane_minions[l][team]
		var last := Vector2(-99, -99)
		for m: Unit in arr:
			if m.alive and m.pos.distance_squared_to(last) > 4.0:
				eyes.append(m)
				last = m.pos
	for lst: Array in [heroes, minions, monsters]:
		for v: Unit in lst:
			if not v.alive or v.team == team:
				continue
			var seen := t < v.reveal_until and _near_any(eyes, v.pos, 14.0)
			if not seen:
				seen = point_visible(team, v.pos, eyes)
			if seen:
				v.vis_mask |= bit
			else:
				v.vis_mask &= ~bit

func _near_any(eyes: Array[Unit], p: Vector2, r: float) -> bool:
	for e in eyes:
		if e.pos.distance_to(p) < r:
			return true
	return false

func point_visible(team: int, p: Vector2, eyes: Array[Unit]) -> bool:
	var patch := map.reed_at(p)
	for e in eyes:
		var d := e.pos.distance_squared_to(p)
		if d > e.sight * e.sight:
			continue
		if patch != 0 and map.reed_at(e.pos) != patch and d > 2.0:
			continue
		if d < 4.0 or map.clear_line(e.pos, p):
			return true
	if patch == 0:
		for l in lanterns:
			if l.team == team and p.distance_to(l.pos) < LANTERN_SIGHT and map.clear_line(l.pos, p):
				return true
	return false
