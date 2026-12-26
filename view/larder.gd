class_name Larder extends Node3D
## The ingredients the animals had stolen: lying in the street, and laid out in front of each Great Oven until there are three.
## Shows what World.food and World.kitchens say, changes nothing.
const HUE := {"mozzarella": Color(1.0, 0.95, 0.82), "anchovies": Color(0.40, 0.72, 1.0), "clams": Color(1.0, 0.66, 0.46)}
const GIVES := {"mozzarella": "health", "anchovies": "damage", "clams": "pace and ability haste"}
const WARM := Color(1.0, 0.72, 0.36)
var game: MatchView
var lying: Array[Dictionary] = []        # {f: the entry in World.food, node, ring}
var trays: Array[Dictionary] = []        # {team, ring, at: three places, nodes, kinds}

func _ready() -> void:
	for team in 2:
		var toward := 1.0 if team == 0 else -1.0
		var tray := {"team": team, "at": [], "nodes": [null, null, null], "kinds": ["", "", ""], "rings": []}
		for i in World.BAG:
			var p := game.world.map.clamp_walk(game.world.map.core[team] + Vector2(-toward * 4.6, (i - 1) * 1.7))
			tray.at.append(p)
			var ring := Fx.disc_mesh(0.72, WARM, 0.14, 0.05)
			ring.position = Vector3(p.x, game.scenery.foot_y(p) + 0.06, p.y)
			ring.visibility_range_end = 70.0
			add_child(ring)
			tray.rings.append(ring)
		trays.append(tray)

func _process(_dt: float) -> void:
	var w := game.world
	var t := w.t + game.acc
	for l in lying.duplicate():
		if not w.food.has(l.f):
			l.node.queue_free()
			l.ring.queue_free()
			lying.erase(l)
	for f in w.food:
		if not lying.any(func(l: Dictionary) -> bool: return is_same(l.f, f)):
			var m := Creatures.spawn("p_" + f.kind)
			var ring := Fx.disc_mesh(World.FOOD_R * 0.8, HUE[f.kind], 0.16, 0.05)
			add_child(m)
			add_child(ring)
			lying.append({"f": f, "node": m, "ring": ring})
	for l in lying:
		var p: Vector2 = l.f.pos
		var seen := game._seen(p)
		var left: float = l.f.until - t
		l.ring.visible = seen
		l.node.visible = seen and (left > 5.0 or fmod(left, 0.5) > 0.16)      # blinks before it is gone
		var y := game.scenery.foot_y(p)
		l.ring.position = Vector3(p.x, y + 0.06, p.y)
		l.node.position = Vector3(p.x, y + 0.75 + 0.12 * sin(t * 2.6 + p.x), p.y)
		l.node.rotation.y = t * 1.1 + p.y
		l.node.scale = Vector3.ONE * 1.35
	for tray in trays:
		var k: Dictionary = w.kitchens[tray.team]
		var near: bool = game.world.map.core[tray.team].distance_to(game.focus) < 45.0 and (game.me == null or tray.team == game.my_team)
		for i in World.BAG:
			var kind: String = k.in[i] if i < k.in.size() else ""
			tray.rings[i].visible = near and w.cores[tray.team].alive
			if kind != tray.kinds[i]:
				if tray.nodes[i]:
					tray.nodes[i].queue_free()
				tray.nodes[i] = null
				tray.kinds[i] = kind
				if kind != "":
					tray.nodes[i] = Creatures.spawn("p_" + kind)
					add_child(tray.nodes[i])
			if tray.nodes[i]:
				var p: Vector2 = tray.at[i]
				tray.nodes[i].visible = near
				var y := game.scenery.foot_y(p) + 0.45
				var into: float = 0.0 if k.done < 0.0 else smoothstep(0.35 + i * 0.12, 0.62 + i * 0.12, 1.0 - (k.done - t) / World.BAKING)      # one after the other into the fire
				var c: Vector2 = p.lerp(game.world.map.core[tray.team], into * 0.62)
				tray.nodes[i].position = Vector3(c.x, y + sin(into * PI) * 2.2 + into * 0.6, c.y)
				tray.nodes[i].rotation.y = t * (0.6 + 6.0 * into) + i
				tray.nodes[i].scale = Vector3.ONE * 1.25 * (1.0 - 0.75 * smoothstep(0.7, 1.0, into))

func news(e: Dictionary) -> void:
	match e.t:
		"food":
			if game.shown(e.u):
				game.fx.ring(e.u.pos, 1.3, HUE[e.kind], 0.5)
			if e.u == game.me:
				game.hud.note("%s: %s while you carry it" % [e.kind.capitalize(), GIVES[e.kind]], HUE[e.kind], 2.2)
				game.sfx.play("buy", 0.6, 1.3)
				game.hud.hints.tell("food")
		"food_lost":
			if e.u == game.me:
				game.hud.note("You dropped what you carried", Color(1.0, 0.6, 0.5), 2.2)
			elif game.shown(e.u):
				game.fx.sparks(e.u.pos, WARM, 10, 3.0, 1.0)
		"food_in":
			if e.team != game.my_team:
				return
			var n: int = game.world.kitchens[e.team].in.size()
			game.fx.ring(game.world.map.core[e.team], 4.5, WARM, 0.7)
			if n < World.BAG:
				game.hud.announce("%s brought ingredients: %d of %d for the pizza" % [e.u.name if e.u != game.me else "You", n, World.BAG], WARM, 2.4)
			if e.u == game.me:
				game.sfx.play("buy", 0.8, 0.9)
		"baking":
			if e.team == game.my_team:
				var c: Vector2 = game.world.map.core[e.team]
				game.fx.sparks(c, Color(1.0, 0.62, 0.22), 24, 5.0, 1.6)
				game.fx.glint(c, Color(1.0, 0.55, 0.20), 6.0, 6.0, 0.9, 1.3)
				game.sfx.at("cafe_lit", c, 1.0)
		"pizza":
			game.hud.announce("%s baked a pizza: %s" % [Game.TEAM[e.team], told(e.on)], Game.TEAM_COLOR[e.team], 3.6)
			game.sfx.play("jackpot", 0.6 if e.team == game.my_team else 0.35, 1.0 if e.team == game.my_team else 0.8)
			for h in game.world.heroes:
				if h.team == e.team and h.alive and game.shown(h):
					game.fx.ring(h.pos, 2.2, WARM, 0.9)
					game.fx.sparks(h.pos, WARM, 14, 3.0, 1.6)
		"pizza_gone":
			if e.team == game.my_team:
				game.hud.note("The pizza is eaten up", Color(0.85, 0.80, 0.72), 2.0)

## What a pizza or a bag gives, in words and numbers. share: 1 on the pizza, World.TASTE in the bag.
static func told(on: Array, share := 1.0) -> String:
	var out: Array[String] = []
	for k: String in World.SLICE:
		var n: float = on.count(k) * share
		if n <= 0.0:
			continue
		match k:
			"mozzarella": out.append("+%s%% health" % _n(World.SLICE[k] * n * 100.0))
			"anchovies": out.append("+%s%% damage" % _n(World.SLICE[k] * n * 100.0))
			"clams": out.append("+%s%% pace, +%s haste" % [_n(World.SLICE[k] * n * 100.0), _n(World.SLICE_HASTE * n)])
	return ", ".join(out)

static func _n(v: float) -> String:
	return "%d" % roundi(v) if absf(v - roundf(v)) < 0.05 else "%.1f" % v
