class_name Bakery extends Node3D
## Where the soldiers come from. Beside three mouths of each Great Oven stands a baker with a long peel: in it goes, and when a wave is
## due out it comes, and the crew flies off it, glowing, and lands on its feet in the street. Only for the eye: the rules know nothing of it.
const TURN := 0.5                 # how far the Great Ovens are turned, see UnitView
const IN := 2.6                   # seconds before a wave that the peel goes in
const SIZE := 1.62
const REACH := 2.45               # from the middle of the oven to its mouths
var game: MatchView
var hands: Array[Dictionary] = []       # {node, team, lane, mouth, out: away from the oven, at, aim, step}
var last := -1                          # the wave that has been served

func _ready() -> void:
	for team in 2:
		var core: Vector2 = game.world.map.core[team]
		var taken := []
		for lane: int in [1, 0, 2]:
			var len_ := game.world.map.lane_len[lane]
			var way := (game.world.map.lane_point(lane, 6.6 if team == 0 else len_ - 6.6) - core).angle()
			var best := -1
			for k in 4:                     # the free mouth that looks most nearly down this lane
				var a := (TURN if team == 0 else PI - TURN) + k * PI * 0.5
				if not k in taken and (best < 0 or absf(angle_difference(a, way)) < absf(angle_difference((TURN if team == 0 else PI - TURN) + best * PI * 0.5, way))):
					best = k
			taken.append(best)
			var a := (TURN if team == 0 else PI - TURN) + best * PI * 0.5
			var out := Vector2.from_angle(a)
			var side := out.orthogonal() * (1.0 if angle_difference(a, way) > 0.0 else -1.0)       # not in the way of those who come out
			var at := core + out * (REACH + 1.75) + side * 1.9
			var m := Creatures.spawn("baker%d" % team)
			m.scale = Vector3.ONE * SIZE
			m.visibility_range_end = 75.0
			add_child(m)
			hands.append({"node": m, "team": team, "lane": lane, "mouth": core + out * REACH, "out": out, "at": at, "step": 0.0, "seed": team * 0.31 + lane * 0.17})

## The mouth a soldier of this team and lane comes out of.
func mouth(team: int, lane: int) -> Vector2:
	for h in hands:
		if h.team == team and h.lane == lane:
			return h.mouth
	return game.world.map.core[team]

func _process(_dt: float) -> void:
	var w := game.world
	var t := w.t + game.acc
	var due := w.next_wave - t                             # seconds until the next one
	var since := t - (w.next_wave - World.WAVE_EVERY) if w.wave_no > 0 else 99.0
	if w.wave_no != last:
		if last >= 0 and since < 1.0:
			for h in hands:
				if h.mouth.distance_to(game.focus) < 26.0 and w.cores[h.team].alive:
					game.fx.sparks(h.mouth, Color(1.0, 0.62, 0.22), 16, 5.0, 1.2)
					game.fx.dust(h.mouth + h.out * 0.8, 0.9)
					game.fx.glint(h.mouth, Color(1.0, 0.55, 0.20), 6.0, 6.0, 0.7, 1.3)
		last = w.wave_no
	for h in hands:
		var m: MeshInstance3D = h.node
		m.visible = w.cores[h.team].alive and h.at.distance_to(game.focus) < 40.0
		if not m.visible:
			continue
		# 0 resting two steps back, 1 with the peel deep in the fire
		var deep := smoothstep(IN, IN - 0.7, due)
		if since < 0.42:
			deep = 1.0 - smoothstep(0.0, 0.32, since)
		var to: Vector2 = h.mouth - h.at
		var p: Vector2 = h.at + to.normalized() * (0.75 * deep - 0.45)
		var moved := absf(deep - h.step)
		h.step = deep
		var shake := 0.05 * sin(t * 9.0) if due < IN - 0.8 and since > 1.0 else 0.0        # working it under the dough
		m.position = Vector3(p.x, game.scenery.height_at(p), p.y) + Vector3(to.x, 0, to.y).normalized() * shake
		m.rotation.y = -to.angle() + 0.06 * sin(t * 0.8 + h.seed * 20.0) * (1.0 - deep)
		var pose := Vector4(deep * 7.0, clampf(moved * 14.0, 0.0, 0.9), 1.0, h.seed)
		if moved < 0.001:
			pose.x = t * 1.4
			pose.y = 0.05
		if since > 0.9 and since < 3.0:                     # off you go
			pose.z = 0.24 + 0.08 * sin(since * 12.0)
		m.set_instance_shader_parameter("pose", pose)
