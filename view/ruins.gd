class_name Ruins extends Node3D
## Where an oven has been put out, its foot stays: low walls, a heap of brick, embers that cool over two minutes, a thread of smoke.
const COOL := 120.0
var game: MatchView
var heaps := {}              # structure id -> {node, smoke, age}

func tick(dt: float) -> void:
	for s in game.world.structures:
		if s.alive:
			if heaps.has(s.id):
				heaps[s.id].node.queue_free()
				heaps.erase(s.id)
			continue
		if not heaps.has(s.id):
			_leave(s)
		var h: Dictionary = heaps[s.id]
		if h.age > COOL + 1.0:
			continue
		h.age += dt
		var rise := smoothstep(0.5, 1.5, float(h.age))          # comes out of the dust while the oven goes down into it
		h.node.position.y = h.floor - 0.75 * (1.0 - rise)
		var heat := clampf(1.0 - float(h.age) / COOL, 0.0, 1.0)
		h.node.material_override.set_shader_parameter("power", heat)
		h.smoke.set_instance_shader_parameter("heat", rise * sqrt(heat))
		h.smoke.visible = heat > 0.01

func _leave(s: Unit) -> void:
	var great := s.kind == Unit.Kind.CORE
	var n := MeshInstance3D.new()
	n.mesh = Landmarks.mesh("ruin%d" % s.team)
	n.material_override = Landmarks.like("ruin%d" % s.id)
	n.position = Vector3(s.pos.x, 0.0, s.pos.y)
	n.rotation.y = s.id * 2.4
	n.scale = Vector3.ONE * (1.65 if great else 1.0)
	add_child(n)
	var smoke := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 4.4) * (1.5 if great else 1.0)
	smoke.mesh = q
	smoke.material_override = Fx.shader_mat("wisp")
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.position = Vector3(s.pos.x, q.size.y * 0.5 + 0.1, s.pos.y)
	smoke.set_instance_shader_parameter("seed", fposmod(s.id * 0.37, 1.0))
	add_child(smoke)
	heaps[s.id] = {"node": n, "smoke": smoke, "age": 0.0, "floor": game.scenery.height_at(s.pos) - 0.03}
