class_name Pigeons extends Node3D
## Flocks in the squares. They fly up when somebody walks through them and drift back when it is quiet. Only for show, and fair: they
## take no notice of anyone the player cannot see.
const FLOCKS := 14
const BIRDS := 8
const STARTLE := 2.6
const AWAY := 14.0             # seconds before they think of coming back
const RISE := 2.4              # seconds of flight that are drawn, out and back
var game: MatchView
var mms: Array[MultiMesh] = []          # one for each flock, so that those out of sight cost nothing
var flocks: Array[Dictionary] = []      # {pos, t: seconds since they left or came back, away, from}
var birds: Array[Dictionary] = []       # {at, turn, seed, size}
var _look := 0.0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var map := game.world.map
	var tries := 0
	while flocks.size() < FLOCKS and tries < 4000:
		tries += 1
		var p := Vector2(rng.randf_range(18, 142), rng.randf_range(8, 92))
		var ok := map.walkable(p) and map.reed_at(p) == 0 and map.water[map.cell(p)] == 0
		for i in 8:
			var q := p + Vector2.from_angle(i * TAU / 8.0) * 1.9
			ok = ok and map.walkable(q) and map.water[map.cell(q)] == 0
		for f in flocks:
			ok = ok and f.pos.distance_to(p) > 15.0
		for s in game.world.structures:
			ok = ok and s.pos.distance_to(p) > 7.0
		if ok:
			flocks.append({"pos": p, "t": 99.0, "away": false, "from": Vector2.RIGHT})
	var bird := _bird()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/pigeon.gdshader")
	for f in flocks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true                   # all white: without them a browser paints the birds black
		mm.use_custom_data = true
		mm.mesh = bird
		mm.instance_count = BIRDS
		for j in BIRDS:
			mm.set_instance_color(j, Color.WHITE)
		mms.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = sm
		mi.custom_aabb = AABB(Vector3(f.pos.x - 15, -1, f.pos.y - 15), Vector3(30, 14, 30))          # as far as they fly
		add_child(mi)
	for i in flocks.size() * BIRDS:
		@warning_ignore("integer_division")
		var f: Dictionary = flocks[i / BIRDS]
		birds.append({"at": f.pos + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 1.7, "turn": rng.randf() * TAU, "seed": rng.randf(), "size": rng.randf_range(0.85, 1.1)})
	for i in flocks.size():
		_place(i)

func _process(dt: float) -> void:
	_look -= dt
	var check := _look <= 0.0
	if check:
		_look = 0.1
	for i in flocks.size():
		var f := flocks[i]
		var flying: bool = f.t < RISE
		f.t += dt
		if check and not flying:
			var near := _who(f.pos, STARTLE if not f.away else 6.0)
			if not f.away and near != null:
				f.away = true
				f.t = 0.0
				f.from = (f.pos - near.pos).normalized() if f.pos != near.pos else Vector2.RIGHT
				if game._seen(f.pos):
					game.sfx.at("flutter", f.pos, 0.5)
			elif f.away and f.t > AWAY and near == null:
				f.away = false
				f.t = 0.0
		if flying or f.t < RISE:
			_place(i)

func _who(p: Vector2, r: float) -> Unit:
	for l: Array in [game.world.heroes, game.world.minions]:
		for u: Unit in l:
			if u.alive and u.pos.distance_squared_to(p) < r * r and game.shown(u):
				return u
	return null

func _place(i: int) -> void:
	var f := flocks[i]
	for j in BIRDS:
		var b := birds[i * BIRDS + j]
		var late: float = b.seed * 0.35
		var k := clampf((f.t - late) / (RISE - 0.35), 0.0, 1.0)
		if not f.away:
			k = 1.0 - k
		var dir: Vector2 = f.from.rotated((b.seed - 0.5) * 1.9)
		var far := k * k * 9.0 + k * 3.0 * float(k > 0.0)
		var p: Vector2 = b.at + dir * far
		var fly := float(k > 0.0 and k < 1.0)
		var turn: float = b.turn if k <= 0.0 else -dir.angle() + (0.0 if f.away else PI)
		var size: float = b.size * (1.0 - smoothstep(0.75, 1.0, k))
		var pose := Basis(Vector3.UP, turn).scaled(Vector3.ONE * maxf(size, 0.001))
		mms[i].set_instance_transform(j, Transform3D(pose, Vector3(p.x, game.scenery.foot_y(b.at) + 0.02 + sin(k * PI * 0.5) * 7.5, p.y)))
		mms[i].set_instance_custom_data(j, Color(fly, b.seed, 0, 0))

## About 0.45 long, larger than life like everything here, facing +X.
func _bird() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grey := Color(0.36, 0.40, 0.47)
	_ball(st, Vector3(0, 0.17, 0), Vector3(0.19, 0.105, 0.10), grey, 0.0)
	_ball(st, Vector3(0.15, 0.25, 0), Vector3(0.065, 0.10, 0.062), Color(0.12, 0.34, 0.30), 0.7)
	_ball(st, Vector3(0.18, 0.34, 0), Vector3(0.062, 0.055, 0.052), Color(0.30, 0.34, 0.42), 1.0)
	_ball(st, Vector3(0.245, 0.33, 0), Vector3(0.035, 0.014, 0.014), Color(0.85, 0.50, 0.30), 1.0)
	_ball(st, Vector3(-0.23, 0.18, 0), Vector3(0.11, 0.018, 0.055), Color(0.20, 0.22, 0.28), 0.0)
	for s: float in [-1.0, 1.0]:
		var pts := [Vector3(0.12, 0.22, 0.05 * s), Vector3(-0.12, 0.21, 0.05 * s), Vector3(-0.17, 0.21, 0.24 * s), Vector3(0.0, 0.22, 0.40 * s), Vector3(0.10, 0.22, 0.26 * s)]
		for t: Array in [[0, 1, 2], [0, 2, 4], [4, 2, 3]]:
			for i: int in t:
				st.set_color(Color(0.62, 0.65, 0.70) if i != 3 and i != 2 else Color(0.18, 0.19, 0.24))
				st.set_uv(Vector2(1.0, 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[i])
		_ball(st, Vector3(0.02, 0.05, 0.035 * s), Vector3(0.012, 0.055, 0.012), Color(0.80, 0.36, 0.30), 0.0)
	return st.commit()

func _ball(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, head: float) -> void:
	const U := 8
	const V := 5
	for j in V:
		for i in U:
			for k: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var a: float = TAU * (i + k[0]) / U
				var b: float = PI * (j + k[1]) / V
				var n := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
				st.set_color(col)
				st.set_uv(Vector2(0.0, head))
				st.set_normal((n / r).normalized())
				st.add_vertex(c + n * r)
