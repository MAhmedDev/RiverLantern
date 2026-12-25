class_name HudBars extends Hud
## Health bars and damage numbers. They follow units on the ground, so they are redrawn every frame, while the panels in Hud,
## which cost five times as much and change only when the match steps, are redrawn 30 times a second.
var panels_hud: Hud

func _ready() -> void:
	pass

func _process(_dt: float) -> void:
	queue_redraw()

func _input(_e: InputEvent) -> void:
	pass

func _draw() -> void:
	if game == null or game.cam == null:
		return
	var t0 := Time.get_ticks_usec()
	_over(panels_hud.numbers)
	game.lap["bars"] = Time.get_ticks_usec() - t0
