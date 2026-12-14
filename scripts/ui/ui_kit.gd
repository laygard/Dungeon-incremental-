class_name UIKit
extends RefCounted
## Comic-Noir-Theme und kleine UI-Bausteine (alles im Code, keine Bilddateien nötig).

const BG := Color(0.05, 0.05, 0.06)
const PANEL := Color(0.09, 0.09, 0.10)
const INK := Color(0.0, 0.0, 0.0)
const BONE := Color(0.91, 0.89, 0.82)
const GREY := Color(0.50, 0.50, 0.52)
const DIM := Color(0.30, 0.30, 0.32)
const RED := Color(0.75, 0.14, 0.17)
const GOLD := Color(0.90, 0.70, 0.22)
const GREEN := Color(0.45, 0.70, 0.28)
const BLUE := Color(0.35, 0.60, 0.90)


static func box(bg: Color, border: Color, bw := 3, shadow := 6, pad := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.9)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(shadow, shadow)
	if shadow > 0:
		sb.shadow_size = 1
	sb.set_content_margin_all(pad)
	return sb

static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 26
	# Label
	t.set_color("font_color", "Label", BONE)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 6)
	# Button – Comic-Panel
	t.set_stylebox("normal", "Button", box(PANEL, BONE, 3, 6, 14))
	t.set_stylebox("hover", "Button", box(Color(0.14, 0.14, 0.15), BONE, 3, 6, 14))
	t.set_stylebox("pressed", "Button", box(Color(0.2, 0.06, 0.07), RED, 3, 2, 14))
	t.set_stylebox("disabled", "Button", box(Color(0.07, 0.07, 0.08), DIM, 3, 0, 14))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_color("font_outline_color", "Button", INK)
	t.set_constant("outline_size", "Button", 4)
	t.set_font_size("font_size", "Button", 26)
	# Panel
	t.set_stylebox("panel", "PanelContainer", box(PANEL, BONE, 3, 6, 12))
	# ProgressBar
	var pb_bg := box(INK, BONE, 2, 0, 0)
	var pb_fill := box(RED, INK, 0, 0, 0)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	t.set_color("font_color", "ProgressBar", BONE)
	t.set_font_size("font_size", "ProgressBar", 16)
	# Slider
	t.set_stylebox("slider", "HSlider", box(INK, BONE, 2, 0, 4))
	t.set_stylebox("grabber_area", "HSlider", box(GOLD, INK, 0, 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, INK, 0, 0, 4))
	# Scroll
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	return t

static func label(text: String, size := 26, color := BONE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func title(text: String, color := RED, size := 56) -> Label:
	var l := label(text, size, color)
	l.add_theme_constant_override("outline_size", 12)
	return l

static func button(text: String, cb: Callable, size := 26, min_h := 72) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.add_theme_font_size_override("font_size", size)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(cb)
	return b

static func accent_button(text: String, cb: Callable, accent: Color, size := 28, min_h := 84) -> Button:
	var b := button(text, cb, size, min_h)
	b.add_theme_stylebox_override("normal", box(Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35), accent, 4, 7, 14))
	b.add_theme_stylebox_override("hover", box(Color(accent.r * 0.5, accent.g * 0.5, accent.b * 0.5), accent, 4, 7, 14))
	return b

static func panel(border := BONE, bg := PANEL, pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, border, 3, 6, pad))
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
	p.add_theme_stylebox_override("fill", box(fill, INK, 0, 0, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
