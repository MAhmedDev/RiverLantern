class_name Showpiece extends Node3D
## The prop of a great moment: a chandelier or a rocket that comes down where the blow will land, a hoof, a drum that is struck once.
## It starts with the warning circle and strikes exactly when the circle is full, so it also tells you how long you have.
const OF := {"fiammetta": "chandelier", "gaetano": "p_rocket", "ciuccio": "hoof", "pulcinella": "drum",
	"totonno": "piano", "assunta": "horn", "sasa": "p_lemon", "munaciello": "haunt", "pelejo": "p_parcel", "bufeo": "p_spout"}
const CROSSING := ["", "lights", "glove", "lights"]      # what Signal puts up, by ability
var game: MatchView
var zone: Zone
var key := ""
var prop: MeshInstance3D
var paint: MeshInstance3D
var struck := -1.0
var lamps: Array[MeshInstance3D] = []

static func fits(z: Zone) -> bool:
	return z.src.key == "signal" and z.slot > 0 or z.slot == 3 and OF.has(z.src.key) and not z.src.key in ["pelejo", "bufeo"] or z.src.key == "pelejo" and z.slot == 2 or z.src.key == "bufeo" and z.slot == 1 or z.src.key == "mimi" and z.slot == 1

func _ready() -> void:
	key = zone.src.key
	prop = Creatures.spawn(CROSSING[zone.slot] if key == "signal" else OF.get(key, "pot"))
	add_child(prop)
	if key == "signal" and zone.slot != 2:
		for i in 3:
			lamps.append(Creatures.spawn("lamp_" + "rag"[i], true))
			prop.add_child(lamps[i])
		if zone.slot == 1:
			paint = Creatures.spawn("zebra", true)
			paint.position.y = 0.05
			add_child(paint)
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
		"pelejo":                           # put down, and then it starts to tick, sooner and sooner
			var from := Vector3(zone.src.pos.x, 0.0, zone.src.pos.y) - position
			var f := minf(1.0, u * 5.0)
			prop.scale = Vector3.ONE * (1.35 + 0.25 * smoothstep(0.75, 1.0, u))
			prop.position = Vector3(from.x, 0.0, from.z) * (1.0 - f) + Vector3(0, 0.02 + 1.6 * sin(f * PI), 0.75 * f)      # a little this side of whoever stands there
			var shake := smoothstep(0.2, 1.0, u) * absf(sin(u * u * 26.0))
			prop.rotation = Vector3(0.16 * shake * sin(now * 47.0), 0.5 + 5.0 * (1.0 - f), 0.16 * shake * sin(now * 53.0))
			prop.visible = after < 0.0
		"bufeo":                            # it bubbles, and then there is a fountain where there was none
			var jet := maxf(0.0, sin(clampf(after / 0.55, 0.0, 1.0) * PI)) if after >= 0.0 else 0.0
			var foot := 0.55 + 0.75 * pow(jet, 0.5) if after >= 0.0 else 0.35 + 0.35 * u
			prop.scale = Vector3(foot, 0.04 + 0.07 * u * absf(sin(now * 17.0)) + 1.35 * pow(jet, 0.6), foot)
			prop.position.y = 0.02
			prop.rotation.y = now * 3.0
			prop.visible = after < 0.55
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
		"signal":
			_direct(u, after)
		"pulcinella":
			var s := minf(1.0, u * 3.0) * (1.0 + 0.25 * sin(minf(1.0, u * 3.0) * PI)) * (1.0 - smoothstep(0.25, 0.5, after))
			var hit := exp(-after * 9.0) * cos(after * 40.0) if after >= 0.0 else -0.2 * smoothstep(0.6, 1.0, u)
			prop.position = Vector3(1.5, 0.0, 1.1)
			prop.scale = Vector3(1.3 + 0.16 * hit, 1.3 - 0.34 * hit, 1.3 + 0.16 * hit) * maxf(0.01, s)
	if after > 0.9:
		queue_free()

## A crossing with a light of its own; a glove that points at one person; or one very large red light for everybody.
func _direct(u: float, after: float) -> void:
	var gone := 1.0 - smoothstep(0.0, 0.25, after - (0.5 if zone.slot == 3 else 0.0))
	if zone.slot == 2:
		var from := (zone.src.pos - zone.pos).angle()          # it comes from the side of whoever points
		var way := Vector3(cos(from) * 0.75, 1.0, sin(from) * 0.75)
		prop.scale = Vector3.ONE * maxf(0.01, 1.25 * minf(1.0, u * 5.0) * gone)
		prop.position = way * (lerpf(5.0, 0.1, pow(u, 3.0)) + maxf(0.0, after - 0.22) * 9.0)
		prop.rotation = Vector3(0.0, -from, -0.64)
		return
	var up := smoothstep(0.0, 0.10 if zone.slot == 1 else 0.45, u)
	var big := 1.7 if zone.slot == 1 else 2.6
	prop.scale = Vector3(1.0, up * (1.0 + 0.25 * sin(up * PI)), 1.0) * maxf(0.01, big * gone)
	prop.position = Vector3(-1.9, 0.0, -1.5) if zone.slot == 1 else Vector3(0.0, 0.0, -1.6)      # not in front of anybody, facing the camera
	prop.rotation = Vector3(0.0, -PI * 0.5, 0.20)
	if paint:
		paint.scale = Vector3(up, 1.0, up) * maxf(0.01, gone)
	for i in 3:
		lamps[i].visible = i == (mini(2, int(u * 3.0)) if zone.slot == 1 else (1 if after < 0.0 else 0))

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
		"signal":
			if zone.slot == 3:
				game.fx.ring(zone.pos, zone.radius * 1.1, Color(1.0, 0.22, 0.12), 0.5)
				game.fx.dust(zone.pos, zone.radius * 0.6)
			elif zone.slot == 2:
				game.fx.scraps(zone.pos, "signal", 12, 5.0, 0.6)
				game.fx.dust(zone.pos, zone.radius)
		"pelejo":
			game.fx.scraps(zone.pos, "cardboard", 26, 6.5, 0.8)
			game.fx.dust(zone.pos, zone.radius * 0.8)
		"bufeo":
			game.fx.scraps(zone.pos, "ngubu", 30, 7.5, 0.8)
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
