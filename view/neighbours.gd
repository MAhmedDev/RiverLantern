class_name Neighbours extends Node3D
## People who live here: card players at the cafe tables, and somebody sweeping, playing or shouting on the corners. They stand on
## the pavements, where no hero can walk, and only cheer at what the player can see for themselves.
const STANDING := 20
const NEAR := 26.0             # only those this close to the middle of the picture are kept moving
var game: MatchView
var folk: Array[Dictionary] = []        # {at, kind, node, seed, cheer: when they were last given a reason}

func _ready() -> void:
	var city := game.scenery.city
	for i in city.tables.size():
		var p: Vector2 = city.tables[i]
		if i % 2 == 0 and _in_town(p):
			for side: float in [-1.0, 1.0]:
				_add("player", p + Vector2(0.62 * side, 0), PI if side > 0.0 else 0.0)
	var stands := ["sweeper", "supporter", "musician", "supporter"]
	var n := 0
	for p: Vector2 in city.corners:
		if n >= STANDING:
			break
		if _in_town(p) and folk.all(func(f: Dictionary) -> bool: return f.at.distance_squared_to(p) > 30.0):
			_add(stands[n % 4], p, _to_street(p))
			n += 1

func _in_town(p: Vector2) -> bool:
	return p.x > 2.0 and p.y > 2.0 and p.x < GameMap.W - 2.0 and p.y < 95.0 and not game.world.map.walkable(p)

## Turned to face the nearest street, but never with their back to the viewer.
func _to_street(p: Vector2) -> float:
	var best := Vector2(0, 1)
	var least := INF
	for i in 9:
		var v := Vector2.from_angle(lerpf(-0.35, PI + 0.35, i / 8.0))
		var d: float = game.scenery.dist_at(p + v * 1.2)
		if d < least:
			least = d
			best = v
	return -best.angle()

func _add(kind: String, p: Vector2, yaw: float) -> void:
	var m := Creatures.spawn(kind)
	m.position = Vector3(p.x, game.scenery.height_at(p), p.y)
	m.rotation.y = yaw
	m.scale = Vector3.ONE * 1.4
	m.visibility_range_end = 75.0
	add_child(m)
	folk.append({"at": p, "kind": kind, "node": m, "seed": fposmod(p.x * 0.37 + p.y * 0.71, 1.0), "cheer": -99.0})

## Something worth seeing happened here.
func cheer(p: Vector2, far := 13.0) -> void:
	for f in folk:
		if f.at.distance_to(p) < far:
			f.cheer = game.world.t + f.seed * 0.5

func _process(_dt: float) -> void:
	var t := game.world.t + game.acc
	for f in folk:
		if f.at.distance_squared_to(game.focus) > NEAR * NEAR:
			continue
		var s: float = f.seed
		var pose := Vector4(0, 0, 1, s)               # walk phase, stride, strike, seed
		match f.kind:
			"sweeper":
				pose.x = t * 3.2 + s * 9.0
				pose.y = 0.9 * smoothstep(-0.3, 0.2, sin(t * 0.35 + s * 6.0))       # and then a rest on the broom
			"musician":
				pose.x = t * 5.4
				pose.y = 0.55
			"player":                                    # a card goes down now and then
				pose.z = clampf(fposmod(t * 0.9 + s * 11.0, 7.0), 0.3, 1.0)
		var since: float = t - f.cheer
		if since > 0.0 and since < 2.6:
			pose.z = 0.22 + 0.10 * sin(since * 13.0 + s * 5.0) if since < 2.2 else 1.0
			pose.x = since * 12.0
			pose.y = 0.35
		f.node.set_instance_shader_parameter("pose", pose)
