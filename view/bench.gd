class_name Bench extends CanvasLayer
## Measures the frame rate in a real match, in each graphics preset, and writes the result on the screen and in the console.
##   in a browser: http://localhost:8060/?bench=1        on the computer: ./play.sh -- bench=1
## bench=8 measures 8 seconds in each preset (12 if not given). Screens usually stop at 60 a second, so 60 means "at least 60".
const NAMES := ["Low", "High", "Ultra"]
const SETTLE := 3.0                   # seconds after a change of preset that do not count
var main: Node
var label := Label.new()
var lines := PackedStringArray()
var frames := PackedFloat32Array()    # seconds each frame took
var busy := 0.0                       # milliseconds the processor worked on them, all together
var quality := 0
var clock := 0.0
var last := 0
var length := 12.0

func _init(main_: Node) -> void:
	main = main_
	layer = 100
	length = float(main.opts.bench) if float(main.opts.bench) > 1.0 else 12.0

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.72)
	back.position = Vector2(40, 120)
	back.size = Vector2(820, 250)
	add_child(back)
	label.position = Vector2(60, 134)
	label.add_theme_font_size_override("font_size", 24)
	add_child(label)
	var size := get_viewport().get_visible_rect().size * get_viewport().get_screen_transform().get_scale()
	var card := RenderingServer.get_video_adapter_name()
	if OS.has_feature("web"):      # the engine only gets to hear "WebGL". SwiftShader or llvmpipe here means the browser draws without the graphics card
		card = str(JavaScriptBridge.eval("(() => { const g = document.createElement('canvas').getContext('webgl2'), e = g.getExtension('WEBGL_debug_renderer_info'); return g.getParameter(e ? e.UNMASKED_RENDERER_WEBGL : g.RENDERER); })()"))
	lines.append("%s, %d x %d" % [card, size.x, size.y])
	print("BENCH ", lines[0], ", ", RenderingServer.get_current_rendering_method())
	_begin()

func _begin() -> void:
	main.match_view.scenery.restyle(quality)
	frames.clear()
	busy = 0.0
	clock = 0.0
	last = Time.get_ticks_usec()
	label.text = "\n".join(lines) + "\nMeasuring %s ..." % NAMES[quality]

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()      # the engine smooths the time it hands out
	var dt := (now - last) / 1e6
	last = now
	clock += dt
	if clock > SETTLE:
		frames.append(dt)
		busy += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	if clock < SETTLE + length:
		return
	frames.sort()
	var total := 0.0
	for f in frames:
		total += f
	var slow := frames[mini(frames.size() - 1, int(frames.size() * 0.99))]
	lines.append("%s: %.0f frames a second, slowest moments %.0f, processor %.1f ms" % [NAMES[quality], frames.size() / total, 1.0 / slow, busy / frames.size()])
	print("BENCH ", lines[-1])
	quality += 1
	if quality < NAMES.size():
		_begin()
		return
	label.text = "\n".join(lines) + "\nDone."
	print("BENCH done")
	set_process(false)
