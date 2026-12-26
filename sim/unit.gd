class_name Unit extends RefCounted
## Anything that can be hit: heroes, minions, towers, the Great Ovens and the animals of the alleys.

enum Kind {HERO, MINION, TOWER, CORE, MONSTER}
enum Order {IDLE, MOVE, ATTACK, AMOVE}
enum Fx {SLOW, STUN, ROOT, SHIELD, HASTE, ASPD, DOT, EMPOWER, REVEAL}

class Effect:
	var kind: int
	var until: float
	var amount: float
	var src: Unit
	var born := 0.0
	var catch_slot := -1       # ability slot of a shield that rewards perfect timing, -1 once used or not special

## What the minions of one wave share: how far along the march they are on average.
class Wave:
	var loose := false             # touched the enemy; no more marching in step
	var beat := INF                # distance covered beyond what the time explains; equal for all when in step

	## Takes in one minion's own beat and answers how fast it should walk to keep its place.
	func dress(own: float) -> float:
		if loose:
			return 1.0
		beat = own if beat == INF else lerpf(beat, own, 0.15)
		return clampf(1.0 + 0.6 * (beat - own), 0.75, 1.25)

var id := 0
var kind := Kind.MINION
var team := 0
var key := ""            # hero key, minion type, camp type or tower tier
var pos := Vector2.ZERO
var prev := Vector2.ZERO
var vel := Vector2.ZERO
var facing := Vector2.RIGHT
var radius := 0.5
var alive := true
var vis_mask := 3        # bit per team that currently sees this unit
var reveal_until := -1.0

var hp := 100.0
var max_hp := 100.0
var mana := 0.0
var max_mana := 0.0
var hreg := 0.0
var mreg := 0.0
var ad := 10.0
var ap := 0.0
var armor := 0.0
var mr := 0.0
var aspd := 0.7
var ms := 3.3
var atk_range := 1.6
var crit := 0.0
var lifesteal := 0.0
var haste := 0.0
var apen := 0.0
var mpen := 0.0
var sight := 12.0
var uniques: Array = []

# Live values after temporary effects
var ms_now := 3.3
var aspd_now := 0.7
var shield := 0.0
var stun_until := -1.0
var root_until := -1.0
var effects: Array[Effect] = []

# Orders and attacks
var order := Order.IDLE
var path := PackedVector2Array()
var path_i := 0
var goal := Vector2.ZERO
var target: Unit = null
var repath_at := 0.0
var atk_ready := 0.0
var windup_end := -1.0
var windup_target: Unit = null
var next_scan := 0.0

# Finding a way past others
var near: Array[Unit] = []     # who is close, renewed a few times a second
var touch: Array[Unit] = []    # those of them within arm's reach
var way := Vector2.ZERO        # direction of walking while going around someone, otherwise zero
var side := 0.0                # which way round the last obstacle: -1 or 1
var side_until := -1.0
var look_at := 0.0             # when to look out for obstacles again
var jam := 0.0                 # seconds spent getting nowhere
var squeeze_until := -1.0      # until then, push through a crowd

# Being thrown
var push := Vector2.ZERO       # distance still to go
var push_until := -1.0

# Casting and dashing (heroes)
var cast_end := -1.0
var cast_slot := -1
var cast_aim := Vector2.ZERO
var cast_target: Unit = null
var dash_left := 0.0
var dash_dir := Vector2.ZERO
var dash_slot := -1
var dash_hit: Array[int] = []
var dash_over := false         # this dash clears walls; otherwise it slides along them
var recall_end := -1.0
var dash_at := -1.0            # when the current dash began
var order_at := -1.0           # when the current order was given; a dash forgets older orders
var swung_at := -9.0           # when the last swing landed, until a quickstep uses it up
var cast_dash := false         # the ability being cast was started during a dash

# A key pressed slightly early waits here until the hero is free
var next_slot := -1
var next_aim := Vector2.ZERO
var next_target: Unit = null
var next_until := -1.0

# Hero progress
var name := ""
var level := 1
var xp := 0.0
var gold := 0.0
var gold_earned := 0.0
var items: Array[String] = []
var bag: Array[String] = []        # ingredients on the way to the oven, see World.FOOD
var ranks: Array[int] = [0, 0, 0, 0]
var points := 1
var toppings: Array = [[], [], [], []]      # what is on each ability, see Toppings
var picks := 0                 # toppings still to be chosen
var offered: Array = []        # [topping, slot] three times
var topped: Array = [{}, {}, {}, {}]        # abilities whose numbers a topping changed
var cd: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var cd_max: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var kills := 0
var deaths := 0
var assists := 0
var cs := 0
var streak := 0
var dmg_heroes := 0.0
var respawn_at := 0.0
var hail := -1                 # which water taxi they are walking to
var boat := -1                 # which one they sit in
var ledger: Array = []          # what was bought and sold since coming home: [items before, items after, gold spent]
var inside: Unit = null        # in whose mouth they are: out of sight, out of reach, and out of action
var inside_until := -1.0
var inside_slot := -1          # the ability that put them there
var drop_from := Vector2.ZERO   # Pelejo between two branches: then `inside` is himself
var drop_to := Vector2.ZERO
var drop_since := -1.0
var holds: Unit = null         # and the other way round
var still_at := Vector2.ZERO   # Kapi: where he stands and since when. After two seconds nobody believes in him
var still_since := 0.0
var unseen := false
var ambush := -1.0             # until then the first hero he hits takes more
var paper := -1.0              # until then he reads the paper and nobody can pick him out
var bare := -1.0               # until then the coat is off
var charmed := -1.0            # until when they are on their way to a dance (only to call it by its name)
var wet := false               # Bufeo with his feet in water: the next ability is free and hits harder
var soaked := [false, false, false, false]      # which of them were cast like that
var brick := false            # what the man with the coat had in the parcel
var pizza := false            # carries a hot box to whoever ordered
var coffee_at := 0.0           # when they may have another
var hurt_by: Dictionary = {}   # hero id -> time of last damage, for assists
var last_combat := -99.0
var fresh_until := -1.0         # rested: quick feet on the way back from home, until then or until the first blow
var last_hurt := -99.0
var last_hero_hit := -99.0     # last time this hero damaged an enemy hero
var is_player := false
var role := ""

# Passive bookkeeping
var hit_count := 0
var passive_ready := 0.0
var spellblade := false
var jinx_until := -9.0        # deals less damage until then
var breath_until := -9.0      # heals less until then
var frost_ready := 0.0        # when what they carry works again, by item
var sheet_ready := 0.0
var leftovers_ready := 0.0
var again_ready := 0.0
var strings := 0
var tempo := 0                # quick attacks in a row
var tempo_until := -9.0
var combo_until: Dictionary = {}

# Minions, monsters and towers
var lane := -1
var lane_pos := 0.0
var march_at := 0.0            # when to look along the road again
var wave: Wave = null
var file := 0.0                # place in the ranks: to the side, and behind the front
var row := 0.0
var pace := 1.0
var empowered := false
var home := Vector2.ZERO
var camp := -1
var tier := 0
var heat := 0                  # consecutive tower shots on heroes
var bounty := 0.0
var xp_value := 0.0
var dmg_rate := 0.0            # smoothed incoming damage per second, used for last-hit timing

func has_unique(u: String) -> bool:
	return uniques.has(u)

func passive() -> String:
	return Heroes.DB[key].passive.id if kind == Kind.HERO else ""

func stunned(t: float) -> bool:
	return t < stun_until

func rooted(t: float) -> bool:
	return t < root_until or t < stun_until

func casting() -> bool:
	return cast_slot >= 0

func busy() -> bool:
	return cast_slot >= 0 or dash_left > 0.0 or windup_target != null

## How long a swing takes to land. Moving before that breaks it off; moving after it costs nothing.
func windup() -> float:
	return minf(0.28, 0.20 / maxf(0.1, aspd_now)) if kind == Kind.HERO else minf(0.32, 0.24 / maxf(0.1, aspd_now))

func ability(slot: int) -> Dictionary:
	return topped[slot] if slot < 4 and not topped[slot].is_empty() else Heroes.ability(key, slot)

func rank(slot: int) -> int:
	return 1 if slot >= 4 else ranks[slot]

func mana_cost(slot: int) -> float:
	return 0.0 if wet and slot < 4 else Heroes.val(ability(slot).mana, rank(slot))

func ready(slot: int, t: float) -> bool:
	return rank(slot) > 0 and t >= cd[slot] and mana >= mana_cost(slot)

func ability_damage(slot: int) -> float:
	var a := ability(slot)
	var r := rank(slot)
	if r == 0:
		return 0.0
	var scale: float = ad * a.get("ad", 0.0) + ap * a.get("ap", 0.0) + max_hp * a.get("hp", 0.0)
	if a.has("dps"):
		return (Heroes.val(a.dps, r) + scale) * a.dur * 0.6
	if a.has("dmg"):
		return Heroes.val(a.dmg, r) + scale
	if a.has("empower"):
		return Heroes.val(a.empower, r) + ad * a.empower_ad
	return 0.0

func can_rank(slot: int) -> bool:
	if points <= 0 or slot > 3:
		return false
	if slot == 3:
		return ranks[3] < 3 and level >= [6, 11, 16][ranks[3]]
	return ranks[slot] < 5 and ranks[slot] < ceili(level / 2.0)

func has_effect(k: int) -> bool:
	for e in effects:
		if e.kind == k:
			return true
	return false

func hp_frac() -> float:
	return hp / maxf(1.0, max_hp)

func clear_refs() -> void:
	target = null
	windup_target = null
	cast_target = null
	next_target = null
	near.clear()
	touch.clear()
	effects.clear()
