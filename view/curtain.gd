class_name Curtain extends Control
## The first thing on screen: the name and a small light that fills while pictures and shaders are made ready. On a very first run that
## takes several seconds, and without this the window would look frozen.
var share := 0.0            # how much is ready, 0 to 1
var note := ""
var leaving := false
var clock := 0.0
var fade := 1.0
var shown := 0.0
var serif := SystemFont.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	serif.font_names = PackedStringArray(["Noto Serif", "DejaVu Serif", "Liberation Serif", "serif"])
	serif.font_weight = 700

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	clock += dt
	shown = move_toward(shown, share, dt * 2.0)
	if leaving:
		fade -= dt * 2.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if fade <= 0.0:
			get_parent().queue_free()
			return
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.03, 0.065, fade))
	var c := size * 0.5
	var w := serif.get_string_size(Game.TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	draw_string(serif, c + Vector2(-w * 0.5, -10), Game.TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 60, Color(1.0, 0.82, 0.48, fade))
	draw_rect(Rect2(c + Vector2(-150, 28), Vector2(300, 3)), Color(1, 1, 1, 0.10 * fade))
	draw_rect(Rect2(c + Vector2(-150, 28), Vector2(300 * shown, 3)), Color(1.0, 0.72, 0.34, (0.8 + 0.2 * sin(clock * 5.0)) * fade))
	if note != "":
		var f := ThemeDB.fallback_font
		var n := f.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(f, c + Vector2(-n * 0.5, 62), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.75, 0.72, 0.70, fade))
