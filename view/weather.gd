class_name Weather extends Node3D
## In about half of all matches a summer shower crosses the city: grey light, rain, and streets that shine for a while afterwards. Only for the eye; the
## match's own seed decides, so that a match seen again has the same weather.
const STAYS := 50.0
const DRIES := 130.0
const DROPS := [400, 1000, 1600]       # by graphics setting
const SHOUTS := ["It is raining! Quick, the washing!", "Rain! And I have just hung out the sheets!", "Rain! Everybody take a chair in!"]

var game: MatchView
var starts := INF
var falling := 0.0             # 0 dry, 1 pouring
var wet := 0.0                 # how much of it is still on the streets
var _mats: Array[ShaderMaterial] = []
var _told := false

func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("rain%d" % game.world.rng.seed)
	if r.randf() < 0.55:
		starts = r.randf_range(150.0, 780.0) * (0.6 if game.world.quick else 1.0)
		if City.capodanno():
			starts = INF             # nobody would forgive it
	var many: int = DROPS[clampi(int(game.settings.get("quality", 1)), 0, 2)]
	for rings in 2:
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		@warning_ignore("integer_division")
		mm.instance_count = many / (2 if rings == 1 else 1)
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		var sm := ShaderMaterial.new()
		sm.shader = load("res://view/rain.gdshader")
		sm.set_shader_parameter("rings", float(rings))
		_mats.append(sm)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(300, 40, 260))
		add_child(mi)
	visible = false

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("rained", 0.0)

## Everything follows from the time, so jumping about in a match gives the right streets at once.
func _process(_dt: float) -> void:
	var since := game.world.t - starts
	falling = smoothstep(0.0, 7.0, since) * smoothstep(STAYS, STAYS - 9.0, since)
	var now := smoothstep(0.0, 16.0, since) * smoothstep(STAYS + DRIES, STAYS, since)
	if absf(now - wet) > 0.002 or (now == 0.0) != (wet == 0.0):
		wet = now
		RenderingServer.global_shader_parameter_set("rained", wet)
	visible = falling > 0.0
	game.scenery.gloom = smoothstep(-6.0, 5.0, since) * smoothstep(STAYS + 14.0, STAYS - 6.0, since)
	game.sfx.rain(falling)
	if visible:
		for m in _mats:
			m.set_shader_parameter("amount", falling)
			m.set_shader_parameter("focus", game.focus)
			m.set_shader_parameter("dusk", game.scenery.dusk)
	if since > 1.0 and since < 12.0 and not _told:
		_told = true
		game.hud.announce(SHOUTS[randi() % SHOUTS.size()], Color(0.72, 0.84, 1.0), 3.0)
