class_name Loading extends Ui
## Between PLAY and the match: who plays whom, and a pizza that bakes slice by slice while the city is built behind it.
## The building stops for a breath whenever it says `await Loading.step(share)`, so that this page keeps moving. With no such page
## open (tests, tools) step() returns at once and everything is built in one go, as before.
const BREATH := 0.045            # seconds of work between two pictures
const LEAST := 2.6               # and nobody can read the names faster than this; a click or a key goes on as soon as all is ready
const BAKING := preload("res://view/loading.gdshader")
static var page: Loading = null

var world: World = null
var me: Unit = null
var portraits := {}
var advice: Array = []
var back: Texture2D = null
var share := 0.0                 # how much is ready
var shown_ := 0.0
var age := 0.0
var hurry := false
var leaving := -1.0
var pie: ColorRect
var _drawn := 0

static func step(to := -1.0) -> void:
	if page == null:
		return
	page.share = maxf(page.share, to)
	if Time.get_ticks_usec() - page._drawn > BREATH * 1e6:
		await page.get_tree().process_frame
		if page:
			page._drawn = Time.get_ticks_usec()

func _ready() -> void:
	page = self
	pie = ColorRect.new()
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = BAKING
	m.set_shader_parameter("noise_tex", Scenery.tex("noise"))
	pie.material = m
	add_child(pie)
	var keys: Array = Hints.TEXT.keys().filter(func(k: String) -> bool: return not k in ["start", "points", "siren", "mountain"])
	advice = Hints.TEXT[keys.pick_random()]

func _exit_tree() -> void:
	if page == self:
		page = null

func _input(e: InputEvent) -> void:
	if e.is_pressed() and (e is InputEventMouseButton or e is InputEventKey):
		hurry = true
	if leaving < 0.0:
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	age += dt
	shown_ = move_toward(shown_, share, dt * maxf(0.7, (share - shown_) * 6.0))
	if leaving >= 0.0:
		leaving += dt / 0.35
		modulate.a = 1.0 - leaving
		if leaving >= 1.0:
			queue_free()
	(pie.material as ShaderMaterial).set_shader_parameter("done", shown_)
	queue_redraw()

## Whether the page has been up long enough, with the whole pizza on it.
func read() -> bool:
	return shown_ >= 0.999 and (age >= LEAST or hurry)

func leave() -> void:
	page = null
	leaving = 0.0

func _draw() -> void:
	begin()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.12))
	if back:
		var s := maxf(size.x / back.get_width(), size.y / back.get_height())
		var b := back.get_size() * s
		draw_texture_rect(back, Rect2((size - b) * 0.5, b), false, Color(0.34, 0.38, 0.55))
	var mid := Vector2(size.x * 0.5, size.y * 0.47)
	var r := 118.0
	pie.size = Vector2.ONE * r * 2.0
	pie.position = mid - pie.size * 0.5
	draw_circle(mid, r * 1.04, Color(0.04, 0.09, 0.20, 0.85), true, -1.0, true)
	txt(Vector2(mid.x, 66), Game.TITLE, 40, Color(1.0, 0.82, 0.48), 1, serif, 10)
	for t in 2:
		txt(Vector2(mid.x + (t * 2 - 1) * 420.0, mid.y - 272.0), Game.TEAM[t], 32, Game.TEAM_COLOR[t].lightened(0.2), 1, serif, 8)
	if world:
		for u in world.heroes:
			var i := Heroes.ROLES.find(u.role)
			var side := -1.0 if u.team == 0 else 1.0
			var at := Vector2(mid.x + side * 268.0, mid.y - 200.0 + i * 100.0)
			var mine := u == me
			round_face(at, 42, portraits.get(u.key), Heroes.DB[u.key].color.darkened(0.45), Color(1.0, 0.85, 0.5) if mine else Game.TEAM_COLOR[u.team])
			_beside(at + Vector2(side * 60.0, 2), u.name, 23, Color(1.0, 0.88, 0.55) if mine else PAPER, side, serif, 6)
			_beside(at + Vector2(side * 60.0, 25), Heroes.DB[u.key].title + ("  -  you" if mine else ""), 14, Color(0.86, 0.84, 0.82), side, font, 4)
	var foot := Rect2(mid.x - 400, size.y - 150, 800, 104)
	skin("panel", foot)
	txt(Vector2(mid.x, foot.position.y + 36), advice[0], 19, BRASS, 1, serif)
	wrap_text(foot.position + Vector2(34, 60), advice[1], 732, 14)

func _beside(p: Vector2, s: String, size_: int, c: Color, side: float, f: Font, rim: int) -> void:
	if side < 0.0:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	txt(p, s, size_, c, 0, f, rim)
