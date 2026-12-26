class_name Taxi extends Node3D
## The two water taxis: the boats, a ring round each that is free, the wake, and what to do with them.
const GOLD := Color(1.0, 0.80, 0.30)
const SIZE := 1.45
var game: MatchView
var boats: Array[MeshInstance3D] = []
var rings: Array[MeshInstance3D] = []
var yaw := [0.0, 0.0, 0.0, 0.0]
var bow := [0.0, 0.0, 0.0, 0.0]          # how far the bow lifts under way
var wake := [0.0, 0.0, 0.0, 0.0]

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

## The free water taxi under this point of the screen, or -1. Hull, boatman and the water close by all count.
func under(screen: Vector2) -> int:
	var px := (game.screen_of(game.focus + Vector2(1, 0)) - game.screen_of(game.focus)).length()
	for x: Dictionary in game.world.taxis:
		if x.rider == null and game.world.t >= x.ready - 5.0:
			var a := game.screen_of(x.pos)
			if screen.distance_to(Geometry2D.get_closest_point_to_segment(screen, a, game.screen_of(x.pos, 1.6))) < 2.0 * px:
				return x.line
	return -1

func _process(dt: float) -> void:
	var w := game.world
	for line in boats.size():
		var x: Dictionary = w.taxis[line]
		var b := boats[line]
		var going: bool = x.v > 0.5
		var p: Vector2 = x.prev.lerp(x.pos, clampf(game.acc / World.DT, 0.0, 1.0))
		if x.rider != null and game.views.has(x.rider.id):
			var d := game.drawn_at(x.rider)
			if d.distance_to(p) < 1.5:
				p = d                          # exactly under the passenger
		yaw[line] = lerp_angle(yaw[line], atan2(x.dir.x, x.dir.y), 1.0 - exp(-dt * (7.0 if going else 1.6)))
		bow[line] = move_toward(bow[line], x.v / World.TAXI_PACE, dt * 2.0)
		b.position = Vector3(p.x, -0.12 + 0.035 * sin(w.t * 1.8 + line * 2.0), p.y)
		b.rotation = Vector3(-0.13 * bow[line] + 0.03 * sin(w.t * 1.3 + line), yaw[line], 0.05 * sin(w.t * 1.1 + line))
		var row := fposmod(w.t * 1.9, 1.0) if going else 0.0
		b.set_instance_shader_parameter("pose", Vector4(0, 0, row, 0.45))
		var r := rings[line]
		var open: bool = x.rider == null and w.t >= x.ready
		r.visible = x.rider == null and w.t > World.TAXI_FIRST - 5.0
		r.position = Vector3(p.x, -0.03, p.y)
		var glow := 0.20 if not open else (0.95 if game.me and (game.me.hail == line or game.pointer.boat == line) else 0.45 + 0.15 * sin(w.t * 3.0))
		r.material_override.set_shader_parameter("color", Color(GOLD, glow))
		if going and game._seen(p):
			wake[line] += dt
			if wake[line] > 0.13:
				wake[line] = 0.0
				var back: Vector2 = p - x.dir * 1.5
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
			if e.u != null and e.u == game.me:
				game.settings["rides"] = int(game.settings.get("rides", 0)) + 1
			if game._seen(e.pos):
				game.sfx.at("taxi_bell", e.pos)
				game.fx.ring(e.pos, 2.2, Color(0.85, 0.96, 1.0), 0.6)
		"taxi_off":
			if game.shown(e.u) and e.wet:
				game.fx.ring(e.pos, 2.0, Color(0.85, 0.96, 1.0), 0.6)
				game.fx.sparks(e.pos, Color(0.8, 0.94, 1.0), 14, 4.0, 0.3)
				game.sfx.at("splash_big", e.pos, 0.8)

## What a boat has to say: how to get in, and on the first rides how to steer. [text, where] or nothing.
func says(line: int) -> Array:
	var me := game.me
	var x: Dictionary = game.world.taxis[line]
	if me == null or not me.is_player or not me.alive:
		return []
	var new: bool = int(game.settings.get("rides", 0)) <= 3
	if me.boat == line:
		return ["Click on the water to steer. Click on land to get out.", boats[line].position] if new else []
	if x.rider != null or game.world.t < x.ready or me.boat >= 0:
		return []
	if me.hail == line and me.pos.distance_to(x.pos) < World.TAXI_R and game.world.t - me.last_hurt < World.TAXI_CALM:
		return ["Not while they are hitting you", boats[line].position]
	if game.pointer.boat == line or new and me.pos.distance_to(x.pos) < 12.0:
		return ["Right-click to get in", boats[line].position]
	return []
