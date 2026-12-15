class_name UIKit
extends RefCounted
## Modernes Mobile-Theme: abgerundete 3D-Buttons mit Lippe, weiche Schatten, Karten.
## Pixel-Art bleibt für Figuren/Welt; die Bedienelemente sind glatt und „saftig“.

## Palette: Sweetie 16 (GrafxKid) – stimmig mit den Pixel-Sprites.
const BG := Color("1a1c2c")
const PANEL := Color("262b44")
const INK := Color("1a1c2c")
const BONE := Color("f4f4f4")
const GREY := Color("94b0c2")
const DIM := Color("566c86")
const RED := Color("b13e53")
const GOLD := Color("ffcd75")
const GREEN := Color("38b764")
const LIME := Color("a7f070")
const BLUE := Color("41a6f6")
const ORANGE := Color("ef7d57")
const PURPLE := Color("5d275d")
const NAVY := Color("29366f")

const FRAME := Color("8b7355")      # Bronze-/Holzrahmen neutraler Buttons
const FACE := Color("3d372f")       # dunkle Fläche neutraler Buttons

static var _font: Font = null
static var _font_black: Font = null
static var _pixel: Font = null

## UI-Schrift: Nunito ExtraBold (OFL) – klar, rund, modern.
static func font() -> Font:
	if _font == null:
		_font = _nunito(800)
	return _font

## Für große Titel.
static func font_black() -> Font:
	if _font_black == null:
		_font_black = _nunito(950)
	return _font_black

## Pixel-Schrift für Treffer-Zahlen & Spielwelt.
static func pixel_font() -> Font:
	if _pixel == null:
		_pixel = load("res://assets/fonts/PixelifySans.ttf")
	return _pixel

static func _nunito(weight: int) -> Font:
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Nunito.ttf")
	var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	fv.variation_opentype = {tag: weight}
	return fv



## Karte/Panel: abgerundet, weicher Schatten, feiner Rand.
## Sichtbare Größe (logisch) und Ausrichtung.
static func view_size() -> Vector2:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_visible_rect().size if tree else Vector2(1280, 720)

## Sichere Ränder (Kamera-Loch, Statusleiste, Gestenleiste) in Viewport-Einheiten:
## Vector4(links, oben, rechts, unten). Auf dem Desktop alles 0.
static var fake_insets := Vector4(-1, -1, -1, -1)   # nur für Screenshots/Tests

static func safe_insets() -> Vector4:
	if fake_insets.x >= 0.0:
		return fake_insets
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var scr := DisplayServer.screen_get_size()
	if scr.x <= 0 or scr.y <= 0 or safe.size.x <= 0:
		return Vector4.ZERO
	var k := view_size() / Vector2(scr)
	return Vector4(safe.position.x * k.x, safe.position.y * k.y,
		(scr.x - safe.end.x) * k.x, (scr.y - safe.end.y) * k.y)

static func portrait() -> bool:
	var s := view_size()
	return s.y > s.x

## Haupt-Aufteilung eines Bildschirms: nebeneinander (quer) oder untereinander (hoch).
static func split(sep := 14) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if portrait() else HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b

static func box(bg: Color, border: Color, bw := 3, shadow := 6, pad := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(mini(bw, 2))
	sb.set_corner_radius_all(14)
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8 if shadow > 0 else 0
	sb.shadow_offset = Vector2(0, 4)
	sb.set_content_margin_all(pad)
	return sb

## 3D-Button: Fläche + Rahmen, unten dickere Lippe. pressed → Lippe flach, Text sinkt ein.
static func btn_box(face: Color, pressed := false, pad := 12, frame := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.border_color = frame if frame.a > 0.0 else face.darkened(0.45)
	sb.set_border_width_all(3)
	sb.border_width_bottom = 4 if pressed else 9
	sb.set_corner_radius_all(10)
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.30 if not pressed else 0.15)
	sb.shadow_size = 6 if not pressed else 2
	sb.shadow_offset = Vector2(0, 4 if not pressed else 1)
	sb.set_content_margin_all(pad)
	sb.content_margin_top = pad + (5 if pressed else 0)
	sb.content_margin_bottom = pad - (5 if pressed else 0)
	return sb

## Button-Farben setzen (normal/hover/pressed/disabled) – Text dunkel auf hellen Flächen.
static func paint_button(b: Button, face: Color) -> void:
	b.add_theme_stylebox_override("normal", btn_box(face))
	b.add_theme_stylebox_override("hover", btn_box(face.lightened(0.10)))
	b.add_theme_stylebox_override("pressed", btn_box(face.darkened(0.08), true))
	b.add_theme_stylebox_override("disabled", btn_box(face.darkened(0.6)))
	if face.get_luminance() > 0.62:
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, INK)
		b.add_theme_constant_override("outline_size", 0)

static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 26
	# Label
	t.set_color("font_color", "Label", BONE)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 4)
	# Button – gerahmt, 3D mit Lippe
	t.set_stylebox("normal", "Button", btn_box(FACE, false, 12, FRAME))
	t.set_stylebox("hover", "Button", btn_box(FACE.lightened(0.08), false, 12, FRAME.lightened(0.1)))
	t.set_stylebox("pressed", "Button", btn_box(FACE.darkened(0.1), true, 12, FRAME))
	t.set_stylebox("disabled", "Button", btn_box(Color("24221f"), false, 12, Color("4a4034")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_color("font_outline_color", "Button", Color(0.06, 0.06, 0.12, 0.9))
	t.set_constant("outline_size", "Button", 6)
	t.set_font_size("font_size", "Button", 26)
	# Panel / Karte
	t.set_stylebox("panel", "PanelContainer", box(Color(0.06, 0.07, 0.11, 0.82), Color(1, 1, 1, 0.10), 1, 6, 14))
	# ProgressBar – abgerundet
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.04, 0.04, 0.08, 0.8)
	pb_bg.set_corner_radius_all(6)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = RED
	pb_fill.set_corner_radius_all(6)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	t.set_color("font_color", "ProgressBar", BONE)
	t.set_font_size("font_size", "ProgressBar", 16)
	# Slider – Pille + runder Griff
	var sl := StyleBoxFlat.new()
	sl.bg_color = Color(0.04, 0.04, 0.08, 0.8)
	sl.set_corner_radius_all(8)
	sl.content_margin_top = 6
	sl.content_margin_bottom = 6
	var gr := StyleBoxFlat.new()
	gr.bg_color = GOLD
	gr.set_corner_radius_all(8)
	gr.content_margin_top = 6
	gr.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", sl)
	t.set_stylebox("grabber_area", "HSlider", gr)
	t.set_stylebox("grabber_area_highlight", "HSlider", gr)
	var knob := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	knob.fill(Color(0, 0, 0, 0))
	for y in 28:
		for x in 28:
			var d := Vector2(x - 13.5, y - 13.5).length()
			if d < 13.5:
				knob.set_pixel(x, y, BONE if d < 11.0 else GOLD.darkened(0.3))
	var kt := ImageTexture.create_from_image(knob)
	t.set_icon("grabber", "HSlider", kt)
	t.set_icon("grabber_highlight", "HSlider", kt)
	# Scroll
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	return t

## Lesbarkeit auf dem Handy: keine Schrift unter MIN_FONT, keine Touch-Fläche unter MIN_BUTTON_H.
const MIN_FONT := 16
const MIN_BUTTON_H := 54

static func label(text: String, size := 26, color := BONE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # Texte kommen schon übersetzt
	l.text = text
	l.horizontal_alignment = align
	# Kurze Texte nie umbrechen (sonst werden sie in HBoxen senkrecht gestapelt)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 28 else TextServer.AUTOWRAP_OFF
	l.add_theme_font_size_override("font_size", maxi(size, MIN_FONT))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func title(text: String, color := RED, size := 56) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", font_black())
	l.add_theme_constant_override("outline_size", 8)
	return l

static func button(text: String, cb: Callable, size := 26, min_h := 72) -> Button:
	var b := Button.new()
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.text = text
	b.custom_minimum_size = Vector2(0, maxi(min_h, MIN_BUTTON_H))
	b.add_theme_font_size_override("font_size", maxi(size, MIN_FONT + 1))
	# Nur lange Beschriftungen umbrechen – kurze würden in HBoxen senkrecht gestapelt
	var longest := 0
	for line in text.split("\n"):
		longest = maxi(longest, line.length())
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if longest > 34 else TextServer.AUTOWRAP_OFF
	if cb.is_valid():
		b.pressed.connect(cb)
	juice(b)
	return b

## Drück-Feedback: kurz einfedern, beim Loslassen leicht überschwingen.
static func juice(b: Control) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.button_down.connect(func():
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.05))
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.07)
		tw.tween_property(b, "scale", Vector2.ONE, 0.08))

## Tab-Leiste (Segment-Umschalter). items: [[id, Text, Badge-Zahl], …]. on_pick(id) beim Wechsel.
## Blättern statt Scrollen: zeigt `per` Einträge je Seite in einem Raster, darunter ◀ Seite x/y ▶.
## make(item) baut die Karte eines Eintrags. Die Seite wechselt an Ort und Stelle.
static var _pages := {}

static func paged(key: String, items: Array, make: Callable, per: int, columns := 1, sep := 10) -> Control:
	var start_page := int(_pages.get(key, 0))
	var v := vbox(8)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", sep)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(grid)
	var pages := maxi(1, ceili(float(items.size()) / float(maxi(1, per))))
	var nav := hbox(10)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	var prev := button("◀", Callable(), 20, 50)
	prev.custom_minimum_size.x = 96
	var lbl := label("", 17, BONE)
	lbl.custom_minimum_size.x = 130
	var nxt := button("▶", Callable(), 20, 50)
	nxt.custom_minimum_size.x = 96
	nav.add_child(prev)
	nav.add_child(lbl)
	nav.add_child(nxt)
	if pages > 1:
		v.add_child(nav)
	var state := {"p": clampi(start_page, 0, pages - 1)}
	var show := func(pg: int) -> void:
		state["p"] = clampi(pg, 0, pages - 1)
		for c in grid.get_children():
			c.queue_free()
		for i in range(state["p"] * per, mini(items.size(), (state["p"] + 1) * per)):
			grid.add_child(make.call(items[i]))
		lbl.text = TranslationServer.translate("MS_PAGE") % [state["p"] + 1, pages]
		prev.disabled = state["p"] <= 0
		nxt.disabled = state["p"] >= pages - 1
		_pages[key] = state["p"]
	prev.pressed.connect(func(): show.call(state["p"] - 1))
	nxt.pressed.connect(func(): show.call(state["p"] + 1))
	show.call(state["p"])
	return v

static func tab_bar(items: Array, active: String, on_pick: Callable, accent := GOLD) -> Control:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.08), 2, 0, 6))
	var h := hbox(6)
	bar.add_child(h)
	var btns := {}
	var restyle := func(cur: String) -> void:
		for id in btns.keys():
			var b: Button = btns[id]
			var on: bool = id == cur
			var face := accent if on else Color(0, 0, 0, 0)
			b.add_theme_stylebox_override("normal", box(face, face, 0, 0, 10))
			b.add_theme_stylebox_override("hover", box(face.lightened(0.08) if on else Color(1, 1, 1, 0.05), face, 0, 0, 10))
			b.add_theme_stylebox_override("pressed", box(face.darkened(0.1) if on else Color(1, 1, 1, 0.08), face, 0, 0, 10))
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			var fc := Color("1a1c2c") if on else BONE
			b.add_theme_color_override("font_color", fc)
			b.add_theme_color_override("font_hover_color", fc)
			b.add_theme_color_override("font_pressed_color", fc)
	for it in items:
		var id := String(it[0])
		var t := String(it[1])
		var badge := int(it[2]) if it.size() > 2 else 0
		var b := Button.new()
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.text = t + ("  •%d" % badge if badge > 0 else "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_size_override("font_size", 19)
		b.clip_text = true
		b.pressed.connect(func():
			restyle.call(id)
			on_pick.call(id))
		juice(b)
		btns[id] = b
		h.add_child(b)
	restyle.call(active)
	return bar

## Inhalt eines Tabs weich einblenden.
static func fade_in(c: Control) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.15)

static func accent_button(text: String, cb: Callable, accent: Color, size := 28, min_h := 84) -> Button:
	var b := button(text, cb, size, min_h)
	paint_button(b, accent)
	return b

static func panel(border := BONE, bg := PANEL, pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(Color(0.06, 0.07, 0.11, 0.82) if bg == PANEL else bg, Color(border.r, border.g, border.b, 0.55), 2, 6, pad)
	p.add_theme_stylebox_override("panel", sb)
	return p

static func spacer(h := 16) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func vbox(sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func bar(value: float, max_value: float, fill: Color, h := 18) -> ProgressBar:
	var p := ProgressBar.new()
	p.max_value = maxf(1.0, max_value)
	p.value = value
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, h)
	var f := StyleBoxFlat.new()
	f.bg_color = fill
	f.set_corner_radius_all(6)
	p.add_theme_stylebox_override("fill", f)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
