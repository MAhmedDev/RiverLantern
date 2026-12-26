class_name Plants
## Trees whose leaves are cut out of flat pieces instead of a picture: palms and bananas. They wear the same leaf material as the others; every
## corner points at one plain spot of its picture.
const PLAIN_SPOT := Vector2(395.0 / 1536.0, 405.0 / 512.0)

static func _leaf(st: SurfaceTool, p: Array, n: Vector3, shade: Array, sway: Array, id: float) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv2(Vector2(id, 0))
		st.set_uv(PLAIN_SPOT)
		st.set_color(Color(shade[i], shade[i], shade[i], sway[i]))
		st.set_normal(n)
		st.add_vertex(p[i])

## A leaning trunk with rings, a head of long leaves that arch and hang, and a bunch of fruit.
static func palm(seed_value: int, tall: float, wide: float, bark: Material, leaf: Material, shade := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := Vector3(0, -0.2, 0)
	for i in range(1, 8):
		var t := i / 7.0
		var next := Vector3(0.42 * t * t, tall * t, 0.16 * sin(t * 2.0))
		Scenery._limb(st, last, next, lerpf(0.15, 0.085, t) + 0.018, lerpf(0.15, 0.085, t), 7)
		last = next
	for i in 7:
		var a := i * 2.4
		Scenery._limb(st, last + Vector3(cos(a) * 0.10, -0.12, sin(a) * 0.10), last + Vector3(cos(a) * 0.20, -0.36, sin(a) * 0.20), 0.05, 0.06, 5)
	var mesh := st.commit()
	mesh.surface_set_material(0, bark)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := 13
	for f in many:
		var a := TAU * f / many + r.randf_range(-0.16, 0.16)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var lift := r.randf_range(0.28, 0.85) if f % 2 else r.randf_range(-0.05, 0.35)
		var long := wide * r.randf_range(0.88, 1.12)
		var at := func(t: float) -> Vector3: return last + out * long * t * (1.0 - 0.10 * t) + Vector3.UP * long * (lift * t - (0.62 + lift * 0.75) * t * t)
		var steps := 6 if shade else 13
		var tone := r.randf_range(0.78, 1.10)
		for s: float in [-1.0, 1.0]:
			for i in steps:
				var t0 := 0.10 + 0.90 * i / steps
				var t1 := t0 + (0.98 if shade else 0.66) / steps
				var w := wide * 0.36 * sin(PI * pow(clampf(t0 * 0.93 + 0.05, 0.0, 1.0), 0.75)) + 0.03
				var p0: Vector3 = at.call(t0)
				var p1: Vector3 = at.call(t1)
				var tip := side * s * w + out * w * 0.75 - Vector3.UP * w * (0.42 + 0.25 * t0)
				var n := (Vector3.UP + side * s * 0.45 + out * t0 * 0.5).normalized()
				_leaf(st, [p0, p1, p1.lerp(p0, 0.35) + tip, p0 + tip * 0.90], n, [tone * 0.36, tone * 0.36, tone * 0.66, tone * 0.60], [0.35 * t0, 0.35 * t0, 0.55 * t0 + 0.1, 0.55 * t0 + 0.1], fposmod(f * 0.618 + i * 0.11, 1.0))
	st.commit(mesh)
	mesh.surface_set_material(1, leaf)
	return mesh

## A clump of three: broad leaves, split by the wind, and the purple flower hanging out of the oldest.
static func banana(seed_value: int, tall: float, bark: Material, leaf: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var foot := Vector3(cos(k * 2.1) * 0.24, -0.1, sin(k * 2.1) * 0.24)
		var h := tall * [0.62, 0.48, 0.34][k] as float
		var top := foot * 1.5 + Vector3(0, h + 0.1, 0)
		Scenery._limb(wood, foot, top, 0.095, 0.055, 7)
		var many := 7 if k == 0 else 5
		for f in many:
			var a := TAU * f / many + k * 0.9 + r.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var long := tall * r.randf_range(0.48, 0.62) * (1.0 - k * 0.12)
			var lift := r.randf_range(0.55, 1.15)
			var at := func(t: float) -> Vector3: return top + out * long * t + Vector3.UP * long * (lift * t - (lift + 0.35) * t * t)
			var tone := r.randf_range(0.80, 1.08)
			var steps := 6
			for s: float in [-1.0, 1.0]:
				for i in steps:
					var t0 := 0.08 + 0.92 * i / steps
					var t1 := t0 + 0.90 / steps * (0.94 if (i + f) % 3 else 0.72)      # a tear here and there
					var w0 := long * 0.23 * pow(sin(PI * clampf(t0 * 0.90 + 0.08, 0.0, 1.0)), 0.6)
					var w1 := long * 0.23 * pow(sin(PI * clampf(t1 * 0.90 + 0.08, 0.0, 0.999)), 0.6)
					var p0: Vector3 = at.call(t0)
					var p1: Vector3 = at.call(t1)
					var n := (Vector3.UP + side * s * 0.4 + out * t0 * 0.4).normalized()
					_leaf(st, [p0, p1, p1 + side * s * w1 - Vector3.UP * w1 * 0.30, p0 + side * s * w0 - Vector3.UP * w0 * 0.30], n, [tone * 0.74, tone * 0.74, tone * 0.50, tone * 0.50], [0.3 * t0, 0.3 * t1, 0.5 * t1 + 0.05, 0.5 * t0 + 0.05], fposmod(f * 0.618 + k * 0.3 + i * 0.13, 1.0))
	var mesh := wood.commit()
	mesh.surface_set_material(0, bark)
	st.commit(mesh)
	mesh.surface_set_material(1, leaf)
	return mesh

## The head of a kapok tree, for the sculpted trunk: flat storeys of leaves on boughs that reach far out, one above the other.
static func crown(seed_value: int, wide: float, bark: Material, leaf: Material, shade := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a := k * 2.4
		var storey := k / 8.0
		var out := wide * lerpf(0.82, 0.12, storey * storey)
		var foot := Vector3(0, lerpf(4.5, 6.0, storey), 0)
		var top := foot + Vector3(cos(a) * out, 1.0 + 0.3 * storey, sin(a) * out)
		Scenery._limb(wood, foot, foot.lerp(top, 0.55) + Vector3(0, 0.25, 0), 0.17, 0.10, 6)
		Scenery._limb(wood, foot.lerp(top, 0.55) + Vector3(0, 0.25, 0), top, 0.10, 0.04, 5)
		var big := wide * lerpf(0.40, 0.46, storey)
		for i in (7 if shade else 46):
			var d := Vector3(r.randfn(), absf(r.randfn()) * 0.55 - 0.12, r.randfn()).normalized()
			var p := top + d * Vector3(big, big * 0.50, big) * r.randf_range(0.45, 1.0)
			var s := big * r.randf_range(0.36, 0.50) * (1.6 if shade else 1.0)
			var right := d.cross(Vector3.UP + Vector3(r.randf() * 0.4, 0, 0)).normalized().rotated(d, r.randf_range(-0.8, 0.8))
			var n := (d * 0.6 + Vector3.UP * 0.6 + Vector3(cos(a), 0, sin(a)) * 0.3).normalized()
			Scenery._card(st, p, right * s, d.cross(right).normalized() * s, 0, n, clampf(0.60 + 0.30 * d.y + 0.22 * storey + r.randf_range(-0.10, 0.10), 0.4, 1.1), 0.45)
	var mesh := wood.commit()
	mesh = st.commit(mesh)
	mesh.surface_set_material(0, bark)
	mesh.surface_set_material(1, leaf)
	return mesh
