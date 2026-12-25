class_name Stall extends Node3D
## A stall like the ones in San Gregorio Armeno, the street of the crib makers. It has a figure of every hero in bare clay; win a match with one
## and it gets its paint. Built the first time somebody looks at it.
const COLUMNS := 5
const STEP := 0.72            # between figures
const TIER := 0.66            # between shelves
const SIZE := 0.262           # a hero of 1.9 becomes a figure of half a metre
var spots: Array[Vector3] = []          # where each one stands, in the order of the roster
var figures: Array[Rig] = []

func build(won: Dictionary) -> void:
	var c := City.new()
	c.rng.seed = 21
	c.ground = func(_p: Vector2) -> float: return 0.0
	c.street = func(_p: Vector2) -> float: return 9.0
	c._open(Vector2.ZERO)
	var wood := Color(0.42, 0.26, 0.15)
	var dark := Color(0.24, 0.14, 0.09)
	var wide := COLUMNS * STEP * 0.5 + 0.12
	c._box(Vector2(0, -0.42), Vector2(wide + 0.06, 0.04), 0.0, 2.95, Color(0.20, 0.27, 0.33))          # blue paper behind, like a night sky
	for i in 60:
		var p := Vector3(c.rng.randf_range(-wide, wide), c.rng.randf_range(0.8, 2.85), -0.375)
		c._bar(p, p + Vector3(0.018, 0.0, 0), 0.007, Color(1.0, 0.86, 0.50), City.GLOW)
	for x: float in [-wide, wide]:
		c._box(Vector2(x, -0.02), Vector2(0.05, 0.42), 0.0, 2.95, dark)
	for t in 3:
		var y := 0.74 + t * TIER
		c._box(Vector2(0, -0.06), Vector2(wide, 0.36), y - 0.05, y, wood)
		c._box(Vector2(0, 0.31), Vector2(wide, 0.025), y - 0.09, y + 0.015, dark)
		for i in COLUMNS:
			var at := Vector3((i - 2) * STEP, y, -0.04)
			c._turned(Vector2(at.x, at.z), y, [[0.0, 0.20], [0.03, 0.20], [0.05, 0.17], [0.051, 0.0]], 20, dark)
			for k in 9:                                   # a little moss and cork, as every crib has
				var a := c.rng.randf() * TAU
				c._turned(Vector2(at.x, at.z) + Vector2.from_angle(a) * 0.165, y + 0.05, [[-0.02, 0.0], [0.0, 0.022], [0.02, 0.0]], 5, [Color(0.24, 0.42, 0.16), Color(0.58, 0.42, 0.24)][k % 2], City.LEAF)
			spots.append(at + Vector3(0, 0.05, 0))
	c._box(Vector2(0, 0.0), Vector2(wide + 0.02, 0.38), 0.0, 0.60, Color(0.50, 0.14, 0.12))               # the cloth in front
	for i in 14:
		var x := lerpf(-wide - 0.12, wide + 0.12, (i + 0.5) / 14.0)
		c._box(Vector2(x, 0.16), Vector2((wide + 0.12) / 14.0, 0.66), 2.95, 2.99, Color(0.95, 0.92, 0.84) if i % 2 else Color(0.18, 0.46, 0.26))
		c._box(Vector2(x, 0.82), Vector2((wide + 0.12) / 14.0, 0.012), 2.80, 2.99, Color(0.95, 0.92, 0.84) if i % 2 else Color(0.18, 0.46, 0.26))
	for i in 13:
		var t := i / 12.0
		var q := Vector3(lerpf(-wide, wide, t), 2.74 - 0.10 * absf(sin(t * PI * 3.0)), 0.40)
		c._turned(Vector2(q.x, q.z), q.y - 0.05, [[0.0, 0.0], [0.03, 0.032], [0.07, 0.028], [0.10, 0.012]], 7, Color(1.0, 0.78, 0.44), City.GLOW)
	var sm := c.finish(self)
	sm.set_shader_parameter("use_fog", false)
	sm.set_shader_parameter("dusk", 0.9)
	sm.set_shader_parameter("building", 0.0)
	for x: float in [-1.0, 1.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(x * 1.1, 2.5, 1.7)
		l.light_color = Color(1.0, 0.80, 0.55)
		l.light_energy = 2.7
		l.omni_range = 4.6
		l.shadow_enabled = false
		add_child(l)
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color(0.50, 0.27, 0.17)
	clay.roughness = 0.95
	var order := roster()
	for i in order.size():
		var r := Rig.make(order[i])
		r.scale = Vector3.ONE * SIZE
		r.position = spots[i]
		r.rotation.y = -PI * 0.5 + 0.30 - 0.10 * (i % COLUMNS - 2)
		add_child(r)
		r.clock = 1.0 + i
		r.cast(3, 0.4)                                    # caught in the middle of their best moment
		for k in 9:
			r.animate(0.04)
		if r.glow_light:
			r.glow_light.visible = false
		if not won.has(order[i]):
			for m in r.skins:
				m.material_override = clay
		figures.append(r)

## Top shelf first, one column for each place in the team.
static func roster() -> Array[String]:
	var out: Array[String] = []
	for t in 3:
		for role: String in Heroes.ROLES:
			out.append(Heroes.for_role(role)[t])
	return out
