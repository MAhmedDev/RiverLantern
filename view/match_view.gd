class_name MatchView extends Node3D
## Runs a match in real time: steps the simulation, draws it, and turns input into commands.

signal finished(world: World)

var main: Node      # view/main.gd: display settings for the pause menu (display_rows, display_step)
var world: World
var me: Unit
var my_team := 0
var settings: Dictionary
var sfx: Sfx
var fx: Fx
var debris: Debris
var scenery: Scenery
var hud: Hud
var aware: Awareness
var pointer: Pointer
var cam: Camera3D
var focus := Vector2(20, 50)
var zoom := 25.0
var locked := true
var paused := false
var speed := 1.0
var acc := 0.0
var views: Dictionary = {}
var shot_views: Dictionary = {}
var zone_views: Dictionary = {}
var cafe_views: Array = []
var lottery: Lottery
var delivery: Delivery
var taxi: Taxi
var panaro: Panaro
var weather: Weather
var tally := {"coffee": {}, "basket": {}, "paid": {}, "bonk": {}, "lotto": {}, "order": {}}      # hero id -> how often, for the prizes at the end
var neighbours: Neighbours
var bakery: Bakery
var dens: Dens
var larder: Larder
var coat_man: CoatMan
var homeward: Homeward
var ruins: Ruins
var traffic: Traffic
var fog_now := PackedFloat32Array()
var fog_goal := PackedFloat32Array()
var fog_static: Dictionary = {}
var fog_tex: ImageTexture
var fog_at := 0.0
var since := 0.0                # time since the panels and the fog were last refreshed
var aim_slot := -1
var attack_cursor := false
var aim_ring: MeshInstance3D
var aim_mark: MeshInstance3D
var hold_move_at := 0.0
var over := false
var paper := Gazette.new()
var drag_from := Vector2.ZERO
var dragging := false
var cost := {}   # smoothed microseconds per stage, printed by the test run
var lap := {}    # the same for the latest frame only, read by tools/cpu_profile.gd
const FW := 80
const FH := 50

var built := false               # everything stands

func setup(world_: World, me_: Unit, settings_: Dictionary, sfx_: Sfx) -> void:
	world = world_
	me = me_
	my_team = me.team if me else 0
	settings = settings_
	sfx = sfx_

func _ready() -> void:
	Creatures.town = world.map.town
	Creatures.warm()
	_terrain()
	fx = Fx.new()
	add_child(fx)
	debris = Debris.new(self)
	add_child(debris)
	cam = Camera3D.new()
	cam.fov = 34
	cam.far = 160
	add_child(cam)
	cam.make_current()
	focus = me.pos if me else Vector2(80, 50)
	fog_now.resize(FW * FH)
	fog_goal.resize(FW * FH)
	fog_tex = ImageTexture.create_from_image(Image.create_empty(FW, FH, false, Image.FORMAT_L8))
	RenderingServer.global_shader_parameter_set("fog_tex", fog_tex)
	for l in world.cafes:
		var post := Creatures.spawn("post")
		post.position = Vector3(l.pos.x, 0, l.pos.y)
		add_child(post)
		var li := OmniLight3D.new()
		li.position = Vector3(0.1, 2.0, 0.35)
		li.omni_range = 9
		li.light_energy = 0.0
		post.add_child(li)
		cafe_views.append({"post": post, "light": li, "lit": 0.0})
	traffic = Traffic.new()
	traffic.game = self
	add_child(traffic)
	lottery = Lottery.new()
	lottery.game = self
	add_child(lottery)
	delivery = Delivery.new()
	delivery.game = self
	add_child(delivery)
	taxi = Taxi.new()
	taxi.game = self
	add_child(taxi)
	panaro = Panaro.new()
	panaro.game = self
	add_child(panaro)
	weather = Weather.new()
	weather.game = self
	add_child(weather)
	ruins = Ruins.new()
	ruins.game = self
	add_child(ruins)
	neighbours = Neighbours.new()
	neighbours.game = self
	add_child(neighbours)
	bakery = Bakery.new()
	bakery.game = self
	add_child(bakery)
	dens = Dens.new()
	dens.game = self
	add_child(dens)
	larder = Larder.new()
	larder.game = self
	add_child(larder)
	homeward = Homeward.new()
	homeward.game = self
	add_child(homeward)
	coat_man = CoatMan.new()
	coat_man.game = self
	add_child(coat_man)
	var pigeons := Pigeons.new()
	pigeons.game = self
	add_child(pigeons)
	aim_ring = Fx.disc_mesh(1.0, Color(0.7, 0.9, 1.0, 0.55), 0.03, 0.012)
	aim_mark = Fx.disc_mesh(1.0, Color(0.7, 0.9, 1.0, 0.8), 0.20, 0.06)
	for m: MeshInstance3D in [aim_ring, aim_mark]:
		m.visible = false
		m.position.y = 0.08
		add_child(m)
	pointer = Pointer.new()
	pointer.game = self
	add_child(pointer)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	aware = Awareness.new(self)
	layer.add_child(aware)
	layer.add_child(hud)
	aware.bars = hud.over
	if City.capodanno():
		var botti := Botti.new()
		botti.game = self
		add_child(botti)
	elif City.natale() and world.t < 1.0:
		hud.announce(TownWords.say(world.map.town, "natale"), Color(1.0, 0.84, 0.45), 4.0)
	sfx.begin(self)
	if DisplayServer.get_name() != "headless":
		add_child(Tour.new(self))
	built = true

func _terrain() -> void:
	var map := world.map
	var img := Image.create_empty(GameMap.W, GameMap.H, false, Image.FORMAT_RGBA8)
	for y in GameMap.H:
		for x in GameMap.W:
			var i := y * GameMap.W + x
			img.set_pixel(x, y, Color(map.walk[i], map.road[i], map.water[i], 1.0 if map.reeds[i] > 0 else 0.0))
	scenery = Scenery.new()
	scenery.world = world
	add_child(scenery)
	Scenery.view_quality(get_tree().root, int(settings.get("quality", 1)))
	scenery.build(map, int(settings.get("quality", 1)), ImageTexture.create_from_image(img))
	scenery.plant_mats.append(UnitView.air_mat())
	UnitView.air_mat().set_shader_parameter("dusk", maxf(scenery.dusk, 0.0))

# ---------------------------------------------------------------- frame

var _t0 := 0
func _lap(k: String) -> void:
	var now := Time.get_ticks_usec()
	lap[k] = now - _t0
	cost[k] = lerpf(cost.get(k, 0.0), now - _t0, 0.05)
	_t0 = now

## How loud the water is where the camera looks: 1 at the seafront of Naples, less by a river, 0 in the alleys.
func _sea() -> float:
	if world.map.town == "naples":
		return maxf(clampf(1.0 - (96.0 - focus.y) / 24.0, 0.0, 1.0), 0.45 * clampf(1.0 - (absf(focus.x - 80.0) - 7.0) / 9.0, 0.0, 1.0))
	var near := 16.0
	for r in 5:
		for a in 8:
			if world.map.water[world.map.cell(focus + Vector2.from_angle(a * TAU / 8.0) * r * 4.0)] == 1:
				near = minf(near, r * 4.0)
	return 0.6 * clampf(1.0 - near / 16.0, 0.0, 1.0)

func _process(dt: float) -> void:
	Sculpts.cast_shades()              # the ovens stand from the first frame on
	_t0 = Time.get_ticks_usec()
	var tick := world.tick
	if not paused and not over:
		acc += minf(dt, 0.1) * speed
		var guard := 0
		while acc >= World.DT and guard < 8 * maxf(1.0, speed):
			acc -= World.DT
			guard += 1
			world.step()
			paper.listen(world)
			_consume_events()
			if world.winner >= 0:
				break
	_held_mouse()
	var alpha := clampf(acc / World.DT, 0.0, 1.0)
	_lap("sim")
	_sync_units(alpha, dt * _flow() if not over else dt)
	ruins.tick(dt * _flow() if not over else dt)
	_lap("units")
	_camera(dt)
	pointer.refresh(dt)
	_lap("pointer")
	_sync_shots(alpha)
	_sync_zones()
	_sync_puddles()
	_sync_cafes(dt)
	_arrive()
	_answer()
	_sync_threads()
	_lap("fx")
	# Work that does not need every frame waits for one without a match step, which evens out frame times.
	since += dt
	if since >= 0.031 and (world.tick == tick or since + dt >= 0.055):
		_sync_fog(since)
		hud.queue_redraw()
		since = 0.0
	else:
		lap["hud"] = 0
	_lap("fog")
	_sync_aim()
	aware.sync(dt)
	scenery.follow(focus, world.heroes, shown)
	sfx.focus = focus
	sfx.tick(dt)
	var sea := _sea()
	sfx.surround(sea, (1.0 - 0.6 * sea) * lerpf(1.0, 0.35, smoothstep(780.0, 1200.0, world.t)))
	hud.refresh()

var pan_speed := Vector2.ZERO
var jolt := Vector2.ZERO       # the camera's kick from a heavy hit, in units of ground
var jolt_v := Vector2.ZERO
var touring := false       # view/tour.gd is showing everything to the graphics card
var intro := 0.0           # counts down while the camera settles at the start of a match

var filming := Callable()       # tools/film.gd moves the camera instead

func _camera(dt: float) -> void:
	if filming.is_valid():
		filming.call(dt)
		return
	if intro > 0.0:
		intro = maxf(0.0, intro - dt / 4.6)
		if intro == 0.0 and me and me.is_player and world.t < 20.0:
			hud.shop_open = true      # the camera has settled: time to buy a first item
	var follow := me != null and (locked or Input.is_key_pressed(KEY_SPACE))
	var push := Vector2.ZERO
	if over:
		focus = focus.lerp(bow, 1.0 - exp(-dt * 2.6))        # the last oven, and the fireworks over it
	elif follow and (me.alive or Input.is_key_pressed(KEY_SPACE)):
		# The hero sits a little above the middle, because the panel at the bottom hides part of the view. Following is exact at a walk
		# and eases into dashes and jumps.
		var v: UnitView = views.get(me.id)
		var goal := drawn_at(me) + Vector2(0, zoom * 0.05)
		if v and v.rig and not v.rig.dashing:
			focus += v.rig.vel * dt * _flow()
		focus = focus.lerp(goal, 1.0 - exp(-dt * 15.0))
		pan_speed = Vector2.ZERO
	else:
		if get_window().has_focus() and settings.get("edge_pan", true) and not hud.modal():
			push = _edge(get_viewport().get_mouse_position(), get_viewport().get_visible_rect().size)
		pointer.pan = push
		if Input.is_key_pressed(KEY_LEFT): push.x -= 1
		if Input.is_key_pressed(KEY_RIGHT): push.x += 1
		if Input.is_key_pressed(KEY_UP): push.y -= 1
		if Input.is_key_pressed(KEY_DOWN): push.y += 1
		# Reaches full speed within a tenth of a second, stops sooner, and covers the same part of the screen at every zoom
		pan_speed = pan_speed.lerp(push.limit_length(1.0) * (10.0 + zoom * 1.15), 1.0 - exp(-dt * (16.0 if push != Vector2.ZERO else 26.0)))
		focus += pan_speed * dt
	if follow or over:
		pointer.pan = Vector2.ZERO
	focus = focus.clamp(Vector2(4, 4), Vector2(GameMap.W - 4, GameMap.H - 2))
	var ease_in := intro * intro * (3.0 - 2.0 * intro)
	var far := lerpf(zoom, 58.0, ease_in)
	cam.position = Vector3(focus.x + 14.0 * ease_in, far * lerpf(0.84, 0.55, ease_in), focus.y + far * lerpf(0.58, 0.85, ease_in))
	cam.look_at(Vector3(focus.x + 9.0 * ease_in, 0, focus.y - 0.2))
	for i in 4:                       # a stiff spring: about a tenth of a second from start to rest
		var h := minf(dt, 0.05) * 0.25
		jolt_v += (-jolt * 1500.0 - jolt_v * 42.0) * h
		jolt += jolt_v * h
	cam.position += Vector3(jolt.x, 0, jolt.y)
	scenery.frame(cam, far)

## The edge the mouse is pushing against. Near a corner it counts as both, so diagonals are easy to hit.
func _edge(mp: Vector2, size: Vector2) -> Vector2:
	var near := Vector2(-1.0 if mp.x <= 3.0 else (1.0 if mp.x >= size.x - 4.0 else 0.0), -1.0 if mp.y <= 3.0 else (1.0 if mp.y >= size.y - 4.0 else 0.0))
	if near == Vector2.ZERO:
		return near
	var c := size.y * 0.07
	if near.y == 0.0:
		near.y = -1.0 if mp.y < c else (1.0 if mp.y > size.y - c else 0.0)
	if near.x == 0.0:
		near.x = -1.0 if mp.x < c else (1.0 if mp.x > size.x - c else 0.0)
	return near

## How fast the match is running: 0 while paused.
func _flow() -> float:
	return 0.0 if paused or over else speed

## Where a unit is drawn at this moment. Anything that must line up with the picture uses this, not the position in the rules.
func drawn_at(u: Unit) -> Vector2:
	var v: UnitView = views.get(u.id)
	if v and v.spot != Vector2.INF and v.visible and v.dying < 0.0:
		return v.spot
	return u.prev.lerp(u.pos, clampf(acc / World.DT, 0.0, 1.0))

func ground_at(screen: Vector2) -> Vector2:
	var o := cam.project_ray_origin(screen) - Vector3(jolt.x, 0, jolt.y)      # a kick never moves the aim
	var d := cam.project_ray_normal(screen)
	if d.y >= -0.01:
		return focus
	var k := -o.y / d.y
	return Vector2(o.x + d.x * k, o.z + d.z * k)

func screen_of(p: Vector2, h := 0.0) -> Vector2:
	return cam.unproject_position(Vector3(p.x, h, p.y))

## Practice: another hero steps in for the one there is.
func swap(key: String) -> void:
	var old := me
	me = world.yard.swap(key)
	aim_slot = -1
	settings.hero = key
	if views.has(old.id):
		views[old.id].queue_free()
		views.erase(old.id)

func shown(u: Unit) -> bool:
	return me == null or world.sees(my_team, u)

func unit_under(screen: Vector2, want_enemy := true) -> Unit:
	var best: Unit = null
	var bd := INF
	var px := (screen_of(focus + Vector2(1, 0)) - screen_of(focus)).length()
	var here := ground_at(screen)
	for l: Array in [world.heroes, world.monsters, world.minions, world.structures]:
		for u: Unit in l:
			if not u.alive or u.inside != null or not shown(u) or (want_enemy and u.team == my_team) or u == me:
				continue
			var tall := 1.9 if u.kind == Unit.Kind.HERO else (3.6 if u.kind == Unit.Kind.TOWER or u.kind == Unit.Kind.CORE or u.radius > 1.4 else 0.9)
			var at := drawn_at(u)
			if absf(at.x - here.x) > 5.0 or absf(at.y - here.y) > 6.0:
				continue
			var a := screen_of(at)
			var b := screen_of(at, tall)
			var d := screen.distance_to(Geometry2D.get_closest_point_to_segment(screen, a, b))
			var r := (u.radius + (0.45 if u.kind == Unit.Kind.HERO else 0.25)) * px
			if d < r and d - (px if u.kind == Unit.Kind.HERO else 0.0) < bd:
				bd = d - (px if u.kind == Unit.Kind.HERO else 0.0)
				best = u
	return best

func _sync_units(alpha: float, dt: float) -> void:
	var reach := pow(maxf(zoom * 1.35, 62.0 * intro) + 12.0, 2.0)      # nothing beyond this is on screen or throws a shadow onto it
	for l: Array in [world.heroes, world.monsters, world.minions, world.structures]:
		for u: Unit in l:
			if not u.alive:
				continue
			var v: UnitView = views.get(u.id)
			if v == null or v.dying >= 0.0:
				v = UnitView.new()
				v.world = world
				add_child(v)
				v.setup(u, my_team if me else -1, world.map.town)
				views[u.id] = v
				v.visible = shown(u)                 # or it would fade out where nobody may know of it
				if u.kind == Unit.Kind.MINION and world.wave_no > 0 and world.t - (world.next_wave - World.WAVE_EVERY) < 0.25:
					v.bake(bakery.mouth(u.team, u.lane))
			v.stun = u.stunned(world.t) and not over
			v.party = 0 if world.winner < 0 or not over or u.kind == Unit.Kind.MONSTER else (1 if u.team == world.winner else -1)
			var close := touring or u.pos.distance_squared_to(focus) < reach
			v.fades = me != null and u.team != my_team and close and not (u.kind in [Unit.Kind.TOWER, Unit.Kind.CORE])
			var high := _aloft(u)
			if u.inside == u and high > GONE and world.t > u.inside_until - 0.4 and v.rig:
				v.rig.landed = 0.8
			v.sync(alpha, dt, touring or (shown(u) and u.inside == null or high > GONE) and close, close)
			if u.kind != Unit.Kind.TOWER and u.kind != Unit.Kind.CORE and v.visible:
				var step := scenery.foot_y(u.pos)
				if u.vel != Vector2.ZERO:                      # a foot goes up before the step, not on it
					step = maxf(step, scenery.foot_y(u.pos + u.vel * 0.11))
				if u.kind == Unit.Kind.HERO:
					var up := homeward.lift(u)
					var was: float = v.body.position.y
					v.body.position.y = up.x
					v.body.rotation.y += up.y
					if was > 0.0 and up.x <= 0.0 and u.recall_end <= 0.0 and v.rig:
						v.rig.landed = maxf(v.rig.landed, 1.0)
						fx.dust(u.pos, 1.3)
				v.position.y -= v.lift
				if u.boat >= 0:                                # on the boards of the water taxi
					step = taxi.boats[u.boat].position.y + 0.12
				v.lift = high if high > GONE else 0.0
				v.position.y = lerpf(v.position.y, step, minf(1.0, dt * 14.0)) + v.lift
	for id: int in views.keys():
		var v: UnitView = views[id]
		if not v.unit.alive:
			if v.dying < 0.0:
				v.dying = 0.0
				if v.halo:
					v.halo.visible = false
				if v.light:
					v.light.light_energy = 0.0
				if not shown(v.unit):
					v.visible = false
			v.sync(alpha, dt, true)
			if v.dying > 2.2:
				v.queue_free()
				views.erase(id)

## How high above the street Pelejo is while he goes up into the branches and drops out of them again, or how deep under it Bufeo while the
## river has him; GONE when there is nothing to see.
const GONE := -99.0
func _aloft(u: Unit) -> float:
	if u.inside != u:
		return GONE
	var up := (world.t + acc - u.drop_since) / 0.26
	var down := (u.inside_until - world.t - acc) / 0.30
	if me != null and u.team != my_team and (fog_at_point(u.pos) < 0.4 or (up < 1.0 and (u.vis_mask >> my_team) & 1 == 0)):
		return GONE
	if u.key == "bufeo":                       # down like a diver, up like a cork
		return -2.3 * up * up if up < 1.0 else (-2.3 * (1.0 - sin(minf(1.0, 1.0 - down) * PI * 0.5) * 1.0) if down < 1.0 else GONE)
	if up < 1.0:
		return 9.0 * up * up
	return 9.0 * (1.0 - pow(1.0 - maxf(down, 0.0), 2.0)) if down < 1.0 else GONE

func _sync_shots(alpha: float) -> void:
	var live := {}
	for s in world.shots:
		live[s.id] = true
		var n: Node3D = shot_views.get(s.id)
		if n == null:
			n = _make_shot(s)
			add_child(n)
			shot_views[s.id] = n
		var p := s.pos + s.dir * minf(s.speed * World.DT * alpha, s.left if s.homing == null else maxf(0.0, s.pos.distance_to(s.homing.pos) - 0.3))   # where it is now, like the heroes
		var h := 1.0
		if s.src.kind == Unit.Kind.TOWER and s.homing:
			h = lerpf(1.0, 4.6, clampf(p.distance_to(s.homing.pos) / 8.0, 0.0, 1.0))
		n.position = Vector3(p.x, h, p.y)
		if s.slot >= 0 and (s.slot == 6 or s.src.key in ["concetta", "fiammetta", "pasquale", "munaciello", "assunta", "sasa"]):
			var thing := n.get_node_or_null("thing")
			if thing:
				thing.rotation = Vector3(0, 0, -world.t * s.speed / maxf(0.4, s.width)) if s.src.key == "concetta" or s.slot == 6 else Vector3(world.t * 9.0, 0, 0)
		n.rotation.y = -s.dir.angle()
		n.visible = me == null or s.team == my_team or fog_at_point(p) > 0.4
	for id: int in shot_views.keys():
		if not live.has(id):
			debris.let_go(shot_views[id])
			shot_views.erase(id)

## What each hero's straight shots look like: a sculpted object inside a streaming glow.
const SHOT_LOOK := {"concetta": "p_cheese", "nunzia": "p_cutter", "carmela": "p_ball", "gaetano": "p_rocket", "fiammetta": "p_shard", "pasquale": "p_writ",
	"munaciello": "p_keys", "assunta": "p_card", "mimi": "p_note", "sasa": "p_lemon", "signal": "p_whistle", "ngubu": "p_wave", "bufeo": "p_rose"}

func _make_shot(s: Shot) -> Node3D:
	var n := Node3D.new()
	var c: Color = Game.TEAM_COLOR[s.team] if s.team < 2 else Game.NEUTRAL
	var reach := s.src.key == "pelejo" and s.slot == 0 or s.src.key == "kapi" and s.slot == 1
	if reach and views.has(s.src.id):
		var arm := LongArm.new()
		arm.game = self
		arm.view = views[s.src.id]
		arm.shot = s
		arm.tongue = s.src.key == "kapi"
		add_child(arm)
	if s.slot >= 0:
		var w := s.width
		c = Fx.vivid(Heroes.DB[s.src.key].color.lerp(Heroes.DB[s.src.key].accent, 0.25))
		var look: String = SHOT_LOOK.get(s.src.key, "")
		if s.slot == 6:
			look = "brick"
		elif s.src.key == "bufeo" and s.slot == 2:
			look = "p_heart"
			c = Color(0.95, 0.42, 0.22)
		if look != "":
			var m := Creatures.spawn(look, true)
			m.name = "thing"
			m.scale = Vector3.ONE * (w if look == "p_cheese" else 1.0 if look == "p_wave" else (1.25 if look == "brick" else clampf(w * 1.5, 0.75, 1.9)))
			if look == "p_wave":
				m.position.y = -1.0
			if look == "p_cheese":
				m.position.y = w - 1.0
			n.add_child(m)
		if not reach:
			n.add_child(Fx.bolt_mesh(w * 5.5 + 1.2, w * (1.6 if look != "" else 2.6), c, 0.9 if look != "" else 1.5))
			var l := OmniLight3D.new()
			l.light_color = c
			l.light_energy = 1.8
			l.omni_range = 3.0 + w * 2.0
			n.add_child(l)
		# On the ground below: exactly the area the shot strikes, so that near misses can be judged.
		var mark := Fx.disc_mesh(w, Game.friend(Color(0.45, 0.8, 1.0, 0.30)) if s.team == my_team else Game.foe(Color(1.0, 0.35, 0.22, 0.45)), 1.0, 0.02, 6.3, 6)
		mark.position.y = -0.92
		n.add_child(mark)
	elif s.src.kind == Unit.Kind.TOWER:
		n.add_child(Fx.bolt_mesh(3.6, 1.5, c, 2.2))
		var l := OmniLight3D.new()
		l.light_color = c
		l.light_energy = 2.6
		l.omni_range = 5.0
		n.add_child(l)
	elif s.src.kind == Unit.Kind.HERO:
		var key := s.src.key
		if key in ["carmela", "gaetano", "mimi"]:
			var m := Creatures.spawn(SHOT_LOOK[key], true)
			m.scale = Vector3.ONE * (0.62 if key == "carmela" else 0.7)
			n.add_child(m)
		n.add_child(Fx.bolt_mesh(1.7 if not s.crit else 2.6, 0.55 if not s.crit else 0.9, Fx.vivid(Heroes.DB[key].accent), 1.0 if not s.crit else 2.0))
	else:                                                    # the kitchens throw what they have
		n.add_child(Creatures.spawn("p_calzone" if s.src.key == "siege" else "p_tomato", true))
		n.add_child(Fx.bolt_mesh(1.1, 0.45, c, 0.8))
	return n

func _sync_zones() -> void:
	var live := {}
	for z in world.zones:
		live[z.id] = true
		var n: MeshInstance3D = zone_views.get(z.id)
		if n == null:
			var friendly := z.team == my_team
			var c: Color = Game.TEAM_COLOR[z.team] if me == null else (Game.friend(Color(0.45, 0.8, 1.0)) if friendly else Game.foe(Color(1.0, 0.35, 0.22)))
			if not z.burst:
				c = Fx.vivid(c.lerp(Heroes.DB[z.src.key].color, 0.45))
			n = Fx.disc_mesh(z.radius, c, 0.16 if z.burst else (0.10 if z.src.key in ["munaciello", "signal"] else 0.30), 0.03, 6.3, 1 if z.burst else 2)
			n.position.y = 0.07
			if z.burst and z.src.ability(z.slot).has("core"):      # standing inside this ring takes a direct hit
				n.add_child(Fx.disc_mesh(z.radius * z.src.ability(z.slot).core[0], c, 0.10, 0.05))
			add_child(n)
			zone_views[z.id] = n
			if Showpiece.fits(z):
				var show := Showpiece.new()
				show.game = self
				show.zone = z
				add_child(show)
			if z.src.key == "gennaro" and not z.burst:
				n.material_override.set_shader_parameter("style", 5.0)
				n.add_child(Fx.embers(z.radius))
		n.position.x = z.pos.x
		n.position.z = z.pos.y
		n.visible = z.team == my_team or fog_at_point(z.pos) > 0.3
		if z.burst:
			n.material_override.set_shader_parameter("fill", clampf((world.t - z.born) / maxf(0.01, z.at - z.born), 0.0, 1.0))
	for id: int in zone_views.keys():
		if not live.has(id):
			zone_views[id].queue_free()
			zone_views.erase(id)

var puddle_views: Dictionary = {}

## Where Señor Bufeo has been standing. It dries from the edge inwards.
func _sync_puddles() -> void:
	var live := {}
	for d in world.puddles:
		live[d.id] = true
		var n: MeshInstance3D = puddle_views.get(d.id)
		if n == null:
			n = Fx.disc_mesh(World.PUDDLE_R * 1.12, Color(0.30, 0.62, 0.86), float(d.id % 17) * 0.37, 0.05, 6.3, 8)
			n.position = Vector3(d.pos.x, 0.05, d.pos.y)
			add_child(n)
			puddle_views[d.id] = n
		n.visible = d.u.team == my_team or me == null or fog_at_point(d.pos) > 0.3
		n.material_override.set_shader_parameter("fill", smoothstep(0.0, 0.25, world.t + acc - d.born) * smoothstep(0.0, 1.1, d.until - world.t - acc))
	for id: int in puddle_views.keys():
		if not live.has(id):
			puddle_views[id].queue_free()
			puddle_views.erase(id)

var threads: Dictionary = {}
var tower_ring: MeshInstance3D

## Shows who each tower is aiming at, and how far the nearest hostile tower reaches when you are close to it.
func _sync_threads() -> void:
	var near: Unit = null
	for s in world.structures:
		var t: Unit = s.target if s.alive and s.kind == Unit.Kind.TOWER else null
		var on: bool = t != null and t.alive and t.kind == Unit.Kind.HERO and shown(s) and shown(t)
		var m: MeshInstance3D = threads.get(s.id)
		if on and m == null:
			m = MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1, 1)
			m.mesh = q
			m.material_override = Fx.shader_mat("thread")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
			add_child(m)
			threads[s.id] = m
		if m:
			m.visible = on
			if on:
				m.position = Vector3(s.pos.x, 4.1, s.pos.y)
				var sm: ShaderMaterial = m.material_override
				sm.set_shader_parameter("reach", Vector3(t.pos.x, 1.0, t.pos.y) - m.position)
				sm.set_shader_parameter("color", Color(1.0, 0.16, 0.10) if t == me else Game.TEAM_COLOR[s.team])
				sm.set_shader_parameter("power", 1.0 if t == me else 0.45)
		if me and me.alive and s.alive and s.team != my_team and s.kind == Unit.Kind.TOWER and s.pos.distance_to(me.pos) < World.TOWER_RANGE + 5.0:
			near = s
	if tower_ring == null:
		tower_ring = Fx.disc_mesh(World.TOWER_RANGE, Color(1.0, 0.30, 0.20, 0.55), 0.0, 0.012)
		tower_ring.position.y = 0.09
		add_child(tower_ring)
	tower_ring.visible = near != null
	if near:
		tower_ring.position = Vector3(near.pos.x, 0.09, near.pos.y)
		var inside := me.pos.distance_to(near.pos) < World.TOWER_RANGE
		tower_ring.material_override.set_shader_parameter("color", Color(1.0, 0.22, 0.14, 0.9) if near.target == me else Color(1.0, 0.45, 0.25, 0.55 if inside else 0.28))

func _sync_cafes(dt: float) -> void:
	for i in world.cafes.size():
		var l := world.cafes[i]
		var v: Dictionary = cafe_views[i]
		var c := Color(0.25, 0.25, 0.28)
		if l.team >= 0:
			c = Game.TEAM_COLOR[l.team]
		v.light.light_color = c
		v.light.light_energy = lerpf(v.light.light_energy, 2.6 if l.team >= 0 else 0.0, dt * 4.0)
		v.lit = lerpf(v.lit, 1.0 if l.team >= 0 else 0.0, minf(1.0, dt * 4.0))
		if l.team >= 0:
			v.post.set_instance_shader_parameter("flame_tint", c)
		v.post.set_instance_shader_parameter("state", Vector4(0, 0, v.lit, 0))
		v.light.light_energy *= 1.0 + 0.02 * sin(world.t * 13.0 + i)

# ---------------------------------------------------------------- fog of war

func _stamp(eye: Vector2, r: float, buf: PackedFloat32Array) -> PackedFloat32Array:
	var cr := int(r / 2.0) + 1
	var cx := int(eye.x / 2.0)
	var cy := int(eye.y / 2.0)
	for y in range(maxi(0, cy - cr), mini(FH, cy + cr + 1)):
		for x in range(maxi(0, cx - cr), mini(FW, cx + cr + 1)):
			if buf[y * FW + x] >= 1.0:
				continue
			var p := Vector2(x * 2 + 1, y * 2 + 1)
			var d := p.distance_to(eye)
			if d > r:
				continue
			if world.map.clear_line(eye, p) or (not world.map.walkable(p) and world.map.clear_line(eye, p.move_toward(eye, 2.0))):
				buf[y * FW + x] = 1.0
	return buf

func _sync_fog(dt: float) -> void:
	if me == null:
		if fog_at == 0.0:
			fog_at = 1.0
			var white := Image.create_empty(FW, FH, false, Image.FORMAT_L8)
			white.fill(Color.WHITE)
			fog_now.fill(1.0)
			fog_tex.update(white)
		return
	fog_at -= dt
	if fog_at <= 0.0:
		fog_at = 0.18
		fog_goal.fill(0.0)
		for s in world.structures:
			if s.alive and s.team == my_team:
				if not fog_static.has(s.id):
					var b := PackedFloat32Array()
					b.resize(FW * FH)
					fog_static[s.id] = _cells(_stamp(s.pos, s.sight, b))
				for i: int in fog_static[s.id]:
					fog_goal[i] = 1.0
		for i in world.cafes.size():
			var l := world.cafes[i]
			if l.team == my_team:
				var k := -1 - i
				if not fog_static.has(k):
					var b := PackedFloat32Array()
					b.resize(FW * FH)
					fog_static[k] = _cells(_stamp(l.pos, World.CAFE_SIGHT, b))
				for c: int in fog_static[k]:
					fog_goal[c] = 1.0
		for h in world.heroes:
			if h.alive and h.team == my_team:
				fog_goal = _stamp(h.pos, h.sight, fog_goal)
		for l in 3:
			var last := Vector2(-99, -99)
			for m: Unit in world.lane_minions[l][my_team]:
				if m.alive and m.pos.distance_to(last) > 4.0:
					last = m.pos
					fog_goal = _stamp(m.pos, m.sight, fog_goal)
		hud.shade(fog_goal)
	var bytes := PackedByteArray()
	bytes.resize(FW * FH)
	var k2 := minf(1.0, dt * 7.0)
	for i in FW * FH:
		var v := fog_now[i] + (fog_goal[i] - fog_now[i]) * k2
		fog_now[i] = v
		bytes[i] = int(v * 255.0)
	fog_tex.update(Image.create_from_data(FW, FH, false, Image.FORMAT_L8, bytes))

func _cells(buf: PackedFloat32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in buf.size():
		if buf[i] > 0.5:
			out.append(i)
	return out

func fog_at_point(p: Vector2) -> float:
	return fog_now[clampi(int(p.y / 2.0), 0, FH - 1) * FW + clampi(int(p.x / 2.0), 0, FW - 1)]

# ---------------------------------------------------------------- events -> effects and sound

func _seen(p: Vector2) -> bool:
	return me == null or fog_at_point(p) > 0.4

## The weight of a blow: both fighters freeze for an instant, and the camera jolts if the player gave or took it.
func _impact(e: Dictionary) -> void:
	var h := UnitView.heft(e)
	if h < 0.22 or e.u.kind != Unit.Kind.HERO:
		return
	var close: bool = e.u.pos.distance_to(e.v.pos) < 3.6
	if close or e.slot >= 0:
		var sec := lerpf(0.035, 0.085, minf(1.0, h))
		if views.has(e.v.id):
			views[e.v.id].hold_pose(sec)
		if close and views.has(e.u.id):
			views[e.u.id].hold_pose(sec)
	if me and (e.u == me or e.v == me) and settings.get("camera_kick", true):
		var dir: Vector2 = (e.v.pos - e.u.pos).normalized()
		jolt_v = (jolt_v + dir * minf(h, 1.0) * (5.5 if e.v == me else 4.0)).limit_length(7.0)

func _consume_events() -> void:
	for e in world.events:
		debris.on_event(e)
		sfx.hear(e)
		match e.t:
			"attack":
				if shown(e.u) and views.has(e.u.id):
					views[e.u.id].attack_anim()
			"cast":
				if shown(e.u) and views.has(e.u.id):
					var a: Dictionary = e.u.ability(e.slot)
					views[e.u.id].cast_anim(e.slot, a.get("cast", 0.2))
					if e.slot == 3:
						fx.ring(e.u.pos, 2.4, Heroes.DB[e.u.key].color, 0.6)
						say(e.u, "ult", 0.6)
					elif a.get("kind", "") == "buff":
						fx.ring(e.u.pos, 1.9, Heroes.DB[e.u.key].color, 0.4)
						fx.scraps(e.u.pos, e.u.key, 6, 3.5, 0.6)
			"dmg":
				if shown(e.v):
					hud.number(e)
					if e.v.kind != Unit.Kind.HERO and views.has(e.v.id):
						views[e.v.id].hurt = maxf(views[e.v.id].hurt, clampf(e.amount / e.v.max_hp * 5.0, 0.25, 0.9))
					if e.v.kind == Unit.Kind.HERO and views.has(e.v.id) and e.amount > e.v.max_hp * 0.012:
						views[e.v.id].hurt_anim(e)
					_impact(e)
					if e.v.kind == Unit.Kind.HERO or (e.u and e.u.kind == Unit.Kind.HERO):
						var c := Color(1.0, 0.75, 0.4) if e.type == "phys" else Color(0.65, 0.6, 1.0)
						fx.sparks(e.v.pos, c, 5 if e.slot < 0 else 9)
			"heal":
				if shown(e.v):
					hud.number({"heal": true, "v": e.v, "amount": e.amount, "u": e.u})
			"ally":
				if shown(e.v):
					fx.ring(e.v.pos, 1.7, Heroes.DB[e.u.key].color)
					fx.sparks(e.v.pos, Heroes.DB[e.u.key].color, 8, 2.5)
			"climb":
				if _seen(e.u.pos):
					fx.scraps(e.u.pos, e.u.key, 22, 4.5, 1.6)
					fx.dust(e.u.pos, 1.4)
			"swallow", "spat":
				if views.has(e.u.id) and views[e.u.id].rig:
					views[e.u.id].rig.gulp = 0.0
				if shown(e.u):
					fx.ring(e.u.pos if e.t == "swallow" else e.v.pos, 1.5, Heroes.DB[e.u.key].color, 0.35)
					if e.t == "spat":
						sfx.at("ngubu_w_hit", e.v.pos)
						fx.sparks(e.v.pos, Heroes.DB[e.u.key].color, 12, 3.5)
				if e.v == me and e.t == "swallow":
					hud.note("Inside %s. S lets you out." % e.u.name, Color(0.75, 1.0, 0.95), 2.0)
			"burst":
				if _seen(e.pos):
					fx.burst(e.pos, e.r, Heroes.DB[e.u.key].color)
					fx.scraps(e.pos, e.u.key, int(6 + e.r * 3.0), 4.5 + e.r * 0.6, e.r * 0.5)
					if e.slot == 3 and e.u.key == "nunzia" and views.has(e.u.id):
						views[e.u.id].whirl = UnitView.WHIRL
					if e.slot == 3 and e.u.key == "kapi":
						var off := Alibi.new()
						off.game = self
						off.at = e.pos
						off.reach = e.r
						add_child(off)
					if e.slot == 3 and e.u.key == "bufeo":
						var sea := HighWater.new()
						sea.game = self
						sea.at = e.pos
						sea.reach = e.r
						add_child(sea)
					if e.slot == 3 and e.u.key == "rosaria":
						fx.scraps(e.pos, "coffee", 34, 7.5, 2.2)
					if e.slot == 3 and e.u.key == "gaetano":
						for i in 4:
							fx.firework(e.pos + Vector2.from_angle(i * 1.7) * 1.6, [Color(1, 0.3, 0.2), Color(1, 0.8, 0.3), Color(0.3, 0.8, 1), Color(0.5, 1, 0.5)][i], i * 0.12, 4.5)
			"cone":
				if shown(e.u):
					var a: Dictionary = e.u.ability(e.slot)
					fx.cone(e.u.pos, e.dir, a.range, a.angle, Heroes.DB[e.u.key].color)
					fx.scraps(e.u.pos + e.dir * a.range * 0.6, e.u.key, 9, 4.5, 0.8)
			"impact":
				if _seen(e.pos):
					fx.sparks(e.pos, Heroes.DB[e.u.key].color, 6, 4.5)
					fx.scraps(e.pos, e.u.key, 7)
					if e.slot == 6:
						fx.dust(e.pos, 1.2)
						sfx.at("slam_wall", e.pos, 1.0, 1.15)
			"dash":
				if shown(e.u):
					fx.ring(e.u.pos, 1.2, Heroes.DB[e.u.key].color, 0.3)
					if views.has(e.u.id):
						fx.brush(views[e.u.id], Heroes.DB[e.u.key].color)
			"trick":
				if shown(e.v) and (me == null or e.u == me or e.v == me):
					fx.ring(e.v.pos, 1.8, Color(1.0, 0.82, 0.35), 0.35)
					hud.numbers.append({"pos": e.v.pos, "s": e.word, "c": Color(1.0, 0.86, 0.45), "t": -0.15, "z": 17, "dx": 0.0, "word": true})
			"step":
				if e.u == me:
					fx.ring(e.u.pos, 0.9, Color(1.0, 0.85, 0.5), 0.25)
			"smite":
				if shown(e.v) or _seen(e.v.pos):
					var gold := Color(1.0, 0.84, 0.36)
					fx.pillar(e.v.pos, gold, 7.0, 0.45)
					fx.burst(e.v.pos, 1.5, gold)
					fx.sparks(e.v.pos, gold, 16, 5.0, 1.2)
					hud.numbers.append({"pos": e.v.pos, "s": "SMACK!", "c": gold, "t": -0.25, "z": 24, "dx": 0.0, "word": true})
			"refract":
				if _seen(e.pos):
					fx.ring(e.pos, 2.2, Heroes.DB[e.u.key].accent, 0.4)
			"blink":
				if _seen(e.from) or _seen(e.to):
					fx.pillar(e.from, Color(1.0, 0.95, 0.6), 2.6, 0.4)
					fx.pillar(e.to, Color(1.0, 0.95, 0.6), 2.6, 0.5)
			"stun", "root":
				if e.u.kind == Unit.Kind.HERO and shown(e.u):
					fx.ring(e.u.pos, 1.1, Color(1.0, 0.95, 0.4) if e.t == "stun" else Color(0.5, 1.0, 0.5), 0.5)
			"gold":
				if e.u == me:
					hud.number({"gold": true, "pos": e.pos, "amount": e.amount})
			"topping":
				if shown(e.u):
					fx.ring(e.u.pos, 1.3, Toppings.DB[e.id].color, 0.6)
				if e.u == me:
					hud.note("%s on %s" % [Toppings.DB[e.id].name, me.ability(e.slot).name], (Toppings.DB[e.id].color as Color).lightened(0.35), 1.6)
			"level":
				if e.u == me and me.picks > 0:
					hud._choosing = hud.clock
				if shown(e.u):
					fx.pillar(e.u.pos, Color(1.0, 0.85, 0.4), 4.0, 0.7)
			"recalled", "respawn":
				if shown(e.u):
					fx.pillar(e.u.pos, Game.TEAM_COLOR[e.u.team], 6.0, 0.8)
				if e.t == "recalled":
					homeward.arrived(e.u)
				if e.u == me:
					focus = me.pos
				if e.t == "respawn":
					say(e.u, "back", 0.4)
			"kill":
				hud.feed_kill(e)
				if e.u:
					say(e.u, "kill", 0.85)
				if shown(e.v):
					fx.pillar(e.v.pos, Game.TEAM_COLOR[1 - e.v.team], 5.0, 0.9)
					neighbours.cheer(e.v.pos)
			"tower":
				hud.announce("%s: %s has gone cold" % [Game.TEAM[e.v.team], e.v.name], Game.TEAM_COLOR[1 - e.v.team])
				fx.burst(e.v.pos, 4.0, Game.TEAM_COLOR[e.v.team])
				for i in 3:
					fx.firework(e.v.pos + Vector2.from_angle(i * 2.1) * 2.5, Game.TEAM_COLOR[1 - e.v.team] if i != 1 else Color(1.0, 0.85, 0.45), 0.5 + i * 0.35)
				if e.u and e.u.kind == Unit.Kind.HERO:
					say(e.u, "oven", 1.0)
				neighbours.cheer(e.v.pos, 18.0)
			"spawn":
				hud.announce(TownWords.say(world.map.town, e.key + "_up"), Color(0.6, 1.0, 0.7) if e.key == "siren" else Color(0.6, 0.8, 1.0))
			"objective":
				hud.announce("%s won over %s" % [Game.TEAM[e.team], TownWords.say(world.map.town, e.key)], Game.TEAM_COLOR[e.team])
			"cafe":
				if e.team == my_team or _seen(world.cafes[e.i].pos):
					fx.ring(world.cafes[e.i].pos, 4.0, Game.TEAM_COLOR[e.team], 0.8)
			"lotto_call", "lotto_open", "lotto_gone", "lotto_won":
				if e.t == "lotto_won":
					_count("lotto", e.u)
				lottery.news(e)
			"order", "order_box", "order_lost", "order_done", "order_gone":
				if e.t == "order_done":
					_count("order", e.u)
				delivery.news(e)
			"taxi", "taxi_off":
				taxi.news(e)
			"coat", "coat_gone", "coat_sold", "brick":
				coat_man.news(e)
			"food", "food_lost", "food_in", "baking", "pizza", "pizza_gone":
				larder.news(e)
			"basket_down", "basket_taken":
				if e.t == "basket_taken":
					_count("basket", e.u)
				panaro.news(e)
			"horn":
				traffic.warn()
				hud.hints.tell("horn")
			"tow":
				if shown(e.u):
					fx.ring(e.u.pos, 1.4, Heroes.DB[e.u.key].color, 0.4)
			"bonk":
				_count("bonk", e.u)
				if shown(e.u):
					fx.sparks(e.pos, Color(1.0, 0.86, 0.4), 12, 4.5)
				say(e.u, "bonk", 0.8)
				if e.u == me:
					hud.note("Look both ways!", Color(1.0, 0.86, 0.4), 1.6)
			"coffee":
				_count("coffee", e.u)
				say(e.u, "coffee", 0.35)
				if shown(e.u):
					fx.sparks(e.u.pos, Color(0.85, 0.55, 0.28), 8, 2.0, 1.6)
					fx.ring(e.u.pos, 1.5, Color(0.95, 0.72, 0.42), 0.6)
			"paid_drunk":
				_count("paid", e.by)
				say(e.u, "paid", 0.9)
				if shown(e.u):
					fx.ring(e.u.pos, 2.1, Color(1.0, 0.85, 0.35), 0.8)
				if e.by == me:
					hud.number({"gold": true, "pos": me.pos, "amount": int(World.PAID_THANKS)})
					hud.note("%s drank the coffee you paid for" % e.u.name, Color(1.0, 0.85, 0.45), 2.0)
				elif e.u == me:
					hud.note("This one was paid for by %s" % e.by.name, Color(1.0, 0.85, 0.45), 2.0)
			"paid_left":
				if e.u == me:
					hud.hints.tell("paid")
			"say":
				if e.team == my_team:
					hud.chat(e.u, e.text)
			"win":
				over = true
				var oven: Vector2 = world.cores[1 - e.team].pos
				bow = oven
				var near: Array = world.heroes.filter(func(h: Unit) -> bool: return h.alive and h.team == e.team and h.pos.distance_to(oven) < 14.0)
				for h: Unit in near:            # the winners belong in the picture as well
					bow += (h.pos - oven) * 0.55 / near.size()
				for i in 16:
					fx.firework(oven + Vector2.from_angle(i * 2.4) * (2.5 + fposmod(i * 1.7, 4.0)), Game.TEAM_COLOR[e.team] if i % 3 else Color(1.0, 0.85, 0.45), 0.3 + i * 0.33, 4.5 + fposmod(i * 0.9, 2.0))
				hud.show_result(e.team == my_team)
				_photograph()
				finished.emit(world)
	world.events.clear()

## For tomorrow's paper: two seconds into the fireworks, without the writing on the glass. The flash hides the one picture in which it is gone.
func _photograph() -> void:
	paper.write(world)
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(2.2).timeout
	hud.visible = false
	await RenderingServer.frame_post_draw
	paper.snap(get_viewport().get_texture().get_image())
	hud.visible = true
	hud.flash = 1.0
	sfx.play("click", 0.8)

func _count(what: String, u: Unit) -> void:
	tally[what][u.id] = int(tally[what].get(u.id, 0)) + 1

var bow := Vector2(80, 50)       # where the camera goes when the match is over
var bubbles: Dictionary = {}     # unit id -> {s, t: when it was said}
const HANDY := {"kill": 1, "bonk": 0, "coffee": 1, "back": 2}
var _answers: Array[Dictionary] = []      # who will answer a gesture, how and when
var _waved := 0.0                # when the player may use their hands again
var _said: Dictionary = {}       # unit id -> when they may speak again

## A hero says something over their head, now and then.
## Says something with the hands. Whoever stands by may answer, half a second or so later.
func gesture(u: Unit, n: int, answer := true) -> void:
	bubbles[u.id] = {"s": Lines.HANDS[n], "hand": n, "t": world.t}
	_said[u.id] = world.t + 6.0
	if views.has(u.id) and not u.casting():
		views[u.id].cast_anim(2, 0.3)
	if u == me:
		sfx.play("click", 0.8, 0.8)
	if not answer:
		return
	var near := world.heroes.filter(func(h: Unit) -> bool: return h != u and h != me and h.alive and shown(h) and h.pos.distance_to(u.pos) < 13.0)
	near.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_squared_to(u.pos) < b.pos.distance_squared_to(u.pos))
	for i in mini(2, near.size()):
		if randf() < 0.75 - 0.35 * i:
			_answers.append({"u": near[i], "n": Lines.ANSWERS[n][0 if near[i].team == u.team else 1], "at": world.t + randf_range(0.6, 1.3) + 0.5 * i})

## Three of our own say what they think of a city that is not theirs, one after the other, before anybody has gone anywhere.
var _tourists: Array[Unit] = []
var _next_word := -1.0

func _arrive() -> void:
	if _next_word < 0.0:
		_next_word = 3.5
		if world.map.town != "naples" and world.t < 3.0:
			_tourists = world.heroes.filter(func(h: Unit) -> bool: return h.team == my_team)
			_tourists.shuffle()
			_tourists.resize(3)
			if me:                         # whoever is being played speaks first, where the camera is
				_tourists.erase(me)
				_tourists.append(me)
	if world.t >= _next_word and not _tourists.is_empty():
		_next_word += 3.2
		var u: Unit = _tourists.pop_back()
		if u.alive:
			bubbles[u.id] = {"s": Lines.AWAY[u.key][0 if world.map.town == "iquitos" else 1], "t": world.t}
			_said[u.id] = world.t + 14.0

func _answer() -> void:
	for a in _answers:
		if world.t >= a.at and a.u.alive and shown(a.u):
			gesture(a.u, a.n, false)
	_answers = _answers.filter(func(a: Dictionary) -> bool: return world.t < a.at)

func say(u: Unit, about: String, chance: float) -> void:
	if u == null or u.kind != Unit.Kind.HERO or not shown(u) or world.t < _said.get(u.id, 0.0) or randf() > chance:
		return
	if HANDY.has(about) and randf() < 0.3:             # some things are better said without words
		gesture(u, HANDY[about], false)
		return
	var s := Lines.pick(u.key, about)
	if s != "":
		bubbles[u.id] = {"s": s, "t": world.t}
		_said[u.id] = world.t + 14.0

# ---------------------------------------------------------------- input

func _held_mouse() -> void:
	if me == null or over or paused or hud.modal() or not me.alive:
		return
	# Holding the button steers continuously: a new order for every step of the rules
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and world.t > hold_move_at and not hud.over_ui(get_viewport().get_mouse_position()):
		hold_move_at = world.t + 0.03
		var mp := get_viewport().get_mouse_position()
		if unit_under(mp) == null and me.order != Unit.Order.ATTACK:
			var p := ground_at(mp)
			if me.boat >= 0 and not world.map.floats(p, me.boat):      # along the bank; getting out takes a click
				if me.goal.distance_to(p) < 3.0:
					return
				p = world.map.mooring(p, me.boat)
			elif me.boat < 0 and pointer.boat >= 0:
				return
			world.cmd_move(me, p)

func _unhandled_input(e: InputEvent) -> void:
	if intro > 0.14 and e.is_pressed() and (e is InputEventMouseButton or e is InputEventKey):
		intro = 0.14                    # seen enough: straight to the match
		return
	if e is InputEventMouseButton and e.pressed:
		_mouse(e)
	elif e is InputEventKey and not e.echo:
		_key(e)

func _mouse(e: InputEventMouseButton) -> void:
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP: zoom = maxf(15.0, zoom - 1.5)
		MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(36.0 if me else 80.0, zoom + 1.5)
		MOUSE_BUTTON_RIGHT:
			if me == null or over:
				return
			attack_cursor = false
			aim_slot = -1
			var u := unit_under(e.position)
			var p := ground_at(e.position)
			if u and world.can_target(me, u):
				world.cmd_attack(me, u)
				pointer.click(u.pos, Game.foe(Pointer.FOE), u)
			elif me.boat < 0 and taxi.under(e.position) >= 0:
				var line := taxi.under(e.position)
				world.cmd_board(me, line)
				pointer.click(world.taxis[line].pos, Pointer.GO)
				hold_move_at = world.t + 0.5        # a finger that is slow to let go must not turn this into a walk
			else:
				world.cmd_move(me, p)
				if me.boat >= 0 and world.taxis[me.boat].land and not world.taxis[me.boat].way.is_empty():
					pointer.click(world.taxis[me.boat].way[-1], Pointer.WILD)      # where we get out
				pointer.click(me.goal, Pointer.GO)
				hold_move_at = world.t + 0.16
		MOUSE_BUTTON_LEFT:
			if me == null or over:
				return
			if attack_cursor:
				attack_cursor = false
				_attack_move(e.position)
			elif aim_slot >= 0:
				_cast(aim_slot)
				aim_slot = -1

func _attack_move(mp: Vector2) -> void:
	var u := unit_under(mp)
	var p := ground_at(mp)
	if u == null:
		u = _nearest_in_reach(p)
	if u and world.can_target(me, u):
		world.cmd_attack(me, u)
		pointer.click(u.pos, Game.foe(Pointer.FOE), u)
	else:
		world.cmd_attack_move(me, p)
		pointer.click(me.goal, Pointer.WILD)

## An attack-move onto open ground goes for the enemy closest to the pointer that the weapon already reaches.
func _nearest_in_reach(p: Vector2) -> Unit:
	var best: Unit = null
	var bd := 4.0
	for l: Array in [world.heroes, world.monsters, world.minions]:
		for u: Unit in l:
			if u.alive and u.team != my_team and shown(u) and u.pos.distance_to(me.pos) <= world.attack_reach(me, u):
				var d := u.pos.distance_to(p) - (1.0 if u.kind == Unit.Kind.HERO else 0.0)
				if d < bd:
					bd = d
					best = u
	return best

## The ground the player means. Pointing at a body counts as pointing at its feet, but the distance to
## the side is kept, so leading a moving target by a little stays possible.
func aim_at(mp: Vector2) -> Vector2:
	var u := unit_under(mp)
	if u == null or u.kind == Unit.Kind.TOWER:
		return ground_at(mp)
	var foot := screen_of(u.pos)
	return ground_at(mp - (Geometry2D.get_closest_point_to_segment(mp, foot, screen_of(u.pos, 1.9 if u.kind == Unit.Kind.HERO else 0.9)) - foot))

const KEYS := {KEY_Q: 0, KEY_W: 1, KEY_E: 2, KEY_R: 3, KEY_D: 4, KEY_F: 5}

func _key(e: InputEventKey) -> void:
	if e.pressed and e.keycode == KEY_ESCAPE:
		if aim_slot >= 0 or attack_cursor:
			aim_slot = -1
			attack_cursor = false
		else:
			hud.escape()
		return
	if e.keycode == KEY_TAB:
		hud.show_board = e.pressed
		return
	if e.pressed and e.keycode == KEY_Y:
		locked = not locked
		hud.note("Camera locked" if locked else "Camera free", Color.WHITE, 1.0)
	if me == null:
		if e.pressed and e.keycode == KEY_EQUAL: speed = minf(8.0, speed * 2.0)
		if e.pressed and e.keycode == KEY_MINUS: speed = maxf(0.5, speed * 0.5)
		return
	if over or paused:
		return
	if e.pressed and hud.talking and e.keycode >= KEY_1 and e.keycode < KEY_1 + TeamBrain.ORDERS.size():
		ask(e.keycode - KEY_1)
		return
	if KEYS.has(e.keycode):
		var slot: int = KEYS[e.keycode]
		if e.pressed and e.ctrl_pressed and slot < 4:
			if world.rank_up(me, slot):
				sfx.play("click")
			return
		if e.pressed and TabGuard.web and e.shift_pressed and slot < 4 and world.rank_up(me, slot):
			sfx.play("click")
			return
		var on_release: bool = settings.get("cast_on_release", false)
		if e.pressed:
			if on_release:
				aim_slot = slot
			else:
				_cast(slot)
		elif on_release and aim_slot == slot:
			aim_slot = -1
			_cast(slot)
		return
	if not e.pressed:
		return
	match e.keycode:
		KEY_A: attack_cursor = true
		KEY_X: _attack_move(get_viewport().get_mouse_position())
		KEY_S, KEY_H: world.cmd_stop(me)
		KEY_B: world.cmd_recall(me)
		KEY_P: hud.toggle_shop()
		KEY_T: deal()
		KEY_Z: hud.undo()
		KEY_ENTER, KEY_KP_ENTER: hud.talking = not hud.talking
		KEY_1, KEY_2, KEY_3, KEY_4:
			if me.picks > 0 and not hud.shop_open and e.keycode < KEY_4:         # three cards lie on the table: the first three keys choose
				pick_topping(e.keycode - KEY_1)
			elif me.alive and world.t >= _waved:
				_waved = world.t + 1.5
				gesture(me, e.keycode - KEY_1)
		KEY_G:
			var p := hud.minimap_point(get_viewport().get_mouse_position())
			rally(p if p != Vector2.INF else ground_at(get_viewport().get_mouse_position()))

func pick_topping(i: int) -> void:
	world.top(me, i)

## Buys from the man with the coat, or throws what he sold.
func deal() -> void:
	var no := world.coat_no(me)
	if no == "" and world.coat_buy(me):
		return
	if me.brick and no in ["", "far"]:
		world.throw_brick(me, aim_at(get_viewport().get_mouse_position()))
	elif no == "gold":
		hud.note("That costs %d gold" % world.coat_price(me), Color(1, 0.8, 0.6), 1.2)
	elif no == "room":
		hud.note("Your bag is full: sell something first", Color(1, 0.8, 0.6), 1.2)
	elif no == "have":
		hud.note("You already have one", Color(1, 0.8, 0.6), 1.2)

## An order to the team from the list in the chat.
func ask(n: int) -> void:
	hud.talking = false
	hud.chat(me, TeamBrain.ORDERS[n] + ".")
	(world.brains[my_team] as TeamBrain).ask(n, me)
	sfx.play("click")

func rally(p: Vector2) -> void:
	var b: TeamBrain = world.brains[my_team]
	b.call_to(world.map.clamp_walk(p))
	fx.ring(p, 3.0, Color(0.5, 0.9, 1.0), 1.2)
	fx.pillar(p, Color(0.5, 0.9, 1.0), 6.0, 1.2)
	hud.ping(p)
	hud.chat(me, "Group on my mark.")
	sfx.play("cafe", 0.7)

func _cast(slot: int) -> void:
	var mp := get_viewport().get_mouse_position()
	var tgt: Unit = null
	if me.ability(slot).kind == "ally":
		var u := unit_under(mp, false)
		if u and u.team == me.team and u.kind == Unit.Kind.HERO:
			tgt = u
	if me.ability(slot).has("carry") and me.ready(slot, world.t) and world._passenger(me, aim_at(mp), tgt, me.ability(slot).range) == null:
		hud.note("No friend within reach", Color(1, 0.8, 0.6), 0.8)
		return
	if me.ability(slot).kind == "smite":
		tgt = unit_under(mp)
		if world.t >= me.cd[slot] and world.smite_target(me, aim_at(mp), tgt) == null:
			hud.note("No animal within reach", Color(1, 0.8, 0.6), 0.8)
			return
	if world.cmd_cast(me, slot, aim_at(mp), tgt) or not me.alive:
		return
	if me.rank(slot) == 0:
		hud.note("Not learned yet (%s + key to learn)" % TabGuard.learn, Color(1, 0.8, 0.6), 1.0)
	elif world.t < me.cd[slot]:
		hud.note("Not ready", Color(1, 0.8, 0.6), 0.6)
	elif me.mana < me.mana_cost(slot):
		hud.note("Not enough mana", Color(0.6, 0.8, 1.0), 0.8)

func _sync_aim() -> void:
	var slot := aim_slot if aim_slot >= 0 else hud.hover_slot
	aim_ring.visible = false
	aim_mark.visible = false
	if me == null or not me.alive:
		return
	var here := drawn_at(me)
	if attack_cursor:
		aim_ring.visible = true
		aim_ring.scale = Vector3.ONE * (me.atk_range + 0.5)
		aim_ring.position = Vector3(here.x, 0.08, here.y)
		return
	if slot < 0:
		return
	var a := me.ability(slot)
	var r: float = a.get("range", 0.0)
	if a.kind == "nova" or a.get("self", false):
		r = a.radius
	if r <= 0.0:
		return
	aim_ring.visible = true
	aim_ring.scale = Vector3.ONE * r
	aim_ring.position = Vector3(here.x, 0.08, here.y)
	if aim_slot >= 0 and a.kind == "blast":
		var p := ground_at(get_viewport().get_mouse_position())
		p = here + (p - here).limit_length(r)
		aim_mark.visible = true
		aim_mark.scale = Vector3.ONE * float(a.radius)
		aim_mark.position = Vector3(p.x, 0.08, p.y)
	elif aim_slot >= 0 and a.kind in ["dash", "blink"]:
		# Marks the landing spot by the same rule the match uses, walls included.
		var to := ground_at(get_viewport().get_mouse_position()) - me.pos
		var p := world.map.landing(me.pos, to.normalized(), r if a.get("stop", false) else clampf(to.length(), 1.5 if a.kind == "dash" else 0.0, r))
		aim_mark.visible = true
		aim_mark.scale = Vector3.ONE * 0.6
		aim_mark.position = Vector3(p.x, 0.08, p.y)
	elif aim_slot >= 0 and a.kind in ["line", "cone"]:
		var dir := (ground_at(get_viewport().get_mouse_position()) - here).normalized()
		var p := here + dir * r
		aim_mark.visible = true
		aim_mark.scale = Vector3.ONE * maxf(0.4, a.get("width", 0.8))
		aim_mark.position = Vector3(p.x, 0.08, p.y)
