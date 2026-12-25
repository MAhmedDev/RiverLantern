class_name Ui extends Control
## Small immediate-mode drawing kit shared by the menu and the in-match HUD.
const INK := Color(0.07, 0.07, 0.11, 0.92)
const PAPER := Color(0.93, 0.88, 0.77)
const BRASS := Color(0.80, 0.60, 0.30)
const DIM := Color(0.62, 0.60, 0.58)
const ABILITIES := preload("res://art/abilities.png")
const ITEMS := preload("res://art/items.png")
const ITEM_TINT := {"ap": Color(0.25, 0.17, 0.40), "ad": Color(0.40, 0.19, 0.12), "mr": Color(0.13, 0.30, 0.36), "armor": Color(0.36, 0.29, 0.13), "hp": Color(0.17, 0.33, 0.16)}
var font: Font
var serif: SystemFont
var buttons: Array[Dictionary] = []
var panels: Array[Rect2] = []
var tip: Dictionary = {}
static var spying := false           # tools/look_text.gd notes where every text lands
static var finger := Vector2.INF     # and this stands in for the mouse there
var frames: Array[Rect2] = []
static var noted: Array[Array] = []   # [who draws, rectangle, text, panel it starts in]

func _init() -> void:
	font = ThemeDB.fallback_font
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Noto Serif", "DejaVu Serif", "Liberation Serif", "serif"])
	serif.font_weight = 700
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
	return get_viewport().get_mouse_position() if finger == Vector2.INF else finger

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
		if q.has_point(r.position + Vector2(1, r.size.y * 0.5)):
			inside = q
	noted.append([self, r, s, inside])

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

func panel(r: Rect2, c := INK, border := BRASS, block := true) -> void:
	if spying:
		frames.append(r)
	if spying and c.a > 0.6:                 # hides what was written there before
		var me := self
		noted.assign(noted.filter(func(t: Array) -> bool: return t[0] != me or not r.grow(2).encloses(t[1])))
	draw_rect(r, c)
	draw_rect(r, Color(border.r, border.g, border.b, 0.75), false, 1.5)
	for k: Vector2 in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]:
		draw_line(k - Vector2(2.5, 2.5), k + Vector2(2.5, 2.5), border, 7.07)      # a small diamond
	if block:
		panels.append(r)

## A small box inside a panel.
func card(r: Rect2) -> void:
	if spying:
		frames.append(r)
	draw_rect(r, Color(0.16, 0.12, 0.10))
	draw_rect(r, Color(BRASS, 0.6), false, 1.2)

func bar(r: Rect2, f: float, c: Color, back := Color(0.05, 0.05, 0.08, 0.85)) -> void:
	draw_rect(r, back)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0, 1), r.size.y)), c)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0, 1), r.size.y * 0.4)), Color(1, 1, 1, 0.14))

func button(r: Rect2, label: String, cb: Callable, on := false, size_ := 15, enabled := true) -> void:
	var hot := r.has_point(mouse()) and enabled
	if spying:
		frames.append(r)
	draw_rect(r, Color(0.45, 0.32, 0.14, 0.95) if on else (Color(0.26, 0.21, 0.17, 0.95) if hot else Color(0.13, 0.12, 0.15, 0.95)))
	draw_rect(r, BRASS if hot or on else Color(0.4, 0.34, 0.26), false, 1.5)
	txt(r.get_center() + Vector2(0, size_ * 0.36), label, size_, PAPER if enabled else DIM, 1)
	if enabled:
		buttons.append({"rect": r, "cb": cb})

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
	panel(Rect2(p, Vector2(w, h)), Color(0.06, 0.06, 0.1, 0.97), BRASS, false)
	txt(p + Vector2(12, 22), tip.title, 16, tip.get("color", BRASS))
	if tip.has("right"):
		txt(p + Vector2(w - 12, 22), tip.right, 13, DIM, 2)
	wrap_text(p + Vector2(12, 42), tip.body, w - 24)

## Ability and item icons: a tinted tile with a symbol for what the thing does.
## Pictures from the two sheets painted by tools/make_icons.py, eight to a row.
func _picture(r: Rect2, sheet: Texture2D, n: int, back: Color, lit: bool) -> void:
	draw_rect(r, back if lit else Color(0.15, 0.15, 0.17))
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), Color(1, 1, 1, 0.06))
	@warning_ignore("integer_division")
	var cell := Rect2(n % 8 * 96, n / 8 * 96, 96, 96)
	draw_texture_rect_region(sheet, r.grow(-r.size.x * 0.05), cell, Color.WHITE if lit else Color(0.62, 0.62, 0.66, 0.9))

func ability_icon(r: Rect2, hero: String, slot: int, c: Color, lit := true) -> void:
	var n: int = Heroes.DB.size() * 4 + slot - 4 if slot > 3 else Heroes.DB.keys().find(hero) * 4 + slot
	_picture(r, ABILITIES, n, c.darkened(0.62), lit)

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

func item_icon(r: Rect2, id: String, lit := true) -> void:
	var st: Dictionary = Items.DB[id].stats
	var c := Color(0.30, 0.22, 0.18)                       # tinted by what the item is mostly for
	for k: String in ITEM_TINT:
		if st.has(k):
			c = ITEM_TINT[k]
			break
	_picture(r, ITEMS, Items.DB.keys().find(id), c, lit)
	if not Items.DB[id].has("from") and not id.begins_with("boots"):
		draw_circle(r.end - Vector2(6, 6), 2.5, Color(1, 1, 1, 0.5))
	draw_rect(r, Color(0, 0, 0, 0.6), false, 1.0)

static func ability_text(hero: String, slot: int, u: Unit = null) -> String:
	var a := Heroes.ability(hero, slot)
	var s: String = a.desc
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
	if a.has("aspd"): bits.append("Attack speed: +%d%%" % roundi(Heroes.val(a.aspd, rk) * 100))
	if not bits.is_empty():
		s += "\n" + "\n".join(bits)
	return s
