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
var dtheme := DungeonTheme.make(0, "none")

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
	_apply_theme(img, fy)
	return ImageTexture.create_from_image(img)

## Grundfarben des Raums auf das Dungeon-Thema umfärben und Deko ergänzen
## (Eiszapfen + Reif, Lavarisse, Giftpfützen, Abwasser).
func _apply_theme(img: Image, fy: int) -> void:
	var id := String(dtheme["id"])
	if id == "crypt":
		return
	var map := {
		Color("566c86").to_html(false): dtheme["stone"], Color("333c57").to_html(false): dtheme["stone_dk"],
		Color("94b0c2").to_html(false): dtheme["stone_hi"], Color("29366f").to_html(false): (dtheme["stone_dk"] as Color).darkened(0.2),
		Color("262b44").to_html(false): (dtheme["stone_dk"] as Color).darkened(0.3), Color("2b3150").to_html(false): dtheme["floor_b"],
		Color("1e2236").to_html(false): dtheme["mortar"],
		Color("41a6f6").to_html(false): (dtheme["light"] as Color).darkened(0.25), Color("73eff7").to_html(false): (dtheme["light"] as Color).lightened(0.3),
		Color("3b5dc9").to_html(false): (dtheme["stone"] as Color).darkened(0.1),
	}
	var W := img.get_width()
	var H := img.get_height()
	var deco := String(dtheme["deco"])
	var tint: Color = dtheme["light"]
	for y in H:
		for x in W:
			var c := img.get_pixel(x, y)
			var key := c.to_html(false)
			if map.has(key):
				c = map[key]
			else:
				c = c.lerp(Color(tint.r * 0.4, tint.g * 0.4, tint.b * 0.4), 0.18)
				if y < fy:
					# Mauerwerk deutlich in Richtung der Themen-Steinfarbe ziehen
					c = c.lerp(dtheme["stone"], 0.35)
			if y >= fy:
				var t := float(y - fy) / float(H - fy)
				match deco:
					"lava":
						c = c.lerp(Color("5d275d"), 0.25)
						var band := (x + _h(x / 5, y / 3) % 3) % 23
						if band == 0 and _h(x / 3, y / 4) % 3 == 0:
							c = Color("ef7d57") if y % 2 else Color("ffcd75")
					"ice":
						if _h(x / 9, y / 4) % 9 == 0:
							c = c.lerp(Color("9fd6ea"), 0.35 + 0.2 * t)
						elif _h(x, y) % 97 == 0:
							c = Color("dfeef5")
					"slime":
						if _h(x / 10, y / 4) % 11 == 0:
							c = c.lerp(Color("38b764"), 0.45) if _h(x, y) % 9 else Color("a7f070")
					"water":
						if _h(x / 12, y / 2) % 5 == 0:
							c = Color("29366f").lerp(Color("38b764"), 0.3)
					"flood":
						if _h(x / 14, y / 2) % 3 == 0:
							c = c.lerp(Color("257179"), 0.55)
							if _h(x, y) % 13 == 0:
								c = Color("73eff7")
					"ore":
						if _h(x / 2, y / 2) % 71 == 0:
							c = Color("ffcd75") if _h(x, y) % 2 else Color("ef7d57")
					"rugs":
						var cx := x - W / 2
						if absi(cx) < W / 5 and y > fy + 2:
							c = Color("8f1d21") if (y / 3) % 4 != 0 else Color("ffcd75")
							if absi(cx) >= W / 5 - 2:
								c = Color("ffcd75")
					"glass":
						# spiegelnder Boden: helle Kanten und Scherben
						if (x + y) % 17 == 0 and _h(x / 8, y / 8) % 5 == 0:
							c = Color("dfe6ee")
						elif _h(x / 4, y / 3) % 11 == 0:
							c = c.lerp(Color("c9a0ef"), 0.35)
					"flesh":
						if _h(x / 3, y) % 19 == 0:
							c = Color("b13e53").darkened(0.2)
						elif _h(x / 2, y / 2) % 67 == 0:
							c = Color("ffcd75")
					"gold":
						c = c.lerp(Color("5a4420"), 0.45)
						if _h(x / 2, y / 2) % 29 == 0:
							c = Color("ffcd75") if _h(x, y) % 4 else Color("f4f4f4")
						elif _h(x / 6, y / 3) % 13 == 0:
							c = c.lerp(Color("ffcd75"), 0.35)
			elif y < fy and y >= 3:
				# Eiszapfen und Schleimtropfen unter den Ziegelreihen
				if (deco == "ice" or deco == "slime") and y % 8 < 3 and _h(x, y / 8) % 23 == 0 and y % 8 < 1 + _h(x, 3) % 3:
					c = Color("dfeef5") if deco == "ice" else Color("38b764")
				if deco == "lava" and _h(x / 2, y / 4) % 17 == 0 and (x + y) % 2 == 0:
					c = Color("b13e53")
				if deco == "ore" and _h(x / 2, y / 2) % 29 == 0:
					c = Color("ffcd75") if (x + y) % 2 else Color("ef7d57")
				if deco == "flesh" and y % 8 < 2 and _h(x, y / 8) % 37 == 0:
					c = Color("f4f4f4")   # Zähne an der Decke
				if deco == "glass" and (x * 2 + y) % 23 == 0 and _h(x / 6, y / 6) % 5 == 0:
					c = Color("dfe6ee")
				if deco == "gold" and _h(x, y) % 41 == 0:
					c = Color("f4f4f4")
				if deco == "flood" and y % 8 < 2 and _h(x, y / 8) % 19 == 0:
					c = Color("38b764").darkened(0.3)
			img.set_pixel(x, y, c)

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
		var lc: Color = dtheme["light"]
		draw_circle(base + Vector2(PX, PX), PX * 22, Color(lc.r, lc.g, lc.b, 0.07 + 0.02 * flick))
		draw_circle(base + Vector2(PX, PX), PX * 11, Color(1.0, 0.8, 0.45, 0.06))
		draw_rect(Rect2(base + Vector2(-PX, PX * 6), Vector2(PX * 4, PX)), Color("566c86"))
		draw_rect(Rect2(base + Vector2(0, PX * 3), Vector2(PX * 2, PX * 6)), Color("8a5a3c"))
		draw_rect(Rect2(base + Vector2(-PX, -PX * flick), Vector2(PX * 4, PX * 3)), dtheme["flame_out"])
		draw_rect(Rect2(base + Vector2(0, -PX * 2 - PX * flick), Vector2(PX * 2, PX * 2)), dtheme["flame_in"])
		draw_rect(Rect2(base + Vector2(0, PX - PX * flick), Vector2(PX * 2, PX * 2)), dtheme["flame_core"])
	# Vignette unten/seitlich
	for i in 6:
		var a := 0.10 - i * 0.015
		draw_rect(Rect2(0, h - (i + 1) * PX * 3, w, PX * 3), Color(0, 0, 0, a))
	# Rahmen
	draw_rect(Rect2(Vector2.ZERO, size), Color("f4f4f4"), false, 3.0)
