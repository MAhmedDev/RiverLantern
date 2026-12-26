class_name GameMap extends RefCounted
## Static battlefield: walkability grid, lanes, reeds, vision rays and pathfinding.
## The map is mirrored left/right, so both teams have identical distances to everything.

const W := 160
const H := 100
const CENTER_X := 80.0
const BODY := 0.32       # how far feet keep from a wall
const PLINTH := 0.2      # and how much of the pavement along a house belongs to its pots and lamps
const FINE := 4          # samples per unit in the wall-distance table
const NOTCH := 24.0      # steps per unit of distance stored in that table
const CARRY := 2.5       # the furthest a leap is carried on so that it clears a wall

## The city, and its places as Towns.DB has them; pairs are [west, east].
var town := "naples"
var lane_names: Array
var fountain: Array[Vector2] = []
var core: Array[Vector2] = []
var siren_pit: Vector2
var mountain_pit: Vector2
var camps_west: Array
var cafes: Array
var reeds_west: Array
var reeds_mid: Array
var bridges: Array
var lotto_spots: Array
var basket_houses: Array
var coat_spots: Array      # on the west half; the east half mirrors them
var order_spots: Array

var walk := PackedByteArray()
var reeds := PackedByteArray()
var water := PackedByteArray()
var road := PackedByteArray()
var street := PackedByteArray()        # as `walk`, without the pavement
var nearest := PackedInt32Array()
var nearest_street := PackedInt32Array()
const WADE := 0.75                    # wading through water: this share of the usual speed
var deep := PackedByteArray()         # per cell: 1 where one wades
var taxi_ways: Array[Curve2D] = []
var gap := PackedFloat32Array()    # per cell: distance from its middle to the nearest wall; negative inside walls
var fine := PackedByteArray()      # the same, sampled 4 times per unit, 128 = the wall's face
var lanes: Array[PackedVector2Array] = []
var lane_cum: Array[PackedFloat32Array] = []
var lane_len := PackedFloat32Array()
var shortcuts: Array[Curve2D] = []
var astar: Array[AStarGrid2D] = []
## Enemy structure circles each team should route around: danger[team] = [[pos, range], ...]
var danger: Array = [[], []]

func _init(town_ := "naples") -> void:
	town = town_
	var d: Dictionary = Towns.DB[town]
	lane_names = d.lane_names
	fountain = [d.fountain, mirror(d.fountain)]
	core = [d.core, mirror(d.core)]
	siren_pit = d.siren_pit
	mountain_pit = d.mountain_pit
	camps_west = d.camps
	cafes = d.cafes
	reeds_west = d.reeds
	reeds_mid = d.reeds_mid
	bridges = d.bridges
	lotto_spots = d.lotto
	basket_houses = d.baskets
	coat_spots = d.coats
	order_spots = d.orders
	_make_lanes(d.lanes)
	_make_shortcuts(d.shortcut)
	_make_taxi_ways(d.taxis)
	_paint(d)
	_make_deep(d.isle)
	_open_pavement(not d.isle.is_empty())
	nearest = _nearest_of(walk)
	nearest_street = _nearest_of(street)
	_make_gap()
	for team in 2:
		var g := AStarGrid2D.new()
		g.region = Rect2i(0, 0, W, H)
		g.cell_size = Vector2.ONE
		g.offset = Vector2(0.5, 0.5)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.update()
		for y in H:
			for x in W:
				if walk[y * W + x] == 0:
					g.set_point_solid(Vector2i(x, y), true)
				elif deep[y * W + x] == 1:
					g.set_point_weight_scale(Vector2i(x, y), 1.0 / WADE)
		astar.append(g)

var _gather := {}

## Where a team waits for the others before it takes a boss: ten metres toward home, or if that is on the wrong side of water or a wall,
## the last open spot on the way there.
func gather(pit: Vector2, team: int) -> Vector2:
	var key := [pit, team]
	if not _gather.has(key):
		var p := pit + Vector2(-10.0 if team == 0 else 10.0, 0.0)
		var way := find_path(0, settle(p), settle(pit))
		var long := 0.0
		for i in range(1, way.size()):
			long += way[i].distance_to(way[i - 1])
		if long > 16.0:
			way = find_path(0, core[team], settle(pit))
			var left := 10.0
			for i in range(way.size() - 1, 0, -1):
				var d := way[i].distance_to(way[i - 1])
				p = way[i].move_toward(way[i - 1], left)
				left -= d
				if left <= 0.0:
					break
		_gather[key] = p
	return _gather[key]

static func mirror(p: Vector2) -> Vector2:
	return Vector2(W - p.x, p.y)

func _make_shortcuts(line: Array) -> void:
	for side in 2:
		var c := Curve2D.new()
		c.bake_interval = 0.4
		for i in line.size():
			var way: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) * 0.16
			var bend := way.limit_length(2.0)
			c.add_point(line[i] if side == 0 else mirror(line[i]), -bend * Vector2(1 - 2 * side, 1), bend * Vector2(1 - 2 * side, 1))
		shortcuts.append(c)

## The water taxis, each from end 0 to end 1, always on open water.
func _make_taxi_ways(ways: Array) -> void:
	for line in ways.size():
		var pts := PackedVector2Array(ways[line])
		var c := Curve2D.new()
		c.bake_interval = 0.4
		for i in pts.size():
			var bend := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.16
			c.add_point(pts[i], -bend, bend)
		taxi_ways.append(c)

## Where a boat floats: open water, a little off the banks and clear of the coffee bars, Parthenope's rock and the hungry customers.
## Its number is the water it belongs to (a boat never passes under a bridge, and two boats may share a river); 0 is no place for a boat.
var afloat := PackedByteArray()
var _pool := PackedInt32Array()                   # per boat: the number of its water
var _berths: Array[PackedVector2Array] = []       # per boat: the middle of every cell of it
var _sea: AStarGrid2D             # any ground, with the water quick: finds the bank to land at
var _lake: AStarGrid2D            # only where a boat floats

func _make_afloat() -> void:
	afloat.resize(W * H)
	var open := PackedByteArray()
	open.resize(W * H)
	for i in range(W + 1, W * H - W - 1):
		if deep[i] == 1 and deep[i - 1] == 1 and deep[i + 1] == 1 and deep[i - W] == 1 and deep[i + W] == 1:
			var p := _middle(i)
			open[i] = 1
			for c: Vector2 in cafes:
				if p.distance_to(c) < 2.2:
					open[i] = 0
			for c: Vector2 in order_spots:
				if p.distance_to(c) < 2.0:
					open[i] = 0
			if p.distance_to(siren_pit) < 2.6:
				open[i] = 0
	for c in taxi_ways:                    # the old way of each boat is good water, also where it is narrow
		for k in int(c.get_baked_length() / 0.2):
			open[cell(c.sample_baked(k * 0.2))] = 1
	var pools := 0
	for c in taxi_ways:
		var home := cell(c.sample_baked(0.0))
		var todo := [home]
		if afloat[home] == 0:
			pools += 1
		while not todo.is_empty():
			var i: int = todo.pop_back()
			if open[i] == 0 or afloat[i] != 0:
				continue
			afloat[i] = pools
			for k: int in [i - 1, i + 1, i - W, i + W]:
				if k >= 0 and k < W * H:
					todo.append(k)
		_pool.append(afloat[home])
	for n in _pool:
		var all := PackedVector2Array()
		for i in W * H:
			if afloat[i] == n:
				all.append(_middle(i))
		_berths.append(all)
	_sea = AStarGrid2D.new()
	_lake = AStarGrid2D.new()
	for g: AStarGrid2D in [_sea, _lake]:
		g.region = Rect2i(0, 0, W, H)
		g.cell_size = Vector2.ONE
		g.offset = Vector2(0.5, 0.5)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.update()
	var slow := World.TAXI_PACE / 3.4       # what walking costs next to sailing
	for i in W * H:
		@warning_ignore("integer_division")
		var at := Vector2i(i % W, i / W)
		if afloat[i] == 0:
			_lake.set_point_solid(at, true)
			if walk[i] == 0:
				_sea.set_point_solid(at, true)
			else:
				_sea.set_point_weight_scale(at, slow / WADE if deep[i] == 1 else slow)

func floats(p: Vector2, line: int) -> bool:
	if afloat.is_empty():
		_make_afloat()
	return afloat[cell(p)] == _pool[line]

## The nearest spot to p where this boat floats.
func mooring(p: Vector2, line: int) -> Vector2:
	if floats(p, line):
		return p
	var best := p
	var bd := INF
	for c in _berths[line]:
		var d := c.distance_squared_to(p)
		if d < bd:
			bd = d
			best = c
	return best

## The way a boat takes from a towards p, and whether its passenger gets out at the end of it. On the water it goes to p itself.
## Anywhere else it goes to the bank from where p is reached soonest, all the walking counted.
func sail(line: int, a: Vector2, p: Vector2) -> Dictionary:
	p = settle(p)
	var to := mooring(p, line)
	var land := not floats(p, line) and not (wading(p) and to.distance_to(p) < 3.0)
	if land:
		var raw := _sea.get_point_path(Vector2i(a), Vector2i(p), true)
		for k in range(raw.size() - 1, -1, -1):
			if floats(raw[k], line):
				to = raw[k]
				break
	var way := PackedVector2Array()
	var pts := _lake.get_point_path(Vector2i(a), Vector2i(to), true)
	if pts.is_empty():
		return {"way": way, "land": land}
	pts[pts.size() - 1] = to
	var at := a
	var i := 0
	while i < pts.size():                   # as straight as the water allows
		var j := pts.size() - 1
		while j > i and not _clear_water(at, pts[j], line):
			j -= 1
		at = pts[j]
		way.append(at)
		i = j + 1
	return {"way": way, "land": land}

func _clear_water(a: Vector2, b: Vector2, line: int) -> bool:
	var n := ceili(a.distance_to(b) / 0.25)
	for i in n:
		if not floats(a.lerp(b, float(i + 1) / n), line):
			return false
	return true

func _make_lanes(half: Array) -> void:
	for h: Array in half:
		var pts := PackedVector2Array(h)
		for i in range(h.size() - 1, -1, -1):
			pts.append(mirror(h[i]))
		var cum := PackedFloat32Array([0.0])
		for i in range(1, pts.size()):
			cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
		lanes.append(pts)
		lane_cum.append(cum)
		lane_len.append(cum[cum.size() - 1])

func _paint(d: Dictionary) -> void:
	walk.resize(W * H)
	reeds.resize(W * H)
	water.resize(W * H)
	road.resize(W * H)
	var segs: Array = []
	for l in 3:
		for i in lanes[l].size() - 1:
			segs.append([lanes[l][i], lanes[l][i + 1], 5.0, 1])
	for tr: Array in d.trails:
		for flip_y in (2 if d.flip else 1):
			for flip_x in 2:
				var a: Vector2 = tr[0]
				var b: Vector2 = tr[1]
				if flip_y == 1:
					a.y = H - a.y
					b.y = H - b.y
				if flip_x == 1:
					a = mirror(a)
					b = mirror(b)
				segs.append([a, b, tr[2], 0])
	for r: Array in d.rivers:
		for i in r[0].size() - 1:
			segs.append([r[0][i], r[0][i + 1], r[1], 2, r[2]])
	var discs: Array = []
	for c: Vector2 in camps_west:
		discs.append([c, d.camp_room])
		discs.append([mirror(c), d.camp_room])
	discs.append([siren_pit, d.pit_room[0]])
	discs.append([mountain_pit, d.pit_room[1]])
	discs.append(d.base)
	discs.append([mirror(d.base[0]), d.base[1]])
	for y: Array in d.yards:
		discs.append(y)
		discs.append([mirror(y[0]), y[1]])
	# A little wobble keeps the walls from looking ruler-straight; mirrored so it stays fair.
	var wobble := PackedFloat32Array()
	wobble.resize(W * H)
	for y in H:
		for x in W:
			var mx := minf(x + 0.5, W - x - 0.5)
			wobble[y * W + x] = 0.5 * sin(mx * 0.9 + (y + 0.5) * 0.35) + 0.4 * sin((y + 0.5) * 1.1 - mx * 0.4)
	for s: Array in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		for i in _cells_near(a.min(b), a.max(b), float(s[2]) + 1.0):
			var p := _middle(i)
			var wob := wobble[i]
			var off := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if off < s[2] + wob * 0.6:
				walk[i] = 1
				if s[3] == 1 and off < 3.4 + wob * 0.4:
					road[i] = 1
				elif s[3] == 2 and off < s[4] + wob * 0.5:
					water[i] = 1
	for d2: Array in discs:
		for i in _cells_near(d2[0], d2[0], float(d2[1]) + 1.0):
			if _middle(i).distance_to(d2[0]) < d2[1] + wobble[i] * 0.6:
				walk[i] = 1
	for pool: Array in d.pools:
		for i in _cells_near(pool[0], pool[0], pool[1] + 1.0):
			if _middle(i).distance_to(pool[0]) < pool[1] + wobble[i]:
				water[i] = 1
	for i in W * H:
		if road[i] == 1:
			water[i] = 0
	var rid := 1
	var all_reeds: Array = reeds_mid.duplicate()
	for r: Vector2 in reeds_west:
		all_reeds.append(r)
		all_reeds.append(mirror(r))
	for r: Vector2 in all_reeds:
		for y in range(int(r.y) - 3, int(r.y) + 4):
			for x in range(int(r.x) - 4, int(r.x) + 5):
				if x < 0 or y < 0 or x >= W or y >= H:
					continue
				var q := (Vector2(x + 0.5, y + 0.5) - r) / Vector2(3.0, 1.9)
				if q.length() < 1.0 and walk[y * W + x] == 1:
					reeds[y * W + x] = rid
		rid += 1

static func _middle(i: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2(i % W + 0.5, i / W + 0.5)

## Cells inside the playable border whose middle may lie within `r` of the box from lo to hi.
static func _cells_near(lo: Vector2, hi: Vector2, r: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in range(maxi(4, int(lo.y - r) - 1), mini(H - 4, int(hi.y + r) + 2)):
		for x in range(maxi(2, int(lo.x - r) - 1), mini(W - 2, int(hi.x + r) + 2)):
			out.append(y * W + x)
	return out

## The pavement: the first metre beside every street, where no house ever stands. The city is laid out along the streets (`street`),
## but feet and eyes go by `walk`, which ends at the house fronts. The same on both halves, because the streets are.
func _open_pavement(isle: bool) -> void:
	street = walk.duplicate()
	for y in range(5, 94):
		for x in range(4, W - 4):
			var i := y * W + x
			var p := _middle(i)
			if street[i] == 1 or water[i] == 1 or isle and p.distance_to(mountain_pit) < 10.0 or bridges.any(func(b: Array) -> bool: return absf(p.x - b[0].x) < 7.0 and (b[0].y < 20.0 and p.y < b[0].y - 2.0 or b[0].y > 80.0 and p.y > b[0].y + 2.0)):
				continue
			for j: int in [i - 1, i + 1, i - W, i + W]:
				if street[j] == 1 and water[j] == 0:
					walk[i] = 1
					break

func on_street(p: Vector2) -> bool:
	return street[cell(p)] == 1

## Measures how far every spot is from the nearest wall, which gives smooth walls to slide along.
func _make_gap() -> void:
	gap = _gap_of(walk)
	var kerb := _gap_of(street)
	for i in W * H:
		gap[i] = maxf(kerb[i], gap[i] - PLINTH)
	var bytes := PackedByteArray()
	bytes.resize(W * H)
	for i in W * H:
		bytes[i] = clampi(roundi(128.0 + gap[i] * NOTCH), 0, 255)
	var img := Image.create_from_data(W, H, false, Image.FORMAT_L8, bytes)
	img.resize(W * FINE, H * FINE, Image.INTERPOLATE_BILINEAR)
	fine = img.get_data()

func _gap_of(mask: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(W * H)
	for side in 2:
		# Two sweeps hand each cell the offset to the closest cell of the other kind.
		var off := PackedVector2Array()
		off.resize(W * H)
		for i in W * H:
			off[i] = Vector2.ZERO if mask[i] == side else Vector2(99, 99)
		for back in 2:
			var s := 1 if back == 0 else -1
			for y0 in H:
				var y := y0 if back == 0 else H - 1 - y0
				for x0 in W:
					var x := x0 if back == 0 else W - 1 - x0
					var i := y * W + x
					var best := off[i]
					if best == Vector2.ZERO:
						continue
					var bd := _box(best)
					for o: Vector2i in [Vector2i(-s, 0), Vector2i(-s, -s), Vector2i(0, -s), Vector2i(s, -s)]:
						var nx := x + o.x
						var ny := y + o.y
						if nx < 0 or ny < 0 or nx >= W or ny >= H:
							continue
						var c := off[ny * W + nx] + Vector2(o)
						var d := _box(c)
						if d < bd:
							bd = d
							best = c
					off[i] = best
		for i in W * H:
			if mask[i] != side:
				out[i] = sqrt(_box(off[i])) * (1.0 if side == 0 else -1.0)
	return out

## Squared distance from the middle of a cell to the box of the cell `o` cells away.
static func _box(o: Vector2) -> float:
	var x := maxf(0.0, absf(o.x) - 0.5)
	var y := maxf(0.0, absf(o.y) - 0.5)
	return x * x + y * y

## For every cell, the closest one that is in `mask`.
func _nearest_of(mask: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(W * H)
	out.fill(-1)
	var queue := PackedInt32Array()
	for i in W * H:
		if mask[i] == 1:
			out[i] = i
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var x := i % W
		@warning_ignore("integer_division")
		var y := i / W
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx := x + o.x
			var ny := y + o.y
			if nx >= 0 and ny >= 0 and nx < W and ny < H and out[ny * W + nx] == -1:
				out[ny * W + nx] = out[i]
				queue.append(ny * W + nx)
	return out

func cell(p: Vector2) -> int:
	return clampi(int(p.y), 0, H - 1) * W + clampi(int(p.x), 0, W - 1)

## Water to wade through: every river and pool, but not the bridges and their steps, nor an island in a pool with the water all round it.
func _make_deep(isle: Array) -> void:
	deep.resize(W * H)
	for i in W * H:
		var p := _middle(i)
		var wet := walk[i] == 1 and water[i] == 1
		if isle:
			var far := p.distance_to(isle[0])
			wet = far > isle[1] and (wet or walk[i] == 1 and far < isle[2])
		for b: Array in bridges:
			var q: Vector2 = p - b[0]
			if absf(q.cross(b[1])) < 2.5 and absf(q.dot(b[1])) <= 4.6:
				wet = false
		deep[i] = 1 if wet else 0
		if wet:
			_wet = _wet.expand(p) if _wet.size.x >= 0.0 else Rect2(p, Vector2.ZERO)
	_wet = _wet.grow(1.0)

var _wet := Rect2(0, 0, -1, -1)      # a box round everything that is under water

func wading(p: Vector2) -> bool:
	return deep[cell(p)] == 1

## How much of the straight way from a to b leads through water.
func wet_way(a: Vector2, b: Vector2) -> float:
	if maxf(a.x, b.x) < _wet.position.x or minf(a.x, b.x) > _wet.end.x or maxf(a.y, b.y) < _wet.position.y or minf(a.y, b.y) > _wet.end.y:
		return 0.0
	var l := a.distance_to(b)
	var n := ceili(l / 0.6)
	var wet := 0
	for i in n:
		wet += deep[cell(a.lerp(b, (i + 0.5) / n))]
	return l * wet / maxf(1.0, n)

## What a way costs, in metres of dry street.
func toil(a: Vector2, path: PackedVector2Array) -> float:
	var sum := 0.0
	for p in path:
		sum += a.distance_to(p) + wet_way(a, p) * (1.0 / WADE - 1.0)
		a = p
	return sum

func walkable(p: Vector2) -> bool:
	return walk[cell(p)] == 1

func reed_at(p: Vector2) -> int:
	return reeds[cell(p)]

## Distance from p to the nearest wall; negative inside one.
func room(p: Vector2) -> float:
	var x := clampf(p.x - 0.5, 0.0, W - 1.001)
	var y := clampf(p.y - 0.5, 0.0, H - 1.001)
	var ix := int(x)
	var iy := int(y)
	var i := iy * W + ix
	var tx := x - ix
	return lerpf(lerpf(gap[i], gap[i + 1], tx), lerpf(gap[i + W], gap[i + W + 1], tx), y - iy)

## The direction straight away from the nearest wall.
func away(p: Vector2) -> Vector2:
	return Vector2(room(p + Vector2(0.4, 0)) - room(p - Vector2(0.4, 0)), room(p + Vector2(0, 0.4)) - room(p - Vector2(0, 0.4))).normalized()

## The closest spot to p where a body fits. Moving to settle(p + step) slides smoothly along walls.
func settle(p: Vector2, r := BODY) -> Vector2:
	p = p.clamp(Vector2(1, 1), Vector2(W - 1.1, H - 1.1))
	if fine[int(p.y * FINE) * W * FINE + int(p.x * FINE)] > 128 + int((r + 0.25) * NOTCH):
		return p
	for i in 5:
		var g := room(p)
		if g >= r - 0.01:
			return p
		p += away(p) * minf(1.5, r - g)
	if room(p) > 0.05 and walk[cell(p)] == 1:
		return p
	return _middle(nearest[cell(p)])

func clamp_walk(p: Vector2) -> Vector2:
	return settle(p)

## True when a body can walk straight from a to b without brushing a wall.
func walk_line(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return true
	d /= l
	var need := 128 + int((BODY - 0.05) * NOTCH)
	# Whoever stands squeezed against a wall may still walk out of (or into) that spot.
	var out_of := 0.8 if room(a) < BODY else 0.0
	var into := l - (0.8 if room(b) < BODY else 0.0)
	var s := 0.0
	while s < l:
		var free := fine[int((a.y + d.y * s) * FINE) * W * FINE + int((a.x + d.x * s) * FINE)] - need
		if free < 0 and ((s > out_of and s < into) or free + need < 128):
			return false
		s += maxf(0.2, free / NOTCH)      # nothing is closer than this, so nothing can be missed
	return true

## Leaps (dashes and blinks). One that ends on open ground clears whatever is in between. One that ends inside a wall
## carries on across if it got past the middle; otherwise it stays on this side. Returns the length of a leap that
## clears walls, or -1 for one that keeps to the ground and slides along them.
func hop(from: Vector2, dir: Vector2, dist: float) -> float:
	if _fits(from + dir * dist):
		return dist
	var near := dist
	while near > 0.0 and not _fits(from + dir * near):
		near -= 0.1
	var far := dist
	while far <= dist + CARRY and not _fits(from + dir * far):
		far += 0.1
	if far - dist <= minf(CARRY, dist - near):
		return far
	# Not across. It may still have cleared an earlier, thinner wall on the way.
	return -1.0 if near <= 0.0 or walk_line(from, from + dir * near) else near

func _fits(p: Vector2) -> bool:
	return p.x > 1.0 and p.y > 1.0 and p.x < W - 1.0 and p.y < H - 1.0 and room(p) >= BODY - 0.05

## Where a leap ends.
func landing(from: Vector2, dir: Vector2, dist: float) -> Vector2:
	var over := hop(from, dir, dist)
	if over >= 0.0:
		return settle(from + dir * over)
	var n := ceili(dist / 0.5)
	for i in n:
		var q := settle(from + dir * dist / n)
		if q.distance_to(from) < 0.25 * dist / n:
			break
		from = q
	return from

## True when no wall lies between a and b (used for sight).
func clear_line(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(ceilf(maxf(absf(d.x), absf(d.y)) * 1.5))
	if n <= 1:
		return walk[cell(b)] == 1
	var s := d / n
	var p := a
	for i in n:
		p += s
		if walk[int(p.y) * W + int(p.x)] == 0:
			return false
	return true

func crosses_danger(team: int, a: Vector2, b: Vector2) -> bool:
	for d: Array in danger[team]:
		var c: Vector2 = d[0]
		if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) < d[1]:
			return true
	return false

## Marks cells near enemy towers as expensive so routes bend around them.
func set_danger(team: int, circles: Array) -> void:
	danger[team] = circles
	var g := astar[team]
	g.fill_weight_scale_region(Rect2i(0, 0, W, H), 1.0)
	for c: Array in circles:
		var p: Vector2 = c[0]
		var r: float = c[1]
		for y in range(maxi(0, int(p.y - r)), mini(H, int(p.y + r) + 1)):
			for x in range(maxi(0, int(p.x - r)), mini(W, int(p.x + r) + 1)):
				if p.distance_to(Vector2(x + 0.5, y + 0.5)) < r:
					g.set_point_weight_scale(Vector2i(x, y), 7.0)

func find_path(team: int, a: Vector2, b: Vector2, avoid := false) -> PackedVector2Array:
	b = settle(b)
	a = settle(a)
	var direct := _open(team, a, b, avoid)
	if direct and wet_way(a, b) < 3.0:
		return PackedVector2Array([b])
	var raw := astar[clampi(team, 0, 1)].get_point_path(Vector2i(a), Vector2i(b), true)
	if raw.is_empty():
		return PackedVector2Array([b])
	raw[raw.size() - 1] = b
	var soaked := PackedFloat32Array([0.0])      # water crossed so far, so that a short cut never leads through more of it
	for k in range(1, raw.size()):
		soaked.append(soaked[k - 1] + wet_way(raw[k - 1], raw[k]))
	var at := 0.0
	# String-pull: skip every waypoint that a straight walk can bypass.
	var out := PackedVector2Array([a])
	var i := 0
	while i < raw.size():
		var from := out[out.size() - 1]
		var j := mini(i + 31, raw.size() - 1)
		if not _short_cut(team, from, raw[j], avoid, soaked[j] - at):
			var hidden := j
			j = i
			while hidden - j > 1:
				@warning_ignore("integer_division")
				var mid := (j + hidden) / 2
				if _short_cut(team, from, raw[mid], avoid, soaked[mid] - at):
					j = mid
				else:
					hidden = mid
		out.append(raw[j])
		at = soaked[j]
		i = j + 1
	# Then draw the string tight: slide each corner toward the straight line between its neighbours.
	for lap in 2:
		i = 1
		while i < out.size() - 1:
			var p := out[i - 1]
			var n := out[i + 1]
			var wet := wet_way(p, out[i]) + wet_way(out[i], n)
			if _short_cut(team, p, n, avoid, wet):
				out.remove_at(i)
				continue
			var from := out[i]
			var to := Geometry2D.get_closest_point_to_segment(from, p, n)
			var lo := 0.0
			var hi := 1.0
			for k in 4:
				var mid := (lo + hi) * 0.5
				var q := from.lerp(to, mid)
				if room(q) >= BODY and _open(team, p, q, avoid) and _open(team, q, n, avoid) and wet_way(p, q) + wet_way(q, n) <= wet + 0.6:
					lo = mid
				else:
					hi = mid
			out[i] = from.lerp(to, lo)
			i += 1
	out.remove_at(0)
	if direct and toil(a, PackedVector2Array([b])) <= toil(a, out) + 0.5:
		return PackedVector2Array([b])
	return out

func _short_cut(team: int, a: Vector2, b: Vector2, avoid: bool, wet: float) -> bool:
	return _open(team, a, b, avoid) and wet_way(a, b) <= wet + 0.8

func _open(team: int, a: Vector2, b: Vector2, avoid: bool) -> bool:
	return walk_line(a, b) and not (avoid and crosses_danger(team, a, b))

func lane_point(lane: int, s: float) -> Vector2:
	var cum := lane_cum[lane]
	var pts := lanes[lane]
	s = clampf(s, 0.0, lane_len[lane])
	for i in range(1, cum.size()):
		if s <= cum[i]:
			return pts[i - 1].lerp(pts[i], (s - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]))
	return pts[pts.size() - 1]

## Distance along the lane (0 = left core, lane_len = right core) of the point closest to p.
func lane_s(lane: int, p: Vector2) -> float:
	var pts := lanes[lane]
	var best := INF
	var bs := 0.0
	for i in pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		var d := p.distance_squared_to(q)
		if d < best:
			best = d
			bs = lane_cum[lane][i] + q.distance_to(pts[i])
	return bs

func lane_dist(lane: int, p: Vector2) -> float:
	return p.distance_to(lane_point(lane, lane_s(lane, p)))
