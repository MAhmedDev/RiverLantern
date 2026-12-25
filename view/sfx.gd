class_name Sfx extends Node
## Everything you hear. The match view hands over each event (hear) and each frame (tick); this file decides what that sounds like.
##
## Finding a sound: "osk_r_hit" is looked for in audio/clips/ first and then in audio/, as .ogg or .wav. Several takes are numbered
## (hit_osk_1, hit_osk_2 ...) and picked at random, never the same twice running. Speech is in audio/voice/ and may be missing.
## Names: atk_<hero>, hit_<hero>, and per ability <hero>_<q|w|e|r> (cast), _fly (on its way or charging), _hit (lands).
##
## Menus: set_volume("sound" | "effects" | "voices" | "ambience" | "music", 0..1), get_volume(name), apply(settings).
## "sound" covers effects, voices and ambience together.

const PARENT := {"Sound": "Master", "Music": "Master", "Effects": "Sound", "Crowd": "Effects", "Far": "Crowd", "Voices": "Sound", "Ambience": "Sound"}
const POOL := 28                  # placed left or right
const FLAT := 8                   # straight ahead
const SLOT := ["q", "w", "e", "r"]
## Old names, and names other files may still use
const ALIAS := {"horn": "match_start", "boss": "danger_near", "gold": "last_hit", "lantern": "lantern_lit", "ult": "cast_ult", "shoot": "atk_ranged", "hit_big": "hit_crit", "hit": "hit_melee", "dash": "cast_dash"}
## name begins with: importance 0-5, shortest time between two (seconds), most at once
const RULES := {
	"step_": [0, 0.03, 5], "minion_": [0, 0.07, 4], "mat_": [0, 0.05, 4], "amb_": [0, 1.0, 2], "wave": [0, 1.0, 1],
	"atk_": [1, 0.04, 5], "hit_": [1, 0.04, 5], "last_hit": [3, 0.05, 2], "tower_hit": [2, 0.08, 3], "tower_shot": [2, 0.08, 3], "core_hurt": [3, 1.1, 1],
	"danger_": [5, 0.4, 1], "kill": [4, 0.3, 2], "death": [5, 1.0, 1], "tower_fall": [5, 0.5, 2], "core_fall": [5, 9.0, 1], "match_start": [5, 9.0, 1],
	"mire_spawn": [5, 2.0, 1], "king_spawn": [5, 2.0, 1], "level": [4, 0.3, 1], "ready": [4, 1.0, 1], "ping": [4, 0.3, 1],
	"click": [4, 0.03, 2], "buy": [4, 0.05, 2], "sell": [4, 0.05, 2], "shop_": [4, 0.1, 1], "learn": [4, 0.05, 2], "denied": [4, 0.25, 1], "hero_pick": [4, 0.1, 1]}
const RULE := [2, 0.06, 3]
## How far music and ambience drop (dB), and for how long at most, when one of these is heard
const DIPS := {"core_fall": [30.0, 7.0], "death": [12.0, 2.5], "tower_fall": [8.0, 2.5], "kill": [6.0, 1.2], "mire_spawn": [9.0, 3.5], "king_spawn": [9.0, 3.5], "danger_": [6.0, 0.7], "match_start": [6.0, 2.6], "level": [3.0, 0.8]}
## Shots whose sound is the launch, not the flight: it stays where it was fired.
const LAUNCH := ["tamsin_q_fly", "tamsin_r_fly", "quill_r_fly"]

class Heard:
	var p: Node                   # AudioStreamPlayer2D, or AudioStreamPlayer when it is straight ahead
	var name := ""
	var rank := 0
	var gain := 1.0
	var least := 0.0              # never quieter than this, however far away
	var pos := Vector2.INF        # place on the ground; INF is straight ahead
	var follow: RefCounted        # a Unit, Shot or Zone it travels with
	var born := 0.0
	var until := INF              # starts to fade here
	var fade := 0.12              # seconds the fade takes
	var left := 1.0

var bank: Dictionary = {}         # name -> paths, one per take
var lines: Dictionary = {}        # the same for speech
var streams: Dictionary = {}
var last_take: Dictionary = {}
var last_at: Dictionary = {}
var pool: Array[Node] = []
var active: Array[Heard] = []
var volume := {"sound": 0.8, "effects": 1.0, "voices": 1.0, "ambience": 0.8, "music": 0.4}
var clock := 0.0
var view: MatchView
var in_match := false
var focus := Vector2.ZERO
var half := 14.0                  # half the width of the ground on screen
var dips: Array = []              # [dB, until]
var dip := 0.0
var hush := 0.0                   # the same for unimportant effects
var muffle := 0.0                 # 1 = you are dead, or the game is paused: the world sounds as if from under water

func _ready() -> void:
	for b: String in PARENT:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, PARENT[b])
	_effects()
	bank = _scan("res://audio/")
	bank.merge(_scan("res://audio/clips/"), true)
	lines = _scan("res://audio/voice/")
	for i in POOL + FLAT:
		var p: Node = _placed_player() if i < POOL else AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	_make_music()
	_make_ambience()
	apply({})

## Loudness by distance is worked out in _place; the player itself only puts the sound left or right.
func _placed_player() -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.attenuation = 0.0
	p.max_distance = 1e6
	p.panning_strength = 1.4
	return p

func _effects() -> void:
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) > 0:
		return
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(master, lim)
	for b: String in ["Effects", "Music"]:      # closed while you are dead or the game is paused
		var f := AudioEffectLowPassFilter.new()
		f.resonance = 0.3
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), f)
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(b), 0, false)
	var far := AudioServer.get_bus_index("Far")      # what happens beyond the edge of the screen is darker and has the valley around it
	var dark := AudioEffectLowPassFilter.new()
	dark.cutoff_hz = 2600.0
	dark.resonance = 0.2
	AudioServer.add_bus_effect(far, dark)
	var valley := AudioEffectReverb.new()
	valley.room_size = 0.7
	valley.damping = 0.7
	valley.wet = 0.22
	valley.dry = 0.85
	AudioServer.add_bus_effect(far, valley)

# ---------------------------------------------------------------- files

func _scan(dir: String) -> Dictionary:
	var found := {}
	var seen := {}
	var number := RegEx.create_from_string("_\\d+$")
	for file in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		seen[file.trim_suffix(".import").trim_suffix(".remap")] = true
	for f: String in seen:
		if f.get_extension() not in ["wav", "ogg"] or (f.ends_with(".wav") and seen.has(f.get_basename() + ".ogg")):
			continue
		var n := number.sub(f.get_basename(), "")
		if not found.has(n):
			found[n] = []
		found[n].append(dir + f)
	return found

func _load(path: String) -> AudioStream:
	if not streams.has(path):
		# Dropped-in files are read as they are, so they work without an import step. An exported game only holds the imported form.
		if path.get_base_dir() == "res://audio" or not FileAccess.file_exists(path):
			streams[path] = load(path)
		elif path.ends_with(".ogg"):
			streams[path] = AudioStreamOggVorbis.load_from_file(path)
		else:
			streams[path] = AudioStreamWAV.load_from_file(path)
	return streams[path]

func _take(n: String) -> String:
	var all: Array = bank[n]
	var i := randi() % all.size()
	if all.size() > 1 and i == int(last_take.get(n, -1)):
		i = (i + 1 + randi() % (all.size() - 1)) % all.size()
	last_take[n] = i
	return all[i]

func _rule(n: String) -> Array:
	for k: String in RULES:
		if n.begins_with(k):
			return RULES[k]
	return RULE

# ---------------------------------------------------------------- volume

func apply(s: Dictionary) -> void:
	for k: String in volume:
		volume[k] = clampf(float(s.get(k, volume[k])), 0.0, 1.0)
	_mix()

func set_volume(which: String, v: float) -> void:
	apply({which: v})

func get_volume(which: String) -> float:
	return volume[which]

## The two sliders the menus have had so far.
func set_levels(sound: float, music: float) -> void:
	apply({"sound": sound, "music": music})

func _mix() -> void:
	for k: String in volume:
		var bus := AudioServer.get_bus_index(k.capitalize())
		var v: float = volume[k]
		AudioServer.set_bus_mute(bus, v < 0.01)
		AudioServer.set_bus_volume_db(bus, linear_to_db(pow(maxf(v, 0.01), 1.5)) - (dip if k == "music" else (dip * 0.7 if k == "ambience" else 0.0)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Crowd"), -hush)

# ---------------------------------------------------------------- playing

## A sound straight ahead: menus, and things that concern you wherever they happen.
func play(n: String, gain := 1.0, pitch := 1.0) -> Heard:
	return _start(n, Vector2.INF, gain, pitch)

## A sound at a place on the ground.
func at(n: String, pos: Vector2, gain := 1.0, pitch := 1.0) -> Heard:
	return _start(n, pos, gain, pitch)

func _start(n: String, pos: Vector2, gain := 1.0, pitch := 1.0, rank := -1, follow: RefCounted = null, least := 0.0) -> Heard:
	n = ALIAS.get(n, n)
	if not bank.has(n):
		return null
	var rule := _rule(n)
	if rank < 0:
		rank = rule[0]
	if clock - float(last_at.get(n, -99.0)) < float(rule[1]):
		return null
	if pos != Vector2.INF and maxf(_near(pos), least) * gain < 0.02:
		return null
	var same := 0
	var small := 0
	var oldest: Heard = null
	for o in active:
		small += 1 if o.rank <= 1 else 0
		if o.name == n and o.until == INF:
			same += 1
			if oldest == null:
				oldest = o
	if same >= int(rule[2]):
		if oldest.rank > rank:
			return null
		_end(oldest, 0.05)
	if rank <= 1 and small > 8:      # a crowd: each small sound makes room for the others
		gain *= maxf(0.45, 1.0 - 0.06 * (small - 8))
	var p := _free_player(rank, pos != Vector2.INF)
	if p == null:
		return null
	var h := Heard.new()
	h.p = p
	h.name = n
	h.rank = rank
	h.gain = maxf(gain, 0.0001)
	h.least = least
	h.pos = pos
	h.follow = follow
	h.born = clock
	last_at[n] = clock
	var s := _load(_take(n))
	p.stream = s
	p.pitch_scale = pitch * (randf_range(0.96, 1.04) if rank <= 3 else 1.0)
	p.bus = "Ambience" if n.begins_with("amb_") else ("Effects" if rank >= 3 else ("Crowd" if pos == Vector2.INF or pos.distance_to(focus) < half * 1.25 else "Far"))
	_place(h)
	p.play()
	active.append(h)
	for k: String in DIPS:
		if n.begins_with(k) and n not in ["kill_ally", "kill_enemy"]:
			_dip(DIPS[k][0] * minf(1.0, gain * 1.5), minf(DIPS[k][1], s.get_length()))
	if rank >= 4 and (n.ends_with("_r") or n.contains("_r_")):
		_dip(5.0, minf(1.2, s.get_length()))
	return h

## A free player, or the one whose sound matters least if that is no more than the new one.
func _free_player(rank: int, placed: bool) -> Node:
	for i in range(0 if placed else POOL, POOL if placed else pool.size()):
		if not pool[i].playing:
			for h in active:
				if h.p == pool[i]:      # it has just finished and is still on the list
					active.erase(h)
					break
			return pool[i]
	var worst: Heard = null
	for h in active:
		if (h.pos != Vector2.INF) == placed and (worst == null or h.rank < worst.rank):      # oldest first
			worst = h
	if worst == null or worst.rank > rank:
		return null
	worst.p.stop()
	active.erase(worst)
	return worst.p

## 1 in the middle of the screen, 0.6 at its edge, silent two screens away.
func _near(pos: Vector2) -> float:
	var d := pos.distance_to(focus) / half
	return (1.0 - 0.4 * minf(1.0, d)) * clampf((2.3 - d) / 1.2, 0.0, 1.0)

func _place(h: Heard) -> void:
	var g := h.gain * h.left
	if h.pos == Vector2.INF:
		h.p.volume_db = linear_to_db(maxf(g, 0.0001))
		return
	g *= maxf(_near(h.pos), h.least)
	_aside(h.p, clampf((h.pos.x - focus.x) / (half * 1.15), -1.0, 1.0))
	h.p.volume_db = linear_to_db(maxf(g, 0.0001)) + 6.0      # the placed players halve a centred sound; this undoes it

func _aside(p: AudioStreamPlayer2D, side: float) -> void:
	p.position = get_viewport().canvas_transform.affine_inverse() * (get_viewport().get_visible_rect().size * Vector2(0.5 + 0.5 * side, 0.5))

func _end(h: Heard, fade := 0.12) -> void:
	if h and h.until == INF:
		h.until = clock
		h.fade = fade

func _dip(db: float, sec: float) -> void:
	dips.append([db, clock + sec])

func _process(dt: float) -> void:
	clock += dt
	if in_match and not is_instance_valid(view):
		_leave()
	var want := 0.0
	dips = dips.filter(func(d: Array) -> bool: return clock < d[1])
	for d: Array in dips:
		want = maxf(want, d[0])
	dip = lerpf(dip, want, 1.0 - exp(-dt * (22.0 if want > dip else 2.2)))
	hush = lerpf(hush, minf(want, 6.0) * 0.8, 1.0 - exp(-dt * (25.0 if want > hush else 5.0)))
	_mix()
	for i in range(active.size() - 1, -1, -1):
		var h := active[i]
		if clock >= h.until:
			h.left -= dt / maxf(h.fade, 0.001)
			if h.left <= 0.0:
				h.p.stop()
		if not h.p.playing:
			active.remove_at(i)
		else:
			_place(h)
	_speak()
	_play_music(dt)
	_play_ambience(dt)

# ---------------------------------------------------------------- the match

var mark := 0                     # projectiles and areas with a higher id than this are new
var shield_was: Dictionary = {}   # hero id -> shield last frame
var steps: Dictionary = {}        # hero id -> which half of the walk cycle it was in
var strong: Dictionary = {}       # units whose next hit is strengthened
var last_seen: Dictionary = {}    # enemy hero id -> when last visible
var met := {}
var aimed := false                # an enemy tower has chosen you
var ult_was := true
var shop_was := -1
var order_was := [-1, Vector2.ZERO]
var wave_was := 0
var spotted_at := -99.0
var heat := 0.0                   # how much hero fighting there is on screen
var heat_at := 0.0
var foes_near := 0

func begin(v: MatchView) -> void:
	_leave()
	view = v
	in_match = true
	mark = view.world.next_id
	heat_at = view.world.t
	wave_was = view.world.wave_no
	last_at.clear()
	for n: String in bank:            # load now, not in the middle of a fight
		for f: String in bank[n]:
			_load(f)
	play("match_start", 0.8)
	announce("start", 1.8)

func _leave() -> void:
	view = null
	in_match = false
	for h in active:
		_end(h, 0.4)
	for d: Dictionary in [shield_was, steps, strong, last_seen, met]:
		d.clear()
	aimed = false
	ult_was = true
	shop_was = -1
	heat = 0.0
	foes_near = 0
	muffle = 0.0
	_muffle()
	ending = ""
	queue.clear()

func _mine(u: Unit) -> bool:
	return u != null and u == view.me

## Importance of something u does to v: your own hero and what is done to you first, then ultimates.
func _rank(u: Unit, slot := -1, v: Unit = null) -> int:
	if _mine(u) or _mine(v):
		return 4 if slot == 3 or _mine(v) else 3
	if slot == 3:
		return 3
	return 2 if slot >= 0 else (1 if u and u.kind == Unit.Kind.HERO else 0)

func _gain(u: Unit, v: Unit = null) -> float:
	return 1.0 if view.me == null or _mine(u) or _mine(v) else 0.7

## The sound of one part of an ability, or a general one if this hero has none yet.
func _ability(u: Unit, slot: int, part: String, pos: Vector2, follow: RefCounted = null, v: Unit = null) -> Heard:
	var base := "%s_%s" % [u.key, SLOT[slot]]
	var n := base + part
	if not bank.has(n):
		if part == "_fly" or bank.has(base) or bank.has(base + "_hit"):
			return null      # it was made without this part on purpose
		var a: Dictionary = u.ability(slot)
		if part == "_hit":
			n = "burst_ult" if slot == 3 else ("burst" if a.kind in ["blast", "nova", "cone"] else "hit_crit")
		else:
			n = "cast_ult" if slot == 3 else ("cast_dash" if a.kind == "dash" else ("cast_phys" if a.get("type", "magic") == "phys" else "cast_magic"))
	return _start(n, pos, 1.0 if slot == 3 else _gain(u, v), 1.0, _rank(u, slot, v), null if n in LAUNCH else follow, 0.12 if slot == 3 else 0.0)

func _material(v: Unit) -> String:
	match v.kind:
		Unit.Kind.HERO: return "mat_armor" if Heroes.DB[v.key].style in ["tank", "fighter"] else "mat_cloth"
		Unit.Kind.MINION: return "mat_wax"
		Unit.Kind.MONSTER: return "mat_hide"
	return "mat_stone"

func hear(e: Dictionary) -> void:
	if not in_match:
		return
	var w := view.world
	var me := view.me
	match e.t:
		"attack":
			var u: Unit = e.u
			if not view.shown(u):
				return
			if u.kind == Unit.Kind.HERO:
				strong[u.id] = u.has_effect(Unit.Fx.EMPOWER)
				if u.atk_range <= 3.0:
					_start("atk_" + u.key if bank.has("atk_" + u.key) else "atk_melee", u.pos, _gain(u), clampf(0.85 + u.aspd_now * 0.18, 0.9, 1.25), _rank(u), u)
			elif u.kind == Unit.Kind.MONSTER:
				_start(u.key + "_atk", u.pos, 1.0, 1.0, 3 if e.v == me else 1)
			elif u.kind == Unit.Kind.MINION and u.atk_range < 3.0:
				_start("minion_atk", u.pos)
		"cast":
			if view.shown(e.u):
				if e.slot < 4 and e.u.ability(e.slot).kind != "ally":
					_ability(e.u, e.slot, "", e.u.pos, e.u)
				if e.slot == 3:
					say(e.u, "ult")
		"cone":
			if view.shown(e.u):
				_ability(e.u, e.slot, "_hit", e.u.pos)
		"burst":
			if view._seen(e.pos):
				_ability(e.u, e.slot, "_hit", e.pos, null, me if _caught(e.u, e.pos, e.r) else null)
		"impact":
			if view._seen(e.pos):
				_ability(e.u, e.slot, "_hit", e.pos, null, me if _caught(e.u, e.pos, 0.2) else null)
		"ally":
			if view.shown(e.v):
				if e.slot == 5:
					_start("mend", e.u.pos, _gain(e.u), 1.0, _rank(e.u, 0))
				else:
					_ability(e.u, e.slot, "", e.v.pos, e.v, e.v)
		"dmg":
			_hurt(e)
		"blink":
			if view._seen(e.from) or view._seen(e.to):
				_start("blink", e.to, _gain(e.u), 1.0, _rank(e.u, 0))
		"stun", "root":
			if e.u.kind == Unit.Kind.HERO and view.shown(e.u):
				_start(e.t, e.u.pos, 1.0 if e.u == me else 0.5, 1.0, 4 if e.u == me else 1)
		"drink":
			if view.shown(e.u):
				_start("heal", e.u.pos, _gain(e.u), 1.0, _rank(e.u))
		"bump":
			if view.shown(e.u):
				_start("mat_stone", e.u.pos, 1.3, 0.8, 2)
		"refract":
			if view._seen(e.pos):
				_start("iveth_w_hit", e.pos, _gain(e.u), 1.25, 2)
		"trick":
			if view.shown(e.v) and (_mine(e.u) or _mine(e.v)):
				_start("hit_crit", e.v.pos, 0.7, 1.2, 3)
		"gold":
			if e.u == me and e.amount < 200.0:
				play("last_hit", 1.0, 0.86 if e.amount > 60.0 else 1.0)
		"level":
			if e.u == me:
				play("level")
		"recall":
			if view.shown(e.u):
				_start("recall", e.u.pos, 1.0 if e.u == me else 0.4, 1.0, 3 if e.u == me else 1, e.u)
		"recalled", "respawn":
			if e.u == me:
				play("recall_done" if e.t == "recalled" else "respawn")
		"kill":
			_killed(e)
		"die":
			if e.v.kind == Unit.Kind.MINION:
				if view.shown(e.v):
					_start("minion_die", e.v.pos)
			else:
				var big: bool = e.v.key in ["mire", "king"]
				if big or view._seen(e.v.pos):
					_start(e.v.key + "_die", e.v.pos, 1.0, 1.0, 3, null, 0.2 if big else 0.0)
		"tower":
			_start("tower_fall", e.v.pos, 1.0, 1.0, 5, null, 0.3)
			announce("tower_lost" if e.v.team == view.my_team else "tower_won")
		"spawn":
			play(e.key + "_spawn", 0.7)
			announce(e.key, 2.4)
		"objective":
			announce("boss_ours" if e.team == view.my_team else "boss_theirs", 1.0)
		"lantern":
			if e.team == view.my_team or view._seen(w.lanterns[e.i].pos):
				_start("lantern_lit", w.lanterns[e.i].pos, 1.0, 1.0, 3 if _mine(e.u) else 2, null, 0.1)
		"lantern_out":
			_start("lantern_out", w.lanterns[e.i].pos, 0.8, 1.0, 1)
		"buy":
			if e.u == me:
				play("buy")
		"win":
			ending = "victory" if e.team == view.my_team else "defeat"
			ended_at = clock
			_start("core_fall", w.cores[1 - int(e.team)].pos, 1.0, 1.0, 5, null, 0.7)
			queue.clear()
			announce(ending, 3.4)

func _caught(by: Unit, pos: Vector2, r: float) -> bool:
	var me := view.me
	return me != null and me.alive and me.team != by.team and me.pos.distance_to(pos) < r + me.radius

func _hurt(e: Dictionary) -> void:
	var u: Unit = e.u
	var v: Unit = e.v
	var me := view.me
	if u == null or not view.shown(v):
		return
	if u.kind == Unit.Kind.HERO and v.kind == Unit.Kind.HERO and v.pos.distance_to(focus) < half * 1.4:
		heat += e.amount / maxf(1.0, v.max_hp) * (1.5 if u == me or v == me else 1.0)
	if v.kind == Unit.Kind.CORE:
		var ours := v.team == view.my_team
		_start("core_hurt", v.pos, 0.8, 1.0, 3, null, 0.15 if ours else 0.0)
		if ours and v.hp < v.max_hp * 0.7:
			announce("core_danger", 0.0, 45.0)
	var rank := _rank(u, -1, v)
	var gain := _gain(u, v)
	if u.kind == Unit.Kind.TOWER:
		_start("tower_hit", v.pos, gain, 1.0, 5 if v == me else 1)
	elif u.kind != Unit.Kind.HERO:
		if v == me and e.slot < 0:
			_start(_material(v), v.pos, 1.0, 1.0, 2)
	elif e.slot < 0:
		if e.type != "phys":
			return      # burning and other small extras have no sound of their own
		var n := "hit_" + u.key
		if u.key == "ondra" and u.hit_count % 3 == 0:
			n = "ondra_p"
		elif strong.get(u.id, false) and bank.has(u.key + "_w_hit"):
			n = u.key + "_w_hit"
		strong.erase(u.id)
		if not bank.has(n):
			n = "hit_melee" if u.atk_range < 3.0 else "hit_ranged"
		_start(n, v.pos, gain, 1.0, rank)
		_start(_material(v), v.pos, gain, 1.0, mini(rank, 2))
		if e.crit:
			_start("hit_crit", v.pos, gain, 1.0, rank)
	elif e.slot < 4 and u.ability(e.slot).kind == "dash":
		_ability(u, e.slot, "_hit", v.pos, null, v)

func _killed(e: Dictionary) -> void:
	var me := view.me
	var v: Unit = e.v
	var ours := v.team == view.my_team
	if v == me:
		play("death")
		say(me, "death")
		announce("self", 1.6)
	elif e.u != null and e.u == me:
		play("kill")
		say(me, "kill", 0.7)
	else:
		play("kill_ally" if ours else "kill_enemy", 0.75)
	if v == me:
		met["blood"] = true
	elif not met.has("blood"):
		met["blood"] = true
		announce("first", 0.5)
	elif e.shutdown:
		announce("shutdown", 0.8)
	elif e.u and e.u.streak == 3:
		announce("streak", 0.8)
	elif e.u != me:
		announce("ally" if ours else "enemy", 0.4, 12.0)

## Once per frame, after the match has moved and the camera is placed.
func tick(dt: float) -> void:
	if not in_match:
		return
	var w := view.world
	var me := view.me
	focus = view.focus
	half = view.zoom * 0.555
	_shots_and_areas(w)
	for h in active:
		if h.follow == null:
			continue
		h.pos = h.follow.pos
		if h.follow is Unit:
			if h.name == "recall" and h.follow.recall_end < 0.0:
				_end(h, 0.25)
		elif h.follow.dead:
			_end(h, 0.35 if h.follow is Zone and not h.follow.burst else 0.08)
	if shop_was != int(view.hud.shop_open):
		if shop_was >= 0:
			play("shop_open" if view.hud.shop_open else "shop_close")
		shop_was = int(view.hud.shop_open)
	muffle = move_toward(muffle, 1.0 if view.paused or (me and not me.alive and not view.over) else 0.0, dt * 1.6)
	_muffle()
	if view.paused or view.over:
		return
	heat *= exp(-maxf(0.0, w.t - heat_at) / 3.5)
	heat_at = w.t
	_warnings(w, me)
	_footsteps(w)
	if w.wave_no != wave_was:
		wave_was = w.wave_no
		_start("wave", GameMap.CORE[view.my_team])

func _muffle() -> void:
	for b: String in ["Effects", "Music"]:
		var i := AudioServer.get_bus_index(b)
		AudioServer.set_bus_effect_enabled(i, 0, muffle > 0.01)
		AudioServer.get_bus_effect(i, 0).cutoff_hz = pow(10.0, lerpf(4.3, 3.05 if b == "Music" else 3.4, muffle))

func _shots_and_areas(w: World) -> void:
	var newest := mark
	for s in w.shots:
		if s.id <= mark:
			continue
		newest = maxi(newest, s.id)
		if not (s.team == view.my_team or view._seen(s.pos)):
			continue
		var u := s.src
		if s.slot >= 0:
			_ability(u, s.slot, "_fly", s.pos, s)
		elif u.kind == Unit.Kind.HERO:
			_start("atk_" + u.key if bank.has("atk_" + u.key) else "atk_ranged", s.pos, _gain(u), 1.0, _rank(u))
		elif u.kind == Unit.Kind.TOWER:
			_start("tower_shot", s.pos, _gain(u, s.homing), 1.0, 4 if _mine(s.homing) else 1)
		elif u.kind == Unit.Kind.MINION:
			_start("minion_cannon" if u.key == "siege" else "minion_shoot", s.pos)
	for z in w.zones:
		if z.id <= mark:
			continue
		newest = maxi(newest, z.id)
		if z.slot < 0 or not (z.team == view.my_team or view._seen(z.pos)):
			continue
		_ability(z.src, z.slot, "_fly", z.pos, z)
		if z.slot == 3 and _caught(z.src, z.pos, z.radius + 1.0):
			play("danger_ult")
	mark = newest

func _warnings(w: World, me: Unit) -> void:
	foes_near = 0
	for h in w.heroes:
		var seen := view.shown(h)
		if h.alive and seen and h.shield <= 0.5 and float(shield_was.get(h.id, 0.0)) > 5.0 and w.t - h.last_hurt < 0.15:
			_start("shield_break", h.pos, _gain(h), 1.0, _rank(h))
		shield_was[h.id] = h.shield if h.alive else 0.0
		if h.key == "brannoc":
			if seen and h.passive_ready > float(met.get("banked", 0.0)):
				_start("brannoc_p", h.pos, _gain(h), 1.0, _rank(h, 0), h)
			met["banked"] = h.passive_ready
		if me == null or h.team == me.team or not h.alive or not seen:
			continue
		if h.pos.distance_to(me.pos) < 13.0:
			foes_near += 1
			if me.alive and w.t - float(last_seen.get(h.id, 0.0)) > 7.0 and clock - spotted_at > 14.0 and heat < 0.15 and w.t > 25.0:
				spotted_at = clock
				_start("danger_near", h.pos, 0.9, 1.0, 4, null, 0.7)
			if me.alive and h.role == me.role and not met.has(h.id):
				met[h.id] = true
				say(me, "rival", 0.3)
				say(h, "rival", 2.6)
		last_seen[h.id] = w.t
	if me == null:
		return
	var chosen := false
	for s in w.structures:
		chosen = chosen or (s.alive and s.target == me and s.team != me.team)
	if chosen and not aimed:
		play("danger_tower")
	aimed = chosen
	if me.alive and me.hp_frac() < 0.3 and w.t - me.last_hurt < 9.0 and clock - float(last_at.get("danger_low", -9.0)) > lerpf(0.75, 1.25, me.hp_frac() / 0.3):
		play("danger_low")
		say(me, "low", 0.2)
	var up := me.ranks[3] > 0 and w.t >= me.cd[3]
	if up and not ult_was:
		play("ready")
	ult_was = up
	if me.is_player and (int(me.order) != int(order_was[0]) or me.goal != order_was[1]):
		order_was = [me.order, me.goal]
		if me.order == Unit.Order.MOVE:
			say(me, "move")
		elif me.order == Unit.Order.ATTACK and me.target and me.target.kind == Unit.Kind.HERO:
			say(me, "attack")

func _ground(p: Vector2) -> String:
	var m := view.world.map
	var i := clampi(int(p.y), 0, GameMap.H - 1) * GameMap.W + clampi(int(p.x), 0, GameMap.W - 1)
	if m.water[i]:
		return "step_water"
	if m.reeds[i]:
		return "step_leaves"
	if (absf(p.x - GameMap.CENTER_X) > 49.0 and absf(p.y - 50.0) < 17.0) or (m.road[i] and absf(p.y - 50.0) < 9.0):
		return "step_stone"
	return "step_dirt" if p.y < 50.0 else ("step_mud" if m.road[i] else "step_leaves")

func _footsteps(w: World) -> void:
	for u in w.heroes:
		if not u.alive or u.dash_left > 0.0 or u.vel.length() < 0.8 or u.pos.distance_to(focus) > half * 1.3 or not view.shown(u):
			continue
		var v: UnitView = view.views.get(u.id)
		if v == null or v.rig == null:
			continue
		var foot := int(v.rig.phase * 2.0)      # each half of the walk cycle begins as a foot comes down
		if foot != int(steps.get(u.id, -1)):
			steps[u.id] = foot
			var heavy: bool = Heroes.DB[u.key].style in ["tank", "fighter"]
			_start(_ground(u.pos), u.pos, (1.0 if u == view.me else 0.5) * (1.25 if heavy else 1.0) * clampf(25.0 / view.zoom, 0.5, 1.4), 0.86 if heavy else 1.04, 1 if u == view.me else 0)

# ---------------------------------------------------------------- speech

## kind of line: [chance, seconds before this kind may come again, importance]
const TALK := {"pick": [1.0, 0.0, 3], "move": [0.4, 26.0, 0], "attack": [0.5, 22.0, 0], "ult": [1.0, 0.0, 4], "kill": [1.0, 6.0, 3], "low": [1.0, 40.0, 2], "death": [1.0, 0.0, 5], "rival": [1.0, 0.0, 2]}
var speaker: AudioStreamPlayer
var speaking := -1                # importance of the line being spoken
var queue: Array[Dictionary] = []
var bags: Dictionary = {}         # name -> takes not used yet
var said: Dictionary = {}
var quiet_until := 0.0

## A hero's line. Other heroes are only heard when they use their ultimate or answer a rival. Without a match, pass the hero's key.
func say(who: Variant, what: String, delay := 0.0) -> void:
	var u: Unit = who as Unit if who is Unit else null
	var n := "%s_%s" % [u.key if u else str(who), what]
	var talk: Array = TALK[what]
	if not lines.has(n) or clock - float(said.get(n, -999.0)) < float(talk[1]):
		return
	var own := u == null or _mine(u)
	if not own and (what not in ["ult", "rival"] or not view.shown(u) or _near(u.pos) < 0.25):
		return
	said[n] = clock
	if talk[2] == 0 and (clock < quiet_until or not queue.is_empty() or randf() > float(talk[0])):
		said[n] = clock - float(talk[1]) * 0.7      # small talk: rarely, and never on top of anything
		return
	_queue(n, int(talk[2]) - (0 if own else 1), delay, 0.9 if what == "ult" else 3.0, 1.0 if own else 0.6)

## The announcer. again: seconds before the same news may be repeated.
func announce(what: String, delay := 0.0, again := 1.0) -> void:
	var n := "announcer_" + what
	if lines.has(n) and clock - float(said.get(n, -999.0)) >= again:
		said[n] = clock
		_queue(n, 1 if what in ["ally", "enemy"] else 4, delay, 5.0, 1.0)

func _queue(n: String, rank: int, delay: float, keep: float, gain: float) -> void:
	queue.append({"n": n, "rank": rank, "at": clock + delay, "end": clock + delay + keep, "gain": gain})

## One voice at a time. A waiting line is dropped once its moment has passed.
func _speak() -> void:
	if speaker == null:
		speaker = AudioStreamPlayer.new()
		speaker.bus = "Voices"
		add_child(speaker)
	if speaking >= 0 and not speaker.playing:
		speaking = -1
		quiet_until = clock + 7.0
	queue = queue.filter(func(q: Dictionary) -> bool: return clock < q.end)
	var best := {}
	for q in queue:
		if clock >= q.at and (best.is_empty() or q.rank > best.rank):
			best = q
	if best.is_empty() or (speaking >= 0 and (best.rank < 3 or speaking > 1)):
		return
	queue.erase(best)
	var bag: Array = bags.get(best.n, [])
	if bag.is_empty():                       # every take once before any comes back, and never the same twice running
		bag = lines[best.n].duplicate()
		bag.shuffle()
		if bag.size() > 1 and bag[-1] == last_take.get(best.n, ""):
			bag.reverse()
	var path: String = bag.pop_back()
	bags[best.n] = bag
	last_take[best.n] = path
	speaker.stream = _load(path)
	speaker.volume_db = linear_to_db(best.gain)
	speaker.play()
	speaking = best.rank
	_dip(5.0, speaker.stream.get_length())

# ---------------------------------------------------------------- music

## How loud each layer is in each mood. The layers are one piece of music, cut so that they fit together, and never stop.
## A whole track dropped in as music_<mood> takes over from the layers while that mood lasts.
const LAYERS := ["calm", "lead", "tension", "fight", "boss"]
const MOODS := {"menu": [1.0, 1.0, 0.0, 0.0, 0.0], "calm": [1.0, 0.0, 0.0, 0.0, 0.0], "tension": [0.8, 0.0, 1.0, 0.0, 0.0], "fight": [0.45, 0.0, 0.7, 1.0, 0.0], "boss": [0.35, 0.0, 0.5, 0.55, 1.0]}
const HOLD := {"menu": 0.0, "calm": 0.0, "tension": 5.0, "fight": 7.0, "boss": 7.0}      # seconds a mood lasts after its reason has gone
var layers: AudioStreamPlayer
var sync: AudioStreamSynchronized
var levels: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var tracks: Dictionary = {}       # mood -> player of a whole track
var sting: AudioStreamPlayer
var mood := "menu"
var mood_at := -99.0
var ending := ""
var ended_at := 0.0

func _make_music() -> void:
	sync = AudioStreamSynchronized.new()
	sync.stream_count = LAYERS.size()
	for i in LAYERS.size():
		if bank.has("stem_" + LAYERS[i]):
			sync.set_sync_stream(i, _loop(_load(bank["stem_" + LAYERS[i]][0])))
			sync.set_sync_stream_volume(i, -80.0)
	layers = AudioStreamPlayer.new()
	layers.stream = sync
	sting = AudioStreamPlayer.new()
	for m: String in MOODS:
		if bank.has("music_" + m):
			tracks[m] = AudioStreamPlayer.new()
			tracks[m].stream = _loop(_load(bank["music_" + m][0]))
			tracks[m].volume_db = -80.0
	for p: AudioStreamPlayer in [layers, sting] + tracks.values():
		p.bus = "Music"
		add_child(p)
	layers.play()

func _loop(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s

func _feel() -> String:
	if not in_match:
		return "menu"
	var w := view.world
	for m in w.monsters:
		if m.alive and m.key in ["mire", "king"] and w.t - m.last_hurt < 6.0 and m.pos.distance_to(focus) < half * 1.3 and view.shown(m):
			return "boss"
	if heat > (0.18 if mood == "fight" else 0.42):      # trading blows in a lane stays under this, a fight for a kill goes over it
		return "fight"
	var me := view.me
	if foes_near > 0 or aimed or heat > 0.1 or (me and me.alive and me.hp_frac() < 0.35) or w.t - w.cores[view.my_team].last_hurt < 8.0:
		return "tension"
	return "calm"

func _play_music(dt: float) -> void:
	var feel := _feel()
	if feel == mood:
		mood_at = clock
	elif MOODS.keys().find(feel) > MOODS.keys().find(mood) or clock - mood_at > float(HOLD[mood]):
		mood = feel
		mood_at = clock
	var whole := tracks.has(mood) and ending == ""
	var quick := 0.8 if mood in ["fight", "boss"] else 3.0
	for i in LAYERS.size():
		var want: float = 0.0 if whole or ending != "" else MOODS[mood][i]
		if LAYERS[i] == "lead" and mood == "calm" and not whole and ending == "" and fmod(clock, 150.0) > 90.0:
			want = 0.8        # in a quiet lane the melody comes and goes
		levels[i] = move_toward(levels[i], want, dt / (quick if want > levels[i] else 3.5))
		sync.set_sync_stream_volume(i, linear_to_db(maxf(levels[i], 0.0001)))
	for m: String in tracks:
		var p: AudioStreamPlayer = tracks[m]
		var want := 1.0 if whole and m == mood else 0.0
		if want > 0.0 and not p.playing:
			p.play()
		var now := move_toward(db_to_linear(p.volume_db), want, dt / (quick if want > 0.0 else 3.5))
		p.volume_db = linear_to_db(maxf(now, 0.0001))
		if now <= 0.0002 and want == 0.0:
			p.stop()
	if ending != "" and clock - ended_at > 5.0:
		ended_at = INF
		if bank.has("music_" + ending):
			sting.stream = _load(bank["music_" + ending][0])
			sting.play()
	if ending == "" and sting.playing:
		sting.stop()

# ---------------------------------------------------------------- the living valley

const PLACES := ["dusk", "river", "ridge", "marsh"]
var beds: Dictionary = {}
var next_call := 6.0

func _make_ambience() -> void:
	for n: String in PLACES:
		if bank.has("amb_" + n):
			var p := _placed_player()
			p.stream = _loop(_load(bank["amb_" + n][0]))
			p.volume_db = -80.0
			p.bus = "Ambience"
			add_child(p)
			beds[n] = p

func _play_ambience(dt: float) -> void:
	var want := {"dusk": 0.6, "river": 0.35, "ridge": 0.0, "marsh": 0.0}
	if in_match:
		want.river = clampf(1.0 - maxf(0.0, absf(focus.x - GameMap.CENTER_X) - 4.0) / 24.0, 0.0, 1.0)
		want.ridge = smoothstep(42.0, 20.0, focus.y) * (1.0 - want.river * 0.5)
		want.marsh = smoothstep(58.0, 80.0, focus.y) * (1.0 - want.river * 0.3)
		want.dusk = 1.0 - 0.6 * maxf(want.river, maxf(want.ridge, want.marsh))
	for n: String in beds:
		var p: AudioStreamPlayer2D = beds[n]
		var now := lerpf(db_to_linear(p.volume_db - 6.0), want[n], 1.0 - exp(-dt * 1.2))
		if now > 0.004 and not p.playing:
			p.play(randf() * p.stream.get_length() * 0.8)
		elif now < 0.002 and p.playing:
			p.stop()
		p.volume_db = linear_to_db(maxf(now, 0.0001)) + 6.0
		_aside(p, clampf((GameMap.CENTER_X - focus.x) / 26.0, -0.8, 0.8) if n == "river" and in_match else 0.0)
	if in_match and clock > next_call:
		next_call = clock + randf_range(5.0, 13.0)
		var pick := ["amb_owl", "amb_creak"]
		if want.river > 0.5:
			pick = ["amb_bird"]
		elif want.ridge > 0.5:
			pick = ["amb_gust"]
		elif want.marsh > 0.5:
			pick = ["amb_frog", "amb_frog", "amb_bird"]
		_start(pick[randi() % pick.size()], focus + Vector2(half * randf_range(0.6, 1.3), 0).rotated(randf() * TAU), 1.0, randf_range(0.93, 1.07))
