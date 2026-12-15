class_name Figure
extends Control
## Pixel-Art-Figur: zeichnet ein 16×16-Sprite aus PixelSprites mit ganzzahliger Vergrößerung
## (Nearest-Filter, keine Unschärfe). Kleine Animationen: Wippen, Treffer-Blitz, Ausfallschritt.

const PAL := {
	"k": Color("1a1c2c"), "p": Color("5d275d"), "r": Color("b13e53"), "o": Color("ef7d57"),
	"y": Color("ffcd75"), "l": Color("a7f070"), "g": Color("38b764"), "t": Color("257179"),
	"n": Color("29366f"), "b": Color("3b5dc9"), "c": Color("41a6f6"), "i": Color("73eff7"),
	"w": Color("f4f4f4"), "s": Color("94b0c2"), "d": Color("566c86"), "e": Color("333c57"),
	"u": Color("8a5a3c"),
}

static var _cache := {}

## Rüstung je Evolutionsstufe: Metall (s/d) und dunkler Stoff (e) werden umgefärbt –
## Veteran Stahl, Elite blankes Silber mit blauer Emaille, Champion Gold mit Purpur, Legende Weißgold.
const ARMOR := [
	{},
	{"s": Color("c2c3c7"), "d": Color("6f88a2"), "e": Color("3c4766")},
	{"s": Color("f4f4f4"), "d": Color("94b0c2"), "e": Color("29366f")},
	{"s": Color("ffcd75"), "d": Color("d69a3a"), "e": Color("5d275d")},
	{"s": Color("fff2c2"), "d": Color("ffcd75"), "e": Color("3b1d4f")},
]

var kind := "warrior"
var accent := Color("b13e53")
var dead := false
var flip := false          # true = schaut nach links (Gegner)
var animate := true
var evo := 0                 # Evolutionsstufe 0–4: Umriss, Krone, Aura (siehe _evolve)
var evo_col := Color(0, 0, 0, 0)
var flash := 0.0:
	set(v):
		flash = v
		queue_redraw()
var lunge_x := 0.0:
	set(v):
		lunge_x = v
		queue_redraw()
var _t := 0.0
var _bob := 0


func _init(k := "warrior", a := Color("b13e53"), sz := 96.0) -> void:
	kind = k
	accent = a
	custom_minimum_size = Vector2(sz, sz)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_t = randf() * 2.0

func set_dead(v: bool) -> void:
	if dead != v:
		dead = v
		queue_redraw()

func hit() -> void:
	flash = 1.0
	create_tween().tween_property(self, "flash", 0.0, 0.22)

func lunge() -> void:
	var tw := create_tween()
	var d := 14.0
	tw.tween_property(self, "lunge_x", d, 0.08)
	tw.tween_property(self, "lunge_x", 0.0, 0.14)

func _process(delta: float) -> void:
	if not animate or dead:
		return
	_t += delta
	var b := 1 if fmod(_t, 1.0) < 0.5 else 0
	if b != _bob or evo >= 3:
		_bob = b
		queue_redraw()


# --- Texturen ----------------------------------------------------------------------
static func texture_for(shape: String, acc: Color, white := false, evo_i := 0, ecol := Color(0, 0, 0, 0)) -> ImageTexture:
	var key := "%s|%s|%s|%d|%s" % [shape, acc.to_html(), white, evo_i, ecol.to_html()]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = PixelSprites.SPRITES.get(shape, PixelSprites.SPRITES["tomb"])
	var armor: Dictionary = ARMOR[clampi(evo_i, 0, 4)] if not shape.begins_with("w_") else {}
	var src := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	src.fill(Color(0, 0, 0, 0))
	for y in 16:
		var row: String = rows[y]
		for x in 16:
			var ch := row[x]
			if ch == ".":
				continue
			src.set_pixel(x, y, acc if ch == "a" else armor.get(ch, PAL.get(ch, Color.MAGENTA)))
	var img := _refine(src)
	if evo_i > 0:
		img = _evolve(img, evo_i, ecol, shape.begins_with("w_"))
	if white:
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0:
					img.set_pixel(x, y, Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

## Aus dem 16er-Sprite ein feineres 32er machen: Scale2x rundet Kanten ab, dann
## Licht von oben links (Glanzkante) und Schatten unten rechts – wirkt plastischer.
static func _refine(src: Image) -> Image:
	var n := 16
	var img := Image.create(n * 2, n * 2, false, Image.FORMAT_RGBA8)
	var at := func(x: int, y: int) -> Color:
		if x < 0 or y < 0 or x >= n or y >= n:
			return Color(0, 0, 0, 0)
		return src.get_pixel(x, y)
	for y in n:
		for x in n:
			var p: Color = at.call(x, y)
			var a: Color = at.call(x, y - 1)
			var b: Color = at.call(x + 1, y)
			var c: Color = at.call(x - 1, y)
			var d: Color = at.call(x, y + 1)
			var e0 := p
			var e1 := p
			var e2 := p
			var e3 := p
			if a != d and c != b:
				if c == a: e0 = c
				if a == b: e1 = b
				if c == d: e2 = c
				if d == b: e3 = b
			img.set_pixel(x * 2, y * 2, e0)
			img.set_pixel(x * 2 + 1, y * 2, e1)
			img.set_pixel(x * 2, y * 2 + 1, e2)
			img.set_pixel(x * 2 + 1, y * 2 + 1, e3)
	# Schattierung
	var m := n * 2
	var out := img.duplicate()
	var ink: Color = PAL["k"]
	var hollow := func(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= m or y >= m:
			return true
		var q := img.get_pixel(x, y)
		return q.a == 0.0 or q.is_equal_approx(ink)
	for y in m:
		for x in m:
			var q := img.get_pixel(x, y)
			if q.a == 0.0 or q.is_equal_approx(ink):
				continue
			if hollow.call(x, y - 1) or hollow.call(x - 1, y):
				out.set_pixel(x, y, q.lightened(0.22))
			elif hollow.call(x, y + 1) or hollow.call(x + 1, y):
				out.set_pixel(x, y, q.darkened(0.25))
	return out

## Evolution sichtbar machen (auf dem verfeinerten 32er-Bild):
## 1 = farbiger Umriss · 2 = kräftiger Umriss + Glanz · 3 = + Krone (Figuren) bzw. Edelstein-
## Funkeln (Waffen) · 4 = + zweiter, leuchtender Außenumriss.
static func _evolve(img: Image, lvl: int, col: Color, weapon: bool) -> Image:
	var m := img.get_width()
	var out := img.duplicate()
	var solid := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < m and y < m and img.get_pixel(x, y).a > 0.0
	# Glanz: Farben etwas satter/heller
	if lvl >= 2:
		for y in m:
			for x in m:
				var q := img.get_pixel(x, y)
				if q.a > 0.0 and not q.is_equal_approx(PAL["k"]):
					out.set_pixel(x, y, q.lightened(0.06 * (lvl - 1)))
	# Umriss um die Silhouette
	var oc := col if lvl >= 2 else Color(col, 0.75)
	for y in m:
		for x in m:
			if solid.call(x, y):
				continue
			if solid.call(x + 1, y) or solid.call(x - 1, y) or solid.call(x, y + 1) or solid.call(x, y - 1):
				out.set_pixel(x, y, oc)
	if lvl >= 4:
		var ring := out.duplicate()
		var on := func(x: int, y: int) -> bool:
			return x >= 0 and y >= 0 and x < m and y < m and out.get_pixel(x, y).a > 0.0
		for y in m:
			for x in m:
				if out.get_pixel(x, y).a > 0.0:
					continue
				if on.call(x + 1, y) or on.call(x - 1, y) or on.call(x, y + 1) or on.call(x, y - 1):
					ring.set_pixel(x, y, Color(col.lightened(0.4), 0.45))
		out = ring
	if lvl >= 3:
		if weapon:
			# Funkeln: zwei helle Sterne auf der Waffe
			var spots := []
			for y in m:
				for x in m:
					if img.get_pixel(x, y).a > 0.0 and not img.get_pixel(x, y).is_equal_approx(PAL["k"]):
						spots.append(Vector2i(x, y))
			if spots.size() > 4:
				for k in [spots.size() / 4, spots.size() * 3 / 5]:
					var sp: Vector2i = spots[k]
					out.set_pixel(sp.x, sp.y, Color.WHITE)
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var q: Vector2i = sp + d
						if q.x >= 0 and q.y >= 0 and q.x < m and q.y < m:
							out.set_pixel(q.x, q.y, col.lightened(0.5))
		else:
			# Krone über dem Kopf: Kopf = oberste Zeile im Bereich um den Körperschwerpunkt
			# (nicht Stab- oder Waffenspitze am Rand)
			var sx := 0
			var sn := 0
			for y in m:
				for x in m:
					if img.get_pixel(x, y).a > 0.0:
						sx += x
						sn += 1
			var cmx := int(sx / maxi(1, sn))
			var top := m
			var cx := 0
			var cnt := 0
			for y in m:
				for x in range(maxi(0, cmx - 6), mini(m, cmx + 7)):
					if img.get_pixel(x, y).a > 0.0:
						if y < top:
							top = y
							cx = 0
							cnt = 0
						if y == top:
							cx += x
							cnt += 1
			if cnt > 0:
				# Krone sitzt auf dem Kopf: Reif (2 Zeilen) + 3 bzw. 5 Zacken, Edelsteine
				var mid := int(cx / cnt)
				var gold := Color("ffcd75")
				var dark := Color("b86f30")
				var ink: Color = PAL["k"]
				var w := 7 if lvl >= 4 else 6
				var band := clampi(top + 1, 4, m - 4)
				for x in range(mid - w, mid + w + 1):
					if x < 0 or x >= m:
						continue
					out.set_pixel(x, band - 2, ink)
					out.set_pixel(x, band - 1, gold)
					out.set_pixel(x, band, dark)
					out.set_pixel(x, band + 1, ink)
				var prongs := [mid - w, mid, mid + w] if lvl < 4 else [mid - w, mid - w / 2, mid, mid + w / 2, mid + w]
				for px in prongs:
					for k in 3:
						var yy: int = band - 2 - k
						if px >= 0 and px < m and yy >= 0:
							out.set_pixel(px, yy, gold if k < 2 else Color("fff4c8"))
							if px + 1 < m and k < 2:
								out.set_pixel(px + 1, yy, dark)
				for gx in [mid - w / 2, mid + w / 2]:
					if gx >= 0 and gx < m:
						out.set_pixel(gx, band, Color("b13e53"))
				if mid >= 0 and mid < m:
					out.set_pixel(mid, band, Color("41a6f6"))
	return out

func _draw() -> void:
	# Vergrößerung in halben Schritten (1, 1.5, 2 …), damit kleine Räume passen
	var scale_i := maxf(1.0, floor(minf(size.x, size.y) / 16.0) / 2.0)
	var px := 32.0 * scale_i
	if flip:
		# an der Mittelachse spiegeln → Figur schaut nach links
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
	var origin := Vector2(floor((size.x - px) / 2.0) + lunge_x, size.y - px)
	# Bodenschatten (pixelig)
	for k in 3:
		var w := scale_i * (22 - k * 6)
		draw_rect(Rect2(origin + Vector2((px - w) / 2.0, px - scale_i * (3 - k)), Vector2(w, scale_i * 2)), Color(0, 0, 0, 0.18 + k * 0.08))
	if dead:
		draw_texture_rect(texture_for("tomb", accent), Rect2(origin, Vector2(px, px)), false, Color(1, 1, 1, 0.85))
		return
	var bob := Vector2(0, -scale_i * 2 * _bob) if animate else Vector2.ZERO
	var rect := Rect2(origin + bob, Vector2(px, px))
	# Legendäre Aura hinter der Figur (pulsiert)
	if evo >= 4:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		var c := rect.get_center()
		for k in 3:
			draw_circle(c, px * (0.42 + 0.1 * k), Color(evo_col, (0.12 - 0.035 * k) * (0.7 + 0.3 * pulse)))
	draw_texture_rect(texture_for(kind, accent, false, evo, evo_col), rect, false)
	if flash > 0.0:
		draw_texture_rect(texture_for(kind, accent, true), rect, false, Color(1, 1, 1, flash))
	# Funkeln um Champion/Legende
	if evo >= 3 and animate:
		for k in 3:
			var ph := fmod(_t * 0.7 + k * 0.33, 1.0)
			var sp := rect.position + Vector2(rect.size.x * (0.15 + 0.35 * k), rect.size.y * (0.9 - ph * 0.8))
			var a := sin(ph * PI)
			draw_rect(Rect2(sp, Vector2(scale_i * 2, scale_i * 2)), Color(evo_col.lightened(0.3), a * 0.8))
