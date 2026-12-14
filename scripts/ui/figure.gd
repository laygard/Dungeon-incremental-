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

var kind := "warrior"
var accent := Color("b13e53")
var dead := false
var flip := false          # true = schaut nach links (Gegner)
var animate := true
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
	if b != _bob:
		_bob = b
		queue_redraw()


# --- Texturen ----------------------------------------------------------------------
static func texture_for(shape: String, acc: Color, white := false) -> ImageTexture:
	var key := "%s|%s|%s" % [shape, acc.to_html(), white]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = PixelSprites.SPRITES.get(shape, PixelSprites.SPRITES["tomb"])
	var src := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	src.fill(Color(0, 0, 0, 0))
	for y in 16:
		var row: String = rows[y]
		for x in 16:
			var ch := row[x]
			if ch == ".":
				continue
			src.set_pixel(x, y, acc if ch == "a" else PAL.get(ch, Color.MAGENTA))
	var img := _refine(src)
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
	draw_texture_rect(texture_for(kind, accent), rect, false)
	if flash > 0.0:
		draw_texture_rect(texture_for(kind, accent, true), rect, false, Color(1, 1, 1, flash))
