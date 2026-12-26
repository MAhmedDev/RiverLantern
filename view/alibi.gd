class_name Alibi extends Node3D
## Now you have seen him: Monsieur Kapi's coat goes up into the air by itself, and on the ground his stripes run round until everybody is dizzy.
const SPIN := 1.25
const FLIGHT := 1.0
var game: MatchView
var at := Vector2.ZERO
var reach := 5.0
var age := 0.0
var coat: MeshInstance3D
var stripes: MeshInstance3D

func _ready() -> void:
	position = Vector3(at.x, game.scenery.foot_y(at), at.y)
	coat = Creatures.spawn("p_coat", true)
	add_child(coat)
	stripes = Fx.disc_mesh(reach, Color(0.96, 0.92, 0.82), 0.0, 0.05, 6.3, 9)
	stripes.position.y = 0.06
	add_child(stripes)
	game.fx.scraps(at, "kapi", 34, 7.5, 1.6)
	_process(0.0)

func _process(dt: float) -> void:
	age += dt
	var u := clampf(age / FLIGHT, 0.0, 1.0)
	coat.position = Vector3(-0.7 * u, 1.0 + 7.6 * u - 6.6 * u * u, -1.5 * u)          # up, and down behind him
	coat.rotation = Vector3(u * 2.2, age * 5.0, u * 1.1)
	coat.scale = Vector3.ONE * 1.25 * (1.0 - smoothstep(0.80, 1.0, u))
	coat.visible = u < 1.0
	stripes.material_override.set_shader_parameter("fill", smoothstep(0.0, 0.16, age) * (1.0 - smoothstep(SPIN - 0.4, SPIN, age)))
	if age > maxf(SPIN, FLIGHT):
		queue_free()
