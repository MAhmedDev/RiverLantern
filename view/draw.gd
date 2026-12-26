class_name Ui extends Control
## Small immediate-mode drawing kit shared by the menu and the in-match HUD.
const INK := Color(0.06, 0.09, 0.18, 0.95)
const PAPER := Color(0.97, 0.94, 0.86)
const BRASS := Color(1.0, 0.70, 0.30)        # the ember of the logo: headings and whatever counts
const DIM := Color(0.60, 0.65, 0.78)
const AQUA := Color(0.35, 0.86, 0.84)         # and its water
static var HEAD: FontFile = load("res://art/rivals.ttf")      # our own letters, tools/make_font.sh
const ABILITIES := preload("res://art/abilities.png")
const ITEMS := preload("res://art/items.png")
const TOPPINGS := preload("res://art/toppings.png")
## Drawn by tools/make_skins.sh. name -> [picture, empty rim around it, width of its border], in pixels of the screen; the pictures are twice as fine.
const SKINS := {
	"panel": [preload("res://art/ui/panel.png"), 10, 30], "tip": [preload("res://art/ui/tip.png"), 10, 14], "off": [preload("res://art/ui/button_off.png"), 4, 13], "hot": [preload("res://art/ui/button_hot.png"), 4, 13],
	"on": [preload("res://art/ui/button_on.png"), 4, 13], "tube": [preload("res://art/ui/tube.png"), 2, 8], "slot": [preload("res://art/ui/slot.png"), 4, 0], "empty": [preload("res://art/ui/empty.png"), 4, 0], "medal": [preload("res://art/ui/medal.png"), 10, 0],
	"ring": [preload("res://art/ui/ring.png"), 4, 0], "dock": [preload("res://art/ui/dock.png"), 10, 0], "top": [preload("res://art/ui/top.png"), 10, 0], "map": [preload("res://art/ui/map.png"), 10, 0], "card": [preload("res://art/ui/card.png"), 6, 0]}
const AWNING := preload("res://art/ui/awning.png")
var font: Font
var serif: Font               # headings, names, numbers
var press: SystemFont         # the newspaper
var buttons: Array[Dictionary] = []
var panels: Array[Rect2] = []
var tip: Dictionary = {}
static var spying := false           # tools/look_text.gd notes where every text lands
static var finger := Vector2.INF     # and this stands in for the mouse there
var frames: Array[Rect2] = []
static var noted: Array[Array] = []   # [who draws, rectangle, text, panel it starts in]

func _init() -> void:
	font = ThemeDB.fallback_font
	if HEAD.fallbacks.is_empty():
		HEAD.fallbacks = [font]          # signs our letters lack
	serif = HEAD
	press = SystemFont.new()
	press.font_names = PackedStringArray(["Noto Serif", "DejaVu Serif", "Liberation Serif", "serif"])
	press.font_weight = 700
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(Control.PRESET_FULL_RECT)

func begin() -> void:
	if spying:
		var me := self
		noted.assign(noted.filter(func(t: Array) -> bool: return t[0] != me))
		frames.clear()
	buttons.clear()
	panels.clear()
	tip = {}

func mouse() -> Vector2:
	return (get_viewport().get_mouse_position() if finger == Vector2.INF else finger) / unit

## Between shrink() and unshrink() everything is drawn smaller: a page of the size `page` that covers the whole screen. What can be
## clicked, the tip and the notes for tools/look_text.gd are turned into places on the screen at the end.
var unit := 1.0
var page := Vector2.ZERO
var _from := [0, 0, 0]

func shrink(k: float) -> void:
	unit = k
	page = size / k
	_from = [buttons.size(), panels.size(), frames.size()]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)

func unshrink() -> void:
	for i in range(_from[0], buttons.size()):
		buttons[i].rect = _on_screen(buttons[i].rect)
	for i in range(_from[1], panels.size()):
		panels[i] = _on_screen(panels[i])
	for i in range(_from[2], frames.size()):
		frames[i] = _on_screen(frames[i])
	if not tip.is_empty():
		tip.pos *= unit
	unit = 1.0
	page = size
	draw_set_transform(Vector2.ZERO)

func _on_screen(r: Rect2) -> Rect2:
	return Rect2(r.position * unit, r.size * unit)

func txt(p: Vector2, s: String, size_ := 14, c := PAPER, align := 0, f: Font = null, outline := 3) -> void:
	var fo := f if f else font
	if align != 0:
		p.x -= fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x * 0.5 * align
	if spying and s.strip_edges() != "":
		_note(Rect2(p - Vector2(0, size_ * 0.72), Vector2(fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x, size_ * 0.74)), s)
	if outline > 0:
		draw_string_outline(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, outline, Color(0, 0, 0, c.a * 0.85))
	draw_string(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)

## One line made small enough for its place, but never smaller than 10.
func txt_fit(p: Vector2, s: String, width: float, size_ := 14, c := PAPER, f: Font = null) -> void:
	while size_ > 10 and (f if f else font).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > width:
		size_ -= 1
	txt(p, s, size_, c, 0, f)

func wrap_text(p: Vector2, s: String, width: float, size_ := 13, c := PAPER) -> float:
	if spying and s != "":
		var all := font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, width, size_)
		_note(Rect2(p - Vector2(0, size_ * 0.72), all - Vector2(0, size_ * 0.5)), s)
	draw_multiline_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, width, size_, -1, c)
	return font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, width, size_).y

func _note(r: Rect2, s: String) -> void:
	var inside := Rect2()
	for q in frames:
		if q.has_point(r.position + Vector2(1, minf(r.size.y * 0.5, 8.0))):
			inside = q
	noted.append([self, _on_screen(r), s, _on_screen(inside)])

## Draws an icon function's result as a picture made once: stamp(r, "ability_icon", [ability, colour, true]).
## Use it for anything built from circles, arcs or polygons, which are slow to redraw (see Stamps).
func stamp(r: Rect2, paint: String, args: Array) -> void:
	var pic := Stamps.find(self, r.size, paint, args)
	if pic.is_empty():
		callv(paint, [r] + args)
	else:
		draw_texture_rect_region(pic[0], r, pic[1])

static var _disc: ImageTexture

## A filled circle. Much cheaper than draw_circle.
func dot(p: Vector2, r: float, c: Color) -> void:
	if _disc == null:
		var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(31.5 - Vector2(x - 31.5, y - 31.5).length(), 0.0, 1.0)))
		img.generate_mipmaps()
		_disc = ImageTexture.create_from_image(img)
	draw_texture_rect(_disc, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

static var _boxes: Dictionary = {}

## One of the modelled parts, filling r. Parts with a border keep it as wide as it is and stretch only the middle; fine makes the border narrower.
func skin(n: String, r: Rect2, tint := Color.WHITE, fine := 1.0) -> void:
	var k: Array = SKINS[n]
	if k[2] == 0:
		var art: Vector2 = k[0].get_size() * 0.5 - Vector2.ONE * k[1] * 2.0
		var rim: Vector2 = r.size / art * float(k[1])
		draw_texture_rect(k[0], Rect2(r.position - rim, r.size + rim * 2.0), false, tint)
		return
	if not _boxes.has(n):
		var b := StyleBoxTexture.new()
		b.texture = k[0]
		b.set_texture_margin_all((k[1] + k[2]) * 2.0)
		b.set_expand_margin_all(k[1] * 2.0)
		_boxes[n] = b
	var box: StyleBoxTexture = _boxes[n]
	if box.modulate_color != tint:
		box = box.duplicate()
		box.modulate_color = tint
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.5 * fine * unit)
	draw_style_box(box, Rect2(r.position * 2.0 / fine, r.size * 2.0 / fine))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)

## A plain box with round corners.
func slab(r: Rect2, c: Color, line := Color.TRANSPARENT, wide := 0.0, round_ := 7.0) -> void:
	round_ = minf(floorf(round_), minf(r.size.x, r.size.y) * 0.5)
	var key := [c, line, wide, round_]
	if not _boxes.has(key):
		if _boxes.size() > 600:
			_boxes.clear()
		_boxes[key] = _round_box(c, line, ceilf(wide), round_)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.5 * unit)
	draw_style_box(_boxes[key], Rect2(r.position * 2.0, r.size * 2.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)

## As a small picture whose middle is stretched, twice as fine as the screen: a StyleBoxFlat would get a new graphics buffer at every redraw (see Stamps).
static func _round_box(c: Color, line: Color, wide: float, round_: float) -> StyleBoxTexture:
	var rim := ceili(maxf(round_, wide) * 2.0)
	var n := rim * 2 + 2
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var q := Vector2(absf(x + 0.5 - n * 0.5), absf(y + 0.5 - n * 0.5)) - Vector2.ONE * (n * 0.5 - round_ * 2.0)
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - round_ * 2.0      # how far outside the edge
			var paint := c.lerp(line, clampf(d + wide * 2.0 + 0.5, 0.0, 1.0)) if wide > 0.0 else c
			img.set_pixel(x, y, Color(paint, paint.a * clampf(0.5 - d, 0.0, 1.0)))
	var b := StyleBoxTexture.new()
	b.texture = ImageTexture.create_from_image(img)
	b.set_texture_margin_all(rim)
	return b

## A striped awning along the top of a panel.
func awning(r: Rect2) -> void:
	var n := roundi(r.size.x / 52.0)
	var w := r.size.x / n
	for i in n:
		draw_texture_rect(AWNING, Rect2(r.position.x + i * w, r.position.y - 15.0, w, 46.0), false)

func panel(r: Rect2, c := INK, _border := BRASS, block := true) -> void:
	if spying:
		frames.append(r)
	if spying and c.a > 0.6:                 # hides what was written there before
		var me := self
		noted.assign(noted.filter(func(t: Array) -> bool: return t[0] != me or not _on_screen(r.grow(2)).encloses(t[1])))
	skin("panel" if minf(r.size.x, r.size.y) > 170.0 else "tip", r, Color(1, 1, 1, clampf(c.a * 1.25, 0.0, 1.0)))
	if block:
		panels.append(r)

## A small box inside a panel.
func card(r: Rect2) -> void:
	if spying:
		frames.append(r)
	slab(r, Color(0.05, 0.08, 0.17), Color(0.30, 0.38, 0.62), 1.0)

static var _hoop: ImageTexture
static var _round: Dictionary = {}

## The part of a portrait that shows in a round frame, cut out once: a textured polygon would get a new graphics buffer at every redraw.
static func _cut_round(pic: Texture2D) -> ImageTexture:
	var src := pic.get_image()
	src.convert(Image.FORMAT_RGBA8)
	var n := int(src.get_width() * 0.80)
	var from := Vector2i(int(src.get_width() * 0.5 - n * 0.5), clampi(int(src.get_height() * 0.42 - n * 0.5), 0, maxi(0, src.get_height() - n)))
	src = src.get_region(Rect2i(from, Vector2i(n, n)))
	src.fix_alpha_edges()
	var mask := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:                            # one line of the circle at a time
		var half := sqrt(maxf(0.0, n * n * 0.25 - pow(y + 0.5 - n * 0.5, 2.0)))
		mask.fill_rect(Rect2i(roundi(n * 0.5 - half), y, roundi(half * 2.0), 1), Color.WHITE)
	var out := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	out.blit_rect_mask(src, mask, Rect2i(0, 0, n, n), Vector2i.ZERO)
	out.resize(144, 144, Image.INTERPOLATE_LANCZOS)      # without smaller copies: those make the little faces blurred
	return ImageTexture.create_from_image(out)

static func _hoop_tex() -> ImageTexture:
	if _hoop == null:
		var img := Image.create_empty(96, 96, false, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var d := Vector2(x - 47.5, y - 47.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(47.5 - d, 0.0, 1.0) * clampf(d - 40.0, 0.0, 1.0)))
		img.generate_mipmaps()
		_hoop = ImageTexture.create_from_image(img)
	return _hoop

## A round picture with a coloured ring.
func round_face(p: Vector2, r: float, pic: Texture2D, back: Color, ring: Color, tint := Color.WHITE, wide := 0.12) -> void:
	dot(p, r, back)
	if pic:
		if not _round.has(pic):
			_round[pic] = _cut_round(pic)
		draw_texture_rect(_round[pic], Rect2(p - Vector2(r, r) + Vector2(0.5, 0.5), Vector2(r, r) * 2.0 - Vector2.ONE), false, tint)
	if ring.a > 0.0:
		var q := r + r * wide * 0.5
		draw_texture_rect(_hoop_tex(), Rect2(p - Vector2(q, q), Vector2(q, q) * 2.0), false, ring)

func bar(r: Rect2, f: float, c: Color, back := Color(0.05, 0.05, 0.08, 0.85)) -> void:
	var w := r.size.x * clampf(f, 0, 1)
	draw_rect(r, back)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y)), c)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y * 0.38)), Color(1, 1, 1, 0.24))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.72), Vector2(w, r.size.y * 0.28)), Color(0, 0, 0, 0.20))

func button(r: Rect2, label: String, cb: Callable, on := false, size_ := 15, enabled := true) -> void:
	var under := r.has_point(mouse()) and enabled
	if spying:
		frames.append(r)
	skin("on" if on else ("hot" if under else "off"), r, Color(1.18, 1.12, 1.05) if on and under else (Color.WHITE if enabled else Color(0.7, 0.7, 0.72)), clampf(r.size.y / 34.0, 0.6, 1.5))
	txt(r.get_center() + Vector2(0, size_ * 0.36 - r.size.y * 0.035), label, size_, PAPER if enabled else DIM, 1, serif if size_ >= 13 else null)
	if enabled:
		buttons.append({"rect": r, "cb": cb})

## The cap of a key, as a small label on a corner.
func _cap(p: Vector2, s: String) -> void:
	var w := maxf(18.0, serif.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 9.0)
	slab(Rect2(p, Vector2(w, 18)), Color(0.93, 0.95, 1.0), Color(0.03, 0.05, 0.12), 1.5, 5.0)
	txt(p + Vector2(w * 0.5, 14), s, 13, Color(0.06, 0.09, 0.20), 1, serif, 0)

func hot(r: Rect2, cb: Callable, right := Callable()) -> void:
	buttons.append({"rect": r, "cb": cb, "right": right})

func click_at(p: Vector2, right := false) -> bool:
	for i in range(buttons.size() - 1, -1, -1):
		var b := buttons[i]
		if b.rect.has_point(p):
			var cb: Callable = b.get("right", Callable()) if right else b.cb
			if cb.is_valid():
				cb.call()
			return true
	for r in panels:
		if r.has_point(p):
			return true
	return false

func over_ui(p: Vector2) -> bool:
	for r in panels:
		if r.has_point(p):
			return true
	return false

func draw_tip() -> void:
	if tip.is_empty():
		return
	var w := 330.0
	var h: float = 44.0 + font.get_multiline_string_size(tip.body, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13).y
	var p: Vector2 = tip.pos
	p.x = clampf(p.x - w * 0.5, 6, size.x - w - 6)
	p.y = p.y - h - 8 if p.y > size.y * 0.4 else p.y + 24
	if spying:
		frames.append(Rect2(p, Vector2(w, h)))
		var me := self
		noted.assign(noted.filter(func(t: Array) -> bool: return t[0] != me or not Rect2(p, Vector2(w, h)).grow(2).encloses(t[1])))
	skin("tip", Rect2(p, Vector2(w, h)))
	txt(p + Vector2(12, 22), tip.title, 16, tip.get("color", BRASS))
	if tip.has("right"):
		txt(p + Vector2(w - 12, 22), tip.right, 13, DIM, 2)
	wrap_text(p + Vector2(12, 42), tip.body, w - 24)

## Pictures from the sheets drawn by tools/make_icons.sh, eight to a row.
func _picture(r: Rect2, sheet: Texture2D, n: int, lit: bool) -> void:
	@warning_ignore("integer_division")
	draw_texture_rect_region(sheet, r, Rect2(n % 8 * 192 + 3, n / 8 * 192 + 3, 186, 186), Color.WHITE if lit else Color(0.60, 0.60, 0.66))

## The brass edge round a picture.
func edge(r: Rect2, c := Color.WHITE) -> void:
	skin("slot", r.grow(r.size.x * 0.055), c)

func ability_icon(r: Rect2, hero: String, slot: int, _c: Color, lit := true) -> void:
	if slot == 5 and Heroes.DB[hero].role == "alleys":
		slot = 6                       # the slipper comes after the espresso
	_picture(r, ABILITIES, Heroes.DB.size() * 4 + slot - 4 if slot > 3 else Heroes.DB.keys().find(hero) * 4 + slot, lit)

const SIGNS := preload("res://art/signs.png")
## stat -> [place on the sheet, colour, how its number is written]
const SIGN := {"ad": [0, Color(1.0, 0.56, 0.34), "%d"], "ap": [1, Color(0.80, 0.62, 1.0), "%d"], "aspd": [2, Color(1.0, 0.86, 0.36), "%d%%"], "crit": [3, Color(1.0, 0.44, 0.38), "%d%%"], "armor": [4, Color(0.95, 0.80, 0.50), "%d"], "mr": [5, Color(0.42, 0.90, 0.94), "%d"],
	"hp": [6, Color(0.46, 0.92, 0.48), "%d"], "mana": [7, Color(0.44, 0.68, 1.0), "%d"], "ms": [8, Color(0.92, 0.92, 0.96), "%d%%"], "haste": [9, Color(0.72, 0.84, 1.0), "%d"], "ls": [10, Color(1.0, 0.48, 0.56), "%d%%"], "apen": [11, Color(1.0, 0.66, 0.40), "%d%%"], "mpen": [11, Color(0.80, 0.62, 1.0), "%d%%"]}
## The rest of the sheet, for the scoreboard: ovens, the two bosses, gold.
const MARK := {"sword": 0, "oven": 12, "song": 13, "mountain": 14, "coin": 15}

func mark(r: Rect2, what: String, tint: Color) -> void:
	var n: int = MARK[what]
	@warning_ignore("integer_division")
	draw_texture_rect_region(SIGNS, r, Rect2(n % 8 * 96, n / 8 * 96, 96, 96), tint)

func sign_(r: Rect2, stat: String, tint := Color.TRANSPARENT) -> void:
	var n: int = SIGN[stat][0]
	@warning_ignore("integer_division")
	draw_texture_rect_region(SIGNS, r, Rect2(n % 8 * 96, n / 8 * 96, 96, 96), SIGN[stat][1] if tint.a == 0.0 else tint)

## What an item gives, as signs and numbers in one line; returns where the line ends.
func stat_line(p: Vector2, id: String, room: float, z := 13) -> float:
	var x := p.x
	var st: Dictionary = Items.DB[id].stats
	for k: String in SIGN:
		if not st.has(k):
			continue
		var v: float = st[k]
		var s: String = SIGN[k][2] % roundi(v / 3.4 * 100.0 if k == "ms" else (v * 100.0 if v < 1.0 else v))
		var w := z + 5.0 + font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
		if x + w > p.x + room:
			break
		sign_(Rect2(x, p.y - z * 0.92, z + 2, z + 2), k)
		txt(Vector2(x + z + 5, p.y), s, z, PAPER, 0, null, 2)
		x += w + 9.0
	return x

## A wooden lottery tile with its number.
func tile(p: Vector2, r: float, n: int) -> void:
	draw_circle(p, r + 1.5, Color(0.16, 0.08, 0.05, 0.9))
	draw_circle(p, r, Color(0.93, 0.74, 0.40))
	draw_circle(p, r * 0.82, Color(0.99, 0.95, 0.84))
	var fs := int(r * 1.15)
	txt(p + Vector2(0, fs * 0.36), str(n), fs, Color(0.72, 0.08, 0.06), 1, serif, 0)

## A whole pizza seen from above.
func pizza(p: Vector2, r: float) -> void:
	draw_circle(p, r + 1.5, Color(0.16, 0.08, 0.05, 0.9))
	draw_circle(p, r, Color(0.90, 0.62, 0.30))
	draw_circle(p, r * 0.80, Color(0.84, 0.17, 0.08))
	for i in 5:
		var q := Vector2.from_angle(i * 1.257 + 0.3)
		draw_circle(p + q * r * 0.45, r * 0.19, Color(0.99, 0.95, 0.84))
		draw_circle(p + q.rotated(0.63) * r * 0.55, r * 0.11, Color(0.16, 0.50, 0.16))

func crest(r: Rect2) -> void:
	pizza(r.get_center(), r.size.x * 0.5 - 1.5)

func item_icon(r: Rect2, id: String, lit := true) -> void:
	_picture(r, ITEMS, Items.DB.keys().find(id), lit)

func topping_icon(r: Rect2, id: String) -> void:
	_picture(r, TOPPINGS, Toppings.DB.keys().find(id), true)

static func ability_text(hero: String, slot: int, u: Unit = null) -> String:
	var a: Dictionary = u.ability(slot) if u else (Heroes.ability(hero, slot) if Heroes.DB.has(hero) else Heroes.about(hero).abilities[slot])
	var s: String = a.desc
	if a.kind == "smite":
		s += "\n%d damage, 40 more with every level." % int(Heroes.slipper(u.level if u else 1))
	var rk := maxi(1, u.rank(slot) if u else 1)
	var bits: Array[String] = []
	for f: String in ["dmg", "dps", "heal", "shield", "ally_heal", "empower"]:
		if a.has(f):
			var label: String = {"dmg": "Damage", "dps": "Damage per second", "heal": "Heal", "shield": "Shield", "ally_heal": "Ally heal", "empower": "Bonus damage"}[f]
			var scale := ""
			if f != "ally_heal":
				if a.get("ad", 0.0) > 0.0: scale += " + %d%% attack" % roundi(a.ad * 100)
				if a.get("ap", 0.0) > 0.0: scale += " + %d%% ability power" % roundi(a.ap * 100)
				if a.get("hp", 0.0) > 0.0 and f in ["dmg", "dps"]: scale += " + %s%% of your health" % str(snappedf(a.hp * 100, 0.1)).trim_suffix(".0")
			var base := Heroes.val(a[f], rk)
			var now := base
			if u and scale != "":
				now += u.ad * a.get("ad", 0.0) + u.ap * a.get("ap", 0.0) + (u.max_hp * a.get("hp", 0.0) if f in ["dmg", "dps"] else 0.0)
				if f == "empower":
					now = base + u.ad * a.get("empower_ad", 0.0)
					scale = " + %d%% attack" % roundi(a.get("empower_ad", 0.0) * 100)
			bits.append("%s: %d%s" % [label, roundi(now), "  (%d%s)" % [roundi(base), scale] if roundi(now) != roundi(base) else scale])
	if a.has("slow"): bits.append("Slow: %d%% for %.1fs" % [roundi(a.slow[0] * 100), a.slow[1]])
	if a.has("stun"): bits.append("Stun: %.1fs" % a.stun)
	if a.has("root"): bits.append("Root: %.1fs" % a.root)
	if a.has("haste"): bits.append("Speed: +%d%% for %.1fs" % [roundi(a.haste[0] * 100), a.haste[1]])
	if a.has("carry"): bits.append("Out of reach for up to %s s" % String.num(a.carry, 1))
	if a.has("ally_haste"): bits.append("Allies on it: +%d%% speed" % roundi(a.ally_haste * 100))
	if a.has("aspd"): bits.append("Attack speed: +%d%%" % roundi(Heroes.val(a.aspd, rk) * 100))
	if not bits.is_empty():
		s += "\n" + "\n".join(bits)
	if u and slot < 4 and not u.toppings[slot].is_empty():
		s += "\n"
		for id: String in u.toppings[slot]:
			s += "\n%s: %s" % [Toppings.DB[id].name, Toppings.DB[id].desc]
	return s
