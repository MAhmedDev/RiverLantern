class_name HighWater extends Node3D
## Five in the morning: the river stands up all round Señor Bufeo and runs outwards as far as it strikes.
const PIECES := 11
const RUN := 0.42
const FALL := 0.30
var game: MatchView
var at := Vector2.ZERO
var reach := 5.5
var age := 0.0
var walls: Array[MeshInstance3D] = []

func _ready() -> void:
	position = Vector3(at.x, game.scenery.foot_y(at), at.y)
	for i in PIECES:
		var w := Creatures.spawn("p_wave", true)
		w.rotation.y = -TAU * i / PIECES
		add_child(w)
		walls.append(w)
	game.fx.scraps(at, "ngubu", 40, 8.0, 2.4)
	_process(0.0)

func _process(dt: float) -> void:
	age += dt
	var u := clampf(age / RUN, 0.0, 1.0)
	var r := lerpf(0.9, reach - 0.4, 1.0 - pow(1.0 - u, 1.8))
	var down := clampf((age - RUN) / FALL, 0.0, 1.0)
	var wide := TAU * r / PIECES / 4.3                    # each piece is 4.9 wide: they always close the ring
	for i in PIECES:
		var a := TAU * i / PIECES
		walls[i].position = Vector3(cos(a) * r, -0.9 * down, sin(a) * r)
		walls[i].scale = Vector3(0.75, (0.45 + 0.65 * sin(minf(1.0, u * 1.3) * PI * 0.62)) * (1.0 - 0.85 * down), wide)
	if age > RUN + FALL:
		queue_free()
