class_name Fx extends Node3D
## Short-lived visual effects: impacts, shock rings, cuts, shafts of light and the glow around flying shots.
static var _shaders: Dictionary = {}
static var _spark_mats: Dictionary = {}
static var _dot: Texture2D
var count := 0
var lights := 0

static func shader_mat(n: String) -> ShaderMaterial:
	if not _shaders.has(n):
		_shaders[n] = load("res://view/%s.gdshader" % n)
	var sm := ShaderMaterial.new()
	sm.shader = _shaders[n]
	sm.set_shader_parameter("noise_tex", Scenery.tex("noise"))
	return sm

static func disc_mesh(r: float, c: Color, body := 0.18, edge := 0.05, wedge := 6.3, style := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(r * 2.0, r * 2.0)
	pl.subdivide_width = clampi(int(r * 7.0), 6, 40)
	pl.subdivide_depth = pl.subdivide_width
	m.mesh = pl
	m.extra_cull_margin = 4.0
	var sm := shader_mat("disc")
	sm.set_shader_parameter("color", c)
	sm.set_shader_parameter("body", body)
	sm.set_shader_parameter("edge", edge)
	sm.set_shader_parameter("wedge", wedge)
	sm.set_shader_parameter("style", float(style))
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## The streaming glow of a shot, nose at the origin and pointing along +X.
static func bolt_mesh(length: float, width: float, c: Color, power := 1.6) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(length, width)
	m.mesh = pl
	var sm := shader_mat("bolt")
	sm.set_shader_parameter("color", c)
	sm.set_shader_parameter("power", power)
	sm.set_shader_parameter("seed", randf() * 9.0)
	m.material_override = sm
	m.position.x = -length * 0.32
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func vivid(c: Color) -> Color:
	var v := maxf(c.r, maxf(c.g, c.b))
	var o := c / maxf(v, 0.05)
	return Color.from_hsv(o.h, minf(1.0, o.s * 1.25 + 0.08), 1.0)

func _flash(m: MeshInstance3D, p: Vector2, dur: float, from: float, to: float) -> void:
	add_child(m)
	m.position = Vector3(p.x, 0.09, p.y)
	m.scale = Vector3.ONE * from
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3.ONE * to, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var sm: ShaderMaterial = m.material_override
	var c: Color = sm.get_shader_parameter("color")
	var styled: bool = float(sm.get_shader_parameter("style")) > 2.5
	tw.tween_method(func(a: float) -> void:
		if styled:
			sm.set_shader_parameter("life", a)
		else:
			sm.set_shader_parameter("color", Color(c.r, c.g, c.b, c.a * a)), 1.0, 0.0, dur)
	tw.chain().tween_callback(m.queue_free)

func glint(p: Vector2, c: Color, energy := 5.0, r := 6.0, dur := 0.35, h := 1.2) -> void:
	if lights > 6:
		return
	lights += 1
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = r
	l.position = Vector3(p.x, h, p.y)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		lights -= 1
		l.queue_free())

func burst(p: Vector2, r: float, c: Color) -> void:
	c = vivid(c)
	_flash(disc_mesh(r * 1.08, c, 0.7, 0.10, 6.3, 4), p, 0.55, 0.25, 1.0)
	sparks(p, c, 20, r * 2.4, 0.4)
	dust(p, r)
	glint(p, c, 6.0, r * 2.2, 0.4)

func ring(p: Vector2, r: float, c: Color, dur := 0.45) -> void:
	_flash(disc_mesh(r, vivid(c), 0.0, 0.10, 6.3, 4), p, dur, 0.3, 1.0)

func cone(p: Vector2, dir: Vector2, r: float, angle: float, c: Color) -> void:
	c = vivid(c)
	var m := disc_mesh(r, c, 0.45, 0.06, deg_to_rad(angle), 3)
	m.rotation.y = -dir.angle()
	_flash(m, p, 0.36, 0.92, 1.0)
	m.position.y = 0.75
	sparks(p + dir * r * 0.6, c, 12, r * 1.6)
	glint(p + dir * r * 0.5, c, 3.5, r * 1.8, 0.3)

static func _spark_mat(c: Color, add: bool) -> StandardMaterial3D:
	var k := "%s%s" % [c.to_html(), add]
	if not _spark_mats.has(k):
		if _dot == null:
			_dot = Scenery._dot()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _dot
		m.albedo_color = Color(c.r * 2.6, c.g * 2.6, c.b * 2.6) if add else c
		_spark_mats[k] = m
	return _spark_mats[k]

func _puff(e: CPUParticles3D, p: Vector2, h: float, m: Material, size_: float, fade: Array) -> void:
	count += 1
	var q := QuadMesh.new()
	q.size = Vector2(size_, size_)
	e.mesh = q
	e.material_override = m
	e.one_shot = true
	e.explosiveness = 1.0
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.color_ramp = Gradient.new()
	e.color_ramp.colors = PackedColorArray(fade)
	e.position = Vector3(p.x, h, p.y)
	add_child(e)
	e.emitting = true
	get_tree().create_timer(e.lifetime + 0.2).timeout.connect(func() -> void:
		count -= 1
		if is_instance_valid(e):
			e.queue_free())

func sparks(p: Vector2, c: Color, n := 6, speed := 3.5, h := 0.9) -> void:
	if count > 60:
		return
	var e := CPUParticles3D.new()
	e.amount = n
	e.lifetime = 0.5
	e.direction = Vector3.UP
	e.spread = 80.0
	e.initial_velocity_min = speed * 0.35
	e.initial_velocity_max = speed
	e.damping_min = 2.0
	e.damping_max = 4.0
	e.scale_amount_min = 0.35
	e.scale_amount_max = 1.0
	_puff(e, p, h, _spark_mat(vivid(c), true), 0.26, [Color.WHITE, Color(1, 1, 1, 0)])

func dust(p: Vector2, r: float) -> void:
	if count > 45:
		return
	var e := CPUParticles3D.new()
	e.amount = 12
	e.lifetime = 0.9
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = r * 0.45
	e.direction = Vector3.UP
	e.spread = 85.0
	e.gravity = Vector3(0, 0.6, 0)
	e.initial_velocity_min = r * 0.5
	e.initial_velocity_max = r * 1.3
	e.damping_min = 3.0
	e.damping_max = 5.0
	e.scale_amount_min = 0.7
	e.scale_amount_max = 1.5
	_puff(e, p, 0.3, _spark_mat(Color(0.42, 0.35, 0.29, 0.34), false), 1.1, [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])

func pillar(p: Vector2, c: Color, h := 5.0, dur := 0.7) -> void:
	c = vivid(c)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.7, h)
	q.center_offset = Vector3(0, h * 0.5, 0)
	m.mesh = q
	m.extra_cull_margin = 4.0
	var sm := shader_mat("beam")
	sm.set_shader_parameter("color", c)
	m.material_override = sm
	m.position = Vector3(p.x, 0.05, p.y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var tw := create_tween()
	tw.tween_method(func(a: float) -> void: sm.set_shader_parameter("life", a), 1.0, 0.0, dur)
	tw.tween_callback(m.queue_free)
	_flash(disc_mesh(1.3, c, 0.5, 0.10, 6.3, 4), p, dur * 0.8, 0.3, 1.0)
	sparks(p, c, 10, 3.0, 0.3)
	glint(p, c, 4.0, 5.0, dur)

func click(p: Vector2, attack: bool) -> void:
	_flash(disc_mesh(0.7, Color(1, 0.35, 0.25) if attack else Color(0.5, 1.0, 0.6), 0.1, 0.16), p, 0.35, 1.0, 0.25)
