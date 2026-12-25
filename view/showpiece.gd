class_name Showpiece extends Node3D
## The prop of a great moment: a chandelier or a rocket that comes down where the blow will land, a hoof, a drum that is struck once.
## It starts with the warning circle and strikes exactly when the circle is full, so it also tells you how long you have.
const OF := {"fiammetta": "chandelier", "gaetano": "p_rocket", "ciuccio": "hoof", "pulcinella": "drum",
	"totonno": "piano", "assunta": "horn", "sasa": "p_lemon", "munaciello": "haunt"}
var game: MatchView
var zone: Zone
var key := ""
var prop: MeshInstance3D
var struck := -1.0

static func fits(z: Zone) -> bool:
	return z.slot == 3 and OF.has(z.src.key) or z.src.key == "mimi" and z.slot == 1

func _ready() -> void:
	key = zone.src.key
	prop = Creatures.spawn(OF.get(key, "pot"))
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
		"totonno":                          # turning over slowly, as they do
			prop.scale = Vector3.ONE * 2.0
			prop.position.y = lerpf(13.0, 0.0, u * u * u)
			prop.rotation = Vector3(0.5 * (1.0 - u * u), 0.7 + 1.2 * (1.0 - u), 0.35 * (1.0 - u * u))
			prop.visible = after < 0.0
		"assunta":
			prop.scale = Vector3.ONE * 1.7 * (1.0 - smoothstep(0.55, 0.85, after))
			prop.position.y = lerpf(12.0, -0.55, pow(u, 3.0))
			prop.rotation.y = 3.0 * (1.0 - u) + 0.8
		"sasa":
			prop.scale = Vector3.ONE * 6.5
			prop.position = Vector3(0, lerpf(12.0, 1.0, u * u * u), 0)
			prop.rotation = Vector3(0, 0.6, 1.2 + 3.0 * (1.0 - u))
			prop.visible = after < 0.0
		"mimi":
			prop.scale = Vector3.ONE * 1.5
			prop.position.y = lerpf(8.0, 0.0, u * u)
			prop.rotation = Vector3(0.8 * (1.0 - u), 0, 0.6 * (1.0 - u))
			prop.visible = after < 0.0
		"munaciello":                       # not a blow but a commotion: it goes round until the time is up
			var grow := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.0, 0.3, after))
			prop.scale = Vector3(0.30 + 0.70 * grow, maxf(0.01, grow), 0.30 + 0.70 * grow)
			prop.position.y = 0.15 * sin(now * 7.0)
			prop.rotation.y = -now * 5.2
			prop.visible = grow > 0.02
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
		"totonno":
			game.fx.scraps(zone.pos, "totonno", 44, 8.5, 1.4)
			game.fx.scraps(zone.pos, "mimi", 14, 7.0, 1.0)
			game.fx.dust(zone.pos, zone.radius)
			game.sfx.at("piano", zone.pos, 1.0)
		"sasa":
			game.fx.scraps(zone.pos, "sea", 30, 7.5, 1.6)
			game.fx.scraps(zone.pos, "sasa", 20, 6.5, 1.4)
			game.sfx.at("splat", zone.pos, 1.0, 0.8)
		"mimi":
			game.fx.scraps(zone.pos, "clay", 18, 5.5, 0.6)
			game.sfx.at("shatter", zone.pos, 0.35, 1.4)
		"ciuccio", "assunta":
			game.fx.scraps(zone.pos, "stone", 26, 7.0, 1.6)
			game.fx.ring(zone.pos, zone.radius * 1.25, Color(0.86, 0.78, 0.66), 0.5)
			game.fx.dust(zone.pos, zone.radius)
		"pulcinella":
			game.fx.ring(zone.pos, zone.radius * 1.15, Color(1.0, 0.86, 0.5), 0.4)
			game.sfx.at("drum", zone.pos, 1.0)
