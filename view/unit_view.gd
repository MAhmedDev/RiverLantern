class_name UnitView extends Node3D
## Shows one Unit: picks the model, smooths movement between simulation steps, animates limbs.
var unit: Unit
var body: Node3D
var yaw := 0.0
var walk := 0.0
var swing := 1.0
var dying := -1.0
var halo: MeshInstance3D
var light: OmniLight3D
var rig: Rig
var mob: MeshInstance3D          # sculpted minion, monster or building, moved by its shader
var gait := 5.0
var base_light := 0.0
var stride := 0.0
var hurt := 0.0
var strike_time := 0.3
var stun := false

func setup(u: Unit, my_team: int) -> void:
	unit = u
	match u.kind:
		Unit.Kind.HERO:
			rig = Rig.make(u.key)
			body = rig
		Unit.Kind.MINION:
			mob = Creatures.spawn("%s%d" % [u.key, u.team])
			mob.scale = Vector3.ONE * (1.28 if u.empowered else 1.06)
			gait = 3.4 if u.key == "siege" else 5.2
		Unit.Kind.MONSTER:
			mob = Creatures.spawn(u.key)
			gait = 3.2
		Unit.Kind.TOWER:
			mob = Creatures.spawn("tower%d" % u.team)
			mob.scale = Vector3.ONE * (0.94 + u.tier * 0.06)
		Unit.Kind.CORE: mob = Creatures.spawn("core%d" % u.team)
	if mob:
		body = mob
	add_child(body)
	if u.kind == Unit.Kind.HERO:
		body.scale = Vector3.ONE * 1.26
	if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE:
		body.rotation.y = -0.5 if u.team == 0 else PI + 0.5   # doors face the lane, turned toward the camera
	yaw = -u.facing.angle()
	if u.kind == Unit.Kind.HERO:
		var c := Color(0.45, 1.0, 0.55) if u.is_player else (Color(0.4, 0.7, 1.0) if u.team == my_team else Color(1.0, 0.35, 0.3))
		if my_team < 0:
			c = Game.TEAM_COLOR[u.team]
		halo = Fx.disc_mesh(0.88, Color(c.r, c.g, c.b, 0.75), 0.05, 0.045)
		halo.position.y = 0.05
		add_child(halo)
	if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE:
		light = OmniLight3D.new()
		light.light_color = Game.TEAM_COLOR[u.team]
		light.light_energy = 2.6 if u.kind == Unit.Kind.TOWER else 5.0
		light.omni_range = 9.0 if u.kind == Unit.Kind.TOWER else 16.0
		light.position.y = 4.4 if u.kind == Unit.Kind.TOWER else 3.4
		base_light = light.light_energy
		add_child(light)
	position = Vector3(u.pos.x, 0, u.pos.y)

func attack_anim() -> void:
	swing = 0.0
	strike_time = clampf(0.28 / maxf(0.1, unit.aspd_now), 0.16, 0.42)
	if rig:
		rig.attack(minf(0.32, 0.24 / maxf(0.1, unit.aspd_now)))

func cast_anim(slot := 0, length := 0.25) -> void:
	if rig:
		rig.cast(slot, length)

func sync(alpha: float, dt: float, shown: bool) -> void:
	if dying >= 0.0:
		dying += dt
		if rig:
			rig.dead_t = maxf(rig.dead_t, 0.0)
			rig.speed = 0.0
			rig.animate(dt)
			rig.mat.set_shader_parameter("dissolve", clampf((dying - 1.1) / 1.1, 0.0, 1.0))
			return
		if unit.kind == Unit.Kind.TOWER or unit.kind == Unit.Kind.CORE:
			body.rotation.z = minf(0.30, dying * dying * 0.22)
			body.position.y = -dying * dying * 1.9
			body.position.x = sin(dying * 60.0) * 0.05
			mob.set_instance_shader_parameter("state", Vector4(0, 0, maxf(0.0, 1.0 - dying * 3.0), 0))
		else:
			mob.set_instance_shader_parameter("state", Vector4(0, clampf(dying / 1.5, 0.001, 1.0), maxf(0.0, 1.0 - dying * 2.5), 0))
			visible = visible and dying < 1.5
		return
	visible = shown
	if not shown:
		return
	var p := unit.prev.lerp(unit.pos, alpha)
	position = Vector3(p.x, position.y, p.y)
	if unit.kind == Unit.Kind.TOWER or unit.kind == Unit.Kind.CORE:
		hurt = maxf(0.0, hurt - dt * 5.0)
		mob.set_instance_shader_parameter("state", Vector4(hurt, 0, 1, 0))
		light.light_energy = base_light * (1.0 + 0.10 * sin(Time.get_ticks_msec() * 0.011 + unit.id) + 0.06 * sin(Time.get_ticks_msec() * 0.023))
		return
	var old := yaw
	yaw = lerp_angle(yaw, -unit.facing.angle(), minf(1.0, dt * 14.0))
	body.rotation.y = yaw
	var speed := (unit.pos - unit.prev).length() / World.DT
	if rig:
		rig.dashing = unit.dash_left > 0.0
		rig.speed = 0.0 if rig.dashing else minf(speed, 7.0)
		rig.turn = lerpf(rig.turn, wrapf(yaw - old, -PI, PI) / maxf(dt, 0.001), 0.2)
		rig.channeling = unit.recall_end > 0.0
		rig.stunned = stun
		rig.animate(dt)
		return
	if mob:
		walk = fposmod(walk + speed * dt * gait, TAU * 100.0)
		stride = lerpf(stride, clampf(speed / 2.4, 0.0, 1.0), minf(1.0, dt * 10.0))
		hurt = maxf(0.0, hurt - dt * 6.0)
		swing = minf(1.0, swing + dt * (0.46 / strike_time if swing < 0.46 else 1.3))
		mob.set_instance_shader_parameter("pose", Vector4(walk, stride, swing, fposmod(unit.id * 0.618, 1.0)))
		mob.set_instance_shader_parameter("state", Vector4(hurt, 0, 1, 1 if stun else 0))
		return
