class_name Stage
extends Control
## Pixel-Kampfraum (Seitenansicht mit Tiefe): Rückwand mit leuchtendem Torbogen,
## schräge Seitenwände, perspektivischer Steinboden, flackernde Fackeln.
## Der statische Raum wird einmal pro Größe als Low-Res-Bild erzeugt (1 Pixel = PX Bildschirmpixel).

const PX := 4.0
var accent := Color("b13e53")
var _t := 0.0
var _room: ImageTexture
var _room_size := Vector2.ZERO
var floor_frac := 0.40

func _init(acc := Color("b13e53")) -> void:
	accent = acc
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _ready() -> void:
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	_t += delta
	if int(_t * 6.0) != int((_t - delta) * 6.0):
		queue_redraw()

static func _h(x: int, y: int) -> int:
	var n := x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return absi(n ^ (n >> 16))

func _build_room(W: int, H: int) -> ImageTexture:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var K := Color("1a1c2c")
	var fy := int(H * floor_frac)
	var sw := int(W * 0.08)
	var cx := W / 2.0
	for y in H:
		var t := 0.0 if y < fy else float(y - fy) / float(H - fy)
		var wl := int(round(sw * (1.0 - t))) if y >= fy else sw
		for x in W:
			var c := K
			if x < wl or x >= W - wl:
				# Seitenwand: dunkle Quader, waagrechte Fugen
				var side_x := x if x < wl else W - 1 - x
				c = Color("262b44")
				if y % 6 == 5 or (side_x + (y / 6) % 2 * 2) % 5 == 4:
					c = K
				if side_x == wl - 1:
					c = Color("566c86")
				c = c.darkened(0.25)
			elif y < fy:
				# Rückwand: Ziegel 8x4
				var row := y / 4
				var bx := (x + (row % 2) * 4) / 8
				if y % 4 == 3 or (x + (row % 2) * 4) % 8 == 7:
					c = K
				else:
					var v := _h(bx, row) % 7
					c = Color("333c57") if v > 1 else Color("29366f")
					if y % 4 == 0:
						c = Color("566c86") if v > 1 else Color("3b5dc9").darkened(0.3)
				# nach oben dunkler
				c = c.darkened(clampf(1.0 - float(y) / fy, 0.0, 1.0) * 0.55)
				if y < 3:
					c = K
				if y == fy - 1:
					c = Color("566c86")
			else:
				# Boden: perspektivische Platten
				var tw := 9.0 + 16.0 * t
				var rel := (x - cx) / tw
				var band := int(floor(pow(t, 0.75) * 7.0))
				var band_next := int(floor(pow(minf(1.0, t + 1.0 / (H - fy)), 0.75) * 7.0))
				c = Color("333c57") if (_h(int(floor(rel + band * 0.5)), band) % 5) > 0 else Color("2b3150")
				if band_next != band or absf(rel + band * 0.5 - round(rel + band * 0.5)) < 0.5 / tw * 1.2:
					c = Color("1e2236")
				if _h(x, y) % 23 == 0:
					c = c.lightened(0.08)
				c = c.darkened((1.0 - t) * 0.35)
			img.set_pixel(x, y, c)
	# Torbogen in der Mitte der Rückwand
	var dw := int(W * 0.13)
	var dh := int(fy * 0.72)
	var dx0 := int(cx - dw / 2.0)
	var dy0 := fy - dh
	var r := dw / 2.0
	for y in range(dy0 - 3, fy):
		for x in range(dx0 - 3, dx0 + dw + 3):
			var inside_arch := func(px: float, py: float, grow: float) -> bool:
				var top := dy0 + r
				if py >= top:
					return px >= dx0 - grow and px < dx0 + dw + grow
				var d := Vector2(px - (dx0 + r - 0.5), py - top).length()
				return d <= r + grow
			if not inside_arch.call(x, y, 3.0):
				continue
			var c: Color
			if inside_arch.call(x, y, 0.0):
				# leuchtende Gitterstäbe
				var lx := x - dx0
				c = Color("29366f")
				if lx % 3 == 1:
					c = Color("41a6f6")
				if lx % 3 == 1 and _h(x, y) % 9 == 0:
					c = Color("73eff7")
				if y < dy0 + 3:
					c = c.lightened(0.1)
			else:
				c = Color("94b0c2") if _h(x / 2, y / 2) % 4 > 0 else Color("566c86")
				if not inside_arch.call(x, y, 1.5):
					c = Color("566c86").darkened(0.2)
			img.set_pixel(x, y, c)
	# Bodenschein vor dem Tor
	for y in range(fy, mini(H, fy + 6)):
		for x in range(dx0 - 2, dx0 + dw + 2):
			var f := 1.0 - float(y - fy) / 6.0
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color("41a6f6"), 0.25 * f))
	# Kette & Banner links/rechts an der Wand
	_banner(img, int(W * 0.30), 6, accent)
	_banner(img, int(W * 0.70) - 5, 6, accent)
	return ImageTexture.create_from_image(img)

func _banner(img: Image, x0: int, y0: int, col: Color) -> void:
	for y in range(y0, y0 + 14):
		for x in range(x0, x0 + 6):
			var c := col.darkened(0.35)
			if x == x0 or x == x0 + 5:
				c = col.darkened(0.55)
			if y == y0:
				c = Color("8a5a3c")
			if y >= y0 + 11 and (x - x0) in [2, 3] and y - y0 >= 12:
				continue
			if y == y0 + 13 and (x - x0) in [1, 4]:
				continue
			if y == y0 + 5 and (x - x0) in [2, 3]:
				c = Color("ffcd75")
			img.set_pixel(x, y, c)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 8 or h < 8:
		return
	if _room == null or _room_size != size:
		_room_size = size
		_room = _build_room(int(ceil(w / PX)), int(ceil(h / PX)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(PX, PX))
	draw_texture(_room, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var floor_y: float = floor(h * floor_frac / PX) * PX
	var flick := int(_t * 6.0) % 2
	# Tor-Schimmer
	var gl := 0.05 + 0.03 * flick
	draw_rect(Rect2(w * 0.5 - w * 0.12, floor_y - h * 0.32, w * 0.24, h * 0.32 + PX * 8), Color(0.25, 0.65, 0.96, gl))
	# Wandfackeln (an den Seitenwänden + Rückwand)
	for fx in [w * 0.15, w * 0.85]:
		var base := Vector2(floor(fx / PX) * PX, floor_y - PX * 20)
		draw_circle(base + Vector2(PX, PX), PX * 22, Color(accent.r, accent.g, accent.b, 0.06 + 0.02 * flick))
		draw_circle(base + Vector2(PX, PX), PX * 11, Color(1.0, 0.8, 0.45, 0.06))
		draw_rect(Rect2(base + Vector2(-PX, PX * 6), Vector2(PX * 4, PX)), Color("566c86"))
		draw_rect(Rect2(base + Vector2(0, PX * 3), Vector2(PX * 2, PX * 6)), Color("8a5a3c"))
		draw_rect(Rect2(base + Vector2(-PX, -PX * flick), Vector2(PX * 4, PX * 3)), accent)
		draw_rect(Rect2(base + Vector2(0, -PX * 2 - PX * flick), Vector2(PX * 2, PX * 2)), Color("ef7d57"))
		draw_rect(Rect2(base + Vector2(0, PX - PX * flick), Vector2(PX * 2, PX * 2)), Color("ffcd75"))
	# Vignette unten/seitlich
	for i in 6:
		var a := 0.10 - i * 0.015
		draw_rect(Rect2(0, h - (i + 1) * PX * 3, w, PX * 3), Color(0, 0, 0, a))
	# Rahmen
	draw_rect(Rect2(Vector2.ZERO, size), Color("f4f4f4"), false, 3.0)
