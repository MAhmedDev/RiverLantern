class_name City extends RefCounted
## Fills all ground nobody can walk on with a Naples of flats, roof terraces, domes and market stalls. Everything is made from a few
## thousand boxes, merged into one mesh per 20 x 20 patch; view/city.gdshader paints windows, tiles and washing on them.
## A building never hides the street behind it: the closer that street is to the north, the lower the building.

enum {WALL, TILES, TERRACE, PLAIN, CLOTH, GLAZED, GLOW, LEAF, RAIL, HIDE, STEEL, PLANK, TIN, THATCH, AZULEJO, BLOCK, DAUB}      # from PLANK on: only outside Naples
const FLOOR := 1.3                   # height of one storey
const SEE := 1.15                    # how tall per unit of distance to the street north of it (the camera looks down at 55 degrees)
const PLASTER := [Color(0.86, 0.56, 0.24), Color(0.80, 0.38, 0.24), Color(0.90, 0.74, 0.46), Color(0.84, 0.50, 0.42), Color(0.72, 0.30, 0.20), Color(0.93, 0.84, 0.66), Color(0.66, 0.70, 0.62), Color(0.88, 0.64, 0.36), Color(0.60, 0.68, 0.74)]
const WASH := [Color(0.95, 0.94, 0.90), Color(0.95, 0.94, 0.90), Color(0.92, 0.88, 0.80), Color(0.22, 0.46, 0.74), Color(0.86, 0.20, 0.14), Color(0.98, 0.80, 0.24), Color(0.18, 0.56, 0.44), Color(0.92, 0.52, 0.58)]
const SHUTTER := [Color(0.10, 0.30, 0.20), Color(0.26, 0.15, 0.09), Color(0.16, 0.32, 0.42), Color(0.42, 0.44, 0.42)]
const M := Scenery.MARGIN

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var a := PackedFloat32Array()      # kind, random number, width, height of the face
	var b := PackedFloat32Array()      # middle of the thing on the ground (for the fog of war), sway, unused
	var i := PackedInt32Array()

var scn: Scenery
var ground: Callable                   # height of the ground at a place
var street: Callable                   # how far a place is from the nearest street
var rng := RandomNumberGenerator.new()
var leaf_rng := RandomNumberGenerator.new()      # apart from rng, so that leaves never move a house

static var feast := -1                  # natale=1 or natale=0 on the command line; otherwise the calendar says

## From the Immaculate Conception to the Epiphany the city is dressed up. For the eye only: the rules never ask.
static func natale() -> bool:
	if feast >= 0:
		return feast == 1
	var d := Time.get_date_dict_from_system()
	return (d.month == 12 and d.day >= 8) or (d.month == 1 and d.day <= 6)

static var last_night := -1             # the same for capodanno=1 and capodanno=0; more than 1 is the second at which it strikes midnight

## New Year's Eve and the night after, with fireworks (Botti) and an early dusk.
static func capodanno() -> bool:
	if last_night >= 0:
		return last_night > 0
	var d := Time.get_date_dict_from_system()
	return (d.month == 12 and d.day == 31) or (d.month == 1 and d.day == 1)

func _init() -> void:
	leaf_rng.seed = 7

var bufs := {}
var buf: Buf
var home := Vector2.ZERO
var small := false                     # small things are kept apart: they vanish far away, and cast no shadow on the lowest setting
var free := PackedByteArray()
var cap := PackedFloat32Array()
var gw := GameMap.W + M * 2
var gh := GameMap.H + M * 2
var lots := 0
var lamps: Array = []                  # [place, reach, strength]: light on the ground and walls once it is dark
var halos: Array = []                  # [where, colour, size, strength]: what glows at night
var lido: Array[Vector2] = []           # parasols on the seafront
var festoons: Array[Vector2] = []
var tables: Array[Vector2] = []        # cafe tables, for people to sit at
var corners: Array[Vector2] = []       # empty bits of pavement by a street, for people to stand on
var fronts: Array = []                 # [middle of the foot of a house front, half its width, ground there, height of the roof]
var trees: Array = []                  # [place, kind]: planted by Scenery

static var _kept := {}                  # the finished cities, dressed for Christmas or not: they are the same in every match
static var _early := -1                 # the task that builds one while the title is on the screen
var town := "naples"
var bed: Array[Color] = [Color(0.74, 0.62, 0.42), Color(0.20, 0.36, 0.14), Color(0.30, 0.42, 0.20), Color(0.16, 0.30, 0.15)]      # a garden behind the pavement: its wall, and three greens
var spread := Vector3(0.0, 0.0, 0.0)     # other cities, see _furnish: the dice from x to y are large things, below z they are plants on empty ground
var park: Array[float] = [0.72, 0.26]    # half the length and width of what stands at the kerb
var cloths: Array = WASH                # what hangs in the hiding places

static func _name(town_: String) -> String:
	return "%s|%s" % [town_, natale()]

## The city for a match. Only the first one has to be built, and that one is usually ready already.
static func of(s: Scenery) -> City:
	settle()
	var key := _name(s.map.town)
	if not _kept.has(key):
		var c := Dress.city(s.map.town)
		c._lay(s)
		_kept[key] = c
	var mine: City = _kept[key]
	mine._put(s)
	return mine

## Starts on the ground and the city on another core. Touches nothing but numbers there: meshes and textures are made in _put().
static func begin_early(town_ := "naples") -> void:
	settle()
	if not _kept.has(_name(town_)):
		_early = WorkerThreadPool.add_task(func() -> void:
			var s := Scenery.new()
			s.map = GameMap.new(town_)
			s.places = Landmarks.new()
			s.places.plan(s.map)
			s._sculpt()
			var c := Dress.city(town_)
			c._lay(s)
			_kept[_name(town_)] = c
			s.places.free()
			s.free())

static var _next := ""                  # which one after that

## The same for a city picked meanwhile, without ever waiting for the one before. Call tend() now and then until it returns true.
static func plan(town_: String) -> void:
	_next = town_

static func tend() -> bool:
	if _early >= 0 and WorkerThreadPool.is_task_completed(_early):
		settle()
	if _early < 0 and _next != "":
		var t := _next
		_next = ""
		begin_early(t)
	return _early < 0

static func ready_for(town_: String) -> bool:
	return tend() and _kept.has(_name(town_))

## Waits for that. Call it before using anything the task writes, and before leaving the game.
static func settle() -> void:
	if _early >= 0:
		WorkerThreadPool.wait_for_task_completion(_early)
		_early = -1

var parked: Array[Array] = []           # scooters at the kerb: [place, turn, which paint]
var games: Array[Array] = []            # two places with nothing between them, for children and a ball
var busy: Array[Vector3] = []           # where something stands on the pavement: x, y, radius
var bare: Array[Vector2] = []           # and where nothing does
var yards: Array[Vector2] = []          # empty ground behind the pavement, where nobody walks
var taken: Dictionary = {}              # cells of it that a stall, a table or a game has
var _light: Image
var _lamps_tex: Texture2D
var _meshes: Array[Array] = []          # [mesh, whether it holds small things]

func _lay(s: Scenery) -> void:
	scn = s
	town = s.map.town
	ground = s.height_at
	street = s.dist_at
	rng.seed = 21
	_survey()
	for size: Vector2i in [Vector2i(6, 5), Vector2i(5, 5), Vector2i(6, 4), Vector2i(5, 4), Vector2i(4, 5), Vector2i(4, 4), Vector2i(5, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(3, 3), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(2, 2)]:
		_fit(size)
	small = true
	_lido()
	_street()
	_festoons()
	small = false
	_washing_lines()
	_pitches()                     # these two last: they only take what is left
	_park()
	_gardens()
	_light = _lamplight()
	scn = null
	ground = Callable()
	street = Callable()

func _put(s: Scenery) -> void:
	if _lamps_tex == null:
		_lamps_tex = ImageTexture.create_from_image(_light)
	s.plant_mats.append(finish(s, _lamps_tex, s.quality))
	s.plant_mats.append(glows(s))
	for v in parked:
		var m := Creatures.spawn(TownWords.say(town, "parked")[v[2]], true)
		m.position = Vector3(v[0].x, s.height_at(v[0]), v[0].y)
		m.rotation = Vector3(0.13, v[1], 0)            # leaning on its stand
		m.visibility_range_end = 58.0          # as far as a player can zoom out
		s.add_child(m)
	if s.ground:
		s.ground.set_shader_parameter("lamp_tex", _lamps_tex)

# ---------------------------------------------------------------- where

func _survey() -> void:
	free.resize(gw * gh)
	cap.resize(gw * gh)
	for x in gw:
		var since := 99.0                # distance to the last street passed, going south
		for y in gh:
			var p := Vector2(x - M + 0.5, y - M + 0.5)
			var i := y * gw + x
			var walk := p.x > 0 and p.y > 0 and p.x < GameMap.W and p.y < GameMap.H and scn.map.on_street(p)
			since = 0.0 if walk else since + 1.0
			cap[i] = 0.35 + (since - 1.0) * SEE
			free[i] = 1 if not walk and scn.dist_at(p) > 1.35 and _allowed(p) else 0

func _allowed(p: Vector2) -> bool:
	if p.y > 93.6 or p.y < -28.0 or p.x < -26.0 or p.x > GameMap.W + 26.0:
		return false
	if town == "naples" and absf(p.x - 80.0) < 7.5 and (p.y < 9.0 or p.y > 90.0):
		return false
	var e := minf(p.x, GameMap.W - p.x)       # the pizzerias' own walls and gates
	if e < 3.4 and e > -9.0 and absf(p.y - scn.map.core[0].y) < 21.0:
		return false
	for c: Array in scn.places.clearings:
		if p.distance_to(c[0]) < float(c[1]) + 0.55:
			return false
	return ground.call(p) > -0.05

func _fit(size: Vector2i) -> void:
	var order := []
	for y in range(0, gh - size.y):
		for x in range(0, gw - size.x):
			if free[y * gw + x] == 1:
				order.append(y * gw + x)
	for k in range(order.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var t: int = order[k]
		order[k] = order[j]
		order[j] = t
	for i: int in order:
		var low := INF
		var ok := true
		for y in size.y:
			for x in size.x:
				var j := i + y * gw + x
				if free[j] == 0:
					ok = false
					break
				low = minf(low, cap[j])
			if not ok:
				break
		if not ok or low < FLOOR + 0.5:
			continue
		for y in size.y:
			for x in size.x:
				free[i + y * gw + x] = 0
		@warning_ignore("integer_division")
		var at := Vector2(i % gw - M, i / gw - M)
		_house(Rect2(at, size), low)

# ---------------------------------------------------------------- pieces

func _detail(on: bool) -> void:
	small = on
	_open(home)

func _open(p: Vector2) -> void:
	home = p
	var key := Vector3i(floori(p.x / Scenery.CHUNK), floori(p.y / Scenery.CHUNK), int(small))
	if not bufs.has(key):
		bufs[key] = Buf.new()
	buf = bufs[key]

## Set while something is built that hangs over the street: it thins out where it would cover a hero (city.gdshader).
const OVERHEAD := 100
var overhead := false
func _quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, kind: int, rnd := 0.0, w := 1.0, h := 1.0, sway := 0.0) -> void:
	if overhead:
		kind += OVERHEAD
	var k := buf.v.size()
	var nrm := (p1 - p0).cross(p3 - p0).normalized()
	buf.v.append_array(PackedVector3Array([p0, p1, p2, p3]))
	buf.n.append_array(PackedVector3Array([nrm, nrm, nrm, nrm]))
	buf.c.append_array(PackedColorArray([col, col, col, col]))
	buf.uv.append_array(PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]))
	buf.a.append_array(PackedFloat32Array([kind, rnd, w, h, kind, rnd, w, h, kind, rnd, w, h, kind, rnd, w, h]))
	buf.b.append_array(PackedFloat32Array([home.x, home.y, sway, 0.0, home.x, home.y, sway, 0.0, home.x, home.y, 0.0, 0.0, home.x, home.y, 0.0, 0.0]))
	buf.i.append_array(PackedInt32Array([k, k + 2, k + 1, k, k + 3, k + 2]))

## An upright box from y0 to y1, turned by `yaw`. The top may be another kind than the sides.
func _box(c: Vector2, half: Vector2, y0: float, y1: float, col: Color, side := PLAIN, top := -1, topcol := Color.BLACK, yaw := 0.0, rnd := 0.0) -> void:
	var u := Vector2.from_angle(yaw)
	var w := Vector2(-u.y, u.x)
	var q := [c - u * half.x + w * half.y, c + u * half.x + w * half.y, c + u * half.x - w * half.y, c - u * half.x - w * half.y]
	for k in 4:
		var a: Vector2 = q[k]
		var b: Vector2 = q[(k + 1) % 4]
		if k == 2 and y1 - y0 > 2.0 and side == WALL:
			continue                             # nobody ever sees the north side of a house
		_quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), col, side, fposmod(rnd + k * 0.21, 1.0), a.distance_to(b), y1 - y0)
	_quad(Vector3(q[0].x, y1, q[0].y), Vector3(q[1].x, y1, q[1].y), Vector3(q[2].x, y1, q[2].y), Vector3(q[3].x, y1, q[3].y), topcol if top >= 0 else col, top if top >= 0 else side, rnd, half.x * 2.0, half.y * 2.0)

## Something round: rows of [height, radius].
func _turned(c: Vector2, y: float, rows: Array, seg: int, col: Color, kind := PLAIN, rnd := 0.0, squash := 1.0) -> void:
	var round_ := PackedVector2Array()
	for s in seg + 1:
		round_.append(Vector2.from_angle(TAU * s / seg))
	for r in rows.size() - 1:
		var y0: float = y + rows[r][0]
		var y1: float = y + rows[r + 1][0]
		var r0: float = rows[r][1]
		var r1: float = rows[r + 1][1]
		var slope := clampf((r0 - r1) / maxf(0.02, absf(y1 - y0)), -4.0, 4.0)
		for s in seg:
			var a := round_[s]
			var b := round_[s + 1]
			var k := buf.v.size()
			_quad(Vector3(c.x + b.x * r0, y0, c.y + b.y * r0 * squash), Vector3(c.x + a.x * r0, y0, c.y + a.y * r0 * squash), Vector3(c.x + a.x * r1, y1, c.y + a.y * r1 * squash), Vector3(c.x + b.x * r1, y1, c.y + b.y * r1 * squash), col, kind, rnd, 1.0, 1.0)
			var na := Vector3(a.x, slope, a.y).normalized()                  # smooth all the way round
			var nb := Vector3(b.x, slope, b.y).normalized()
			buf.n[k] = nb
			buf.n[k + 1] = na
			buf.n[k + 2] = na
			buf.n[k + 3] = nb
			buf.uv[k] = Vector2(s + 1, r)
			buf.uv[k + 1] = Vector2(s, r)
			buf.uv[k + 2] = Vector2(s, r + 1)
			buf.uv[k + 3] = Vector2(s + 1, r + 1)

func _bar(a: Vector3, b: Vector3, t: float, col: Color, kind := PLAIN) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * t
	var u := s.cross(d).normalized() * t
	for q: Array in [[s, u], [u, -s], [-s, -u], [-u, s]]:
		_quad(a + q[0] + q[1], b + q[0] + q[1], b + q[0] - q[1], a + q[0] - q[1], col, kind)

func _pick(a: Array) -> Color:
	return a[rng.randi() % a.size()]

# ---------------------------------------------------------------- houses

func _house(r: Rect2, low: float) -> void:
	lots += 1
	var c := r.get_center()
	_open(c)
	var half := r.size * 0.5 - Vector2(0.06, 0.06) - Vector2(rng.randf(), rng.randf()) * 0.12
	var y0: float = ground.call(c) - 1.2
	var g: float = y0 + 1.2
	var most := clampi(int((low - 0.45) / FLOOR), 1, 6 if c.y < -2.0 else 5)
	var n := most if most < 3 else rng.randi_range(maxi(2, most - 2), most)
	var h := n * FLOOR + 0.25
	var col := _pick(PLASTER).lerp(Color(0.80, 0.66, 0.48), rng.randf() * 0.25).darkened(rng.randf() * 0.12)
	var rnd := rng.randf()
	var big := minf(r.size.x, r.size.y) >= 4.0
	_detail(true)
	var little := buf
	var little_from := little.v.size()
	_detail(false)
	var large := buf
	var large_from := large.v.size()
	# foundation, then the walls the windows are painted on
	_box(c, half + Vector2(0.03, 0.03), y0, g + 0.10, Color(0.30, 0.28, 0.28))
	var tiled := rng.randf() < 0.42 or not big and rng.randf() < 0.4
	_box(c, half, g + 0.10, g + h, col, WALL, TERRACE, Color(0.62, 0.42, 0.32) if rng.randf() < 0.6 else Color(0.60, 0.58, 0.55), 0.0, rnd)
	_box(c, half + Vector2(0.09, 0.09), g + h - 0.14, g + h - 0.04, col.lightened(0.35))      # lower than the roof: at the same height the two flicker
	if big and n >= 3 and rng.randf() < 0.13:
		_dome(c, minf(half.x, half.y) * 0.80, g + h, col)
	elif tiled and g + h + 0.8 < g + low + 0.8:
		_pitched(c, half, g + h)
	else:
		_detail(true)
		_terrace(c, half, g + h, col, low + g - (g + h))
		_detail(false)
	_detail(true)
	_front(c, half, g, n, h, rnd, col)
	_detail(false)
	# Roofs and fronts of houses that touch must not lie in one plane, or they flicker there: the later one moves up or back a little.
	# It is moved when it is finished, because every roll of the dice counts: one more or fewer and the rest of the city looks different.
	var off := Vector3.ZERO
	for t in 6:
		var clear := true
		for f: Array in fronts:
			if absf(f[0].x - c.x) < f[1] + half.x + 0.3 and absf(f[0].y - c.y - half.y) < 6.5:
				if absf(f[2] + f[3] - g - h - off.y) < 0.012:
					off.y += 0.024
					clear = false
				if absf(f[0].y - c.y - half.y - off.z) < 0.012:
					off.z -= 0.024
					clear = false
		if clear:
			break
	if off != Vector3.ZERO:
		for k in range(large_from, large.v.size()):
			large.v[k] += off
		for k in range(little_from, little.v.size()):
			little.v[k] += off
	fronts.append([Vector2(c.x, c.y + half.y + off.z), half.x, g, h + off.y])

## Pantiles on two slopes, ridge along the longer side.
func _pitched(c: Vector2, half: Vector2, y: float) -> void:
	var e := half + Vector2(0.20, 0.20)
	var up := 0.42 * minf(e.x, e.y)
	var col := Color(0.70, 0.34, 0.20).lerp(Color(0.62, 0.42, 0.28), rng.randf())
	var p := func(x: float, z: float, k: float) -> Vector3: return Vector3(c.x + x, y + k, c.y + z)
	if e.x >= e.y:
		var w := e.y * 1.08
		_quad(p.call(-e.x, e.y, 0.0), p.call(e.x, e.y, 0.0), p.call(e.x, 0.0, up), p.call(-e.x, 0.0, up), col, TILES, rng.randf(), e.x * 2, w)
		_quad(p.call(e.x, -e.y, 0.0), p.call(-e.x, -e.y, 0.0), p.call(-e.x, 0.0, up), p.call(e.x, 0.0, up), col, TILES, rng.randf(), e.x * 2, w)
		for s: float in [-1.0, 1.0]:
			_quad(p.call(s * half.x, half.y * s, 0.0), p.call(s * half.x, -half.y * s, 0.0), p.call(s * half.x, 0.0, up), p.call(s * half.x, 0.0, up), Color(0.78, 0.62, 0.44), PLAIN)
		_ridge(p.call(-e.x, 0.0, up), p.call(e.x, 0.0, up), col)
	else:
		var w := e.x * 1.08
		_quad(p.call(e.x, e.y, 0.0), p.call(e.x, -e.y, 0.0), p.call(0.0, -e.y, up), p.call(0.0, e.y, up), col, TILES, rng.randf(), e.y * 2, w)
		_quad(p.call(-e.x, -e.y, 0.0), p.call(-e.x, e.y, 0.0), p.call(0.0, e.y, up), p.call(0.0, -e.y, up), col, TILES, rng.randf(), e.y * 2, w)
		_quad(p.call(-half.x, half.y, 0.0), p.call(half.x, half.y, 0.0), p.call(0.0, half.y, up), p.call(0.0, half.y, up), Color(0.78, 0.62, 0.44), PLAIN)
		_ridge(p.call(0.0, -e.y, up), p.call(0.0, e.y, up), col)
	var q := c + Vector2(rng.randf_range(-0.5, 0.5) * half.x, rng.randf_range(-0.5, 0.5) * half.y)
	var brick := Color(0.60, 0.33, 0.22)
	_box(q, Vector2(0.14, 0.20), y, y + up + 0.27, Color(0.80, 0.66, 0.50))          # plastered, with a brick crown and two clay pots
	_box(q, Vector2(0.175, 0.235), y + up + 0.24, y + up + 0.30, brick)
	_box(q, Vector2(0.20, 0.26), y + up + 0.30, y + up + 0.36, brick.lightened(0.14))
	for s: float in [-0.12, 0.12]:
		var pot := q + Vector2(0, s)
		_turned(pot, y + up + 0.36, [[0.0, 0.072], [0.17, 0.056], [0.18, 0.074], [0.21, 0.074], [0.21, 0.045]], 7, Color(0.76, 0.38, 0.22).darkened(0.12 if s > 0.0 else 0.0))
		_turned(pot, y + up + 0.555, [[0.0, 0.05], [0.001, 0.0]], 7, Color(0.10, 0.07, 0.06))
	_detail(true)
	_on_the_tiles(c, e, y, up, q)
	_detail(false)

## Rounded tiles over the ridge, each lapping the next, bedded in pale mortar.
func _ridge(a: Vector3, b: Vector3, col: Color) -> void:
	var many := maxi(2, int(a.distance_to(b) / 0.36))
	var along := (b - a) / many
	var side := along.cross(Vector3.UP).normalized()
	for i in many:
		var from := a + along * i
		var to := a + along * (i + 1.12)
		var tone := col.lightened(0.03 + 0.05 * sin(i * 2.7 + a.x))
		var was0 := Vector3.ZERO
		var was1 := Vector3.ZERO
		for k in 5:                                    # half a barrel, a little wider at one end
			var g := PI * k / 4.0
			var out := side * cos(g) + Vector3.UP * sin(g) * 0.85
			var p0 := from + out * 0.105 - Vector3(0, 0.02, 0)
			var p1 := to + out * 0.125 - Vector3(0, 0.02, 0)
			if k:
				_quad(was0, was1, p1, p0, tone, PLAIN)
			was0 = p0
			was1 = p1

## What ends up on a tiled roof: an aerial, a skylight, a dish, and here and there somebody asleep in the sun. Chosen by the place, not by the dice.
func _on_the_tiles(c: Vector2, e: Vector2, y: float, up: float, chimney: Vector2) -> void:
	var wide := e.x >= e.y
	var luck := fposmod(sin(c.x * 12.9898 + c.y * 78.233) * 43758.5453, 1.0)
	var at := func(along: float, across: float, h: float) -> Vector3:          # across: 0 on the ridge, 1 at the gutter
		var o := Vector2(along * e.x, across * e.y) if wide else Vector2(across * e.x, along * e.y)
		return Vector3(c.x + o.x, y + up * (1.0 - absf(across)) + h, c.y + o.y)
	var steel := Color(0.62, 0.62, 0.62)
	var spot: Vector3 = at.call(0.72 if luck < 0.5 else -0.72, 0.0, 0.05)
	if luck < 0.62 and Vector2(spot.x, spot.z).distance_to(chimney) > 0.5:
		_bar(spot, spot + Vector3(0, 0.95, 0), 0.014, steel, STEEL)
		for k in 5:
			var w := 0.26 - k * 0.035
			_bar(spot + Vector3(-w, 0.62 + k * 0.075, 0), spot + Vector3(w, 0.62 + k * 0.075, 0), 0.009, steel, STEEL)
	if wide and luck > 0.30:                            # a skylight on the slope that faces the viewer
		var x := 0.38 if chimney.x < c.x else -0.38
		var n := Vector3(0, e.y, up).normalized() * 0.03
		for rim in 2:
			var s := 0.0 if rim == 0 else 0.03
			var wx := (0.24 - s) / e.x
			var lift := n * (1.0 + rim * 0.35)
			_quad(at.call(x - wx, 0.62 - s, 0.0) + lift, at.call(x + wx, 0.62 - s, 0.0) + lift, at.call(x + wx, 0.34 + s, 0.0) + lift, at.call(x - wx, 0.34 + s, 0.0) + lift, Color(0.52, 0.54, 0.54) if rim == 0 else Color(0.16, 0.26, 0.36), PLAIN if rim == 0 else STEEL)
	if fposmod(luck * 7.0, 1.0) < 0.14:                 # a cat, curled up on the ridge
		var fur: Color = [Color(0.76, 0.33, 0.07), Color(0.16, 0.14, 0.15), Color(0.88, 0.84, 0.76), Color(0.50, 0.48, 0.46)][int(luck * 40.0) % 4]
		var bed: Vector3 = at.call(-0.30 if luck < 0.5 else 0.30, 0.0, 0.07)
		if Vector2(bed.x, bed.z).distance_to(chimney) > 0.55:
			var b := Vector2(bed.x, bed.z)
			_turned(b, bed.y, [[0.0, 0.15], [0.07, 0.185], [0.15, 0.13], [0.18, 0.0]], 9, fur, PLAIN, 0.0, 0.72)
			var head := b + Vector2(0.15, 0.06)
			_turned(head, bed.y + 0.07, [[0.0, 0.05], [0.05, 0.085], [0.11, 0.06], [0.13, 0.0]], 8, fur.lightened(0.06))
			for s: float in [-0.045, 0.045]:
				_turned(head + Vector2(s, 0), bed.y + 0.17, [[0.0, 0.030], [0.055, 0.0]], 4, fur.darkened(0.15))
			for k in 5:                                # the tail lies round it
				var g0 := 2.6 - k * 0.42
				var g1 := g0 - 0.42
				_bar(bed + Vector3(cos(g0) * 0.21, 0.04, sin(g0) * 0.16), bed + Vector3(cos(g1) * 0.21, 0.04, sin(g1) * 0.16), 0.028 - k * 0.003, fur.darkened(0.10))

func _dome(c: Vector2, r: float, y: float, col: Color) -> void:
	var two := [Color(0.94, 0.74, 0.18), Color(0.12, 0.44, 0.34), Color(0.16, 0.36, 0.62)]
	_turned(c, y, [[0.0, r], [0.75, r]], 12, col.lightened(0.2), WALL, rng.randf())
	_turned(c, y + 0.75, [[0.0, r * 1.10], [0.10, r * 1.10], [0.12, r]], 12, Color(0.90, 0.84, 0.72))
	var rows := []
	for i in 7:
		var a := i / 6.0 * PI * 0.46
		rows.append([sin(a) * r * 1.02, cos(a) * r])
	_turned(c, y + 0.86, rows, 16, _pick(two), GLAZED, rng.randf())
	var top := y + 0.86 + r * 1.0
	_turned(c, top, [[0.0, r * 0.22], [0.36, r * 0.20], [0.40, r * 0.27], [0.62, 0.02]], 8, Color(0.92, 0.88, 0.78))
	_bar(Vector3(c.x, top + 0.6, c.y), Vector3(c.x, top + 1.05, c.y), 0.022, Color(0.90, 0.70, 0.30), STEEL)

## The life up there: a parapet, the stair hut, tanks and aerials, pots, washing, sometimes a pergola.
func _terrace(c: Vector2, half: Vector2, y: float, col: Color, spare: float) -> void:
	var rim := col.lightened(0.18)
	for s: float in [-1.0, 1.0]:
		_box(c + Vector2(0, s * (half.y - 0.06)), Vector2(half.x, 0.06), y, y + 0.26, rim)
		_box(c + Vector2(s * (half.x - 0.06), 0), Vector2(0.06, half.y), y, y + 0.26, rim)
	var area := half.x * half.y * 4.0
	var taken: Array[Vector2] = []
	var place := func(m: float) -> Vector2:
		for t in 12:
			var p := c + Vector2(rng.randf_range(-1, 1) * (half.x - m), rng.randf_range(-1, 1) * (half.y - m))
			if taken.all(func(o: Vector2) -> bool: return o.distance_to(p) > 0.95):
				taken.append(p)
				return p
		return Vector2.INF
	if area > 8.0 and spare > 0.2 and rng.randf() < 0.7:
		var p := c + Vector2((half.x - 0.65) * (1.0 if rng.randf() < 0.5 else -1.0), -half.y + 0.62)
		taken.append(p)
		_box(p, Vector2(0.50, 0.42), y, y + 0.95, col.lightened(0.08), PLAIN, TILES, Color(0.68, 0.36, 0.22))
		_quad(Vector3(p.x - 0.18, y, p.y + 0.43), Vector3(p.x + 0.18, y, p.y + 0.43), Vector3(p.x + 0.18, y + 0.72, p.y + 0.43), Vector3(p.x - 0.18, y + 0.72, p.y + 0.43), _pick(SHUTTER), PLAIN)
	if half.x > 1.15 and rng.randf() < 0.75:
		var z := c.y + rng.randf_range(-0.2, 0.65) * half.y
		_line(Vector2(c.x - half.x + 0.25, z), Vector2(c.x + half.x - 0.25, z), y, 1.15, CLOTH)
		taken.append(Vector2(c.x, z))
	for k in int(area * 0.22) + 1:
		var p: Vector2 = place.call(0.35)
		if p == Vector2.INF:
			break
		match rng.randi() % 7:
			0, 1: _pot(p, y, rng.randf_range(0.16, 0.24))
			2: _turned(p, y, [[0.0, 0.24], [0.50, 0.24], [0.56, 0.18], [0.57, 0.0]], 9, Color(0.72, 0.74, 0.76), STEEL)
			3:
				_bar(Vector3(p.x, y, p.y), Vector3(p.x, y + 1.05, p.y), 0.014, Color(0.55, 0.55, 0.56), STEEL)
				for q in 4:
					_bar(Vector3(p.x - 0.24 + q * 0.03, y + 0.78 + q * 0.08, p.y), Vector3(p.x + 0.24 - q * 0.03, y + 0.78 + q * 0.08, p.y), 0.009, Color(0.62, 0.62, 0.62), STEEL)
			4: _turned(p, y + 0.30, [[0.0, 0.02], [0.05, 0.16], [0.13, 0.23]], 10, Color(0.88, 0.88, 0.86))
			5:
				_box(p, Vector2(0.32, 0.22), y + 0.26, y + 0.30, Color(0.90, 0.88, 0.82))
				_bar(Vector3(p.x, y, p.y), Vector3(p.x, y + 1.02, p.y), 0.016, Color(0.85, 0.82, 0.74))
				_shade(p, y + 0.98, 0.58, _pick(WASH.slice(3)))
			6: _box(p, Vector2(0.34, 0.10), y, y + 0.26, Color(0.62, 0.36, 0.24), PLAIN, LEAF, Color(0.20, 0.42, 0.14))
	if area > 12.0 and rng.randf() < 0.18:        # vines over a frame
		var e := Vector2(minf(1.2, half.x - 0.3), minf(0.9, half.y - 0.3))
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_bar(Vector3(c.x + e.x * s.x, y, c.y + e.y * s.y), Vector3(c.x + e.x * s.x, y + 1.0, c.y + e.y * s.y), 0.03, Color(0.42, 0.28, 0.18))
		for k in 9:
			_bush(c + Vector2((k % 3 - 1) * e.x * 0.8, (floorf(k / 3.0) - 1.0) * e.y * 0.8), y + 0.98, 0.40, 0.35, Color(0.26, 0.46, 0.14).lerp(Color(0.44, 0.12, 0.34), rng.randf() * 0.5))

func _bush(p: Vector2, y: float, r: float, flat_: float, col: Color) -> void:
	var small := r < 0.24          # the flowers in a window box: a few leaves are enough
	var k := 0.95 if small else 0.86          # a dark heart, and leaves all over it
	_turned(p, y, [[-r * flat_ * k, r * 0.45 * k], [-r * flat_ * 0.3, r * 0.95 * k], [r * flat_ * 0.35, r * 0.92 * k], [r * flat_ * 0.9 * k, r * 0.45 * k], [r * flat_ * 1.05 * k, 0.0]], 5 if small else 7, col.darkened(0.12 if small else 0.45), LEAF, rng.randf())
	var many := 9 if small else int(14.0 + 130.0 * r)
	var kinds := PackedFloat32Array([LEAF, 0.0, 1.0, 1.0, LEAF, 0.0, 1.0, 1.0, LEAF, 0.0, 1.0, 1.0, LEAF, 0.0, 1.0, 1.0])
	var homes := PackedFloat32Array([home.x, home.y, 0.0, 0.0, home.x, home.y, 0.0, 0.0, home.x, home.y, 0.0, 0.0, home.x, home.y, 0.0, 0.0])
	var long := 0.07 + 0.22 * r
	for i in many:
		var h := 1.0 - 1.7 * (i + 0.5) / many
		var a := i * 2.39996 + leaf_rng.randf() * 0.7
		var n := Vector3(cos(a) * sqrt(1.0 - h * h), h, sin(a) * sqrt(1.0 - h * h))
		var at := Vector3(p.x, y, p.y) + Vector3(n.x * r, n.y * r * flat_, n.z * r) * leaf_rng.randf_range(0.80, 0.98)
		var tip := (Vector3(leaf_rng.randf_range(-1, 1), leaf_rng.randf_range(-0.9, 0.5), leaf_rng.randf_range(-1, 1)).cross(n) + n * 0.55 + Vector3(0, 0.25, 0)).normalized() * long * leaf_rng.randf_range(0.7, 1.15)
		var side := tip.cross(n).normalized() * long * 0.27
		var mid := at + tip * 0.45
		var b := buf.v.size()
		var nrm := (n + tip.normalized() * 0.25).normalized()
		var tint := col.lightened(leaf_rng.randf() * 0.16).darkened(0.09 * (1.0 - h))
		buf.v.append_array(PackedVector3Array([mid - side, at, mid + side, at + tip]))
		buf.n.append_array(PackedVector3Array([nrm, nrm, nrm, nrm]))
		buf.c.append_array(PackedColorArray([tint, tint, tint, tint]))
		buf.uv.append_array(PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]))
		buf.a.append_array(kinds)
		buf.b.append_array(homes)
		buf.i.append_array(PackedInt32Array([b, b + 2, b + 1, b, b + 3, b + 2]))

func _pot(p: Vector2, y: float, r: float, tall := 0.0) -> void:
	_turned(p, y, [[0.0, r * 0.62], [r * 1.3, r], [r * 1.5, r], [r * 1.5, 0.0]], 8, Color(0.70, 0.36, 0.22))
	var leaf := _pick([Color(0.18, 0.40, 0.12), Color(0.26, 0.46, 0.16), Color(0.14, 0.34, 0.16)])
	if tall > 0.0:                                  # a lemon tree, with lemons
		_bar(Vector3(p.x, y + r, p.y), Vector3(p.x, y + r + tall, p.y), 0.03, Color(0.36, 0.26, 0.18))
		_bush(p, y + r + tall + 0.22, 0.42, 0.85, leaf)
		for k in 7:
			var a := rng.randf() * TAU
			_turned(p + Vector2(cos(a), sin(a)) * 0.43, y + r + tall + rng.randf_range(0.05, 0.45), [[-0.06, 0.0], [0.0, 0.055], [0.07, 0.0]], 5, Color(1.0, 0.82, 0.10))
	else:
		_bush(p, y + r * 2.0, r * 1.25, 0.8, leaf)
		if rng.randf() < 0.5:
			var f := _pick([Color(0.90, 0.14, 0.16), Color(0.96, 0.44, 0.60), Color(0.98, 0.70, 0.16)])
			for k in 4:
				_turned(p + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * r * 0.8, y + r * 2.8, [[-0.03, 0.0], [0.0, 0.05], [0.04, 0.0]], 5, f)

func _shade(p: Vector2, y: float, r: float, col: Color) -> void:
	for s in 8:
		var a0 := TAU * s / 8.0
		var a1 := TAU * (s + 1) / 8.0
		var o := Vector3(p.x, y + r * 0.34, p.y)
		_quad(Vector3(p.x + cos(a1) * r, y, p.y + sin(a1) * r), Vector3(p.x + cos(a0) * r, y, p.y + sin(a0) * r), o, o, col if s % 2 == 0 else Color(0.95, 0.93, 0.86), PLAIN)

## A washing line between two posts.
func _line(a: Vector2, b: Vector2, y: float, h: float, kind: int, posts := true) -> void:
	var d := b - a
	var L := d.length()
	var u := d / L
	if posts:
		for p: Vector2 in [a, b]:
			_bar(Vector3(p.x, y, p.y), Vector3(p.x, y + h + 0.06, p.y), 0.026 if kind == CLOTH else 0.05, Color(0.50, 0.44, 0.38))
			if kind == HIDE:
				busy.append(Vector3(p.x, p.y, 0.1))
	var sag := func(t: float) -> float: return y + h - 0.05 * L * 0.5 * sin(PI * t)
	for k in 4:
		var t0 := k / 4.0
		var t1 := (k + 1) / 4.0
		_bar(Vector3(a.x + d.x * t0, sag.call(t0), a.y + d.y * t0), Vector3(a.x + d.x * t1, sag.call(t1), a.y + d.y * t1), 0.009, Color(0.85, 0.82, 0.76))
	var s := 0.16
	while s < L - 0.3:
		var w := rng.randf_range(0.28, 0.60) if kind == CLOTH else rng.randf_range(0.62, 0.95)
		w = minf(w, L - s - 0.08)
		var hang := rng.randf_range(0.30, 0.62) if kind == CLOTH else rng.randf_range(0.95, 1.25)
		var p0 := a + u * s
		var p1 := a + u * (s + w)
		var t0: float = sag.call(s / L)
		var t1: float = sag.call((s + w) / L)
		_quad(Vector3(p0.x, t0 - hang, p0.y), Vector3(p1.x, t1 - hang, p1.y), Vector3(p1.x, t1, p1.y), Vector3(p0.x, t0, p0.y), _pick(cloths) if kind == CLOTH or rng.randf() < 0.4 else _pick(cloths.slice(0, 3)), kind, rng.randf(), w, hang, 1.0)
		s += w + rng.randf_range(0.03, 0.16)

## The side the camera sees: balconies, awnings over the shops, washing.
func _front(c: Vector2, half: Vector2, g: float, n: int, h: float, rnd: float, col: Color) -> void:
	var z := c.y + half.y
	var w := half.x * 2.0
	var bays := maxi(1, int(w / 1.05))
	var bay := w / bays
	for f in range(1, n):
		for b in bays:
			if fposmod(sin(rnd * 91.7 + f * 12.9 + b * 78.2) * 43758.5, 1.0) > 0.36:
				continue
			var x := c.x - half.x + (b + 0.5) * bay
			var y := g + 0.10 + f * FLOOR + 0.10
			var e := bay * 0.42
			_box(Vector2(x, z + 0.17), Vector2(e, 0.18), y - 0.07, y, col.lightened(0.3))
			_quad(Vector3(x - e, y, z + 0.34), Vector3(x + e, y, z + 0.34), Vector3(x + e, y + 0.42, z + 0.34), Vector3(x - e, y + 0.42, z + 0.34), Color(0.10, 0.11, 0.12), RAIL, 0.0, e * 2.0, 0.42)
			_bar(Vector3(x - e, y + 0.42, z + 0.34), Vector3(x + e, y + 0.42, z + 0.34), 0.016, Color(0.10, 0.11, 0.12), STEEL)
			if rng.randf() < 0.45:
				_bush(Vector2(x + rng.randf_range(-0.5, 0.5) * e, z + 0.22), y + 0.20, 0.17, 0.8, _pick([Color(0.22, 0.44, 0.14), Color(0.80, 0.18, 0.22), Color(0.86, 0.36, 0.56)]))
			elif rng.randf() < 0.6:
				_quad(Vector3(x - e * 0.7, y - 0.18, z + 0.37), Vector3(x + e * 0.5, y - 0.18, z + 0.37), Vector3(x + e * 0.5, y + 0.44, z + 0.37), Vector3(x - e * 0.7, y + 0.44, z + 0.37), _pick(WASH), CLOTH, rng.randf(), e * 1.2, 0.6, 0.5)
	if street.call(Vector2(c.x, z + 0.8)) < 2.4 and rng.randf() < 0.62:       # a shop
		var a := _pick([Color(0.12, 0.44, 0.24), Color(0.78, 0.16, 0.12), Color(0.16, 0.36, 0.60), Color(0.90, 0.62, 0.16)])
		lamps.append([Vector2(c.x, z + 0.9), 1.6 + half.x * 0.6, 0.55])
		var k := int(w / 0.32)
		for i in k:
			var x0 := c.x - half.x + 0.12 + (w - 0.24) * i / k
			var x1 := c.x - half.x + 0.12 + (w - 0.24) * (i + 1) / k
			_quad(Vector3(x0, g + 0.92, z + 0.62), Vector3(x1, g + 0.92, z + 0.62), Vector3(x1, g + 1.24, z), Vector3(x0, g + 1.24, z), a if i % 2 == 0 else Color(0.95, 0.92, 0.84), PLAIN)
			_quad(Vector3(x0, g + 0.80, z + 0.62), Vector3(x1, g + 0.80, z + 0.62), Vector3(x1, g + 0.92, z + 0.62), Vector3(x0, g + 0.92, z + 0.62), a if i % 2 == 0 else Color(0.95, 0.92, 0.84), PLAIN)
	if half.y > 1.2:                                # a lamp on the corner
		var s := 1.0 if rng.randf() < 0.5 else -1.0
		var p := Vector3(c.x + s * (half.x - 0.15), g + 1.55, z + 0.22)
		_bar(p + Vector3(0, 0.10, -0.24), p + Vector3(0, 0.10, 0), 0.016, Color(0.10, 0.10, 0.11), STEEL)
		_box(Vector2(p.x, p.z), Vector2(0.07, 0.07), p.y - 0.14, p.y + 0.08, Color(1.0, 0.72, 0.36), GLOW)
		lamps.append([Vector2(p.x, p.z + 0.5), 3.4, 0.8])
		halos.append([p, Color(1.0, 0.55, 0.22), 1.0, 0.8])

# ---------------------------------------------------------------- what is left over: pavements, corners, small yards

func _street() -> void:
	var lit: Array[Vector2] = []
	for y in gh:
		for x in gw:
			var p := Vector2(x - M + rng.randf_range(0.3, 0.7), y - M + rng.randf_range(0.3, 0.7))
			if p.y > 94.4 or p.y < -24.0 or p.x < -22.0 or p.x > GameMap.W + 22.0:
				continue
			var i := y * gw + x
			if p.y > 90.0 and lido.any(func(q: Vector2) -> bool: return absf(q.x - p.x) < 1.5 and absf(q.y - p.y) < 1.3):
				continue
			var d := scn.dist_at(p)
			var kept := free[i] == 1
			if not kept and (d < 0.62 or d > 1.5 or not _allowed(p)):
				continue
			var g: float = ground.call(p)
			if g < 0.02 or g > 0.7 and p.y > 0.0:
				continue
			_open(p)
			if d > 0.62 and d < 1.0 and p.y > -4.0 and lit.all(func(o: Vector2) -> bool: return o.distance_squared_to(p) > 72.0):
				lit.append(p)
				p = _to_wall(p, 0.10)
				_lamp(p, ground.call(p))
				busy.append(Vector3(p.x, p.y, 0.15))
				continue
			if in_den(p):                              # nothing stands about where an animal lives, so that it is seen
				continue
			var tall := cap[i] > 2.2
			var t := rng.randf()
			var room := 0.0                       # how much of the pavement it takes
			if town != "naples":
				if not (kept and t < spread.z):
					if t >= spread.x and t < spread.y:                  # too large to stand where people walk
						p = _yard(p)
						if p == Vector2.INF:
							continue
					else:
						p = _to_wall(p, 0.27)
					g = ground.call(p)
				room = _furnish(p, g, kept, tall, t, d)
				if room > 0.0:
					busy.append(Vector3(p.x, p.y, room))
				elif d < 1.4 and p.y > 1.0 and p.y < 92.0 and p.x > 1.0 and p.x < GameMap.W - 1.0:
					bare.append(p)
				elif kept and d > 1.7 and p.y > 1.0 and p.y < 92.0:
					yards.append(p)
				continue
			if t >= 0.045 and t < 0.13 and not (kept and t < 0.40):      # too large to stand where people walk
				p = _yard(p)
				if p == Vector2.INF:
					continue
			elif not (kept and t < 0.40):
				p = _to_wall(p, 0.15 if t >= 0.13 and t < 0.17 else 0.25)
			g = ground.call(p)
			if kept and tall and t < 0.30:
				trees.append([p, "orange" if rng.randf() < 0.75 else "cypress"])
				room = 0.3
			elif kept and t < 0.40:
				_pot(p, g, 0.26, 0.5)
				room = 0.3
			elif t < 0.045:
				_pot(p, g, rng.randf_range(0.18, 0.28))
				room = 0.3
			elif t < 0.075:
				_stall(p, g)
				room = 0.9
			elif t < 0.11:
				_crates(p, g)
				room = 0.7
			elif t < 0.13:
				_table(p, g, Color(0.10, 0.40, 0.16) if p.x < 80.0 else Color(0.76, 0.10, 0.06))      # each pizzeria lays its own cloth
				tables.append(p)
				room = 1.1
			elif t < 0.17 and d < 1.1:                  # a stone post
				_turned(p, g, [[0.0, 0.15], [0.42, 0.12], [0.52, 0.09], [0.56, 0.0]], 8, Color(0.58, 0.54, 0.50))
				room = 0.15
			elif t < 0.185:
				_barrel(p, g)
				room = 0.28
			elif t < 0.205 and d < 1.6:
				corners.append(p)
				room = 0.4
			elif d < 1.4 and p.y > 1.0 and p.y < 92.0 and p.x > 1.0 and p.x < GameMap.W - 1.0:
				bare.append(p)
			elif kept and d > 1.7 and p.y > 1.0 and p.y < 92.0:
				yards.append(p)
			if room > 0.0:
				busy.append(Vector3(p.x, p.y, room))

## What stands on a bit of pavement in the other cities; t is the roll of the dice. Returns how much room it takes, 0 for nothing.
func _furnish(_p: Vector2, _g: float, _kept: bool, _tall: bool, _t: float, _d: float) -> float:
	return 0.0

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

func in_den(p: Vector2) -> bool:
	if scn.map.coat_spots.any(func(c: Vector2) -> bool: return minf(p.distance_to(c), p.distance_to(GameMap.mirror(c))) < 3.4):      # nor where the man with the coat turns up
		return true
	return scn.map.camps_west.any(func(c: Vector2) -> bool: return minf(p.distance_to(c), p.distance_to(GameMap.mirror(c))) < 7.0)

## Pushed back from the kerb, so that `r` round it touches the house front (or the garden) and the way past is clear.
func _to_wall(p: Vector2, r: float) -> Vector2:
	for n in 4:
		var d := scn.dist_at(p)
		var more := 1.42 - r - d
		if d < 0.05 or d > 1.5 or absf(more) < 0.03 or more < 0.0:
			break
		var out := Vector2(scn.dist_at(p + Vector2(0.2, 0)) - scn.dist_at(p - Vector2(0.2, 0)), scn.dist_at(p + Vector2(0, 0.2)) - scn.dist_at(p - Vector2(0, 0.2)))
		if out.length() < 0.05:
			break
		p += out.normalized() * more
	return p

## The closest empty bit of ground behind the pavement, which is then no longer empty; INF if there is none near.
func _yard(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for y in range(-3, 4):
		for x in range(-3, 4):
			var q := p.floor() + Vector2(x + 0.5, y + 0.5)
			var at := floori(q.y + M) * gw + floori(q.x + M)
			if at < 0 or at >= free.size() or free[at] == 0 or taken.has(Vector2i(q.floor())) or in_den(q) or q.distance_to(p) > 2.6:
				continue
			if best == Vector2.INF or q.distance_squared_to(p) < best.distance_squared_to(p):
				best = q
	if best != Vector2.INF:
		taken[Vector2i(best.floor())] = true
	return best

## Behind the pavement there is always something to see that stops you: a house, a stall, a tree, or else one of these. A low wall of
## tufa with oleander, rosemary and myrtle behind it.
func _gardens() -> void:
	var beds := {}
	for y in range(1, 94):
		for x in range(3, GameMap.W - 3):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := scn.dist_at(p)
			if d < 1.2 or d > 5.0 or free[floori(p.y + M) * gw + floori(p.x + M)] == 0 or taken.has(Vector2i(x, y)) or scn.map.walkable(p):
				continue
			beds[Vector2i(x, y)] = p
	for k: Vector2i in beds:
		var p: Vector2 = beds[k]
		_open(p)
		var g: float = ground.call(p)
		var stone := bed[0].darkened(_luck(p.floor(), 11.0) * 0.12)
		_quad(Vector3(p.x - 0.5, g + 0.24, p.y + 0.5), Vector3(p.x + 0.5, g + 0.24, p.y + 0.5), Vector3(p.x + 0.5, g + 0.24, p.y - 0.5), Vector3(p.x - 0.5, g + 0.24, p.y - 0.5), Color(0.24, 0.16, 0.10), PLAIN)
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if beds.has(k + o):
				continue
			var v := Vector2(o)
			_box(p + v * 0.43, Vector2(0.07, 0.5) if o.x != 0 else Vector2(0.5, 0.07), g - 0.3, g + 0.36, stone, PLAIN, PLAIN, stone.lightened(0.18))
		if trees.any(func(t: Array) -> bool: return Vector2i(t[0].floor()) == k):
			continue
		var kind := _luck(Vector2(k) * 0.37, 12.0)
		var green: Color = bed[1 + int(kind * 3.0)]
		var r := 0.34 + 0.12 * _luck(p, 13.0)
		var at := p + Vector2(_luck(p, 14.0) - 0.5, _luck(p, 15.0) - 0.5) * 0.12
		_bush(at, g + 0.24 + r * 0.62, r, 0.85, green)
		if kind > 0.55:                                # in flower
			var bloom: Color = [Color(0.92, 0.36, 0.52), Color(0.95, 0.92, 0.86), Color(0.62, 0.40, 0.78)][int(_luck(p, 16.0) * 3.0)]
			for n in 9:
				var a := n * 2.4 + kind * 9.0
				var up := 0.25 + 0.7 * _luck(p, 20.0 + n)
				var q := at + Vector2.from_angle(a) * r * sqrt(maxf(0.05, 1.0 - up * up)) * 0.98
				_turned(q, g + 0.24 + r * (0.62 + 0.85 * up), [[-0.03, 0.0], [0.0, 0.055], [0.04, 0.0]], 5, bloom)

## A low wall round a planted plot, so that one sees where it stops you.
func _fence(r: Rect2) -> void:
	if scn == null or minf(r.size.x, r.size.y) < 1.2 or scn.dist_at(r.get_center()) - maxf(r.size.x, r.size.y) * 0.5 > 4.0:
		return
	var a := r.position + Vector2(0.12, 0.12)
	var b := r.end - Vector2(0.12, 0.12)
	var stone := bed[0].darkened(_luck(a, 11.0) * 0.12)
	for k in 4:
		var from: Vector2 = [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)][k]
		var to: Vector2 = [Vector2(b.x, a.y), b, Vector2(a.x, b.y), a][k]
		var n := maxi(1, roundi(from.distance_to(to) / 0.8))
		for i in n:                                    # in short pieces, which follow the ground
			var p := from.lerp(to, (i + 0.5) / n)
			var half := (to - from).abs() / n * 0.5
			var g: float = ground.call(p)
			if g > 0.0:
				_box(p, Vector2(maxf(half.x, 0.07), maxf(half.y, 0.07)), g - 0.3, g + 0.32, stone, PLAIN, PLAIN, stone.lightened(0.18))

## Children play where there is room for a pass, and not two games in one street.
func _pitches() -> void:
	var order := yards.duplicate()
	order.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _luck(a, 6.0) < _luck(b, 6.0))
	for a: Vector2 in order:
		if games.size() >= 10:
			return
		if games.any(func(g: Array) -> bool: return a.distance_to(g[0]) < 17.0) or a.y < 4.0 or a.y > 88.0:
			continue
		for b in yards:
			var l := a.distance_to(b)
			if l < 2.3 or l > 3.4:
				continue
			var way := (b - a) / l
			if absf(way.x) < 0.45:                     # seen from the south, so that neither hides the other
				continue
			if trees.any(func(t: Array) -> bool: return minf(t[0].distance_to(a), t[0].distance_to(b)) < 1.3):
				continue
			if _fits(a + way * 0.45, way) and _fits(b - way * 0.45, way) and _fits((a + b) * 0.5, way):
				games.append([a, b])
				for i in 6:
					var q := a.lerp(b, i / 5.0)
					busy.append(Vector3(q.x, q.y, 0.45))
					taken[Vector2i(q.floor())] = true
				break

## Scooters along the kerb, wherever one fits: clear of the street, the houses and everything else that stands about. The place decides, never the dice.
func _park() -> void:
	for p in bare:
		if _luck(p, 1.0) > (0.36 if town == "naples" else 0.24):
			continue
		var out := Vector2(scn.dist_at(p + Vector2(0.2, 0)) - scn.dist_at(p - Vector2(0.2, 0)), scn.dist_at(p + Vector2(0, 0.2)) - scn.dist_at(p - Vector2(0, 0.2)))
		if out.length() < 0.2:                         # a corner: no kerb to stand along
			continue
		out = out.normalized()
		var way := out.orthogonal() * (1.0 if _luck(p, 2.0) < 0.5 else -1.0)
		var at := p + out * (1.44 - park[1] - scn.dist_at(p))
		for n in 1 + int(_luck(p, 3.0) * (2.6 if town == "naples" else 1.6)):         # where one stands, another follows
			var q := at + way * (n * (park[0] * 2.0 + 0.18))
			var turn := way.rotated((_luck(q, 4.0) - 0.5) * 0.30)
			if not _fits(q, turn):
				break
			parked.append([q, -turn.angle(), int(_luck(q, 5.0) * 3.0)])
			busy.append(Vector3(q.x, q.y, 0.55))
			if park[0] > 0.8:
				busy.append_array([Vector3(q.x + way.x * 0.6, q.y + way.y * 0.6, 0.5), Vector3(q.x - way.x * 0.6, q.y - way.y * 0.6, 0.5)])

func _luck(p: Vector2, n: float) -> float:
	return fposmod(sin(p.x * 12.9898 + p.y * 78.233 + n * 37.719) * 43758.5453, 1.0)

func _fits(q: Vector2, way: Vector2) -> bool:
	for along: float in [-park[0], 0.0, park[0]]:
		for side: float in [-park[1], park[1]]:
			var c := q + way * along + way.orthogonal() * side
			var d := scn.dist_at(c)
			var x := floori(c.x + M)
			var y := floori(c.y + M)
			if x < 0 or y < 0 or x >= gw or y >= gh or d < 0.36 or not _allowed(c) or ground.call(c) < 0.02 or absf(ground.call(c) - ground.call(q)) > 0.12:
				return false
			if d > 1.35 and free[y * gw + x] == 0:        # somebody's wall
				return false
	for b in busy:
		var rel := Vector2(b.x, b.y) - q
		if (rel - way * clampf(rel.dot(way), -park[0], park[0])).length() < b.z + park[1] + 0.04:
			return false
	return true

## A wine barrel: staves of two tones, four iron hoops, a sunken lid with a bung.
func _barrel(p: Vector2, g: float) -> void:
	var rows := [[0.0, 0.185], [0.14, 0.232], [0.26, 0.240], [0.38, 0.226], [0.52, 0.180]]
	for s in 14:
		var a := Vector2.from_angle(TAU * s / 14.0)
		var b := Vector2.from_angle(TAU * (s + 1) / 14.0)
		var tone := Color(0.56, 0.35, 0.18).darkened(0.05 + 0.13 * float(s % 2) + 0.06 * sin(s * 5.0 + p.x))
		for k in 4:
			var lo: Array = rows[k]
			var hi: Array = rows[k + 1]
			_quad(Vector3(p.x + b.x * lo[1], g + lo[0], p.y + b.y * lo[1]), Vector3(p.x + a.x * lo[1], g + lo[0], p.y + a.y * lo[1]), Vector3(p.x + a.x * hi[1], g + hi[0], p.y + a.y * hi[1]), Vector3(p.x + b.x * hi[1], g + hi[0], p.y + b.y * hi[1]), tone, PLAIN)
	for h: Array in [[0.03, 0.203], [0.15, 0.241], [0.34, 0.239], [0.465, 0.206]]:
		_turned(p, g + h[0], [[0.0, h[1]], [0.032, h[1] + 0.001]], 14, Color(0.24, 0.24, 0.26), STEEL)
	_turned(p, g + 0.485, [[0.0, 0.170], [0.001, 0.0]], 12, Color(0.40, 0.25, 0.13))
	_turned(p + Vector2(0.05, 0.04), g + 0.486, [[0.0, 0.026], [0.025, 0.022], [0.025, 0.0]], 6, Color(0.74, 0.58, 0.36))

## A cast-iron street lamp with two globes.
func _lamp(p: Vector2, g: float) -> void:
	var iron := Color(0.16, 0.19, 0.18)
	_turned(p, g, [[0.0, 0.17], [0.10, 0.16], [0.30, 0.075], [0.36, 0.09], [0.42, 0.045]], 8, iron, STEEL)
	_bar(Vector3(p.x, g + 0.4, p.y), Vector3(p.x, g + 2.75, p.y), 0.034, iron, STEEL)
	_bar(Vector3(p.x - 0.34, g + 2.45, p.y), Vector3(p.x + 0.34, g + 2.45, p.y), 0.022, iron, STEEL)
	for s: float in [-0.34, 0.34]:
		_turned(p + Vector2(s, 0), g + 2.47, [[0.0, 0.05], [0.07, 0.115], [0.17, 0.125], [0.26, 0.08]], 8, Color(1.0, 0.74, 0.40), GLOW)
		_turned(p + Vector2(s, 0), g + 2.71, [[0.0, 0.12], [0.07, 0.03], [0.13, 0.0]], 8, iron, STEEL)
	_turned(p, g + 2.75, [[0.0, 0.05], [0.10, 0.0]], 6, iron, STEEL)
	for s: float in [-0.34, 0.34]:
		halos.append([Vector3(p.x + s, g + 2.62, p.y), Color(1.0, 0.57, 0.23), 1.5, 1.0])
	lamps.append([p, 4.6, 1.0])

## A market stall: a trestle with sloping crates, four poles and a striped cloth over the back half, so the goods still show from above.
func _stall(p: Vector2, g: float) -> void:
	var yaw := rng.randf_range(-0.3, 0.3)
	var u := Vector2.from_angle(yaw)
	var w := Vector2(-u.y, u.x)                          # toward the street
	var wood := Color(0.52, 0.36, 0.22).darkened(rng.randf() * 0.25)
	for s: Vector2 in [Vector2(-0.62, 0.30), Vector2(0.62, 0.30), Vector2(-0.62, -0.38), Vector2(0.62, -0.38)]:
		var q := p + u * s.x + w * s.y
		_bar(Vector3(q.x, g, q.y), Vector3(q.x, g + (0.42 if s.y > 0.0 else 1.42), q.y), 0.028, wood.darkened(0.3))
	_box(p, Vector2(0.68, 0.34), g + 0.36, g + 0.42, wood, PLAIN, -1, Color.BLACK, yaw)
	_box(p + w * 0.35, Vector2(0.685, 0.012), g + 0.10, g + 0.43, _pick([Color(0.66, 0.15, 0.12), Color(0.16, 0.36, 0.24), Color(0.20, 0.34, 0.52), Color(0.86, 0.80, 0.66)]), PLAIN, -1, Color.BLACK, yaw)
	var goods := [Color(0.88, 0.14, 0.08), Color(1.0, 0.82, 0.12), Color(0.98, 0.52, 0.10), Color(0.24, 0.52, 0.16), Color(0.46, 0.12, 0.34), Color(0.70, 0.78, 0.84), Color(0.92, 0.88, 0.74)]
	for k in 3:
		var c := _pick(goods)
		var o := p + u * (k - 1) * 0.44
		for row in 2:                                      # two crates, the back one higher
			var mid := o + w * (0.15 - row * 0.31)
			var y := g + 0.42 + row * 0.13
			_box(mid, Vector2(0.20, 0.145), y - row * 0.13, y + 0.09, wood.lightened(0.18), PLAIN, PLAIN, c.darkened(0.55), yaw)
			var kind := c if rng.randf() < 0.6 else _pick(goods)
			for j in 8:
				var q := mid + u * ((j % 4 - 1.5) * 0.095) + w * ((floorf(j / 4.0) - 0.5) * 0.13)
				_turned(q, y + 0.11 + 0.02 * float(j % 3 == 0), [[-0.055, 0.02], [0.0, 0.058], [0.055, 0.012]], 6, (kind as Color).darkened(rng.randf() * 0.18))
	var cloth := _pick([Color(0.80, 0.16, 0.12), Color(0.14, 0.42, 0.26), Color(0.95, 0.70, 0.16), Color(0.16, 0.40, 0.66)])
	for k in 8:
		var a := p + u * ((k / 8.0 - 0.5) * 1.52)
		var b := p + u * (((k + 1) / 8.0 - 0.5) * 1.52)
		var col: Color = cloth if k % 2 == 0 else Color(0.95, 0.92, 0.84)
		var f := func(q: Vector2, d: float, h: float) -> Vector3: return Vector3((q + w * d).x, g + h, (q + w * d).y)
		_quad(f.call(a, 0.12, 1.18), f.call(b, 0.12, 1.18), f.call(b, -0.46, 1.46), f.call(a, -0.46, 1.46), col, PLAIN)
		_quad(f.call(a, 0.125, 1.07), f.call(b, 0.125, 1.07), f.call(b, 0.12, 1.18), f.call(a, 0.12, 1.18), col.darkened(0.12), PLAIN)
	for x: float in [-0.70, 0.70]:
		var q := p + u * x
		_bar(Vector3((q - w * 0.42).x, g + 1.42, (q - w * 0.42).y), Vector3((q + w * 0.12).x, g + 1.17, (q + w * 0.12).y), 0.018, wood.darkened(0.3))

func _crates(p: Vector2, g: float) -> void:
	for k in rng.randi_range(1, 3):
		var q := p + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.25, 0.25)) if k < 2 else p
		var y := g + (0.28 if k == 2 else 0.007 * k)
		var wood := Color(0.70, 0.52, 0.30).darkened(rng.randf() * 0.2)
		var full := rng.randf() < 0.6
		var goods := _pick([Color(0.88, 0.14, 0.08), Color(0.98, 0.78, 0.12), Color(0.30, 0.54, 0.16)])
		var turn := rng.randf() * TAU                # (every roll counts: one fewer and the rest of the city moves)
		_box(q, Vector2(0.23, 0.17), y + 0.02, y + 0.20, wood.darkened(0.55), PLAIN)
		for side in 2:                              # slats with gaps between them, on corner posts
			var z := 0.18 if side == 0 else -0.18
			for row in 3:
				_box(q + Vector2(0, z), Vector2(0.25, 0.012), y + 0.015 + row * 0.085, y + 0.080 + row * 0.085, wood.lightened(0.06 * row), PLAIN)
				_box(q + Vector2(z * 1.34, 0), Vector2(0.012, 0.18), y + 0.015 + row * 0.085, y + 0.080 + row * 0.085, wood, PLAIN)
		if not full:
			continue
		for n in 11:                                # heaped up, no two alike, without a roll of the dice
			var a := n * 2.4 + turn
			var r := 0.035 * sqrt(float(n) * 1.4)
			var at := q + Vector2(cos(a) * r * 1.45, sin(a) * r) * 1.15
			_turned(at, y + 0.255 - r * 0.45 + 0.012 * sin(n * 5.0), [[-0.055, 0.02], [0.0, 0.060], [0.055, 0.012]], 6, goods.darkened(0.10 + 0.10 * sin(n * 3.0 + q.x * 9.0)))

func _table(p: Vector2, g: float, check := Color(0.10, 0.40, 0.16)) -> void:
	var white := Color(0.94, 0.92, 0.86)
	var y := g + 0.63
	for k in 4:
		var c := Vector2(-1.0 if k % 2 == 0 else 1.0, -1.0 if k < 2 else 1.0) * 0.31
		_bar(Vector3(p.x + c.x, g, p.y + c.y), Vector3(p.x + c.x, y - 0.02, p.y + c.y), 0.026, Color(0.40, 0.25, 0.14))
	const N := 6                                    # the checked cloth: squares on top, one row and a hem hanging down
	const HALF := 0.42
	const SQ := HALF * 2.0 / N
	for i in N:
		var a := i * SQ - HALF
		for k in N:
			var b := k * SQ - HALF
			_quad(Vector3(p.x + a, y, p.y + b + SQ), Vector3(p.x + a + SQ, y, p.y + b + SQ), Vector3(p.x + a + SQ, y, p.y + b), Vector3(p.x + a, y, p.y + b), check if (i + k) % 2 == 0 else white, PLAIN)
		for side in 4:
			var out := Vector2.from_angle(side * PI * 0.5)
			var along := Vector2(-out.y, out.x)
			var from := p + out * HALF - along * a
			var to := p + out * HALF - along * (a + SQ)
			for row in 2:
				var flare := out * 0.025
				var u0 := from + flare * row
				var u1 := to + flare * row
				var top := y - SQ * row
				_quad(Vector3(u1.x + flare.x, top - SQ, u1.y + flare.y), Vector3(u0.x + flare.x, top - SQ, u0.y + flare.y), Vector3(u0.x, top, u0.y), Vector3(u1.x, top, u1.y), check if (i + row) % 2 == 0 else white, PLAIN)
	for k in 2:
		var sx := 1.0 if k == 0 else -1.0
		_chair(p + Vector2(0.66 * sx, rng.randf_range(-0.1, 0.1) * 0.5), g, (0.0 if k == 0 else PI) + 0.22 * sin(p.x * 7.0 + p.y * 3.0 + k * 2.0))
	_turned(p + Vector2(-0.10, 0.08), y, [[0.0, 0.13], [0.018, 0.20], [0.018, 0.0]], 12, white)          # the pizza, on a plate too small for it
	_turned(p + Vector2(-0.10, 0.08), y + 0.016, [[0.0, 0.175], [0.030, 0.170], [0.030, 0.145], [0.016, 0.135], [0.016, 0.0]], 12, Color(0.80, 0.50, 0.20))
	_turned(p + Vector2(-0.10, 0.08), y + 0.034, [[0.0, 0.142], [0.002, 0.0]], 12, Color(0.80, 0.13, 0.06))
	for k in 5:
		_turned(p + Vector2(-0.10, 0.08) + Vector2.from_angle(k * TAU / 5.0 + 0.4) * 0.078, y + 0.035, [[0.0, 0.030], [0.008, 0.022], [0.008, 0.0]], 6, white if k % 5 != 2 else Color(0.12, 0.42, 0.10))
	_turned(p + Vector2(0.24, -0.20), y, [[0.0, 0.060], [0.07, 0.078], [0.14, 0.062]], 8, Color(0.82, 0.62, 0.30))         # a flask in its straw, and a glass
	_turned(p + Vector2(0.24, -0.20), y + 0.13, [[0.0, 0.060], [0.06, 0.024], [0.16, 0.020], [0.16, 0.0]], 8, Color(0.07, 0.20, 0.09))
	_turned(p + Vector2(0.22, 0.16), y, [[0.0, 0.026], [0.085, 0.036], [0.085, 0.0]], 7, Color(0.50, 0.04, 0.09))

## A kitchen chair with a straw seat and a ladder back; it faces against `yaw`.
func _chair(q: Vector2, g: float, yaw: float) -> void:
	var u := Vector2.from_angle(yaw)
	var w := Vector2(-u.y, u.x)
	var wood := Color(0.52, 0.31, 0.15)
	var at := func(a: float, b: float, h: float) -> Vector3:
		var c := q + u * a + w * b
		return Vector3(c.x, g + h, c.y)
	for b: float in [-0.155, 0.155]:
		_bar(at.call(-0.15, b, 0.0), at.call(-0.15, b, 0.35), 0.017, wood)
		_bar(at.call(0.16, b, 0.0), at.call(0.15, b, 0.37), 0.017, wood)
		_bar(at.call(0.15, b, 0.37), at.call(0.21, b, 0.84), 0.017, wood)
		_bar(at.call(-0.15, b, 0.15), at.call(0.155, b, 0.15), 0.011, wood)
	for h: float in [0.50, 0.63, 0.77]:
		var lean := 0.15 + (h - 0.37) * 0.128
		_quad(at.call(lean, 0.155, h - 0.035), at.call(lean, -0.155, h - 0.035), at.call(lean, -0.155, h + 0.035), at.call(lean, 0.155, h + 0.035), wood, PLAIN)
		_quad(at.call(lean + 0.012, -0.155, h - 0.035), at.call(lean + 0.012, 0.155, h - 0.035), at.call(lean + 0.012, 0.155, h + 0.035), at.call(lean + 0.012, -0.155, h + 0.035), wood, PLAIN)
	_box(q, Vector2(0.175, 0.175), g + 0.325, g + 0.365, Color(0.84, 0.64, 0.28), PLAIN, -1, Color.BLACK, yaw)
	for k in 2:                                     # the straw is woven from the four corners to the middle
		_bar(at.call(-0.16, 0.16 if k == 0 else -0.16, 0.366), at.call(0.16, -0.16 if k == 0 else 0.16, 0.366), 0.006, Color(0.58, 0.40, 0.15))

## The hiding places: rows of sheets hung out to dry across the way. They thin out round whoever stands among them.
## Strings of coloured bulbs across the lanes, clear of the ovens. The gaps between them follow the ovens' own places (World._build_structures).
func _festoons() -> void:
	var shades := [Color(1.0, 0.14, 0.06), Color(1.0, 0.80, 0.42), Color(0.10, 0.82, 0.22), Color(1.0, 0.58, 0.06), Color(0.14, 0.48, 1.0), Color(1.0, 0.24, 0.50)]
	var xmas := natale()
	if xmas:
		shades = [Color(1.0, 0.74, 0.26), Color(1.0, 0.12, 0.06), Color(1.0, 0.92, 0.72), Color(0.08, 0.72, 0.20), Color(1.0, 0.74, 0.26), Color(1.0, 0.92, 0.72)]
	var wood := Color(0.42, 0.29, 0.18)
	var n := 0
	for lane in 3:
		for part: float in [0.18, 0.225, 0.31, 0.35, 0.435]:
			for side in 2:
				var s: float = scn.map.lane_len[lane] * (part if side == 0 else 1.0 - part)
				var p := scn.map.lane_point(lane, s)
				var along := (scn.map.lane_point(lane, s + 1.0) - scn.map.lane_point(lane, s - 1.0)).normalized()
				var across := Vector2(-along.y, along.x)
				var ends: Array[Vector2] = []
				for k: float in [-1.0, 1.0]:                     # out to the first bit of pavement on either side
					var d := 2.0
					while d < 10.0 and (scn.map.walkable(p + across * k * d) or street.call(p + across * k * d) < 0.45):
						d += 0.15
					if d < 10.0 and ground.call(p + across * k * d) > -0.05:
						ends.append(p + across * k * d)
				if ends.size() < 2:
					continue
				n += 1
				_open(p)
				var tops: Array[Vector3] = []
				for e in ends:
					var g: float = ground.call(e)
					busy.append(Vector3(e.x, e.y, 0.1))
					_bar(Vector3(e.x, g, e.y), Vector3(e.x, g + 3.5, e.y), 0.045, wood)
					_turned(e, g + 3.5, [[0.0, 0.09], [0.10, 0.07], [0.16, 0.0]], 6, shades[n % 6])
					tops.append(Vector3(e.x, g + 3.42, e.y))
				overhead = true
				if xmas:
					_comet(tops[0] if tops[0].z < tops[1].z else tops[1], 1.0 if n % 2 else -1.0)
				var many := int(tops[0].distance_to(tops[1]) / 0.62)
				var last := tops[0]
				for i in range(1, many + 1):
					var f := float(i) / many
					var q := tops[0].lerp(tops[1], f) - Vector3(0, 3.0 * f * (1.0 - f), 0)
					_bar(last, q, 0.012, Color(0.12, 0.12, 0.12))
					if i < many:
						_turned(Vector2(q.x, q.z), q.y - 0.23, [[0.0, 0.0], [0.06, 0.105], [0.14, 0.105], [0.22, 0.035]], 6, shades[(i + n) % 6], GLOW)
						halos.append([q - Vector3(0, 0.12, 0), shades[(i + n) % 6], 0.55, 0.9])
					last = q
				overhead = false
				lamps.append([p, 5.0, 0.55])
				festoons.append(p)

## The star of Bethlehem in light bulbs, on the pole at the far side of the street, leaning back to be seen from above.
func _comet(top: Vector3, way: float) -> void:
	var gold := Color(1.0, 0.80, 0.34)
	var up := Vector3(0, 0.80, -0.60)
	var mid := top + Vector3(0, 0.75, 0)
	_bar(top, mid, 0.03, Color(0.12, 0.12, 0.12))
	var at := func(v: Vector2) -> Vector3: return mid + Vector3(v.x, 0, 0) + up * v.y
	var star: Array[Vector2] = []
	for i in 10:
		star.append(Vector2.from_angle(PI * 0.5 + TAU * i / 10.0) * (0.72 if i % 2 == 0 else 0.30))
	for i in 10:                                       # lit tubes round the outline, and a bulb on every point
		_bar(at.call(star[i]), at.call(star[(i + 1) % 10]), 0.045, gold, GLOW)
	var bulbs: Array[Array] = [[Vector2.ZERO, 0.17, Color(1.0, 0.95, 0.85)]]
	for i in 5:
		bulbs.append([star[i * 2], 0.075, Color(1.0, 0.95, 0.85)])
	for k: float in [-1.0, 0.0, 1.0]:                  # the tail: three streaks, thinner as they go
		var last := Vector2(way * 0.42, 0.10 * k + 0.12)
		for i in range(1, 6 if k == 0.0 else 5):
			var f := i / 5.0
			var v := Vector2(way * (0.42 + 1.75 * f), 0.12 + 0.55 * f * f + k * (0.10 + 0.16 * f))
			_bar(at.call(last), at.call(v), 0.045 - 0.028 * f, gold.lerp(Color(1.0, 0.95, 0.85), f), GLOW)
			last = v
	for b in bulbs:
		var q: Vector3 = at.call(b[0])
		var r: float = b[1]
		_turned(Vector2(q.x, q.z), q.y - r, [[0.0, r * 0.3], [r * 0.7, r], [r * 1.5, r * 0.8], [r * 2.0, 0.0]], 6, b[2], GLOW)
	halos.append([mid, gold, 1.7, 0.9])
	halos.append([mid + Vector3(way * 1.2, 0.3, -0.2), gold, 1.1, 0.4])

func _washing_lines() -> void:
	var all: Array = scn.map.reeds_mid.duplicate()
	for r: Vector2 in scn.map.reeds_west:
		all.append(r)
		all.append(GameMap.mirror(r))
	for r: Vector2 in all:
		_open(r)
		var y := scn.foot_y(r)
		for k in 3:
			var wide := [1.9, 2.7, 1.9][k] as float
			var z := r.y + (k - 1) * 1.15
			_line(Vector2(r.x - wide, z), Vector2(r.x + wide, z + rng.randf_range(-0.15, 0.15)), y, 1.72, HIDE)

# ----------------------------------------------------------------

## Where lamplight falls, as a picture of the whole map: far cheaper than a hundred real lights.
func _lamplight() -> Image:
	var w := GameMap.W * 2
	var px := PackedByteArray()
	px.resize(w * GameMap.H * 2)
	for l: Array in lamps:
		var c: Vector2 = l[0] * 2.0
		var r: float = l[1] * 2.0
		for y in range(maxi(0, int(c.y - r)), mini(GameMap.H * 2, int(c.y + r) + 1)):
			for x in range(maxi(0, int(c.x - r)), mini(w, int(c.x + r) + 1)):
				var k := maxf(0.0, 1.0 - Vector2(x + 0.5, y + 0.5).distance_to(c) / r)
				px[y * w + x] = mini(255, px[y * w + x] + int(k * k * (3.0 - 2.0 * k) * float(l[2]) * 170.0))
	return Image.create_from_data(w, GameMap.H * 2, false, Image.FORMAT_L8, px)

## The seafront: striped parasols, a pair of sunbeds under each, and whatever people bring along.
func _lido() -> void:
	var cloth := [Color(0.86, 0.20, 0.14), Color(0.16, 0.44, 0.72), Color(0.96, 0.70, 0.14), Color(0.12, 0.52, 0.34), Color(0.92, 0.40, 0.52)]
	var white := Color(0.96, 0.94, 0.88)
	var x := 8.0
	while x < GameMap.W - 8.0:
		var p := Vector2(x + rng.randf_range(-0.2, 0.2), 93.9 + rng.randf_range(-0.2, 0.2))
		x += rng.randf_range(2.5, 2.9) if rng.randf() < 0.8 else 5.2
		var room := true
		for e: Vector2 in [Vector2(0, -1.0), Vector2(-1.1, -0.6), Vector2(1.1, -0.6), Vector2(-1.1, 0.6), Vector2(1.1, 0.6)]:
			var h: float = ground.call(p + e)
			room = room and street.call(p + e) > 0.55 and h > 0.05 and h < 0.7
		if not room:
			continue
		lido.append(p)
		_open(p)
		var g: float = ground.call(p)
		var a := _pick(cloth)
		_bar(Vector3(p.x, g, p.y), Vector3(p.x + 0.05, g + 1.62, p.y - 0.04), 0.024, Color(0.90, 0.86, 0.76))
		overhead = true
		for k in 10:
			var t0 := TAU * k / 10.0
			var t1 := TAU * (k + 1) / 10.0
			var rim := func(t: float, r: float, y: float) -> Vector3: return Vector3(p.x + 0.05 + cos(t) * r, g + y, p.y - 0.04 + sin(t) * r)
			var col: Color = a if k % 2 == 0 else white
			_quad(rim.call(t1, 0.98, 1.32), rim.call(t0, 0.98, 1.32), rim.call(t0, 0.50, 1.56), rim.call(t1, 0.50, 1.56), col, PLAIN)
			_quad(rim.call(t1, 0.50, 1.56), rim.call(t0, 0.50, 1.56), rim.call(t0, 0.02, 1.66), rim.call(t1, 0.02, 1.66), col, PLAIN)
			_quad(rim.call(t1, 0.99, 1.22), rim.call(t0, 0.99, 1.22), rim.call(t0, 0.98, 1.32), rim.call(t1, 0.98, 1.32), col.darkened(0.15), PLAIN)
		_turned(p + Vector2(0.05, -0.04), g + 1.64, [[0.0, 0.05], [0.07, 0.05], [0.12, 0.0]], 6, white)
		overhead = false
		for s: float in [-0.62, 0.62]:
			var b := p + Vector2(s, 0.28)
			var towel := _pick(cloth)
			_box(b + Vector2(0, 0.10), Vector2(0.23, 0.55), g + 0.20, g + 0.25, white)
			_box(b + Vector2(0, 0.16), Vector2(0.17, 0.44), g + 0.25, g + 0.27, towel)
			_quad(Vector3(b.x - 0.23, g + 0.24, b.y - 0.44), Vector3(b.x + 0.23, g + 0.24, b.y - 0.44), Vector3(b.x + 0.23, g + 0.60, b.y - 0.86), Vector3(b.x - 0.23, g + 0.60, b.y - 0.86), white, PLAIN)
			for f: Vector2 in [Vector2(-0.19, -0.40), Vector2(0.19, -0.40), Vector2(-0.19, 0.58), Vector2(0.19, 0.58)]:
				_box(b + f, Vector2(0.022, 0.022), g, g + 0.21, white.darkened(0.2))
		var extra := rng.randf()
		var q := p + Vector2(0.0, 0.72)
		if extra < 0.3:                                    # a ball
			_turned(q, g + 0.17, [[-0.17, 0.02], [-0.12, 0.12], [0.0, 0.17], [0.12, 0.12], [0.17, 0.0]], 8, _pick(cloth))
		elif extra < 0.5:                                  # a rubber ring
			_turned(q, g + 0.08, [[-0.07, 0.24], [0.0, 0.31], [0.07, 0.24], [0.07, 0.16], [0.0, 0.11]], 10, _pick(cloth))
		elif extra < 0.7:                                  # the cool box, and what is on it
			_box(q, Vector2(0.17, 0.12), g, g + 0.22, Color(0.20, 0.46, 0.74))
			_box(q, Vector2(0.18, 0.13), g + 0.22, g + 0.27, white)

## Everything that glows at night, in one draw call.
func glows(parent: Node3D) -> ShaderMaterial:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	mm.mesh = q
	mm.instance_count = halos.size()
	for i in halos.size():
		var h: Array = halos[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, h[0]))
		mm.set_instance_color(i, h[1])
		mm.set_instance_custom_data(i, Color(h[2], fposmod(i * 0.618, 1.0), h[3], 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Fx.shader_mat("halo")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi.material_override

## Turns everything built so far into meshes under `parent`, and returns the one material they share.
func finish(parent: Node3D, light: Texture2D = null, quality := -1) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = Dress.shader("city", town)
	for t: Array in [["noise_tex", "noise"], ["rock_n", "rock_normal"], ["slab_a", "slab_albedo"]]:
		sm.set_shader_parameter(t[0], Scenery.tex(t[1]))
	sm.set_shader_parameter("lamp_tex", light)
	for key: Vector3i in bufs:
		var b: Buf = bufs[key]
		if b.i.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b.v
		arr[Mesh.ARRAY_NORMAL] = b.n
		arr[Mesh.ARRAY_COLOR] = b.c
		arr[Mesh.ARRAY_TEX_UV] = b.uv
		arr[Mesh.ARRAY_CUSTOM0] = b.a
		arr[Mesh.ARRAY_CUSTOM1] = b.b
		arr[Mesh.ARRAY_INDEX] = b.i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		_meshes.append([m, key.z == 1])
	bufs.clear()
	for t in _meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = t[0]
		mi.material_override = sm
		if t[1] and quality >= 0:
			mi.visibility_range_end = 95.0
			if quality == 0:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	return sm
