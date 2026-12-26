class_name Taxi extends Node3D
## The water taxis: the boats, a ring at the steps where one gets in, the wake, and what the boatman says.
const GOLD := Color(1.0, 0.80, 0.30)
const CALLS := ["Taxi! Water taxi!", "No meter. We are all friends here", "Express! Next stop: trouble", "Mind the volcano"]
const SIZE := 1.45
var game: MatchView
var boats: Array[MeshInstance3D] = []
var rings: Array[MeshInstance3D] = []
var yaw := [0.0, 0.0, 0.0, 0.0]
var bow := [0.0, 0.0, 0.0, 0.0]          # how far the bow lifts under way
var wake := [0.0, 0.0, 0.0, 0.0]
var words := [0, 1, 2, 0]

func _ready() -> void:
	for line in game.world.taxis.size():
		var b := Creatures.spawn("taxi")
		b.scale = Vector3.ONE * SIZE
		add_child(b)
		boats.append(b)
		yaw[line] = PI if line == 0 else 0.0
		var r := Fx.disc_mesh(World.TAXI_R, GOLD, 0.10, 0.03)
		add_child(r)
		rings.append(r)

## The water taxi under the pointer, or -1.
func under(p: Vector2) -> int:
	for x: Dictionary in game.world.taxis:
		if game.world.taxi_at(x).distance_to(p) < 1.7 and x.end >= 0:
			return x.line
	return -1

func where(line: int, ahead := 0.0) -> Vector2:
	var w := game.world
	var x: Dictionary = w.taxis[line]
	return w.map.taxi_ways[line].sample_baked(x.s + ahead)

func _process(dt: float) -> void:
	var w := game.world
	for line in boats.size():
		var x: Dictionary = w.taxis[line]
		var b := boats[line]
		var c := w.map.taxi_ways[line]
		var going: bool = x.end < 0
		var sense := 1.0 if x.to == 1 else -1.0
		var s: float = x.s
		if going:
			s = clampf(s + sense * World.TAXI_PACE * game.acc * 0.9, 0.0, c.get_baked_length())
		var p := c.sample_baked(s)
		if x.rider != null and game.views.has(x.rider.id):
			var d := game.drawn_at(x.rider)
			if d.distance_to(p) < 1.5:
				p = d                          # exactly under the passenger
		var way := (c.sample_baked(s + 0.6) - c.sample_baked(maxf(0.0, s - 0.6))) * (sense if going else (1.0 if x.end == 0 else -1.0))
		var want := atan2(way.x, way.y)
		yaw[line] = lerp_angle(yaw[line], want, 1.0 - exp(-dt * (7.0 if going else 1.6)))
		bow[line] = move_toward(bow[line], 1.0 if going else 0.0, dt * 2.0)
		b.position = Vector3(p.x, -0.12 + 0.035 * sin(w.t * 1.8 + line * 2.0), p.y)
		b.rotation = Vector3(-0.13 * bow[line] + 0.03 * sin(w.t * 1.3 + line), yaw[line], 0.05 * sin(w.t * 1.1 + line))
		var row := fposmod(w.t * 1.9, 1.0) if going else 0.0
		b.set_instance_shader_parameter("pose", Vector4(0, 0, row, 0.45))
		var r := rings[line]
		var stop := w.map.taxi_stop(line, maxi(0, x.end))
		var open: bool = x.end >= 0 and w.t >= x.ready
		r.visible = x.end >= 0 and w.t > World.TAXI_FIRST - 5.0
		r.position = Vector3(stop.x, maxf(game.scenery.foot_y(stop), -0.10) + 0.07, stop.y)
		var glow := 0.20 if not open else (0.95 if game.me and game.me.hail == line else 0.45 + 0.15 * sin(w.t * 3.0))
		r.material_override.set_shader_parameter("color", Color(GOLD, glow))
		if going and game._seen(p):
			wake[line] += dt
			if wake[line] > 0.13:
				wake[line] = 0.0
				var back := p - way.normalized() * 1.5
				game.fx.scraps(back, "sea", 5, 3.0, 0.25)
				if randf() < 0.4:
					game.fx.ring(back, 0.9, Color(0.55, 0.75, 0.80), 0.5)

	var spots := PackedVector4Array()
	for line in 4:
		spots.append(Vector4(boats[line].position.x, boats[line].position.z, 1.0, 0.0) if line < boats.size() else Vector4())
	for m: ShaderMaterial in game.scenery.river.float_mats:
		m.set_shader_parameter("taxis", spots)

func news(e: Dictionary) -> void:
	match e.t:
		"taxi":
			if e.u != null:
				words[e.line] = randi() % CALLS.size()
				if e.u == game.me:
					game.hud.announce("Express to the %s" % Towns.DB[game.world.map.town].stop_names[e.line][e.to], GOLD, 1.8)
			if game._seen(e.pos):
				game.sfx.at("taxi_bell", e.pos)
				game.fx.ring(e.pos, 2.2, Color(0.85, 0.96, 1.0), 0.6)
		"taxi_off":
			if game.shown(e.u) and e.wet:
				game.fx.ring(e.pos, 2.0, Color(0.85, 0.96, 1.0), 0.6)
				game.fx.sparks(e.pos, Color(0.8, 0.94, 1.0), 14, 4.0, 0.3)
				game.sfx.at("splash_big", e.pos, 0.8)
