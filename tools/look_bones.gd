extends SceneTree
## Checks view/rig.gd against skeletons without drawing anything.
## 1. same body, bones given random resting angles: every joint must end in the same place.
## 2. a skeleton described by a JSON file (json=/path): how far each joint turns in every action, against its limits.
var o := {"json": "", "keys": "gennaro+concetta+pulcinella+nunzia+fiammetta+pasquale+rosaria+carmela+gaetano"}
const ACTS := ["idle", "run", "turn", "attack", "runattack", "cast0", "cast1", "cast2", "cast3", "hurt", "stun", "dash", "die", "won", "lost"]

const BALLS := ["clav_r", "arm_r", "fore_r", "hand_r", "leg_r", "foot_r", "arm_l", "hand_l"]

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		o[kv[0]] = kv[1]
	await process_frame
	var keys: PackedStringArray = String(o.keys).split("+")
	_same_places(keys)
	if o.json != "":
		_limits(keys)
	quit()

func _rig(s: Skeleton3D, k: String) -> Rig:
	var r := Rig.new()
	r.adopt(s, k)
	root.add_child(r)
	return r

func _drive(r: Rig, act: String, f: int, dt: float) -> void:
	var t := f * dt
	var v := Vector2.ZERO
	var yaw := 0.0
	if act in ["run", "runattack", "turn"]:
		yaw = 0.0 if act != "turn" else (0.0 if t < 0.5 else 2.4)
		v = Vector2(cos(yaw), -sin(yaw)) * 3.35
	if act.contains("attack") and f % 60 == 5: r.attack(0.3, 1.0)
	if act.begins_with("cast") and f == 5: r.cast(int(act.right(1)), 0.35)
	if act == "hurt" and f % 30 == 5: r.hurt(Vector2(-1, 0.4), 1.0)
	r.stunned = act == "stun"
	r.dashing = act == "dash" and f > 5 and f < 25
	if act == "die": r.dead_t = maxf(0.0, t - 0.1)
	if act in ["won", "lost"]: r.ending = act
	r.speed = v.length()
	r.place(r.get_meta("p", Vector2.ZERO) + v * dt, yaw, v, 1.26)
	r.set_meta("p", r.get_meta("p", Vector2.ZERO) + v * dt)
	r.animate(dt)

func _same_places(keys: PackedStringArray) -> void:
	var worst := 0.0
	var where := ""
	var turn_off := 0.0
	var turn_who := ""
	for k in keys:
		for act: String in ACTS:
			var pair: Array[Rig] = []
			for i in 2:
				seed(7)
				var s := Sculpts.spawn(k, false)
				if i == 1:
					_reorient(s)
				pair.append(_rig(s, k))
				pair[i].clock = 3.0
			for f in 80:
				for r in pair:
					seed(f)
					_drive(r, act, f, 1.0 / 60.0)
				for b in pair[0].sk.get_bone_count():
					var d := pair[0].sk.get_bone_global_pose(b).origin.distance_to(pair[1].sk.get_bone_global_pose(b).origin)
					if pair[0].sk.get_bone_name(b).begins_with("cape"): continue
					var qa: Quaternion = pair[0]._whole(pair[0].sk.get_bone_name(b))
					var qb: Quaternion = pair[1]._whole(pair[1].sk.get_bone_name(b))
					var off := rad_to_deg(2.0 * asin(minf(1.0, 0.5 * minf((qa - qb).length(), (qa + qb).length()))) * 2.0)     # exact for small angles, unlike angle_to
					if off > turn_off:
						turn_off = off
						turn_who = "%s %s frame %d %s" % [k, act, f, pair[0].sk.get_bone_name(b)]
					if d > worst:
						worst = d
						where = "%s %s frame %d %s" % [k, act, f, pair[0].sk.get_bone_name(b)]
			for r in pair: r.free()
	print("SAME   re-oriented bones: joints differ by at most %.4f mm (%s) and %.3f degrees (%s)" % [worst * 1000.0, where, turn_off, turn_who])

## Gives every bone but the root a random resting angle and leaves every joint where it is.
func _reorient(s: Skeleton3D) -> void:
	var g: Array[Transform3D] = []
	for b in s.get_bone_count():
		var t := s.get_bone_global_rest(b)
		if s.get_bone_parent(b) >= 0:
			t.basis = Basis.from_euler(Vector3(randf() * 6.0, randf() * 3.0, randf() * 6.0))
		g.append(t)
	for b in s.get_bone_count():
		var p := s.get_bone_parent(b)
		s.set_bone_rest(b, g[p].affine_inverse() * g[b] if p >= 0 else g[b])
	s.reset_bone_poses()

func _from_json(d: Dictionary) -> Skeleton3D:
	var s := Skeleton3D.new()
	var g := {}
	for b: Dictionary in d.bones:
		var i := s.add_bone(b.name)
		var t := Transform3D(Basis(_v(b.x), _v(b.y), _v(b.z)).orthonormalized(), _v(b.head))
		g[b.name] = t
		if b.parent != null:
			s.set_bone_parent(i, s.find_bone(b.parent))
			s.set_bone_rest(i, (g[b.parent] as Transform3D).affine_inverse() * t)
		else:
			s.set_bone_rest(i, t)
	s.reset_bone_poses()
	return s

func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _limits(keys: PackedStringArray) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(o.json))
	var lim := {}
	for b: Dictionary in d.bones:
		var m := Basis(_v(b.x), _v(b.y), _v(b.z))
		if absf(m.determinant() - 1.0) > 0.01 or absf(m.x.dot(m.y)) > 0.01 or absf(m.y.dot(m.z)) > 0.01:
			print("AXES   %s: not a right-handed frame, determinant %.3f" % [b.name, m.determinant()])
		if b.limit != null: lim[b.name] = b.limit
	print("LIMIT  sample as stored: ", lim.values()[0])
	var lo := {}
	var hi := {}
	var who := {}
	var ball := {}
	for k in keys:
		for act: String in ACTS:
			if act == "die" and not o.has("die"): continue
			var r := _rig(_from_json(d), k)
			for f in 80:
				_drive(r, act, f, 1.0 / 60.0)
				for b in r.sk.get_bone_count():
					var n := r.sk.get_bone_name(b)
					var e := Basis(r.sk.get_bone_rest(b).basis.get_rotation_quaternion().inverse() * r.sk.get_bone_pose_rotation(b)).get_euler(EULER_ORDER_XYZ) * (180.0 / PI)
					if n in BALLS:
						var q := r.sk.get_bone_rest(b).basis.get_rotation_quaternion().inverse() * r.sk.get_bone_pose_rotation(b)
						var sw := rad_to_deg((q * Vector3.UP).angle_to(Vector3.UP))
						var tw := absf(rad_to_deg(wrapf(2.0 * atan2(q.y, q.w), -PI, PI)))
						var was: Array = ball.get(n, [0.0, "", 0.0, ""])
						if sw > was[0]: was[0] = sw; was[1] = k + " " + act
						if tw > was[2]: was[2] = tw; was[3] = k + " " + act
						ball[n] = was
					if not lo.has(n):
						lo[n] = e
						hi[n] = e
						who[n] = ["", "", "", "", "", ""]
					for i in 3:
						if e[i] < lo[n][i]: lo[n][i] = e[i]; who[n][i * 2] = k + " " + act
						if e[i] > hi[n][i]: hi[n][i] = e[i]; who[n][i * 2 + 1] = k + " " + act
			r.free()
	for n: String in ball: print("BALL   %-8s swings %.0f (%s), twists %.0f (%s)" % ([n] + ball[n]))
	var s0 := _from_json(d)
	root.add_child(s0)
	for q: String in ["r", "l"]:
		for n: String in ["index1_", "middle1_", "ring1_", "pinky1_", "thumb2_"]:
			var tip := s0.find_bone(n.replace("1", "3").replace("thumb2", "thumb3") + q)
			var palm := s0.get_bone_global_rest(s0.find_bone("prop" if q == "r" else "prop_l")).origin
			var i := s0.find_bone(n + q)
			s0.reset_bone_poses()
			s0.force_update_all_bone_transforms()
			var before := s0.get_bone_global_pose(tip).origin.distance_to(palm)
			s0.set_bone_pose_rotation(i, s0.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, 0.7))
			s0.force_update_all_bone_transforms()
			print("CURL   %-10s +X 40 deg moves the tip %.0f mm towards the grip" % [n + q, (before - s0.get_bone_global_pose(tip).origin.distance_to(palm)) * 1000.0])
	for n: String in lo:
		if n.ends_with("_l") or not lim.has(n): continue
		var out := ""
		for i in 3:
			var l: Array = _pair(lim[n], i)
			if l.is_empty(): continue
			if lo[n][i] < l[0] - 2.0: out += "  %s %.0f < %.0f (%s)" % ["XYZ"[i], lo[n][i], l[0], who[n][i * 2]]
			if hi[n][i] > l[1] + 2.0: out += "  %s %.0f > %.0f (%s)" % ["XYZ"[i], hi[n][i], l[1], who[n][i * 2 + 1]]
		if out != "": print("OVER   %-12s%s" % [n, out])

func _pair(l: Variant, i: int) -> Array:
	var v: Variant = l["xyz"[i]] if l is Dictionary else l[i]
	return v if v is Array else ([] if v == null else [v, v])
