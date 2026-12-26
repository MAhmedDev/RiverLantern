class_name Rig extends Node3D
## Animates a hero. There are no recorded clips. A foot that touches the ground stays where it was put down in the world until it
## is lifted, whatever the body does; legs, arms and hands are solved to reach. Attacks and casts move through a few poses timed to
## the real wind-up. Weight, cloth and hair hang on springs. RigStyle gives each hero a manner.
##
## Order within a frame: springs and curves, hips and spine, arms and hands, weapon, then legs last with nothing after them.
## Everything is worked out as turns away from the resting body, in body axes: +X forward, +Y up, +Z right. A bone may rest at any
## angle and have any length; both are read from the skeleton. Bones a skeleton lacks (toes, fingers, collar bones, eyes, ...) are skipped.

const RX := RigStyle.RX
const RZ := RigStyle.RZ
const RE := RigStyle.RE
const LX := RigStyle.LX
const LZ := RigStyle.LZ
const LE := RigStyle.LE
const PZ := RigStyle.PZ
const PY := RigStyle.PY
const TW := RigStyle.TW
const FOLD := RigStyle.FOLD
const SIDE := RigStyle.SIDE
const PX := RigStyle.PX
const DROP := RigStyle.DROP
const STEP := RigStyle.STEP
const N := RigStyle.N

## How far a joint may turn from rest, in degrees about the bone's own X, Y and Z: [min, max] each. Used on skeletons whose bones
## have axes of their own. Elbows and knees are limited where they are solved.
const LIMIT := {
	"hips": [-90, 90, -60, 60, -45, 45],      # wider than the model asks, for lying down in defeat
	"spine": [-15, 30, -12, 12, -15, 15],
	"spine2": [-15, 25, -15, 15, -12, 12],
	"chest": [-12, 20, -15, 15, -10, 10],
	"neck": [-20, 25, -30, 30, -18, 18],
	"neck2": [-15, 20, -25, 25, -12, 12],
	"head": [-25, 25, -30, 30, -18, 18],
	"hand_r": [-60, 70, -80, 80, -20, 30],
	"hand_l": [-60, 70, -80, 80, -30, 20],      # on the left, Z turns the other way
	"foot_r": [-45, 22, -12, 12, -18, 12],
	"foot_l": [-45, 22, -12, 12, -12, 18],
}
const ELBOW := Vector2(3.0, 138.0)

## A foot: planted at `at` on the ground, or on its way through the air from `from`. Positions are in the world, angles too.
class Foot:
	var toe := ""
	var end := ""                 # bones: hip or shoulder, knee, ankle
	var up := ""
	var lo := ""
	var home := Vector2.ZERO      # resting place under the body
	var side := 1.0
	var beat := 0.0               # place in the stride, 0 to 1
	var drop := 0.09              # ankle height above the sole
	var ball := 0.13
	var heel := -0.06
	var at := Vector2.ZERO
	var yaw := 0.0
	var y := 0.0
	var pitch := 0.0
	var air := false
	var free := false             # held in the air by a leap
	var kicking := false
	var gait := false
	var u := 0.0
	var span := 0.15
	var lift_at := 0.0
	var from := Vector2.ZERO
	var from_yaw := 0.0
	var from_y := 0.0
	var from_pitch := 0.0
	var since := 9.0
	var thigh := 0.0              # forward angle, for skirts
	var l1 := 0.4
	var l2 := 0.4
	var b1 := Basis()
	var b2 := Basis()

## An arm, described by where its bones point when the hero rests, so that a pose means the same on every skeleton.
class Arm:
	var q := "r"
	var side := 1.0
	var b1 := Basis()             # resting frames of upper arm and forearm
	var b2 := Basis()
	var d1 := Vector3.DOWN        # resting directions
	var d2 := Vector3.DOWN
	var l1 := 0.3
	var l2 := 0.3
	var up := Vector3.DOWN        # where they point now, in chest space
	var lo := Vector3.DOWN
	var hinge := Vector3.BACK
	var fingers: Array = []       # [bone index, resting turn, how far it curls, thumb]
	var curl := 0.3

## Cloth, hair or a strap: joints that swing on their own, kept at the right length and out of the body.
class Chain:
	var bones: Array[String] = []
	var vec: Array[Vector3] = []  # resting vector from each joint to the next
	var tip: Array[Vector3] = []  # where the far ends are, over the ground
	var last: Array[Vector3] = []
	var hold := 20.0              # pull back towards the resting shape
	var air := 2.6                # drag
	var weight := 9.0
	var bend := 80.0              # widest angle from rest, degrees
	var back := -9.0              # how far forward it may come, for things worn on the back
	var curl := 1.0               # how much each joint continues the bend of the one before

var key := ""
var like := ""                # whose strikes and carrying poses it uses
var hold := "heavy"
var st: Dictionary
var sk: Skeleton3D
var mat: ShaderMaterial
var skins: Array[MeshInstance3D] = []
var strikes: Array = []
var id: Dictionary = {}       # bone -> index
var rest: Dictionary = {}     # bone -> where it sits on the resting body
var over: Dictionary = {}     # bone -> parent
var pre: Dictionary = {}      # turns between body axes and the bone's own
var post: Dictionary = {}
var seat: Dictionary = {}     # places a bone given in body space under its parent
var own_axes := false         # bones have axes of their own (the full skeleton)
var turned: Dictionary = {}   # bone -> its whole turn from rest this frame
var want: Dictionary = {}     # bone -> turn relative to its parent this frame
var now: Dictionary = {}      # the same, smoothed
var arms: Array[Arm] = []
var chains: Array[Chain] = []
var arm_now := PackedFloat32Array()
var hold_q := Quaternion.IDENTITY       # how the weapon is held, body space
var hold_fix := Quaternion.IDENTITY     # from the weapon's resting direction to the one the poses are written for
var haft := Vector3.RIGHT               # the weapon's length, on the resting body
var speed := 0.0              # world units a second; only needed when place() is not used
var turn := 0.0               # turning rate, radians per second
var look := 0.0               # where the hero looks, radians from straight ahead (+ left)
var look_up := 0.0            # and up
var head_yaw := 0.0
var party := 0:                # after the last oven goes out: 1 celebrates, -1 would rather not talk about it
	set(v):
		party = v
		ending = "won" if v > 0 else ("lost" if v < 0 else ending)
var ending := ""              # "won" or "lost" once the match is over
var end_w := 0.0
var reading := false            # Kapi behind his newspaper
var bare := false               # and without his coat
var stripped := 0.0
var read_w := 0.0
var news: MeshInstance3D
var reaching := false           # the left arm is somewhere else, and very long (view/long_arm.gd)
var full := false               # somebody is in there
var cheeks := 0.0
var gape := 0.0                 # how far the mouth is open, 0 to 1
var gulp := 9.0                 # seconds since a mouth took somebody in or let them out
var face: Dictionary = {"jaw": 0.0, "brow": 0.0, "sad": 0.0, "lid": 0.0}
var blink_at := 2.0
var dart := Vector2.ZERO      # small restless movements of the eyes
var dart_at := 0.0
var stunned := false
var rooted := false
var channeling := false
var dashing := false
var dash_u := 0.0             # how far through the dash
var moving := 0.0
var run := 0.0
var clock := 0.0
var phase := 0.0
var going := false
var swing_t := 9.0            # seconds since the current attack began
var swing_wind := 0.3
var swing_rest := 0.5         # seconds it takes to recover
var swing_n := 0
var cast_t := 9.0
var cast_len := 0.3
var cast_slot := 0
var cast_kind := "line"
var flinch := 0.0
var stall := 0.0              # seconds the pose stays frozen after a heavy hit
var dead_t := -1.0
var springs: Dictionary = {}
var feet: Array[Foot] = []
var leg := 0.8                # leg length
var spin := 0.0
var off_grip := 0.0
var ease := 0.0               # 1 when standing about with nothing to do, in their own manner (RigStyle.IDLE)
var own: Dictionary = {}
var glow_light: OmniLight3D
var ride: MeshInstance3D      # what a rider dashes on
var ball_roll := 0.0
var ball_away := 0.0          # seconds until the ball is back at her feet
# Where the body is on the ground
var spot := Vector2.ZERO
var yaw := 0.0
var vel := Vector2.ZERO
var size := 1.0
var placed := false
var heading := Vector2.RIGHT
var aim_vel := Vector2.ZERO   # velocity as the feet anticipate it
var last_spot := Vector2.INF
var last_vel := Vector2.ZERO
var wait_dip := 0.0           # how far the hips drop so that the legs reach
var landed := 0.0             # knees giving after a leap
var atk := PackedFloat32Array()
var atk_w := 0.0
var cst := PackedFloat32Array()
var cst_w := 0.0

static func style_of(k: String) -> Dictionary:
	return RigStyle.STYLE.get(k, RigStyle.STYLE.carmela)

static func make(key_: String, fine := false) -> Rig:
	var r := Rig.new()
	r.adopt(Sculpts.spawn(key_, fine), key_)
	r.clock = randf() * 9.0
	if key_ in ["rosaria", "gennaro", "pasquale"]:
		r.glow_light = OmniLight3D.new()
		r.glow_light.light_color = {"rosaria": Color(1, 0.62, 0.28), "gennaro": Color(1, 0.45, 0.15), "pasquale": Color(0.5, 0.58, 1)}[key_]
		r.glow_light.light_energy = 1.3
		r.glow_light.omni_range = 4.0
		r.add_child(r.glow_light)
	if key_ == "nunzia" and Creatures.exists("scooter"):
		r.ride = Creatures.spawn("scooter")
		r.ride.visible = false
		r.add_child(r.ride)
	return r

## Takes over a skeleton: reads every resting position, direction and length it needs.
func adopt(s: Skeleton3D, key_: String) -> void:
	key = key_
	like = RigStyle.LIKE.get(key_, key_)
	own = RigStyle.IDLE.get(key_, {})
	st = style_of(key_)
	hold = st.hold
	strikes = RigStyle.STRIKES.get(key_, RigStyle.STRIKES.get(like, []))
	sk = s
	add_child(sk)
	for m in sk.find_children("*", "MeshInstance3D", true, false):
		skins.append(m)
	if not skins.is_empty():
		mat = skins[0].material_override as ShaderMaterial
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		var g := sk.get_bone_global_rest(i)
		var par := sk.get_bone_parent(i)
		id[n] = i
		rest[n] = g.origin
		post[n] = g.basis.get_rotation_quaternion()
		over[n] = sk.get_bone_name(par) if par >= 0 else ""
		pre[n] = sk.get_bone_global_rest(par).basis.get_rotation_quaternion().inverse() if par >= 0 else Quaternion.IDENTITY
		seat[n] = sk.get_bone_global_rest(par).affine_inverse() if par >= 0 else Transform3D()
		now[n] = Quaternion.IDENTITY
	own_axes = id.has("clav_r")
	atk.resize(N)
	cst.resize(N)
	arm_now.resize(8)
	_make_feet()
	if hold != "beast":
		_make_arms()
	_make_chains()

func _make_arms() -> void:
	for q: String in ["r", "l"]:
		var a := Arm.new()
		a.q = q
		a.side = 1.0 if q == "r" else -1.0
		var u: Vector3 = rest["fore_" + q] - rest["arm_" + q]
		var f: Vector3 = rest["hand_" + q] - rest["fore_" + q]
		a.l1 = u.length()
		a.l2 = f.length()
		a.d1 = u / a.l1
		a.d2 = f / a.l2
		var hinge := a.d1.cross(Vector3.RIGHT).normalized()          # an elbow bends forward
		a.b1 = _frame(-a.d1, hinge)
		a.b2 = _frame(-a.d2, hinge)
		for n: String in id:
			if n.ends_with("_" + q):
				for kind: String in ["thumb", "index", "middle", "ring", "pinky"]:
					if n.begins_with(kind):
						var joint := int(n.substr(kind.length(), 1))
						var far: Array = [26.0, 44.0, 40.0] if kind == "thumb" else [68.0, 92.0, 52.0]
						a.fingers.append([id[n], sk.get_bone_rest(id[n]).basis.get_rotation_quaternion(), far[joint - 1], kind == "thumb", ["thumb", "index", "middle", "ring", "pinky"].find(kind) * 0.035])
		arms.append(a)
	# Poses are written for weapons lying forward (+X), staffs and wands standing up (+Y). A full skeleton points the bone along the weapon.
	haft = Vector3.UP if hold in ["staff", "wand"] else Vector3.RIGHT
	if own_axes and id.has("prop"):
		var along := (post.prop as Quaternion) * Vector3.UP
		hold_fix = Quaternion(along, haft)
		haft = along

## Joints that no pose moves are cloth, hair, straps and tails: found by following the bones, so new ones need no code.
func _make_chains() -> void:
	var known := (["hair"] if key == "bufeo" else []) + ["root", "hips", "spine", "spine2", "chest", "neck", "neck2", "head", "jaw", "prop", "prop_l", "grip", "float", "skirt_f", "skirt_b", "skirt_r", "skirt_l"]
	var limb := RegEx.create_from_string("^(clav|arm|armtwist|fore|foretwist|hand|leg|legtwist|shin|foot|toe|eye|lid|brow|thumb\\d|index\\d|middle\\d|ring\\d|pinky\\d)_[rl]$")
	var loose := func(n: String) -> bool: return not known.has(n) and not n.begins_with("wear") and limb.search(n) == null and not n.begins_with("shard") and not n.begins_with("page")
	for n: String in id:
		if not loose.call(n) or (over[n] != "" and loose.call(over[n])):
			continue
		var c := Chain.new()
		var at := n
		while at != "":
			var next := ""
			for m: String in id:
				if over[m] == at and loose.call(m):
					next = m
					break
			c.bones.append(at)
			if next != "":
				c.vec.append(rest[next] - rest[at])
			elif own_axes:
				c.vec.append((post[at] as Quaternion) * Vector3.UP * (c.vec[-1].length() if not c.vec.is_empty() else 0.14))
			else:
				c.vec.append(c.vec[-1] if not c.vec.is_empty() else Vector3(-0.10, -0.16, 0.0))
			at = next
		for v in c.vec:
			c.tip.append(Vector3.INF)
			c.last.append(Vector3.INF)
		if n.begins_with("cape") or n.begins_with("cloak") or n.begins_with("coat"):
			c.hold = 7.0 if hold != "heavy" else 9.0
			c.air = 3.0 if hold != "heavy" else 2.2
			c.weight = 27.0
			c.curl = 0.25
			c.bend = 72.0
			c.back = rest[n].x + 0.03
		elif n.begins_with("hair") or n.begins_with("braid") or n.begins_with("beard"):
			c.hold = 95.0
			c.air = 4.0
			c.bend = 50.0
		else:
			c.hold = 55.0
			c.air = 3.0
			c.bend = 60.0
		chains.append(c)

func _make_feet() -> void:
	var sets := [["leg_r", "shin_r", "foot_r", 1.0, 0.0], ["leg_l", "shin_l", "foot_l", -1.0, 0.5]]
	if hold == "beast":
		sets = [["arm_r", "fore_r", "hand_r", 1.0, 0.0], ["arm_l", "fore_l", "hand_l", -1.0, 0.5], ["leg_r", "shin_r", "foot_r", 1.0, 0.55], ["leg_l", "shin_l", "foot_l", -1.0, 0.05]]
	for s: Array in sets:
		var f := Foot.new()
		f.up = s[0]
		f.lo = s[1]
		f.end = s[2]
		f.side = s[3]
		f.beat = s[4]
		var a: Vector3 = rest[f.up]
		var b: Vector3 = rest[f.lo]
		var c: Vector3 = rest[f.end]
		f.drop = c.y
		f.l1 = a.distance_to(b)
		f.l2 = b.distance_to(c)
		f.b1 = _frame(-(b - a).normalized(), Vector3(0, 0, 1))
		f.b2 = _frame(-(c - b).normalized(), Vector3(0, 0, 1))
		if hold == "beast":
			f.home = Vector2(c.x + 0.03, c.z)
			f.ball = 0.03
			f.heel = -0.03
			leg = 1.0
		else:
			f.home = Vector2(c.x + (float(st.front) if f.side < 0.0 else float(st.back)) + 0.02, c.z * float(st.wide))
			leg = a.y - c.y
			f.heel = -0.076 * leg
			f.ball = 0.165 * leg
			var toe := "toe_" + f.end.right(1)
			if id.has(toe):
				f.toe = toe
				f.ball = rest[toe].x - c.x
		feet.append(f)
	_stand()

# ---------------------------------------------------------------- bones

## Turns a bone relative to its parent, both measured from rest, in body axes.
func _turn(b: String, q: Quaternion) -> void:
	if not id.has(b):
		return
	sk.set_bone_pose_rotation(id[b], (pre[b] as Quaternion) * q * (post[b] as Quaternion))
	turned[b] = _whole(over[b]) * q

## Gives a bone a whole turn from rest, whatever its parent is doing.
func _face(b: String, whole: Quaternion) -> void:
	if id.has(b):
		sk.set_bone_pose_rotation(id[b], (pre[b] as Quaternion) * (_whole(over[b]).inverse() * whole) * (post[b] as Quaternion))
		turned[b] = whole

## A bone's whole turn from rest at this moment.
func _whole(b: String) -> Quaternion:
	if b == "":
		return Quaternion.IDENTITY
	if turned.has(b):
		return turned[b]
	var q := _whole(over[b]) * ((pre[b] as Quaternion).inverse() * sk.get_bone_pose_rotation(id[b]) * (post[b] as Quaternion).inverse())
	turned[b] = q
	return q

func _put(b: String, at: Vector3) -> void:
	sk.set_bone_pose_position(id[b], (seat[b] as Transform3D) * at)

func _at(b: String) -> Vector3:
	return sk.get_bone_global_pose(id[b]).origin

static func _euler(x: float, y: float, z: float) -> Quaternion:
	return Basis.from_euler(Vector3(x, y, z) * (PI / 180.0)).get_rotation_quaternion()

## The part of a turn that spins about an axis.
static func _spin_about(q: Quaternion, axis: Vector3) -> Quaternion:
	var k := Vector3(q.x, q.y, q.z).dot(axis)
	var t := Quaternion(axis.x * k, axis.y * k, axis.z * k, q.w)
	return t.normalized() if t.length_squared() > 1e-8 else Quaternion.IDENTITY

## How far a turn spins about an axis, from -PI to PI.
static func _angle_about(q: Quaternion, axis: Vector3) -> float:
	return wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)

static func _cap(q: Quaternion, degrees: float) -> Quaternion:
	var a := q.get_angle()
	if a > PI:
		q = -q
		a = TAU - a
	var most := deg_to_rad(degrees)
	return q if a <= most else Quaternion.IDENTITY.slerp(q, most / a)

## Keeps a joint inside its limits, measured about the bone's own axes.
func _limit(b: String, q: Quaternion) -> Quaternion:
	if not own_axes or not LIMIT.has(b):
		return q
	var l: Array = LIMIT[b]
	var p: Quaternion = post[b]
	var e := Basis(p.inverse() * q * p).get_euler(EULER_ORDER_XYZ) * (180.0 / PI)       # X first: a hinge may pass a right angle
	var f := Vector3(clampf(e.x, l[0], l[1]), clampf(e.y, l[2], l[3]), clampf(e.z, l[4], l[5])) * (PI / 180.0)
	return p * Basis.from_euler(f, EULER_ORDER_XYZ).get_rotation_quaternion() * p.inverse()

static func _frame(y: Vector3, z: Vector3) -> Basis:
	z = (z - y * z.dot(y)).normalized()
	return Basis(y.cross(z), y, z)

# ---------------------------------------------------------------- what the match tells it

## Where the body stands on the ground, which way it faces, and how fast it is really travelling. World units.
func place(p: Vector2, yaw_: float, v: Vector2, size_: float) -> void:
	placed = true
	spot = p
	yaw = yaw_
	vel = v
	size = size_
	speed = v.length()

func attack(windup: float, period := 1.2) -> void:
	swing_t = 0.0
	swing_wind = maxf(0.06, windup)
	swing_rest = clampf(period - windup - 0.05, 0.18, 0.55)
	swing_n += 1

## The swing was called off before it landed: let the weapon drop instead of finishing a hit that never happens.
func call_off() -> void:
	if swing_t < swing_wind:
		swing_t = swing_wind + swing_rest * 0.45

func cast(slot: int, length: float, kind := "line") -> void:
	cast_t = 0.0
	cast_len = maxf(0.10, length)
	cast_slot = slot
	cast_kind = kind
	if key == "concetta" and kind == "line":
		cast_kind = "bowl"
	if key == "pulcinella" and kind == "nova":
		cast_kind = "toll"
	if not RigStyle.CASTS.has(cast_kind):
		cast_kind = "line"
	swing_t = 9.0

func interrupt() -> void:
	cast_t = 9.0

## A blow lands. `push` is the direction it comes from in body space (x forward, y right), scaled by how hard it hits.
func hurt(push := Vector2(-1, 0), power := 1.0) -> void:
	flinch = maxf(flinch, clampf(power, 0.35, 1.0))
	_kick("hit_z", push.x * -640.0 * power)
	_kick("hit_x", push.y * 480.0 * power)
	_kick("hit_y", (push.y + 0.3 * push.x) * 380.0 * power)
	_kick("com_x", push.x * 2.6 * power)
	_kick("com_z", push.y * 2.6 * power)
	_kick("drop", 2.4 * power)                         # the knees give
	for n: String in ["hit_z", "hit_x", "hit_y"]:      # part of the jolt shows at once, the rest swings through
		var s: Vector2 = springs.get(n, Vector2.ZERO)
		springs[n] = Vector2(s.x + s.y * 0.016, s.y)

func _kick(n: String, v: float) -> void:
	var s: Vector2 = springs.get(n, Vector2.ZERO)
	springs[n] = Vector2(s.x, s.y + v)

## Adds a turn on top of those already given to a bone. Turns are combined as turns, so large ones stay true.
func _add(b: String, x: float, y: float, z: float) -> void:
	if x != 0.0 or y != 0.0 or z != 0.0 or not want.has(b):
		want[b] = (want.get(b, Quaternion.IDENTITY) as Quaternion) * _euler(x, y, z)

static func _ease(a: float, b: float, x: float) -> float:
	x = clampf((x - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## Spring follower: overshoots and settles, which is what makes cloth, hair and body weight feel heavy.
func _spring(n: String, goal: float, dt: float, stiff := 90.0, damp := 9.0) -> float:
	var s: Vector2 = springs.get(n, Vector2(goal, 0))
	var steps := maxi(1, ceili(dt / 0.012))
	for i in steps:
		var h := dt / steps
		s.y += ((goal - s.x) * stiff - s.y * damp) * h
		s.x += s.y * h
	springs[n] = s
	return s.x

# ---------------------------------------------------------------- one frame

func animate(dt: float) -> void:
	dt = minf(dt, 0.05)
	sk.position = Vector3.ZERO
	flinch = maxf(0.0, flinch - dt * 6.5)
	if stall > 0.0:                      # held on contact, trembling, unless walking
		stall = maxf(0.0, stall - dt)
		if vel.length() < 0.35 and dead_t < 0.0:
			sk.position = Vector3(sin(stall * 330.0), 0, cos(stall * 270.0)) * 0.022 * (1.0 if flinch > 0.0 else 0.35)
			dt *= 0.06
	clock += dt
	swing_t += dt
	cast_t += dt
	landed = maxf(0.0, landed - dt * 3.2)
	if not placed:                       # shown on its own: run on the spot over imaginary ground
		vel = Vector2(speed, 0)
		spot += vel * dt
	if dead_t >= 0.0:
		dead_t += dt
		vel = Vector2.ZERO
	var v := vel.length()
	moving = lerpf(moving, 1.0 if v > 0.35 else 0.0, 1.0 - exp(-dt * 14.0))
	run = lerpf(run, clampf((v / size - 0.9) / 1.3, 0.0, 1.0), 1.0 - exp(-dt * 14.0))
	want.clear()
	turned.clear()
	turned["root"] = Quaternion.IDENTITY
	end_w = lerpf(end_w, 1.0 if ending != "" and dead_t < 0.0 else 0.0, 1.0 - exp(-dt * 5.0))
	_curves()
	_weight(dt)
	if hold == "beast":
		_beast(dt)
	else:
		_person(dt)
	_trunk(dt)
	if hold != "beast":
		_reach(dt)
	_feet(dt)
	_skirts(dt)
	_face_and_eyes(dt)
	_cloth(dt)
	if hold == "kick":
		_ball(dt)
	if ride:
		ride.visible = dashing and dead_t < 0.0
		ride.position = Vector3(0.05, 0.0, 0.0)
		ride.rotation = Vector3(deg_to_rad(clampf(-turn * 3.0, -20.0, 20.0)), 0, 0.10 * sin(dash_u * PI))
	if glow_light:
		glow_light.position = _at("prop" if key in ["rosaria", "pasquale"] else "chest") + Vector3(0.35, 0.3, 0)
		glow_light.light_energy = (1.15 + 0.2 * sin(clock * 9.0) * sin(clock * 5.3) + 1.6 * cst_w) * (1.0 - _ease(0.3, 1.2, dead_t))
	if mat:
		mat.set_shader_parameter("flash", Color(1.0, 0.34, 0.22, flinch))
	last_vel = vel

## Smooths the wanted turns and gives them to the trunk, from the hips outwards. A fuller spine shares each bend among its bones.
func _trunk(dt: float) -> void:
	var k := 1.0 - exp(-dt * (70.0 if (atk_w > 0.02 or cst_w > 0.02) and dead_t < 0.0 else 24.0))
	for b: String in want:
		now[b] = (now[b] as Quaternion).slerp(want[b], k)
	var i := Quaternion.IDENTITY
	for b: String in ["hips", "spine", "spine2", "chest", "neck", "neck2", "head"]:
		if not id.has(b):
			continue
		var q: Quaternion = now[b]
		if id.has("spine2"):
			match b:
				"spine": q = i.slerp(q, 0.60)
				"spine2": q = i.slerp(now.spine, 0.40) * i.slerp(now.chest, 0.32)
				"chest": q = i.slerp(q, 0.68)
		if id.has("neck2"):
			match b:
				"neck": q = i.slerp(q, 0.55)
				"neck2": q = i.slerp(now.neck, 0.45)
		_turn(b, _limit(b, q))
	for b: String in want:
		if not turned.has(b) and b not in ["hips", "spine", "chest", "neck", "head"]:
			_turn(b, now[b])

## Inertia: the hips trail a sudden start, run on past a sudden stop, and swing wide in a turn.
func _weight(dt: float) -> void:
	var dv := (vel - last_vel) / size
	if dashing or dead_t >= 0.0:
		dv = Vector2.ZERO
	dv = dv.limit_length(4.0)
	var c := cos(yaw)
	var s := sin(yaw)
	var fwd := dv.x * c - dv.y * s
	var right := dv.x * s + dv.y * c
	_kick("com_x", -fwd * (0.16 if fwd > 0.0 else 0.62))
	_kick("com_z", -right * 0.45)
	_kick("lean", fwd * (62.0 if fwd > 0.0 else 58.0))
	_kick("bank", right * 26.0)
	_spring("com_x", 0.0, dt, 95.0, 11.0)
	_spring("com_z", 0.0, dt, 95.0, 11.0)

## Works out which poses the attack and the cast are in, and how strongly they show. The blow lands exactly at the wind-up's end.
func _curves() -> void:
	atk_w = 0.0
	cst_w = 0.0
	if dead_t >= 0.0 or stunned:
		return
	var quick := 1.0 + 1.1 * moving                      # drop the follow-through sooner when walking off
	if swing_t < swing_wind + swing_rest and not strikes.is_empty():
		var set_: Array = strikes
		atk_w = _ease(0.0, swing_wind * 0.30, swing_t) * (1.0 - _ease(swing_wind + 0.09 / quick, swing_wind + minf(0.34, swing_rest) / quick, swing_t))      # nobody stands there admiring their own blow
		_through(set_[swing_n % set_.size()], swing_t, swing_wind, atk)
	if cast_t < cast_len + 0.5 and hold != "beast" and (hold != "aim" or (RigStyle.MOVES.get(key, {}) as Dictionary).has(cast_slot)):
		cst_w = _ease(0.0, cast_len * 0.30, cast_t) * (1.0 - _ease(cast_len + (0.22 if cast_slot == 3 else 0.11) / quick, cast_len + (0.50 if cast_slot == 3 else 0.36) / quick, cast_t))
		_through((RigStyle.MOVES.get(key, {}) as Dictionary).get(cast_slot, RigStyle.CASTS[cast_kind]), cast_t, cast_len, cst)
		if cast_slot == 3:
			for i: int in [TW, FOLD, SIDE, PX, DROP, STEP]:
				cst[i] *= 1.3

func _through(p: Array, t: float, w: float, out: PackedFloat32Array) -> void:
	var a: Array = p[0]
	var b: Array = p[1]
	var c: Array = p[2]
	if t < w:
		var snap := maxf(0.70, 1.0 - 0.085 / w)               # the blow itself takes a twelfth of a second at most, however long the wind-up
		var k := clampf((t / w - snap) / (1.0 - snap), 0.0, 1.0)
		k = pow(k, 1.7)                                       # gathers speed right up to the blow
		var settle := 0.80 + 0.32 * _ease(0.0, snap, t / w)   # never still while it loads: it goes on drawing back
		for i in N:
			out[i] = lerpf(float(a[i]) * settle, b[i], k)
	else:
		var bite := 0.030 if hold in ["heavy", "knives"] else 0.0   # the weapon meets something before it carries on
		var x := clampf((t - w - bite) / 0.12, 0.0, 1.0)
		var k := 0.05 * minf(1.0, (t - w) / 0.03) + 0.95 * (1.0 - pow(1.0 - x, 2.4)) + 0.16 * sin(x * PI) * x    # runs a little past, then settles
		for i in N:
			out[i] = lerpf(b[i], c[i], k)
	out[STEP] = b[STEP]                                    # the step starts with the wind-up, so the foot is down when the blow lands

func _ch(i: int) -> float:
	return atk[i] * atk_w * (1.0 - cst_w) + cst[i] * cst_w

# ---------------------------------------------------------------- feet

func _to_local(p: Vector2) -> Vector2:
	var d := (p - spot) / size
	var c := cos(yaw)
	var s := sin(yaw)
	return Vector2(d.x * c - d.y * s, d.x * s + d.y * c)

func _to_world(p: Vector2) -> Vector2:
	var c := cos(yaw)
	var s := sin(yaw)
	return spot + Vector2(p.x * c + p.y * s, -p.x * s + p.y * c) * size

func _stand() -> void:
	for f in feet:
		f.at = _to_world(f.home)
		f.yaw = yaw - deg_to_rad(float(st.toe)) * f.side
		f.y = 0.0
		f.pitch = 0.0
		f.air = false
		f.free = false
	last_spot = spot

func _lift(f: Foot, gait: bool, span := 0.15) -> void:
	f.air = true
	f.free = false
	f.gait = gait
	f.u = 0.0
	f.span = span
	f.from = f.at
	f.from_yaw = f.yaw
	f.from_y = f.y
	f.from_pitch = f.pitch

func _feet(dt: float) -> void:
	if last_spot == Vector2.INF or spot.distance_to(last_spot) > (1.4 if not dashing else 3.0):
		aim_vel = vel
		_stand()
	last_spot = spot
	aim_vel = aim_vel.lerp(vel, 1.0 - exp(-dt * 30.0))
	var v := vel.length()
	var swerve := v > 0.35 and heading.dot(vel / v) < 0.80      # a sudden change of direction: feet in the air find a new place to land
	if v > 0.35:
		if swerve:
			aim_vel = vel
		heading = vel / v
	var vr := v / size
	var dir := aim_vel.normalized() if aim_vel.length() > 0.2 else Vector2(cos(yaw), -sin(yaw))
	var gallop := dashing and String(st.dash) in ["charge", "gallop"]
	var stride: float = leg * lerpf(1.5, float(st.stride), run) * (1.0 + clampf((vr - 2.8) * 0.12, 0.0, 0.9))
	var duty: float = lerpf(0.60, float(st.duty), run) - (0.12 if gallop else 0.0)
	var cad := vr / stride                                 # cycles a second
	var was := going
	var leaping := dashing and not gallop
	going = v > 0.35 and not leaping and dead_t < 0.0
	if going and not was:
		var hind := feet[0]                                   # the trailing foot steps first, and quickly
		for f in feet:
			if (f.at - spot).dot(dir) < (hind.at - spot).dot(dir) - 0.02:
				hind = f
		phase = fposmod(0.76 - hind.beat, 1.0)
	if going:
		phase = fposmod(phase + cad * dt, 1.0)
	var toe := deg_to_rad(float(st.toe)) * lerpf(1.0, 0.35, run)
	var narrow := lerpf(1.0, 0.62 if hold != "beast" else 0.9, run)
	var step_in := _ch(STEP)
	var lead := -1.0 if like != "nunzia" or swing_n % 2 == 0 else 1.0
	var flying := 0
	for f in feet:
		if f.air:
			flying += 1
	for f in feet:
		var ph := fposmod(phase + f.beat, 1.0)
		var home := f.home
		if step_in > 0.03 and moving < 0.5 and f.side == lead and hold != "beast":
			home.x += step_in
		f.since += dt
		var kick_at := _kick_foot() if hold == "kick" and f.side > 0.0 and not leaping else _mule_foot() if key == "kapi" and f.side > 0.0 and not leaping else Vector3.ZERO
		if kick_at != Vector3.ZERO:                          # the striking leg: drawn back, through the ball, and up
			var h := _to_local(f.at)
			var k := 1.0 - exp(-dt * 60.0)
			f.at = _to_world(h.lerp(Vector2(kick_at.x, f.home.y * (1.0 - 0.8 * clampf(kick_at.x, 0.0, 1.0))), k))
			f.y = lerpf(f.y, kick_at.y, k)
			f.pitch = lerpf(f.pitch, kick_at.z, k)
			f.yaw = lerp_angle(f.yaw, yaw, k)
			f.air = true
			f.gait = false
			f.kicking = true
			continue
		if f.kicking:
			f.kicking = false
			_lift(f, false, 0.15)
		if leaping or (dead_t >= 0.0 and f.free):
			var t := _leap_foot(f)
			var here := _to_local(f.at)
			var k := 1.0 - exp(-dt * 22.0)
			f.at = _to_world(here.lerp(Vector2(t.x, t.z), k))
			f.y = lerpf(f.y, t.y, k)
			f.pitch = lerpf(f.pitch, -38.0, k)
			f.yaw = lerp_angle(f.yaw, yaw, k)
			f.air = true
			f.free = true
			continue
		if f.free:                                          # touching down after a leap
			_lift(f, false, 0.09 if f.side < 0.0 else 0.14)
			landed = 1.0
		if f.air:
			if swerve and going:
				_lift(f, ph >= duty and ph < 0.72, 0.12)
				f.lift_at = ph
			if f.gait and not going:                          # stopping: bring the foot down where it will stand
				_lift(f, false, 0.12)
			elif not f.gait and going and ph >= duty and ph < 0.78 and f.u < 0.5:
				_lift(f, true)
				f.lift_at = ph
			var goal := Vector2.ZERO
			var goal_yaw := yaw - toe * f.side
			var side_off := Vector2(sin(yaw), cos(yaw)) * f.home.y * narrow * size
			var foot_x := Vector2.ZERO
			if hold == "beast":
				foot_x = Vector2(cos(yaw), -sin(yaw)) * f.home.x * size
			if f.gait:
				f.u = (ph - f.lift_at) / maxf(0.02, 1.0 - f.lift_at)
				if ph < f.lift_at - 0.02:
					f.u = 1.0
				var left := 0.0 if f.u >= 1.0 else (1.0 - ph) / maxf(0.05, cad)
				goal = spot + aim_vel * left + side_off + foot_x + dir * stride * duty * 0.40 * size
			else:
				f.u += dt / f.span
				var left := maxf(0.0, 1.0 - f.u) * f.span
				if going:
					var p := fposmod(ph + cad * left, 1.0)
					p = p if p < duty else 0.0
					goal = spot + aim_vel * left + side_off + foot_x + dir * stride * (duty * 0.40 - p) * size
				else:
					goal = _to_world(home) + vel * left
			var u := clampf(f.u, 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			f.at = f.from.lerp(goal, e)
			f.yaw = lerp_angle(f.from_yaw, goal_yaw, e)
			var high: float = float(st.lift) * run * (1.25 if gallop else 1.0) if f.gait or going else 0.07
			f.y = f.from_y * (1.0 - e) + sin(pow(u, 0.74) * PI) * maxf(high, 0.06)
			var kick := lerpf(-10.0, -66.0, run) if f.gait else -12.0
			f.pitch = lerpf(lerpf(f.from_pitch, kick, _ease(0.0, 0.30, u)), 12.0 * run if f.gait else 0.0, _ease(0.40, 0.98, u))
			if f.u >= 1.0:
				f.air = false
				f.y = 0.0
				f.since = 0.0
		else:
			var here := _to_local(f.at)
			var back := -(f.at - spot).dot(dir) / size + (f.home.x if hold == "beast" else 0.0)
			f.pitch = lerpf(f.pitch, 0.0, 1.0 - exp(-dt * 34.0))
			if going:
				f.pitch = minf(f.pitch, -52.0 * _ease(leg * 0.14, leg * 0.66, back) * run) if back > leg * 0.14 else f.pitch
				if ph >= duty and ph < 0.80:
					_lift(f, true)
					f.lift_at = ph
				elif back > leg * 0.80 or (f.at - spot).length() / size > leg * 1.15 + absf(f.home.x if hold == "beast" else 0.0):
					_lift(f, false, 0.10)
				var off := wrapf(f.yaw - yaw, -PI, PI)
				if absf(off) > 0.95:                             # pivots on the ball when the body has turned too far
					f.yaw = yaw + clampf(off, -0.95, 0.95)
			elif dead_t < 0.0:
				var far := here.distance_to(home)
				var off := absf(wrapf(f.yaw - (yaw - toe * f.side), -PI, PI))
				var hurry := step_in > 0.03 or atk_w > 0.1 or cst_w > 0.1
				if (far > (0.10 if not hurry else 0.06) or off > 0.42) and (flying == 0 or (hurry and hold != "beast")):
					_lift(f, false, 0.11 if hurry or far > 0.3 else 0.17)
					flying += 1
	_legs(dt)

## Where a foot is held during a leap, in body space.
func _leap_foot(f: Foot) -> Vector3:
	var tuck := sin(dash_u * PI)
	match String(st.dash):
		"pounce": return Vector3(0.36 if f.side < 0.0 else -0.56, 0.12 + (0.86 if f.side < 0.0 else 0.66) * tuck, f.home.y)
		"ride": return Vector3(0.24, 0.20, f.home.y * 0.8)
		"hop": return Vector3(0.26 if f.side < 0.0 else 0.04, 0.06 + (0.62 if f.side < 0.0 else 0.50) * tuck, f.home.y * 1.1)
	return Vector3(-0.10 if f.side < 0.0 else -0.24, 0.03, f.home.y * 0.8)

## The shot in progress: seconds since it began and seconds until the ball is struck. Both zero when there is none.
func _shot() -> Vector2:
	if dead_t >= 0.0 or stunned:
		return Vector2.ZERO
	if cast_t < cast_len + 0.26 and cast_kind in ["line", "blast", "cone", "bowl", "nova", "zone"]:
		return Vector2(cast_t, cast_len)
	return Vector2(swing_t, swing_wind) if swing_t < swing_wind + 0.26 else Vector2.ZERO

## Striking foot in body space: x forward, y height, z pitch.
func _kick_foot() -> Vector3:
	var s := _shot()
	if s == Vector2.ZERO:
		return Vector3.ZERO
	var draw := _ease(0.0, s.y * 0.62, s.x)
	var hit := pow(clampf((s.x / s.y - 0.62) / 0.38, 0.0, 1.0), 1.6)
	var on := _ease(s.y, s.y + 0.13, s.x)
	var out := _ease(s.y + 0.15, s.y + 0.26, s.x)
	var x := lerpf(lerpf(-0.12, -0.52, draw), 0.36, hit) + 0.26 * on - 0.40 * out
	var y := lerpf(lerpf(0.02, 0.34, draw), 0.05, hit) + 0.58 * on - 0.46 * out
	return Vector3(x, y, lerpf(lerpf(0.0, -70.0, draw), -34.0, hit) + 60.0 * on)

## Kapi's hoof behind him, while he has turned his back (see spin): knee up, then straight out. x is negative: that is where they stand.
func _mule_foot() -> Vector3:
	if cast_slot != 0 or cst_w <= 0.0 or cast_t > cast_len + 0.24:
		return Vector3.ZERO
	var draw := _ease(0.0, cast_len * 0.7, cast_t)
	var out := pow(clampf((cast_t / cast_len - 0.70) / 0.30, 0.0, 1.0), 1.6) * (1.0 - _ease(cast_len + 0.10, cast_len + 0.24, cast_t))
	return Vector3(lerpf(0.10 * draw, -0.62, out), lerpf(0.26 * draw, 0.62, out), lerpf(-20.0 * draw, -84.0, out))

## Where a tongue comes from.
func mouth() -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(id.head) * (sk.get_bone_global_rest(id.head).basis.orthonormalized().inverse() * Vector3(0.62, -0.06, 0.0)))

## Carmela's ball: rolls ahead of her at a run, goes when she strikes it, and is flicked back up a moment later.
func _ball(dt: float) -> void:
	var s := _shot()
	if s != Vector2.ZERO and s.x >= s.y:
		ball_away = 0.42
	elif dead_t < 0.0:
		ball_away = maxf(0.0, ball_away - dt)
	var back := 1.0 - _ease(0.0, 0.20, ball_away)
	var ahead := (0.16 + 0.20 * absf(sin(phase * PI))) * run * moving
	var hold_up := _hop() * 1.2
	if channeling:                                            # keepy-uppy while she waits
		hold_up = absf(sin(clock * 5.0)) * 0.75
	var drop := _ease(0.0, 1.0, dead_t) if dead_t >= 0.0 else 0.0
	_put("float", rest.float + Vector3(ahead + drop * 0.7, hold_up + (1.0 - back) * 0.9, drop * 0.3))
	sk.set_bone_pose_scale(id.float, Vector3.ONE * maxf(0.001, back))
	ball_roll = fposmod(ball_roll - speed / size * dt / 0.15, TAU)
	_turn("float", Quaternion(Vector3(0, 0, 1), ball_roll))

func _hop() -> float:
	if not dashing:
		return 0.0
	return {"pounce": 0.62, "hop": 0.38}.get(st.dash, 0.0) * 4.0 * dash_u * (1.0 - dash_u)

## Drops the hips until the standing legs reach, then solves each leg to its foot.
func _legs(dt: float) -> void:
	var hips_q := _whole("hips")
	var hips_at := _at("hips")
	var goals: Array[Vector3] = []
	var dip := 0.0
	for f in feet:
		var g := _ankle(f)
		goals.append(g)
		if f.air:
			continue
		var root := _root(f, hips_at, hips_q)
		var flat := Vector2(root.x - g.x, root.z - g.z).length()
		var reach := (f.l1 + f.l2) * 0.992
		var need := root.y - g.y - sqrt(maxf(0.04, reach * reach - flat * flat))
		if need > 0.26 and dead_t < 0.0 and f.since > 0.05:       # too far to stand on: take a quick step instead of squatting
			_lift(f, false, 0.11)
			continue
		dip = maxf(dip, need)
	dip = clampf(dip, 0.0, 0.24) if dead_t < 0.0 else 0.0
	wait_dip = lerpf(wait_dip, dip, 1.0 - exp(-dt * (40.0 if dip > wait_dip else 13.0)))
	if wait_dip > 0.0005:
		hips_at.y -= wait_dip
		_put("hips", hips_at)
	for i in feet.size():
		var f := feet[i]
		var off := wrapf(f.yaw - yaw, -PI, PI)
		var knee := off * 0.5
		var foot_q := Quaternion(Vector3.UP, off) * Quaternion(Vector3(0, 0, 1), deg_to_rad(f.pitch))
		f.thigh = _limb(f, _root(f, hips_at, hips_q), goals[i], Vector3(cos(knee), 0.12, -sin(knee)), foot_q)
		if f.toe != "":                                       # toes stay flat while the heel rises, and curl a little in the air
			var bend := clampf(-f.pitch, 0.0, 58.0) * (1.0 if not f.air else 1.0 - _ease(0.05, 0.45, f.u)) - (8.0 if f.air else 0.0)
			_turn(f.toe, Quaternion(Vector3(0, 0, 1), deg_to_rad(bend)))

func _root(f: Foot, hips_at: Vector3, hips_q: Quaternion) -> Vector3:
	if f.up.begins_with("arm"):
		return _at(f.up)
	return hips_at + hips_q * ((rest[f.up] as Vector3) - (rest.hips as Vector3))

## Ankle position for a foot that rolls over its heel when it lands and over its ball when it leaves.
func _ankle(f: Foot) -> Vector3:
	var p := _to_local(f.at)
	var a := deg_to_rad(f.pitch)
	var piv := f.ball if a < 0.0 else f.heel
	var x := piv + (-piv * cos(a) - f.drop * sin(a))
	var y := -piv * sin(a) + f.drop * cos(a)
	var off := f.yaw - yaw
	return Vector3(p.x + x * cos(off), f.y + y, p.y - x * sin(off))

func _limb(f: Foot, root: Vector3, goal: Vector3, pole: Vector3, end_q: Quaternion) -> float:
	var d := goal - root
	var dist := clampf(d.length(), absf(f.l1 - f.l2) + 0.05, (f.l1 + f.l2) * 0.998)
	var dir := d.normalized()
	pole = (pole - dir * pole.dot(dir)).normalized()
	var a := acos(clampf((f.l1 * f.l1 + dist * dist - f.l2 * f.l2) / (2.0 * f.l1 * dist), -1.0, 1.0))
	var knee := root + (dir * cos(a) + pole * sin(a)) * f.l1
	var hinge := dir.cross(pole)
	var q1 := (_frame((root - knee).normalized(), hinge) * f.b1.transposed()).get_rotation_quaternion()
	var q2 := (_frame((knee - root - dir * dist).normalized(), hinge) * f.b2.transposed()).get_rotation_quaternion()
	_face(f.up, q1)
	_face(f.lo, q2)
	_turn(f.end, _limit(f.end, _whole(f.lo).inverse() * end_q))
	if id.has("legtwist" + f.up.right(2)):                 # the top of the thigh follows the hip, not the knee
		var axis := -f.b1.y
		_turn("legtwist" + f.up.right(2), Quaternion.IDENTITY.slerp(_spin_about(_whole(over[f.up]).inverse() * q1, axis).inverse(), 0.5))
	var t := knee - root
	return rad_to_deg(atan2(t.x, -t.y))

## Skirts and coat tails are pushed by the thighs, so legs never cut through the cloth.
func _skirts(dt: float) -> void:
	if hold == "beast" or not id.has("skirt_f") or not id.has("skirt_b"):
		return
	var hips := rad_to_deg(_whole("hips").get_euler().z)
	var most := maxf(0.0, maxf(feet[0].thigh, feet[1].thigh) - hips - 10.0)
	var least := minf(0.0, minf(feet[0].thigh, feet[1].thigh) - hips + 6.0)
	var blow := maxf(-46.0, _spring("s2", -minf(speed, 9.0) * 5.0, dt, 60.0, 6.0)) + sin(clock * 9.0) * 2.5 * moving
	var push: float = {"fiammetta": 0.16, "rosaria": 0.52, "munaciello": 0.70, "sasa": 0.70}.get(key, 0.80)                  # long robes hang from the knee, not the thigh
	var f := maxf(most * push, _spring("s1", -speed * 1.5, dt, 70.0, 7.0))
	var b := minf(least * push + 4.0, blow)
	if dead_t >= 0.0:
		f = clampf(f, -10.0, 40.0)
		b = clampf(b, -20.0, 10.0)
	var sway := clampf(springs.get("bank", Vector2.ZERO).x, -14.0, 14.0)
	for s: Array in [["skirt_f", f], ["skirt_b", b]]:
		var q := Basis.from_euler(Vector3(-sway * 0.6, 0, s[1]) * (PI / 180.0)).get_rotation_quaternion()
		now[s[0]] = (now[s[0]] as Quaternion).slerp(q, 1.0 - exp(-dt * 38.0))
		_turn(s[0], now[s[0]])

# ---------------------------------------------------------------- people

func _person(dt: float) -> void:
	var p := phase * TAU
	var duty: float = st.duty
	var mid := (phase - duty * 0.5) * TAU                   # zero when the weight is right over the right foot
	var breathe := sin(clock * 1.7)
	var still := 1.0 - moving
	var busy := moving > 0.15 or atk_w > 0.02 or cst_w > 0.02 or dashing or stunned or channeling or end_w > 0.01 or dead_t >= 0.0
	ease = move_toward(ease, 0.0 if busy else 1.0, dt * (14.0 if busy else 3.2))
	var at_ease := ease * ease * (3.0 - 2.0 * ease)
	var lean: float = _spring("lean", float(st.lean) * 1.3 * run * moving, dt, 150.0, 15.0)
	var bank: float = _spring("bank", clampf(-turn * 2.6, -15.0, 15.0) * moving, dt, 80.0, 10.0)
	# Hips: lowest over the planted foot at a run, swinging from foot to foot
	var shift := (sin(clock * 0.62 + sin(clock * 0.21) * 1.5) * (0.45 if own else 1.0) + float(own.get("hip", 0.0)) * 25.0 * at_ease) * still       # idle: weight moves from leg to leg
	var bob: float = -float(st.bounce) * 1.35 * cos(mid * 2.0) * run * moving - (0.035 * run + 0.012) * moving - still * (0.012 + 0.005 * breathe + 0.012 * absf(shift))
	var hip_yaw: float = float(st.twist) * cos(p) * moving
	var hip_roll: float = (-3.5 - 60.0 * float(st.sway)) * cos(mid) * moving - shift * 2.4
	var side: float = float(st.sway) * cos(mid) * moving + shift * 0.030
	var crouch: float = float(st.crouch) + _ch(DROP) + (0.02 if channeling else 0.0) + 0.13 * landed * landed
	var hop := _hop()
	var com := Vector2(clampf(springs.com_x.x, -0.16, 0.16), clampf(springs.com_z.x, -0.16, 0.16))
	var hips_at: Vector3 = rest.hips + Vector3(com.x + _ch(PX) * 1.5 * still, bob - _spring("drop", crouch, dt, 420.0, 38.0) + hop, side + com.y)
	if key == "fiammetta":
		hips_at.y += (0.05 + sin(clock * 1.9) * 0.03) * (1.0 if dead_t < 0.0 else 0.0)
	var pitch := lean
	var dash_style: String = st.dash if dashing else ""
	match dash_style:
		"charge": pitch += 24.0
		"pounce": pitch += lerpf(10.0, 34.0, dash_u)
		"ride": pitch = 14.0
		"glide": pitch += 20.0
		"hop": pitch -= 16.0 * sin(dash_u * PI)
	if dash_style != "":
		hips_at.y -= {"charge": 0.08, "ride": 0.12}.get(dash_style, 0.0)
	_add("hips", hip_roll + bank * 0.5, hip_yaw, -pitch * 0.42)
	# The spine counters the hips, so the shoulders swing against the legs
	var chest_yaw := -hip_yaw * 1.9
	var look_c := clampf(rad_to_deg(look), -80.0, 80.0)
	_add("spine", -hip_roll * 0.7, chest_yaw * 0.4 + look_c * 0.10, -pitch * 0.34 + breathe * 0.7 * still)
	_add("chest", -hip_roll * 0.5 + bank * 0.25, chest_yaw * 0.6 + look_c * 0.18, -pitch * 0.24 - breathe * 1.2)
	var idle_look := sin(clock * 0.43) * sin(clock * 0.29) * 26.0 * still * (1.0 - clampf(absf(look_c) / 8.0, 0.0, 1.0))
	_add("neck", 0, idle_look * 0.4 + look_c * 0.22, pitch * 0.40)
	_add("head", -bank * 0.6, idle_look * 0.6 - chest_yaw * 0.55 + look_c * 0.36, pitch * 0.42 + breathe * 0.6 + cos(mid * 2.0 - 0.6) * 2.0 * run * moving)
	_arms(dt, p, breathe)
	if own and at_ease > 0.0:
		var bend: float = own.get("fold", 0.0) * at_ease
		var round_: float = own.get("tw", 0.0) * at_ease
		var over_: float = own.get("side", 0.0) * at_ease
		_add("spine", over_ * 0.5, round_ * 0.4, -bend * 0.5)
		_add("chest", over_ * 0.5, round_ * 0.6, -bend * 0.5)
		_add("head", -over_ * 0.5 + float(own.get("tilt", 0.0)) * at_ease, -round_ * 0.9, bend * 0.7 - float(own.get("nod", 0.0)) * at_ease)
	# Attack and cast drive the whole body from the hips up
	if end_w > 0.01 and dead_t < 0.0:
		var e: Array = RigStyle.ENDS[ending if ending != "" else "won"]
		_add("chest", 0, 0, -float(e[FOLD]) * end_w)
		_add("head", 0, 0, (10.0 + 5.0 * sin(clock * 7.0) if ending == "won" else -22.0) * end_w)
	var tw := _ch(TW)
	var fold := _ch(FOLD)
	var tilt := _ch(SIDE)
	_add("hips", tilt * 0.3, tw * 0.34, -fold * 0.18)
	_add("spine", tilt * 0.4, tw * 0.34, -fold * 0.40)
	_add("chest", tilt * 0.5, tw * 0.40, -fold * 0.46)
	_add("neck", 0, -tw * 0.42, fold * 0.36)
	_add("head", -tilt * 0.6, -tw * 0.40, fold * 0.42)
	# Being hit
	var hz := clampf(_spring("hit_z", 0.0, dt, 170.0, 15.0), -34.0, 34.0)
	var hx := clampf(_spring("hit_x", 0.0, dt, 170.0, 15.0), -18.0, 18.0)
	var hy := clampf(_spring("hit_y", 0.0, dt, 170.0, 15.0), -20.0, 20.0)
	_add("spine", hx * 0.5, hy * 0.5, hz * 0.5)
	_add("chest", hx * 0.6, hy * 0.7, hz * 0.7)
	_add("head", hx * -0.5, hy * 0.5, hz * -0.7)
	if stunned and dead_t < 0.0:
		_add("spine", sin(clock * 2.6) * 5.0, 0, -8.0)
		_add("chest", sin(clock * 2.6 - 0.5) * 7.0, 0, -15.0)
		_add("head", sin(clock * 2.6 - 1.1) * 14.0, cos(clock * 2.6) * 12.0, -20.0)
	if key == "concetta" and cast_kind == "nova" and cst_w > 0.0 or (like == "nunzia" and cast_kind == "nova" and cst_w > 0.0):
		spin = 360.0 * _ease(cast_len * 0.45, cast_len + 0.22, cast_t)
	elif key == "kapi" and cast_slot == 0 and cst_w > 0.0:
		spin = 180.0 * _ease(0.0, cast_len * 0.62, cast_t) * (1.0 - _ease(cast_len + 0.16, cast_len + 0.34, cast_t))
	else:
		spin = 0.0
	if dead_t >= 0.0:
		hips_at = _die(hips_at)
	_put("hips", hips_at)
	sk.rotation.y = deg_to_rad(spin)
	# The body gathers for a blow and stretches into it
	var load_ := maxf(atk_w * _ease(0.0, 0.5, swing_t / swing_wind) * (1.0 if swing_t < swing_wind * 0.72 else 0.0), cst_w * _ease(0.0, 0.5, cast_t / cast_len) * (1.0 if cast_t < cast_len * 0.72 else 0.0))
	var hit := maxf(atk_w if swing_t >= swing_wind * 0.72 and swing_t < swing_wind + 0.05 else 0.0, cst_w if cast_t >= cast_len * 0.72 and cast_t < cast_len + 0.05 else 0.0)
	var squash := clampf(_spring("squash", load_ * 0.045 - hit * 0.050 + 0.05 * landed, dt, 900.0, 34.0), -0.08, 0.08) if dead_t < 0.0 else 0.0
	sk.scale = Vector3(1.0 + squash * 0.15, 1.0 - squash, 1.0 + squash * 0.15)      # hardly wider, or the feet would slide
	_floats(dt)

## Things that hover round the hero lag behind and spin faster when magic is worked.
func _floats(dt: float) -> void:
	if not id.has("float") or key not in ["fiammetta", "pasquale", "assunta"]:
		return
	var fall_u := _ease(0.0, 0.8, dead_t)
	_turn("float", _euler(0, fposmod(clock * 34.0 + _spring("orb", cst_w * 150.0, dt, 30.0, 6.0), 360.0), sin(clock) * 4.0 + clampf(-speed * 2.5, -14.0, 0.0)))
	_put("float", rest.float + Vector3(_spring("orbx", -vel.length() * 0.035, dt, 40.0, 6.0), sin(clock * 1.4) * 0.05 - fall_u * 0.9 + 0.15 * cst_w, 0))

## Cloth, hair and straps: every joint is a weight on a string of fixed length. Air drags on it, the cloth's stiffness pulls it back to
## its cut, legs push it aside. Worked out over the ground, so running, turning, leaping and stopping all show in it by themselves.
func _cloth(dt: float) -> void:
	if chains.is_empty() or dt <= 0.0:
		return
	var ground := Transform3D(Basis(Vector3.UP, yaw), Vector3(spot.x, 0, spot.y) / size)      # from the body to the ground it stands on
	var body := ground.affine_inverse()
	var chest_at := _at("chest")
	var chest_q := _whole("chest")
	var legs: Array = []
	for f in feet:
		if f.up.begins_with("leg"):
			legs.append([_at(f.up), _at(f.lo), _at(f.end)])
	var gust := Vector3(sin(clock * 1.3) + 0.6 * sin(clock * 3.1), 0, cos(clock * 0.9)) * 0.55
	var steps := maxi(1, ceili(dt / 0.021))
	var h := dt / steps
	for ch in chains:
		var limit := cos(deg_to_rad(ch.bend))
		for step in steps:
			var q := _whole(over[ch.bones[0]])
			var root_q := q
			var head := _at(ch.bones[0])
			for i in ch.bones.size():
				var rest_v := ch.vec[i]
				var length := rest_v.length()
				var goal_g := ground * (head + q * rest_v)
				if ch.tip[i] == Vector3.INF or (ch.tip[i] - goal_g).length() > 1.6:
					ch.tip[i] = goal_g
					ch.last[i] = Vector3.ZERO
				var v := ch.last[i] * exp(-ch.air * h)
				v += (gust + Vector3(0, -ch.weight * 0.35, 0)) * h
				v += (goal_g - ch.tip[i]) * ch.hold * h
				var p: Vector3 = body * (ch.tip[i] + v * h)
				var dir := (p - head).normalized()
				var want_dir := (q * rest_v) / length
				if dir.dot(want_dir) < limit:
					dir = want_dir.slerp(dir, deg_to_rad(ch.bend) / maxf(0.01, dir.angle_to(want_dir))).normalized()
				p = head + dir * length
				if ch.back > -5.0:                       # never through the back
					var l := chest_q.inverse() * (p - chest_at)
					var most: float = minf(ch.back, (rest[ch.bones[i]] + rest_v).x + 0.10) - rest.chest.x
					if l.x > most and l.y > -0.75:
						p += chest_q * Vector3(most - l.x, 0, 0)
				for b: Array in legs:
					for seg in 2:
						var near := Geometry3D.get_closest_point_to_segment(p, b[seg], b[seg + 1])
						var away := p - near
						if away.length() < 0.13:
							p = near + (away.normalized() if away.length() > 0.001 else Vector3.LEFT) * 0.13
				dir = (p - head).normalized()
				p = head + dir * length
				var g: Vector3 = ground * p
				ch.last[i] = (g - ch.tip[i]) / h
				ch.tip[i] = g
				var turn_q := Quaternion(want_dir, dir) * q
				if step == steps - 1:
					_face(ch.bones[i], turn_q)
				q = root_q.slerp(turn_q, ch.curl)
				head = p

## Falling: the knees go first, then the body tips, and the feet stay on the ground for as long as they can.
func _die(at: Vector3) -> Vector3:
	var t := dead_t
	var knees := _ease(0.0, 0.26, t)
	var tip := _ease(0.16, 0.66, t)
	var rock := sin(clampf((t - 0.66) / 0.22, 0.0, 1.0) * PI) * 3.0           # settles after hitting the ground
	var how: String = st.fall
	var low: float = {"kneel": 0.40, "sit": 0.30, "sink": 0.36}.get(how, 0.19)
	match how:
		"back", "plank":
			var stiff := 1.0 if how == "plank" else 0.0
			at.x += lerpf(-0.10 * knees, -0.62 if stiff > 0.0 else -0.44, tip)
			at.y = lerpf(at.y - 0.16 * knees * (1.0 - stiff), low, tip * tip)
			_add("hips", 6.0 * tip, 16.0 * tip * (1.0 - stiff), 82.0 * tip * tip + rock)
			_add("chest", 0, 0, (-16.0 * knees * (1.0 - tip) + 10.0 * sin(tip * PI)) * (1.0 - stiff))
			_add("head", 16.0 * tip, 20.0 * tip * (1.0 - stiff), -18.0 * knees * (1.0 - tip) + 10.0 * tip)
		"front":
			at.x += 0.06 * knees + 0.34 * tip
			at.y = lerpf(at.y - 0.34 * knees, low, tip * tip)
			_add("hips", -5.0 * tip, -14.0 * tip, -84.0 * tip * tip - rock)
			_add("spine", 0, 0, 12.0 * sin(tip * PI))
			_add("chest", 0, 0, -18.0 * knees * (1.0 - tip) + 4.0 * tip)
			_add("head", 0, 34.0 * tip, 24.0 * tip)
			_trail(0.86, tip)
		"kneel":
			var slump := _ease(0.25, 1.0, t)
			at.x += 0.10 * knees
			at.y = lerpf(at.y, (rest.shin_r as Vector3).y * 0.98 + 0.03, _ease(0.0, 0.42, t))
			_add("hips", 0, 0, -10.0 * slump)
			_add("spine", 4.0 * slump, 0, -20.0 * slump - rock)
			_add("chest", 5.0 * slump, 0, -26.0 * slump)
			_add("head", 8.0 * slump, 6.0 * slump, -34.0 * slump)
			_trail(0.42, _ease(0.05, 0.42, t))
		"sit":
			at.x += -0.26 * _ease(0.0, 0.5, t)
			at.y = lerpf(at.y, low, _ease(0.05, 0.50, t))
			_add("hips", 0, 0, 14.0 * tip + rock)
			_add("chest", 0, 0, -20.0 * _ease(0.4, 0.9, t))
			_add("head", 10.0 * tip, 0, -34.0 * _ease(0.45, 1.0, t))
		"sink":
			var s := _ease(0.0, 0.85, t)
			at.y = lerpf(at.y, low, s)
			_add("hips", 0, 40.0 * s, -8.0 * s)
			_add("chest", 14.0 * s, 0, -30.0 * s)
			_add("head", 16.0 * s, 0, -30.0 * s)
			_trail(0.34, s)
	return at

## Lets the feet drag behind a body that goes down forward or on its knees.
func _trail(back: float, k: float) -> void:
	for f in feet:
		var here := _to_local(f.at)
		var goal := Vector2(-back + 0.06 * f.side, f.home.y * 1.05)
		f.at = _to_world(here.lerp(goal, k * 0.35 if k < 1.0 else 1.0))
		f.pitch = lerpf(f.pitch, -82.0, k * 0.35)
		f.y = lerpf(f.y, 0.0, 0.3)

func _arms(dt: float, p: float, breathe: float) -> void:
	var swing: float = cos(p - 0.35) * lerpf(16.0, 40.0, run) * moving       # each arm swings against its own leg
	var r := Vector3(27.0, 0, -swing)
	var l := Vector3(27.0, 0, swing)
	var re := 14.0 + 58.0 * run * moving + maxf(0.0, -swing) * 0.5
	var le := 14.0 + 58.0 * run * moving + maxf(0.0, swing) * 0.5
	var twr := 0.0
	var twl := 0.0
	var go := run * moving
	match String(st.carry):
		"shoulder":                                      # over the shoulder on the move
			r = Vector3(lerpf(18.0, 30.0, go), 0, lerpf(22.0, 34.0, go) - swing * 0.18)
			re = lerpf(74.0, 118.0, go)
		"pendulum":
			r = Vector3(lerpf(10.0, 2.0, go), 0, lerpf(16.0, 2.0, go) - swing * 0.5)
			re = lerpf(60.0, 38.0, go)
			l = Vector3(6.0, 0, swing * 0.8)
			le = lerpf(24.0, 60.0, go)
		"swept":                                         # blades swept back, body low
			r = Vector3(lerpf(10.0, -4.0, go), 0, lerpf(20.0, -36.0, go) - swing * 0.45)
			l = Vector3(lerpf(10.0, -4.0, go), 0, lerpf(20.0, -36.0, go) + swing * 0.45)
			re = lerpf(64.0, 40.0, go)
			le = lerpf(64.0, 40.0, go)
		"cane":
			r = Vector3(17.0, 0, lerpf(34.0, 40.0, go) - swing * 0.55)
			re = lerpf(58.0, 50.0, go)
			l = Vector3(lerpf(34.0, 24.0, go), 0, lerpf(8.0, swing * 0.8, go))
			le = lerpf(82.0, 96.0, go)
		"parcel":                                        # a parcel hangs from the right hand, the left one is in no hurry either
			r = Vector3(16.0, 0, lerpf(20.0, 24.0, go) - swing * 0.35)
			re = lerpf(46.0, 54.0, go)
			l = Vector3(14.0, 0, swing * 0.9)
			le = lerpf(16.0, 30.0, go)
		"lamp":
			r = Vector3(17.0, 0, lerpf(34.0, 46.0, go) - swing * 0.22)
			re = lerpf(58.0, 48.0, go)
		"trail":
			r = Vector3(lerpf(12.0, -10.0, go), 0, lerpf(26.0, -6.0, go) + breathe * 2.0)
			re = lerpf(60.0, 26.0, go)
			l = Vector3(lerpf(8.0, -14.0, go), 0, lerpf(20.0, -14.0, go) - breathe * 2.0)
			le = lerpf(64.0, 20.0, go)
		"free":                                          # loose arms, out for balance
			r.x = lerpf(20.0, -6.0, go)
			l.x = lerpf(20.0, -6.0, go)
		"strum":                                         # the hands are put on the strings later, in _play
			r = Vector3(16.0, 0, 34.0)
			l = Vector3(16.0, 0, 34.0)
			re = 70.0
			le = 70.0
			var hit := _recoil()
			_add("spine", 0, 0, hit * 9.0)
			_add("chest", 0, sin(clock * 3.1) * 4.0 * (1.0 - go), hit * 7.0)
			_add("head", sin(clock * 3.1) * 5.0 * (1.0 - go), 0, hit * 8.0)
		"gun":
			# Shouldered while firing, held low across the body while running
			var low := 1.0 - _aiming()
			var kick := _recoil()
			var big := 1.6
			r = Vector3(26.0, 0, lerpf(46.0, 12.0 - swing * 0.30, low) - kick * 24.0 * big)
			re = lerpf(72.0, 66.0, low) + kick * 26.0 * big
			l = Vector3(lerpf(32.0, 20.0, low), 0, lerpf(66.0, 34.0 - swing * 0.30, low) - kick * 12.0)
			twl = lerpf(-40.0, -26.0, low)
			le = lerpf(34.0, 62.0, low)
			_add("chest", 0, lerpf(-14.0, 0.0, low), kick * 10.0 * big)
			_add("spine", 0, 0, kick * 6.0 * big)
			_add("head", 0, lerpf(14.0, 0.0, low), -kick * 5.0 * big)
	if dashing:
		match String(st.dash):
			"charge":                                       # shoulder down, weapon over the other one
				r = Vector3(34.0, 0, 30.0)
				re = 122.0
				l = Vector3(46.0, 0, 66.0)
				le = 122.0
				_add("chest", 0, -34.0, 0)
				_add("head", 0, 28.0, 0)
			"pounce":
				var cut := _ease(0.45, 0.95, dash_u)
				r = Vector3(lerpf(-40.0, 20.0, cut), 0, lerpf(120.0, 58.0, cut))
				l = Vector3(lerpf(-40.0, 20.0, cut), 0, lerpf(120.0, 58.0, cut))
				re = lerpf(80.0, 10.0, cut)
				le = lerpf(80.0, 10.0, cut)
			"ride":                                         # hands on the bars
				r = Vector3(12.0, 0, 52.0)
				l = Vector3(12.0, 0, 52.0)
				re = 22.0
				le = 22.0
			"glide":
				r = Vector3(-26.0, 0, -34.0)
				l = Vector3(-26.0, 0, -34.0)
				re = 14.0
				le = 14.0
	# Attack, then cast, take over the arms
	if hold != "aim":
		r = r.lerp(Vector3(atk[RX], 0, atk[RZ]), atk_w)
		re = lerpf(re, atk[RE], atk_w)
		l = l.lerp(Vector3(atk[LX], 0, atk[LZ]), atk_w)
		le = lerpf(le, atk[LE], atk_w)
		r = r.lerp(Vector3(cst[RX], 0, cst[RZ]), cst_w)
		re = lerpf(re, cst[RE], cst_w)
		l = l.lerp(Vector3(cst[LX], 0, cst[LZ]), cst_w)
		le = lerpf(le, cst[LE], cst_w)
	if read_w > 0.01:               # both hands on the paper, elbows in
		r = r.lerp(Vector3(13.0, 0, 82.0), read_w)
		l = l.lerp(Vector3(13.0, 0, 82.0), read_w)
		re = lerpf(re, 10.0, read_w)
		le = lerpf(le, 10.0, read_w)
	if channeling:
		r = Vector3(8.0, 0, 62.0)
		re = 72.0 + sin(clock * 2.0) * 4.0
		l = Vector3(8.0, 0, 62.0)
		le = 72.0 + sin(clock * 2.0 + 0.6) * 4.0
		twl = 0.0
		_add("head", 0, 0, 9.0)
	if stunned:
		var loll := sin(clock * 2.6 - 0.8) * 8.0
		r = Vector3(24.0, 0, 6.0 + loll)
		l = Vector3(24.0, 0, 6.0 - loll)
		re = 12.0
		le = 12.0
	if dead_t >= 0.0:
		var f := _ease(0.0, 0.7, dead_t)
		var throw := sin(_ease(0.05, 0.6, dead_t) * PI)      # arms fly out as the body drops
		if String(st.fall) in ["back", "plank"]:
			r = r.lerp(Vector3(-46.0 - 14.0 * throw, 0, 30.0 + 60.0 * throw), f)
			l = l.lerp(Vector3(-52.0 - 14.0 * throw, 0, 22.0 + 70.0 * throw), f)
		elif String(st.fall) == "front":
			r = r.lerp(Vector3(-30.0, 0, 120.0), f)
			l = l.lerp(Vector3(-34.0, 0, 96.0), f)
		else:
			r = r.lerp(Vector3(8.0, 0, 34.0), f)
			l = l.lerp(Vector3(10.0, 0, 26.0), f)
		re = lerpf(re, 24.0, f)
		le = lerpf(le, 30.0, f)
	if end_w > 0.01 and dead_t < 0.0:
		var e: Array = RigStyle.ENDS[ending if ending != "" else "won"]
		var pump := (sin(clock * 7.0) * 9.0) if ending == "won" else 0.0
		r = r.lerp(Vector3(e[RX], 0, e[RZ] + pump), end_w)
		re = lerpf(re, float(e[RE]) - pump, end_w)
		l = l.lerp(Vector3(e[LX], 0, e[LZ] - pump * 0.6), end_w)
		le = lerpf(le, e[LE], end_w)
	var jolt: float = clampf((springs.get("hit_z", Vector2.ZERO) as Vector2).x, -30.0, 30.0)      # arms are thrown the other way
	var jolt_x: float = absf((springs.get("hit_x", Vector2.ZERO) as Vector2).x)
	var goal := [r.x + breathe * 0.8 - jolt_x * 0.5, r.z + jolt * 0.6, re + absf(jolt) * 0.5, twr, l.x + breathe * 0.8 - jolt_x * 0.9, l.z + jolt * 1.3, le + absf(jolt) * 0.8, -twl]
	var k := 1.0 - exp(-dt * _haste())
	for i in 8:
		arm_now[i] = lerpf(arm_now[i], goal[i], k)

## How closely arms and weapon follow their poses: gently at rest, exactly as a blow lands.
func _haste() -> float:
	if dead_t >= 0.0:
		return 20.0
	var near := _ease(0.15, 0.55, swing_t / swing_wind) if swing_t < swing_wind + 0.25 else 0.0
	near = maxf(near, _ease(0.15, 0.55, cast_t / cast_len) if cast_t < cast_len + 0.25 else 0.0)
	return lerpf(30.0, 400.0, near)

## Turns the arm angles into directions, then sets collar bones, arms, hands, fingers and weapon. A pose is a direction in chest
## space, so it does not matter how the arms were held on the resting model.
func _reach(dt: float) -> void:
	var chest := _whole("chest")
	for i in 2:
		var a := arms[i]
		var q := _euler(a.side * arm_now[i * 4], a.side * -arm_now[i * 4 + 3] if a.side < 0.0 else arm_now[3], arm_now[i * 4 + 1])
		a.up = q * Vector3(0, -0.743, 0.669 * a.side)                            # poses count from an arm held 42 degrees out
		a.lo = q * _euler(0, 0, arm_now[i * 4 + 2]) * Vector3(0.262, -0.766, 0.587 * a.side)
		_elbow(a, q)
		_arm(a, chest)
	_at_ease(chest)
	_weapon(dt)
	_grip(dt)

## Puts the free hands where this hero likes to have them.
func _at_ease(chest: Quaternion) -> void:
	for i in 2:
		var k := "rl"[i]
		if not own.has(k) or ease < 0.01:
			_turn("hand_" + k, Quaternion.IDENTITY)
			continue
		var o: Array = own[k]
		var on := _ease(float(own.get("rest", 0.0)) - 0.1, float(own.get("rest", 0.0)) + 0.1, 0.5 + 0.5 * sin(clock * 0.8 + 1.2))      # comes in bursts
		var at: Vector3 = (o[1] as Vector3) + (own.get("wag", Vector3.ZERO) as Vector3) * sin(clock * float(own.get("beat", 1.0))) * on
		var turn_ := chest if o[0] != "hips" else _whole("hips")
		_bring(arms[i], _at(o[0]) + turn_ * at, ease, 0.28 * arms[i].l2, o[2])
		var w: Vector3 = o[3] * ease
		_turn("hand_" + k, _euler(w.x, w.y, w.z))

## Bends the elbow only the way elbows go, and finds the axis it bends about.
func _elbow(a: Arm, q: Quaternion) -> void:
	var usual := q * Vector3(0, 0.669 * a.side, 0.743)
	var n := a.up.cross(a.lo)
	var angle := rad_to_deg(a.up.angle_to(a.lo))
	a.hinge = usual.slerp(n.normalized(), _ease(6.0, 22.0, angle)).normalized() if n.length() > 0.02 else usual
	a.hinge = (a.hinge - a.up * a.hinge.dot(a.up)).normalized()
	a.lo = Quaternion(a.hinge, deg_to_rad(clampf(angle, ELBOW.x, ELBOW.y))) * a.up

func _arm(a: Arm, chest: Quaternion) -> void:
	if id.has("clav_" + a.q):                    # the shoulder rises with a lifted arm and goes along with a reach
		var lift := clampf((a.up.y + 0.35) / 1.35, 0.0, 1.0) * 30.0
		var fore := clampf(a.up.x, -0.6, 1.0) * 15.0
		_turn("clav_" + a.q, _euler(-a.side * lift, a.side * fore, 0))
	var whole := chest * (_frame(-a.up, a.hinge) * a.b1.transposed()).get_rotation_quaternion()
	if own_axes:
		var from := _whole(over["arm_" + a.q])
		var roll := rad_to_deg(_angle_about(from.inverse() * whole, a.d1))
		var fix := Quaternion(a.up, deg_to_rad(clampf(roll, -80.0, 80.0) - roll))
		a.hinge = fix * a.hinge
		a.lo = fix * a.lo
		whole = chest * fix * chest.inverse() * whole
	_face("arm_" + a.q, whole)
	if id.has("armtwist_" + a.q):                # skin near the shoulder turns less than the elbow does
		var roll := _spin_about(_whole(over["arm_" + a.q]).inverse() * whole, a.d1)
		_turn("armtwist_" + a.q, _cap(Quaternion.IDENTITY.slerp(roll.inverse(), 0.55), 60.0))
	_face("fore_" + a.q, chest * (_frame(-a.lo, a.hinge) * a.b2.transposed()).get_rotation_quaternion())

## Turns a hand to hold something lying along `along` (its direction on the resting body): the wrist bends as little as it can, the
## forearm takes the roll, and what is left over slips inside the fist.
func _hand(a: Arm, held: Quaternion, along: Vector3, firm: float) -> void:
	var fore := _whole("fore_" + a.q)
	var roll := _spin_about(held.inverse() * fore, along)
	var rel := fore.inverse() * (held * roll)
	var twist := _cap(_spin_about(rel, a.d2), 80.0)
	var bend := _cap(rel * _spin_about(rel, a.d2).inverse(), 58.0)
	var q := _limit("hand_" + a.q, Quaternion.IDENTITY.slerp(bend * twist, firm))
	_turn("hand_" + a.q, q)
	if id.has("foretwist_" + a.q):
		_turn("foretwist_" + a.q, _spin_about(q, a.d2).slerp(Quaternion.IDENTITY, 0.45))

## Fingers close round a weapon, tighten for a blow, spread for a spell and go slack in defeat.
func _fist(a: Arm, curl: float, dt: float) -> void:
	a.curl = lerpf(a.curl, curl, 1.0 - exp(-dt * 22.0))
	for f: Array in a.fingers:
		sk.set_bone_pose_rotation(f[0], (f[1] as Quaternion) * Quaternion(Vector3.RIGHT, deg_to_rad(clampf((a.curl + f[4] * (1.0 - a.curl)) * f[2], -8.0, f[2]))))

func _grip(dt: float) -> void:
	var tight := 0.80
	var open := 0.26 + 0.05 * sin(clock * 0.7) + 0.22 * run * moving
	if atk_w > 0.05 or cst_w > 0.05:
		tight = 0.92
		open = lerpf(open, 0.62, atk_w)
		if cst_w > 0.05:
			open = lerpf(open, 0.55 if cast_t < cast_len * 0.7 else -0.06, cst_w)
	if stunned or dead_t > 0.15:
		tight = 0.35 if dead_t > 0.0 else 0.6
		open = 0.16
	_fist(arms[0], tight, dt)
	_fist(arms[1], maxf(open, 0.80) if id.has("prop_l") and hold == "knives" else lerpf(open, 0.84, off_grip), dt)

## 1 while a gun is at the shoulder, falling to a ready position between shots and to the hip when moving on.
func _aiming() -> float:
	if dead_t >= 0.0:
		return 0.0
	var keep := 1.1 - 0.75 * moving
	var up := maxf(_ease(0.0, swing_wind * 0.5, swing_t) * (1.0 - _ease(swing_wind + keep * 0.7, swing_wind + keep, swing_t)), _ease(0.0, cast_len * 0.5, cast_t) * (1.0 - _ease(cast_len + keep * 0.6, cast_len + keep * 0.9, cast_t)))
	return maxf(up, 0.8 if dashing and String(st.dash) == "hop" else 0.0)

func _recoil() -> float:
	var a := _ease(swing_wind * 0.98, swing_wind + 0.03, swing_t) * (1.0 - _ease(swing_wind + 0.05, swing_wind + 0.30, swing_t))
	var c := _ease(cast_len * 0.98, cast_len + 0.03, cast_t) * (1.0 - _ease(cast_len + 0.06, cast_len + 0.42, cast_t)) * (1.9 if cast_slot == 3 else 1.3)
	if cast_kind == "buff":
		c = 0.0
	return maxf(a, c) if dead_t < 0.0 else 0.0

## The weapon is aimed in body space, so it stays level or upright however the arm is bent. The hand then turns to hold it.
func _weapon(dt: float) -> void:
	var go := run * moving
	var step := sin(phase * TAU * 2.0) * 4.0 * moving
	var sway := sin(clock * 1.6) * 2.0 + step
	var e := Vector3.ZERO
	match String(st.carry):
		"shoulder": e = Vector3(0, lerpf(-12.0, -6.0, go), lerpf(58.0, 142.0, go) + sway)
		"pendulum": e = Vector3(0, -14.0, lerpf(40.0, -24.0, go) + sway * 1.5 - cos(phase * TAU) * 22.0 * go)
		"swept": e = Vector3(0, 0, lerpf(14.0, -150.0, go) + sway)
		"cane": e = Vector3(sway * 0.6, 0, -4.0 + sin(phase * TAU) * 14.0 * go + sway * 0.5)
		"lamp": e = Vector3(sway * 0.6, 0, lerpf(-4.0, -16.0, go) + sway)
		"trail": e = Vector3(0, 0, lerpf(-8.0, 60.0, go) + sway)
		"parcel": e = Vector3(sin(clock * 1.3) * 2.0, 0, sin(phase * TAU - 0.9) * 20.0 * go + sway * 0.6 - 10.0 * go)      # it swings after him
		"gun":
			var low := 1.0 - _aiming()
			e = Vector3(0, lerpf(0.0, 24.0 + sin(phase * TAU) * 7.0 * go, low), lerpf(0.0, -20.0 + sway, low) + _recoil() * 24.0 + 34.0 * cst_lob())
	if hold != "aim":
		if dashing and String(st.dash) == "charge":
			e = Vector3(0, -6.0, 150.0)
		e = Vector3(e.x, lerpf(lerpf(e.y, atk[PY], atk_w), cst[PY], cst_w), lerpf(lerpf(e.z, atk[PZ], atk_w), cst[PZ] + (0.0 if hold != "heavy" else 20.0), cst_w))
	if end_w > 0.01:
		e = e.lerp(Vector3(0, 0, float(RigStyle.ENDS[ending if ending != "" else "won"][PZ]) * (1.0 if hold not in ["staff", "wand"] else 0.15)), end_w)
	if dead_t >= 0.0:
		e = e.lerp(Vector3(70.0, 30.0, 88.0) if String(st.fall) in ["back", "plank", "front"] else Vector3(20.0, -30.0, -20.0 if hold != "staff" else -70.0), _ease(0.1, 0.8, dead_t))
	hold_q = hold_q.slerp(_euler(e.x, e.y, e.z), 1.0 - exp(-dt * maxf(60.0, _haste())))
	var held := hold_q * hold_fix
	_hand(arms[0], held, haft, 1.0 if own_axes else 0.0)
	_face("prop", held)
	if key == "mimi":
		_play(dt)
	else:
		_second_hand(dt, held)

## A lobbed shot is fired with the barrel up.
func cst_lob() -> float:
	return _ease(0.0, cast_len * 0.6, cast_t) * (1.0 - _ease(cast_len + 0.1, cast_len + 0.5, cast_t)) if cast_kind == "blast" and dead_t < 0.0 else 0.0

## Two-handed weapons: solves the left arm so its hand really holds the stock or haft. `off_grip` fades it in and out.
const OFF_GRIP := {"gaetano": Vector3(0.34, -0.02, -0.03), "gennaro": Vector3(0.26, 0.08, -0.03), "concetta": Vector3(0.22, 0.07, -0.03)}

func _second_hand(dt: float, held: Quaternion) -> void:
	var a := arms[1]
	var two := id.has("grip") or OFF_GRIP.has(like)
	var goal := 1.0 if two else 0.0
	if hold == "heavy" and two:
		goal = 1.0 if atk_w > 0.05 and swing_t < swing_wind + 0.24 else 0.0
		if cst_w > 0.05:
			goal = 1.0 if cast_kind in ["cone", "zone"] else 0.0
	if dead_t >= 0.0 or stunned or channeling or end_w > 0.3:
		goal = 0.0
	off_grip = lerpf(off_grip, goal, 1.0 - exp(-dt * 22.0))
	if off_grip > 0.02:
		var palm: float = rest.hand_l.distance_to(rest.prop_l) if id.has("prop_l") else 0.28 * a.l2      # from the wrist to the middle of the palm
		_bring(a, _at("grip") if id.has("grip") else _at("prop") + _whole("prop") * (OFF_GRIP[like] as Vector3), off_grip, palm)
	if own_axes:
		_hand(a, held, haft, off_grip)

## Bends one arm so that its palm is at `at`. The elbow goes toward `pole`: down and out, unless told otherwise.
func _bring(a: Arm, at: Vector3, weight: float, palm: float, pole := Vector3(-0.25, -1.0, -0.55)) -> void:
	var chest := _whole("chest")
	var d := chest.inverse() * (at - _at("arm_" + a.q))
	var l2 := a.l2 + palm
	var dist := clampf(d.length(), absf(a.l1 - l2) + 0.02, (a.l1 + l2) * 0.995)
	var dir := d.normalized()
	pole = (pole - dir * pole.dot(dir)).normalized()
	var bend := acos(clampf((a.l1 * a.l1 + dist * dist - l2 * l2) / (2.0 * a.l1 * dist), -1.0, 1.0))
	var elbow := (dir * cos(bend) + pole * sin(bend)) * a.l1
	a.up = a.up.slerp(elbow / a.l1, weight).normalized()
	a.lo = a.lo.slerp((dir * dist - elbow).normalized(), weight).normalized()
	_elbow(a, Quaternion.IDENTITY)
	_arm(a, chest)

const ASIDE := Vector3(0.0, 0.0, 0.30)

## The mandolin hangs on Mimi's chest, not in a hand: neck out to the left, one hand on the frets, the other across the strings.
func _play(dt: float) -> void:
	off_grip = lerpf(off_grip, 0.0 if dead_t >= 0.0 or stunned else 1.0, 1.0 - exp(-dt * 14.0))
	var loose := sk.get_bone_pose_rotation(id.prop)
	# In the sculpt it lies beside the hand (ASIDE), so that the hand is all there. Let go of, it hangs from the fist.
	var home: Vector3 = sk.get_bone_rest(id.prop).origin + loose * (Vector3(0.0, 0.10, 0.0) - ASIDE)
	if off_grip < 0.02:
		sk.set_bone_pose_position(id.prop, home)
		return
	var neck := Vector3(0.22, 0.42, -1.0).normalized()
	var front := Vector3(1.0, 0.22, 0.0)
	front = (front - neck * front.dot(neck)).normalized()
	var held := sk.get_bone_global_pose(id.chest) * Transform3D(Basis(neck, front, neck.cross(front)), Vector3(0.085, -0.17, 0.05))
	# Idling he picks; for a shot he lifts his hand high and strikes right across
	var load_ := _aiming() * (1.0 - _ease(swing_wind * 0.70, swing_wind, swing_t) * (1.0 - _ease(cast_len * 0.7, cast_len, cast_t)))
	var strum := lerpf(sin(clock * 15.0) * 0.030, -0.15, load_) + _recoil() * 0.12
	_bring(arms[0], held * Vector3(0.03, 0.215 + load_ * 0.05, strum - 0.01), off_grip, 0.28 * arms[0].l2, Vector3(0.05, 0.10, 1.0))
	_bring(arms[1], held * Vector3(0.42 + 0.05 * sin(clock * 3.7), 0.12, 0.03), off_grip, 0.28 * arms[1].l2)
	var want_at := sk.get_bone_global_pose(id.hand_r).affine_inverse() * held * Transform3D(Basis.IDENTITY, -ASIDE)
	sk.set_bone_pose_position(id.prop, home.lerp(want_at.origin, off_grip))
	sk.set_bone_pose_rotation(id.prop, loose.slerp(want_at.basis.get_rotation_quaternion(), off_grip))
	turned.erase("prop")

# ---------------------------------------------------------------- face

## Eyes go to the target first and the head follows; lids blink; brows, jaw and lids show effort, pain, triumph and defeat.
func _face_and_eyes(dt: float) -> void:
	blink_at -= dt
	if blink_at < -0.13:
		blink_at = 0.25 if randf() < 0.15 else randf_range(1.8, 5.5)
	dart_at -= dt
	if dart_at <= 0.0:
		dart_at = randf_range(0.5, 2.4)
		dart = Vector2(randf_range(-6.0, 6.0), randf_range(-3.0, 2.0))
	if not id.has("eye_r") and not id.has("jaw"):
		return
	var load_ := atk_w * (1.0 if swing_t < swing_wind else 0.0) + cst_w * (1.0 if cast_t < cast_len else 0.0)
	var blow := atk_w * _ease(swing_wind * 0.8, swing_wind, swing_t) + cst_w * _ease(cast_len * 0.8, cast_len, cast_t)
	var dead := _ease(0.05, 0.5, dead_t)
	var hurt_ := flinch
	var goal := {
		"jaw": 4.0 * load_ + 17.0 * blow + 15.0 * hurt_ + (14.0 + 3.0 * sin(clock * 6.0) if ending == "won" else 0.0) * end_w + 12.0 * dead + 5.0 * run * moving,
		"brow": -6.0 * load_ - 3.0 * blow - 5.0 * hurt_ + (7.0 if ending == "won" else 2.0) * end_w,
		"sad": -8.0 * load_ + 9.0 * hurt_ + (9.0 if ending == "lost" else 0.0) * end_w,
		"lid": 5.0 * load_ + 30.0 * hurt_ + (8.0 if ending == "won" else 14.0) * end_w + 48.0 * dead + (20.0 + 8.0 * sin(clock * 2.6) if stunned else 0.0),
	}
	var k := 1.0 - exp(-dt * 26.0)
	for n: String in goal:
		face[n] = lerpf(face[n], goal[n], k)
	if key == "pelejo":
		sk.set_bone_pose_scale(id.fore_l, Vector3.ONE * (0.02 if reaching else 1.0))
	if key == "kapi":
		stripped = move_toward(stripped, 1.0 if bare and dead_t < 0.0 else 0.0, dt * (12.0 if bare else 5.0))
		for n: String in ["wear_chest", "wear_spine", "wear_hips", "wear_arm_r", "wear_fore_r", "wear_arm_l", "wear_fore_l"]:
			sk.set_bone_pose_scale(id[n], Vector3.ONE * maxf(0.01, 1.0 - stripped))
		read_w = move_toward(read_w, 1.0 if reading and dead_t < 0.0 else 0.0, dt * 9.0)
		if read_w > 0.0 and news == null:
			news = Creatures.spawn("p_news", true)
			add_child(news)
		if news:
			news.visible = read_w > 0.02
			news.position = Vector3(0.76, 1.26 + 0.015 * sin(clock * 5.0), 0.0) * Vector3(1.0, lerpf(0.75, 1.0, read_w), 1.0)
			news.rotation.z = deg_to_rad(8.0 + 3.0 * sin(clock * 3.1))
			news.scale = Vector3(1.0, lerpf(0.5, 1.15, read_w), 1.15 * maxf(0.05, read_w))
		sk.set_bone_pose_scale(id.prop, Vector3.ONE * maxf(0.01, 1.0 - read_w))
		var leg := maxf(0.0, -_mule_foot().x) / 0.62       # for the blink of the kick the leg is as long as the ability reaches
		sk.set_bone_pose_scale(id.leg_r, Vector3(1.0 + 0.55 * leg, 1.0 + 1.5 * leg, 1.0 + 0.55 * leg))
	if key == "bufeo":               # the hat goes up a finger wide, and once, very briefly, a hand wide
		var tip := cst_w * _ease(0.0, cast_len * 0.8, cast_t) * (1.0 - _ease(cast_len + 0.05, cast_len + 0.26, cast_t)) * (1.0 if cast_slot == 1 else 0.0)
		var h: int = id.hair
		sk.set_bone_pose_position(h, sk.get_bone_rest(h).origin + sk.get_bone_global_rest(sk.get_bone_parent(h)).basis.orthonormalized().inverse() * Vector3(-0.05, 0.24, 0.0) * tip)
	if key == "ngubu":               # a yawn as wide as a car door, and a mouth that is sometimes full
		gulp += dt
		var yawn := cst_w * _ease(0.0, cast_len * 0.7, cast_t) * (1.0 - _ease(cast_len, cast_len + 0.09, cast_t)) if cast_slot == 0 else 0.0
		var wide := maxf(yawn, _ease(0.0, 0.07, gulp) * (1.0 - _ease(0.15, 0.28, gulp)))
		gape = lerpf(gape, wide, 1.0 - exp(-dt * 30.0))
		face.jaw = maxf(face.jaw, 46.0 * gape)              # there is a belly under it: the jaw stays level and the head goes back
		_face("head", (turned.get("head", Quaternion.IDENTITY) as Quaternion) * _euler(0, 0, 40.0 * gape))
		cheeks = lerpf(cheeks, 1.0 if full else 0.0, 1.0 - exp(-dt * 14.0))
		sk.set_bone_pose_scale(id.jaw, Vector3(1.0 + 0.05 * cheeks, 1.0 + 0.30 * cheeks, 1.0 + 0.22 * cheeks))
	_turn("jaw", _euler(0, 0, -clampf(face.jaw, 0.0, 50.0 if key == "ngubu" else 26.0)))
	var side_look := clampf(rad_to_deg(look - head_yaw) + dart.x, -30.0, 30.0) * (1.0 - dead)
	var up_look := clampf(rad_to_deg(look_up) + dart.y, -24.0, 18.0) * (1.0 - dead)
	var shut := maxf(face.lid, 48.0 * (1.0 - absf(blink_at + 0.065) / 0.065) if blink_at < 0.0 else 0.0)
	for q: String in ["r", "l"]:
		var side := 1.0 if q == "r" else -1.0
		_turn("eye_" + q, _euler(0, side_look, up_look))
		_turn("lid_" + q, _euler(0, 0, -clampf(shut - up_look * 0.6, -6.0, 48.0)))
		_turn("brow_" + q, _euler(side * clampf(face.sad, -10.0, 10.0), 0, clampf(face.brow, -7.0, 9.0)))

# ---------------------------------------------------------------- Ciuccio, on four legs

func _beast(dt: float) -> void:
	var p := phase * TAU
	var w := swing_wind
	var load_ := 0.0
	var hit := 0.0
	if dead_t < 0.0 and swing_t < w + swing_rest:
		load_ = _ease(0.0, w * 0.55, swing_t) * (1.0 - _ease(w * 0.62, w, swing_t))
		hit = pow(clampf((swing_t / w - 0.62) / 0.38, 0.0, 1.0), 2.0) * (1.0 - _ease(w + 0.08, w + swing_rest, swing_t))
	var cl := 0.0
	var ch := 0.0
	if dead_t < 0.0 and cast_t < cast_len + 0.5:
		cl = _ease(0.0, cast_len * 0.6, cast_t) * (1.0 - _ease(cast_len * 0.7, cast_len, cast_t))
		ch = _ease(cast_len * 0.7, cast_len, cast_t) * (1.0 - _ease(cast_len + 0.12, cast_len + 0.48, cast_t))
	var turn_side := 1.0 if swing_n % 2 == 0 else -1.0
	var still := 1.0 - moving
	var breathe := sin(clock * 1.5)
	var fast := 1.0 if dashing else 0.0
	var lean: float = _spring("lean", 0.0, dt, 110.0, 12.0) * 0.35
	var bank: float = _spring("bank", clampf(-turn * 2.2, -12.0, 12.0) * moving, dt, 80.0, 10.0)
	var com: float = clampf(springs.com_x.x, -0.10, 0.10)
	var bound := sin(p) * fast                                            # a gallop folds and stretches the back
	var fall := _ease(0.0, 0.8, dead_t) if dead_t >= 0.0 else 0.0
	var rear: float = 11.0 * load_ + 16.0 * cl * (1.4 if cast_slot == 3 else 1.0)
	var hips_at: Vector3 = rest.hips + Vector3(com + 0.16 * hit - 0.10 * load_, (absf(sin(p)) - 0.6) * float(st.bounce) * 1.6 * moving + breathe * 0.006 - 0.05 * load_ - 0.07 * landed + bound * 0.05, 0)
	if dead_t >= 0.0:
		var front := _ease(0.0, 0.35, dead_t)
		var roll := _ease(0.22, 0.85, dead_t)
		hips_at.y = lerpf(hips_at.y, 0.34, roll)
		_add("hips", 82.0 * roll, 0, -16.0 * front * (1.0 - roll))
		_add("neck", 0, 18.0 * roll, -30.0 * front + 6.0 * roll)
		_add("head", 0, 0, 14.0 * roll)
		for f in feet:
			f.y = lerpf(f.y, (0.42 if f.side < 0.0 else 0.06) * roll, 0.3)
			f.at = _to_world(_to_local(f.at).lerp(Vector2(f.home.x * 0.8 + 0.1, 0.85), 0.16 * roll))
	_put("hips", hips_at)
	var look_c := clampf(rad_to_deg(look), -70.0, 70.0)
	_add("hips", bank * 0.6, 0, sin(p * 2.0) * 1.8 * moving + rear * (1.0 - fall) + bound * 9.0 - lean)
	_add("spine", bank * 0.4, clampf(turn * 4.0, -16.0, 16.0), -sin(p * 2.0) * 2.4 * moving + rear * 0.2 - bound * 9.0)
	_add("chest", 0, clampf(turn * 4.0, -16.0, 16.0) + look_c * 0.08, breathe * 0.8 - bound * 7.0 - 6.0 * hit)
	# Head down and through for the antlers, then a toss
	if end_w > 0.01 and dead_t < 0.0:      # head thrown high, or hung low
		var won := ending == "won"
		_add("neck", 0, 0, (16.0 + 5.0 * sin(clock * 5.0) if won else -46.0) * end_w)
		_add("head", 0, 0, (10.0 if won else -14.0) * end_w)
		_add("chest", 0, 0, (7.0 if won else -5.0) * end_w)
	_add("neck", 10.0 * hit * turn_side, sin(clock * 0.4) * 10.0 * still + look_c * 0.30 - 20.0 * load_ * turn_side + 16.0 * hit * turn_side, sin(p * 2.0 + 0.7) * 5.0 * moving - (10.0 * run + 22.0 * fast) * moving + 16.0 * load_ - 40.0 * hit + 22.0 * cl - 20.0 * ch - rear * 0.8)
	_add("head", sin(clock * 0.7) * 3.0 - 16.0 * hit * turn_side, sin(clock * 0.4 + 0.5) * 14.0 * still + look_c * 0.40 + 14.0 * hit * turn_side, -sin(p * 2.0 + 0.7) * 4.0 * moving + (6.0 * run + 10.0 * fast) * moving - 6.0 * load_ - 14.0 * hit + 14.0 * ch)
	var hz := clampf(_spring("hit_z", 0.0, dt, 170.0, 15.0), -34.0, 34.0)
	var hx := clampf(_spring("hit_x", 0.0, dt, 170.0, 15.0), -18.0, 18.0)
	_spring("hit_y", 0.0, dt, 170.0, 15.0)
	_add("chest", hx * 0.5, 0, hz * 0.3)
	_add("neck", hx * 0.8, hx * 0.6, hz * 0.9)
	if stunned and dead_t < 0.0:
		_add("neck", sin(clock * 2.6) * 14.0, 0, -28.0)
		_add("head", sin(clock * 2.6 - 0.8) * 16.0, 0, -8.0)
	if channeling:
		_add("neck", 0, 0, 18.0)
	_add("prop", 0, 0, -10.0 * cl - 12.0 * load_)
	_add("hair", 0, 0, _spring("moss", -speed * 5.0 + sin(clock * 2.0) * 4.0, dt, 50.0, 4.0) * (0.12 if key == "bufeo" else 1.0))
	_add("skirt_b", sin(clock * 2.3) * 12.0 + bank, 0, _spring("tail", -speed * 5.0 - 30.0 * load_, dt, 60.0, 5.0))
