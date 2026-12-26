class_name Panaro extends Node3D
## 'O panaro: the grandmothers on their balconies, and the baskets they let down on a rope. Shows what World.baskets says, changes nothing.
const BIG := 1.45
const LOAD := 1.15
const TAKE := ["Take, take! It is still warm!", "You there! You look hungry!", "Quick, before it gets cold!", "Mind the rope!"]
const BYE := ["So thin... eat!", "And send the basket back up!", "Say hello to your mother!", "Put on a scarf!"]
const WARM := Color(1.0, 0.80, 0.42)

var game: MatchView
var homes: Array[Dictionary] = []       # {pair, side, floor, foot, high: how far up the balcony is, granny, basket, rope, ring, down: 0 up to 1 down, full, words, since}

func _ready() -> void:
	var line := CylinderMesh.new()
	line.top_radius = 0.022
	line.bottom_radius = 0.022
	line.height = 1.0
	line.radial_segments = 5
	line.rings = 0
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color(0.72, 0.60, 0.40)
	for pair in game.world.map.basket_houses.size():
		for side in 2:
			var foot: Vector2 = game.world.map.basket_houses[pair][side]
			var g: float = game.scenery.height_at(foot + Vector2(0, 0.5))
			var high := 2.8                              # the second floor, or the first where there is no other
			for f: Array in game.scenery.city.fronts:
				if foot.distance_to(f[0]) < 1.2 and f[3] < 4.0:
					high = 1.5
			var granny := Creatures.spawn("signora", true)
			granny.position = Vector3(foot.x, g + high, foot.y + 0.30)
			granny.rotation.y = -PI * 0.5
			granny.scale = Vector3.ONE * BIG
			var basket := Creatures.spawn("panaro", true)
			basket.scale = Vector3.ONE * LOAD
			var rope := MeshInstance3D.new()
			rope.mesh = line
			rope.material_override = hemp
			for n: MeshInstance3D in [granny, basket, rope]:
				n.visibility_range_end = 80.0
				add_child(n)
			var ring := Fx.disc_mesh(World.BASKET_R, WARM, 0.10, 0.03)
			var at := game.world.basket_spot(pair, side)
			ring.position = Vector3(at.x, game.scenery.foot_y(at) + 0.06, at.y)
			ring.visible = false
			add_child(ring)
			homes.append({"pair": pair, "side": side, "floor": g, "high": high, "foot": foot, "granny": granny, "basket": basket, "rope": rope, "ring": ring, "down": 0.0, "words": "", "since": -99.0})

func _process(dt: float) -> void:
	var b := game.world.baskets
	var t := game.world.t
	for h in homes:
		var out: bool = b.pair == h.pair and b.left[h.side]
		h.down = move_toward(h.down, 1.0 if out else 0.0, dt * (0.55 if out else 0.8))
		h.ring.visible = out
		if out:
			h.ring.material_override.set_shader_parameter("color", Color(WARM, 0.40 + 0.18 * sin(t * 4.0)))
		var k := smoothstep(0.0, 1.0, h.down)
		var foot: Vector2 = h.foot
		var hand := Vector3(foot.x, h.floor + h.high + 0.62, foot.y + 0.92)
		var sway := (0.03 + 0.16 * k) * sin(t * 1.9 + foot.x)
		var low := Vector3(foot.x + sway, lerpf(h.floor + h.high - 0.60, h.floor + 0.45, k), foot.y + 0.98)
		var knot := low + Vector3(0, 0.88 * LOAD, 0)
		h.basket.position = low
		h.basket.rotation = Vector3(0, sin(t * 0.7 + foot.x) * 0.5, sway * 0.4)
		var way: Vector3 = hand - knot
		var long := maxf(0.05, way.length())
		h.rope.transform = Transform3D(Basis(Quaternion(Vector3.UP, way / long)).scaled_local(Vector3(1, long, 1)), (hand + knot) * 0.5)
		# she puts her back into it
		var pull := sin(t * 7.0) * 0.05 if h.down > 0.02 and h.down < 0.98 else 0.0
		h.granny.position.y = h.floor + h.high + absf(pull) * 0.3

func news(e: Dictionary) -> void:
	match e.t:
		"basket_down":
			for h in homes:
				if h.pair == e.pair:
					_talk(h, TAKE)
					game.sfx.at("rattle", h.foot, 0.5, 1.3)
			var me := game.me
			if me and me.pos.distance_to(game.world.basket_spot(e.pair, 0)) < 24.0 or me and me.pos.distance_to(game.world.basket_spot(e.pair, 1)) < 24.0:
				game.hud.hints.tell("basket")
		"basket_taken":
			for h in homes:
				if h.pair == e.pair and h.side == e.side:
					_talk(h, BYE)
			if game.shown(e.u):
				game.fx.ring(e.u.pos, 1.7, WARM, 0.6)
				game.fx.sparks(e.u.pos, WARM, 10, 2.2, 1.6)
				game.sfx.at("heal", e.u.pos, 0.6, 1.2)
			if e.u == game.me:
				game.hud.number({"gold": true, "pos": e.u.pos, "amount": int(World.BASKET_GOLD)})

func _talk(h: Dictionary, what: Array) -> void:
	h.words = what[randi() % what.size()]
	h.since = game.world.t
