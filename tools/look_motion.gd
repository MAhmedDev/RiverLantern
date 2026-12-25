extends SceneTree
## Films heroes moving under the real rules on a grid floor, and measures how far planted feet slide.
## -- out=/path.png act=run|turn|weave|stop|start|attack|kite|cast|dash|hurt|die|idle|stun|cheer|sulk [keys=a,b] [cols=14] [every=3] [from=0] [view=side|game|front] [slot=0] [fps=60] [mob=melee0]
## One row per hero, time runs to the right, `every` frames apart. Prints one SLIDE line per hero. `nodraw=1` only measures (works headless).
const FLOOR := "shader_type spatial; void fragment(){ vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz; vec2 g = abs(fract(p * 2.0 - 0.5) - 0.5) / fwidth(p * 2.0); float l = 1.0 - min(min(g.x, g.y), 1.0); float c = mod(floor(p.x) + floor(p.y), 2.0); ALBEDO = vec3(0.20 + c * 0.05) + l * 0.12; ROUGHNESS = 0.95; }"
var o := {"out": "", "act": "run", "keys": "gennaro,nunzia,fiammetta,carmela,rosaria", "cols": "14", "every": "3", "from": "0", "view": "side", "slot": "0", "fps": "60", "w": "190", "h": "250"}
var w: World
var units: Array[Unit] = []
var foes: Array[Unit] = []
var views: Array[UnitView] = []
var cams: Array[Camera3D] = []
var ports: Array[SubViewport] = []
var home: Array[Vector2] = []
var fire := {}

func _initialize() -> void:
	var base := o.duplicate()
	var jobs: Array[Dictionary] = []
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv[0] == "job":                 # several films in one start: job=name,act=run,from=40 job=...  (keys inside a job use + between names)
			var j := {}
			for x in kv[1].split(","):
				var y := x.split("=", true, 1)
				j[y[0] if y.size() > 1 else "name"] = (y[y.size() - 1]).replace("+", ",")
			jobs.append(j)
		else:
			base[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	if jobs.is_empty():
		jobs.append({})
	for j in jobs:
		o = base.duplicate()
		o.merge(j, true)
		if j.has("name"):
			o.out = "%s/%s.png" % [base.out, j.name]
		await _run()
		for l: Array in [units, foes, views, cams, ports, home]:
			l.clear()
		fire.clear()
		for c in root.get_children():
			c.queue_free()
		await process_frame
	quit()

func _run() -> void:
	var draw := not o.has("nodraw")
	var stage := Node3D.new()
	root.add_child(stage)
	if draw:
		Scenery.light(stage, 1)
		var white := Image.create_empty(8, 8, false, Image.FORMAT_L8)
		white.fill(Color.WHITE)
		RenderingServer.global_shader_parameter_set("fog_tex", ImageTexture.create_from_image(white))
		var fl := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(400, 300)
		fl.mesh = pm
		var sm := ShaderMaterial.new()
		sm.shader = Shader.new()
		sm.shader.code = FLOOR
		fl.material_override = sm
		stage.add_child(fl)
	w = World.new(5)
	var keys: PackedStringArray = (o.mob if o.has("mob") else o.keys).split(",")
	for i in keys.size():
		var at := Vector2(38.0 + 9.0 * i, 50.0)
		var u: Unit
		if o.has("mob"):
			u = w._new_unit(Unit.Kind.MINION if keys[i].ends_with("0") else Unit.Kind.MONSTER, 0 if keys[i].ends_with("0") else 2, at)
			u.key = keys[i].trim_suffix("0")
			u.radius = 0.5
			u.max_hp = 9000.0
			u.hp = 9000.0
			u.ms = 3.25
			u.aspd = 0.8
		else:
			u = w.add_hero(keys[i], 0)
			for s in 4: u.ranks[s] = 1
			u.mana = 9000.0
			u.max_mana = 9000.0
		u.pos = at
		u.prev = at
		u.goal = at
		u.facing = Vector2.RIGHT
		units.append(u)
		home.append(at)
		var foe := w._new_unit(Unit.Kind.MINION, 1, at + Vector2(minf(u.atk_range + 0.4, 4.0), 0.0))
		foe.max_hp = 1e9
		foe.hp = 1e9
		foes.append(foe)
		var v := UnitView.new()
		stage.add_child(v)
		if "world" in v:
			v.set("world", w)
		v.setup(u, 0)
		views.append(v)
		if v.rig:
			v.rig.clock = 2.0 + i
		if draw:
			var vp := SubViewport.new()
			vp.size = Vector2i(int(o.w), int(o.h))
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			vp.msaa_3d = Viewport.MSAA_4X
			root.add_child(vp)
			var c := Camera3D.new()
			c.fov = 30
			vp.add_child(c)
			cams.append(c)
			ports.append(vp)
	var cols := int(o.cols)
	var every := int(o.every)
	var sheet: Image = Image.create_empty(int(o.w) * cols, int(o.h) * units.size(), false, Image.FORMAT_RGB8) if draw else null
	var dt := 1.0 / float(o.fps)
	var acc := 0.0
	var total := int(o.from) + cols * every
	var foot := {}
	var trace := []
	var col := 0
	for f in 60:                       # settle
		for v in views: v.sync(1.0, dt, true)
	for f in total:
		acc += dt
		while acc >= World.DT - 1e-6:
			acc = maxf(0.0, acc - World.DT)
			_direct(float(f) * dt)
			w.step()
			if o.has("mob"):
				for u in units: _mob_step(u)
			_events()
		for i in units.size():
			views[i].stun = units[i].stunned(w.t)
			if units[i].alive:
				views[i].party = {"cheer": 1, "sulk": -1}.get(o.act, 0)
				views[i].sync(clampf(acc / World.DT, 0.0, 1.0), dt, true)
			else:
				views[i].dying = maxf(views[i].dying, 0.0)
				views[i].party = {"cheer": 1, "sulk": -1}.get(o.act, 0)
				views[i].sync(1.0, dt, true)
			_measure(i, foot, dt)
			if o.has("tip"): _tip(i, dt)
			if i == 0:
				trace.append(Vector3(views[0].position.x, views[0].position.z, views[0].yaw))
		if draw and f >= int(o.from) and (f - int(o.from)) % every == 0 and col < cols:
			for i in units.size(): _aim(i)
			await process_frame
			await RenderingServer.frame_post_draw
			for i in units.size():
				var img := ports[i].get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i(col * int(o.w), i * int(o.h)))
			col += 1
	for i in units.size():
		var m: Dictionary = foot.get(i, {})
		if m.get("n", 0) > 0:
			print("SLIDE %-8s %-7s contact speed %.2f u/s (body %.2f) = %3.0f%%   worst %.2f   airborne %2.0f%%   lowest point %.3f" % [units[i].key, o.act, m.slide / m.n, m.body / m.all, 100.0 * (m.slide / m.n) / maxf(0.01, m.body / m.all), m.worst, 100.0 * m.air / m.all, m.low])
	_tip_report(dt)
	tips.clear()
	if o.has("trace"):
		var last := Vector2.ZERO
		for f in trace.size():
			var p := Vector2(trace[f].x, trace[f].y)
			if f > 0:
				print("T %3d  x %.3f  z %.3f  yaw %6.1f  v %.2f" % [f, p.x, p.y, rad_to_deg(trace[f].z), p.distance_to(last) / dt])
			last = p
	if draw:
		sheet.save_png(o.out)
		print("saved ", o.out)

## The part of a script that tells each unit what to do, called before every simulation step.
func _direct(t: float) -> void:
	for i in units.size():
		var u := units[i]
		var h := home[i]
		match o.act:
			"run", "start":
				if _once(i, "go", t, 0.1): w.cmd_move(u, h + Vector2(7.5, 0))
			"stop":
				if _once(i, "go", t, 0.0): w.cmd_move(u, h + Vector2(7.5, 0))
				if _once(i, "halt", t, 1.2): w.cmd_stop(u)
			"turn":
				if _once(i, "go", t, 0.0): w.cmd_move(u, h + Vector2(7.5, 0))
				if _once(i, "back", t, 1.0): w.cmd_move(u, h + Vector2(-4, 0))
				if _once(i, "side", t, 1.8): w.cmd_move(u, u.pos + Vector2(0, 4))
			"weave":
				var n := int(t / 0.35)
				if _once(i, "w%d" % n, t, 0.0): w.cmd_move(u, u.pos + Vector2(2.0, 2.2 if n % 2 == 0 else -2.2))
			"attack":
				if _once(i, "a", t, 0.2): w.cmd_attack(u, foes[i])
			"kite":
				foes[i].pos = u.pos + Vector2(minf(u.atk_range + 0.2, 4.0), 0.0) if u.windup_target == null else foes[i].pos
				if t >= u.atk_ready and u.windup_target == null and u.order != Unit.Order.ATTACK: w.cmd_attack(u, foes[i])
				elif t < u.atk_ready and u.windup_target == null and u.order == Unit.Order.ATTACK: w.cmd_move(u, u.pos + Vector2(-3, 0.5))
			"cancel":
				if _once(i, "a", t, 0.2): w.cmd_attack(u, foes[i])
				if _once(i, "c", t, 0.35): w.cmd_move(u, h + Vector2(-4, 0))
			"cast", "dash", "runcast":
				if o.act == "runcast" and _once(i, "go", t, 0.0): w.cmd_move(u, h + Vector2(7.5, 0))
				var s := int(o.slot)
				if o.act == "dash":
					for k in 4:
						if u.ability(k).kind == "dash": s = k
				if _once(i, "c", t, 0.2 if o.act != "runcast" else 0.7): w.cast(u, s, u.pos + Vector2(5, 0))
				if o.act == "runcast" and t > 0.8 and not u.casting() and _once(i, "go2", t, 0.8): w.cmd_move(u, h + Vector2(7.5, 0))
			"hurt":
				if _once(i, "h", t, 0.1): w.damage(foes[i], u, u.max_hp * 0.12, "phys", {})
			"stun":
				if _once(i, "go", t, 0.0): w.cmd_move(u, h + Vector2(7.5, 0))
				if _once(i, "h", t, 0.6): w.add_effect(u, Unit.Fx.STUN, 0.8, 0.0, foes[i])
			"die":
				if _once(i, "go", t, 0.0): w.cmd_move(u, h + Vector2(7.5, 0))
				if _once(i, "h", t, 0.5): w.damage(foes[i], u, 99999.0, "true", {})
			"won", "lost":
				if _once(i, "w", t, 0.1): w.winner = u.team if o.act == "won" else 1 - u.team
			"look":
				if _once(i, "l", t, 0.2): u.facing = Vector2(-0.2, 1).normalized()
				if _once(i, "l2", t, 0.9): u.facing = Vector2(-0.6, -1).normalized()

## Follows the weapon through one attack: how fast its tip moves as the blow lands, compared with its fastest moment.
var tips := {}
func _tip(i: int, dt: float) -> void:
	var r: Rig = views[i].rig
	if r == null or r.hold in ["aim", "beast"]:
		return
	var reach := Vector3(0, 0.9, 0) if r.hold == "staff" else Vector3(0.55, 0.1, 0)
	var p := r.sk.get_bone_global_pose(r.id.prop) * reach
	var m: Dictionary = tips.get(i, {"last": p, "v": [], "at": -1})
	(m.v as Array).append(p.distance_to(m.last) / dt)
	m.last = p
	if m.at < 0 and r.swing_t >= r.swing_wind and r.swing_t < 1.0:
		m.at = m.v.size() - 1
		m.t = r.swing_t - r.swing_wind
	tips[i] = m

func _tip_report(dt: float) -> void:
	for i: int in tips:
		var m: Dictionary = tips[i]
		if m.at < 0: continue
		var v: Array = m.v.slice(0, m.at + int(0.35 / dt))
		var top: float = v.max()
		print("SWING %-8s at contact %3.0f%% of top speed (%.1f of %.1f u/s), fastest %+.0f ms from contact" % [units[i].key, 100.0 * v[m.at] / top, v[m.at], top, 1000.0 * (v.find(top) - m.at) * dt])

func _once(i: int, k: String, t: float, at: float) -> bool:
	if t < at or fire.has("%s%d" % [k, i]):
		return false
	fire["%s%d" % [k, i]] = true
	return true

## Minions and monsters outside the match lists still walk and strike here.
func _mob_step(u: Unit) -> void:
	w._status(u)
	if u.windup_target != null:
		if w.t >= u.windup_end: u.windup_target = null
	elif o.act == "attack" and w.t >= u.atk_ready:
		w._start_attack(u, foes[units.find(u)])
	elif not o.act in ["attack", "idle", "cheer", "sulk"]:
		u.pos += Vector2(u.ms * World.DT, 0)

func _events() -> void:
	for e in w.events:
		var i := units.find(e.get("u"))
		match e.t:
			"attack":
				if i >= 0: views[i].attack_anim()
			"cast":
				if i >= 0: views[i].cast_anim(e.slot, e.u.ability(e.slot).get("cast", 0.2))
			"dmg":
				var j := units.find(e.v)
				if j >= 0 and views[j].rig:
					if views[j].has_method("hurt_anim"): views[j].call("hurt_anim", e)
					else: views[j].rig.hurt()
	w.events.clear()

func _measure(i: int, foot: Dictionary, dt: float) -> void:
	var v := views[i]
	if v.rig == null or not units[i].alive:
		return
	var m: Dictionary = foot.get(i, {"n": 0, "all": 0, "slide": 0.0, "body": 0.0, "worst": 0.0, "air": 0, "low": 9.0, "at": {}, "was": v.position})
	var sk := v.rig.sk
	var names := ["foot_r", "foot_l"] if units[i].key != "ciuccio" else ["foot_r", "foot_l", "hand_r", "hand_l"]
	var x := sk.global_transform
	var best := INF
	var moved := 0.0
	for n: String in names:
		var b := sk.find_bone(n)
		var r := sk.get_bone_global_rest(b).origin
		for px: float in [-0.05, 0.13]:
			var k := "%s%.2f" % [n, px]
			var p := x * (sk.get_bone_global_pose(b) * (Vector3(r.x + px, 0.0, r.z) - r))
			if m.at.has(k):
				var q: Vector3 = m.at[k]
				var y := maxf(p.y, q.y)
				m.low = minf(m.low, p.y)
				if y < best:
					best = y
					moved = Vector2(p.x - q.x, p.z - q.z).length() / dt
			m.at[k] = p
	m.all += 1
	m.body += Vector2(v.position.x - m.was.x, v.position.z - m.was.z).length() / dt
	m.was = v.position
	if best < 0.045:
		m.n += 1
		m.slide += moved
		m.worst = maxf(m.worst, moved)
		if o.has("why") and moved > 1.0 and "feet" in v.rig:
			var t := ""
			for f in v.rig.feet: t += "  %s air%d u%.2f y%.3f p%.0f since%.2f at(%.2f,%.2f)" % [f.end, int(f.air), f.u, f.y, f.pitch, f.since, f.at.x - v.position.x, f.at.y - v.position.z]
			print("%s t=%.3f moved %.1f ph%.2f going%d dip%.2f %s" % [units[i].key, w.t, moved, v.rig.phase, int(v.rig.going), v.rig.wait_dip, t])
	else:
		m.air += 1
	foot[i] = m

func _aim(i: int) -> void:
	var p := views[i].position
	var big := 1.5 if o.has("mob") and units[i].kind == Unit.Kind.MONSTER else 1.0
	var off := Vector3(-0.8, 1.6, 6.4)
	match o.view:
		"game": off = Vector3(0, 5.5, 3.8)
		"front": off = Vector3(4.4, 2.2, 4.4)
		"back": off = Vector3(-4.4, 2.2, 4.4)
	if o.has("zoom"): off *= float(o.zoom)
	cams[i].position = p + off * big
	cams[i].look_at(p + Vector3(0, 1.05 * big, 0))
