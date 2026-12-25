class_name GameMap extends RefCounted
## Static battlefield: walkability grid, lanes, reeds, vision rays and pathfinding.
## The map is mirrored left/right, so both teams have identical distances to everything.

const W := 160
const H := 100
const CENTER_X := 80.0
const BODY := 0.32       # how far feet keep from a wall
const FINE := 4          # samples per unit in the wall-distance table
const NOTCH := 24.0      # steps per unit of distance stored in that table
const CARRY := 2.5       # the furthest a leap is carried on so that it clears a wall

const LANE_NAMES := ["the Hundred Steps", "Spaccanapoli", "the Seafront"]
const FOUNTAIN := [Vector2(6, 50), Vector2(154, 50)]
const CORE := [Vector2(16, 50), Vector2(144, 50)]
const SIREN_PIT := Vector2(80, 70)
const MOUNTAIN_PIT := Vector2(80, 30)

const CAMPS_WEST := [Vector2(44, 27), Vector2(59, 35), Vector2(35, 38), Vector2(44, 73), Vector2(59, 65), Vector2(35, 62)]
const CAFES := [Vector2(80, 41), Vector2(80, 59), Vector2(51, 38), Vector2(51, 62), Vector2(109, 38), Vector2(109, 62)]
## The way scooters take through the west half, north to south and off the end of the quay. The east half mirrors it.
const SHORTCUT := [Vector2(63, 7), Vector2(63, 13), Vector2(60.5, 30), Vector2(58, 35.5), Vector2(53.8, 38.2), Vector2(51, 43), Vector2(50, 50), Vector2(51, 57), Vector2(53.8, 61.8), Vector2(58, 64.5), Vector2(60.5, 70), Vector2(63, 87), Vector2(63, 100)]
const REEDS_WEST := [Vector2(56, 9.5), Vector2(70, 8.5), Vector2(56, 91.5), Vector2(70, 92.5), Vector2(48, 43), Vector2(48, 57), Vector2(66, 46), Vector2(66, 54), Vector2(71, 27), Vector2(71, 73)]
const REEDS_MID := [Vector2(80, 20), Vector2(80, 80)]

var walk := PackedByteArray()
var reeds := PackedByteArray()
var water := PackedByteArray()
var road := PackedByteArray()
var nearest := PackedInt32Array()
var gap := PackedFloat32Array()    # per cell: distance from its middle to the nearest wall; negative inside walls
var fine := PackedByteArray()      # the same, sampled 4 times per unit, 128 = the wall's face
var lanes: Array[PackedVector2Array] = []
var lane_cum: Array[PackedFloat32Array] = []
var lane_len := PackedFloat32Array()
var shortcuts: Array[Curve2D] = []
var astar: Array[AStarGrid2D] = []
## Enemy structure circles each team should route around: danger[team] = [[pos, range], ...]
var danger: Array = [[], []]

func _init() -> void:
	_make_lanes()
	_make_shortcuts()
	_paint()
	_make_nearest()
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
		astar.append(g)

static func mirror(p: Vector2) -> Vector2:
	return Vector2(W - p.x, p.y)

func _make_shortcuts() -> void:
	for side in 2:
		var c := Curve2D.new()
		c.bake_interval = 0.4
		for i in SHORTCUT.size():
			var way: Vector2 = (SHORTCUT[mini(i + 1, SHORTCUT.size() - 1)] - SHORTCUT[maxi(i - 1, 0)]) * 0.16
			var bend := way.limit_length(2.0)
			c.add_point(SHORTCUT[i] if side == 0 else mirror(SHORTCUT[i]), -bend * Vector2(1 - 2 * side, 1), bend * Vector2(1 - 2 * side, 1))
		shortcuts.append(c)

func _make_lanes() -> void:
	var half := [
		[Vector2(16, 50), Vector2(20, 33), Vector2(27, 21), Vector2(40, 14), Vector2(60, 12)],
		[Vector2(16, 50), Vector2(45, 50)],
		[Vector2(16, 50), Vector2(20, 67), Vector2(27, 79), Vector2(40, 86), Vector2(60, 88)],
	]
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

func _paint() -> void:
	walk.resize(W * H)
	reeds.resize(W * H)
	water.resize(W * H)
	road.resize(W * H)
	var segs: Array = []
	for l in 3:
		for i in lanes[l].size() - 1:
			segs.append([lanes[l][i], lanes[l][i + 1], 5.0, 1])
	var trails := [
		[Vector2(24, 38), Vector2(35, 38), 2.6], [Vector2(35, 38), Vector2(44, 27), 2.4],
		[Vector2(44, 27), Vector2(45, 14), 2.2], [Vector2(35, 38), Vector2(51, 38), 2.2],
		[Vector2(51, 38), Vector2(50, 50), 2.4], [Vector2(51, 38), Vector2(59, 35), 2.4],
		[Vector2(44, 27), Vector2(59, 35), 2.0], [Vector2(59, 35), Vector2(76, 31), 2.6],
		[Vector2(59, 35), Vector2(63, 13), 2.2], [Vector2(59, 35), Vector2(68, 50), 2.2],
	]
	for tr: Array in trails:
		for flip_y in 2:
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
	segs.append([Vector2(80, 12), Vector2(80, 88), 4.2, 2])
	var discs: Array = []
	for c: Vector2 in CAMPS_WEST:
		discs.append([c, 4.2])
		discs.append([mirror(c), 4.2])
	discs.append([SIREN_PIT, 8.0])
	discs.append([MOUNTAIN_PIT, 8.0])
	for team in 2:
		discs.append([Vector2(14, 50) if team == 0 else Vector2(146, 50), 17.0])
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
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if d < s[2] + wob * 0.6:
				walk[i] = 1
				if s[3] == 1 and d < 3.4 + wob * 0.4:
					road[i] = 1
				elif s[3] == 2 and d < 3.6 + wob * 0.5:
					water[i] = 1
	for d2: Array in discs:
		for i in _cells_near(d2[0], d2[0], float(d2[1]) + 1.0):
			if _middle(i).distance_to(d2[0]) < d2[1] + wobble[i] * 0.6:
				walk[i] = 1
	for pit: Vector2 in [SIREN_PIT, MOUNTAIN_PIT]:
		for i in _cells_near(pit, pit, 7.0):
			if _middle(i).distance_to(pit) < 6.0 + wobble[i]:
				water[i] = 1
	for i in W * H:
		if road[i] == 1:
			water[i] = 0
	var rid := 1
	var all_reeds: Array = REEDS_MID.duplicate()
	for r: Vector2 in REEDS_WEST:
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

## Measures how far every spot is from the nearest wall, which gives smooth walls to slide along.
func _make_gap() -> void:
	gap.resize(W * H)
	for side in 2:
		# Two sweeps hand each cell the offset to the closest cell of the other kind.
		var off := PackedVector2Array()
		off.resize(W * H)
		for i in W * H:
			off[i] = Vector2.ZERO if walk[i] == side else Vector2(99, 99)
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
			if walk[i] != side:
				gap[i] = sqrt(_box(off[i])) * (1.0 if side == 0 else -1.0)
	var bytes := PackedByteArray()
	bytes.resize(W * H)
	for i in W * H:
		bytes[i] = clampi(roundi(128.0 + gap[i] * NOTCH), 0, 255)
	var img := Image.create_from_data(W, H, false, Image.FORMAT_L8, bytes)
	img.resize(W * FINE, H * FINE, Image.INTERPOLATE_BILINEAR)
	fine = img.get_data()

## Squared distance from the middle of a cell to the box of the cell `o` cells away.
static func _box(o: Vector2) -> float:
	var x := maxf(0.0, absf(o.x) - 0.5)
	var y := maxf(0.0, absf(o.y) - 0.5)
	return x * x + y * y

func _make_nearest() -> void:
	nearest.resize(W * H)
	nearest.fill(-1)
	var queue := PackedInt32Array()
	for i in W * H:
		if walk[i] == 1:
			nearest[i] = i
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
			if nx >= 0 and ny >= 0 and nx < W and ny < H and nearest[ny * W + nx] == -1:
				nearest[ny * W + nx] = nearest[i]
				queue.append(ny * W + nx)

func cell(p: Vector2) -> int:
	return clampi(int(p.y), 0, H - 1) * W + clampi(int(p.x), 0, W - 1)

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
	if _open(team, a, b, avoid):
		return PackedVector2Array([b])
	var raw := astar[clampi(team, 0, 1)].get_point_path(Vector2i(a), Vector2i(b), true)
	if raw.is_empty():
		return PackedVector2Array([b])
	raw[raw.size() - 1] = b
	# String-pull: skip every waypoint that a straight walk can bypass.
	var out := PackedVector2Array([a])
	var i := 0
	while i < raw.size():
		var from := out[out.size() - 1]
		var j := mini(i + 31, raw.size() - 1)
		if not _open(team, from, raw[j], avoid):
			var hidden := j
			j = i
			while hidden - j > 1:
				@warning_ignore("integer_division")
				var mid := (j + hidden) / 2
				if _open(team, from, raw[mid], avoid):
					j = mid
				else:
					hidden = mid
		out.append(raw[j])
		i = j + 1
	# Then draw the string tight: slide each corner toward the straight line between its neighbours.
	for lap in 2:
		i = 1
		while i < out.size() - 1:
			var p := out[i - 1]
			var n := out[i + 1]
			if _open(team, p, n, avoid):
				out.remove_at(i)
				continue
			var from := out[i]
			var to := Geometry2D.get_closest_point_to_segment(from, p, n)
			var lo := 0.0
			var hi := 1.0
			for k in 4:
				var mid := (lo + hi) * 0.5
				var q := from.lerp(to, mid)
				if room(q) >= BODY and _open(team, p, q, avoid) and _open(team, q, n, avoid):
					lo = mid
				else:
					hi = mid
			out[i] = from.lerp(to, lo)
			i += 1
	out.remove_at(0)
	return out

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
