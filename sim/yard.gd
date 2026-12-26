class_name Yard
extends RefCounted
## Practice. The city with nobody in it but the player, three rivals who stand where they are put, and a friend who needs looking after.
## No kitchen hands, no scooters, no lottery, unless asked for. The world asks it once per step.

const FAR := 1.0e9
const RIVALS := ["pulcinella", "mimi", "gennaro", "fiammetta"]      # three of them: solid, light, in between; whoever is being tried out is left out
const FRIEND := ["assunta", "carmela"]
const PLACES := [Vector2(3.5, 0.0), Vector2(5.4, -1.9), Vector2(5.8, 1.9)]
const LEVELS := [1, 6, 11, 18]
const REST := 2.5                     # so long after the last blow they are whole again
const REACH := 9.0                    # how far from their place they come after somebody

var world: World
var me: Unit
var rivals: Array[Unit] = []
var friend: Unit
var spots: Dictionary = {}            # hero id -> where they belong
var free := true                      # abilities come back at once and cost nothing
var fierce := false                   # the rivals hit back
var hands := false                    # kitchen hands march
var level := 6
## The last exchange: how much, from when to when. It ends when nothing has landed for REST seconds.
var dealt := 0.0
var since := -1.0
var last := -FAR
var _sum := 0.0
var _down: Dictionary = {}

func _init(w: World, hero: String, team: int) -> void:
	world = w
	w.yard = self
	w.next_wave = FAR
	w.traffic_at = FAR
	w.first_blood = true
	w.lotto.at = FAR
	w.order.at = FAR
	w.coat.at = FAR
	w.baskets.at = FAR
	for c in w.camps:
		if c.side < 2:
			c.at = 1.0
	var way := 1.0 if team == 0 else -1.0
	var mid := w.map.lane_point(1, w.map.lane_len[1] * 0.5)
	me = _put(hero, team, mid - Vector2(5.0 * way, 0), true)
	for i in 3:
		var p: Vector2 = PLACES[i]
		rivals.append(_put(RIVALS.filter(func(k: String) -> bool: return k != hero)[i], 1 - team, mid + Vector2((p.x - 1.5) * way, p.y)))
	friend = _put(FRIEND[1] if hero == FRIEND[0] else FRIEND[0], team, mid + Vector2(-6.5 * way, 2.4))
	raise(level)

func _put(key: String, team: int, p: Vector2, player := false) -> Unit:
	var u := world.add_hero(key, team, player)
	spots[u.id] = world.map.clamp_walk(p)
	_home(u)
	return u

func _home(u: Unit) -> void:
	u.pos = spots[u.id]
	u.prev = u.pos
	u.goal = u.pos
	u.path.clear()
	u.order = Unit.Order.IDLE
	u.facing = Vector2.RIGHT if u.team == 0 else Vector2.LEFT

## Everybody to level `n`: abilities learnt in the usual order, the toppings are for the player to choose.
func raise(n: int) -> void:
	level = n
	world.emit({"t": "level", "u": me})
	for u: Unit in [me, friend] + rivals:
		_raise(u, n)

func _raise(u: Unit, n: int) -> void:
	var quiet := world.record_events         # nobody wants to hear seventeen levels at once
	world.record_events = false
	u.level = 1
	u.xp = 0.0
	u.points = 1
	u.ranks.assign([0, 0, 0, 0])
	u.toppings = [[], [], [], []]
	u.topped = [{}, {}, {}, {}]
	u.picks = 0
	u.offered = []
	while u.level < n:
		world.gain_xp(u, (world.xp_needed(u.level) - u.xp) / world.gain + 0.01)
	u.xp = 0.0
	while u.points > 0:
		var learnt := false
		for slot: int in [3, 0, 1, 2] if u.level > 2 else [0, 1, 2]:
			if u.ranks[slot] <= u.ranks.slice(0, 3).min() + 1 and world.rank_up(u, slot):
				learnt = true
				break
		if not learnt:
			break
	if u != me:
		u.picks = 0
		u.offered = []
	world.recalc(u)
	u.hp = u.max_hp
	u.mana = u.max_mana
	u.cd.assign([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	world.record_events = quiet

## Another hero in the same place, with the same level.
func swap(key: String) -> Unit:
	var old := me
	var at := old.pos if old.alive else spots[old.id] as Vector2
	world.heroes.erase(old)
	world.by_id.erase(old.id)
	world.shots.clear()
	world.zones.clear()
	old.alive = false
	for l: Array in [world.heroes, world.monsters, world.minions, world.structures]:
		for u: Unit in l:
			if u.target == old:
				u.target = null
			if u.windup_target == old:
				u.windup_target = null
			if u.cast_target == old:
				u.cast_target = null
			u.near.erase(old)
			u.touch.erase(old)
			u.hurt_by.erase(old.id)
			u.effects.clear()
	me = world.add_hero(key, old.team, true)
	spots[me.id] = spots[old.id]
	spots.erase(old.id)
	me.pos = world.map.clamp_walk(at)
	me.prev = me.pos
	me.goal = me.pos
	me.facing = old.facing
	old.clear_refs()
	_raise(me, level)
	_forget()
	return me

func _forget() -> void:
	dealt = 0.0
	since = -1.0
	last = -FAR
	_sum = me.dmg_heroes

func march(on: bool) -> void:
	hands = on
	world.next_wave = world.t + 0.5 if on else FAR
	if not on:
		for m in world.minions:
			m.alive = false

func think() -> void:
	var t := world.t
	if me.dmg_heroes > _sum + 0.01:
		if t - last > REST:
			since = t
			dealt = 0.0
		dealt += me.dmg_heroes - _sum
		_sum = me.dmg_heroes
		last = t
	me.gold = maxf(me.gold, 9999.0)
	me.xp = 0.0
	me.streak = 0
	if free:
		me.mana = me.max_mana
		for i in 6:
			me.cd[i] = minf(me.cd[i], t + 0.4)
	for s in world.structures:             # nobody wins here
		s.hp = s.max_hp
	for u in world.heroes:
		if not u.alive:
			u.respawn_at = minf(u.respawn_at, t + 2.0)
			_down[u.id] = true
		elif _down.has(u.id):                # they get up where they stood, not at home
			_down.erase(u.id)
			_home(u)
	if world.tick % 6 == 0:
		for u in rivals:
			_partner(u, t)
		if friend.alive and t - friend.last_hurt > REST:
			friend.hp = lerpf(friend.hp, friend.max_hp * 0.45, 0.10)
			if friend.pos.distance_to(spots[friend.id]) > 0.6 and friend.order == Unit.Order.IDLE:
				world.cmd_move(friend, spots[friend.id])

func _partner(u: Unit, t: float) -> void:
	if not u.alive:
		return
	var at: Vector2 = spots[u.id]
	if t - u.last_hurt > REST:
		u.hp = u.max_hp
		u.mana = u.max_mana
	if fierce and me.alive and me.pos.distance_to(at) < REACH:
		world.cmd_attack(u, me)
	elif u.target != null or u.pos.distance_to(at) > 0.6 and t - u.last_hurt > 1.0 and u.order == Unit.Order.IDLE:
		world.cmd_move(u, at)

func dispose() -> void:
	world = null
	me = null
	friend = null
	rivals.clear()
