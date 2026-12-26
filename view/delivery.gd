class_name Delivery extends Node3D
## Somebody rowed out onto the channel and is hungry: the man in his boat, a ring to bring the pizza to, and the boxes on their way.
const WANTS := ["Pizza! Where is my pizza?", "I ordered! I am hungry!", "Extra basil! Hurry!", "It is getting cold, isn't it?"]
const GOLD := Color(1.0, 0.72, 0.36)

var game: MatchView
var man: MeshInstance3D
var ring: MeshInstance3D
var up := 0.0                  # 0 not there, 1 rowed in
var boxes: Dictionary = {}     # hero id -> the box over their head
var glad := 0.0                # seconds left of waving after a delivery
var want := 0
var _place := 0

func _ready() -> void:
	man = Creatures.spawn("customer")
	man.visible = false
	man.rotation_degrees.y = -90.0
	add_child(man)
	ring = Fx.disc_mesh(World.ORDER_R, GOLD, 0.10, 0.03)
	ring.visible = false
	add_child(ring)

func waiting() -> bool:
	return game.world.order.spot >= 0

## Where the boat lies: behind the ring, so that nobody stands in it.
func berth() -> Vector2:
	return game.world.map.order_spots[_place] + Vector2(0, -2.9)

func _process(dt: float) -> void:
	var o := game.world.order
	var t := game.world.t
	if o.spot >= 0 and glad <= 0.0:
		_place = o.spot
	glad = maxf(0.0, glad - dt)
	up = move_toward(up, 1.0 if o.spot >= 0 or glad > 0.0 else 0.0, dt * 1.4)
	var at: Vector2 = game.world.map.order_spots[_place]
	man.visible = up > 0.01
	ring.visible = o.spot >= 0
	ring.position = Vector3(at.x, game.scenery.foot_y(at) + 0.06, at.y)
	if ring.visible:
		ring.material_override.set_shader_parameter("color", Color(GOLD, 0.55 + 0.2 * sin(t * 4.0)))
	var b := berth()
	man.position = Vector3(b.x + (1.0 - smoothstep(0.0, 1.0, up)) * 1.6, -0.30 + 0.05 * sin(t * 1.7), b.y)
	man.scale = Vector3.ONE * 1.35 * smoothstep(0.0, 0.5, up)
	man.rotation.x = 0.045 * sin(t * 1.3)
	# knocks with his fork while he waits, and cheers with it afterwards
	var beat := fposmod(t * (1.6 if glad > 0.0 else 0.75), 1.6)
	man.set_instance_shader_parameter("pose", Vector4(0, 0, clampf(beat, 0.0, 1.0), 0.3))
	for h in game.world.heroes:
		if h.pizza and h.alive and game.shown(h) and game.views.has(h.id):
			if not boxes.has(h.id):
				boxes[h.id] = Creatures.spawn("p_box")
				add_child(boxes[h.id])
			var m: MeshInstance3D = boxes[h.id]
			var v: UnitView = game.views[h.id]
			m.position = v.position + Vector3(0, 4.05 + 0.07 * sin(t * 5.0 + h.id), 0)
			m.rotation = Vector3(0.10 * sin(t * 3.1 + h.id), -h.facing.angle(), 0.10 * sin(t * 4.3 + h.id))
			m.scale = Vector3.ONE * move_toward(m.scale.x if m.has_meta("on") else 0.2, 0.85, dt * 5.0)
			m.set_meta("on", true)
		elif boxes.has(h.id):
			boxes[h.id].queue_free()
			boxes.erase(h.id)

func news(e: Dictionary) -> void:
	match e.t:
		"order":
			want = randi() % WANTS.size()
			glad = 0.0
			_place = e.spot
			game.hud.announce("An order! One pizza for the boat %s" % TownWords.say(game.world.map.town, "orders")[e.spot], GOLD, 4.0)
			game.sfx.play("bell", 0.6, 1.5)
			game.hud.hints.tell("order")
		"order_box":
			if e.u == game.me:
				game.hud.announce("One hot pizza. Take it to the boat %s!" % TownWords.say(game.world.map.town, "orders")[e.spot], GOLD, 3.0)
				game.sfx.play("buy", 0.8)
		"order_lost":
			if game.shown(e.u) or e.by == game.me:
				game.fx.scraps(e.u.pos, "gennaro", 10, 4.0, 0.5)
				game.sfx.at("splat", e.u.pos, 0.8)
		"order_gone":
			game.hud.announce("Nobody came. He is eating biscuits", Color(0.85, 0.80, 0.72), 2.6)
		"order_done":
			var p: Vector2 = game.world.map.order_spots[e.spot]
			glad = 3.0
			game.hud.announce("%s delivered: a tip for everybody" % Game.TEAM[e.team], Game.TEAM_COLOR[e.team], 3.2)
			game.sfx.play("jackpot", 0.6 if e.team == game.my_team else 0.35, 1.15 if e.team == game.my_team else 0.9)
			game.say(e.u, "order", 1.0)
			if game._seen(p):
				game.neighbours.cheer(p, 16.0)
				game.fx.ring(p, World.ORDER_R, Game.TEAM_COLOR[e.team], 0.7)
				game.fx.firework(berth(), Game.TEAM_COLOR[e.team], 0.1, 4.0)
