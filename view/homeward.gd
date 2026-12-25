class_name Homeward extends Node3D
## Going home: while a hero waits, a pizza bakes on the ground round them, slice by slice, for everybody to see how far it is.
## At the end they are whisked off their feet, and land at home. Whoever is hurt before that loses it: it breaks.
const R := 1.75
const LIFT := 0.55             # seconds before the end that they leave the ground
const LAND := 0.45             # and for how long they come down
var game: MatchView
var plates: Dictionary = {}    # hero id -> {node, mat, steam, u}
var landing: Dictionary = {}   # hero id -> seconds since they arrived

func _process(dt: float) -> void:
	if game.world == null:
		return
	var t := game.world.t
	for u: Unit in game.world.heroes:
		var going := u.alive and u.recall_end > 0.0 and game.shown(u)
		if going and not plates.has(u.id):
			_serve(u)
		if plates.has(u.id):
			var p: Dictionary = plates[u.id]
			if going:
				p.done = clampf(1.0 - (u.recall_end - t) / World.RECALL_TIME, 0.0, 1.0)
				p.mat.set_shader_parameter("done", p.done)
				p.steam.speed_scale = 0.7 + 1.6 * p.done
			else:
				if p.done < 0.97 and u.recall_end <= 0.0:         # interrupted
					game.fx.scraps(p.at, "nunzia", 8, 4.0, 1.0)
					game.fx.dust(p.at, 1.2)
				p.node.queue_free()
				plates.erase(u.id)
		if landing.has(u.id):
			landing[u.id] += dt
			if landing[u.id] > LAND + 0.1:
				landing.erase(u.id)

func _serve(u: Unit) -> void:
	var m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(R * 2.0, R * 2.0)
	pl.subdivide_width = 14
	pl.subdivide_depth = 14
	m.mesh = pl
	m.extra_cull_margin = 4.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := Fx.shader_mat("homeward")
	mat.set_shader_parameter("team", game.hud._hue(u))
	m.material_override = mat
	m.position = Vector3(u.pos.x, 0.0, u.pos.y)
	add_child(m)
	var steam := Fx.embers(R)
	steam.amount = 22
	steam.position.y = game.scenery.height_at(u.pos) + 0.1
	m.add_child(steam)
	plates[u.id] = {"node": m, "mat": mat, "steam": steam, "at": u.pos, "done": 0.0}

func arrived(u: Unit) -> void:
	landing[u.id] = 0.0

## How high this hero is off the ground, and how far round they have spun.
func lift(u: Unit) -> Vector2:
	if u.recall_end > 0.0:
		var k := clampf(1.0 - (u.recall_end - game.world.t) / LIFT, 0.0, 1.0)
		return Vector2(k * k * 5.5, k * k * TAU * 1.5)
	if landing.has(u.id):
		var k := clampf(float(landing[u.id]) / LAND, 0.0, 1.0)
		return Vector2(4.5 * (1.0 - k * k), TAU * (1.0 - k))
	return Vector2.ZERO
