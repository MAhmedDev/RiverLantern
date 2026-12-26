class_name LoadingScreen extends Ui
## What stands on the screen between Play and the match while a browser gets its graphics card ready: a wall of printed pictures, our heroes in
## front of their streets. Each picture has three layers that glide past each other, slowly and steadily; the hero that was picked
## climbs out of the big frame in the middle. The pictures are made by tools/make_loading.sh. Everything here is a plain picture on the screen,
## so that this screen needs nothing new from the graphics card itself.
const GAP := 12.0
const DARK := Color(0.047, 0.055, 0.102)
# On a sheet of 1600 by 900: [box, where it slides in from, where the head goes (share of the box), size of the hero (0: only the
# street, because the big hero reaches up in front of it), mirrored]
const BOXES := [
	[Rect2(-30, -30, 384, 580), Vector2(-1, 0), Vector2(0.52, 0.36), 0.60, false], [Rect2(-30, 562, 384, 368), Vector2(0, 1), Vector2(0.50, 0.40), 0.52, false],
	[Rect2(366, -30, 344, 318), Vector2(0, -1), Vector2(0.46, 0.45), 0.0, false], [Rect2(722, -30, 344, 318), Vector2(0, -1), Vector2(0.62, 0.45), 0.46, true],
	[Rect2(1078, -30, 552, 372), Vector2(1, 0), Vector2(0.44, 0.42), 0.56, false], [Rect2(1078, 354, 270, 576), Vector2(0, 1), Vector2(0.50, 0.34), 0.56, true],
	[Rect2(1360, 354, 270, 306), Vector2(1, 0), Vector2(0.44, 0.46), 0.42, true]]
const BIG := [Rect2(366, 300, 700, 630), Vector2(0, 1), Vector2(0.52, 0.10), 0.98, false]
const COUNT := Rect2(1360, 672, 270, 258)
# Which street a hero stands in, and which part of that picture (0 left or top, 1 right or bottom)
const HOME := {
	"gennaro": ["ovens", 0.30], "concetta": ["alley", 0.40], "nunzia": ["street", 0.80], "ciuccio": ["steps", 0.85], "fiammetta": ["wheel", 0.12], "pasquale": ["corner", 0.35],
	"carmela": ["seafront", 0.45], "gaetano": ["moka", 0.30], "rosaria": ["moka", 0.58], "pulcinella": ["market", 0.75], "totonno": ["seafront", 0.10], "munaciello": ["alley", 0.75],
	"assunta": ["street", 0.50], "mimi": ["corner", 0.80], "sasa": ["market", 0.30], "signal": ["wheel", 0.80], "ngubu": ["steps", 0.30], "pelejo": ["street", 0.20], "bufeo": ["steps", 0.72], "kapi": ["market", 0.72]}
# The other cities have five streets each: everybody stands in one of them, at one end or the other.
const STREETS := {"iquitos": ["iq_iron", "iq_malecon", "iq_hut", "iq_pier", "iq_island"], "kinshasa": ["ki_stage", "ki_tower", "ki_station", "ki_shoe", "ki_hippo"]}
const ORDER := ["concetta", "ciuccio", "nunzia", "mimi", "carmela", "fiammetta", "pulcinella", "totonno", "rosaria", "sasa", "gaetano", "munaciello", "pasquale", "assunta", "gennaro", "signal", "ngubu", "pelejo", "bufeo", "kapi"]
const TURNS := [4, 1, 3, 5, 0, 6, 2]
const CROSS := 20.0           # seconds from one end of the glide to the other
const TURN := 2.3             # seconds between one box changing its picture and the next

static var pics := {}
static var heads := {}
static var place := "naples"  # whose streets
static var fine := true       # the big frame gets prints of its own size (Low graphics does without)
var star := "gennaro"         # the hero in the big frame
var progress := 0.0
var shown := 0.0              # follows progress smoothly
var t := 0.0
var cards: Array[Dictionary] = []          # per box: who, since, which way it glides, the same of who was there before, and when it first slides in
var queue: Array = []
var coming := ""
var next_turn := 4.0
var gone := INF               # when the boxes started to slide away
var turn_of := 0
var next_look := 1.0

## Whose streets are to hang there. In a browser those of the other cities arrive a little after the title: until then, Naples.
static func show_town(t: String) -> void:
	place = t if STREETS.has(t) and ResourceLoader.exists("res://art/loading/%s_near.webp" % STREETS[t][4]) else "naples"

static func _home(who: String) -> Array:
	if place == "naples":
		return HOME[who]
	var i := ORDER.find(who)
	return [STREETS[place][i % 5], 0.30 if i % 10 < 5 else 0.70]

## No two pictures on the wall may have the same: the street, and which end of it where there are only five.
static func _spot(who: String) -> String:
	var h := _home(who)
	return h[0] if place == "naples" else "%s %s" % h

## What the wall needs first: the hero in the middle, the other boxes, and whoever comes next. One picture at a time, so that nothing stands
## still meanwhile. Safe to call again.
static func fetch(tree: SceneTree, middle: String) -> void:
	if heads.is_empty():
		heads = JSON.parse_string(FileAccess.get_file_as_string("res://art/loading/heads.json"))
	pics.title = Menu.LOGO
	await _bring(tree, ["slice"])
	for k: String in [middle] + cast(middle):
		await want(tree, k)
	await _sharpen(tree, middle)

## The large prints for the big frame. In a browser they come with the second pack, a little after the title: until then the small ones do.
static func _sharpen(tree: SceneTree, middle: String) -> void:
	for n: String in [_home(middle)[0] + "_far", _home(middle)[0] + "_near", middle]:
		if fine and pics.has(n) and not pics.has("big/" + n) and ResourceLoader.exists("res://art/loading/big/%s.webp" % n):
			pics["big/" + n] = load("res://art/loading/big/%s.webp" % n)
			await tree.process_frame

## The print that suits the box. The small one stays the measure of where everything goes.
static func _print(n: String, box: Array) -> Texture2D:
	return pics.get("big/" + n, pics[n]) if box == BIG else pics[n]

static func want(tree: SceneTree, k: String) -> void:
	await _bring(tree, [_home(k)[0] + "_far", _home(k)[0] + "_near", k])

static func _bring(tree: SceneTree, names: Array) -> void:
	for n: String in names:
		if not pics.has(n):
			pics[n] = load("res://art/loading/%s.webp" % n)
			await tree.process_frame

## Who hangs in the seven boxes round the hero in the middle: everybody in front of a street of their own.
static func cast(middle: String) -> Array:
	var used := [_spot(middle)]
	var out := []
	for k: String in ORDER:
		if out.size() < BOXES.size() and k != middle and not used.has(_spot(k)):
			used.append(_spot(k))
			out.append(k)
	return out

static func has(k: String) -> bool:
	return pics.has(k) and pics.has(_home(k)[0] + "_far") and pics.has(_home(k)[0] + "_near")

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var here := cast(star)
	queue = ORDER.filter(func(k: String) -> bool: return k != star and not here.has(k))
	for i in BOXES.size():
		cards.append({"who": here[i], "since": 0.0, "way": 1.0 - 2.0 * (i % 2), "before": "", "old": 0.0, "delay": 0.10 + 0.09 * [0, 3, 1, 2, 4, 5, 6][i]})
	await fetch(get_tree(), star)
	_choose()

## Whose turn it is next, in a street that hangs nowhere else at that moment.
func _choose() -> void:
	var used := [_spot(star)]
	for i in cards.size():
		if i != TURNS[turn_of % 7]:
			used.append(_spot(cards[i].who))
	coming = queue[0]
	for k: String in queue:
		if not used.has(_spot(k)):
			coming = k
			break
	queue.erase(coming)
	want(get_tree(), coming)

## The match behind is ready: everything slides back out to where it came from.
func leave() -> void:
	gone = t
	await get_tree().create_timer(1.0).timeout
	pics.clear()          # a lot of memory on the graphics card
	queue_free()

static func _mirrored(box: Array, who: String) -> bool:
	return box[4] and who != "carmela"          # she wears a number

func _process(dt: float) -> void:
	step(minf(dt, 0.05))          # after a pause it goes on where it was
	queue_redraw()

func step(dt: float) -> void:
	t += dt
	if t > next_look:          # have the large prints arrived meanwhile?
		next_look = t + 1.0
		_sharpen(get_tree(), star)
	shown = move_toward(shown, progress, dt * maxf(0.25, absf(progress - shown) * 3.0))
	if t > next_turn and coming != "" and has(coming) and gone == INF:
		next_turn = t + TURN
		var c := cards[TURNS[turn_of % 7]]
		queue.append(c.who)
		c.before = c.who
		c.old = c.since
		c.who = coming
		c.since = t
		c.way = -c.way
		turn_of += 1
		_choose()

## Where the glide is after so many seconds, -1 to 1: the same speed all the way across, and a gentle turn when a picture hangs that long.
static func glide(age: float) -> float:
	return asin(0.985 * sin(age * PI / CROSS - PI * 0.5)) / asin(0.985)

static func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 4.0)

## The part of a picture lying at `whole` that shows inside `clip`.
func _piece(pic: Texture2D, whole: Rect2, clip: Rect2, flip := false, tint := Color.WHITE) -> void:
	var r := whole.intersection(clip)
	if r.size.x < 0.5 or r.size.y < 0.5:
		return
	var k := pic.get_size() / whole.size
	var src := Rect2((r.position - whole.position) * k, r.size * k)
	if flip:
		src.position.x = pic.get_width() - src.end.x
		r.size.x = -r.size.x
	draw_texture_rect_region(pic, r, src, tint)

## One picture in its frame. `age` counts from when it appeared: the hero glides one way
## (`way`, 1 or -1), the street the other way and less, all of it coming a little closer.
func _scene(who: String, box: Array, r: Rect2, clip: Rect2, age: float, k: float, way: float) -> void:
	var home: Array = _home(who)
	var g := glide(age)
	for layer in 2:
		var pic := _print(home[0] + ("_far" if layer == 0 else "_near"), box)
		var grow := 1.14 + (0.03 if layer == 0 else 0.06) * (g + 1.0)
		var z := maxf(r.size.x / pic.get_width(), r.size.y / pic.get_height()) * grow
		var whole := pic.get_size() * z
		var share := Vector2(1.0 - home[1] if _mirrored(box, who) else home[1], 0.62)
		var far := (whole.x - r.size.x) * (0.22 if layer == 0 else 0.40)          # never past the edge of the picture
		var at := r.position - (whole - r.size) * share
		at.x = clampf(at.x, r.end.x - whole.x + far, r.position.x - far) - g * way * minf(far, r.size.x * (0.025 if layer == 0 else 0.05))
		_piece(pic, Rect2(at, whole), clip, _mirrored(box, who))
	if box != BIG and box[3] > 0.0:
		_hero_in(who, box, r, clip, age, k, way)

func _hero_in(who: String, box: Array, r: Rect2, clip: Rect2, age: float, k: float, way: float, tint := Color.WHITE) -> void:
	var pic: Texture2D = pics[who]
	var z: float = box[3] * k * (1.0 + 0.035 * (glide(age) + 1.0)) * {"ciuccio": 0.9, "munaciello": 1.1, "rosaria": 1.32}.get(who, 1.0)
	var head := Vector2(heads[who][0], heads[who][1])
	if _mirrored(box, who):
		head.x = pic.get_width() - head.x
	var at: Vector2 = r.position + r.size * box[2] - head * z + Vector2(glide(age) * way * r.size.x * 0.10, 0)
	_piece(_print(who, box), Rect2(at, pic.get_size() * z), clip, _mirrored(box, who), tint)

## Where a box hangs just now.
func _where(box: Array, delay: float, sx: float, sy: float) -> Rect2:
	var b: Rect2 = box[0]
	var r := Rect2(b.position.x * sx, b.position.y * sy, b.size.x * sx + (sx - 1.0) * GAP, b.size.y * sy + (sy - 1.0) * GAP)
	r.position += box[1] * size * (1.0 - _ease((t - delay) / 0.7))
	r.position += box[1] * size * pow(clampf((t - gone) / 0.6 - delay * 0.3, 0.0, 1.0), 3.0)
	return r

func _draw() -> void:
	begin()
	draw_rect(Rect2(Vector2.ZERO, size), Color(DARK, 1.0 - smoothstep(0.1, 0.5, t - gone)))
	var sx := size.x / 1600.0
	var sy := size.y / 900.0
	var k := minf(sx, sy)
	for i in BOXES.size():
		var c := cards[i]
		if t < c.delay or not has(c.who):
			if has(c.who) == false:
				c.delay = t + 0.05
			continue
		var r := _where(BOXES[i], c.delay, sx, sy)
		var f := _ease((t - c.since) / 0.6) if c.before != "" else 1.0
		if f < 0.999:          # the new picture pushes across, a bar of the wall in front of it
			var edge_x := r.position.x + r.size.x * f
			_scene(c.before, BOXES[i], r, Rect2(edge_x, r.position.y, r.end.x - edge_x, r.size.y), t - maxf(c.old, c.delay), k, -c.way)
			_scene(c.who, BOXES[i], r, Rect2(r.position, Vector2(r.size.x * f, r.size.y)), t - c.since, k, c.way)
			draw_rect(Rect2(edge_x - GAP * 0.5, r.position.y, GAP, r.size.y), DARK)
		else:
			_scene(c.who, BOXES[i], r, r, t - maxf(c.since, c.delay), k, c.way)
	_counter(_where([COUNT, Vector2(1, 0)], 0.8, sx, sy), k)
	if has(star):
		var r := _where(BIG, 0.0, sx, sy)
		_scene(star, BIG, r, r, t, k, 1.0)
		var free := Rect2(Vector2(-size.x, -size.y), Vector2(size.x * 3.0, r.end.y + size.y))          # out of the frame on every side but the lower one
		r.position += Vector2(0, 260.0 * k * (1.0 - _ease((t - 0.35) / 0.8)))
		_hero_in(star, BIG, r, free, t, k, 1.0, Color(1, 1, 1, smoothstep(0.30, 0.45, t) * (1.0 - smoothstep(0.35, 0.6, t - gone))))
	if pics.has("title"):
		var pic: Texture2D = pics.title
		var f := _ease((t - 0.75) / 0.5)
		var w := 500.0 * k * (1.0 + 0.35 * (1.0 - f))
		var s := Vector2(w, w * pic.get_height() / pic.get_width())
		if f > 0.0:
			draw_texture_rect(pic, Rect2(Vector2(716.0 * sx, 776.0 * sy) - s * 0.5, s), false, Color(1, 1, 1, minf(1.0, f * 1.5) * (1.0 - smoothstep(0.0, 0.25, t - gone))))

## How far it is: a Margherita that comes together slice by slice.
func _counter(r: Rect2, k: float) -> void:
	draw_rect(r, Color(0.80, 0.20, 0.13))
	if not pics.has("slice"):
		return
	var pic: Texture2D = pics.slice
	var at := Vector2(r.position.x + r.size.x * 0.45, r.position.y + r.size.y * 0.36)
	var z := 96.0 * k / pic.get_height()
	for i in 8:
		var f := _ease((shown * 8.0 - i) * 1.0)
		draw_set_transform(at, (i + 0.5) * TAU / 8.0, Vector2.ONE * z)
		draw_texture(pic, Vector2(-pic.get_width() * 0.5, -pic.get_height() * 0.945), Color(0.10, 0.02, 0.02, 0.30))
		if f > 0.0:
			draw_set_transform(at, (i + 0.5) * TAU / 8.0, Vector2.ONE * z * (1.0 + 0.5 * (1.0 - f)))
			draw_texture(pic, Vector2(-pic.get_width() * 0.5, -pic.get_height() * 0.945), Color(1, 1, 1, f))
	draw_set_transform(Vector2.ZERO)
	txt(Vector2(at.x, at.y + 106.0 * k), "%d%%" % roundi(shown * 100.0), int(30 * k), Color(1.0, 0.93, 0.78), 1, serif, 0)
