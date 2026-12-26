class_name UnitView extends Node3D
## Shows one Unit: picks the model, works out where it is right now between two simulation steps, animates limbs.
## Heroes are drawn where their orders are taking them this instant, not where they were a step ago, so a click shows at once.
var unit: Unit
var world: World
var body: Node3D
var yaw := 0.0
var party := 0                 # when the match is over: 1 won, -1 lost
var partied := 0.0
var walk := 0.0
var swing := 1.0
var dying := -1.0
var halo: MeshInstance3D
var has_up: MeshInstance3D        # outside the halo: shield arcs, and thorns while the next blow is heavier
var shield_top := 1.0
var light: OmniLight3D
var rig: Rig
var mob: MeshInstance3D          # sculpted minion, monster or building, moved by its shader
var gait := 5.0
var base_light := 0.0
var flicker := 0.0
var lit := 1.0                 # how far an oven's fire has caught; only the film changes it
var stride := 0.0
const WHIRL := 0.8
var whirl := 0.0
var hurt := 0.0
var strike_time := 0.3
var stun := false
var spot := Vector2.INF          # where the unit is drawn, on the ground
var pace := Vector2.ZERO         # how fast it is drawn moving
var dash_len := 0.0
var backwards := false           # hopping away while still facing the enemy
var air: MultiMeshInstance3D      # the glow round an oven's fire
var gaze_at := 0.0
var gaze: Unit
var limb := Vector3.ZERO     # minions and monsters: leg length, how far legs swing, wheel radius

static var _limbs: Dictionary = {}

## Reads a creature's leg length, leg swing and wheel radius from its mesh, so that its steps cover the ground it really covers.
static func limbs(key: String, m: MeshInstance3D) -> Vector3:
	if not _limbs.has(key):
		var arr := m.mesh.surface_get_arrays(0)
		var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pin: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM1]
		var leg := 0.0
		var wheel := 0.0
		for i in pos.size():
			var part := floori(pin[i * 4 + 3] + 0.005)
			if part == 4 or part == 5:
				leg = maxf(leg, pin[i * 4 + 1] - pos[i].y)
			elif part == 10:
				wheel = maxf(wheel, Vector2(pos[i].x - pin[i * 4], pos[i].y - pin[i * 4 + 1]).length())
		var swing_: Variant = (m.material_override as ShaderMaterial).get_shader_parameter("leg_swing")
		_limbs[key] = Vector3(leg, 0.6 if swing_ == null else float(swing_), wheel)
	return _limbs[key]

## Turns of the walk cycle for each unit of ground: a leg sweeps its whole arc while its foot is down, a wheel rolls.
func _gait() -> float:
	var k := body.scale.x
	if limb.z > 0.0:
		return 1.0 / (0.55 * limb.z * k)
	if limb.x <= 0.0 or limb.y <= 0.0:
		return 3.2
	return minf(11.0 if unit and unit.kind == Unit.Kind.MINION else 6.5, PI / (2.0 * limb.x * k * sin(limb.y * maxf(stride, 0.35))))

func setup(u: Unit, my_team: int, town := "naples") -> void:
	unit = u
	match u.kind:
		Unit.Kind.HERO:
			rig = Rig.make(u.key)
			body = rig
		Unit.Kind.MINION:
			mob = Creatures.spawn(Creatures.hand(u.key, u.team, u.id))
			mob.scale = Vector3.ONE * (1.28 if u.empowered else 1.06)
		Unit.Kind.MONSTER:
			mob = Creatures.spawn(TownWords.model(town, u.key))
			if u.key in Dens.KINDS:
				mob.scale = Vector3.ONE * Dens.size_of(u.key, u.level - 1)
		Unit.Kind.TOWER:
			mob = Creatures.spawn("tower%d" % u.team)
			mob.scale = Vector3.ONE * (0.94 + u.tier * 0.06)
		Unit.Kind.CORE: mob = Creatures.spawn("core%d" % u.team)
	if mob:
		body = mob
		limb = limbs(u.key if u.kind != Unit.Kind.MINION else Creatures.hand(u.key, u.team, u.id), mob) if u.kind in [Unit.Kind.MINION, Unit.Kind.MONSTER] else Vector3.ZERO
	add_child(body)
	if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE:
		Sculpts.shade(mob)
	if u.kind == Unit.Kind.HERO:
		body.scale = Vector3.ONE * 1.26
	if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE:
		body.rotation.y = -0.5 if u.team == 0 else PI + 0.5   # doors face the lane, turned toward the camera
	yaw = -u.facing.angle() if u.kind != Unit.Kind.MONSTER else -PI * 0.5 + 0.55 * sin(u.id * 2.4)
	if u.kind == Unit.Kind.HERO:
		var c := _mark(my_team)
		halo = Fx.disc_mesh(0.88, Color(c.r, c.g, c.b, 0.75), 0.05, 0.045) if not u.is_player else Fx.disc_mesh(1.02, Color(c.r, c.g, c.b, 0.95), 0.03, 0.075)
		halo.material_override.render_priority = 5 if u.is_player else 0
		if u.is_player:                    # your own hero shows through anyone standing in front
			var seen := ShaderMaterial.new()
			seen.shader = load("res://view/seen.gdshader")
			var through := ShaderMaterial.new()
			through.shader = load("res://view/through.gdshader")
			seen.render_priority = 10
			through.render_priority = 11
			seen.next_pass = through
			for m in rig.skins:
				m.material_overlay = seen
		halo.position.y = 0.05
		add_child(halo)
		has_up = Fx.disc_mesh(1.52, Color(1.0, 0.56, 0.16), 0.0, 0.05, 6.3, 7)
		has_up.visible = false
		halo.add_child(has_up)
	if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE:
		light = OmniLight3D.new()
		light.light_color = Game.TEAM_COLOR[u.team]
		light.light_energy = 2.6 if u.kind == Unit.Kind.TOWER else 5.0
		light.omni_range = 9.0 if u.kind == Unit.Kind.TOWER else 16.0
		light.position.y = 4.4 if u.kind == Unit.Kind.TOWER else 3.4
		base_light = light.light_energy
		add_child(light)
		_glow(u.kind == Unit.Kind.CORE)
	position = Vector3(u.pos.x, 0, u.pos.y)

static var _air: ShaderMaterial
## One for all fires; the scenery tells it the time of day.
static func air_mat() -> ShaderMaterial:
	if _air == null:
		_air = Fx.shader_mat("halo")
	return _air

## The air round an oven's fire, as round the street lamps, but a little of it by day as well.
func _glow(great: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	mm.mesh = q
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3.ZERO))
	mm.set_instance_color(0, Color(1.0, 0.34, 0.07))
	mm.set_instance_custom_data(0, Color(4.2 if great else 2.5, fposmod(unit.id * 0.618, 1.0), 0.75, 0.30))
	air = MultiMeshInstance3D.new()
	air.multimesh = mm
	air.material_override = air_mat()
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := "%s%d" % ["core" if great else "tower", unit.team]
	air.position.y = (Creatures.top(key) - Creatures.flame(key) * 0.62) * mob.scale.y
	add_child(air)

## The meshes that make up this unit, for outlines.
func skins() -> Array[MeshInstance3D]:
	return rig.skins if rig else ([mob] as Array[MeshInstance3D])

func attack_anim() -> void:
	swing = 0.0
	var wind := unit.windup()
	if world and unit.windup_end > world.t:
		wind = unit.windup_end - world.t
	strike_time = maxf(0.05, wind)
	if rig:
		rig.attack(wind, 1.0 / maxf(0.1, unit.aspd_now))

func cast_anim(slot := 0, length := 0.25) -> void:
	if rig:
		if world and unit.casting() and unit.cast_end > world.t:
			length = unit.cast_end - world.t
		rig.cast(slot, length, unit.ability(slot).get("kind", "line"))

## How heavy a blow is, 0 to 1 and a little over: its share of the victim's health, more for big weapons, critical hits and abilities.
static func heft(e: Dictionary) -> float:
	if e.get("u") == null or e.amount <= 0.0:
		return 0.0
	var big := 1.0
	if e.u.kind == Unit.Kind.HERO:
		big = 1.5 if Rig.style_of(e.u.key).hold == "heavy" else 1.15
	var share: float = e.amount / e.v.max_hp
	return minf(1.3, share * 6.0 * big * (1.5 if e.get("crit", false) else 1.0) * (1.2 if e.get("slot", -1) >= 0 else 1.0))

## Freezes the pose for a moment on a heavy hit. Only the picture waits, never the rules, and a hero who is walking is not held.
func hold_pose(sec: float) -> void:
	if rig:
		rig.stall = maxf(rig.stall, sec)

## A hero is hit: rock away from the blow, harder for a heavier one.
func hurt_anim(e: Dictionary) -> void:
	if rig == null:
		return
	var from: Vector2 = unit.pos - e.u.pos if e.get("u") else -unit.facing
	var push := from.normalized().rotated(yaw)
	rig.hurt(push, clampf(0.15 + heft(e), 0.18, 1.3))

## How fast and which way the rules are carrying this unit at this moment.
func _heading() -> Vector2:
	var u := unit
	if u.dash_left > 0.0:
		return u.dash_dir * float(u.ability(u.dash_slot).get("speed", 14.0))
	if u.stunned(world.t) or u.rooted(world.t) or u.casting() or u.windup_target != null or u.recall_end > 0.0 or u.order == Unit.Order.IDLE:
		return Vector2.ZERO
	if u.target != null and u.order != Unit.Order.MOVE:
		var to := u.target.pos - u.pos
		if to.length() <= world.attack_reach(u, u.target):
			return Vector2.ZERO
		if u.path_i >= u.path.size() or u.repath_at == 0.0:
			return to.normalized() * u.ms_now
	if u.path_i >= u.path.size():
		return Vector2.ZERO
	if u.way != Vector2.ZERO:
		return u.way * u.ms_now        # going around someone
	return (u.path[u.path_i] - u.pos).normalized() * u.ms_now

## Where the unit will be `ahead` seconds from now if nothing interrupts it. Never more than one step ahead.
func _soon(ahead: float, v: Vector2) -> Vector2:
	var u := unit
	var left := v.length() * ahead
	if u.dash_left > 0.0:
		return u.pos + u.dash_dir * minf(left, u.dash_left)
	var p := u.pos
	if left <= 0.0 or u.path_i >= u.path.size() or u.way != Vector2.ZERO:
		return p + v * ahead
	if u.target != null and u.order != Unit.Order.MOVE:
		left = minf(left, maxf(0.0, p.distance_to(u.target.pos) - world.attack_reach(u, u.target)))
	for i in range(u.path_i, u.path.size()):
		var d := u.path[i] - p
		var l := d.length()
		if l > left:
			return p + d / l * left
		p = u.path[i]
		left -= l
	return p

const FADE := 0.25
var veil := 0.0                 # 1: not there at all
var fades := false              # an enemy, whom the fog can hide

func _veil(n: Node, v: float) -> void:
	if n is GeometryInstance3D:
		n.transparency = v
	for c in n.get_children():
		_veil(c, v)

func sync(alpha: float, dt: float, shown: bool, near := true) -> void:
	if dying >= 0.0:
		dying += dt
		if rig:
			rig.dead_t = maxf(rig.dead_t, 0.0)
			rig.place(spot if spot != Vector2.INF else unit.pos, yaw, Vector2.ZERO, body.scale.x)
			rig.animate(dt)
			rig.mat.set_shader_parameter("dissolve", clampf((dying - 1.1) / 1.1, 0.0, 1.0))
			return
		if unit.kind == Unit.Kind.TOWER or unit.kind == Unit.Kind.CORE:
			body.rotation.z = minf(0.30, dying * dying * 0.22)
			body.position.y = -dying * dying * 1.9
			body.position.x = sin(dying * 60.0) * 0.05
			mob.set_instance_shader_parameter("state", Vector4(0, 0, maxf(0.0, 1.0 - dying * 3.0), 0))
			Creatures.burn(mob, maxf(0.0, 1.0 - dying * 3.0))
			air.visible = false
		else:
			mob.set_instance_shader_parameter("state", Vector4(0, clampf(dying / 1.5, 0.001, 1.0), maxf(0.0, 1.0 - dying * 2.5), 0))
			visible = visible and dying < 1.5
		return
	if shown and not visible:
		spot = Vector2.INF
	if fades and shown != visible or veil > 0.0:       # out of the fog and into it: a quarter of a second, not from one picture to the next
		if shown and not visible:
			veil = 1.0
		veil = clampf(veil + (-dt if shown else dt) / FADE, 0.0, 1.0)
		_veil(self, veil)
		if not shown and near and veil < 1.0:
			return                                     # where they were last seen
		if not shown:
			veil = 0.0
	visible = shown
	if not shown:
		return
	if unit.kind == Unit.Kind.TOWER or unit.kind == Unit.Kind.CORE:
		position = Vector3(unit.pos.x, position.y, unit.pos.y)
		hurt = maxf(0.0, hurt - dt * 5.0)
		mob.set_instance_shader_parameter("state", Vector4(hurt, 0, lit, 0))
		flicker += dt
		light.light_energy = base_light * lit * (1.0 + 0.10 * sin(flicker * 11.0 + unit.id) + 0.06 * sin(flicker * 23.0))
		return
	if rig:
		_has_up()
		_sync_hero(alpha, dt)
	else:
		_sync_mob(alpha, dt)

## The colour of the ring: you, a friend or a foe; for those who watch, the team.
func _mark(my_team: int) -> Color:
	if my_team < 0:
		return Game.TEAM_COLOR[unit.team]
	return Game.you(Color(0.45, 1.0, 0.55)) if unit.is_player else (Game.friend(Color(0.4, 0.7, 1.0)) if unit.team == my_team else Game.foe(Color(1.0, 0.35, 0.3)))

func mark(my_team: int) -> void:
	if halo:
		halo.material_override.set_shader_parameter("color", Color(_mark(my_team), 0.95 if unit.is_player else 0.75))

## Friend and foe can see who has a shield up, how much of it is left, and who is about to hit harder.
func _has_up() -> void:
	var heavy := false
	for e in unit.effects:
		heavy = heavy or e.kind == Unit.Fx.EMPOWER
	has_up.visible = heavy or unit.shield > 1.0
	if unit.shield <= 1.0:
		shield_top = 1.0
	if has_up.visible:
		shield_top = maxf(shield_top, unit.shield)
		var sm: ShaderMaterial = has_up.material_override
		sm.set_shader_parameter("fill", maxf(0.15, unit.shield / shield_top) if unit.shield > 1.0 else 0.0)
		sm.set_shader_parameter("body", 1.0 if heavy else 0.0)

func _glide(goal: Vector2, v: Vector2, dt: float, grip: float) -> void:
	if spot == Vector2.INF or spot.distance_to(goal) > 1.5:
		spot = goal
	spot = (spot + v * dt).lerp(goal, 1.0 - exp(-dt * grip))
	position = Vector3(spot.x, position.y, spot.y)

func _sync_hero(alpha: float, dt: float) -> void:
	var u := unit
	var v := _heading() if world else (u.pos - u.prev) / World.DT
	if world and world.winner >= 0:       # it is over: stand where you are, in triumph or defeat
		v = Vector2.ZERO
	var goal := _soon(alpha * World.DT, v) if world else u.prev.lerp(u.pos, alpha)
	var shoved := (u.pos - u.prev) / World.DT
	if v == Vector2.ZERO and shoved.length() > 5.0:       # thrown by someone else
		v = shoved
		goal = u.prev.lerp(u.pos, alpha)
	if party != 0:
		v = Vector2.ZERO
		goal = u.pos
	_glide(goal, v, dt, 20.0)
	rig.party = party
	var up := _jump(dt, 0.42)
	if party > 0 and up <= 0.0:
		rig.landed = maxf(rig.landed, 0.8)
	# Dashing
	var dash := u.dash_left > 0.0 and party == 0
	if dash and not rig.dashing:
		dash_len = maxf(0.1, u.dash_left)
		backwards = rig.st.dash == "hop" and u.dash_dir.dot(Vector2(cos(yaw), -sin(yaw))) < 0.25
	rig.dashing = dash
	rig.full = u.holds != null
	if world and u.key == "kapi":
		rig.reading = world.t < u.paper
		rig.bare = world.t < u.bare
	if dash:
		rig.dash_u = clampf(1.0 - (u.dash_left - v.length() * alpha * World.DT) / dash_len, 0.0, 1.0)
	else:
		backwards = false
		if whirl > 0.0:                 # spinning on the spot, on the scooter
			whirl = maxf(0.0, whirl - dt)
			rig.dashing = whirl > 0.0
			rig.dash_u = 0.5
	# Turning: the head and shoulders go first, the hips follow
	var face := v.normalized() if v.length() > 0.3 and (dash or u.windup_target == null) else u.facing
	if party > 0:                   # to the audience
		face = Vector2.from_angle(PI * 0.5 + sin(u.id * 2.4) * 0.6)
	var aim := -face.angle() + (PI if backwards else 0.0)
	var old := yaw
	var off := wrapf(aim - yaw, -PI, PI)
	yaw = wrapf(yaw + clampf(off * (1.0 - exp(-dt * 42.0)), -dt * 46.0, dt * 46.0), -PI, PI)
	body.rotation.y = yaw + (TAU * 2.0 * pow(whirl / WHIRL, 1.6) if whirl > 0.0 else 0.0)
	rig.turn = lerpf(rig.turn, wrapf(yaw - old, -PI, PI) / maxf(dt, 0.001), 1.0 - exp(-dt * 14.0))
	rig.look = lerp_angle(rig.look, _gaze(aim, dt), 1.0 - exp(-dt * 12.0))
	rig.channeling = u.recall_end > 0.0
	rig.stunned = stun
	if rig.swing_t < rig.swing_wind - World.DT and u.windup_target == null:
		rig.call_off()
	if stun:
		rig.interrupt()
	rig.place(spot, yaw, v, body.scale.x)
	rig.animate(dt)

## Heroes watch what matters to them: whoever they are attacking, or the nearest enemy hero.
func _gaze(aim: float, dt: float) -> float:
	var ahead := wrapf(aim - yaw, -PI, PI)
	gaze_at -= dt
	if gaze_at <= 0.0 and world:
		gaze_at = 0.2
		gaze = unit.target if unit.target and unit.target.alive else null
		if gaze == null:
			var best := 9.0
			for h in world.heroes:
				if h.alive and h.team != unit.team and world.sees(unit.team, h) and h.pos.distance_to(unit.pos) < best:
					best = h.pos.distance_to(unit.pos)
					gaze = h
	if gaze and gaze.alive and absf(ahead) < 0.6:
		var to := wrapf(-(gaze.pos - spot).angle() - yaw, -PI, PI)
		if absf(to) < 2.0:
			return clampf(to, -1.2, 1.2) * 0.8
	return clampf(ahead, -1.3, 1.3)

## Winners jump up and down, each to their own beat. Returns how high off the ground they are, 0 to 1.
func _jump(dt: float, high: float) -> float:
	if party <= 0:
		return 0.0
	partied += dt
	var up := maxf(0.0, sin(partied * (8.4 + fposmod(unit.id * 0.37, 1.6)) + unit.id * 1.7))
	body.position.y = up * high * minf(1.0, partied * 1.5)
	return up

const FLY := 0.62
var lift := 0.0                  # metres above the street (Pelejo, between two branches)
var baked := INF                 # seconds since it came out of the oven; negative: still inside
var oven := Vector2.ZERO

## Fresh from this oven mouth: the front row first.
func bake(from: Vector2) -> void:
	oven = from
	baked = -0.05 - unit.row * 0.16 - fposmod(unit.id * 0.618, 1.0) * 0.14
	walk = unit.id * 1.3

## Off the peel in an arc, a ball of dough at first, with a bounce where it lands; and it glows until it has cooled.
func _fly(dt: float) -> void:
	baked += dt
	mob.visible = baked >= 0.0
	var f := clampf(baked / FLY, 0.0, 1.0)
	var here := oven.lerp(spot, f)
	position.x = here.x
	position.z = here.y
	var size_ := 1.28 if unit.empowered else 1.06
	var land := maxf(0.0, baked - FLY)
	var squash := exp(-land * 7.0) * cos(land * 20.0) if land > 0.0 else -0.25
	var grow := smoothstep(0.0, 0.75, f) * 0.62 + 0.38
	body.position.y = 1.15 * (1.0 - f) + 1.7 * 4.0 * f * (1.0 - f) * 0.62
	body.scale = Vector3(1.0 + 0.24 * squash, 1.0 - 0.30 * squash, 1.0 + 0.24 * squash) * size_ * grow
	body.rotation.z = -TAU * smoothstep(0.0, 1.0, f) if unit.id % 3 == 0 else 0.0           # some of them show off
	hurt = maxf(hurt, 0.95 * (1.0 - smoothstep(FLY, FLY + 1.5, baked)))
	if baked > FLY + 1.6:
		baked = INF
		body.position.y = 0.0
		body.scale = Vector3.ONE * size_
		body.rotation.z = 0.0

func _sync_mob(alpha: float, dt: float) -> void:
	var goal := unit.prev.lerp(unit.pos, alpha)
	var v := (unit.pos - unit.prev) / World.DT
	pace = pace.lerp(v, 1.0 - exp(-dt * 12.0))
	if party != 0:
		goal = unit.pos
		pace = Vector2.ZERO
		_jump(dt, 0.30)
	var was := spot
	_glide(goal, pace, dt, 16.0)
	# Animals with nobody to chase turn, in their own time, toward whoever is watching the match
	var idle := unit.kind == Unit.Kind.MONSTER and unit.target == null and pace.length() < 0.2
	yaw = lerp_angle(yaw, -PI * 0.5 + 0.55 * sin(unit.id * 2.4) if idle else -unit.facing.angle(), 1.0 - exp(-dt * (2.5 if idle else 12.0)))
	body.rotation.y = yaw
	var speed := pace.length() if was == Vector2.INF or dt <= 0.0 else was.distance_to(spot) / dt
	gait = _gait()
	walk = fposmod(walk + speed * dt * gait, TAU * 100.0)
	stride = lerpf(stride, clampf(speed / 2.4, 0.0, 1.0), 1.0 - exp(-dt * 10.0))
	hurt = maxf(0.0, hurt - dt * 6.0)
	if baked != INF:
		_fly(dt)
	swing = minf(1.0, swing + dt * (0.46 / strike_time if swing < 0.46 else 1.3))
	mob.set_instance_shader_parameter("pose", Vector4(walk, stride, swing, fposmod(unit.id * 0.618, 1.0)))
	mob.set_instance_shader_parameter("state", Vector4(hurt, 0, 1, 1 if stun else 0))

## An oven lights up: 0 cold, 1 burning as usual, a little more for the moment it catches.
func kindle(x: float) -> void:
	lit = x
	Creatures.burn(mob, x)
	air.visible = x > 0.05
