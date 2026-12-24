class_name Scenery extends Node3D
## Builds the battlefield's look: sculpted terrain, river, forest, grass, sky, light and drifting particles.
## Purely visual. The simulation only knows the flat walkability grid in GameMap.
const MARGIN := 40
const RES := 2                 # height samples per world unit
const CHUNK := 20.0
const WATER_Y := -0.16

static var _tex: Dictionary = {}
var map: GameMap
var quality := 1               # 0 low, 1 high, 2 ultra
var hw := 0
var hh := 0
var height := PackedFloat32Array()
var wall_dist := PackedFloat32Array()
var plant_mats: Array[ShaderMaterial] = []
var leaves: GPUParticles3D
var flies: GPUParticles3D
var sun: DirectionalLight3D
var rng := RandomNumberGenerator.new()

static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://art/%s.png" % n)
	return _tex[n]

func build(map_: GameMap, quality_: int, mask: Texture2D) -> void:
	map = map_
	quality = quality_
	rng.seed = 4
	light(self, quality)
	sun = get_node("Sun")
	if _heights.is_empty():
		_sculpt()
		_heights = [height, wall_dist, hw, hh]
	height = _heights[0].duplicate()
	wall_dist = _heights[1].duplicate()
	hw = _heights[2]
	hh = _heights[3]
	_ground(mask)
	_river()
	_plant()
	_air()

static var _heights: Array = []      # the ground is the same in every match, so it is worked out once

## Works out the ground ahead of time. Safe on another thread: it touches nothing on screen.
static func prepare(map_: GameMap) -> void:
	if _heights.is_empty():
		var s := Scenery.new()
		s.map = map_
		s._sculpt()
		_heights = [s.height, s.wall_dist, s.hw, s.hh]
		s.free()

# ---------------------------------------------------------------- light and sky

static var render_scale := 1.0        # the player's 3D resolution setting; main.gd sets it

## Edge smoothing and render scale for a preset.
static func view_quality(vp: Viewport, q: int) -> void:
	vp.msaa_3d = Viewport.MSAA_2X if q > 1 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if q > 1 else (Viewport.SCREEN_SPACE_AA_SMAA if q == 1 else Viewport.SCREEN_SPACE_AA_FXAA)
	vp.scaling_3d_scale = (0.77 if q == 0 else 1.0) * render_scale
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if vp.scaling_3d_scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR

## The parts of the lighting that depend on the preset.
static func _preset(env: Environment, sun: DirectionalLight3D, q: int) -> void:
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if q > 0 else Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = q > 1      # costs a third of the frame on older cards; models and ground carry baked shading anyway
	env.volumetric_fog_enabled = q > 0
	sun.light_angular_distance = 0.7 if q > 1 else 0.0
	sun.directional_shadow_blend_splits = q > 1

## Changes preset during a match. Grass density and ground detail are built in, so those follow at the next match.
func restyle(q: int) -> void:
	quality = q
	view_quality(get_tree().root, q)
	_preset(($Env as WorldEnvironment).environment, $Sun as DirectionalLight3D, q)

static func light(parent: Node3D, q: int) -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/sky.gdshader")
	sm.set_shader_parameter("noise_tex", tex("noise"))
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.05
	env.ambient_light_sky_contribution = 0.25
	env.ambient_light_color = Color(0.40, 0.52, 0.86)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.34
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.adjustment_contrast = 1.12
	env.ssao_radius = 1.1
	env.ssao_intensity = 2.6
	env.ssao_power = 1.6
	env.ssao_light_affect = 0.15
	env.volumetric_fog_density = 0.003
	env.volumetric_fog_albedo = Color(0.92, 0.92, 0.95)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_ambient_inject = 0.25
	var we := WorldEnvironment.new()
	we.name = "Env"
	we.environment = env
	parent.add_child(we)
	var s := DirectionalLight3D.new()
	s.name = "Sun"
	s.rotation_degrees = Vector3(-40, -52, 0)
	s.light_color = Color(1.0, 0.84, 0.64)
	s.light_energy = 3.5
	s.light_volumetric_fog_energy = 1.4
	s.shadow_enabled = true
	s.shadow_blur = 1.3
	s.shadow_normal_bias = 1.2
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.directional_shadow_max_distance = 62.0
	parent.add_child(s)
	_preset(env, s, q)
	# Cool bounce from the open sky so shadows keep colour instead of going black
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 140, 0)
	fill.light_color = Color(0.42, 0.52, 0.95)
	fill.light_energy = 0.32
	fill.light_specular = 0.2
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	parent.add_child(fill)
	return env

# ---------------------------------------------------------------- terrain

func _sculpt() -> void:
	var gw := GameMap.W + MARGIN * 2
	var gh := GameMap.H + MARGIN * 2
	var dist := PackedFloat32Array()
	var wet := PackedFloat32Array()
	dist.resize(gw * gh)
	wet.resize(gw * gh)
	for y in gh:
		for x in gw:
			var cx := clampi(x - MARGIN, 0, GameMap.W - 1)
			var cy := clampi(y - MARGIN, 0, GameMap.H - 1)
			var i := cy * GameMap.W + cx
			var n := map.nearest[i]
			@warning_ignore("integer_division")
			dist[y * gw + x] = Vector2(x - MARGIN - n % GameMap.W, y - MARGIN - n / GameMap.W).length()
			if x - MARGIN == cx and y - MARGIN == cy:
				wet[y * gw + x] = map.water[i]
	for pass_ in 2:
		var soft := wet.duplicate()
		for y in range(1, gh - 1):
			for x in range(1, gw - 1):
				var i := y * gw + x
				soft[i] = (wet[i] * 2.0 + wet[i - 1] + wet[i + 1] + wet[i - gw] + wet[i + gw]) / 6.0
		wet = soft
	var broad := FastNoiseLite.new()
	broad.seed = 3
	broad.frequency = 0.035
	broad.fractal_octaves = 3
	var fine := FastNoiseLite.new()
	fine.seed = 9
	fine.frequency = 0.22
	fine.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	fine.fractal_octaves = 3
	hw = gw * RES
	hh = gh * RES
	height.resize(hw * hh)
	wall_dist.resize(hw * hh)
	for y in hh:
		for x in hw:
			var fx := (x + 0.5) / RES - 0.5
			var fy := (y + 0.5) / RES - 0.5
			var d := _lerp2(dist, gw, gh, fx, fy)
			var bend := broad.get_noise_2d(fx * 7.0, fy * 7.0) * 1.7
			var w := _lerp2(wet, gw, gh, fx + bend, fy + broad.get_noise_2d(fx * 7.0 + 300.0, fy * 7.0) * 2.2)
			var wx := fx + 0.5
			var wy := fy + 0.5
			var h := 0.0
			if d > 0.35:
				var rise := smoothstep(0.35, 2.3, d)
				h = rise * (1.15 + broad.get_noise_2d(wx, wy) * 0.9 + fine.get_noise_2d(wx, wy) * 0.65)
				h += smoothstep(3.0, 14.0, d) * (1.3 + broad.get_noise_2d(wx * 0.6, wy * 0.6 + 90.0) * 1.6)
				# The far rim climbs into highlands, except on the south side where it would block the camera.
				var north := smoothstep(30.0, -30.0, wy - MARGIN)
				h += smoothstep(8.0, 38.0, d) * (3.0 + 9.0 * north) * (0.7 + 0.6 * fine.get_noise_2d(wx * 0.25, wy * 0.25))
				h = maxf(h, 0.02)
			else:
				h = broad.get_noise_2d(wx * 3.0, wy * 3.0) * 0.015
			h -= smoothstep(0.22, 0.95, w) * (0.62 + 0.25 * fine.get_noise_2d(wx * 0.7, wy * 0.7))
			height[y * hw + x] = h
			wall_dist[y * hw + x] = d

func _lerp2(a: PackedFloat32Array, w: int, h: int, x: float, y: float) -> float:
	x = clampf(x, 0.0, w - 1.001)
	y = clampf(y, 0.0, h - 1.001)
	var ix := int(x)
	var iy := int(y)
	var tx := x - ix
	var ty := y - iy
	var i := iy * w + ix
	return lerpf(lerpf(a[i], a[i + 1], tx), lerpf(a[i + w], a[i + w + 1], tx), ty)

func height_at(p: Vector2) -> float:
	return _lerp2(height, hw, hh, (p.x + MARGIN) * RES - 0.5, (p.y + MARGIN) * RES - 0.5)

func dist_at(p: Vector2) -> float:
	return _lerp2(wall_dist, hw, hh, (p.x + MARGIN) * RES - 0.5, (p.y + MARGIN) * RES - 0.5)

## Where a unit's feet go: on the ground, or wading knee-deep through the river.
func foot_y(p: Vector2) -> float:
	return clampf(height_at(p), -0.42, 0.05)

func _ground(mask: Texture2D) -> void:
	var img := Image.create_from_data(hw, hh, false, Image.FORMAT_RF, height.to_byte_array())
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/terrain.gdshader")
	var ht := ImageTexture.create_from_image(img)
	sm.set_shader_parameter("height_tex", ht)
	RenderingServer.global_shader_parameter_set("ground_tex", ht)
	sm.set_shader_parameter("mask", mask)
	sm.set_shader_parameter("noise_tex", tex("noise"))
	for k: String in ["cobble", "ridge", "marsh", "rock"]:
		sm.set_shader_parameter(k + "_a", tex(k + "_albedo"))
		sm.set_shader_parameter(k + "_n", tex(k + "_normal"))
		sm.set_shader_parameter(k + "_o", tex(k + "_orm"))
	var pl := PlaneMesh.new()
	pl.size = Vector2(CHUNK, CHUNK)
	pl.subdivide_width = [29, 49, 59][quality]
	pl.subdivide_depth = pl.subdivide_width
	pl.custom_aabb = AABB(Vector3(-CHUNK * 0.5, -2, -CHUNK * 0.5), Vector3(CHUNK, 22, CHUNK))
	for y in 9:
		for x in 12:
			var mi := MeshInstance3D.new()
			mi.mesh = pl
			mi.material_override = sm
			mi.position = Vector3(-MARGIN + (x + 0.5) * CHUNK, 0, -MARGIN + (y + 0.5) * CHUNK)
			add_child(mi)

func _river() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/water.gdshader")
	sm.set_shader_parameter("ripples", tex("ripples_normal"))
	sm.set_shader_parameter("noise_tex", tex("noise"))
	var mi := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(26, 92)
	mi.mesh = pl
	mi.material_override = sm
	mi.position = Vector3(80, WATER_Y, 50)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---------------------------------------------------------------- plants and stones

static func stone_mat(k: String, scale: float, moss: float, fogged := true) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/stone.gdshader")
	sm.set_shader_parameter("tex_a", tex(k + "_albedo"))
	sm.set_shader_parameter("tex_n", tex(k + "_normal"))
	sm.set_shader_parameter("tex_o", tex(k + "_orm"))
	sm.set_shader_parameter("scale", scale)
	sm.set_shader_parameter("moss", moss)
	sm.set_shader_parameter("use_fog", fogged)
	return sm

## watch = heroes push these plants aside, or show through them if they are leaves overhead.
func leaf_mat(blades: bool, wind: float, watch := true) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/leaf.gdshader")
	sm.set_shader_parameter("atlas", tex("foliage"))
	sm.set_shader_parameter("noise_tex", tex("noise"))
	sm.set_shader_parameter("blades", blades)
	sm.set_shader_parameter("wind", wind)
	if watch:
		plant_mats.append(sm)
	return sm

static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, seg := 7) -> void:
	var ax := (b - a).normalized()
	var u := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u)
	for i in seg:
		var t0 := TAU * i / seg
		var t1 := TAU * (i + 1) / seg
		var n0 := u * cos(t0) + v * sin(t0)
		var n1 := u * cos(t1) + v * sin(t1)
		for q: Array in [[a + n0 * ra, n0], [b + n0 * rb, n0], [b + n1 * rb, n1], [a + n0 * ra, n0], [b + n1 * rb, n1], [a + n1 * ra, n1]]:
			st.set_color(Color.WHITE)
			st.set_normal(q[1])
			st.add_vertex(q[0])

static func _card(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, cell: int, n: Vector3, shade: float, sway: float) -> void:
	var u0 := cell / 3.0 + 0.004
	var u1 := (cell + 1) / 3.0 - 0.004
	var p := [c - right - up, c + right - up, c + right + up, c - right + up]
	var uv := [Vector2(u0, 0.996), Vector2(u1, 0.996), Vector2(u1, 0.004), Vector2(u0, 0.004)]
	var id := fposmod(sin(c.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0)   # lets each card fade on its own
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv2(Vector2(id, 0))
		st.set_color(Color(shade, shade, shade, sway))
		st.set_uv(uv[i])
		st.set_normal((n + (p[i] - c).normalized() * 0.45).normalized())
		st.add_vertex(p[i])

## Broadleaf tree: forking trunk with clumps of leaf cards. Normals point out from each clump, which reads as volume.
## shade = true builds the crown used only for casting shadows: far fewer cards, because stacked leaves cost more in the
## shadow map than everything else in the frame together.
static func tree_mesh(seed_value: int, tall: float, wide: float, bark: Material, leaf: Material, shade := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lv := SurfaceTool.new()
	lv.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3.ZERO
	var rad := 0.24 * tall / 5.0
	var clumps: Array = []
	for i in 5:   # roots
		var t := TAU * i / 5.0 + r.randf()
		_limb(wood, Vector3(0, 0.4, 0), Vector3(cos(t) * rad * 3.4, -0.2, sin(t) * rad * 3.4), rad * 0.75, 0.03, 5)
	for i in 5:
		var b := a + Vector3(r.randf_range(-0.2, 0.2), tall * 0.17, r.randf_range(-0.2, 0.2))
		_limb(wood, a, b, rad, rad * 0.82, 9)
		a = b
		rad *= 0.82
		if i >= 1:
			for k in 2:
				var t := r.randf() * TAU
				var e := b + Vector3(cos(t) * wide * r.randf_range(0.45, 0.85), tall * r.randf_range(0.06, 0.2), sin(t) * wide * r.randf_range(0.45, 0.85))
				var m := b.lerp(e, 0.5) + Vector3(0, 0.15, 0)
				_limb(wood, b, m, rad * 0.55, rad * 0.35, 6)
				_limb(wood, m, e, rad * 0.35, 0.025, 5)
				clumps.append([e, wide * r.randf_range(0.36, 0.52)])
	clumps.append([a + Vector3(0, tall * 0.08, 0), wide * 0.55])
	var mid := Vector3(0, tall * 0.68, 0)
	for c: Array in clumps:
		for i in (2 if shade else 21):
			var d := Vector3(r.randfn(), r.randfn() * 0.75, r.randfn()).normalized()
			var p: Vector3 = c[0] + d * float(c[1]) * r.randf_range(0.35, 0.95)
			var s: float = float(c[1]) * r.randf_range(0.75, 1.1) * (1.12 if shade else 0.62)
			var right := d.cross(Vector3.UP + Vector3(r.randf() * 0.4, 0, 0)).normalized().rotated(d, r.randf_range(-0.8, 0.8))
			var n := ((p - mid).normalized() * 0.6 + d * 0.5 + Vector3.UP * 0.25).normalized()
			_card(lv, p, right * s, d.cross(right).normalized() * s, 0, n, clampf(0.62 + 0.45 * (p.y - tall * 0.4) / tall + r.randf_range(-0.08, 0.08), 0.4, 1.1), 0.55 + 0.45 * p.y / tall)
	var mesh := wood.commit()
	mesh = lv.commit(mesh)
	mesh.surface_set_material(0, bark)
	mesh.surface_set_material(1, leaf)
	return mesh

## Conifer: tiers of drooping needle fans.
static func pine_mesh(seed_value: int, tall: float, wide: float, bark: Material, leaf: Material, shade := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(wood, Vector3(0, -0.2, 0), Vector3(0, tall * 0.5, 0), 0.20, 0.12, 8)
	_limb(wood, Vector3(0, tall * 0.5, 0), Vector3(0, tall, 0), 0.12, 0.02, 6)
	var lv := SurfaceTool.new()
	lv.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 7 if shade else 14
	for i in tiers:
		var f := i / float(tiers - 1)
		var y := lerpf(tall * 0.16, tall * 0.97, f)
		var len_ := wide * pow(1.0 - f, 0.8) + 0.22
		var n := maxi(4, int(6 - f * 3)) if shade else maxi(5, int(11 - f * 5))
		for k in n:
			var t := TAU * (k + r.randf() * 0.5) / n + i * 0.7
			var out := Vector3(cos(t), -0.30 - 0.18 * r.randf(), sin(t)).normalized()
			var side := out.cross(Vector3.UP).normalized().rotated(out, r.randf_range(-0.3, 0.3))
			_card(lv, Vector3(0, y, 0) + out * len_ * 0.5, side * len_ * 0.55, out * len_ * 0.55, 1, (Vector3(cos(t), 0.75, sin(t))).normalized(), 0.55 + 0.5 * f + r.randf_range(-0.08, 0.08), 0.3 + 0.5 * f)
	var mesh := lv.commit(wood.commit())
	mesh.surface_set_material(0, bark)
	mesh.surface_set_material(1, leaf)
	return mesh

static func fern_mesh(leaf: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var t := TAU * i / 5.0
		var out := Vector3(cos(t), 0.95, sin(t)).normalized()
		_card(st, out * 0.42, out.cross(Vector3.UP).normalized() * 0.46, out * 0.46, 2, Vector3(cos(t) * 0.4, 1, sin(t) * 0.4).normalized(), 0.9, 0.35)
	var m := st.commit()
	m.surface_set_material(0, leaf)
	return m

static func tuft_mesh(seed_value: int, blades: int, h: float, w: float, spread: float, mat: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in blades:
		var o := Vector3(r.randfn() * spread, 0, r.randfn() * spread)
		var t := r.randf() * TAU
		var side := Vector3(cos(t), 0, sin(t)) * w
		var lean := Vector3(r.randfn(), 0, r.randfn()) * 0.28 * h
		var bh := h * r.randf_range(0.6, 1.2)
		var rows := [[o, 1.0, 0.0], [o + lean * 0.35 + Vector3(0, bh * 0.55, 0), 0.75, 0.5], [o + lean + Vector3(0, bh, 0), 0.0, 1.0]]
		var n := (Vector3(0, 1, 0) + Vector3(-sin(t), 0, cos(t)) * 0.35).normalized()
		var sh := r.randf_range(0.8, 1.15)
		for s in 2:
			var a: Array = rows[s]
			var b: Array = rows[s + 1]
			var quad := [[a[0] - side * a[1], a[2]], [a[0] + side * a[1], a[2]], [b[0] + side * b[1], b[2]], [a[0] - side * a[1], a[2]], [b[0] + side * b[1], b[2]], [b[0] - side * b[1], b[2]]]
			for q: Array in (quad if s == 0 else quad.slice(0, 3)):
				st.set_color(Color(sh, sh, sh, q[1]))
				st.set_uv(Vector2(0.5, q[1]))
				st.set_normal(n)
				st.add_vertex(q[0])
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m

static func boulder_mesh(seed_value: int, mat: Material) -> ArrayMesh:
	var nz := FastNoiseLite.new()
	nz.seed = seed_value
	nz.frequency = 0.9
	var s := SphereMesh.new()
	s.radius = 0.8
	s.height = 1.5
	s.radial_segments = 20
	s.rings = 11
	var arr := s.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var k := 1.0 + nz.get_noise_3dv(p * 1.3) * 0.75
		p *= k
		for pl: Vector3 in [Vector3(1, 0.4, 0.3), Vector3(-0.5, 0.3, 1), Vector3(-0.8, 0.6, -0.5), Vector3(0.2, 1, 0.1)]:   # flat split faces
			var n := pl.normalized()
			var over := p.dot(n) - 0.62
			if over > 0.0:
				p -= n * over * 0.85
		v[i] = p
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m

func _plant() -> void:
	var bark := stone_mat("bark", 1.5, 0.35)
	var rock := stone_mat("rock", 2.6, 0.7)
	var leaf := leaf_mat(false, 0.20)
	var grass := leaf_mat(true, 0.13)
	var reed := leaf_mat(true, 0.30)
	var kinds := {
		"oak0": tree_mesh(1, 5.2, 2.1, bark, leaf), "oak1": tree_mesh(2, 4.4, 1.8, bark, leaf), "oak2": tree_mesh(5, 6.0, 2.4, bark, leaf),
		"bush": tree_mesh(7, 1.5, 1.0, bark, leaf), "pine0": pine_mesh(3, 6.4, 1.8, bark, leaf), "pine1": pine_mesh(4, 5.0, 1.5, bark, leaf),
		"fern": fern_mesh(leaf), "grass0": tuft_mesh(11, 13, 0.36, 0.022, 0.17, grass), "grass1": tuft_mesh(12, 10, 0.27, 0.02, 0.2, grass),
		"reed": tuft_mesh(13, 9, 1.55, 0.032, 0.16, reed), "rock0": boulder_mesh(21, rock), "rock1": boulder_mesh(22, rock), "rock2": boulder_mesh(23, rock)}
	var leaf_shade := leaf_mat(false, 0.16, false)
	var shades := {"oak0": tree_mesh(1, 5.2, 2.1, bark, leaf_shade, true), "oak1": tree_mesh(2, 4.4, 1.8, bark, leaf_shade, true), "oak2": tree_mesh(5, 6.0, 2.4, bark, leaf_shade, true), "bush": tree_mesh(7, 1.5, 1.0, bark, leaf_shade, true), "pine0": pine_mesh(3, 6.4, 1.8, bark, leaf_shade, true), "pine1": pine_mesh(4, 5.0, 1.5, bark, leaf_shade, true)}
	var bins := {}
	var put := func(k: String, p: Vector2, y: float, basis_: Basis, c: Color) -> void:
		var key := "%s|%d|%d" % [k, floori(p.x / CHUNK), floori(p.y / CHUNK)]
		if not bins.has(key):
			bins[key] = [k, []]
		bins[key][1].append([Transform3D(basis_, Vector3(p.x, y, p.y)), c])
	var autumn := [Color(0.90, 0.28, 0.05), Color(0.92, 0.42, 0.06), Color(0.72, 0.12, 0.05), Color(0.84, 0.54, 0.08), Color(0.62, 0.24, 0.07)]
	var green := [Color(0.19, 0.36, 0.12), Color(0.13, 0.30, 0.15), Color(0.27, 0.42, 0.14), Color(0.11, 0.25, 0.16)]
	var dense := [0.45, 0.75, 1.0][quality] as float
	for y in range(-MARGIN + 4, GameMap.H + MARGIN - 4):
		for x in range(-MARGIN + 4, GameMap.W + MARGIN - 4):
			var inside := x >= 0 and y >= 0 and x < GameMap.W and y < GameMap.H
			var i := y * GameMap.W + x
			var south := clampf((y - 42.0 + rng.randfn() * 5.0) / 16.0, 0.0, 1.0)
			var gc := Color(0.46, 0.37, 0.12).lerp(Color(0.13, 0.30, 0.09), south)
			if inside and map.walk[i] == 1:
				if map.reeds[i] > 0:
					for k in 4:
						var p := Vector2(x + rng.randf(), y + rng.randf())
						put.call("reed", p, height_at(p) - 0.03, _spin(rng.randf_range(0.75, 1.2)), Color(0.72, 0.56, 0.24).lerp(Color(0.22, 0.42, 0.16), south).darkened(rng.randf() * 0.25))
				if map.road[i] == 1 and rng.randf() > 0.05 or map.water[i] == 1:
					continue
				for k in int(3.6 * dense):
					var p := Vector2(x + rng.randf(), y + rng.randf())
					put.call("grass%d" % (k % 2), p, height_at(p) - 0.02, _spin(rng.randf_range(0.7, 1.35)), gc.lightened(rng.randf() * 0.15).darkened(rng.randf() * 0.25))
				continue
			var p := Vector2(x + rng.randf(), y + rng.randf())
			var d := dist_at(p)
			var h := height_at(p)
			if d < 1.7:
				if rng.randf() < 0.36:
					var s := rng.randf_range(0.45, 1.05)
					put.call("rock%d" % (rng.randi() % 3), p, h - 0.12, Basis.from_euler(Vector3(rng.randf() * 0.5, rng.randf() * TAU, rng.randf() * 0.5)).scaled(Vector3(s, s * rng.randf_range(0.7, 1.15), s)), Color(1.12, 1.0, 0.88).lerp(Color(0.80, 0.92, 0.88), south).darkened(rng.randf() * 0.2))
				elif rng.randf() < 0.5:
					put.call("fern", p, h - 0.05, _spin(rng.randf_range(0.7, 1.3)), Color(0.75, 0.42, 0.12).lerp(Color(0.24, 0.42, 0.13), south).darkened(rng.randf() * 0.25))
				for k in int(3.0 * dense):
					var q := p + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
					put.call("grass0", q, height_at(q) - 0.03, _spin(rng.randf_range(0.9, 1.6)), gc.darkened(rng.randf() * 0.3))
				continue
			# Keep tall crowns from hiding the paths just north of them.
			var hides := false
			for k: float in [2.5, 4.0, 5.2]:
				if dist_at(p + Vector2(0, -k)) < 0.6:
					hides = true
			var c: Color = autumn[rng.randi() % 5] if rng.randf() > south else green[rng.randi() % 4]
			c = c.darkened(rng.randf() * 0.18)
			if hides:
				if rng.randf() < 0.30:
					put.call("bush", p, h - 0.1, _spin(rng.randf_range(0.7, 1.15)), c)
				elif rng.randf() < 0.3:
					put.call("fern", p, h - 0.05, _spin(rng.randf_range(0.9, 1.6)), Color(0.70, 0.40, 0.12).lerp(Color(0.22, 0.40, 0.13), south))
			elif rng.randf() < 0.155:
				var conifer := rng.randf() < lerpf(0.16, 0.55, south)
				if conifer:
					put.call("pine%d" % (rng.randi() % 2), p, h - 0.1, _spin(rng.randf_range(0.8, 1.25)), Color(0.22, 0.32, 0.14).lerp(Color(0.10, 0.25, 0.15), south).darkened(rng.randf() * 0.2))
				else:
					put.call("oak%d" % (rng.randi() % 3), p, h - 0.1, _spin(rng.randf_range(0.8, 1.2)), c)
			elif rng.randf() < 0.10:
				put.call("bush", p, h - 0.1, _spin(rng.randf_range(0.6, 1.1)), c)
	for key: String in bins:
		var k: String = bins[key][0]
		var items: Array = bins[key][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = kinds[k]
		mm.instance_count = items.size()
		var buf := PackedFloat32Array()      # filled in one go: per-instance calls, and copying a finished one, wait for the graphics card
		buf.resize(items.size() * 16)
		var o := 0
		for it: Array in items:
			var x: Transform3D = it[0]
			var c: Color = it[1]
			var row := [x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z, c.r, c.g, c.b, c.a]
			for j in 16:
				buf[o + j] = row[j]
			o += 16
		mm.buffer = buf
		if shades.has(k):
			var low := MultiMeshInstance3D.new()
			low.multimesh = MultiMesh.new()
			low.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			low.multimesh.use_colors = true
			low.multimesh.mesh = shades[k]
			low.multimesh.instance_count = items.size()
			low.multimesh.buffer = buf
			low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			add_child(low)
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		var small := k.begins_with("grass") or k == "fern"
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if small or shades.has(k) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if small:
			n.visibility_range_end = 58.0
		add_child(n)

func _spin(s: float) -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))

# ---------------------------------------------------------------- air: leaves, fireflies

func _air() -> void:
	leaves = GPUParticles3D.new()
	leaves.amount = 90
	leaves.lifetime = 9.0
	leaves.preprocess = 9.0
	leaves.visibility_aabb = AABB(Vector3(-30, -12, -30), Vector3(60, 30, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 1, 17)
	pm.direction = Vector3(1, -0.5, 0.3)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0.12, -0.22, 0.05)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -160.0
	pm.angular_velocity_max = 160.0
	pm.particle_flag_rotate_y = true
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.9
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.color_ramp = _ramp([Color(0.75, 0.22, 0.03), Color(0.62, 0.10, 0.03)])
	leaves.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.19, 0.15)
	q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = load("res://view/leaf_fall.gdshader")
	q.material = m
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.draw_pass_1 = q
	add_child(leaves)
	flies = GPUParticles3D.new()
	flies.amount = 46
	flies.lifetime = 6.0
	flies.preprocess = 6.0
	flies.visibility_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 12, 60))
	var pf := ParticleProcessMaterial.new()
	pf.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pf.emission_box_extents = Vector3(24, 1.0, 17)
	pf.gravity = Vector3.ZERO
	pf.initial_velocity_min = 0.1
	pf.initial_velocity_max = 0.4
	pf.spread = 180.0
	pf.turbulence_enabled = true
	pf.turbulence_noise_strength = 1.2
	pf.color_ramp = _ramp([Color(1, 0.9, 0.4, 0), Color(1, 0.9, 0.45, 1), Color(0.8, 1.0, 0.4, 0.3), Color(1, 0.9, 0.4, 1), Color(1, 0.9, 0.4, 0)])
	flies.process_material = pf
	var s := QuadMesh.new()
	s.size = Vector2(0.09, 0.09)
	var fm := StandardMaterial3D.new()
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.vertex_color_use_as_albedo = true
	fm.albedo_color = Color(4, 3.6, 1.6)
	fm.albedo_texture = _dot()
	s.material = fm
	flies.draw_pass_1 = s
	add_child(flies)

static func _ramp(cs: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var off := PackedFloat32Array()
	for i in cs.size():
		off.append(i / float(maxi(1, cs.size() - 1)))
	g.offsets = off
	g.colors = PackedColorArray(cs)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

static func _dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t

## Keeps shadow detail on the ground in view: the camera hangs `zoom` units away, so nothing nearer needs any.
func frame(cam: Camera3D, zoom: float) -> void:
	cam.near = zoom * 0.35
	var far := zoom * 1.02 + 26.0
	sun.directional_shadow_max_distance = far
	sun.directional_shadow_split_1 = clampf((zoom * 1.02 + 1.0) / far, 0.1, 0.9)

func follow(focus: Vector2, heroes: Array[Unit]) -> void:
	leaves.position = Vector3(focus.x - 4.0, 7.0, focus.y)
	leaves.amount_ratio = 1.0 - 0.75 * smoothstep(45.0, 62.0, focus.y)
	flies.position = Vector3(focus.x, 1.1, focus.y)
	flies.amount_ratio = 0.15 + 0.85 * smoothstep(42.0, 60.0, focus.y)
	var w := PackedVector4Array()
	for h in heroes:
		w.append(Vector4(h.pos.x, h.pos.y, 1.0 if h.alive else 0.0, 0.0))
	while w.size() < 10:
		w.append(Vector4(-99, -99, 0, 0))
	for m in plant_mats:
		m.set_shader_parameter("walkers", w)
