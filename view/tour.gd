class_name Tour extends Node
## Shows the graphics card, while the card with the teams is up, what it would otherwise meet in the middle of the match.
## On the desktop: one of everything that flies about, at the far end of the city.
## In a browser: the whole city and everybody in it as well, in a hidden picture of 80 by 40 pixels. A browser hands a model or a texture to the
## graphics card, and asks for its shader, when it is first drawn. Without this the match stutters whenever the camera comes to a new place.
const FAR := 36.0                     # as far as a player can zoom out
var game: MatchView
var eye := Camera3D.new()

func _init(game_: MatchView) -> void:
	game = game_

func _ready() -> void:
	if not Scenery.plain:                 # on the desktop the city is ready; only what flies about would be built in the middle of the first fight
		var seen := _things(Vector2(140, 88) if game.focus.x < 80.0 else Vector2(20, 12))
		for i in 3:
			await RenderingServer.frame_post_draw
		seen.queue_free()
		queue_free()
		return
	var hidden := SubViewport.new()
	hidden.size = Vector2i(80, 40)
	hidden.world_3d = game.get_world_3d()
	hidden.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(hidden)
	eye.fov = game.cam.fov
	eye.far = game.cam.far
	hidden.add_child(eye)
	eye.make_current()
	game.touring = true
	var stops: Array[Vector2] = []
	for z in 4:
		for x in 4:
			stops.append(Vector2(20 + 40 * x, 12 + 25 * z))
	var here := game.focus
	stops.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(here) < b.distance_squared_to(here))
	for p in stops:
		_look(p)
		await RenderingServer.frame_post_draw
	game.touring = false
	var things := _things(stops[-1])      # at the other end of the city, where nobody is looking
	for i in 3:
		await RenderingServer.frame_post_draw
	things.queue_free()
	queue_free()

func _look(p: Vector2) -> void:
	eye.position = Vector3(p.x, FAR * 0.84, p.y + FAR * 0.58)
	eye.look_at(Vector3(p.x, 0, p.y - 0.2))

## Every sculpted model side by side, and one of each kind of effect.
func _things(p: Vector2) -> Node3D:
	var all := Node3D.new()
	game.add_child(all)
	var i := 0
	for key: String in Creatures.keys():
		var m := Creatures.spawn(key, true)
		m.position = Vector3(p.x - 13.0 + (i % 14) * 2.0, 0.0, p.y - 6.0 + (i / 14) * 2.0)
		all.add_child(m)
		i += 1
	var bolt := Fx.bolt_mesh(2.0, 1.0, Color.WHITE)
	bolt.position = Vector3(p.x, 1.0, p.y)
	all.add_child(bolt)
	var fire := Fx.embers(1.0)
	fire.position = Vector3(p.x, 0.5, p.y)
	all.add_child(fire)
	var stroke := Fx.brush_mesh(Color.WHITE)
	stroke.position = Vector3(p.x, 0.1, p.y)
	stroke.scale = Vector3(3.0, 1.0, 1.25)
	all.add_child(stroke)
	game.fx.burst(p, 2.0, Color.WHITE)
	game.fx.cone(p, Vector2.RIGHT, 2.0, 60.0, Color.WHITE)
	game.fx.pillar(p, Color.WHITE)
	for h in game.world.heroes:
		game.fx.scraps(p, h.key)
	for kind in 4:
		game.debris.throw(kind, Vector3(p.x, 1.0, p.y), Vector3.UP, 0.2, Color.WHITE, 0.3)
	return all
