class_name Pointer extends Node3D
## Everything that answers the mouse: the cursor's shape says what a click will do, the unit under it is outlined, and every order
## leaves a mark at once. The cursor is the system's own, so it never lags behind the hand.

const FOE := Color(1.0, 0.30, 0.20)
const FRIEND := Color(0.45, 0.85, 1.0)
const WILD := Color(1.0, 0.80, 0.35)
const GO := Color(0.55, 1.0, 0.72)
var game: MatchView
var boat := -1             # the water taxi under the pointer
var hover: Unit
var shape := ""
var pan := Vector2.ZERO                  # which edge the camera is being pushed by
var arrows: Dictionary = {}              # shape -> [texture, hot spot]
var marks: Array[Dictionary] = []
var pool: Array[MeshInstance3D] = []
var ring: MeshInstance3D
var pip: MeshInstance3D
var own: MeshInstance3D                 # the player's ring, drawn over bodies when others crowd in
var own_on := 0.0
var ring_on := 0.0
var pip_on := 0.0
var blink: Dictionary = {}               # unit id -> seconds left of the "you clicked this" flash
static var _lines: Dictionary = {}
static var _shells := {}      # the unit's own shader -> the outline made from it
static var _shader: Shader

func _ready() -> void:
	ring = _quad(1.0, FOE, 1)
	pip = _quad(0.34, GO, 2)
	own = _quad(1.10, GO, 3)
	var over := Shader.new()
	over.code = (load("res://view/marker.gdshader") as Shader).code.replace("render_mode unshaded,", "render_mode unshaded, depth_test_disabled,")
	own.material_override.shader = over
	own.material_override.render_priority = 9
	if DisplayServer.get_name() != "headless":
		_draw_arrows(clampf(get_window().size.y / 900.0, 1.0, 2.4))

func _exit_tree() -> void:
	Input.set_custom_mouse_cursor(null)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# ---------------------------------------------------------------- each frame

func refresh(dt: float) -> void:
	var mp := get_viewport().get_mouse_position()
	var busy: bool = game.over or game.hud.modal() or game.hud.over_ui(mp) or game.hud.map_rect.has_point(mp)
	var was := hover
	hover = null if busy or game.intro > 0.0 else game.unit_under(mp, false)
	boat = -1 if busy or game.intro > 0.0 or game.me == null or game.me.boat >= 0 or (hover != null and hover.team != game.my_team) else game.taxi.under(mp)
	if hover != was:
		_outline(was)
		_outline(hover)
	for id: int in blink.keys():
		blink[id] -= dt
		if blink[id] <= 0.0 or not game.views.has(id):
			blink.erase(id)
			if game.views.has(id):
				_outline(game.views[id].unit)
	# The mouse stays inside the window during play, so an edge can be pushed on a computer with two screens. Pausing frees it. Browsers cannot do this.
	var hold := not OS.has_feature("web") and game.me != null and game.me.is_player and not game.over and not game.paused and bool(game.settings.get("edge_pan", true))
	var mode := Input.MOUSE_MODE_CONFINED if hold else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
	_set_shape(_wanted(busy))
	_marks(dt)

func _wanted(busy: bool) -> String:
	if pan != Vector2.ZERO:
		return "pan%d" % wrapi(roundi(pan.angle() / (PI / 4.0)), 0, 8)
	if busy or game.me == null:
		return "point"
	var foe := hover != null and hover.team != game.my_team
	if game.attack_cursor:
		return "seek_hot" if foe else "seek"
	if game.aim_slot >= 0:
		return "aim"
	if foe:
		return "strike" if game.world.can_target(game.me, hover) else "barred"
	return "friend" if boat >= 0 or hover != null and hover.kind == Unit.Kind.HERO else "point"

func _set_shape(s: String) -> void:
	if s == shape:
		return
	shape = s
	if arrows.has(s):
		Input.set_custom_mouse_cursor(arrows[s][0], Input.CURSOR_ARROW, arrows[s][1])

# ---------------------------------------------------------------- marks on the ground

func _quad(r: float, c: Color, style: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(2, 2)
	pl.subdivide_width = 7
	pl.subdivide_depth = 7
	m.mesh = pl
	m.scale = Vector3.ONE * r
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/marker.gdshader")
	sm.set_shader_parameter("color", c)
	sm.set_shader_parameter("style", float(style))
	sm.render_priority = 3
	m.material_override = sm
	m.extra_cull_margin = 4.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m

## An order was given: on the ground at p, or on a unit.
func click(p: Vector2, c: Color, u: Unit = null) -> void:
	var m: MeshInstance3D = pool.pop_back() if not pool.is_empty() else _quad(1.0, c, 0)
	m.material_override.set_shader_parameter("color", c)
	m.scale = Vector3.ONE * (1.05 if u == null else u.radius + 1.0)
	m.visible = true
	marks.append({"m": m, "t": 0.0, "u": u, "p": p})
	if marks.size() > 5:
		marks[0].t = 1.0
	if u:
		blink[u.id] = 0.16
		_outline(u)

func _marks(dt: float) -> void:
	for k in marks:
		k.t += dt / 0.46
		var m: MeshInstance3D = k.m
		var at: Vector2 = game.drawn_at(k.u) if k.u else k.p
		m.position = Vector3(at.x, 0.05, at.y)
		m.set_instance_shader_parameter("age", k.t)
		if k.t >= 1.0 or (k.u and not k.u.alive):
			m.visible = false
			pool.append(m)
			k.t = 2.0
	marks = marks.filter(func(k: Dictionary) -> bool: return k.t < 1.0)
	var me := game.me
	if me and me.is_player:
		var at := game.drawn_at(me)
		var near := 0
		for l: Array in [game.world.heroes, game.world.minions]:
			for u: Unit in l:
				if u != me and u.alive and absf(u.pos.x - at.x) < 1.7 and absf(u.pos.y - at.y) < 1.7 and game.shown(u):
					near += 1
		own_on = lerpf(own_on, clampf(near * 0.35, 0.0, 0.85) if me.alive else 0.0, 1.0 - exp(-dt * 8.0))
		own.visible = own_on > 0.02
		own.position = Vector3(at.x, 0.05, at.y)
		own.rotation.y = game.views[me.id].yaw if game.views.has(me.id) else 0.0
		own.set_instance_shader_parameter("age", own_on)
	var foe: Unit = me.target if me and me.alive and me.order in [Unit.Order.ATTACK, Unit.Order.AMOVE] else null
	if foe and foe.alive and game.shown(foe):
		var at := game.drawn_at(foe)
		ring.position = Vector3(at.x, 0.05, at.y)
		ring.scale = Vector3.ONE * (foe.radius + 0.55)
		ring_on = minf(1.0, ring_on + dt * 10.0)
	else:
		ring_on = maxf(0.0, ring_on - dt * 8.0)
	ring.visible = ring_on > 0.0
	ring.set_instance_shader_parameter("age", ring_on * 0.8)
	var walking := me != null and me.alive and me.is_player and me.order in [Unit.Order.MOVE, Unit.Order.AMOVE] and me.target == null and game.drawn_at(me).distance_to(me.goal) > 1.3
	pip_on = clampf(pip_on + (dt * 5.0 if walking else -dt * 6.0), 0.0, 1.0)
	if walking:
		pip.position = Vector3(me.goal.x, 0.05, me.goal.y)
		pip.material_override.set_shader_parameter("color", GO if me.order == Unit.Order.MOVE else WILD)
	pip.visible = pip_on > 0.0
	pip.set_instance_shader_parameter("age", pip_on * 0.6)

# ---------------------------------------------------------------- outlines

func colour_of(u: Unit) -> Color:
	return Game.friend(FRIEND) if u.team == game.my_team else (WILD if u.team > 1 else Game.foe(FOE))

func _outline(u: Unit) -> void:
	if u == null or not game.views.has(u.id):
		return
	var v: UnitView = game.views[u.id]
	var c := Color(0, 0, 0, 0)
	if blink.has(u.id):
		c = Color(1.0, 0.94, 0.80)
	elif u == hover and u.alive:
		c = colour_of(u)
	for m in v.skins():
		m.material_overlay = null if c.a == 0.0 else _line("hero" if v.rig else "%s%d" % [u.key, u.kind], c, m)

## A shell slightly larger than the body, seen only from inside, so just its rim shows. Creatures move inside their shader,
## so their shell is made from the same shader with the paint replaced.
static func _line(kind: String, c: Color, mesh: MeshInstance3D) -> ShaderMaterial:
	var k := kind + c.to_html()
	if _lines.has(k):
		return _lines[k]
	var m := ShaderMaterial.new()
	if kind == "hero":
		if _shader == null:
			_shader = Shader.new()
			_shader.code = "shader_type spatial;\nrender_mode unshaded, cull_front, shadows_disabled, fog_disabled;\nuniform vec4 line : source_color = vec4(1.0);\nvoid vertex() {\n" + GROW + "}\nvoid fragment() { ALBEDO = line.rgb * 1.4; }\n"
		m.shader = _shader
	else:
		var src: ShaderMaterial = mesh.material_override
		if not _shells.has(src.shader):      # one for all animals and ovens in every colour: building it costs 10 ms, which is felt
			var shell := Shader.new()
			shell.code = _shell(src.shader.code)
			_shells[src.shader] = shell
		m.shader = _shells[src.shader]
		for p: String in ["hip", "leg_swing", "bob", "melts", "beast"]:
			var val: Variant = src.get_shader_parameter(p)
			if val != null:
				m.set_shader_parameter(p, val)
	m.set_shader_parameter("line", c)
	_lines[k] = m
	return m

const GROW := "	{ float far_ = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); VERTEX += normalize(NORMAL + vec3(1e-5)) * far_ * 0.00125; }\n"

static func _shell(code: String) -> String:
	var i := code.find("{", code.find("void vertex()"))
	var depth := 0
	while i < code.length():
		if code[i] == "{": depth += 1
		if code[i] == "}": depth -= 1
		if depth == 0: break
		i += 1
	var head := code.substr(0, i)
	var r := head.find("render_mode")
	head = head.substr(0, r) + "render_mode unshaded, cull_front, shadows_disabled, fog_disabled;\nuniform vec4 line : source_color = vec4(1.0);" + head.substr(head.find(";", r) + 1)
	return head + GROW + "}\nvoid fragment() { ALBEDO = IN(line.rgb) * 1.4; OUT_ALBEDO }\n"

# ---------------------------------------------------------------- cursor pictures

static func _poly(p: Vector2, v: PackedVector2Array) -> float:
	var d := INF
	var inside := false
	var j := v.size() - 1
	for i in v.size():
		d = minf(d, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, v[i], v[j])))
		if (v[i].y > p.y) != (v[j].y > p.y) and p.x < (v[j].x - v[i].x) * (p.y - v[i].y) / (v[j].y - v[i].y) + v[i].x:
			inside = not inside
		j = i
	return -sqrt(d) if inside else sqrt(d)

static func _seg(p: Vector2, a: Vector2, b: Vector2, w: float) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - w

## Paints one cursor from a distance function: a dark rim outside, the given colours inside, and a soft shadow.
static func _paint(size: int, s: float, dist: Callable, tint: Callable) -> ImageTexture:
	var n := ceili(size * s)
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / s
			var d: float = dist.call(p)
			if d > 5.0:
				continue
			var fill := clampf(0.5 - d * s, 0.0, 1.0)
			var rim := clampf(0.5 - (d - 1.9) * s, 0.0, 1.0)
			var c := Color(0.05, 0.035, 0.03).lerp(tint.call(p, d) if fill > 0.0 else Color.BLACK, fill)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, maxf(rim, 0.35 * clampf(1.0 - (d - 1.9) / 3.0, 0.0, 1.0))))
	return ImageTexture.create_from_image(img)

func _draw_arrows(s: float) -> void:
	var tip := PackedVector2Array([Vector2(4, 4), Vector2(30, 16.5), Vector2(18.5, 19.5), Vector2(14.5, 30.5)])
	var spine := (tip[2] - tip[0]).normalized()
	var face := func(light: Color, dark: Color) -> Callable:
		return func(p: Vector2, d: float) -> Color:
			var c := light if spine.cross(p - tip[0]) < 0.0 else dark
			return c.lerp(Color.WHITE, 0.55 * clampf(1.0 + d / 1.6, 0.0, 1.0))
	var add := func(name_: String, size: int, hot: Vector2, dist: Callable, tint: Callable) -> void:
		arrows[name_] = [_paint(size, s, dist, tint), hot * s]
	add.call("point", 34, Vector2(3, 3), func(p: Vector2) -> float: return _poly(p, tip), face.call(Color(1.0, 0.90, 0.66), Color(0.80, 0.56, 0.26)))
	# An enemy: the same tip in red with a small pair of crossed blades
	add.call("strike", 46, Vector2(3, 3), func(p: Vector2) -> float:
		return minf(_poly(p, tip), minf(_seg(p, Vector2(23, 25), Vector2(39, 41), 1.5), _seg(p, Vector2(39, 25), Vector2(23, 41), 1.5))), face.call(Color(1.0, 0.45, 0.30), Color(0.80, 0.12, 0.08)))
	add.call("friend", 44, Vector2(3, 3), func(p: Vector2) -> float:
		return minf(_poly(p, tip), absf(p.distance_to(Vector2(31, 32)) - 6.0) - 1.4), face.call(Color(0.62, 0.95, 1.0), Color(0.16, 0.50, 0.86)))
	add.call("barred", 44, Vector2(3, 3), func(p: Vector2) -> float:
		return minf(_poly(p, tip), minf(absf(p.distance_to(Vector2(31, 32)) - 6.5) - 1.3, _seg(p, Vector2(27, 28), Vector2(35, 36), 1.1))), face.call(Color(0.80, 0.80, 0.82), Color(0.48, 0.48, 0.52)))
	var c := Vector2(24, 24)
	var sight := func(r: float, inner: float, outer: float, dot: float) -> Callable:
		return func(p: Vector2) -> float:
			var q := (p - c).abs()
			if q.y > q.x:
				q = Vector2(q.y, q.x)
			return minf(minf(absf(p.distance_to(c) - r) - 1.2, _seg(q, Vector2(inner, 0), Vector2(outer, 0), 1.3)), p.distance_to(c) - dot)
	var flat := func(col: Color) -> Callable:
		return func(_p: Vector2, d: float) -> Color: return col.lerp(Color.WHITE, 0.35 * clampf(1.0 + d, 0.0, 1.0))
	add.call("seek", 48, c, sight.call(13.0, 9.0, 18.0, 1.6), flat.call(Color(1.0, 0.72, 0.28)))
	add.call("seek_hot", 48, c, sight.call(11.0, 7.0, 19.0, 3.0), flat.call(Color(1.0, 0.25, 0.16)))
	add.call("aim", 48, c, sight.call(9.0, 12.0, 17.0, 1.8), flat.call(Color(0.50, 0.92, 1.0)))
	for i in 8:
		var turn := i * PI / 4.0
		var head := PackedVector2Array([Vector2(16, 0), Vector2(-4, -13), Vector2(1, 0), Vector2(-4, 13)])
		add.call("pan%d" % i, 48, c + Vector2.RIGHT.rotated(turn) * 15.0, func(p: Vector2) -> float: return _poly((p - c).rotated(-turn), head), flat.call(Color(1.0, 0.86, 0.56)))
