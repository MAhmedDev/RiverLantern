class_name Dens extends Node3D
## Makes the animals in the alleys easy to find: each has a floor of its own with its sign on it, and sits there to be seen from far off.
## Shows only what the player's side knows, as the bots do: somebody of theirs has to walk past to see that an animal is gone.
const HUE := {"gatto": Color(1.0, 0.62, 0.12), "gabbiano": Color(0.16, 0.52, 0.95), "granchio": Color(0.95, 0.20, 0.10)}
const KINDS := ["gatto", "gabbiano", "granchio"]
const SIZE := {"gatto": 1.75, "gabbiano": 1.55, "granchio": 1.35}      # how much larger than their sculptures the animals are drawn
var game: MatchView
var list: Array[Dictionary] = []

func _ready() -> void:
	var pl := PlaneMesh.new()
	pl.size = Vector2(8.8, 8.8)
	pl.subdivide_width = 23
	pl.subdivide_depth = 23
	pl.custom_aabb = AABB(Vector3(-4.4, -1, -4.4), Vector3(8.8, 3, 8.8))
	var mats := {}
	for k: String in KINDS:
		var sm := ShaderMaterial.new()
		sm.shader = load("res://view/den.gdshader")
		sm.set_shader_parameter("noise_tex", Scenery.tex("noise"))
		sm.set_shader_parameter("hue", HUE[k])
		sm.set_shader_parameter("sign_", TownWords.say(game.world.map.town, "sign")[KINDS.find(k)])
		mats[k] = sm
	for i in game.world.camps.size():
		var c := game.world.camps[i]
		if c.side == 2:
			continue
		var floor_ := MeshInstance3D.new()
		floor_.mesh = pl
		floor_.material_override = mats[c.type]
		floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(floor_)
		floor_.position = Vector3(c.pos.x, 0, c.pos.y)
		var at := game.world.map.clamp_walk(c.pos)
		var m := Creatures.spawn(TownWords.model(game.world.map.town, c.type))          # stands in for the animal while nobody is near enough to see the real one
		m.scale = Vector3.ONE * SIZE[c.type]
		m.rotation.y = -PI * 0.5 + 0.3 * sin(i * 2.4)
		m.set_instance_shader_parameter("pose", Vector4(0, 0, 1, i * 0.21))
		add_child(m)
		m.position = Vector3(at.x, 0, at.y)
		list.append({"i": i, "floor": floor_, "beast": m, "at": at, "home": 0.0, "times": 0})

## When the player's side expects this animal: in the past if it should be there now.
func due(i: int) -> float:
	var w := game.world
	if game.me == null or w.brains.size() <= game.my_team:
		return w.camps[i].at if w.camps[i].unit == null else w.t - 1.0
	return w.brains[game.my_team].camp_eta[i]

## What this animal pays the player, as far as they know.
func worth(d: Dictionary) -> int:
	var w := game.world
	var share := 1.0 if game.me == null or game.me.role == "alleys" else World.GUEST
	return int((World.BOUNTY[w.camps[d.i].type] + w.t / 60.0) * (1.0 + World.RICHER * d.times) * share * w.gain)

## An animal that has been beaten often is bigger, up to a third.
static func size_of(key: String, times: int) -> float:
	return SIZE[key] * (1.0 + 0.033 * mini(times, World.TOUGHEST))

func _process(dt: float) -> void:
	var w := game.world
	if w.camps.is_empty():             # the match has been put away
		list.clear()
		return
	for d in list:
		var near: bool = d.at.distance_to(game.focus) < game.zoom * 1.6 + 8.0
		d.floor.visible = near
		var c := w.camps[d.i]
		var wait := due(d.i) - w.t
		if game.me == null or c.unit != null and game.shown(c.unit) or wait > 0.0:      # as they last saw it
			d.times = mini(c.beaten, World.TOUGHEST)
		d.beast.scale = Vector3.ONE * size_of(c.type, d.times)
		d.home = move_toward(d.home, float(wait <= 0.0), dt * 2.5)
		d.beast.visible = near and wait <= 0.0 and (c.unit == null or not game.shown(c.unit))
		if near:
			d.beast.position.y = game.scenery.foot_y(d.at)
			d.floor.set_instance_shader_parameter("home", d.home)
			d.floor.set_instance_shader_parameter("turn", clampf(1.0 - wait / World.CAMP_RESPAWN, 0.0, 1.0))
