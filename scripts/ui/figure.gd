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
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 16:
		var row: String = rows[y]
		for x in 16:
			var ch := row[x]
			if ch == ".":
				continue
			var col: Color = acc if ch == "a" else PAL.get(ch, Color.MAGENTA)
			img.set_pixel(x, y, Color.WHITE if white else col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


func _draw() -> void:
	var scale_i := maxi(1, int(floor(minf(size.x, size.y) / 16.0)))
	var px := 16.0 * scale_i
	if flip:
		# an der Mittelachse spiegeln → Figur schaut nach links
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
	var origin := Vector2(floor((size.x - px) / 2.0) + lunge_x, size.y - px)
	# Bodenschatten (pixelig)
	draw_rect(Rect2(origin + Vector2(scale_i * 3, px - scale_i), Vector2(scale_i * 10, scale_i)), Color(0, 0, 0, 0.45))
	if dead:
		draw_texture_rect(texture_for("tomb", accent), Rect2(origin, Vector2(px, px)), false, Color(1, 1, 1, 0.85))
		return
	var bob := Vector2(0, -scale_i * _bob) if animate else Vector2.ZERO
	var rect := Rect2(origin + bob, Vector2(px, px))
	draw_texture_rect(texture_for(kind, accent), rect, false)
	if flash > 0.0:
		draw_texture_rect(texture_for(kind, accent, true), rect, false, Color(1, 1, 1, flash))
