class_name Awareness extends Control
## Helps the player notice things, without doing anything for them:
##   - ground marks where a dangerous shot, charge or burst is about to come out
##   - arrows at the screen edge for shots on their way and enemies walking up from outside the picture
##   - small lamps under enemy health bars: which abilities they have been seen to spend
##   - a thin bar under your own health bar that shows the rhythm of your weapon
## It only uses what the player's team can see.
var game: MatchView
var bars: Overlay              # draws the health bars and knows how far each one is raised
var tells: Dictionary = {}       # hero id -> mesh on the ground
var warned: Dictionary = {}      # shot id -> true once its sound has played
var clock := 0.0

func _init(g: MatchView) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func sync(dt: float) -> void:
	clock += dt
	_tells()
	queue_redraw()

# ---------------------------------------------------------------- ground marks

## Stuns, roots and ultimates that travel in a line or burst around their caster.
static func marked(a: Dictionary, slot: int) -> bool:
	return a.kind in ["line", "dash", "nova"] and a.has("dmg") and (a.has("stun") or a.has("root") or slot == 3)

func _tells() -> void:
	var w := game.world
	for h in w.heroes:
		var on: bool = h.alive and h.casting() and (game.me == null or h.team != game.my_team) and game.shown(h) and marked(h.ability(h.cast_slot), h.cast_slot)
		var m: MeshInstance3D = tells.get(h.id)
		if not on:
			if m:
				m.queue_free()
				tells.erase(h.id)
			continue
		var a := h.ability(h.cast_slot)
		var c: Color = Game.foe(Color(1.0, 0.30, 0.18)) if game.me else Game.TEAM_COLOR[h.team]
		if m == null:
			m = Fx.disc_mesh(a.radius, c, 0.14, 0.03, 6.3, 1) if a.kind == "nova" else _strip(a, c)
			game.add_child(m)
			tells[h.id] = m
		var at := game.drawn_at(h)
		var dir := (h.cast_aim - h.pos).normalized() if h.cast_aim.distance_to(h.pos) > 0.05 else h.facing
		var mid := at
		if a.kind != "nova":
			mid += dir * float(a.range) * 0.5
			m.rotation.y = -dir.angle()
		m.position = Vector3(mid.x, 0.08, mid.y)
		m.material_override.set_shader_parameter("fill", clampf(1.0 - (h.cast_end - w.t - game.acc) / maxf(0.01, a.cast), 0.0, 1.0))

func _strip(a: Dictionary, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	var wide: float = a.width * 2.0 + 0.3
	if a.get("count", 1) > 1:
		wide = 2.0 * a.range * tan(deg_to_rad(a.spread * 0.5)) * 0.5      # a fan is shown as its average width
	pl.size = Vector2(a.range, wide)
	pl.subdivide_width = clampi(int(a.range * 2.0), 6, 60)
	pl.subdivide_depth = 3
	m.mesh = pl
	m.extra_cull_margin = 4.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := Fx.shader_mat("tell")
	sm.set_shader_parameter("color", c)
	sm.set_shader_parameter("size", pl.size)
	m.material_override = sm
	return m

# ---------------------------------------------------------------- overlay

func _draw() -> void:
	if game == null or game.cam == null or game.me == null or game.hud == null or game.over:
		return
	for h in game.world.heroes:
		if h.alive and h.team != game.my_team and game.shown(h):
			_lamps(h)
	if game.me.alive:
		_rhythm(game.me)
		_edges()

## Where the HUD draws a hero's health bar.
func _bar_at(u: Unit) -> Vector2:
	var p := game.screen_of(game.drawn_at(u), 2.8)
	return p + Vector2(-34.0, -12.0 - bars.lift.get(u.id, 0.0))

func _lamps(h: Unit) -> void:
	if game.world.brains.size() <= game.my_team:
		return      # a staged scene with nobody thinking
	var o := _bar_at(h) + Vector2(0.0, 16.0)
	var known: TeamBrain = game.world.brains[game.my_team]
	for i in 4:
		if h.ranks[i] == 0:
			continue
		var r := Rect2(o + Vector2(i * 22.0, 0.0), Vector2(20.0, 4.0))
		draw_rect(r.grow(1.0), Color(0, 0, 0, 0.75))
		if known.ability_up(h, i):
			draw_rect(r, Color(1.0, 0.80, 0.38))
		else:
			var left: float = known.enemy_cds[h.id][i] - game.world.t
			draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(1.0 - left / maxf(0.1, h.cd_max[i]), 0.0, 1.0), r.size.y)), Color(0.42, 0.42, 0.50))

func _rhythm(u: Unit) -> void:
	var t := game.world.t + game.acc
	if u.windup_target == null and t - u.atk_ready > 1.5:
		return
	var r := Rect2(_bar_at(u) + Vector2(0.0, 16.0), Vector2(86.0, 3.0))
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.7))
	if u.windup_target != null:      # hold still until this is full
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(1.0 - (u.windup_end - t) / u.windup(), 0.0, 1.0), r.size.y)), Color(1.0, 1.0, 1.0))
	else:                            # free to move while it refills
		var f := clampf(1.0 - (u.atk_ready - t) * u.aspd_now, 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), Color(1.0, 0.72, 0.30) if f >= 1.0 else Color(0.62, 0.45, 0.25))

func _edges() -> void:
	var me := game.me
	var view := Rect2(Vector2.ZERO, size)
	for s in game.world.shots:
		if s.team == me.team or s.homing != null or s.slot < 0 or game.fog_at_point(s.pos) < 0.4:
			continue
		var v := me.pos - s.pos
		var along := v.dot(s.dir)
		if along < 0.0 or along > s.left + 1.0 or along / s.speed > 2.5 or absf(v.dot(s.dir.orthogonal())) > s.width + me.radius + 1.2:
			continue
		if view.grow(-10.0).has_point(game.screen_of(s.pos, 1.0)):
			continue
		_arrow(s.pos, Color(1.0, 0.22, 0.12), 26.0 + 5.0 * sin(clock * 22.0), null)
		if not warned.has(s.id):
			warned[s.id] = true
			game.sfx.play("horn", 0.45, 1.8)
	for h in game.world.heroes:
		if not h.alive or h.team == me.team or not game.shown(h):
			continue
		var d := h.pos.distance_to(me.pos)
		if d > 24.0 or view.has_point(game.screen_of(h.pos, 1.0)) or h.vel.dot((me.pos - h.pos).normalized()) < 1.0:
			continue
		_arrow(h.pos, Color(1.0, 0.45, 0.25, clampf(1.6 - d / 20.0, 0.35, 1.0)), 15.0, h)

## Points from the screen edge toward something outside the picture.
func _arrow(p: Vector2, c: Color, s: float, face: Unit) -> void:
	var from := size * 0.5
	var to := game.screen_of(p, 1.0)
	if game.ground_at(from).distance_to(p) > 60.0:
		return
	var dir := (to - from).normalized()
	var box := Rect2(Vector2(84.0, 64.0), size - Vector2(84.0 + 40.0, 64.0 + 150.0))
	var k := INF
	for i in 2:
		if absf(dir[i]) > 0.001:
			var lim: float = box.end[i] if dir[i] > 0.0 else box.position[i]
			k = minf(k, (lim - from[i]) / dir[i])
	var tip := from + dir * k
	var q := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([tip + dir * s * 0.35, tip - dir * s * 0.9 + q * s * 0.95, tip - dir * s * 0.45, tip - dir * s * 0.9 - q * s * 0.95]), Color(0, 0, 0, 0.55 * c.a))
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * s + q * s * 0.75, tip - dir * s * 0.6, tip - dir * s - q * s * 0.75]), c)
	if face:
		var r := Rect2(tip - dir * (s + 22.0) - Vector2(16, 16), Vector2(32, 32))
		draw_rect(r, Color(0.08, 0.06, 0.08, 0.9))
		if game.hud.portraits.has(face.key):
			draw_texture_rect_region(game.hud.portraits[face.key], r, Rect2(36, 40, 288, 288))
		draw_rect(r, c, false, 1.5)
