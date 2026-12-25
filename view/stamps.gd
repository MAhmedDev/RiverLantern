class_name Stamps extends SubViewport
## Pictures of icons, drawn once and reused. Every polygon, circle or arc drawn by a control gets a graphics buffer of its own that is
## made and thrown away at each redraw (about 25 microseconds each), and an icon has up to a dozen. Rectangles, lines, text and
## pictures cost next to nothing. Use Ui.stamp() rather than this directly.
const SIDE := 2048
static var _book: Stamps
var cells := {}             # what is drawn -> its place on the sheet
var ready_at := {}          # what is drawn -> frame from which the sheet shows it
var at := Vector2.ZERO
var row := 0.0

class Tile extends Ui:
	var paint := ""
	var args: Array = []
	var room := Vector2.ZERO
	func _draw() -> void:
		callv(paint, [Rect2(Vector2.ZERO, room)] + args)

static func find(host: Node, room: Vector2, paint: String, args: Array) -> Array:
	if not is_instance_valid(_book):
		_book = Stamps.new()
		_book.size = Vector2i(SIDE, SIDE)
		_book.transparent_bg = true
		_book.disable_3d = true
		_book.render_target_update_mode = SubViewport.UPDATE_DISABLED
		host.get_tree().root.add_child.call_deferred(_book)
	return _book._find(host, room, paint, args)

## The sheet and the place on it, or nothing while the picture is still being made.
func _find(host: Node, room: Vector2, paint: String, args: Array) -> Array:
	if not is_inside_tree():
		return []
	var zoom := maxf(1.0, host.get_viewport().get_screen_transform().get_scale().y * host.get_viewport().get_stretch_transform().get_scale().y) * 2.0      # twice as fine as the screen, which also smooths the edges
	var key := hash([paint, args, room, snappedf(zoom, 0.05)])
	if cells.has(key):
		return [get_texture(), cells[key]] if Engine.get_frames_drawn() >= ready_at[key] else []
	var need := (room * zoom).ceil()
	if at.x + need.x > SIDE:
		at = Vector2(0, at.y + row + 2.0)
		row = 0.0
	if at.y + need.y > SIDE:      # full, for example after many window sizes: start a clean sheet
		for c in get_children():
			c.queue_free()
		cells.clear()
		ready_at.clear()
		at = Vector2.ZERO
		row = 0.0
	var t := Tile.new()
	t.paint = paint
	t.args = args
	t.room = room
	t.set_anchors_preset(Control.PRESET_TOP_LEFT)
	t.position = at
	t.scale = Vector2(zoom, zoom)
	add_child(t)
	cells[key] = Rect2(at, room * zoom)
	ready_at[key] = Engine.get_frames_drawn() + 2
	at.x += need.x + 2.0
	row = maxf(row, need.y)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	return []
