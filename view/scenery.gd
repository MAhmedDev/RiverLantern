class_name Scenery extends Node3D
## Builds the battlefield's look: ground, harbour channel, city, trees, sky, light and drifting particles.
## Purely visual. The simulation only knows the flat walkability grid in GameMap.
const MARGIN := 40
const RES := 2                 # height samples per world unit
const CHUNK := 20.0

static var _tex: Dictionary = {}
var city: City
var map: GameMap
var quality := 1               # 0 low, 1 high, 2 ultra
var hw := 0
var hh := 0
var height := PackedFloat32Array()
var wall_dist := PackedFloat32Array()
var plant_mats: Array[ShaderMaterial] = []
var leaves: GeometryInstance3D        # GPUParticles3D, and in a browser Drift
var flies: GeometryInstance3D
var sun: DirectionalLight3D
var rng := RandomNumberGenerator.new()
var world: World                # read only: the hour, who has fallen, whose Great Oven still burns
var places: Landmarks
var river: River
var ground: ShaderMaterial
var stones: Array[ShaderMaterial] = []
var dusk := -1.0
var gloom := 0.0               # 1 under a rain cloud
var _gloom := 0.0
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
	City.settle()
	places = Landmarks.new()
	places.plan(map)
	_sculpt()
	_ground(mask)
	add_child(places)
	places.build(height_at)
	river = River.new()
	add_child(river)
	river.build(quality, map)
	_plant()
	Sculpts.cast_shades()
	_air()
	_hour(0.0)

# ---------------------------------------------------------------- light and sky

## In a browser (WebGL). The shaders take care of its other way with colours: view/screen.gdshaderinc.
static var plain := RenderingServer.get_current_rendering_method() == "gl_compatibility"

## A browser draws the light that casts shadows in a pass of its own and adds it to a picture that is in screen colours already. There the same
## sun is twice as bright and has lost its warmth: less of it, in a deeper colour, comes out as on a computer.
static func in_screen_colours(l: Light3D, share: float, deeper: float) -> void:
	l.light_energy *= share
	l.light_color = Color(pow(l.light_color.r, deeper), pow(l.light_color.g, deeper), pow(l.light_color.b, deeper))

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
	env.volumetric_fog_enabled = q > 0 and not plain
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
	if plain and parent is Scenery:      # WebGL works out all reflections anew in every frame if the clouds move, and a match never shows the sky
		var still := Shader.new()
		still.code = sm.shader.code.replace("TIME", "0.0")
		sm.shader = still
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
	env.adjustment_contrast = 1.12 * (0.88 if plain else 1.0)      # a browser has none of the lit haze that softens the shadows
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
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if plain else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS      # one map: half the work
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

static var _kept := {}                  # by city: height and distance to the nearest street, once worked out: a map never changes

func _sculpt() -> void:
	var gw := GameMap.W + MARGIN * 2
	var gh := GameMap.H + MARGIN * 2
	hw = gw * RES
	hh = gh * RES
	if _kept.has(map.town):
		height = _kept[map.town][0]
		wall_dist = _kept[map.town][1]
		return
	var naples := map.town == "naples"
	var dist := PackedFloat32Array()
	var wet := PackedFloat32Array()
	dist.resize(gw * gh)
	wet.resize(gw * gh)
	for y in gh:
		for x in gw:
			var cx := clampi(x - MARGIN, 0, GameMap.W - 1)
			var cy := clampi(y - MARGIN, 0, GameMap.H - 1)
			var i := cy * GameMap.W + cx
			var n := map.nearest_street[i]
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
			if d > 0.35:                                             # a kerb, then level ground for the houses
				h = 0.20 * smoothstep(0.30, 0.50, d) + broad.get_noise_2d(wx, wy) * 0.02
				# Behind the north lane of Naples the city climbs its hill in terraces
				var up := clampf((MARGIN + 2.0 - wy) / 5.0, 0.0, 8.0) if naples else 0.0
				h += (floorf(up) + smoothstep(0.55, 1.0, fposmod(up, 1.0))) * 1.55
				h = maxf(h, 0.02)
			else:
				h = broad.get_noise_2d(wx * 3.0, wy * 3.0) * 0.015
			# The quay: a raised kerb, then a wall straight down into the water
			if d <= 0.35:
				h += 0.075 * smoothstep(0.30, 0.36, w) * smoothstep(0.52, 0.47, w)
			h -= smoothstep(0.47, 0.60, w) * (0.62 + 0.25 * fine.get_noise_2d(wx * 0.7, wy * 0.7))
			height[y * hw + x] = h
			wall_dist[y * hw + x] = d
	if naples: _shape(Rect2(70, 0, 20, 10), func(p: Vector2, h: float) -> float:      # the channel below the aqueduct, and the hill behind it
		var off := absf(p.x - 80.0)
		if p.y > 6.0:
			return lerpf(h, -0.55, smoothstep(5.6, 4.6, off) * smoothstep(6.0, 6.4, p.y))
		return lerpf(h, 2.1 + 0.25 * (5.0 - p.y), smoothstep(9.0, 6.5, off) * smoothstep(4.0, 3.0, p.y)) if p.y < 4.2 or off > 6.0 else -0.6)
	for r: Array in Dress.OF[map.town].beyond:      # rivers go on where nobody can walk
		for i in r[0].size() - 1:
			var a: Vector2 = r[0][i]
			var b: Vector2 = r[0][i + 1]
			var half: float = r[1]
			_shape(Rect2(a.min(b) - Vector2.ONE * (half + 2.0), (a - b).abs() + Vector2.ONE * (half + 2.0) * 2.0), func(p: Vector2, h: float) -> float:
				return lerpf(h, minf(h, -0.95), smoothstep(half + 0.7, half - 0.5, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) + 0.5 * broad.get_noise_2d(p.x * 6.0, p.y * 6.0))))
	if Dress.OF[map.town].bay: _shape(Rect2(-40, 91, 240, 49), func(p: Vector2, h: float) -> float:      # the bay, a stone quay in front of it, and the river's mouth
		var mouth := smoothstep(5.6, 4.4, absf(p.x - 80.0)) * smoothstep(90.9, 91.6, p.y)
		return lerpf(lerpf(h, -2.2, smoothstep(95.3, 95.9, p.y)), minf(h, -0.6), mouth * (1.0 - smoothstep(95.0, 96.5, p.y))))
	for b: Array in map.bridges:
		var reach: Vector2 = Vector2(6.5, 6.5) * b[1].abs() + Vector2(9.0, 9.0) * b[1].abs().orthogonal().abs()
		_shape(Rect2(b[0] - reach, reach * 2.0), func(p: Vector2, h: float) -> float:
			var off := absf((p - b[0]).cross(b[1]))              # along the road, and across it
			var e := absf((p - b[0]).dot(b[1]))
			var wet_ := smoothstep(5.4, 4.6, off) * smoothstep(2.9, 3.3, e) * smoothstep(6.4, 4.4, e)
			h = lerpf(h, minf(h, -0.55), wet_)
			return maxf(h, 0.30 * smoothstep(7.0, 3.0, off)) if e < 3.0 else h)
	if naples: _shape(Rect2(70, 20, 20, 20), func(p: Vector2, h: float) -> float:      # the volcano: a round island of black rock, with the channel running past it on both sides
		var a := (p - map.mountain_pit).angle()
		var far := p.distance_to(map.mountain_pit)
		h = lerpf(h, minf(h, -0.58), smoothstep(8.1, 7.5, far + 0.18 * sin(a * 7.0)))
		return lerpf(h, 0.14, smoothstep(5.5, 5.0, far + 0.14 * sin(a * 5.0) + 0.10 * sin(a * 11.0 + 1.0))))
	for c: Array in places.clearings:
		if c[2] < 0.0:
			continue
		var at: Vector2 = c[0]
		var r: float = c[1]
		_shape(Rect2(at - Vector2.ONE * (r + 2.0), Vector2.ONE * (r + 2.0) * 2.0), func(p: Vector2, h: float) -> float:
			return h if dist_at(p) < 0.3 else lerpf(h, minf(c[2], 0.25 + dist_at(p) * 0.7), smoothstep(r + 1.6, r * 0.8, p.distance_to(at))))
	_kept[map.town] = [height, wall_dist]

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
		if pts.size() > 4:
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

## Where a unit's feet go: on the ground, over the hump of a bridge and its side walls, or wading knee-deep through the channel.
func foot_y(p: Vector2) -> float:
	var y := clampf(height_at(p), -0.42, 0.32)
	for b: Array in map.bridges:
		var q: Vector2 = p - b[0]
		var off := absf(q.cross(b[1]))
		if off < 5.6:                                   # up and over the low walls at the sides of the bridges, or up the steps between them
			var e := absf(q.dot(b[1]))
			var d := absf(e - 3.0)
			if off < 2.3:
				var out := e - 3.0
				if out > -0.5 and out < 2.2:
					y = maxf(y, 0.32 - 0.42 * clampf(out - 0.1, 0.0, 2.0))
				continue
			if d < 0.8:
				var top := 0.18 + 0.30 * smoothstep(7.0, 3.0, off)
				y = maxf(y, lerpf(y, top, smoothstep(0.8, 0.3, d)))
	return y

func _ground(mask: Texture2D) -> void:
	var img := Image.create_from_data(hw, hh, false, Image.FORMAT_RF, height.to_byte_array())
	var sm := ShaderMaterial.new()
	sm.shader = Dress.shader("terrain", map.town)
	sm.set_shader_parameter("core_at", map.core[0])
	sm.set_shader_parameter("well_at", map.fountain[0])
	var ht := ImageTexture.create_from_image(img)
	sm.set_shader_parameter("height_tex", ht)
	RenderingServer.global_shader_parameter_set("ground_tex", ht)
	sm.set_shader_parameter("mask", mask)
	sm.set_shader_parameter("noise_tex", tex("noise"))
	sm.set_shader_parameter("plan", _plan())
	ground = sm
	for k: String in ["cobble", "slab", "rock"]:
		sm.set_shader_parameter(k + "_a", tex(k + "_albedo"))
		sm.set_shader_parameter(k + "_n", tex(k + "_normal"))
		if not plain:                         # the ground does without these in a browser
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

func _plant() -> void:
	var bark := stone_mat("bark", 1.5, 0.1)
	var leaf := leaf_mat(false, 0.16)
	var leaf_shade := leaf_mat(false, 0.12, false)
	stones.append(bark)
	var plants := Dress.plants(map.town, bark, leaf, leaf_shade)
	var bins := {}
	city = City.of(self)
	var paving := Paving.new()
	paving.build(self)
	add_child(paving)
	plant_mats.append(paving.material_override)
	var firs: Array[Vector2] = []                      # at Christmas some of the cypresses are dressed firs, spread over the whole city
	if City.natale():
		var some := city.trees.filter(func(t: Array) -> bool: return t[1] == "cypress" and Rect2(4, 4, GameMap.W - 8, 90).has_point(t[0]) and Landmarks.PLACES[map.town].garden.all(func(g: Array) -> bool: return g[1].distance_to(t[0]) > 3.5))
		some.sort_custom(func(a: Array, b: Array) -> bool: return rng_free(a[0]) < rng_free(b[0]))
		for t: Array in some:
			if firs.size() < 11 and firs.all(func(q: Vector2) -> bool: return q.distance_to(t[0]) > 19.0):
				firs.append(t[0])
	for c: Array in places.clearings:                  # the kapok trunk is sculpted, its leaves are not
		if c[3] and c[3][0] == "lupuna":
			city.trees.append([c[0], "crown"])
	for t: Array in city.trees:
		var p: Vector2 = t[0]
		var k: String = t[1]
		if map.town == "naples" and p.y < -3.0 and rng.randf() < 0.5:
			k = "pine"
		var key := "%s|%d|%d" % [k, floori(p.x / CHUNK), floori(p.y / CHUNK)]
		var tree := [Transform3D(_spin(rng.randf_range(0.8, 1.15) if k != "crown" else 1.0), Vector3(p.x, height_at(p) - 0.05, p.y)), (plants[k][2] as Color).lightened(rng.randf() * 0.08).darkened(rng.randf() * 0.22)]
		if map.basket_houses.any(func(two: Array) -> bool: return two.any(func(p: Vector2) -> bool: return absf(p.x - t[0].x) < 2.3 and t[0].y > p.y - 0.5 and t[0].y < p.y + 3.5)):
			continue                                   # nothing may hide the basket; after the dice, so that the other trees stay
		if firs.has(p):
			places.put("albero", p, height_at(p) - 0.03, rng_free(p) * 360.0)
			continue
		if not bins.has(key):
			bins[key] = [k, []]
		bins[key][1].append(tree)
	for key: String in bins:
		var k: String = bins[key][0]
		var items: Array = bins[key][1]
		for shade in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = plants[k][1] if shade == 1 else plants[k][0]
			mm.instance_count = items.size()
			for j in items.size():
				mm.set_instance_transform(j, items[j][0])
				mm.set_instance_color(j, items[j][1])
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)

## A number from a place, without touching the dice.
static func rng_free(p: Vector2) -> float:
	return fposmod(p.x * 0.37 + p.y * 0.71, 1.0)

## A stone pine: bare trunk, then one wide flat cloud of needles.
static func umbrella_mesh(seed_value: int, tall: float, wide: float, bark: Material, leaf: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.18, tall * 0.72, 0.08)
	_limb(st, Vector3.ZERO, top, 0.17, 0.11)
	for i in 6:
		var a := TAU * i / 6.0 + r.randf() * 0.5
		_limb(st, top - Vector3(0, r.randf() * 0.5, 0), Vector3(cos(a) * wide * 0.62, tall * 0.90, sin(a) * wide * 0.62), 0.07, 0.03, 5)
	var mesh := st.commit()
	mesh.surface_set_material(0, bark)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 74:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * wide
		var y := tall * 0.90 + 0.62 * sqrt(maxf(0.0, 1.0 - pow(d / wide, 2.0))) * r.randf_range(0.25, 1.0)
		var out := Vector3(cos(a), 0, sin(a))
		var n := (out * d / wide * 0.8 + Vector3.UP).normalized()
		var right := n.cross(Vector3(sin(a * 3.0), 0.2, cos(a * 3.0))).normalized()
		_card(st, Vector3(out.x * d, y, out.z * d), right * 0.62, right.cross(n) * -0.62 + Vector3(0, 0.12, 0), 2, n, r.randf_range(0.72, 1.1) * lerpf(0.75, 1.05, (y - tall * 0.9) / 0.62), 0.25)
	st.commit(mesh)
	mesh.surface_set_material(1, leaf)
	return mesh

static func cypress_mesh(seed_value: int, tall: float, wide: float, bark: Material, leaf: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(st, Vector3.ZERO, Vector3(0, tall * 0.5, 0), 0.09, 0.05)
	var mesh := st.commit()
	mesh.surface_set_material(0, bark)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 84:
		var t := i / 84.0
		var a := i * 2.4
		var d := wide * sin(PI * pow(t, 0.6) * 0.96 + 0.08) * 0.75
		var out := Vector3(cos(a), 0, sin(a))
		_card(st, Vector3(out.x * d, 0.35 + t * (tall - 0.4), out.z * d), Vector3(-out.z, 0, out.x) * 0.34, Vector3(out.x * 0.10, 0.46, out.z * 0.10), 2, (out + Vector3(0, 0.35, 0)).normalized(), r.randf_range(0.7, 1.08), 0.12)
	st.commit(mesh)
	mesh.surface_set_material(1, leaf)
	return mesh

func _spin(s: float) -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))

# ---------------------------------------------------------------- air: leaves, fireflies

func _air() -> void:
	if plain:
		leaves = Drift.make("petals", 90, Vector2(0.19, 0.15))
		flies = Drift.make("fireflies", 46, Vector2(0.09, 0.09))
		add_child(leaves)
		add_child(flies)
		return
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
	pm.color_ramp = _ramp([Color(0.78, 0.10, 0.34), Color(0.92, 0.36, 0.50)])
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

## Late sun until about minute 4, dusk around 12, night from 20.
static func dusk_at(t: float) -> float:
	return smoothstep(200.0, 1200.0, t)

## On the last night of the year it is dark long before midnight.
static func late_at(t: float) -> float:
	return lerpf(0.55, 1.0, smoothstep(0.0, 420.0, t))

## d = 0 golden hour, 0.5 dusk, 1 night. The ground and houses lose more light than characters do, so fights stay readable.
func _hour(d: float) -> void:
	dusk = d
	var env := ($Env as WorldEnvironment).environment
	var low := smoothstep(0.0, 0.55, d)
	var moon := smoothstep(0.50, 1.0, d)
	sun.light_color = Color(1.0, 0.84, 0.64).lerp(Color(1.0, 0.70, 0.52), low).lerp(Color(0.66, 0.74, 0.98), moon)
	sun.light_energy = lerpf(lerpf(3.5, 2.6, low), 1.55, moon) * (1.0 - 0.62 * _gloom)
	sun.light_color = sun.light_color.lerp(Color(0.72, 0.80, 0.94), _gloom * 0.7)
	var over := Dress.light(map.town)
	sun.light_color *= over[0]
	if plain:
		in_screen_colours(sun, lerpf(0.5, 0.4, low), lerpf(2.0, 1.5, low))
	sun.rotation_degrees.x = lerpf(lerpf(-43.0, -30.0, low), -50.0, moon)
	sun.light_volumetric_fog_energy = lerpf(1.4, 0.8, moon)
	env.ambient_light_color = Color(0.40, 0.52, 0.86).lerp(Color(0.42, 0.44, 0.84), low).lerp(Color(0.42, 0.48, 0.80), moon)
	env.ambient_light_color *= over[1]
	env.ambient_light_energy = lerpf(lerpf(1.05, 1.10, low), 1.10, moon) * (1.2 if plain else 1.0)
	env.tonemap_exposure = lerpf(lerpf(1.34, 1.42, low), 1.55, moon)
	env.adjustment_saturation = lerpf(lerpf(1.16, 1.04, low), 1.06, moon) - 0.14 * _gloom
	env.glow_intensity = lerpf(0.7, 0.95, moon) * (0.5 if plain else 1.0)
	for m: ShaderMaterial in ([ground] as Array) + Landmarks.materials() + plant_mats + stones:
		if m:
			m.set_shader_parameter("dusk", d)

var _clear := {}                 # hero -> [last place seen, how much makes way for them, 0 to 1]

## Cloth, leaves and lamps make way for heroes, and the water ripples round them, but only for those the player may see (`seen`):
## washing that thins by itself would give away whoever hides behind it.
func follow(focus: Vector2, heroes: Array[Unit], seen: Callable) -> void:
	leaves.position = Vector3(focus.x - 4.0, 7.0, focus.y)
	leaves.amount_ratio = 0.35
	flies.position = Vector3(focus.x, 1.1, focus.y)
	flies.amount_ratio = 0.15 + 0.85 * smoothstep(42.0, 60.0, focus.y)
	var w := PackedVector4Array()
	for h in heroes:
		var there: bool = h.alive and seen.call(h)
		var c: Array = _clear.get_or_add(h.id, [h.pos, 0.0])
		if there:
			c[0] = h.pos
		c[1] = move_toward(c[1], 1.0 if there else 0.0, get_process_delta_time() * 5.0)
		w.append(Vector4(c[0].x, c[0].y, c[1], 0.0))
	while w.size() < 10:
		w.append(Vector4(-99, -99, 0, 0))
	for m in plant_mats:
		m.set_shader_parameter("walkers", w)
	if world:
		var d := (late_at(world.t) if City.capodanno() else dusk_at(world.t)) if hour_override < 0.0 else hour_override
		if absf(d - dusk) > 0.004 or absf(gloom - _gloom) > 0.01 or (gloom == 0.0 and _gloom > 0.0):
			_gloom = gloom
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
