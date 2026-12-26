class_name Neighbours extends Node3D
## People who live here: card players at the cafe tables, and somebody sweeping, playing or shouting on the corners. They stand on
## the pavements, where no hero can walk, and only cheer at what the player can see for themselves.
const STANDING := 20
const PLAYS := 45.0            # seconds a musician plays, and then rests
const NEAR := 26.0             # only those this close to the middle of the picture are kept moving
var game: MatchView
var umbrellas: MultiMesh
const PASS := 1.35             # seconds from one foot to the other
var games: Array[Dictionary] = []       # {a, b: the children, ball, from, to: their places, seed}
var folk: Array[Dictionary] = []        # {at, kind, node, seed, cheer: when they were last given a reason}

func _ready() -> void:
	var city := game.scenery.city
	for i in city.tables.size():
		var p: Vector2 = city.tables[i]
		if i % 2 == 0 and _in_town(p):
			for side: float in [-1.0, 1.0]:
				_add("player", p + Vector2(0.62 * side, 0), PI if side > 0.0 else 0.0)
	var stands := ["sweeper", "strillone", "zampognaro" if City.natale() and Creatures.town == "naples" else "musician", "tourist", "supporter"]      # the bagpipers come down from the hills for Christmas
	var n := 0
	var room := city.bare.filter(func(p: Vector2) -> bool:   # when the corners run out: any empty bit of pavement, clear of what stands about
		return city.busy.all(func(b: Vector3) -> bool: return Vector2(b.x, b.y).distance_to(p) > b.z + 0.45) and city.parked.all(func(s: Array) -> bool: return s[0].distance_to(p) > 1.25))
	room.sort_custom(func(a: Vector2, b: Vector2) -> bool: return city._luck(a, 9.0) < city._luck(b, 9.0))
	for p: Vector2 in city.corners + room:
		if n >= STANDING:
			break
		if _in_town(p) and _seen(p) and folk.all(func(f: Dictionary) -> bool: return f.at.distance_squared_to(p) > 30.0):
			_add(stands[n % stands.size()], p, _to_street(p))
			n += 1
	_umbrellas()
	for g in city.games:
		_game(g[0], g[1])

## Two children and a ball. No umbrellas for them: nobody has ever stopped for rain.
func _game(a: Vector2, b: Vector2) -> void:
	var g := {"from": a, "to": b, "seed": fposmod(a.x * 0.37 + a.y * 0.71, 1.0), "cheer": -99.0}
	for k: String in ["a", "b"]:
		var m := Creatures.spawn("kid_" + k)
		var at := a if k == "a" else b
		m.position = Vector3(at.x, game.scenery.height_at(at), at.y)
		m.rotation.y = -(b - a if k == "a" else a - b).angle()
		m.scale = Vector3.ONE * 1.25
		m.visibility_range_end = 75.0
		add_child(m)
		g[k] = m
	g.ball = Creatures.spawn("p_ball", true)
	g.ball.scale = Vector3.ONE * 0.62
	g.ball.visibility_range_end = 75.0
	add_child(g.ball)
	games.append(g)

func _play(g: Dictionary, t: float) -> void:
	var beat: float = t / PASS + g.seed * 10.0
	var n := floori(beat)
	var f := beat - n                                          # how far this pass has come
	var there := n % 2 == 0
	var off: Vector2 = (g.to - g.from).normalized() * 0.36
	var p: Vector2 = (g.from + off).lerp(g.to - off, f if there else 1.0 - f)
	var luck := fposmod(sin(n * 12.9898 + g.seed * 78.0) * 43758.5, 1.0)
	var high := 0.12 if luck < 0.45 else (0.7 if luck < 0.85 else 1.5)      # along the ground, a chip, or showing off
	g.ball.position = Vector3(p.x, game.scenery.height_at(p) + 0.16 + 4.0 * high * f * (1.0 - f), p.y)
	g.ball.rotation = Vector3(0, -off.angle(), (-1.0 if there else 1.0) * beat * 7.0)
	for k: String in ["a", "b"]:
		var mine := there == (k == "a")                      # it leaves this foot now, or comes to it
		var swing := f if mine else f - 1.0                  # -1 to 1, the kick at 0
		var pose := Vector4(t * 7.0, 0.16, 1.0, g.seed)
		if swing > -0.24 and swing < 0.22:
			pose.x = lerpf(-PI * 0.5, PI * 0.5, smoothstep(-0.12, 0.04, swing))
			pose.y = smoothstep(-0.24, -0.12, swing) * smoothstep(0.22, 0.06, swing)
		var since: float = t - g.cheer
		if since > 0.0 and since < 2.2:
			pose.z = 0.22 + 0.10 * sin(since * 13.0 + (0.0 if mine else 2.0))
		g[k].set_instance_shader_parameter("pose", pose)

## Whether anybody would ever see them there: no wall and no treetop between this place and the camera, which looks from the south.
func _seen(p: Vector2) -> bool:
	var city := game.scenery.city
	for i in range(1, 7):
		var c := p + Vector2(0, 0.32 * i)
		var at := floori(c.y + City.M) * city.gw + floori(c.x + City.M)
		if game.scenery.dist_at(c) > 1.35 and city.free[at] == 0:
			return false
	return not city.trees.any(func(t: Array) -> bool:
		var d: Vector2 = t[0] - p
		return d.y > -0.7 and d.y < 2.9 and absf(d.x) < (0.8 if t[1] == "cypress" else 1.4))

func _in_town(p: Vector2) -> bool:
	return p.x > 2.0 and p.y > 2.0 and p.x < GameMap.W - 2.0 and p.y < 95.0 and not game.world.map.on_street(p)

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
	for g in games:
		if g.from.distance_to(p) < far:
			g.cheer = game.world.t + g.seed * 0.5

## One for everybody, folded away to nothing until it rains.
func _umbrellas() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [Vector2(0.0, 0.34), Vector2(0.30, 0.27), Vector2(0.52, 0.13), Vector2(0.64, -0.04)]          # radius, height
	for s in 8:
		var a := Vector2.from_angle(TAU * s / 8.0)
		var b := Vector2.from_angle(TAU * (s + 1) / 8.0)
		var out := (a + b).normalized()
		st.set_color(Color.WHITE if s % 2 else Color(0.62, 0.62, 0.62))
		for k in 3:
			var hi: Vector2 = rows[k]
			var lo: Vector2 = rows[k + 1]
			st.set_normal(Vector3(out.x * (hi.y - lo.y), lo.x - hi.x, out.y * (hi.y - lo.y)).normalized())
			var q: Array[Vector3] = [Vector3(a.x * hi.x, hi.y, a.y * hi.x), Vector3(b.x * hi.x, hi.y, b.y * hi.x), Vector3(b.x * lo.x, lo.y, b.y * lo.x), Vector3(a.x * lo.x, lo.y, a.y * lo.x)]
			for i: int in ([0, 1, 2, 0, 2, 3] if k else [0, 2, 3]):
				st.add_vertex(q[i])
	st.set_color(Color(0.30, 0.22, 0.16))
	for turn: Vector2 in [Vector2(0.018, 0.0), Vector2(0.0, 0.018)]:                                          # the stick: two crossed strips
		st.set_normal(Vector3(turn.y, 0, turn.x).normalized())
		for v: Vector2 in [Vector2(-1, 0.42), Vector2(1, 0.42), Vector2(1, -0.62), Vector2(-1, 0.42), Vector2(1, -0.62), Vector2(-1, -0.62)]:
			st.add_vertex(Vector3(turn.x * v.x, v.y, turn.y * v.x))
	umbrellas = MultiMesh.new()
	umbrellas.transform_format = MultiMesh.TRANSFORM_3D
	umbrellas.use_colors = true
	umbrellas.mesh = st.commit()
	umbrellas.instance_count = folk.size()
	var paints := [Color(0.86, 0.12, 0.10), Color(0.10, 0.46, 0.28), Color(0.98, 0.74, 0.14), Color(0.14, 0.36, 0.72), Color(0.92, 0.40, 0.56), Color(0.90, 0.88, 0.82)]
	for i in folk.size():
		umbrellas.set_instance_color(i, paints[int(folk[i].seed * 97.0) % paints.size()])
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/umbrella.gdshader")
	var mi := MultiMeshInstance3D.new()
	mi.name = "Umbrellas"
	mi.multimesh = umbrellas
	mi.material_override = sm
	mi.custom_aabb = AABB(Vector3(-10, -2, -10), Vector3(180, 12, 120))
	mi.visible = false
	add_child(mi)

## Up one after another when it starts, down again when it stops.
func _shelter(since: float) -> void:
	var out := since > 0.0 and since < Weather.STAYS + 12.0
	get_node("Umbrellas").visible = out
	if not out:
		return
	for i in folk.size():
		var f := folk[i]
		var s: float = f.seed
		var open := smoothstep(0.0, 0.45, since - 2.0 - s * 6.0) * smoothstep(0.45, 0.0, since - Weather.STAYS - s * 8.0)
		var high := 1.95 if f.kind == "player" else 2.12
		var lean := Basis(Vector3(0, 0, 1), 0.12 * sin(s * 40.0) + 0.03 * sin(since * 1.7 + s * 9.0)) * Basis(Vector3.UP, s * 6.0)
		umbrellas.set_instance_transform(i, Transform3D(lean.scaled(Vector3(0.12 + 0.88 * open, 1.0, 0.12 + 0.88 * open) * 1.25 * minf(1.0, open * 4.0) + Vector3.ONE * 0.0001), f.node.position + Vector3(0, high, 0)))

func _process(_dt: float) -> void:
	var t := game.world.t + game.acc
	_shelter(t - game.weather.starts)
	var tune := ""
	var near := 0.0
	for f in folk:
		if f.at.distance_squared_to(game.focus) > NEAR * NEAR:
			continue
		var s: float = f.seed
		var pose := Vector4(0, 0, 1, s)               # walk phase, stride, strike, seed
		match f.kind:
			"sweeper":
				pose.x = t * 3.2 + s * 9.0
				pose.y = 0.9 * smoothstep(-0.3, 0.2, sin(t * 0.35 + s * 6.0))       # and then a rest on the broom
			"musician", "zampognaro":
				if fposmod(t / PLAYS + s * 2.0, 2.0) < 1.0:
					pose.x = t * 5.4
					pose.y = 0.55
					var k := clampf(1.2 - f.at.distance_to(game.focus) / 14.0, 0.0, 1.0)
					if k > near:
						near = k
						tune = "zampogna" if f.kind == "zampognaro" else "organetto"
				else:                                    # out of breath
					pose.y = 0.06
			"strillone":                                 # waves the paper about, louder when there is news
				pose.x = t * (11.0 if t - f.cheer < 6.0 else 4.6)
				pose.y = 0.8 if t - f.cheer < 6.0 else 0.45
			"tourist":                                   # one more photograph of the same thing
				var shot := fposmod(t * 0.16 + s * 5.0, 1.0)
				pose.z = 0.11 * smoothstep(0.0, 0.06, shot) * smoothstep(0.34, 0.28, shot)
				pose.z = pose.z if pose.z > 0.001 else 1.0
			"player":                                    # a card goes down now and then
				pose.z = clampf(fposmod(t * 0.9 + s * 11.0, 7.0), 0.3, 1.0)
		var since: float = t - f.cheer
		if since > 0.0 and since < 2.6 and f.kind != "strillone":
			pose.z = 0.22 + 0.10 * sin(since * 13.0 + s * 5.0) if since < 2.2 else 1.0
			pose.x = since * 12.0
			pose.y = 0.35
		f.node.set_instance_shader_parameter("pose", pose)
	for g in games:
		if g.from.distance_squared_to(game.focus) < NEAR * NEAR:
			_play(g, t)
	game.sfx.corner(tune, near)
