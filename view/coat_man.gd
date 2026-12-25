class_name CoatMan extends Node3D
## The man with the coat: turns up in an alley with one thing under the price, and is gone when it is sold. Shows World.coat, changes nothing.
const WARM := Color(1.0, 0.80, 0.42)
const SIZE := 2.75
var game: MatchView
var man: MeshInstance3D
var ring: MeshInstance3D
var parcels: Dictionary = {}       # hero id -> the brick over their head
var up := 0.0                      # 0 not there, 1 there
var _at := Vector2.ZERO

func _ready() -> void:
	man = Creatures.spawn("coatman")
	man.visible = false
	add_child(man)
	ring = Fx.disc_mesh(World.COAT_R, WARM, 0.10, 0.03)
	ring.visible = false
	add_child(ring)

func here() -> bool:
	return game.world.coat.spot >= 0

func _process(dt: float) -> void:
	var w := game.world
	if here():
		_at = w.coat_pos()
	up = move_toward(up, float(here()), dt * 2.2)
	man.visible = up > 0.01
	ring.visible = here()
	var t := w.t + game.acc
	if man.visible:
		var y := game.scenery.foot_y(_at)
		var s := smoothstep(0.0, 1.0, up)
		ring.position = Vector3(_at.x, y + 0.06, _at.y)
		ring.material_override.set_shader_parameter("color", Color(WARM, 0.45 + 0.2 * sin(t * 4.0)))
		man.position = Vector3(_at.x, y, _at.y - 0.7)
		man.scale = Vector3(SIZE * (0.35 + 0.65 * s), SIZE * maxf(0.02, s), SIZE * (0.35 + 0.65 * s))
		man.rotation = Vector3(0.0, -PI * 0.5 + 0.22 * sin(t * 0.9) + (1.0 - s) * 3.0, 0.035 * sin(t * 2.3))      # looks up and down the alley
	for h in w.heroes:
		if h.brick and h.alive and game.shown(h) and game.views.has(h.id):
			if not parcels.has(h.id):
				parcels[h.id] = Creatures.spawn("brick")
				parcels[h.id].scale = Vector3.ONE * 0.9
				add_child(parcels[h.id])
			parcels[h.id].position = game.views[h.id].position + Vector3(0, 4.0 + 0.07 * sin(t * 4.0 + h.id), 0)
			parcels[h.id].rotation.y = t * 0.8
		elif parcels.has(h.id):
			parcels[h.id].queue_free()
			parcels.erase(h.id)

func news(e: Dictionary) -> void:
	match e.t:
		"coat":
			game.hud.announce("The man with the coat is here: %s, %d%% off" % [Items.DB[e.item].name, roundi(World.COAT_OFF * 100.0)], WARM, 4.0)
			game.sfx.play("bell", 0.45, 0.7)
			game.hud.hints.tell("coat")
		"coat_gone":
			game.hud.note("The man with the coat has left", Color(0.85, 0.80, 0.72), 2.0)
		"coat_sold":
			game.fx.ring(e.pos, World.COAT_R, WARM, 0.6)
			if e.u == game.me:
				game.sfx.play("buy", 1.0)
				if e.trick:
					game.sfx.at("slam_wall", e.pos, 0.6)
					game.hud.announce("It was a brick. He kept %d gold. T throws it" % int(World.COAT_FEE), Color(1.0, 0.62, 0.42), 4.0)
				else:
					game.hud.announce("%s is yours" % Items.DB[e.item].name, WARM, 2.6)
			else:
				game.hud.note("%s bought %s from the man with the coat" % [e.u.name, "a brick" if e.trick else Items.DB[e.item].name], WARM, 2.6)
		"brick":
			if game.shown(e.u):
				game.sfx.at("cast_phys", e.u.pos, 0.8, 0.8)
				game.fx.sparks(e.u.pos, Color(0.80, 0.36, 0.22), 6, 2.5)
