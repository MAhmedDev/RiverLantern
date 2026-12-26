class_name Traffic extends Node3D
## The scooters: worn wheel tracks that show where they cross, a warning that runs along them after the horn, and the riders.
var game: MatchView
var tracks: ShaderMaterial
var warned := -99.0
var views := {}          # scooter id -> {node, bike, rider, wet}

func _ready() -> void:
	tracks = Fx.shader_mat("tracks")
	tracks.set_shader_parameter("lines", 1.0 if game.world.map.town == "naples" else 0.0)
	for c in game.world.map.shortcuts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := int((c.get_baked_length() - 6.0) / 0.5)
		for i in n + 1:
			var p := c.sample_baked(i * 0.5)
			var d := (c.sample_baked(i * 0.5 + 0.2) - c.sample_baked(maxf(0.0, i * 0.5 - 0.2))).normalized().orthogonal() * 1.1
			for s: float in [-1.0, 1.0]:
				var q := p + d * s
				st.set_uv(Vector2(s, i * 0.5))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q.x, maxf(game.scenery.height_at(q), -0.1) + 0.035, q.y))
		for i in n:
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.add_index(i * 2 + k)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = tracks
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func warn() -> void:
	warned = game.world.t
	var at := Vector2.INF
	for c in game.world.map.shortcuts:
		var p := c.get_closest_point(game.focus)
		if p.distance_to(game.focus) < at.distance_to(game.focus):
			at = p
	game.sfx.at("scooter", at, 0.8)

func _process(_dt: float) -> void:
	var w := game.world
	var now := w.t + game.acc
	tracks.set_shader_parameter("warn", clampf(1.0 - absf(now - warned - 2.2) / 3.0, 0.0, 1.0))
	tracks.set_shader_parameter("clock", now)
	var here := {}
	for sc in w.scooters:
		if sc.s < 0.0:
			continue
		here[sc.id] = true
		if not views.has(sc.id):
			views[sc.id] = _rider(sc.id)
		var v: Dictionary = views[sc.id]
		var c := w.map.shortcuts[sc.side]
		var s: float = minf(sc.s + game.acc * World.SCOOTER_PACE, c.get_baked_length())
		var p := c.sample_baked(s)
		var d := c.sample_baked(s + 0.5) - c.sample_baked(maxf(0.0, s - 0.5))
		var y := game.scenery.foot_y(p)
		if p.y > 95.0:                 # off the end of the quay. They do this every time
			var k := (p.y - 95.0) / 5.0
			y = 0.25 + 2.2 * k - 5.2 * k * k
			if y < 0.0 and not v.wet:
				v.wet = true
				game.fx.ring(p, 2.2, Color(0.8, 0.95, 1.0), 0.6)
				game.fx.sparks(p, Color(0.75, 0.92, 1.0), 16, 4.0, 0.3)
				game.fx.scraps(p, "sea", 26, 7.0, 0.7)
				game.sfx.at("splash_big", p, 0.9)
		var bend := (c.sample_baked(s + 1.5) - p).angle_to(p - c.sample_baked(maxf(0.0, s - 1.5)))
		var n: Node3D = v.node
		n.position = Vector3(p.x, y, p.y)
		n.rotation = Vector3(0, -d.angle(), 0)
		n.rotate_object_local(Vector3.RIGHT, clampf(bend * 1.6, -0.45, 0.45))
		n.scale = Vector3.ONE * clampf(s / 1.5, 0.05, 1.0)
		n.visible = game._seen(p) or p.y > 94.0
		for m: MeshInstance3D in [v.bike, v.rider]:
			m.set_instance_shader_parameter("pose", Vector4(s * 2.2, 0.0 if m == v.rider else 1.0, 1.0, float(sc.id % 7)))
	for id: int in views.keys():
		if not here.has(id):
			views[id].node.queue_free()
			views.erase(id)

func _rider(id: int) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	@warning_ignore("integer_division")
	var bike := Creatures.spawn(TownWords.say(game.world.map.town, "traffic")[(id + id / 7) % 3])
	bike.scale = Vector3.ONE * 1.12
	n.add_child(bike)
	var riders: Array = TownWords.say(game.world.map.town, "riders")
	var who: String = riders[id % riders.size()]
	var r := Creatures.spawn(who)
	if "_" in who:       # sculpted sitting on it
		r.scale = bike.scale
	else:                               # animals stand on the seat
		r.scale = Vector3.ONE * 0.62
		r.position = Vector3(-0.30, 0.62, 0)
	n.add_child(r)
	return {"node": n, "bike": bike, "rider": r, "wet": false}
