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
	sm.set_shader_parameter("radius", r)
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

var strokes: Array = []         # brush strokes behind whoever is dashing: [mesh, material, view, from, when that dash began, life]

## A dash leaves one stroke of the brush on the ground it really covered.
func brush(v: UnitView, c: Color) -> void:
	var m := brush_mesh(c)
	m.visible = false
	add_child(m)
	strokes.append([m, m.material_override, v, Vector2(v.position.x, v.position.z), v.unit.dash_at, 1.0])

static func brush_mesh(c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.subdivide_width = 24
	pl.subdivide_depth = 3
	pl.size = Vector2.ONE
	m.mesh = pl
	m.extra_cull_margin = 4.0
	var sm := shader_mat("brush")
	sm.set_shader_parameter("color", vivid(c))
	sm.set_shader_parameter("seed", randf())
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _process(dt: float) -> void:
	for s: Array in strokes.duplicate():
		var m: MeshInstance3D = s[0]
		if s[5] >= 1.0 and is_instance_valid(s[2]) and s[2].visible and s[2].unit.alive:
			var way := Vector2(s[2].position.x, s[2].position.z) - (s[3] as Vector2)
			var l := way.length()
			if l > 0.3 and l < 14.0:
				var mid: Vector2 = s[3] + way * 0.5
				m.visible = true
				m.position = Vector3(mid.x, 0.1, mid.y)
				m.rotation.y = -way.angle()
				m.scale = Vector3(l, 1.0, 1.25)
				s[1].set_shader_parameter("size", Vector2(l, 1.25))
			if s[2].unit.dash_left > 0.0 and is_equal_approx(s[2].unit.dash_at, s[4]):
				continue
		s[5] -= dt / 0.7
		s[1].set_shader_parameter("life", maxf(0.0, s[5]))
		if s[5] <= 0.0:
			m.queue_free()
			strokes.erase(s)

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
	e.color_ramp.offsets = PackedFloat32Array(range(fade.size()).map(func(i: int) -> float: return float(i) / (fade.size() - 1)))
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

# What flies up when a hero's ability lands: [shape, colours]
const SCRAPS := {
	"glass": ["shard", [Color(0.86, 0.96, 1.0), Color(0.70, 0.88, 1.0), Color(1.0, 1.0, 1.0)]],
	"gold": ["bean", [Color(1.0, 0.80, 0.30), Color(0.92, 0.64, 0.20)]],
	"stone": ["shard", [Color(0.50, 0.46, 0.43), Color(0.38, 0.35, 0.34), Color(0.62, 0.57, 0.52)]],
	"clay": ["shard", [Color(0.80, 0.38, 0.20), Color(0.62, 0.28, 0.14), Color(0.28, 0.60, 0.20)]],
	"coffee": ["drop", [Color(0.36, 0.19, 0.09), Color(0.52, 0.31, 0.16), Color(0.93, 0.85, 0.72)]],
	"sea": ["drop", [Color(0.80, 0.94, 1.0), Color(0.52, 0.80, 0.96), Color(0.97, 1.0, 1.0)]],
	"gennaro": ["leaf", [Color(0.30, 0.62, 0.20), Color(0.96, 0.94, 0.88), Color(0.96, 0.94, 0.88)]],
	"concetta": ["wedge", [Color(1.0, 0.80, 0.32), Color(1.0, 0.88, 0.52), Color(0.94, 0.68, 0.22)]],
	"nunzia": ["slice", [Color.WHITE]],
	"ciuccio": ["lemon", [Color(1.0, 0.88, 0.20), Color(0.98, 0.94, 0.42), Color(0.45, 0.66, 0.22)]],
	"fiammetta": ["leaf", [Color(0.86, 0.10, 0.20), Color(0.95, 0.30, 0.42), Color(0.62, 0.04, 0.14)]],
	"pasquale": ["paper", [Color(0.97, 0.95, 0.88), Color(0.90, 0.88, 0.80)]],
	"carmela": ["paper", [Color(0.20, 0.62, 0.30), Color(1.0, 0.84, 0.20), Color(0.97, 0.96, 0.92)]],
	"gaetano": ["paper", [Color(0.92, 0.20, 0.16), Color(1.0, 0.80, 0.20), Color(0.20, 0.55, 0.90), Color(0.30, 0.75, 0.40)]],
	"rosaria": ["bean", [Color(0.42, 0.22, 0.11), Color(0.30, 0.15, 0.07), Color(0.96, 0.92, 0.84)]],
	"totonno": ["shard", [Color(0.44, 0.18, 0.09), Color(0.97, 0.95, 0.88), Color(0.62, 0.30, 0.14)]],
	"munaciello": ["bean", [Color(1.0, 0.82, 0.32), Color(0.86, 0.62, 0.22), Color(0.80, 0.82, 0.88)]],
	"assunta": ["paper", [Color(0.96, 0.93, 0.84), Color(0.88, 0.14, 0.12), Color(0.62, 0.22, 0.56)]],
	"mimi": ["note", [Color(0.16, 0.14, 0.24), Color(0.86, 0.12, 0.16), Color(1.0, 0.92, 0.70)]],
	"sasa": ["lemon", [Color(1.0, 0.88, 0.20), Color(1.0, 0.95, 0.50), Color(0.80, 0.94, 1.0)]],
	"ngubu": ["drop", [Color(0.62, 0.90, 0.90), Color(0.92, 0.98, 1.0), Color(0.42, 0.74, 0.80)]],
	"pelejo": ["leaf", [Color(0.36, 0.62, 0.22), Color(0.66, 0.82, 0.34), Color(0.24, 0.46, 0.20)]],
	"kapi": ["leaf", [Color(0.40, 0.62, 0.28), Color(0.70, 0.80, 0.42), Color(0.22, 0.42, 0.22)]],
	"bufeo": ["leaf", [Color(0.90, 0.10, 0.24), Color(0.98, 0.42, 0.52), Color(0.66, 0.04, 0.16)]],
	"cardboard": ["paper", [Color(0.82, 0.62, 0.38), Color(0.70, 0.50, 0.28), Color(0.94, 0.90, 0.80)]],
	"signal": ["paper", [Color(1.0, 0.92, 0.55), Color(1.0, 0.66, 0.23), Color(0.97, 0.96, 0.92)]],
	"pulcinella": ["tube", [Color(1.0, 0.84, 0.46), Color(0.98, 0.76, 0.36)]]}
static var _scrap_mats: Dictionary = {}

## A small cut-out picture, drawn once. x points right, y up, both -1 to 1.
static func _scrap_mat(shape: String) -> StandardMaterial3D:
	if _scrap_mats.has(shape):
		return _scrap_mats[shape]
	const N := 40
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for j in N:
		for i in N:
			var x := (i + 0.5) / N * 2.0 - 1.0
			var y := 1.0 - (j + 0.5) / N * 2.0
			var r := sqrt(x * x + y * y)
			var c := Color(0, 0, 0, 0)
			match shape:
				"leaf":
					if absf(y) < 0.52 * (1.0 - x * x): c = Color.WHITE.darkened(0.25 if absf(y) < 0.05 else 0.0)
				"drop":
					if Vector2(x + 0.3, y).length() < 0.42 or (x > -0.3 and absf(y) < 0.42 * (0.8 - x) / 1.1): c = Color.WHITE.darkened(0.0 if Vector2(x + 0.4, y - 0.12).length() < 0.16 else 0.14)
				"shard":
					if absf(x) * 0.9 + absf(y - x * 0.35) * 1.5 < 0.72: c = Color.WHITE.darkened(0.0 if y > x * 0.35 else 0.22)
				"wedge":
					if absf(y) < 0.42 * (x + 0.9) and x < 0.72: c = Color.WHITE.darkened(0.22 if Vector2(x - 0.3, y + 0.2).length() < 0.15 or Vector2(x - 0.05, y - 0.1).length() < 0.11 else (0.30 if x > 0.56 else 0.0))
				"slice":
					if absf(y) < 0.46 * (x + 0.95) and x < 0.86:
						c = Color(0.80, 0.52, 0.22) if x > 0.60 else Color(0.90, 0.28, 0.14)
						if x < 0.55 and (Vector2(x - 0.25, y - 0.18).length() < 0.19 or Vector2(x + 0.15, y + 0.05).length() < 0.15): c = Color(0.99, 0.96, 0.86)
				"lemon":
					if r < 0.66 or (absf(y) < 0.16 and absf(x) < 0.86): c = Color.WHITE.darkened(0.18 * clampf(-y + 0.2, 0.0, 1.0))
				"paper":
					if absf(x) < 0.52 and absf(y) < 0.74: c = Color.WHITE.darkened(0.28 if fposmod(y * 5.0, 1.0) < 0.28 and absf(x) < 0.38 else 0.0)
				"note":
					if Vector2((x + 0.22) * 0.8, y + 0.48).length() < 0.27 or (absf(x - 0.08) < 0.07 and y > -0.5 and y < 0.8) or (x > 0.05 and x < 0.55 and absf(y - 0.8 + x * 0.7) < 0.14): c = Color.WHITE
				"bean":
					if x * x / 0.62 + y * y / 0.30 < 1.0: c = Color.WHITE.darkened(0.45 if absf(y - 0.10 * sin(x * 4.0)) < 0.07 else 0.0)
				"tube":
					var a := absf(Vector2(x, y + 0.55).length() - 0.72)
					if a < 0.25 and y > -0.55: c = Color.WHITE.darkened(0.25 * a / 0.25)
			img.set_pixel(i, j, c)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = ImageTexture.create_from_image(img)
	_scrap_mats[shape] = m
	return m

## Bits of a hero's trade, thrown up and tumbling back down.
func scraps(p: Vector2, key: String, n := 9, speed := 5.0, wide := 0.4) -> void:
	if count > 50 or not SCRAPS.has(key):
		return
	var e := CPUParticles3D.new()
	e.amount = n
	e.lifetime = 1.0
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = wide
	e.direction = Vector3.UP
	e.spread = 55.0
	e.gravity = Vector3(0, -12.0, 0)
	e.initial_velocity_min = speed * 0.6
	e.initial_velocity_max = speed * 1.15
	e.angle_min = -180.0
	e.angle_max = 180.0
	e.angular_velocity_min = -420.0
	e.angular_velocity_max = 420.0
	e.scale_amount_min = 0.65
	e.scale_amount_max = 1.1
	var shades: Array = SCRAPS[key][1]
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array(range(shades.size()).map(func(i: int) -> float: return float(i) / shades.size()))
	g.colors = PackedColorArray(shades)
	e.color_initial_ramp = g
	_puff(e, p, 0.5, _scrap_mat(SCRAPS[key][0]), 0.42, [Color.WHITE, Color.WHITE])

## A rocket goes up from here and opens. `late` is how many seconds to wait first, `low` where it stands: a roof, for one.
func firework(p: Vector2, c: Color, late := 0.0, high := 5.5, low := 0.5) -> void:
	var tw := create_tween()
	tw.tween_interval(maxf(late, 0.01))
	tw.tween_callback(func() -> void:
		var m := bolt_mesh(1.8, 0.28, vivid(c), 1.4)
		add_child(m)
		m.rotation = Vector3(0, 0, PI * 0.5)
		m.position = Vector3(p.x, low, p.y)
		var up := create_tween()
		up.tween_property(m, "position:y", high, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		up.tween_callback(func() -> void:
			m.queue_free()
			_bloom(p, c, high)))

static var _streak: CylinderMesh

## A burning streak, thick in front, drawn in its own colour by day as well as by night.
static func _streak_mat(c: Color) -> StandardMaterial3D:
	var k := "streak" + c.to_html()
	if not _spark_mats.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color.from_hsv(c.h, minf(1.0, c.s * 1.15), 1.0) * 1.22          # brighter, and the night turns every colour white
		m.albedo_color.a = 1.0
		_spark_mats[k] = m
	return _spark_mats[k]

func _bloom(p: Vector2, c: Color, high: float) -> void:
	if count > 60:
		return
	if _streak == null:
		_streak = CylinderMesh.new()
		_streak.top_radius = 0.042
		_streak.bottom_radius = 0.006
		_streak.height = 0.85
		_streak.radial_segments = 5
		_streak.rings = 0
	for ring_ in 2:
		var e := CPUParticles3D.new()
		e.amount = 60 if ring_ == 0 else 24
		e.lifetime = 1.3
		e.direction = Vector3.UP
		e.spread = 180.0
		e.gravity = Vector3(0, -2.2, 0)
		e.initial_velocity_min = 6.2 if ring_ == 0 else 2.6
		e.initial_velocity_max = 7.0 if ring_ == 0 else 3.4
		e.damping_min = 3.6
		e.damping_max = 4.6
		e.scale_amount_min = 0.6
		e.scale_amount_max = 1.2
		e.particle_flag_align_y = true               # every one points the way it flies
		_puff(e, p, high, _streak_mat(vivid(c) if ring_ == 0 else Color(1.0, 0.86, 0.50)), 0.17, [Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
		e.mesh = _streak
	glint(p, vivid(c), 7.0, 14.0, 0.7, high)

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

## Sparks that keep rising from a burning floor.
static func embers(r: float) -> CPUParticles3D:
	var e := CPUParticles3D.new()
	e.amount = 46
	e.lifetime = 0.9
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	e.emission_ring_axis = Vector3.UP
	e.emission_ring_radius = r * 0.92
	e.emission_ring_inner_radius = 0.4
	e.emission_ring_height = 0.1
	e.direction = Vector3.UP
	e.spread = 14.0
	e.gravity = Vector3(0, 2.4, 0)
	e.initial_velocity_min = 0.8
	e.initial_velocity_max = 2.2
	e.scale_amount_min = 0.4
	e.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.30)
	q.material = _spark_mat(Color(1.0, 0.46, 0.10), true)
	e.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1.0, 0.3, 0.1, 0.0))
	e.color_ramp = g
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return e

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
