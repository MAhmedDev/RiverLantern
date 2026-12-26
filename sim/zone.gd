class_name Zone extends RefCounted
## Ground area: either a delayed burst (delay > 0, burst = true) or a lingering field.
var id := 0
var src: Unit
var team := 0
var pos := Vector2.ZERO
var radius := 2.0
var slot := -1
var born := 0.0
var at := 0.0        # when a burst goes off / a field ends
var burst := true
var follow := false
var next_tick := 0.0
var dead := false
var caught := {}        # who has been stopped by it already: a field stops everybody once
var share := 1.0      # below 1: a second helping, weaker and without its other effects
