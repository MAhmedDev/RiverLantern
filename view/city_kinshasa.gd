class_name CityKinshasa extends City
## Kinshasa: low painted houses round swept yards, each with its mango tree; along the Boulevard the concrete of the sixties with its screens
## against the sun; everything that can be sold on the pavement in front of it, and music.

const PAINT := [Color(0.94, 0.80, 0.52), Color(0.52, 0.74, 0.76), Color(0.90, 0.62, 0.46), Color(0.70, 0.80, 0.58), Color(0.93, 0.88, 0.76), Color(0.94, 0.72, 0.34), Color(0.62, 0.70, 0.84), Color(0.86, 0.56, 0.52)]
const CONCRETE := [Color(0.90, 0.84, 0.70), Color(0.80, 0.86, 0.82), Color(0.94, 0.78, 0.56), Color(0.86, 0.80, 0.76), Color(0.72, 0.82, 0.86)]
const IRON := [Color(0.60, 0.33, 0.22), Color(0.56, 0.38, 0.28), Color(0.64, 0.62, 0.58), Color(0.34, 0.48, 0.62), Color(0.66, 0.62, 0.56), Color(0.40, 0.54, 0.46)]
const WAX := [Color(0.92, 0.44, 0.12), Color(0.12, 0.34, 0.66), Color(0.94, 0.72, 0.18), Color(0.14, 0.52, 0.36), Color(0.80, 0.18, 0.24), Color(0.44, 0.22, 0.52)]
const GREENS := [Color(0.24, 0.42, 0.12), Color(0.32, 0.48, 0.16), Color(0.18, 0.36, 0.13), Color(0.42, 0.52, 0.18)]
const SHADE := [Color(0.90, 0.24, 0.16), Color(0.98, 0.74, 0.16), Color(0.14, 0.44, 0.66), Color(0.18, 0.54, 0.34), Color(0.94, 0.52, 0.16)]

func _init() -> void:
	super()
	park = [1.08, 0.44]
	spread = Vector3(0.055, 0.202, 0.38)
	bed = [Color(0.62, 0.45, 0.33), GREENS[0], GREENS[1], GREENS[2]]
	cloths = WAX                              # the hiding places: printed cotton, six metres to the length

func _house(r: Rect2, low: float) -> void:
	var c := r.get_center()
	var least := minf(r.size.x, r.size.y)
	var deep := scn.dist_at(c)
	var far := c.y < -9.0 or c.x < -9.0 or c.x > GameMap.W + 9.0 or c.y > GameMap.H + 9.0
	if least < 2.6 and rng.randf() < 0.45 or rng.randf() < (0.30 if far or deep > 7.0 else 0.13):
		_garden(r, low)
		return
	lots += 1
	_open(c)
	var half := r.size * 0.5 - Vector2(0.30, 0.22) - Vector2(rng.randf(), rng.randf()) * 0.12
	var avenue := absf(c.y - 55.0) < 13.0 or c.y < 7.0
	if least >= 2.8 and low > 3.0 and rng.randf() < (0.68 if avenue else 0.22):
		_flats(c, half, low)
	else:
		_home(c, half, low)

func _basket_here(c: Vector2, half: Vector2) -> bool:
	return scn != null and scn.map.basket_houses.any(func(two: Array) -> bool: return two.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(c.x, c.y + half.y)) < 1.0))

## One storey, two rooms, a veranda, an iron roof with stones on it in case of wind.
func _home(c: Vector2, half: Vector2, low: float) -> void:
	var g: float = ground.call(c)
	var up := minf(half.x, half.y) * 0.42
	var n := clampi(int((low - 0.3 - up * 0.6) / 1.2), 1, 2) if rng.randf() < 0.22 else 1
	if _basket_here(c, half):
		n = 2
	var h := 1.16 + (n - 1) * 1.1
	var porch := 0.55 if half.y > 0.95 and rng.randf() < 0.72 else 0.0
	var hb := half - Vector2(0, porch * 0.5)
	var cb := c - Vector2(0, porch * 0.5)
	var col := _pick(PAINT).darkened(rng.randf() * 0.10)
	var z := c.y + half.y
	_box(c, half + Vector2(0.05, 0.05), g - 0.8, g + 0.08, Color(0.66, 0.58, 0.48))
	_box(cb, hb - Vector2(0.02, 0.02), g + 0.08, g + 0.08 + h, col, DAUB, -1, Color.BLACK, 0.0, rng.randf())
	var tin := _pick(IRON).darkened(rng.randf() * 0.12)
	var over := half + Vector2(0.24, 0.20)
	var top := g + 0.08 + h
	if rng.randf() < 0.34:                       # a single slope, falling to the back
		var back := top + 0.04
		var front := top + 0.40
		var q := [Vector3(c.x - over.x, front, c.y + over.y), Vector3(c.x + over.x, front, c.y + over.y), Vector3(c.x + over.x, back, c.y - over.y), Vector3(c.x - over.x, back, c.y - over.y)]
		_quad(q[0], q[1], q[2], q[3], tin, TIN, rng.randf(), over.x * 2.0, over.y * 2.0)
		_quad(q[0] - Vector3(0, 0.07, 0), q[1] - Vector3(0, 0.07, 0), q[1], q[0], tin.darkened(0.4), PLAIN)
		_box(cb, hb - Vector2(0.05, 0.05), top - 0.02, top + 0.10, col.darkened(0.25))
		var za := cb.y + hb.y - 0.03
		_quad(Vector3(c.x - hb.x, top, za), Vector3(c.x + hb.x, top, za), Vector3(c.x + hb.x, front - 0.06, za), Vector3(c.x - hb.x, front - 0.06, za), col.darkened(0.12), PLAIN)
		up = 0.36
	else:
		_gable(c, over, top - 0.03, up, TIN, tin, over.x >= over.y * 0.9, col, hb if porch == 0.0 else half)
	fronts.append([Vector2(c.x, z), half.x, g, top - g])
	_detail(true)
	for i in 3:                                  # a tyre, a stone, whatever was heavy
		if rng.randf() < 0.55:
			var s := Vector2((rng.randf() - 0.5) * half.x * 1.5, rng.randf_range(0.15, 0.75) * half.y)
			var y := top + up * (1.0 - s.y / over.y) + 0.02 if over.x >= over.y * 0.9 and up != 0.36 else top + 0.26 + s.y * 0.06
			if rng.randf() < 0.4:
				_tyre(c + s, y, 0.17, Color(0.16, 0.15, 0.15))
			else:
				_box(c + s, Vector2(0.10, 0.08), y - 0.05, y + 0.09, Color(0.52, 0.46, 0.40), PLAIN, -1, Color.BLACK, rng.randf())
	if porch > 0.0:
		var post := _pick([Color(0.20, 0.44, 0.58), Color(0.90, 0.86, 0.76), Color(0.70, 0.30, 0.20)])
		for k in 3:
			var x := c.x + (k - 1) * (half.x - 0.08)
			_bar(Vector3(x, g + 0.08, z - 0.05), Vector3(x, top, z - 0.05), 0.040, post)
		var side := 1.0 if rng.randf() < 0.5 else -1.0      # half of the veranda has a wall of pierced blocks
		_box(Vector2(c.x + side * half.x * 0.5, z - 0.05), Vector2(half.x * 0.46, 0.035), g + 0.08, g + 0.42, col.lightened(0.25))
		if rng.randf() < 0.6:
			_seat(Vector2(c.x - side * half.x * 0.55, z - 0.28), g + 0.08, _pick(SHADE), 0.0)
	if rng.randf() < 0.30:                       # the dish: football comes from it
		var p := Vector2(c.x + half.x * 0.7, c.y - half.y * 0.3)
		_dish(Vector3(p.x, top + up * 0.45, p.y))
	if n > 1:
		_box(Vector2(c.x, cb.y + hb.y + 0.03), Vector2(half.x, 0.03), g + 1.16, g + 1.22, col.lightened(0.25))
	if rng.randf() < 0.35 and half.x > 1.0:      # yellow cans in a row, waiting for the tap
		var x := c.x - half.x * 0.8
		for k in 2 + rng.randi() % 3:
			_can(Vector2(x + k * 0.24, z + 0.16), g)
	_detail(false)

## Two or three storeys of the optimistic years. Flat roof, water tank, washing, somebody's chickens.
func _flats(c: Vector2, half: Vector2, low: float) -> void:
	var g: float = ground.call(c)
	var n := clampi(int((low - 0.5) / 1.3), 2, 3)
	var h := n * 1.3
	var col := _pick(CONCRETE).darkened(rng.randf() * 0.08)
	var edge := _pick([Color(0.86, 0.80, 0.68), Color(0.92, 0.88, 0.78), Color(0.84, 0.56, 0.30), Color(0.32, 0.54, 0.60)])
	var z := c.y + half.y
	var y := g + 0.06 + h
	_box(c, half + Vector2(0.05, 0.05), g - 0.8, g + 0.06, Color(0.62, 0.55, 0.46))
	_box(c, half, g + 0.06, y, col, BLOCK, TERRACE, Color(0.60, 0.52, 0.44), 0.0, rng.randf())
	for f in range(1, n + 1):                    # brims of concrete that keep the sun off the storey below
		var y1 := g + 0.06 + f * 1.3
		var out := 0.20 if f < n else 0.13
		_box(c + Vector2(0, out * 0.5 + 0.01), Vector2(half.x + 0.10, half.y + out * 0.5 - 0.02), y1 - 0.09, y1 - 0.01, edge)
	for s: Array in [[Vector2(0, half.y - 0.05), Vector2(half.x, 0.05)], [Vector2(0, -half.y + 0.05), Vector2(half.x, 0.05)], [Vector2(half.x - 0.05, 0), Vector2(0.05, half.y - 0.1)], [Vector2(-half.x + 0.05, 0), Vector2(0.05, half.y - 0.1)]]:
		_box(c + s[0], s[1], y, y + 0.26, col.lightened(0.10), PLAIN, PLAIN, edge)
	fronts.append([Vector2(c.x, z), half.x, g, y - g])
	_detail(true)
	if rng.randf() < 0.75:                       # an awning over the shop
		var a := _pick(SHADE)
		var w := half.x * rng.randf_range(0.55, 0.92)
		var bits := maxi(4, int(w * 2.0 / 0.26))
		for i in bits:
			var x0 := c.x - w + w * 2.0 * i / bits
			var x1 := c.x - w + w * 2.0 * (i + 1) / bits
			var t: Color = a if i % 2 == 0 else Color(0.95, 0.91, 0.82)
			_quad(Vector3(x0, g + 0.84, z + 0.62), Vector3(x1, g + 0.84, z + 0.62), Vector3(x1, g + 1.12, z + 0.02), Vector3(x0, g + 1.12, z + 0.02), t, PLAIN)
			_quad(Vector3(x0, g + 0.74, z + 0.62), Vector3(x1, g + 0.74, z + 0.62), Vector3(x1, g + 0.84, z + 0.62), Vector3(x0, g + 0.84, z + 0.62), t.darkened(0.1), PLAIN)
		lamps.append([Vector2(c.x, z + 0.6), 3.0, 0.7])
	var t := c + Vector2(half.x * (0.5 if rng.randf() < 0.5 else -0.5), -half.y * 0.35)      # the tank
	var tank := _pick([Color(0.14, 0.15, 0.17), Color(0.20, 0.42, 0.62), Color(0.86, 0.80, 0.68)])
	for s: Vector2 in [Vector2(-0.22, -0.22), Vector2(0.22, -0.22), Vector2(-0.22, 0.22), Vector2(0.22, 0.22)]:
		_bar(Vector3(t.x + s.x, y, t.y + s.y), Vector3(t.x + s.x, y + 0.36, t.y + s.y), 0.03, Color(0.44, 0.38, 0.32))
	_turned(t, y + 0.36, [[0.0, 0.30], [0.12, 0.32], [0.24, 0.30], [0.36, 0.32], [0.46, 0.29], [0.54, 0.14], [0.58, 0.0]], 12, tank)
	if half.x > 1.3:
		var o := c - Vector2((t.x - c.x) * 0.9, 0)
		if rng.randf() < 0.55:                   # washing on the roof
			_line(o + Vector2(-half.x * 0.42, half.y * 0.25), o + Vector2(half.x * 0.42, half.y * 0.25), y, 0.80, CLOTH)
		elif rng.randf() < 0.6:                  # a sheet of iron to sit under
			for s: Vector2 in [Vector2(-0.55, -0.40), Vector2(0.55, -0.40), Vector2(-0.55, 0.40), Vector2(0.55, 0.40)]:
				_bar(Vector3(o.x + s.x, y, o.y + s.y), Vector3(o.x + s.x, y + 0.72 - s.y * 0.2, o.y + s.y), 0.025, Color(0.42, 0.34, 0.26))
			_quad(Vector3(o.x - 0.7, y + 0.63, o.y + 0.54), Vector3(o.x + 0.7, y + 0.63, o.y + 0.54), Vector3(o.x + 0.7, y + 0.83, o.y - 0.54), Vector3(o.x - 0.7, y + 0.83, o.y - 0.54), _pick(IRON), TIN, rng.randf(), 1.4, 1.1)
			_seat(o + Vector2(0.1, 0.2), y, _pick(SHADE), 0.3)
		if rng.randf() < 0.6:
			_dish(Vector3(c.x - half.x * 0.7, y + 0.24, c.y - half.y * 0.7))
		for i in 2:
			if rng.randf() < 0.5:
				_pot(c + Vector2((i - 0.5) * half.x * 1.5, half.y - 0.24), y, 0.13)
	_detail(false)

## A yard without a house: a mango to sit under, cassava in rows, bananas by the wall.
func _garden(r: Rect2, low: float) -> void:
	var c := r.get_center()
	_open(c)
	_fence(r)
	var small_plot := minf(r.size.x, r.size.y) < 2.4
	_detail(true)
	if r.size.x > 2.4 and rng.randf() < 0.55:        # cassava
		for ix in int((r.size.x - 0.6) / 0.55):
			for iy in int((r.size.y * 0.5) / 0.62):
				var p := r.position + Vector2(0.5 + ix * 0.55 + (iy % 2) * 0.2, r.size.y - 0.45 - iy * 0.62)
				var g: float = ground.call(p)
				if g > -0.05:
					_bar(Vector3(p.x, g, p.y), Vector3(p.x + 0.03, g + 0.34, p.y), 0.016, Color(0.48, 0.34, 0.24))
					_bush(p, g + 0.42, rng.randf_range(0.17, 0.24), 0.55, _pick(GREENS))
	else:
		for i in int(r.size.x * r.size.y * 0.20):
			var p := r.position + Vector2(rng.randf_range(0.4, r.size.x - 0.4), rng.randf_range(0.4, r.size.y - 0.4))
			var g: float = ground.call(p)
			if g > -0.05:
				_bush(p, g + 0.18, rng.randf_range(0.22, 0.42), 0.8, _pick(GREENS).darkened(rng.randf() * 0.2))
	_detail(false)
	for i in maxi(1, int(r.size.x * r.size.y / 10.0)):
		var p := r.position + Vector2(rng.randf_range(0.7, r.size.x - 0.7), rng.randf_range(0.6, r.size.y * 0.55))
		if ground.call(p) < 0.0:
			continue
		var t := rng.randf()
		trees.append([p, "banana" if low < 3.4 or small_plot else ("flame" if t < 0.24 and low > 3.8 else ("palm" if t < 0.40 and low > 5.4 else ("banana" if t < 0.55 else "mango")))])

func _furnish(p: Vector2, g: float, kept: bool, tall: bool, t: float, d: float) -> float:
	var up := _cap_at(p)
	if kept and tall and t < 0.26:
		trees.append([p, "flame" if t < 0.05 and up > 3.8 else ("palm" if t < 0.08 and up > 5.4 else ("mango" if t < 0.17 and up > 4.0 else "banana"))])
		return 0.35
	if kept and t < 0.38:
		_bush(p, g + 0.20, rng.randf_range(0.24, 0.40), 0.85, _pick(GREENS))
		return 0.3
	if t < 0.055:                                # old tyres, painted, with something growing in them
		_tyre(p, g + 0.07, 0.27, _pick(SHADE))
		_tyre(p, g + 0.20, 0.25, _pick(SHADE))
		_bush(p, g + 0.42, 0.24, 0.8, _pick([GREENS[1], Color(0.86, 0.24, 0.34), Color(0.94, 0.60, 0.16)]))
		return 0.4
	if t < 0.085:
		_stall(p, g)
		return 0.9
	if t < 0.120:
		_kiosk(p, g)
		return 0.9
	if t < 0.140:
		_crates(p, g)
		return 0.7
	if t < 0.155:
		_bananas(p, g)
		return 0.5
	if t < 0.164:
		_music(p, g)
		return 0.9
	if t < 0.185:
		for k in 5:
			_can(p + Vector2((k % 3 - 1) * 0.23, (k / 3) * 0.20), g)
		return 0.5
	if t < 0.202:
		_table(p, g, Color(0.12, 0.40, 0.20) if p.x < 80.0 else Color(0.76, 0.10, 0.06))
		tables.append(p)
		return 1.1
	if t < 0.225 and d < 1.6:
		corners.append(p)
		return 0.4
	return 0.0

func _tyre(p: Vector2, y: float, r: float, col: Color) -> void:
	_turned(p, y, [[-0.07, r * 0.74], [-0.055, r * 0.94], [0.0, r], [0.055, r * 0.94], [0.07, r * 0.74], [0.0, r * 0.58]], 14, col.darkened(0.1))

func _can(p: Vector2, g: float) -> void:
	var col := Color(0.94, 0.72, 0.12).darkened(rng.randf() * 0.15)
	var yaw := (rng.randf() - 0.5) * 0.5
	_box(p, Vector2(0.085, 0.065), g, g + 0.26, col, PLAIN, -1, Color.BLACK, yaw)
	_box(p, Vector2(0.050, 0.018), g + 0.30, g + 0.325, col, PLAIN, -1, Color.BLACK, yaw)
	_box(p - Vector2(0.045, 0), Vector2(0.012, 0.018), g + 0.26, g + 0.31, col.darkened(0.1), PLAIN, -1, Color.BLACK, yaw)
	_turned(p + Vector2(0.050, 0), g + 0.26, [[0.0, 0.024], [0.05, 0.024], [0.05, 0.0]], 6, Color(0.76, 0.20, 0.14))

## A plastic chair, the most travelled piece of furniture in the world.
func _seat(p: Vector2, g: float, col: Color, yaw: float) -> void:
	var u := Vector2.from_angle(yaw)
	var w := Vector2(-u.y, u.x)
	_box(p, Vector2(0.17, 0.16), g + 0.25, g + 0.28, col, PLAIN, -1, Color.BLACK, yaw)
	_box(p - w * 0.16, Vector2(0.17, 0.018), g + 0.28, g + 0.58, col.lightened(0.06), PLAIN, -1, Color.BLACK, yaw)
	for s: float in [-1.0, 1.0]:
		_box(p + u * s * 0.17, Vector2(0.018, 0.15), g + 0.38, g + 0.41, col, PLAIN, -1, Color.BLACK, yaw)
		for k: float in [-1.0, 1.0]:
			_bar(Vector3((p + u * s * 0.15 + w * k * 0.14).x, g + 0.26, (p + u * s * 0.15 + w * k * 0.14).y), Vector3((p + u * s * 0.18 + w * k * 0.17).x, g, (p + u * s * 0.18 + w * k * 0.17).y), 0.016, col.darkened(0.1))

func _dish(at: Vector3) -> void:
	_bar(at, at + Vector3(0, 0.34, 0), 0.018, Color(0.46, 0.44, 0.42))
	var o := at + Vector3(0, 0.40, 0)
	var aim := Vector3(0.45, 0.62, 0.64).normalized()
	var u := aim.cross(Vector3.UP).normalized()
	var w := aim.cross(u)
	var last := []
	for i in 13:
		var a := TAU * i / 12.0
		var rim := o + (u * cos(a) + w * sin(a)) * 0.27 + aim * 0.10
		if last:
			_quad(o, last[0], rim, o, Color(0.86, 0.84, 0.78), PLAIN)
			_quad(o, rim, last[0], o, Color(0.60, 0.58, 0.54), PLAIN)
		last = [rim]
	_bar(o, o + aim * 0.30, 0.010, Color(0.40, 0.38, 0.36))

func _parasol(p: Vector2, g: float, r: float, tall: float, a: Color, b: Color) -> void:
	_bar(Vector3(p.x, g, p.y), Vector3(p.x + 0.04, g + tall, p.y - 0.03), 0.024, Color(0.80, 0.74, 0.64))
	overhead = true
	for k in 8:
		var t0 := TAU * k / 8.0
		var t1 := TAU * (k + 1) / 8.0
		var rim := func(t: float, q: float, y: float) -> Vector3: return Vector3(p.x + 0.04 + cos(t) * q, g + tall + y, p.y - 0.03 + sin(t) * q)
		var col: Color = a if k % 2 == 0 else b
		_quad(rim.call(t1, r, -0.26), rim.call(t0, r, -0.26), rim.call(t0, r * 0.5, -0.06), rim.call(t1, r * 0.5, -0.06), col, PLAIN)
		_quad(rim.call(t1, r * 0.5, -0.06), rim.call(t0, r * 0.5, -0.06), rim.call(t0, 0.02, 0.03), rim.call(t1, 0.02, 0.03), col, PLAIN)
		_quad(rim.call(t1, r, -0.36), rim.call(t0, r, -0.36), rim.call(t0, r, -0.26), rim.call(t1, r, -0.26), col.darkened(0.14), PLAIN)
	overhead = false

## A parasol, a table, a stool: telephone minutes, one egg, two aspirins, a haircut by appointment.
func _kiosk(p: Vector2, g: float) -> void:
	var a := _pick(SHADE)
	_parasol(p + Vector2(0, -0.22), g, 0.82, 1.50, a, _pick([Color(0.95, 0.91, 0.82), a.lightened(0.12)]))
	_box(p + Vector2(0, 0.10), Vector2(0.42, 0.24), g + 0.40, g + 0.45, Color(0.56, 0.38, 0.24))
	_quad(Vector3(p.x - 0.43, g + 0.12, p.y + 0.35), Vector3(p.x + 0.43, g + 0.12, p.y + 0.35), Vector3(p.x + 0.43, g + 0.46, p.y + 0.35), Vector3(p.x - 0.43, g + 0.46, p.y + 0.35), _pick(WAX), CLOTH, rng.randf(), 0.86, 0.34)
	for s: Vector2 in [Vector2(-0.38, -0.08), Vector2(0.38, -0.08), Vector2(-0.38, 0.28), Vector2(0.38, 0.28)]:
		_bar(Vector3(p.x + s.x, g, p.y + s.y), Vector3(p.x + s.x, g + 0.40, p.y + s.y), 0.018, Color(0.42, 0.28, 0.18))
	var what := rng.randf()
	for k in 3:
		var q := p + Vector2((k - 1) * 0.27, 0.10)
		if what < 0.40:                          # pyramids of fruit, the same size and price since forever
			var col: Color = [Color(0.94, 0.56, 0.14), Color(0.82, 0.22, 0.14), Color(0.52, 0.62, 0.16)][k]
			for i in 5:
				var o := Vector2((i % 2) * 0.10 - 0.05, (i / 2) * 0.10 - 0.05) if i < 4 else Vector2.ZERO
				_turned(q + o, g + (0.50 if i < 4 else 0.58), [[-0.05, 0.02], [0.0, 0.055], [0.05, 0.0]], 6, col)
		elif what < 0.72:                        # bread of cassava in leaves, tied with string
			for i in 3:
				_bar(Vector3(q.x - 0.03 + i * 0.03, g + 0.48 + (i % 2) * 0.05, q.y - 0.16), Vector3(q.x - 0.03 + i * 0.03, g + 0.48 + (i % 2) * 0.05, q.y + 0.16), 0.034, Color(0.34, 0.44, 0.16).lightened(i * 0.05))
		else:                                    # bottles
			for i in 3:
				_turned(q + Vector2(i * 0.075 - 0.075, 0), g + 0.45, [[0.0, 0.028], [0.12, 0.028], [0.16, 0.012], [0.21, 0.012], [0.21, 0.0]], 6, [Color(0.86, 0.46, 0.12), Color(0.30, 0.52, 0.20), Color(0.70, 0.16, 0.14)][(i + k) % 3])
	_seat(p + Vector2(0.05, -0.46), g, _pick(SHADE), 0.0)

## Loudspeakers as tall as a person, which is how one knows it is only a small party.
func _music(p: Vector2, g: float) -> void:
	var box := Color(0.20, 0.17, 0.16)
	for s: float in [-1.0, 1.0]:
		var q := p + Vector2(s * 0.34, 0)
		var trim := _pick(SHADE)
		for k in 2:
			var y := g + 0.05 + k * 0.52
			_box(q, Vector2(0.24, 0.19), y, y + 0.50, box.lightened(0.04 * k), PLAIN, PLAIN, trim)
			var hub := Vector3(q.x, y + 0.24, q.y + 0.195)
			var last := []
			for i in 11:
				var a := TAU * i / 10.0
				var o := Vector3(cos(a), sin(a), 0)
				if last:
					_quad(hub + last[0] * 0.17 + Vector3(0, 0, 0.012), hub + o * 0.17 + Vector3(0, 0, 0.012), hub + o * 0.135 + Vector3(0, 0, 0.014), hub + last[0] * 0.135 + Vector3(0, 0, 0.014), trim, PLAIN)
					_quad(hub + last[0] * 0.13, hub + o * 0.13, hub, hub, Color(0.42, 0.36, 0.32), PLAIN)
				last = [o]
	_box(p, Vector2(0.13, 0.12), g + 0.02, g + 0.36, Color(0.70, 0.20, 0.14))
	_box(p, Vector2(0.11, 0.09), g + 0.36, g + 0.44, Color(0.80, 0.78, 0.70))
	lamps.append([p + Vector2(0, 0.5), 2.2, 0.5])

## No bay here: the city simply goes on.
func _lido() -> void:
	pass
