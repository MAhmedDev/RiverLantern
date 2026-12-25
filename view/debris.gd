class_name Debris extends Node3D
## Loose pieces that fly, bounce, roll and settle, and small creatures that are flung when they fall.
## Only for show: it reads the match and is never read by it, so it cannot change a result.

const MOST := [60, 170, 260]           # pieces at Low, High, Ultra
const GRAVITY := 17.0
enum {STONE, WOOD, SHARD, CLOD}

class Piece:
	var kind := STONE
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var turn := Basis.IDENTITY
	var axis := Vector3.UP
	var spin := 0.0
	var size := 0.2
	var color := Color.WHITE
	var wait := 0.0                    # seconds before it breaks loose
	var life := 4.0
	var resting := false

var game: MatchView
var pieces: Array[Piece] = []
var flung: Array[Dictionary] = []      # fallen minions still tumbling
var blows: Dictionary = {}             # unit id -> direction and strength of the hit that felled it
var layers: Array[MultiMesh] = []
var most := 170
var drawn := 0
var rng := RandomNumberGenerator.new() # its own dice, so that the match's stay untouched
var trail_at := 0.0

func _init(game_: MatchView) -> void:
	game = game_

func _ready() -> void:
	most = MOST[clampi(int(game.settings.get("quality", 1)), 0, 2)]
	for kind in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _shape(kind)
		mm.instance_count = most
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = stuff(kind)
		mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(240, 40, 180))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind < SHARD and most > 60 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		layers.append(mm)

## What a piece is made of.
static func stuff(kind: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.25 if kind == SHARD else 0.92
	if kind == SHARD:
		m.emission_enabled = true
		m.emission = Color(0.25, 0.28, 0.32)
	elif kind != WOOD:
		m.albedo_texture = Scenery.tex("rock_albedo")
		m.normal_enabled = true
		m.normal_texture = Scenery.tex("rock_normal")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.6
		m.albedo_color = Color(2.0, 2.0, 2.0)
	return m

## A plank, a splinter, or a lump: a ball cut flat on a few sides, about one unit across.
func _shape(kind: int) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + kind
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 5
	var src: Array = ball.get_mesh_arrays()
	var pts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var stretch: Vector3 = [Vector3(1.6, 1.0, 1.2), Vector3(1.5, 0.17, 0.32), Vector3(1.1, 0.13, 0.5), Vector3(1.4, 1.0, 1.2)][kind]
	var cuts: Array[Plane] = []
	if kind == WOOD:
		for n: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			cuts.append(Plane(n, 0.26))
	else:
		for n: Vector3 in [Vector3(1, 0.2, 0.1), Vector3(-1, 0.3, -0.2), Vector3(0.2, 1, -0.2), Vector3(-0.1, -1, 0.2), Vector3(0.1, 0.2, 1), Vector3(-0.3, 0.1, -1), Vector3(1, 1, 1)]:
			cuts.append(Plane((n + Vector3(dice.randfn(), dice.randfn(), dice.randfn()) * 0.15).normalized(), dice.randf_range(0.22, 0.33)))
	for i in pts.size():
		for c in cuts:
			var over := c.distance_to(pts[i])
			if over > 0.0:
				pts[i] -= c.normal * over
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k: int in src[Mesh.ARRAY_INDEX]:
		st.set_color(Color.WHITE)
		st.add_vertex(pts[k] * stretch)
	st.generate_normals()
	return st.commit()

func throw(kind: int, pos: Vector3, vel: Vector3, size: float, color: Color, life := 4.0, wait := 0.0) -> void:
	if pieces.size() >= most:
		pieces.remove_at(0)
	var p := Piece.new()
	p.kind = kind
	p.pos = pos
	p.vel = vel
	p.size = size
	p.color = color * rng.randf_range(0.75, 1.15)
	p.axis = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1.01)).normalized()
	p.turn = Basis(p.axis, rng.randf() * TAU)
	p.spin = rng.randf_range(4.0, 14.0)
	p.life = life * rng.randf_range(0.8, 1.2)
	p.wait = wait
	pieces.append(p)

## Pieces bursting out of a spot. `lean` tips the spray toward one side.
func spray(kind: int, at: Vector2, h: float, n: int, speed: float, size: float, color: Color, lean := Vector2.ZERO, life := 3.0) -> void:
	if most <= 60:
		n = ceili(n * 0.4)
	for i in n:
		var d := Vector2.RIGHT.rotated(rng.randf() * TAU)
		var out := (d * rng.randf_range(0.3, 1.0) + lean) * speed
		throw(kind, Vector3(at.x + d.x * 0.25, h, at.y + d.y * 0.25), Vector3(out.x, speed * rng.randf_range(0.5, 1.25), out.y), size * rng.randf_range(0.5, 1.3), color, life)

func _seen(p: Vector2) -> bool:
	return p.distance_to(game.focus) < game.zoom * 1.6 and game._seen(p)

# ---------------------------------------------------------------- what the match tells us

func on_event(e: Dictionary) -> void:
	match e.t:
		"dmg":
			if e.v.kind == Unit.Kind.MINION and e.v.hp <= 0.0 and e.u != null:
				blows[e.v.id] = (e.v.pos - e.u.pos).normalized() * clampf(e.amount / e.v.max_hp * 3.0, 0.35, 1.5)
		"die":
			_fallen(e.v)
		"tower":
			_collapse(e.v.pos, 5.4, 70, e.v.team)
		"win":
			_collapse(game.world.cores[1 - e.team].pos, 6.5, 100, 1 - e.team)
		"burst":
			if _seen(e.pos):
				var glassy: bool = e.u.key == "fiammetta"
				var c: Color = Heroes.DB[e.u.key].color.lightened(0.35) if glassy else Color(0.25, 0.20, 0.14)
				spray(SHARD if glassy else CLOD, e.pos, 0.2, int(5 + e.r * 3.0), 2.2 + e.r * 0.9, 0.26 if glassy else 0.17, c, Vector2.ZERO, 2.2)
				_kick(e.pos, e.r + 1.0)
		"bump":
			if _seen(e.u.pos):
				var wall: Vector2 = e.u.pos + e.dir * 0.6
				spray(STONE, wall, 0.9, 7, 2.6, 0.2, Color(0.46, 0.44, 0.41), -e.dir * 0.7)
				game.fx.dust(wall, 1.0)

func _fallen(u: Unit) -> void:
	var blow: Vector2 = blows.get(u.id, Vector2.ZERO)
	blows.erase(u.id)
	if not _seen(u.pos):
		return
	if u.kind == Unit.Kind.MONSTER:
		spray(CLOD, u.pos, 0.4, 14, 2.6, 0.24, Color(0.24, 0.20, 0.15))
	elif u.key == "siege":
		spray(WOOD, u.pos, 0.7, 11, 3.4, 0.5, Color(0.42, 0.29, 0.18), blow * 0.5, 4.0)
		spray(STONE, u.pos, 0.6, 4, 2.6, 0.18, Color(0.33, 0.32, 0.34), blow * 0.4, 4.0)
	elif blow != Vector2.ZERO and game.views.has(u.id):
		var view: UnitView = game.views[u.id]
		if view.mob and flung.size() < 14:
			flung.append({"view": view, "v": Vector3(blow.x * 3.6, 1.8 + blow.length() * 1.7, blow.y * 3.6), "o": Vector3.ZERO, "tip": 0.0, "axis": Vector3(blow.y, 0.0, -blow.x).normalized(), "rate": 3.0 + blow.length() * 3.5, "yaw": view.mob.rotation.y})

func _collapse(at: Vector2, high: float, n: int, team: int) -> void:
	if not _seen(at):
		return
	if most <= 60:
		n = 22
	for i in n:
		var h := rng.randf_range(0.6, high)
		var d := Vector2.RIGHT.rotated(rng.randf() * TAU)
		var out := d * rng.randf_range(0.8, 4.4)
		var stone := rng.randf() < 0.85
		throw(STONE if stone else WOOD, Vector3(at.x + d.x * 0.8, h, at.y + d.y * 0.8), Vector3(out.x, rng.randf_range(0.5, 5.0), out.y), rng.randf_range(0.18, 0.70), (Color(0.66, 0.56, 0.44) if team == 0 else Color(0.47, 0.43, 0.50)) if stone else Color(0.36, 0.26, 0.18), 8.0, (1.0 - h / high) * 0.25 + rng.randf() * 0.4)

## A blast also throws whatever already lies there.
func _kick(at: Vector2, r: float) -> void:
	for p in pieces:
		var o := Vector2(p.pos.x, p.pos.z) - at
		var d := o.length()
		if d < r and p.resting:
			var push := (1.0 - d / r) * 6.0
			p.vel += Vector3(o.x / maxf(d, 0.2) * push, push * 0.9, o.y / maxf(d, 0.2) * push)
			p.spin = 9.0
			p.resting = false

## Lets a shot that has run out glide on for a moment and shrink, instead of blinking out.
func let_go(shot: Node3D) -> void:
	var on := Vector3(cos(shot.rotation.y), 0.0, -sin(shot.rotation.y))
	var tw := shot.create_tween().set_parallel()
	tw.tween_property(shot, "position", shot.position + on * 0.7 + Vector3(0, -0.5, 0), 0.13)
	tw.tween_property(shot, "scale", Vector3.ONE * 0.05, 0.13)
	tw.chain().tween_callback(shot.queue_free)

# ---------------------------------------------------------------- motion

func _process(dt: float) -> void:
	if game.paused or game.scenery == null:
		return
	dt = minf(dt * game.speed, 0.05)
	_wheels(dt)
	_tumble(dt)
	var i := pieces.size() - 1
	while i >= 0:
		var p := pieces[i]
		if p.wait > 0.0:
			p.wait -= dt
		else:
			p.life -= dt
			if p.life <= 0.0:
				pieces.remove_at(i)
			elif not p.resting:
				_fly(p, dt)
		i -= 1
	if drawn > 0 or not pieces.is_empty():
		_draw_pieces()

func _fly(p: Piece, dt: float) -> void:
	p.vel.y -= GRAVITY * dt
	p.pos += p.vel * dt
	p.turn = p.turn.rotated(p.axis, p.spin * dt)
	var at := Vector2(p.pos.x, p.pos.z)
	var land := game.scenery
	var ground := land.height_at(at)
	if ground < River.WATER_Y - 0.05 and p.pos.y < River.WATER_Y:
		p.vel *= maxf(0.0, 1.0 - dt * 7.0)       # water slows it, and it sinks
		p.spin *= maxf(0.0, 1.0 - dt * 5.0)
	var low := ground + p.size * 0.2
	if p.pos.y >= low:
		return
	p.pos.y = low
	# Bounce off the slope it landed on, losing speed, and roll the way it moves.
	var n := Vector3(land.height_at(at - Vector2(0.4, 0)) - land.height_at(at + Vector2(0.4, 0)), 0.8, land.height_at(at - Vector2(0, 0.4)) - land.height_at(at + Vector2(0, 0.4))).normalized()
	var into := p.vel.dot(n)
	if into < 0.0:
		var along := p.vel - n * into
		var bounce := 0.0 if into > -1.2 else -into * (0.34 if p.kind == STONE else 0.26)
		p.vel = along * (0.72 if bounce > 0.0 else maxf(0.0, 1.0 - dt * 7.0)) + n * bounce
		if along.length() > 0.2:
			p.axis = p.axis.lerp(n.cross(along).normalized(), 0.6).normalized()
			p.spin = along.length() / maxf(0.15, p.size * 0.5) * 0.8
	if p.vel.length() < 0.35 and n.y > 0.8:
		p.resting = true

func _draw_pieces() -> void:
	var count := [0, 0, 0, 0]
	for p in pieces:
		if p.wait > 0.0:
			continue
		var mm := layers[p.kind]
		var k: int = count[p.kind]
		count[p.kind] += 1
		mm.set_instance_transform(k, Transform3D(p.turn * p.size * clampf(p.life * 2.0, 0.02, 1.0), p.pos))
		mm.set_instance_color(k, p.color)
	drawn = 0
	for kind in 4:
		layers[kind].visible_instance_count = count[kind]
		drawn += count[kind]

## Fallen minions fly back from the blow, tip over and bounce once while they fade.
func _tumble(dt: float) -> void:
	var i := flung.size() - 1
	while i >= 0:
		var f := flung[i]
		var view: UnitView = f.view if is_instance_valid(f.view) else null
		if view == null or view.mob == null or view.dying > 1.5:
			flung.remove_at(i)
		else:
			f.v.y -= GRAVITY * 0.8 * dt
			f.o += f.v * dt
			if f.o.y < 0.0:
				f.o.y = 0.0
				f.v = Vector3(f.v.x * 0.45, -f.v.y * 0.3 if f.v.y < -1.5 else 0.0, f.v.z * 0.45)
				f.rate *= 0.35
			f.tip = minf(1.45, f.tip + f.rate * dt)
			view.mob.position = f.o + Vector3(0, 0.12 * sin(f.tip), 0)
			var kept := view.mob.scale
			view.mob.basis = (Basis(f.axis, f.tip) * Basis(Vector3.UP, f.yaw)).scaled_local(kept)
		i -= 1

## Rolling millstones throw up earth behind them.
func _wheels(dt: float) -> void:
	trail_at -= dt
	if trail_at > 0.0:
		return
	trail_at = 0.05
	for s in game.world.shots:
		if s.slot >= 0 and s.src.key == "concetta" and _seen(s.pos):
			var side := s.dir.orthogonal() * rng.randf_range(-0.3, 0.3)
			throw(CLOD, Vector3(s.pos.x + side.x, 0.15, s.pos.y + side.y), Vector3(-s.dir.x * 2.0 + side.x * 5.0, rng.randf_range(2.0, 3.6) * (0.7 + s.width * 0.4), -s.dir.y * 2.0 + side.y * 5.0), 0.10 + s.width * 0.09, Color(0.28, 0.22, 0.15), 1.4)
