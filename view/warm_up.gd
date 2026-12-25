class_name WarmUp extends Node3D
## Makes one of everything a match will show, far out of sight, while the title screen is up. The engine builds the programs the
## graphics card needs for a thing when it first enters the scene, which takes tens of milliseconds each on a first run: a stutter in
## the first fight unless it happens here. Works through a list, one thing per frame, then removes itself.
const FAR := Vector2(4000, 4000)
var jobs: Array[Callable] = []
var fx: Fx
var rest := 1.0

func _ready() -> void:
	fx = Fx.new()
	add_child(fx)
	var c := Color(0.5, 0.8, 1.0)
	for n: String in ["disc", "bolt", "beam", "thread", "marker"]:
		jobs.append(func() -> void: _show(_quad(n)))
	jobs.append(func() -> void: fx.burst(FAR, 2.0, c))
	jobs.append(func() -> void: fx.ring(FAR, 2.0, c))
	jobs.append(func() -> void: fx.cone(FAR, Vector2.RIGHT, 4.0, 60.0, c))
	jobs.append(func() -> void: fx.sparks(FAR, c))
	jobs.append(func() -> void: fx.dust(FAR, 2.0))
	jobs.append(func() -> void: fx.pillar(FAR, c))
	jobs.append(func() -> void: fx.click(FAR, true))
	for d: String in ["res://art/creatures"]:
		for f in DirAccess.get_files_at(d):
			if f.get_extension() == "bin":
				jobs.append(func() -> void: _show(Creatures.spawn(f.get_basename())))
	for k: String in Heroes.DB:
		jobs.append(func() -> void: _show(Rig.make(k)))

func _show(n: Node3D) -> void:
	n.position = Vector3(FAR.x, 0, FAR.y)
	add_child(n)

func _quad(shader: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	m.material_override = Fx.shader_mat(shader)
	return m

func _process(dt: float) -> void:
	if not jobs.is_empty():
		jobs.pop_front().call()
		return
	rest -= dt       # give the last ones time to be built before they go
	if rest < 0.0:
		queue_free()
