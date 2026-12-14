class_name CryptGate
extends Button
## Großer Einstiegs-Button der Stadt: ein gezeichneter Grufteingang (Pixel-Art) –
## Steinwand, Torbogen, Treppe in die rote Tiefe, flackernde Fackeln, darunter ein
## Schild mit „IN DIE GRUFT“. Pulsierendes Leuchten zeigt: hier geht's rein.

const PX := 6.0
var caption := ""
var sub := ""
var _t := 0.0

static func make(cap: String, subline: String, cb: Callable) -> CryptGate:
	var g := CryptGate.new()
	g.caption = cap
	g.sub = subline
	g.custom_minimum_size = Vector2(380, 230)
	g.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		g.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	g.pressed.connect(cb)
	UIKit.juice(g)
	return g

func _process(d: float) -> void:
	_t += d
	queue_redraw()

func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(Vector2(x, y) * PX, Vector2(w, h) * PX), c)

func _draw() -> void:
	var W := floorf(size.x / PX)
	var H := floorf(size.y / PX)
	var stone := Color("333c57")
	var stone_hi := Color("566c86")
	var mortar := Color("1f1c2e")
	# Steinwand
	_px(0, 0, W, H, mortar)
	for row in int(H / 3.0) + 1:
		var off := 0 if row % 2 == 0 else 3
		for col in range(-1, int(W / 6.0) + 2):
			var x := col * 6 + off
			_px(x, row * 3, 5, 2, stone if (row + col) % 3 != 0 else Color("2b3150"))
			_px(x, row * 3, 5, 1, Color(stone_hi, 0.35))
	# Torbogen (Rahmen + Öffnung)
	var cx := floorf(W / 2.0)
	var aw := 22.0                 # Breite der Öffnung
	var top := 6.0
	var bottom := H - 9.0
	var r := aw / 2.0
	for y in range(int(top) - 2, int(bottom)):
		var dy := float(y) - (top + r)
		var half := r + 2.0
		if dy < 0.0:
			half = floorf(sqrt(maxf(0.0, (r + 2.0) * (r + 2.0) - dy * dy)))
		_px(cx - half, y, half * 2.0, 1, Color("94b0c2"))
	for y in range(int(top), int(bottom)):
		var dy2 := float(y) - (top + r)
		var half2 := r
		if dy2 < 0.0:
			half2 = floorf(sqrt(maxf(0.0, r * r - dy2 * dy2)))
		# Tiefe: oben schwarz, unten rotglühend
		var k := clampf((float(y) - top) / (bottom - top), 0.0, 1.0)
		var glow := 0.55 + 0.15 * sin(_t * 2.2)
		_px(cx - half2, y, half2 * 2.0, 1, Color("0d0e17").lerp(Color("b13e53"), k * k * glow))
	# Treppe nach unten (perspektivisch schmaler werdend)
	for s in 5:
		var sy := bottom - 1.0 - s * 2.0
		var sw := aw - 4.0 - s * 3.0
		_px(cx - sw / 2.0, sy, sw, 1, Color("566c86").lerp(Color("1a1c2c"), s / 5.0))
	# Fackeln
	for side in [-1.0, 1.0]:
		var tx: float = cx + side * (r + 8.0)
		_px(tx - 1, top + 9, 2, 6, Color("8a5a3c"))
		var fl := 1.0 + 0.35 * sin(_t * 11.0 + side * 2.0)
		_px(tx - 2, top + 9 - 3.0 * fl, 4, 3.0 * fl, Color("ef7d57"))
		_px(tx - 1, top + 9 - 2.0 * fl, 2, 2.0 * fl, Color("ffcd75"))
		draw_circle(Vector2(tx, top + 7) * PX, 46.0, Color(1.0, 0.6, 0.3, 0.07 + 0.03 * fl))
	# Pulsierender Rahmen (Einladung zum Antippen)
	var pulse := 0.5 + 0.5 * sin(_t * 3.5)
	var col := UIKit.RED if not button_pressed else UIKit.GOLD
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(col, 0.55 + 0.45 * pulse), false, 4.0)
	# Schild mit Beschriftung
	var font := UIKit.font_black()
	var fs := 34 if sub == "" else 28
	var bh := 58.0 if sub == "" else 76.0
	var band := Rect2(Vector2(14, size.y - bh - 12), Vector2(size.x - 28, bh))
	draw_rect(band, Color(0.05, 0.03, 0.06, 0.9))
	draw_rect(band, Color(UIKit.RED, 0.9), false, 3.0)
	var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ty := band.position.y + (40.0 if sub == "" else 34.0)
	var tp := Vector2((size.x - tw) / 2.0, ty)
	draw_string_outline(font, tp, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color("1a1c2c"))
	draw_string(font, tp, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UIKit.BONE)
	if sub != "":
		var f2 := UIKit.font()
		var sw2 := f2.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(f2, Vector2((size.x - sw2) / 2.0, band.position.y + 62.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UIKit.GOLD)
