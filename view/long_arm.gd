class_name LongArm extends Node3D
## Pelejo's arm when it reaches much further than an arm should: from his left hand to the paw that flies as a shot, and back again with it.
## Monsieur Kapi's tongue does the same, from his mouth.
const HOME := 0.30            # seconds it takes to come back
var game: MatchView
var view: UnitView
var shot: Shot
var paw: MeshInstance3D
var arm: MeshInstance3D
var tip := Vector3.INF
var far := Vector3.INF
var back := 0.0
var tongue := false

func _ready() -> void:
	paw = Creatures.spawn("p_lick" if tongue else "p_paw", true)
	arm = Creatures.spawn("p_tongue" if tongue else "p_reach", true)
	add_child(arm)
	add_child(paw)
	visible = false

func _process(dt: float) -> void:
	if not is_instance_valid(view) or view.rig == null or view.dying >= 0.0:
		queue_free()
		return
	var rig: Rig = view.rig
	var hand := rig.mouth() if tongue else rig.sk.global_transform * rig.sk.get_bone_global_pose(rig.id.fore_l).origin
	if game.world.shots.has(shot):
		var p := shot.pos + shot.dir * minf(shot.speed * game.acc, shot.left)
		far = Vector3(p.x, hand.y * (0.7 if tongue else 0.4) + (0.2 if tongue else 0.5), p.y)
		tip = far
	elif far == Vector3.INF:
		queue_free()
		return
	else:
		back += dt / HOME
		tip = far.lerp(hand, minf(1.0, back * back * (3.0 - 2.0 * minf(back, 1.0))))
	rig.reaching = back < 0.9
	if back >= 1.0:
		queue_free()
		return
	visible = view.visible or game.fog_at_point(Vector2(tip.x, tip.z)) > 0.4
	var way := tip - hand
	var long := maxf(way.length(), 0.05)
	way /= long
	var side := way.cross(Vector3.UP).normalized()
	var turn := Basis(way, side.cross(way), side)
	arm.global_transform = Transform3D(turn * Basis.from_scale(Vector3(long, 1, 1)), hand)
	paw.global_transform = Transform3D(turn, tip)
	paw.scale = Vector3.ONE * 1.25

func _exit_tree() -> void:
	if is_instance_valid(view) and view.rig:
		view.rig.reaching = false
