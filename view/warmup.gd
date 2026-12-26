class_name Warmup
## Only in a browser: loads what a match draws with while the title is on the screen, one shader at a time. The page translates them in the
## background on the other cores (tools/web_head.js), so that the first match does not stand still for half a minute.
## A shader that is missing here does no harm: it is translated when it is first drawn, and the match waits for it.
const ONE_BY_ONE := ["terrain", "landmark", "water", "falls", "paving", "tracks", "den", "disc", "marker", "seen", "through", "bolt", "beam", "tell", "brush", "thread", "wisp", "fire", "homeward"]
const IN_SWARMS := ["leaf", "stone", "pigeon", "halo", "lantern", "lantern_glow", "petals", "fireflies", "rain"]
const BOTH := ["city", "umbrella"]
static var _kept: Array[Material] = []
static var _asked := false            # the page has been told everything a match needs

## How much of it is translated, 0 to 1. A match that starts sooner stands still until the rest is done.
static func done() -> float:
	if not OS.has_feature("web"):
		return 1.0
	var part: Variant = JavaScriptBridge.eval("window.shadersDone ? shadersDone() : 1")
	return float(part) if _asked else minf(float(part), 0.99) * 0.5

static func run(host: Node) -> void:
	if not OS.has_feature("web") or not _kept.is_empty():
		return
	for i in 3:                             # first the title itself
		await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.startMatchShaders && startMatchShaders()")
	var patch := _patch(host)
	for use: Array in [["one", ONE_BY_ONE], ["many", IN_SWARMS], ["both", BOTH]]:
		for n: String in use[1]:
			await _wear(patch, _dress(load("res://view/%s.gdshader" % n)), use[0])
	await _wear(patch, _dress(Creatures.still("brick").shader), "one")
	for m: Material in [Fx._spark_mat(Color.WHITE, true), Fx._spark_mat(Color.WHITE, false), Fx._scrap_mat("leaf"), Fx._streak_mat(Color.WHITE), Debris.stuff(Debris.STONE), Debris.stuff(Debris.WOOD), Debris.stuff(Debris.SHARD)]:
		await _wear(patch, m, "many")
	_put_away(patch)
	_asked = true

static var _towns := {"naples": true}

## The shaders another city has of its own. Safe to call every frame; done() counts them.
static func town(host: Node, t: String) -> void:
	if not OS.has_feature("web") or not _asked or _towns.has(t):
		return
	_towns[t] = true
	_asked = false
	var patch := _patch(host)
	for use: Array in [["one", ["terrain", "water"]], ["many", ["lantern", "lantern_glow"]], ["both", ["city"]]]:
		for n: String in use[1]:
			await _wear(patch, _dress(Dress.shader(n, t)), use[0])
	_put_away(patch)
	_asked = true

## The engine hands a shader on when it is first drawn, so each is drawn once on a patch in a hidden window of 4 by 4 pixels. There is no light
## in there, which never happens in the game: the page knows by that, and need not wait for a shader nobody will see.
static func _patch(host: Node) -> MeshInstance3D:
	var hidden := SubViewport.new()
	hidden.size = Vector2i(4, 4)
	hidden.own_world_3d = true
	hidden.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(hidden)
	hidden.add_child(Camera3D.new())
	var patch := MeshInstance3D.new()
	patch.mesh = QuadMesh.new()
	patch.position = Vector3(0, 0, -1)
	patch.extra_cull_margin = 100.0
	hidden.add_child(patch)
	JavaScriptBridge.eval("window.warming = true")
	return patch

static func _put_away(patch: MeshInstance3D) -> void:
	JavaScriptBridge.eval("window.warming = false")
	patch.get_parent().queue_free()

static func _dress(s: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	return m

static func _wear(patch: MeshInstance3D, m: Material, use: String) -> void:
	_kept.append(m)
	JavaScriptBridge.eval("window.shaderUse = '%s'" % use)
	patch.material_override = m
	await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.shaderUse = 'one'")
