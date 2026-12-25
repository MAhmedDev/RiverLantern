class_name Showpiece extends Node3D
## The prop of a great moment: a chandelier or a rocket that comes down where the blow will land, a hoof, a drum that is struck once.
## It starts with the warning circle and strikes exactly when the circle is full, so it also tells you how long you have.
const OF := {"fiammetta": "chandelier", "gaetano": "p_rocket", "ciuccio": "hoof", "pulcinella": "drum"}
var game: MatchView
var zone: Zone
var key := ""
var prop: MeshInstance3D
var struck := -1.0

static func fits(z: Zone) -> bool:
	return z.burst and z.slot == 3 and OF.has(z.src.key)

func _ready() -> void:
	key = zone.src.key
	prop = Creatures.spawn(OF[key])
	add_child(prop)
	prop.visible = false

func _process(_dt: float) -> void:
	var now := game.world.t + game.acc
	if struck < 0.0 and now >= zone.at:
		struck = zone.at
		_strike()
	var u := clampf((now - zone.born) / maxf(0.05, zone.at - zone.born), 0.0, 1.0)
	var after := now - zone.at
	visible = zone.team == game.my_team or game.me == null or game.fog_at_point(zone.pos) > 0.3
	position = Vector3(zone.pos.x, game.scenery.foot_y(zone.pos), zone.pos.y)
	prop.visible = true
	match key:
		"fiammetta":
			prop.scale = Vector3.ONE * 2.1 * minf(1.0, u * 6.0)
			prop.position.y = lerpf(9.5, 0.5, u * u * u)
			prop.rotation = Vector3(0.10 * sin(now * 13.0) * (1.0 - u), now * 1.6, 0.12 * sin(now * 11.0) * (1.0 - u))
			prop.visible = after < 0.0
		"gaetano":
			prop.scale = Vector3.ONE * 3.4
			prop.position = Vector3(-4.5, 11.0, -2.0) * (1.0 - u * u) + Vector3(0, 0.6, 0)
			prop.rotation = Vector3(0, -0.42, -1.12)
			prop.visible = after < 0.0
		"ciuccio":                          # down hard, a moment to think about it, and up again
			prop.scale = Vector3.ONE * 1.9
			prop.position.y = lerpf(12.0, 0.0, pow(u, 4.0)) + maxf(0.0, after - 0.45) * 30.0
			prop.rotation.y = 1.0
		"pulcinella":
			var s := minf(1.0, u * 3.0) * (1.0 + 0.25 * sin(minf(1.0, u * 3.0) * PI)) * (1.0 - smoothstep(0.25, 0.5, after))
			var hit := exp(-after * 9.0) * cos(after * 40.0) if after >= 0.0 else -0.2 * smoothstep(0.6, 1.0, u)
			prop.position = Vector3(1.5, 0.0, 1.1)
			prop.scale = Vector3(1.3 + 0.16 * hit, 1.3 - 0.34 * hit, 1.3 + 0.16 * hit) * maxf(0.01, s)
	if after > 0.9:
		queue_free()

func _strike() -> void:
	if not visible:
		return
	match key:
		"fiammetta":
			game.fx.scraps(zone.pos, "glass", 40, 8.0, 1.6)
			game.fx.scraps(zone.pos, "gold", 16, 6.5, 1.2)
			game.sfx.at("shatter", zone.pos, 0.9)
		"ciuccio":
			game.fx.scraps(zone.pos, "stone", 26, 7.0, 1.6)
			game.fx.ring(zone.pos, zone.radius * 1.25, Color(0.86, 0.78, 0.66), 0.5)
			game.fx.dust(zone.pos, zone.radius)
		"pulcinella":
			game.fx.ring(zone.pos, zone.radius * 1.15, Color(1.0, 0.86, 0.5), 0.4)
			game.sfx.at("drum", zone.pos, 1.0)
