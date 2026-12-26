class_name Botti extends Node3D
## The last night of the year: rockets from the roofs and the pavements, now and then at first, and at midnight from everywhere at once.
## For the eye and the ear only. Fights come first: nothing is let off while the picture is full of effects. It never rains that night.
const FEAST := 22.0             # seconds that midnight lasts
const COLORS := [Color(1.0, 0.26, 0.18), Color(1.0, 0.80, 0.30), Color(0.32, 0.95, 0.45), Color(0.35, 0.70, 1.0), Color(1.0, 0.45, 0.80), Color(1.0, 0.94, 0.80)]
var game: MatchView
var places: Array[Vector3] = []         # x, z of the map, and how high it stands there in y
var wait := 2.0
var struck := false
var midnight := 600.0           # match time

func _ready() -> void:
	var city := game.scenery.city
	for p: Vector2 in city.corners + city.tables:
		if p.x > 2.0 and p.y > 2.0 and p.x < GameMap.W - 2.0 and p.y < 95.0 and not game.world.map.on_street(p):
			places.append(Vector3(p.x, 0.5, p.y))
	for f: Array in city.fronts:                 # the roof a little behind the front
		var foot: Vector2 = f[0]
		places.append(Vector3(foot.x, float(f[2]) + float(f[3]), foot.y - 1.0))
	if City.last_night > 1:
		midnight = City.last_night
	struck = game.world.t > midnight + FEAST
	game.hud.announce("The last night of the year. Mind your heads", Color(1.0, 0.84, 0.45), 4.0)

func _process(dt: float) -> void:
	if game.paused or game.over:
		return
	var t := game.world.t
	if not struck and t >= midnight:
		struck = true
		wait = 0.0
		game.hud.announce(TownWords.say(game.world.map.town, "midnight"), Color(1.0, 0.84, 0.45), 4.0)
	wait -= dt
	if wait > 0.0:
		return
	var feast := t >= midnight and t < midnight + FEAST
	wait = randf_range(0.10, 0.30) if feast else randf_range(1.8, 5.0)
	if game.fx.count > (45 if feast else 22):
		return
	var near := places.filter(func(p: Vector3) -> bool: return absf(p.x - game.focus.x) < 22.0 and p.z - game.focus.y < 7.0 and p.z - game.focus.y > -20.0)
	if near.is_empty():
		return
	var q: Vector3 = near.pick_random()
	var from := Vector2(q.x, q.z)
	game.fx.firework(from, COLORS.pick_random(), 0.0, q.y + randf_range(4.0, 6.0), q.y)
	await get_tree().create_timer(0.46, false).timeout
	if is_inside_tree():
		game.sfx.at("burst", from, 0.30 if feast else 0.22, randf_range(0.55, 0.85))
