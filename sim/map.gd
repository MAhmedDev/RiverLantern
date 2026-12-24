class_name GameMap extends RefCounted
## Static battlefield: walkability grid, lanes, reeds, vision rays and pathfinding.
## The map is mirrored left/right, so both teams have identical distances to everything.

const W := 160
const H := 100
const CENTER_X := 80.0

const LANE_NAMES := ["Ridge Road", "Causeway", "Marsh Walk"]
const FOUNTAIN := [Vector2(6, 50), Vector2(154, 50)]
const CORE := [Vector2(16, 50), Vector2(144, 50)]
const MIRE_PIT := Vector2(80, 70)
const KING_PIT := Vector2(80, 30)

const CAMPS_WEST := [Vector2(44, 27), Vector2(59, 35), Vector2(35, 38), Vector2(44, 73), Vector2(59, 65), Vector2(35, 62)]
const LANTERNS := [Vector2(80, 41), Vector2(80, 59), Vector2(51, 38), Vector2(51, 62), Vector2(109, 38), Vector2(109, 62)]
const REEDS_WEST := [Vector2(56, 9.5), Vector2(70, 8.5), Vector2(56, 91.5), Vector2(70, 92.5), Vector2(48, 43), Vector2(48, 57), Vector2(66, 46), Vector2(66, 54), Vector2(71, 27), Vector2(71, 73)]
const REEDS_MID := [Vector2(80, 20), Vector2(80, 80)]

var walk := PackedByteArray()
var reeds := PackedByteArray()
var water := PackedByteArray()
var road := PackedByteArray()
var nearest := PackedInt32Array()
var lanes: Array[PackedVector2Array] = []
var lane_cum: Array[PackedFloat32Array] = []
var lane_len := PackedFloat32Array()
var astar: Array[AStarGrid2D] = []
## Enemy structure circles each team should route around: danger[team] = [[pos, range], ...]
var danger: Array = [[], []]

func _init() -> void:
	_make_lanes()
	_paint()
	_make_nearest()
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
	discs.append([MIRE_PIT, 8.0])
	discs.append([KING_PIT, 8.0])
	for team in 2:
		discs.append([Vector2(14, 50) if team == 0 else Vector2(146, 50), 17.0])
	for y in H:
		for x in W:
			var p := Vector2(x + 0.5, y + 0.5)
			var i := y * W + x
			if x < 2 or y < 4 or x >= W - 2 or y >= H - 4:
				continue
			# A little wobble keeps the walls from looking ruler-straight; mirrored so it stays fair.
			var mx := minf(p.x, W - p.x)
			var wob := 0.5 * sin(mx * 0.9 + p.y * 0.35) + 0.4 * sin(p.y * 1.1 - mx * 0.4)
			for s: Array in segs:
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1]))
				if d < s[2] + wob * 0.6:
					walk[i] = 1
					if s[3] == 1 and d < 3.4 + wob * 0.4:
						road[i] = 1
					elif s[3] == 2 and d < 3.6 + wob * 0.5:
						water[i] = 1
			for d2: Array in discs:
				if p.distance_to(d2[0]) < d2[1] + wob * 0.6:
					walk[i] = 1
			for pit: Vector2 in [MIRE_PIT, KING_PIT]:
				if p.distance_to(pit) < 6.0 + wob:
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

func clamp_walk(p: Vector2) -> Vector2:
	var i := cell(p)
	if walk[i] == 1:
		return p.clamp(Vector2(0.1, 0.1), Vector2(W - 0.1, H - 0.1))
	var n := nearest[i]
	@warning_ignore("integer_division")
	return Vector2(n % W + 0.5, n / W + 0.5)

## True when no wall lies between a and b (used for sight and straight-line walking).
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
	b = clamp_walk(b)
	a = clamp_walk(a)
	if clear_line(a, b) and not (avoid and crosses_danger(team, a, b)):
		return PackedVector2Array([b])
	var raw := astar[clampi(team, 0, 1)].get_point_path(Vector2i(a), Vector2i(b), true)
	if raw.is_empty():
		return PackedVector2Array([b])
	raw[raw.size() - 1] = b
	# String-pull: skip every waypoint that a straight walk can bypass.
	var out := PackedVector2Array()
	var cur := a
	var i := 0
	while i < raw.size():
		var j := mini(i + 14, raw.size() - 1)
		while j > i:
			if clear_line(cur, raw[j]) and not (avoid and crosses_danger(team, cur, raw[j])):
				break
			j -= 1
		cur = raw[j]
		out.append(cur)
		i = j + 1
	return out

func lane_point(lane: int, s: float) -> Vector2:
	var cum := lane_cum[lane]
	var pts := lanes[lane]
	s = clampf(s, 0.0, lane_len[lane])
	for i in range(1, cum.size()):
		if s <= cum[i]:
			return pts[i - 1].lerp(pts[i], (s - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]))
	return pts[pts.size() - 1]

## Distance along the lane (0 = Dawn core, lane_len = Dusk core) of the point closest to p.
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
