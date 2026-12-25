class_name Scenery extends Node3D
## Builds the battlefield's look: sculpted terrain, river, forest, grass, sky, light and drifting particles.
## Purely visual. The simulation only knows the flat walkability grid in GameMap.
const MARGIN := 40
const RES := 2                 # height samples per world unit
const CHUNK := 20.0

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
var world: World                # read only: the hour, who has fallen, whose Great Lantern still burns
var places: Landmarks
var river: River
var ground: ShaderMaterial
var stones: Array[ShaderMaterial] = []
var dusk := -1.0
var hour_override := -1.0       # tools/look_map.gd sets this to see any hour at once
var seam := 80.0
var hearth := Vector2.ONE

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
	places = Landmarks.new()
	if _heights.is_empty():
		places.plan(map)
		_sculpt()
		_heights = [height, wall_dist, hw, hh, places.clearings]
	height = _heights[0].duplicate()
	wall_dist = _heights[1].duplicate()
	hw = _heights[2]
	hh = _heights[3]
	places.clearings = _heights[4].duplicate()
	_ground(mask)
	add_child(places)
	places.build(height_at)
	river = River.new()
	add_child(river)
	river.build(quality)
	_plant()
	_air()
	_hour(0.0)

static var _heights: Array = []      # the ground is the same in every match, so it is worked out once

## Works out the ground ahead of time. Safe on another thread: it touches nothing on screen.
static func prepare(map_: GameMap) -> void:
	if _heights.is_empty():
		var s := Scenery.new()
		s.map = map_
		s.places = Landmarks.new()
		s.places.plan(map_)
		s._sculpt()
		_heights = [s.height, s.wall_dist, s.hw, s.hh, s.places.clearings]
		s.places.free()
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
	_shape(Rect2(70, 0, 20, 10), func(p: Vector2, h: float) -> float:      # the channel below the dam, and the hill behind it
		var off := absf(p.x - 80.0)
		if p.y > 6.0:
			return lerpf(h, -0.55, smoothstep(5.6, 4.6, off) * smoothstep(6.0, 6.4, p.y))
		return lerpf(h, 2.1 + 0.25 * (5.0 - p.y), smoothstep(9.0, 6.5, off) * smoothstep(4.0, 3.0, p.y)) if p.y < 4.2 or off > 6.0 else -0.6)
	_shape(Rect2(50, 91, 60, 36), func(p: Vector2, h: float) -> float:      # the Stillwater
		var r := Vector2((p.x - 80.0) / 27.0, (p.y - 106.0) / 11.0).length() + broad.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.22
		var mouth := smoothstep(5.6, 4.4, absf(p.x - 80.0)) * smoothstep(90.9, 91.6, p.y) * smoothstep(108.0, 100.0, p.y)
		return minf(h, lerpf(h, -1.6, maxf(smoothstep(1.04, 0.84, r), 0.0))) if mouth <= 0.0 else lerpf(minf(h, lerpf(h, -1.6, smoothstep(1.04, 0.84, r))), minf(h, -0.6), mouth))
	for by: float in Landmarks.BRIDGES:
		_shape(Rect2(71, by - 6.5, 18, 13), func(p: Vector2, h: float) -> float:
			var off := absf(p.x - 80.0)
			var e := absf(p.y - by)
			var wet_ := smoothstep(5.4, 4.6, off) * smoothstep(2.9, 3.3, e) * smoothstep(6.4, 4.4, e)
			h = lerpf(h, minf(h, -0.55), wet_)
			return maxf(h, 0.30 * smoothstep(7.0, 3.0, off)) if e < 3.0 else h)
	_shape(Rect2(70, 20, 20, 20), func(p: Vector2, h: float) -> float:      # the drowned court stands higher than the river bed
		return lerpf(h, maxf(h, -0.33), smoothstep(8.2, 7.4, p.distance_to(GameMap.KING_PIT))))
	for c: Array in places.clearings:
		if c[2] < 0.0:
			continue
		var at: Vector2 = c[0]
		var r: float = c[1]
		_shape(Rect2(at - Vector2.ONE * (r + 2.0), Vector2.ONE * (r + 2.0) * 2.0), func(p: Vector2, h: float) -> float:
			return h if dist_at(p) < 0.3 else lerpf(h, minf(c[2], 0.25 + dist_at(p) * 0.7), smoothstep(r + 1.6, r * 0.8, p.distance_to(at))))

func _shape(area: Rect2, f: Callable) -> void:
	for y in range(maxi(0, int((area.position.y + MARGIN) * RES)), mini(hh, int((area.end.y + MARGIN) * RES) + 1)):
		for x in range(maxi(0, int((area.position.x + MARGIN) * RES)), mini(hw, int((area.end.x + MARGIN) * RES) + 1)):
			height[y * hw + x] = f.call(Vector2((x + 0.5) / RES - MARGIN, (y + 0.5) / RES - MARGIN), height[y * hw + x])

## What the ground shader needs to lay the roads: how far along its lane a point is, how far from the middle, how deep into blocked
## ground, and which way the lane runs there.
func _plan() -> ImageTexture:
	var px := PackedFloat32Array()
	px.resize(hw * hh * 4)
	for i in hw * hh:
		px[i * 4 + 2] = wall_dist[i]
	var near := PackedFloat32Array()
	near.resize(hw * hh)
	near.fill(5.2)
	@warning_ignore("integer_division")
	var mid := hw / 2
	for l in 3:
		var pts := map.lanes[l]
		if l != 1:
			for pass_ in 3:       # round the corners off, so boards and stones turn with the road instead of folding
				var soft := PackedVector2Array([pts[0]])
				for i in pts.size() - 1:
					soft.append(pts[i].lerp(pts[i + 1], 0.25))
					soft.append(pts[i].lerp(pts[i + 1], 0.75))
				soft.append(pts[pts.size() - 1])
				pts = soft
		var total := 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		var s0 := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var d := b - a
			var len_ := d.length()
			if a.x > 80.5:
				break
			var u := d / len_
			var ang := u.angle()
			for y in range(int((minf(a.y, b.y) - 5.0 + MARGIN) * RES), int((maxf(a.y, b.y) + 5.0 + MARGIN) * RES) + 1):
				for x in range(int((minf(a.x, b.x) - 5.0 + MARGIN) * RES), mini(mid, int((maxf(a.x, b.x) + 5.0 + MARGIN) * RES) + 1)):
					var q := Vector2((x + 0.5) / RES - MARGIN, (y + 0.5) / RES - MARGIN) - a
					var k := q.dot(u)
					var off := (q - u * clampf(k, 0.0, len_)).length()
					var j := y * hw + x
					if off < near[j]:
						near[j] = off
						var t := q.dot(Vector2(-u.y, u.x))
						var e := (y * hw + hw - 1 - x) * 4
						j *= 4
						px[j] = s0 + k
						px[j + 1] = t
						px[j + 3] = ang
						px[e] = total - s0 - k
						px[e + 1] = t
						px[e + 3] = -ang
			s0 += len_
	return ImageTexture.create_from_image(Image.create_from_data(hw, hh, false, Image.FORMAT_RGBAF, px.to_byte_array()))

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

## Where a unit's feet go: on the ground, over the hump of a bridge, or wading knee-deep through the river.
func foot_y(p: Vector2) -> float:
	return clampf(height_at(p), -0.42, 0.32)

func _ground(mask: Texture2D) -> void:
	var img := Image.create_from_data(hw, hh, false, Image.FORMAT_RF, height.to_byte_array())
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/terrain.gdshader")
	var ht := ImageTexture.create_from_image(img)
	sm.set_shader_parameter("height_tex", ht)
	RenderingServer.global_shader_parameter_set("ground_tex", ht)
	sm.set_shader_parameter("mask", mask)
	sm.set_shader_parameter("noise_tex", tex("noise"))
	sm.set_shader_parameter("plan", _plan())
	ground = sm
	for k: String in ["cobble", "slab", "plank", "ridge", "marsh", "rock"]:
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
	var rock := stone_mat("rock", 2.6, 0.45)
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
	stones.append_array([bark, rock])
	# One look at the trees tells you which quarter you are in: honey, plum, meadow green, deep teal
	var autumn := [[Color(0.92, 0.50, 0.07), Color(0.90, 0.40, 0.05), Color(0.86, 0.62, 0.12), Color(0.80, 0.30, 0.05)], [Color(0.27, 0.050, 0.070), Color(0.20, 0.060, 0.110), Color(0.17, 0.095, 0.175), Color(0.36, 0.120, 0.055)]]
	var green := [[Color(0.24, 0.40, 0.10), Color(0.35, 0.46, 0.12), Color(0.17, 0.33, 0.12), Color(0.45, 0.47, 0.14)], [Color(0.06, 0.21, 0.18), Color(0.07, 0.17, 0.19), Color(0.11, 0.26, 0.20), Color(0.14, 0.13, 0.22)]]
	var dense := [0.45, 0.75, 1.3][quality] as float
	for y in range(-MARGIN + 4, GameMap.H + MARGIN - 4):
		for x in range(-MARGIN + 4, GameMap.W + MARGIN - 4):
			var inside := x >= 0 and y >= 0 and x < GameMap.W and y < GameMap.H
			var i := y * GameMap.W + x
			var south := clampf((y - 42.0 + rng.randfn() * 5.0) / 16.0, 0.0, 1.0)
			var east := clampf((x - 80.0 + rng.randfn() * 5.0) / 22.0 + 0.5, 0.0, 1.0)
			var gc := Color(0.48, 0.38, 0.12).lerp(Color(0.36, 0.24, 0.20), east).lerp(Color(0.17, 0.31, 0.08).lerp(Color(0.08, 0.25, 0.16), east), south)
			var side := 1 if rng.randf() < east else 0
			if inside and map.walk[i] == 1:
				if map.reeds[i] > 0:
					for k in 4:
						var p := Vector2(x + rng.randf(), y + rng.randf())
						put.call("reed", p, height_at(p) - 0.03, _spin(rng.randf_range(0.75, 1.2)), Color(0.72, 0.56, 0.24).lerp(Color(0.22, 0.42, 0.16), south).darkened(rng.randf() * 0.25))
				if map.road[i] == 1 and rng.randf() > 0.05 or map.water[i] == 1:
					continue
				var paved := minf(Vector2(x, y).distance_to(GameMap.CORE[0]), Vector2(x, y).distance_to(GameMap.CORE[1]))
				if paved < 13.0 and rng.randf() > smoothstep(8.0, 13.0, paved) * 0.7 or Vector2(x, y).distance_to(GameMap.KING_PIT) < 7.0:
					continue
				for k in int(3.6 * dense):
					var p := Vector2(x + rng.randf(), y + rng.randf())
					put.call("grass%d" % (k % 2), p, height_at(p) - 0.02, _spin(rng.randf_range(0.7, 1.35)), gc.lightened(rng.randf() * 0.15).darkened(rng.randf() * 0.25))
				continue
			var p := Vector2(x + rng.randf(), y + rng.randf())
			var d := dist_at(p)
			var h := height_at(p)
			if h < -0.05:
				continue
			var kept := false       # leave room for the landmarks
			for c: Array in places.clearings:
				if p.distance_to(c[0]) < float(c[1]) + (0.4 if d < 1.7 else 1.3):
					kept = true
			if kept:
				if rng.randf() < 0.25:
					put.call("fern", p, h - 0.05, _spin(rng.randf_range(0.6, 1.0)), Color(0.70, 0.40, 0.12).lerp(Color(0.22, 0.40, 0.13), south))
				for k in int(3.0 * dense):
					var q := p + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
					put.call("grass0", q, height_at(q) - 0.03, _spin(rng.randf_range(0.9, 1.6)), gc.darkened(rng.randf() * 0.3))
				continue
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
			var c: Color = autumn[side][rng.randi() % 4] if rng.randf() > south else green[side][rng.randi() % 4]
			c = c.darkened(rng.randf() * 0.18)
			if hides:
				if rng.randf() < 0.30:
					put.call("bush", p, h - 0.1, _spin(rng.randf_range(0.7, 1.15)), c)
				elif rng.randf() < 0.3:
					put.call("fern", p, h - 0.05, _spin(rng.randf_range(0.9, 1.6)), Color(0.70, 0.40, 0.12).lerp(Color(0.22, 0.40, 0.13), south))
			elif rng.randf() < 0.155:
				var conifer := rng.randf() < lerpf(0.16, 0.55, south)
				if conifer:
					put.call("pine%d" % (rng.randi() % 2), p, h - 0.1, _spin(rng.randf_range(0.8, 1.25)), Color(0.24, 0.32, 0.13).lerp(Color(0.16, 0.20, 0.26), east).lerp(Color(0.12, 0.27, 0.13).lerp(Color(0.07, 0.19, 0.16), east), south).darkened(rng.randf() * 0.2))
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

# ---------------------------------------------------------------- the hour

## Late sun until about minute 4, dusk around 12, lantern night from 20.
static func dusk_at(t: float) -> float:
	return smoothstep(200.0, 1200.0, t)

## d = 0 golden hour, 0.5 dusk, 1 lantern night. The ground and trees lose more light than characters do, so fights stay readable.
func _hour(d: float) -> void:
	dusk = d
	var env := ($Env as WorldEnvironment).environment
	var low := smoothstep(0.0, 0.55, d)
	var moon := smoothstep(0.50, 1.0, d)
	sun.light_color = Color(1.0, 0.84, 0.64).lerp(Color(1.0, 0.70, 0.52), low).lerp(Color(0.66, 0.74, 0.98), moon)
	sun.light_energy = lerpf(lerpf(3.5, 2.6, low), 1.55, moon)
	sun.rotation_degrees.x = lerpf(lerpf(-43.0, -30.0, low), -50.0, moon)
	sun.light_volumetric_fog_energy = lerpf(1.4, 0.8, moon)
	env.ambient_light_color = Color(0.40, 0.52, 0.86).lerp(Color(0.42, 0.44, 0.84), low).lerp(Color(0.42, 0.48, 0.80), moon)
	env.ambient_light_energy = lerpf(lerpf(1.05, 1.10, low), 1.10, moon)
	env.tonemap_exposure = lerpf(lerpf(1.34, 1.42, low), 1.55, moon)
	env.adjustment_saturation = lerpf(lerpf(1.16, 1.04, low), 1.06, moon)
	env.glow_intensity = lerpf(0.7, 0.95, moon)
	for m: ShaderMaterial in ([ground, Landmarks.material()] as Array) + plant_mats + stones:
		if m:
			m.set_shader_parameter("dusk", d)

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
	if world:
		var d := dusk_at(world.t) if hour_override < 0.0 else hour_override
		if absf(d - dusk) > 0.004:
			_hour(d)
		# The two skies meet further from whoever is winning
		var lead: float = (world.towers_down[1] - world.towers_down[0]) * 0.8 + (world.team_kills[0] - world.team_kills[1]) * 0.15
		seam = lerpf(seam, 80.0 + clampf(lead, -3.0, 3.0), minf(1.0, get_process_delta_time() * 0.4))
		for team in 2:
			var burns: float = 1.0 if world.cores[team] == null or world.cores[team].alive else 0.0
			if hearth[team] != burns:
				hearth[team] = burns
				places.set_power(team, burns)
				ground.set_shader_parameter("hearth", hearth)
		river.water.set_shader_parameter("seam", seam)
	river.follow(world, get_process_delta_time(), w, maxf(dusk, 0.0))
