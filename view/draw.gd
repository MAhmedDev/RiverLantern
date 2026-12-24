class_name Ui extends Control
## Small immediate-mode drawing kit shared by the menu and the in-match HUD.
const INK := Color(0.07, 0.07, 0.11, 0.92)
const PAPER := Color(0.93, 0.88, 0.77)
const BRASS := Color(0.80, 0.60, 0.30)
const DIM := Color(0.62, 0.60, 0.58)
var font: Font
var serif: SystemFont
var buttons: Array[Dictionary] = []
var panels: Array[Rect2] = []
var tip: Dictionary = {}

func _init() -> void:
	font = ThemeDB.fallback_font
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Noto Serif", "DejaVu Serif", "Liberation Serif", "serif"])
	serif.font_weight = 700
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func begin() -> void:
	buttons.clear()
	panels.clear()
	tip = {}

func mouse() -> Vector2:
	return get_viewport().get_mouse_position()

func txt(p: Vector2, s: String, size_ := 14, c := PAPER, align := 0, f: Font = null, outline := 3) -> void:
	var fo := f if f else font
	var w := fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	p.x -= w * 0.5 * align
	if outline > 0:
		draw_string_outline(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, outline, Color(0, 0, 0, c.a * 0.85))
	draw_string(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)

func wrap_text(p: Vector2, s: String, width: float, size_ := 13, c := PAPER) -> float:
	draw_multiline_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, width, size_, -1, c)
	return font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, width, size_).y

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
	draw_rect(r, c)
	draw_rect(r, Color(border.r, border.g, border.b, 0.75), false, 1.5)
	for k: Vector2 in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]:
		draw_line(k - Vector2(2.5, 2.5), k + Vector2(2.5, 2.5), border, 7.07)      # a small diamond
	if block:
		panels.append(r)

func bar(r: Rect2, f: float, c: Color, back := Color(0.05, 0.05, 0.08, 0.85)) -> void:
	draw_rect(r, back)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0, 1), r.size.y)), c)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0, 1), r.size.y * 0.4)), Color(1, 1, 1, 0.14))

func button(r: Rect2, label: String, cb: Callable, on := false, size_ := 15, enabled := true) -> void:
	var hot := r.has_point(mouse()) and enabled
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
func ability_icon(r: Rect2, a: Dictionary, c: Color, lit := true) -> void:
	var base := c.darkened(0.55) if lit else Color(0.16, 0.16, 0.18)
	draw_rect(r, base)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), Color(1, 1, 1, 0.05))
	var k := c.lightened(0.45) if lit else Color(0.4, 0.4, 0.42)
	var m := r.get_center()
	var s := r.size.x * 0.34
	match a.kind:
		"line":
			var n: int = 3 if a.get("count", 1) > 1 else 1
			for i in n:
				var d := Vector2(1, -1).normalized().rotated((i - (n - 1) * 0.5) * 0.45)
				draw_line(m - d * s, m + d * s, k, 3.5)
				draw_colored_polygon(PackedVector2Array([m + d * s * 1.25, m + d * s * 0.6 + d.orthogonal() * s * 0.38, m + d * s * 0.6 - d.orthogonal() * s * 0.38]), k)
		"blast":
			draw_arc(m, s, 0, TAU, 28, k, 2.5)
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8)
				draw_line(m + d * s * 0.25, m + d * s * (0.8 if i % 2 else 0.55), k, 2.5)
		"nova":
			for q: float in [0.35, 0.68, 1.0]:
				draw_arc(m, s * q, 0, TAU, 28, k, 2.5)
		"cone":
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s, s * 0.8), m + Vector2(s * 0.3, -s), m + Vector2(s, -s * 0.2)]), k)
		"dash", "blink":
			for i in 3:
				var q := m + Vector2((i - 1) * s * 0.6, 0)
				draw_polyline(PackedVector2Array([q + Vector2(-s * 0.3, -s * 0.7), q + Vector2(s * 0.3, 0), q + Vector2(-s * 0.3, s * 0.7)]), Color(k.r, k.g, k.b, 0.4 + i * 0.3), 3.5)
		"buff":
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -s), m + Vector2(s * 0.85, -s * 0.1), m + Vector2(s * 0.35, -s * 0.1), m + Vector2(s * 0.35, s), m + Vector2(-s * 0.35, s), m + Vector2(-s * 0.35, -s * 0.1), m + Vector2(-s * 0.85, -s * 0.1)]), k)
		"ally", "mend":
			if a.has("shield"):
				draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.8, -s * 0.8), m + Vector2(s * 0.8, -s * 0.8), m + Vector2(s * 0.7, s * 0.2), m + Vector2(0, s), m + Vector2(-s * 0.7, s * 0.2)]), k)
			else:
				draw_rect(Rect2(m - Vector2(s * 0.25, s * 0.85), Vector2(s * 0.5, s * 1.7)), k)
				draw_rect(Rect2(m - Vector2(s * 0.85, s * 0.25), Vector2(s * 1.7, s * 0.5)), k)
		"zone":
			for i in 5:
				var d := Vector2.from_angle(-PI / 2 + i * TAU / 5)
				draw_circle(m + d * s * 0.7, s * 0.28, k)
			draw_circle(m, s * 0.32, k)

func item_icon(r: Rect2, id: String, lit := true) -> void:
	var st: Dictionary = Items.DB[id].stats
	var top := ""
	for k: String in ["ap", "ad", "mr", "armor", "hp", "aspd", "mana", "ms"]:
		if st.has(k) and (top == "" or (k == "ms" and id.begins_with("boots"))):
			top = k
	if id.begins_with("boots"):
		top = "ms"
	var c: Color = {"ap": Color(0.62, 0.42, 0.95), "ad": Color(0.92, 0.45, 0.28), "mr": Color(0.36, 0.72, 0.80), "armor": Color(0.82, 0.70, 0.36), "hp": Color(0.40, 0.76, 0.38), "aspd": Color(0.95, 0.82, 0.40), "mana": Color(0.35, 0.55, 0.98), "ms": Color(0.72, 0.55, 0.40)}[top]
	if not lit:
		c = c.lerp(Color(0.3, 0.3, 0.32), 0.75)
	draw_rect(r, c.darkened(0.62))
	var m := r.get_center()
	var s := r.size.x * 0.32
	var k := c.lightened(0.25)
	match top:
		"ad":
			draw_line(m + Vector2(-s, s), m + Vector2(s, -s), k, 4.5)
			draw_line(m + Vector2(-s * 0.9, 0), m + Vector2(0, s * 0.9), k, 3.0)
		"ap":
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -s * 1.1), m + Vector2(s * 0.75, 0), m + Vector2(0, s * 1.1), m + Vector2(-s * 0.75, 0)]), k)
		"armor", "mr":
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.8, -s * 0.8), m + Vector2(s * 0.8, -s * 0.8), m + Vector2(s * 0.7, s * 0.2), m + Vector2(0, s), m + Vector2(-s * 0.7, s * 0.2)]), k)
		"hp":
			draw_circle(m + Vector2(-s * 0.4, -s * 0.25), s * 0.5, k)
			draw_circle(m + Vector2(s * 0.4, -s * 0.25), s * 0.5, k)
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.85, 0), m + Vector2(s * 0.85, 0), m + Vector2(0, s)]), k)
		"aspd":
			draw_polyline(PackedVector2Array([m + Vector2(s * 0.3, -s), m + Vector2(-s * 0.4, s * 0.1), m + Vector2(s * 0.35, 0), m + Vector2(-s * 0.3, s)]), k, 3.5)
		"mana":
			draw_circle(m, s * 0.8, k)
			draw_circle(m + Vector2(-s * 0.25, -s * 0.25), s * 0.22, Color.WHITE)
		"ms":
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.5, -s), m + Vector2(s * 0.1, -s), m + Vector2(s * 0.1, s * 0.2), m + Vector2(s, s * 0.45), m + Vector2(s, s), m + Vector2(-s * 0.5, s)]), k)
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
			bits.append("%s: %d%s" % [label, roundi(Heroes.val(a[f], rk)), scale])
	if a.has("slow"): bits.append("Slow: %d%% for %.1fs" % [roundi(a.slow[0] * 100), a.slow[1]])
	if a.has("stun"): bits.append("Stun: %.1fs" % a.stun)
	if a.has("root"): bits.append("Root: %.1fs" % a.root)
	if a.has("haste"): bits.append("Speed: +%d%% for %.1fs" % [roundi(a.haste[0] * 100), a.haste[1]])
	if a.has("aspd"): bits.append("Attack speed: +%d%%" % roundi(Heroes.val(a.aspd, rk) * 100))
	if not bits.is_empty():
		s += "\n" + "\n".join(bits)
	return s
