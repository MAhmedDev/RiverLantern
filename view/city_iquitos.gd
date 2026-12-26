class_name CityIquitos extends City
## Iquitos: a town at the end of the river road, reached by boat or not at all. Board houses on stilts under iron and thatch, the tiled houses
## rubber once paid for along the Malecon, gardens that are winning, and a quarter that floats.

const PAINT := [Color(0.24, 0.62, 0.62), Color(0.90, 0.56, 0.50), Color(0.94, 0.76, 0.34), Color(0.40, 0.66, 0.44), Color(0.36, 0.52, 0.74), Color(0.92, 0.86, 0.70), Color(0.70, 0.38, 0.30), Color(0.62, 0.50, 0.36), Color(0.56, 0.44, 0.32)]
const IRON := [Color(0.62, 0.64, 0.62), Color(0.62, 0.64, 0.62), Color(0.66, 0.30, 0.20), Color(0.34, 0.52, 0.44), Color(0.54, 0.42, 0.34), Color(0.40, 0.52, 0.62)]
const STRAW := [Color(0.74, 0.60, 0.36), Color(0.66, 0.54, 0.34), Color(0.58, 0.48, 0.32)]
const GLAZE := [Color(0.20, 0.36, 0.66), Color(0.18, 0.50, 0.44), Color(0.84, 0.58, 0.18), Color(0.66, 0.26, 0.20)]
const WOOD := Color(0.42, 0.29, 0.18)
const HAMMOCK := [Color(0.88, 0.26, 0.20), Color(0.20, 0.52, 0.62), Color(0.96, 0.70, 0.20), Color(0.42, 0.62, 0.30), Color(0.72, 0.30, 0.52)]
const GREENS := [Color(0.20, 0.42, 0.12), Color(0.28, 0.50, 0.16), Color(0.15, 0.36, 0.14), Color(0.36, 0.52, 0.18)]

func _init() -> void:
	super()
	cloths = HAMMOCK                          # the hiding places: hammocks for sale, hung up in rows

func _house(r: Rect2, low: float) -> void:
	var c := r.get_center()
	var least := minf(r.size.x, r.size.y)
	var deep := scn.dist_at(c)
	if c.y < -9.0 or c.x < -9.0 or c.x > GameMap.W + 9.0 or least < 3.0 and rng.randf() < 0.45 or deep > 6.0 and rng.randf() < 0.5 or rng.randf() < 0.14:
		_thicket(r, low)
		return
	lots += 1
	_open(c)
	var half := r.size * 0.5 - Vector2(0.30, 0.22) - Vector2(rng.randf(), rng.randf()) * 0.14
	if c.y < 28.0 and least >= 3.0 and low > 2.9 and rng.randf() < 0.62:
		_mansion(c, half, low)
	else:
		_stilts(c, half, low)

func _stilts(c: Vector2, half: Vector2, low: float, water := false) -> void:
	var g: float = ground.call(c) if not water else River.WATER_Y
	var f := g + (0.46 if not water else 0.30)
	var up := minf(half.x, half.y) * 0.62
	var n := clampi(int((low - 0.45 - up * 0.6) / 1.2), 1, 2) if not water else 1
	if scn.map.basket_houses.any(func(two: Array) -> bool: return two.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(c.x, c.y + half.y)) < 1.0)):
		n = 2                                    # a basket needs somewhere to come down from
	var h := n * 1.2 - 0.12
	var porch := 0.62 if half.y > 0.95 else 0.0
	var cb := c - Vector2(0, porch * 0.5)
	var hb := half - Vector2(0, porch * 0.5)
	var col := _pick(PAINT).lerp(Color(0.60, 0.50, 0.38), rng.randf() * 0.35).darkened(rng.randf() * 0.12)
	var straw := rng.randf() < (0.36 if not water else 0.7)
	var wood := WOOD.lightened(rng.randf() * 0.12)
	var z := c.y + half.y
	if water:                                    # it rides on tree trunks lashed together
		for k in 5:
			var x := c.x + (k - 2) * half.x * 0.46
			_bar(Vector3(x, g + 0.06, c.y - half.y - 0.35), Vector3(x, g + 0.06, z + 0.45), 0.15, wood.darkened(0.35))
	else:
		for sx in 3:
			for sy: float in [-1.0, 1.0]:
				var p := c + Vector2((sx - 1) * (half.x - 0.10), sy * (half.y - 0.08))
				_bar(Vector3(p.x, g - 0.4, p.y), Vector3(p.x, f, p.y), 0.055, wood.darkened(0.3))
	_box(c, half + Vector2(0.06, 0.06), f - 0.09, f, wood)
	_box(cb, hb - Vector2(0.02, 0.02), f, f + h, col, PLANK, -1, Color.BLACK, 0.0, rng.randf())
	var over := half + Vector2(0.30, 0.26)
	var wide := over.x >= over.y * 0.9
	_gable(c, over, f + h - 0.04, up, THATCH if straw else TIN, _pick(STRAW if straw else IRON).darkened(rng.randf() * 0.12), wide, col, hb if porch == 0.0 else half)
	fronts.append([Vector2(c.x, z), half.x, g, f + h - g])
	_detail(true)
	if porch > 0.0:
		for k in 3:
			var x := c.x + (k - 1) * (half.x - 0.08)
			_bar(Vector3(x, f, z - 0.05), Vector3(x, f + h, z - 0.05), 0.032, wood)
		var gap := 1.0 if rng.randf() < 0.5 else -1.0          # which half of the rail is open, for the steps
		_bar(Vector3(c.x, f + 0.40, z - 0.05), Vector3(c.x - gap * half.x, f + 0.40, z - 0.05), 0.022, wood)
		for k in 5:
			var x := c.x - gap * half.x * (k + 0.5) / 5.0
			_bar(Vector3(x, f, z - 0.05), Vector3(x, f + 0.40, z - 0.05), 0.014, wood)
		if half.x > 1.2 and rng.randf() < 0.55:
			_hammock(Vector3(c.x - gap * (half.x - 0.1), f + 0.66, z - 0.26), Vector3(c.x, f + 0.66, z - 0.26), _pick(HAMMOCK))
		var sx := c.x + gap * half.x * 0.5
		if not water:
			for k in 3:
				_box(Vector2(sx, z + 0.12 + k * 0.17), Vector2(0.26, 0.09), f - 0.16 * (k + 1) - 0.03, f - 0.16 * (k + 1) + 0.02, wood.lightened(0.10))
			for s: float in [-0.26, 0.26]:
				_bar(Vector3(sx + s, f - 0.04, z + 0.02), Vector3(sx + s, g, z + 0.60), 0.022, wood.darkened(0.2))
		if rng.randf() < 0.5:
			_pot(Vector2(c.x + gap * half.x * 0.86, z - 0.18), f, 0.13)
	if rng.randf() < 0.35 and half.x > 1.0:                  # the rain is collected
		var p := c + Vector2((half.x + 0.12) * (1.0 if rng.randf() < 0.5 else -1.0), half.y * 0.2)
		_turned(p, g, [[0.0, 0.17], [0.52, 0.17], [0.53, 0.14], [0.53, 0.0]], 10, _pick([Color(0.16, 0.36, 0.62), Color(0.66, 0.24, 0.14), Color(0.20, 0.42, 0.30)]))
	if n > 1:
		_box(Vector2(c.x, cb.y + hb.y + 0.03), Vector2(half.x, 0.03), f + 1.16, f + 1.22, col.lightened(0.25))
	_detail(false)

## Two slopes and their gables. half: the walls under them.
func _gable(c: Vector2, e: Vector2, y: float, up: float, kind: int, col: Color, wide: bool, wall: Color, half: Vector2) -> void:
	var p := func(x: float, z: float, h: float) -> Vector3: return Vector3(c.x + x, y + h, c.y + z)
	var rnd := rng.randf()
	var thick := 0.13 if kind == THATCH else 0.03
	if wide:
		var w := Vector2(e.y, up).length()
		for s: float in [1.0, -1.0]:
			_quad(p.call(-e.x * s, e.y * s, 0.0), p.call(e.x * s, e.y * s, 0.0), p.call(e.x * s, 0.0, up), p.call(-e.x * s, 0.0, up), col, kind, rnd, e.x * 2.0, w)
			_quad(p.call(s * half.x, half.y * s, 0.0), p.call(s * half.x, -half.y * s, 0.0), p.call(s * half.x, 0.0, up * 0.92), p.call(s * half.x, 0.0, up * 0.92), wall, PLAIN)
		_quad(p.call(-e.x, e.y, -thick), p.call(e.x, e.y, -thick), p.call(e.x, e.y, 0.0), p.call(-e.x, e.y, 0.0), col.darkened(0.35), kind, rnd, e.x * 2.0, thick)
		for s: float in [1.0, -1.0]:
			for t: float in [1.0, -1.0]:
				_quad(p.call(e.x * s, e.y * s * t, -thick), p.call(e.x * s, 0.0, up - thick), p.call(e.x * s, 0.0, up), p.call(e.x * s, e.y * s * t, 0.0), col.darkened(0.30), kind, rnd, w, thick)
		_cap(p.call(-e.x, 0.0, up), p.call(e.x, 0.0, up), kind, col)
	else:
		var w := Vector2(e.x, up).length()
		for s: float in [1.0, -1.0]:
			_quad(p.call(e.x * s, e.y * s, 0.0), p.call(e.x * s, -e.y * s, 0.0), p.call(0.0, -e.y * s, up), p.call(0.0, e.y * s, up), col, kind, rnd, e.y * 2.0, w)
			_quad(p.call(e.x * s, e.y, -thick), p.call(0.0, e.y, up - thick), p.call(0.0, e.y, up), p.call(e.x * s, e.y, 0.0), col.darkened(0.30), kind, rnd, w, thick)
		_quad(p.call(-half.x, half.y, 0.0), p.call(half.x, half.y, 0.0), p.call(0.0, half.y, up * 0.92), p.call(0.0, half.y, up * 0.92), wall, PLAIN)
		_cap(p.call(0.0, -e.y, up), p.call(0.0, e.y, up), kind, col)

func _cap(a: Vector3, b: Vector3, kind: int, col: Color) -> void:
	if kind == TIN:
		_bar(a, b, 0.05, col.darkened(0.18), PLAIN)
		return
	var many := maxi(3, int(a.distance_to(b) / 0.42))
	for i in many:                                # bundles of palm leaf folded over the ridge
		var p := a.lerp(b, (i + 0.5) / many) + Vector3(0, 0.018 * (i % 2), 0)
		var along := (b - a).normalized() * 0.23
		var side := along.cross(Vector3.UP).normalized() * 0.26
		var tone := col.lightened(0.10 if i % 2 else 0.02)
		for s: float in [1.0, -1.0]:
			_quad(p - along * s + side * s - Vector3(0, 0.15, 0), p + along * s + side * s - Vector3(0, 0.15, 0), p + along * s + Vector3(0, 0.055, 0), p - along * s + Vector3(0, 0.055, 0), tone, THATCH, 0.3, 0.46, 0.3)

func _hammock(a: Vector3, b: Vector3, col: Color) -> void:
	var last0 := a
	var last1 := a
	for i in range(1, 9):
		var t := i / 8.0
		var mid := a.lerp(b, t) - Vector3(0, 0.34 * 4.0 * t * (1.0 - t), 0)
		var w := 0.17 * sin(PI * t)
		var p0 := mid + Vector3(0, 0.05 * sin(PI * t), w)
		var p1 := mid + Vector3(0, 0.05 * sin(PI * t), -w)
		_quad(last0, p0, p1, last1, col if i % 3 else Color(0.95, 0.92, 0.84), PLAIN)
		last0 = p0
		last1 = p1

func _mansion(c: Vector2, half: Vector2, low: float) -> void:
	var g: float = ground.call(c)
	var n := clampi(int((low - 0.6) / 1.3), 2, 3)
	var h := n * 1.3 + 0.10
	var col := _pick(GLAZE)
	var stone := Color(0.90, 0.84, 0.70)
	_box(c, half + Vector2(0.05, 0.05), g - 1.0, g + 0.10, stone.darkened(0.35))
	_box(c, half, g + 0.10, g + h, col, AZULEJO, PLAIN, stone.darkened(0.2), 0.0, rng.randf())
	_box(c, half + Vector2(0.13, 0.13), g + h - 0.16, g + h - 0.04, stone)
	var e := half + Vector2(0.02, 0.02)
	var up := minf(half.x, half.y) * 0.42                 # a hipped roof of iron behind the parapet
	var tin := _pick(IRON).darkened(0.05)
	var y := g + h + 0.02
	var k := maxf(0.0, e.x - e.y)
	var m := maxf(0.0, e.y - e.x)
	var a := Vector3(c.x - k, y + up, c.y - m)
	var b := Vector3(c.x + k, y + up, c.y + m)
	var q := [Vector3(c.x - e.x, y, c.y + e.y), Vector3(c.x + e.x, y, c.y + e.y), Vector3(c.x + e.x, y, c.y - e.y), Vector3(c.x - e.x, y, c.y - e.y)]
	var low_a := Vector3(c.x - k, y + up, c.y + m)
	var low_b := Vector3(c.x + k, y + up, c.y + m)
	var top_a := Vector3(c.x - k, y + up, c.y - m)
	var top_b := Vector3(c.x + k, y + up, c.y - m)
	var rnd := rng.randf()
	_quad(q[0], q[1], low_b, low_a, tin, TIN, rnd, e.x * 2.0, Vector2(e.y - m, up).length())
	_quad(q[1], q[2], top_b, low_b, tin, TIN, rnd + 0.1, e.y * 2.0, Vector2(e.x - k, up).length())
	_quad(q[2], q[3], top_a, top_b, tin, TIN, rnd + 0.2, e.x * 2.0, Vector2(e.y - m, up).length())
	_quad(q[3], q[0], low_a, top_a, tin, TIN, rnd + 0.3, e.y * 2.0, Vector2(e.x - k, up).length())
	_bar(a, b, 0.05, tin.darkened(0.2))
	fronts.append([Vector2(c.x, c.y + half.y), half.x, g, h])
	_detail(true)
	var z := c.y + half.y
	var many := maxi(3, int(half.x * 2.0 / 0.30))           # a balustrade along the front, with an urn at each end
	for i in many:
		var x := c.x - half.x + 0.12 + (half.x * 2.0 - 0.24) * i / (many - 1)
		_box(Vector2(x, z + 0.04), Vector2(0.035, 0.035), g + h - 0.04, g + h + 0.24, stone)
	_box(Vector2(c.x, z + 0.04), Vector2(half.x + 0.03, 0.06), g + h + 0.24, g + h + 0.31, stone)
	for s: float in [-1.0, 1.0]:
		_turned(Vector2(c.x + s * half.x, z + 0.04), g + h + 0.30, [[0.0, 0.06], [0.06, 0.04], [0.16, 0.13], [0.26, 0.10], [0.36, 0.0]], 8, stone)
	for f in range(1, n):                                    # one long balcony with cast-iron rails
		var y1 := g + 0.10 + f * 1.3
		_box(Vector2(c.x, z + 0.17), Vector2(half.x * 0.86, 0.19), y1 - 0.08, y1, stone.darkened(0.05))
		_quad(Vector3(c.x - half.x * 0.86, y1, z + 0.35), Vector3(c.x + half.x * 0.86, y1, z + 0.35), Vector3(c.x + half.x * 0.86, y1 + 0.42, z + 0.35), Vector3(c.x - half.x * 0.86, y1 + 0.42, z + 0.35), Color(0.14, 0.20, 0.18), RAIL, 0.0, half.x * 1.72, 0.42)
		_bar(Vector3(c.x - half.x * 0.86, y1 + 0.42, z + 0.35), Vector3(c.x + half.x * 0.86, y1 + 0.42, z + 0.35), 0.018, Color(0.14, 0.20, 0.18), STEEL)
		for i in 3:
			if rng.randf() < 0.55:
				_bush(Vector2(c.x + (i - 1) * half.x * 0.6, z + 0.24), y1 + 0.20, 0.17, 0.85, _pick([GREENS[1], Color(0.86, 0.26, 0.40), Color(0.96, 0.60, 0.16)]))
	for s: float in [-1.0, 1.0]:                             # lanterns by the arcade
		var p := Vector3(c.x + s * half.x * 0.86, g + 1.08, z + 0.10)
		_box(Vector2(p.x, p.z), Vector2(0.06, 0.06), p.y - 0.12, p.y + 0.08, Color(1.0, 0.72, 0.36), GLOW)
		lamps.append([Vector2(p.x, p.z + 0.5), 3.4, 0.8])
		halos.append([p, Color(1.0, 0.55, 0.22), 1.0, 0.8])
	_detail(false)

## Where nobody has built: palms, bananas, and whatever grew overnight.
func _thicket(r: Rect2, low: float) -> void:
	var c := r.get_center()
	_open(c)
	var area := r.size.x * r.size.y
	var far := c.y < -9.0 or c.x < -9.0 or c.x > GameMap.W + 9.0
	_detail(not far)
	for i in int(area * (0.34 if far else 0.42)):
		var p := r.position + Vector2(rng.randf_range(0.4, r.size.x - 0.4), rng.randf_range(0.4, r.size.y - 0.4))
		var g: float = ground.call(p)
		if g > -0.05:
			var big := rng.randf_range(0.30, 0.62) * (1.5 if far else 1.0)
			_bush(p, g + big * 0.55, big, 0.8, _pick(GREENS).darkened(rng.randf() * 0.2))
	_detail(false)
	var many := maxi(1, int(area / (7.0 if far else 6.0)))
	for i in many:
		var p := r.position + Vector2(rng.randf_range(0.7, r.size.x - 0.7), rng.randf_range(0.7, r.size.y - 0.7))
		if ground.call(p) < 0.0:
			continue
		var t := rng.randf()
		var kind := "banana" if t < 0.45 or low < 3.2 else ("palm" if t < 0.80 and low > 5.4 else "mango")
		if far:
			kind = "palm" if t < 0.42 else "mango"
		trees.append([p, kind])

func _furnish(p: Vector2, g: float, kept: bool, tall: bool, t: float, d: float) -> float:
	if kept and tall and t < 0.34:
		trees.append([p, "palm" if t < 0.16 and _cap_at(p) > 5.4 else ("banana" if t < 0.28 or _cap_at(p) < 3.2 else "mango")])
		return 0.35
	if kept and t < 0.46:
		if rng.randf() < 0.5:
			trees.append([p, "banana"])
		else:
			_bush(p, g + 0.22, rng.randf_range(0.26, 0.42), 0.85, _pick(GREENS))
		return 0.3
	if t < 0.05:
		_pot(p, g, rng.randf_range(0.16, 0.24))
		return 0.3
	if t < 0.09:
		_stall(p, g)
		return 0.9
	if t < 0.12:
		_crates(p, g)
		return 0.7
	if t < 0.135:
		_bananas(p, g)
		return 0.5
	if t < 0.150:
		_table(p, g, Color(0.10, 0.40, 0.16) if p.x < 80.0 else Color(0.76, 0.10, 0.06))
		tables.append(p)
		return 1.1
	if t < 0.175:
		_canoe(p, g)
		return 1.2
	if t < 0.195 and d < 1.6:
		corners.append(p)
		return 0.4
	return 0.0

## How high something may be here without hiding the street behind it.
func _cap_at(p: Vector2) -> float:
	return cap[floori(p.y + M) * gw + floori(p.x + M)]

## Green bananas by the stem, leaning on each other, as they come off the boat.
func _bananas(p: Vector2, g: float) -> void:
	for k in 4:
		var a := k * 1.57 + p.x
		var foot := p + Vector2.from_angle(a) * 0.20
		var col: Color = [Color(0.42, 0.56, 0.14), Color(0.56, 0.62, 0.16), Color(0.86, 0.70, 0.14)][k % 3]
		_bar(Vector3(foot.x, g, foot.y), Vector3(p.x, g + 0.62, p.y), 0.022, Color(0.40, 0.44, 0.18))
		for row in 5:
			var q := Vector3(foot.x, g + 0.08, foot.y).lerp(Vector3(p.x, g + 0.62, p.y), row / 5.0)
			_turned(Vector2(q.x, q.z), q.y, [[0.0, 0.05], [0.05, 0.125 - row * 0.012], [0.10, 0.045]], 7, col.darkened(0.06 * (row % 2)))

## A dugout pulled up to dry.
func _canoe(p: Vector2, g: float) -> void:
	var yaw := (rng.randf() - 0.5) * 0.9
	var u := Vector2.from_angle(yaw)
	var w := Vector2(-u.y, u.x)
	var col: Color = _pick([Color(0.44, 0.28, 0.16), Color(0.20, 0.46, 0.50), Color(0.70, 0.28, 0.18)])
	var last: Array = []
	for i in 9:
		var x := (i / 4.0 - 1.0)
		var wide := 0.19 * (1.0 - pow(absf(x), 2.6)) + 0.01
		var top := g + 0.22 + 0.10 * x * x
		var o := p + u * x * 0.95
		var now := [Vector3((o + w * wide).x, top, (o + w * wide).y), Vector3((o + w * wide * 0.45).x, g + 0.03, (o + w * wide * 0.45).y), Vector3((o - w * wide * 0.45).x, g + 0.03, (o - w * wide * 0.45).y), Vector3((o - w * wide).x, top, (o - w * wide).y)]
		if last:
			for k in 3:
				_quad(last[k + 1], now[k + 1], now[k], last[k], col.darkened(0.0 if k != 1 else 0.45), PLAIN)
				_quad(last[k], now[k], now[k + 1], last[k + 1], col.darkened(0.35), PLAIN)
		last = now
	for x: float in [-0.35, 0.35]:
		_bar(Vector3((p + u * x + w * 0.17).x, g + 0.22, (p + u * x + w * 0.17).y), Vector3((p + u * x - w * 0.17).x, g + 0.22, (p + u * x - w * 0.17).y), 0.025, WOOD)

## The quarter that floats: houses on rafts off the Long Pier, tied to it by a plank.
func _lido() -> void:
	small = false
	var x := 2.0
	while x < GameMap.W - 2.0:
		var half := Vector2(rng.randf_range(1.2, 1.9), rng.randf_range(1.0, 1.35))
		var p := Vector2(x + half.x, rng.randf_range(98.4, 99.6))
		x += half.x * 2.0 + rng.randf_range(1.6, 3.6)
		if absf(p.x - 80.0) < 6.5:
			continue
		_open(p)
		_stilts(p, half, 9.0, true)
		_detail(true)
		var sx := p.x + half.x * 0.5
		for k in 2:
			_bar(Vector3(sx + k * 0.17, 0.10, 94.6), Vector3(sx + k * 0.17, River.WATER_Y + 0.30, p.y - half.y), 0.06, WOOD.lightened(0.12))
		_detail(false)
	for i in 34:                                              # farther out only roofs and lamps
		var p := Vector2(rng.randf_range(-20.0, GameMap.W + 20.0), rng.randf_range(103.5, 116.0))
		if absf(p.x - 80.0) < 9.0 or fronts.any(func(f: Array) -> bool: return f[0].distance_to(p) < 4.4):
			continue
		_open(p)
		_stilts(p, Vector2(rng.randf_range(1.1, 1.8), rng.randf_range(0.9, 1.3)), 9.0, true)
	small = true
