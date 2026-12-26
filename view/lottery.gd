class_name Lottery extends Node3D
## The lottery table on one of the three bridges: a ring where to stand, and the table itself while numbers are being drawn.
var game: MatchView
var table: MeshInstance3D
var ring: MeshInstance3D
var up := 0.0                  # 0 folded away, 1 standing
var _place := 0

func _ready() -> void:
	table = Creatures.spawn("lotto")
	table.visible = false
	add_child(table)
	ring = Fx.disc_mesh(World.LOTTO_R, Color(1.0, 0.84, 0.42, 0.7), 0.10, 0.03)
	ring.visible = false
	add_child(ring)

func spot(lane: int) -> Vector3:
	var p: Vector2 = game.world.map.lotto_spots[lane]
	return Vector3(p.x, 0.0, p.y)

func _process(dt: float) -> void:
	var l := game.world.lotto
	if l.lane >= 0:
		_place = l.lane
	up = move_toward(up, 1.0 if l.open else 0.0, dt * 3.0)
	table.visible = up > 0.01
	ring.visible = l.lane >= 0
	var at := spot(_place)
	at.y = game.scenery.foot_y(Vector2(at.x, at.z))
	var there := Vector2(at.x, at.z) + World.LOTTO_TABLE
	table.position = Vector3(there.x, clampf(game.scenery.height_at(there), 0.0, 0.32), there.y)
	var s := up * (1.0 + 0.35 * sin(up * PI))
	table.scale = Vector3(0.9, maxf(0.02, s) * 0.9, 0.9)
	ring.position = at + Vector3(0, 0.06, 0)
	if ring.visible:
		var c := Color(1.0, 0.84, 0.42)
		if l.open and l.progress > 0.0 and game._seen(Vector2(at.x, at.z)):
			c = c.lerp(Game.TEAM_COLOR[l.by], 0.85)
		c.a = 0.75 if l.open else 0.35 + 0.25 * sin(game.world.t * 5.0)
		ring.material_override.set_shader_parameter("color", c)

## The crier, the table going up, a winner, or nobody.
func news(e: Dictionary) -> void:
	var p: Vector2 = game.world.map.lotto_spots[e.lane]
	var n: Array = Lines.NUMBERS[e.n]
	var gold := Color(1.0, 0.86, 0.45)
	match e.t:
		"lotto_call":
			game.hud.announce("Lottery at %s: %d, %s" % [game.world.map.lane_names[e.lane], e.n, n[0]], gold, 4.0)
			game.sfx.play("bell", 0.6)
			game.hud.hints.tell("lotto")
		"lotto_open":
			game.fx.ring(p, World.LOTTO_R, gold, 0.6)
			game.sfx.at("rattle", p, 0.9)
		"lotto_gone":
			game.sfx.at("rattle", p, 0.5, 0.8)
		"lotto_won":
			game.hud.announce("%s drew %d: %s" % [Game.TEAM[e.team], e.n, n[1]], Game.TEAM_COLOR[e.team], 3.6)
			game.sfx.play("jackpot", 0.75 if e.team == game.my_team else 0.45, 1.0 if e.team == game.my_team else 0.84)
			game.say(e.u, "lotto", 1.0)
			if game._seen(p):
				game.neighbours.cheer(p, 16.0)
				game.fx.scraps(p, "pasquale", 14, 6.0, 0.6)
				game.fx.firework(p, Game.TEAM_COLOR[e.team], 0.1, 4.0)
				game.fx.firework(p + Vector2(1.2, 0.4), gold, 0.35, 5.0)
			for h in game.world.heroes:
				if h.team == e.team and h.alive and game.shown(h):
					game.fx.pillar(h.pos, gold, 3.0, 0.7)
