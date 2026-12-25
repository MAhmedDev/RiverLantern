class_name Shot extends RefCounted
## A projectile. Homing shots follow a target (attacks); the rest fly straight (abilities).
var id := 0
var src: Unit
var team := 0
var pos := Vector2.ZERO
var dir := Vector2.RIGHT
var speed := 18.0
var width := 0.5
var left := 10.0
var born := 0.0
var homing: Unit = null
var slot := -1
var pierce := false
var damage := 0.0
var crit := false
var empowered := 0.0
var word := ""           # what the combination that made it stronger is called
var hit: Array[int] = []
var split := false      # already fanned out by a crystal
var dead := false
