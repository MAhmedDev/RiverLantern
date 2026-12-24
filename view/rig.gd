class_name Rig extends Node3D
## Animates a sculpted hero. Nothing is keyframed: feet are planted by solving each leg against the ground distance
## actually travelled, the upper body reacts to that motion, attacks follow the real wind-up time, and cloth, hair and
## capes hang on springs. Axes: +X forward, +Y up, +Z right. Rotating a hanging limb by +Z angle swings it forward.

const HOLD := {"brannoc": "heavy", "ondra": "heavy", "osk": "heavy", "kessa": "knives", "hobb": "beast", "iveth": "wand", "quill": "staff", "maren": "staff", "tamsin": "aim", "fenwick": "aim"}

var key := ""
var hold := "heavy"
var sk: Skeleton3D
var mat: ShaderMaterial
var id: Dictionary = {}
var rest: Dictionary = {}
var want: Dictionary = {}     # bone -> euler degrees this frame
var now: Dictionary = {}      # bone -> smoothed rotation
var speed := 0.0
var turn := 0.0               # turning rate, radians per second
var stunned := false
var channeling := false
var dashing := false
var phase := 0.0
var moving := 0.0
var clock := 0.0
var swing_t := 9.0            # seconds since the current attack began
var swing_wind := 0.3
var swing_side := 1.0
var cast_t := 9.0
var cast_len := 0.3
var cast_slot := 0
var flinch := 0.0
var dead_t := -1.0
var drop := 0.0
var springs: Dictionary = {}
var last_speed := 0.0
var glow_light: OmniLight3D

static func make(key_: String, fine := false) -> Rig:
	var r := Rig.new()
	r.key = key_
	r.hold = HOLD[key_]
	r.sk = Sculpts.spawn(key_, fine)
	r.add_child(r.sk)
	r.mat = r.sk.get_node("mesh").material_override
	for i in r.sk.get_bone_count():
		var n := r.sk.get_bone_name(i)
		r.id[n] = i
		r.rest[n] = r.sk.get_bone_global_rest(i).origin
		r.now[n] = Quaternion.IDENTITY
	r.clock = randf() * 9.0
	if key_ in ["maren", "brannoc", "quill", "hobb"]:
		r.glow_light = OmniLight3D.new()
		r.glow_light.light_color = {"maren": Color(1, 0.76, 0.4), "brannoc": Color(1, 0.45, 0.15), "quill": Color(1, 0.9, 0.45), "hobb": Color(0.35, 1, 0.8)}[key_]
		r.glow_light.light_energy = 1.3
		r.glow_light.omni_range = 4.0
		r.add_child(r.glow_light)
	return r

func attack(windup: float) -> void:
	swing_t = 0.0
	swing_wind = maxf(0.08, windup)
	swing_side = -swing_side

func cast(slot: int, length: float) -> void:
	cast_t = 0.0
	cast_len = maxf(0.12, length)
	cast_slot = slot

func hurt() -> void:
	flinch = 1.0

func _add(b: String, x: float, y: float, z: float) -> void:
	want[b] = want.get(b, Vector3.ZERO) + Vector3(x, y, z)

static func _ease(a: float, b: float, x: float) -> float:
	x = clampf((x - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## Spring follower: overshoots and settles, which is what makes cloth and hair feel heavy.
func _spring(n: String, goal: float, dt: float, stiff := 90.0, damp := 9.0) -> float:
	var s: Vector2 = springs.get(n, Vector2(goal, 0))
	var steps := maxi(1, ceili(dt / 0.012))
	for i in steps:
		var h := dt / steps
		s.y += ((goal - s.x) * stiff - s.y * damp) * h
		s.x += s.y * h
	springs[n] = s
	return s.x

func animate(dt: float) -> void:
	dt = minf(dt, 0.05)
	clock += dt
	swing_t += dt
	cast_t += dt
	flinch = maxf(0.0, flinch - dt * 4.5)
	moving = lerpf(moving, clampf(speed / 2.2, 0.0, 1.0), 1.0 - exp(-dt * 11.0))
	want.clear()
	if dead_t >= 0.0:
		dead_t += dt
	if hold == "beast":
		_beast(dt)
	else:
		_person(dt)
	for b: String in want:
		var e: Vector3 = want[b]
		var q := Basis.from_euler(e * (PI / 180.0)).get_rotation_quaternion()
		var rate := 42.0 if b.begins_with("leg") or b.begins_with("shin") or b.begins_with("foot") else 20.0
		if swing_t < swing_wind + 0.14 or cast_t < cast_len + 0.12:
			rate = maxf(rate, 34.0)
		now[b] = (now[b] as Quaternion).slerp(q, 1.0 - exp(-dt * rate))
		sk.set_bone_pose_rotation(id[b], now[b])
	_prop()
	if glow_light:
		var at := sk.get_bone_global_pose(id["prop" if key in ["maren", "quill"] else "chest"]).origin
		glow_light.position = at + Vector3(0.35, 0.3, 0)
		glow_light.light_energy = 1.15 + 0.2 * sin(clock * 9.0) * sin(clock * 5.3)
	_second_hand()
	mat.set_shader_parameter("flash", Color(1.0, 0.28, 0.2, flinch * 0.55))
	last_speed = speed

# ---------------------------------------------------------------- people

func _person(dt: float) -> void:
	var heavy := hold == "heavy"
	var run := clampf((speed - 1.2) / 2.0, 0.0, 1.0)
	var leg_len: float = rest.leg_r.y - rest.foot_r.y
	var stride := leg_len * lerpf(1.9, 3.0 if not heavy else 2.6, run)      # ground covered by one full cycle
	phase = fposmod(phase + speed * dt / stride, 1.0)
	var p := phase * TAU
	var breathe := sin(clock * 1.7)
	var lean := lerpf(0.0, 9.0 if heavy else 13.0, run * moving) + _spring("push", clampf((speed - last_speed) * 5.0, -14.0, 14.0), dt, 70.0, 10.0)
	var bank := _spring("bank", clampf(-turn * 3.0, -16.0, 16.0), dt, 60.0, 9.0)
	# Hips: two dips per cycle, weight over the planted foot
	var bob := (cos(p * 2.0) * 0.030 - 0.045 * run) * moving - (1.0 - moving) * (0.022 + 0.005 * breathe)
	var hip_yaw := sin(p) * 9.0 * moving
	var hip_roll := cos(p) * 3.5 * moving + (1.0 - moving) * sin(clock * 0.5) * 1.8
	var crouch := 0.0
	var atk := _attack_curve()
	var cst := _cast_curve()
	crouch += atk.load * (0.055 if heavy else 0.03) + cst.load * 0.05
	if channeling:
		crouch += 0.02
	if dashing:
		lean += 24.0
		crouch += 0.10
	var fall := 0.0
	if dead_t >= 0.0:
		fall = _ease(0.0, 0.75, dead_t)
	drop = lerpf(drop, crouch, 1.0 - exp(-dt * 16.0))
	var hips_at: Vector3 = rest.hips + Vector3(-0.06 * atk.load + 0.12 * atk.hit, bob - drop, sin(p) * 0.016 * moving)
	hips_at.y = lerpf(hips_at.y, 0.20, fall * fall)
	hips_at.x -= 0.35 * fall
	if key == "iveth":
		hips_at.y += 0.05 + sin(clock * 1.9) * 0.03
	sk.set_bone_pose_position(id.hips, hips_at)
	_add("hips", hip_roll + bank * 0.5, hip_yaw, -lean * 0.45)
	# Legs, solved so the foot on the ground stays where it was put down
	if fall < 0.3:
		for i in 2:
			_leg("r" if i == 0 else "l", fposmod(phase + 0.5 * i, 1.0), stride, run, hips_at, lean * 0.45, hip_yaw)
	else:
		for q: String in ["r", "l"]:
			_add("leg_" + q, 7.0 if q == "r" else -9.0, 0, 38.0 if q == "r" else 16.0)
			_add("shin_" + q, 0, 0, -62.0 if q == "r" else -24.0)
	# Spine counters the hips so the shoulders swing against the legs
	var chest_yaw := -hip_yaw * 1.9
	_add("spine", -hip_roll * 0.7, chest_yaw * 0.4, -lean * 0.35 + breathe * 0.7 * (1.0 - moving))
	_add("chest", -hip_roll * 0.4, chest_yaw * 0.6, -lean * 0.20 - breathe * 1.2)
	var look := sin(clock * 0.43) * sin(clock * 0.29) * 26.0 * (1.0 - moving)
	_add("neck", 0, look * 0.4, lean * 0.45)
	_add("head", -bank * 0.4, look * 0.6 - chest_yaw * 0.5, lean * 0.45 + breathe * 0.6)
	_arms(p, run, breathe)
	# Attack and cast layers drive the whole body from the hips up
	_add("hips", 0, atk.twist * 0.35, 0)
	_add("spine", 0, atk.twist * 0.4, -atk.fold * 0.5)
	_add("chest", 0, atk.twist * 0.6, -atk.fold * 0.6)
	_add("neck", 0, -atk.twist * 0.6, atk.fold * 0.5)
	_add("head", 0, -atk.twist * 0.45, atk.fold * 0.4)
	_add("spine", 0, 0, cst.load * 9.0 - cst.hit * 13.0)
	_add("chest", 0, 0, cst.load * 8.0 - cst.hit * 9.0)
	_add("head", 0, 0, -cst.load * 4.0 + cst.hit * 12.0)
	if flinch > 0.0:
		_add("chest", 0, swing_side * 9.0 * flinch, 9.0 * flinch)
		_add("head", 0, 0, 10.0 * flinch)
	if stunned:
		_add("chest", sin(clock * 3.0) * 7.0, 0, -17.0)
		_add("head", sin(clock * 3.0 + 0.8) * 14.0, cos(clock * 3.0) * 12.0, -20.0)
	if fall > 0.0:
		_add("hips", 8.0 * fall, 22.0 * fall, 84.0 * fall)
		_add("chest", 0, 0, (14.0 * sin(minf(1.0, dead_t * 1.6) * PI) - 3.0) * fall)
		_add("head", 18.0 * fall, 22.0 * fall, 12.0 * fall)
	# Cloth and hair trail behind acceleration, then swing through
	var drag := -speed * (8.5 if hold != "heavy" else 6.0)
	var flut := sin(clock * 9.0) * 3.0 * moving + sin(clock * 1.3) * 1.6
	var kick: float = atk.twist * 0.25
	_add("cape1", 0, 0, clampf(_spring("c1", drag * 0.55 + lean, dt, 80.0, 8.0) + flut * 0.4, -48.0, 6.0))
	_add("cape2", kick, 0, clampf(_spring("c2", drag * 0.35, dt, 55.0, 6.0) + flut, -40.0, 14.0))
	_add("cape3", kick, 0, clampf(_spring("c3", drag * 0.30, dt, 40.0, 5.0) + sin(clock * 9.0 - 1.2) * 5.0 * moving, -40.0, 18.0))
	_add("hair", bank * 0.8, _spring("h2", -atk.twist * 0.3, dt, 70.0, 6.0), clampf(_spring("h1", -speed * 6.5, dt, 60.0, 5.5) + flut * 0.7, -40.0, 14.0))
	_add("skirt_f", hip_roll, 0, _spring("s1", -speed * 2.6 + sin(p * 2.0) * 3.0 * moving, dt, 70.0, 7.0))
	_add("skirt_b", hip_roll, 0, _spring("s2", -speed * 5.0 + sin(p * 2.0 + 1.0) * 4.0 * moving, dt, 60.0, 6.0))
	if key in ["iveth", "quill"]:
		_add("float", 0, fposmod(clock * 34.0 + _spring("orb", cst.hit * 150.0, dt, 30.0, 6.0), 360.0), sin(clock) * 4.0)
		now["float"] = Basis.from_euler((want["float"] as Vector3) * (PI / 180.0)).get_rotation_quaternion()
		sk.set_bone_pose_position(id.float, rest.float + Vector3(0, sin(clock * 1.4) * 0.05 - fall * 0.9, 0))

func _leg(q: String, ph: float, stride: float, run: float, hips_at: Vector3, pelvis_pitch: float, pelvis_yaw: float) -> void:
	var hip: Vector3 = rest["leg_" + q]
	var knee: Vector3 = rest["shin_" + q]
	var ank: Vector3 = rest["foot_" + q]
	var duty := lerpf(0.62, 0.40, run)            # share of the cycle the foot spends on the ground
	var reach := stride * duty * 0.5
	var x := 0.0
	var y := 0.0
	var pitch := 0.0                               # sole angle: + lifts the toes
	if ph < duty:
		var u := ph / duty
		x = lerpf(reach, -reach, u)                 # moves back exactly as fast as the body moves forward
		pitch = lerpf(16.0, 0.0, _ease(0.0, 0.22, u)) - 34.0 * _ease(0.62, 1.0, u)
		y = 0.10 * _ease(0.62, 1.0, u)
	else:
		var u := (ph - duty) / (1.0 - duty)
		x = lerpf(-reach, reach, _ease(-0.08, 1.0, u))
		y = lerpf(0.10, 0.0, u) + sin(u * PI) * lerpf(0.09, 0.30, run)
		pitch = lerpf(-34.0, 16.0, _ease(0.05, 0.8, u))
	var idle_x := (0.13 if q == "l" else -0.11) if hold != "heavy" else (0.17 if q == "l" else -0.15)
	x = lerpf(idle_x, x, moving)
	y *= moving
	pitch *= moving
	var side := 1.0 if q == "r" else -1.0
	var root := Vector2(hips_at.x + sin(deg_to_rad(pelvis_yaw)) * side * hip.z * side, hips_at.y + (hip.y - (rest.hips as Vector3).y))
	var goal := Vector2(ank.x + x - 0.02, ank.y + y)
	var d := goal - root
	var l1 := Vector2(knee.x - hip.x, knee.y - hip.y).length()
	var l2 := Vector2(ank.x - knee.x, ank.y - knee.y).length()
	var dl := clampf(d.length(), 0.25, (l1 + l2) * 0.997)
	var toward := atan2(d.x, -d.y)
	var a := acos(clampf((l1 * l1 + dl * dl - l2 * l2) / (2.0 * l1 * dl), -1.0, 1.0))
	var k := acos(clampf((l1 * l1 + l2 * l2 - dl * dl) / (2.0 * l1 * l2), -1.0, 1.0))
	var rest1 := atan2(knee.x - hip.x, hip.y - knee.y)
	var rest2 := atan2(ank.x - knee.x, knee.y - ank.y)
	var thigh := toward + a
	var shin := thigh - (PI - k)
	var th := rad_to_deg(thigh - rest1)
	var sh := rad_to_deg(shin - rest2)
	var splay := (6.0 if hold == "heavy" else 3.0) * (1.0 - moving * 0.6)
	_add("leg_" + q, -splay * side, -pelvis_yaw + (-9.0 * side) * (1.0 - moving), th + pelvis_pitch)
	_add("shin_" + q, 0, 0, sh - th)
	_add("foot_" + q, splay * side * 0.8, 0, pitch - sh)

## Attack timing: load during the wind-up, hit at the exact moment damage lands, then follow through.
func _attack_curve() -> Dictionary:
	var w := swing_wind
	var t := swing_t
	if t > w + 0.55 or dead_t >= 0.0:
		return {"load": 0.0, "hit": 0.0, "twist": 0.0, "fold": 0.0, "u": 9.0}
	var load_ := _ease(0.0, w * 0.55, t) * (1.0 - _ease(w * 0.62, w * 1.02, t))
	var hit := _ease(w * 0.62, w * 1.05, t) * (1.0 - _ease(w + 0.10, w + 0.50, t))
	var power := 1.0 if hold in ["heavy", "knives"] else 0.35
	var s := swing_side if hold == "knives" else 1.0
	return {"load": load_, "hit": hit, "twist": (-46.0 * load_ + 52.0 * hit) * power * s, "fold": (-10.0 * load_ + 24.0 * hit) * power, "u": t / w}

func _cast_curve() -> Dictionary:
	var l := cast_len
	var t := cast_t
	if t > l + 0.5 or dead_t >= 0.0:
		return {"load": 0.0, "hit": 0.0}
	return {"load": _ease(0.0, l * 0.6, t) * (1.0 - _ease(l * 0.7, l, t)), "hit": _ease(l * 0.7, l, t) * (1.0 - _ease(l + 0.12, l + 0.48, t))}

func _arms(p: float, run: float, breathe: float) -> void:
	var atk := _attack_curve()
	var cst := _cast_curve()
	var sw := sin(p) * lerpf(20.0, 42.0, run) * moving
	# x closes the arm toward the body (it was sculpted held out), z swings it forward, elbow z bends it
	var down := 27.0
	var r := Vector3(down, 0, -sw)
	var re := 14.0 + 52.0 * run * moving
	var l := Vector3(-down, 0, sw)
	var le := 14.0 + 52.0 * run * moving
	var ry := 0.0
	var ly := 0.0
	match hold:
		"heavy":
			r = Vector3(18.0, 0, 22.0 - sw * 0.35)
			re = 74.0
			r += Vector3(-46.0 * atk.load, 0, 112.0 * atk.load + 46.0 * atk.hit)
			re += 36.0 * atk.load - 66.0 * atk.hit
			l += Vector3(14.0 * atk.hit, 0, 34.0 * atk.load - 24.0 * atk.hit)
			le += 40.0 * atk.load
		"knives":
			r = Vector3(16.0, 0, 16.0 - sw * 0.8)
			l = Vector3(-16.0, 0, 16.0 + sw * 0.8)
			re = 58.0
			le = 58.0
			var a := 1.0 if swing_side > 0.0 else 0.0
			r += Vector3(-34.0 * atk.load, 0, 34.0 * atk.load + 62.0 * atk.hit) * a
			re += (44.0 * atk.load - 46.0 * atk.hit) * a
			l += Vector3(34.0 * atk.load, 0, 34.0 * atk.load + 62.0 * atk.hit) * (1.0 - a)
			le += (44.0 * atk.load - 46.0 * atk.hit) * (1.0 - a)
		"staff":
			r = Vector3(17.0, 0, 34.0 - sw * 0.18)
			re = 58.0
			r += Vector3(0, 0, 26.0 * atk.load + 44.0 * atk.hit)
			re += 22.0 * atk.load - 44.0 * atk.hit
			l += Vector3(-10.0 * atk.load, 0, 22.0 * atk.hit)
		"wand":
			r = Vector3(12.0, 0, 26.0 - sw * 0.3)
			re = 60.0
			l = Vector3(-8.0, 0, 20.0 + sw * 0.3)
			le = 64.0
			r += Vector3(-22.0 * atk.load, 0, 30.0 * atk.load + 58.0 * atk.hit)
			re += 30.0 * atk.load - 56.0 * atk.hit
		"aim":
			# Shouldered while firing, held low across the body while running
			var up := maxf(1.0 - _ease(swing_wind + 0.7, swing_wind + 1.3, swing_t), 1.0 - _ease(cast_len + 0.6, cast_len + 1.1, cast_t))
			var kick := _ease(swing_wind * 0.96, swing_wind + 0.03, swing_t) * (1.0 - _ease(swing_wind + 0.04, swing_wind + 0.26, swing_t))
			r = Vector3(26.0, 0, lerpf(12.0 - sw * 0.22, 46.0, up) - kick * 24.0)
			re = lerpf(66.0, 72.0, up) + kick * 26.0
			l = Vector3(lerpf(-20.0, -32.0, up), 0, lerpf(34.0 - sw * 0.22, 66.0, up) - kick * 12.0)
			ly = lerpf(-26.0, -40.0, up)
			le = lerpf(62.0, 34.0, up)
			_add("chest", 0, lerpf(0.0, -14.0, up), kick * 9.0)
			_add("head", 0, lerpf(0.0, 14.0, up), 0)
	# Casting: gather in, then throw out. The ultimate lifts everything overhead first.
	var big := 1.0 if cast_slot == 3 else 0.55
	if hold != "aim":
		r += Vector3(-38.0 * cst.load * big, 0, 95.0 * cst.load * big + 42.0 * cst.hit)
		re += 26.0 * cst.load - 34.0 * cst.hit
		l += Vector3(38.0 * cst.load * big, 0, 95.0 * cst.load * big + 52.0 * cst.hit)
		le += 40.0 * cst.load - 14.0 * cst.hit
	if channeling:
		var lift := 1.0
		r = r.lerp(Vector3(8.0, 0, 62.0), lift)
		re = lerpf(re, 72.0 + sin(clock * 2.0) * 4.0, lift)
		l = l.lerp(Vector3(-8.0, 0, 62.0), lift)
		le = lerpf(le, 72.0 + sin(clock * 2.0 + 0.6) * 4.0, lift)
		_add("head", 0, 0, 9.0)
	if dashing and hold != "aim":
		r += Vector3(0, 0, -34.0)
		l += Vector3(0, 0, -46.0)
	if stunned:
		r = Vector3(24.0, 0, 6.0)
		l = Vector3(-24.0, 0, 6.0)
		re = 12.0
		le = 12.0
	if dead_t >= 0.0:
		var f := _ease(0.0, 0.7, dead_t)
		r = r.lerp(Vector3(-34.0, 0, 34.0), f)
		l = l.lerp(Vector3(42.0, 0, 18.0), f)
		re = lerpf(re, 22.0, f)
		le = lerpf(le, 34.0, f)
	_add("arm_r", r.x + breathe * 0.8, ry, r.z)
	_add("fore_r", 0, 0, re)
	_add("arm_l", l.x - breathe * 0.8, ly, l.z)
	_add("fore_l", 0, 0, le)
	_add("hand_r", 0, 0, 0)
	_add("hand_l", 0, 0, 0)

## The weapon is aimed in body space, so it stays level or upright however the arm is bent.
func _prop() -> void:
	if hold == "beast":
		return
	var atk := _attack_curve()
	var cst := _cast_curve()
	var sway := sin(clock * 1.6) * 2.0 + sin(phase * TAU * 2.0) * 4.0 * moving
	var e := Vector3.ZERO
	match hold:
		"heavy": e = Vector3(0, -12.0 + 34.0 * atk.hit, 58.0 + sway + 78.0 * atk.load - 104.0 * atk.hit + 40.0 * cst.load - 60.0 * cst.hit)
		"knives": e = Vector3(0, 0, 14.0 + sway + 60.0 * atk.load - 42.0 * atk.hit)
		"staff": e = Vector3(sway * 0.6, 0, -4.0 + sway + 16.0 * (atk.load + cst.load) - 38.0 * atk.hit - 28.0 * cst.hit)
		"wand": e = Vector3(0, 0, -8.0 + sway + 24.0 * atk.load - 58.0 * atk.hit - 30.0 * cst.hit)
		"aim":
			var up := maxf(1.0 - _ease(swing_wind + 0.7, swing_wind + 1.3, swing_t), 1.0 - _ease(cast_len + 0.6, cast_len + 1.1, cast_t))
			var kick := _ease(swing_wind * 0.96, swing_wind + 0.03, swing_t) * (1.0 - _ease(swing_wind + 0.04, swing_wind + 0.26, swing_t))
			e = Vector3(0, lerpf(24.0, 0.0, up), lerpf(-20.0 + sway, 0.0, up) + kick * 13.0)
	if dead_t >= 0.0:
		e = e.lerp(Vector3(70.0, 30.0, 88.0), _ease(0.1, 0.8, dead_t))
	var hand := sk.get_bone_global_pose(id.hand_r).basis.get_rotation_quaternion()
	var goal := hand.inverse() * Basis.from_euler(e * (PI / 180.0)).get_rotation_quaternion()
	now["prop"] = (now["prop"] as Quaternion).slerp(goal, 0.75)
	sk.set_bone_pose_rotation(id.prop, now["prop"])

## Two-handed weapons: solves the left arm so its hand really holds the stock or haft. `off_grip` fades it in and out.
const OFF_GRIP := {"tamsin": Vector3(0.30, 0.02, -0.02), "fenwick": Vector3(0.34, -0.02, -0.03), "brannoc": Vector3(0.26, 0.08, -0.03), "ondra": Vector3(0.22, 0.07, -0.03), "osk": Vector3(0.20, 0.06, -0.03)}
var off_grip := 0.0

func _second_hand() -> void:
	if not OFF_GRIP.has(key):
		return
	var goal := 1.0
	if hold == "heavy":
		goal = 1.0 if swing_t < swing_wind + 0.22 else 0.0
		if cast_t < cast_len + 0.3 and swing_t > cast_t:
			goal = 0.0
	if dead_t >= 0.0 or stunned or channeling:
		goal = 0.0
	off_grip = lerpf(off_grip, goal, 0.22)
	if off_grip < 0.02:
		return
	var g_prop := sk.get_bone_global_pose(id.prop)
	var hold_at: Vector3 = g_prop * (OFF_GRIP[key] as Vector3)
	var g_arm := sk.get_bone_global_pose(id.arm_l)
	var up_rest: Vector3 = rest.fore_l - rest.arm_l
	var lo_rest: Vector3 = (rest.hand_l - rest.fore_l) * 1.28          # to the middle of the palm
	var l1 := up_rest.length()
	var l2 := lo_rest.length()
	var d := hold_at - g_arm.origin
	var dist := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
	var dir := d.normalized()
	var pole := Vector3(-0.25, -1.0, -0.55)                              # elbow hangs down and out
	pole = (pole - dir * pole.dot(dir)).normalized()
	var a := acos(clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0))
	var elbow := g_arm.origin + (dir * cos(a) + pole * sin(a)) * l1
	var q_up := Quaternion(up_rest.normalized(), (elbow - g_arm.origin).normalized())
	var q_lo := Quaternion(lo_rest.normalized(), (g_arm.origin + dir * dist - elbow).normalized())
	var q_par := sk.get_bone_global_pose(id.chest).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(id.arm_l, (now["arm_l"] as Quaternion).slerp(q_par.inverse() * q_up, off_grip))
	sk.set_bone_pose_rotation(id.fore_l, (now["fore_l"] as Quaternion).slerp(q_up.inverse() * q_lo, off_grip))

# ---------------------------------------------------------------- Hobb, on four legs

func _beast(dt: float) -> void:
	var run := clampf((speed - 1.0) / 2.4, 0.0, 1.0)
	phase = fposmod(phase + speed * dt / lerpf(1.7, 2.9, run), 1.0)
	var p := phase * TAU
	var atk := _attack_curve()
	var cst := _cast_curve()
	var fall := _ease(0.0, 0.8, dead_t) if dead_t >= 0.0 else 0.0
	var breathe := sin(clock * 1.5)
	var hips_at: Vector3 = rest.hips + Vector3(0.10 * atk.hit - 0.08 * atk.load, absf(sin(p)) * 0.05 * moving - 0.03 * moving + breathe * 0.006, 0)
	hips_at.y = lerpf(hips_at.y, 0.42, fall)
	sk.set_bone_pose_position(id.hips, hips_at)
	var rear: float = 15.0 * atk.load + 24.0 * cst.load - 9.0 * atk.hit - 8.0 * cst.hit
	_add("hips", 80.0 * fall + clampf(-turn * 2.0, -9.0, 9.0), 0, sin(p * 2.0) * 2.6 * moving + rear * (1.0 - fall))
	_add("spine", 0, clampf(turn * 4.0, -14.0, 14.0), -sin(p * 2.0) * 3.0 * moving + rear * 0.3)
	_add("chest", 0, clampf(turn * 4.0, -14.0, 14.0), breathe * 0.8)
	_add("neck", 0, sin(clock * 0.4) * 10.0 * (1.0 - moving), sin(p * 2.0 + 0.7) * 5.0 * moving - 16.0 * run * moving + 13.0 * atk.load - 58.0 * atk.hit + 18.0 * cst.load - rear * 0.8 - fall * 34.0)
	_add("head", sin(clock * 0.7) * 3.0, sin(clock * 0.4 + 0.5) * 14.0 * (1.0 - moving) + 20.0 * atk.hit * swing_side, -sin(p * 2.0 + 0.7) * 4.0 * moving + 8.0 * run + 34.0 * atk.hit)
	for i in 4:
		var front := i < 2
		var q := "r" if i % 2 == 0 else "l"
		var ph := p + (0.0 if (i == 0 or i == 3) else PI) + (0.35 if not front else 0.0)   # diagonal pairs, hind slightly late
		var s := sin(ph)
		var lift := maxf(0.0, cos(ph))
		var amp := lerpf(20.0, 34.0, run) * moving
		if front:
			_add("arm_" + q, 0, 0, s * amp + 34.0 * (atk.load + cst.load) - rear * 0.9 + fall * 26.0)
			_add("fore_" + q, 0, 0, -lift * 62.0 * moving - 52.0 * (atk.load + cst.load) - fall * 60.0)
			_add("hand_" + q, 0, 0, lift * 26.0 * moving - s * amp * 0.3)
		else:
			_add("leg_" + q, 0, 0, s * amp * 0.9 - rear + fall * 24.0)
			_add("shin_" + q, 0, 0, -lift * 34.0 * moving - fall * 30.0)
			_add("foot_" + q, 0, 0, lift * 46.0 * moving - s * amp * 0.25 + fall * 30.0)
	if stunned:
		_add("neck", sin(clock * 3.0) * 12.0, 0, -28.0)
	if channeling:
		_add("neck", 0, 0, 18.0)
	_add("prop", 0, 0, -10.0 * cst.load - 14.0 * atk.load)
	_add("hair", 0, 0, _spring("moss", -speed * 5.0 + sin(clock * 2.0) * 4.0, dt, 50.0, 4.0))
	_add("skirt_b", sin(clock * 2.3) * 12.0, 0, _spring("tail", -speed * 5.0, dt, 60.0, 5.0))
