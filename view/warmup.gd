class_name Warmup
## Only in a browser: loads what a match draws with while the title is on the screen, one shader at a time. The page translates them in the
## background on the other cores (tools/web_head.js), so that the first match does not stand still for half a minute.
## A shader that is missing here does no harm: it is translated when it is first drawn, and the match waits for it.
const ONE_BY_ONE := ["terrain", "landmark", "water", "falls", "paving", "tracks", "den", "disc", "marker", "seen", "through", "bolt", "beam", "tell", "thread", "wisp"]
const IN_SWARMS := ["leaf", "stone", "pigeon", "halo", "lantern", "lantern_glow", "leaf_fall", "rain"]
const BOTH := ["city", "umbrella"]
static var _kept: Array[Shader] = []

static func run(host: Node) -> void:
	if not OS.has_feature("web") or not _kept.is_empty():
		return
	for i in 3:                             # first the title itself
		await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.startMatchShaders && startMatchShaders()")
	# The engine hands a shader on when it is first drawn, so each is drawn once on a patch in a hidden window of 4 by 4 pixels. There is no light
	# in there, which never happens in the game: the page knows by that, and need not wait for a shader nobody will see.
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
	for use: Array in [["one", ONE_BY_ONE], ["many", IN_SWARMS], ["both", BOTH]]:
		for n: String in use[1]:
			await _wear(patch, load("res://view/%s.gdshader" % n), use[0])
	await _wear(patch, Creatures.still("brick").shader, "one")
	JavaScriptBridge.eval("window.warming = false")
	hidden.queue_free()

static func _wear(patch: MeshInstance3D, s: Shader, use: String) -> void:
	_kept.append(s)
	JavaScriptBridge.eval("window.shaderUse = '%s'" % use)
	var m := ShaderMaterial.new()
	m.shader = s
	patch.material_override = m
	await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.shaderUse = 'one'")
