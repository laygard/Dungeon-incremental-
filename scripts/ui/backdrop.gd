class_name Backdrop
extends Control
## Pixel-Hintergrund: dunkle Dungeon-Mauer (prozedural erzeugte, gekachelte Textur).

static var _tex: ImageTexture = null
const SCALE := 4.0

static func wall_texture(base := Color("1a1c2c"), mortar := Color("141626"), brick := Color("222640"), hi := Color("2b3050")) -> ImageTexture:
	var img := Image.create(32, 16, false, Image.FORMAT_RGBA8)
	img.fill(mortar)
	for row in 2:
		var off := 0 if row == 0 else 8
		for bx in range(-1, 3):
			var x0 := bx * 16 + off
			for y in range(row * 8 + 1, row * 8 + 7):
				for x in range(x0 + 1, x0 + 15):
					if x >= 0 and x < 32:
						img.set_pixel(x, y, hi if y == row * 8 + 1 else brick)
	# vereinzelte Risse/Flecken
	for p in [[5, 3], [21, 11], [12, 12], [28, 4]]:
		img.set_pixel(p[0], p[1], base)
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if _tex == null:
		_tex = wall_texture()
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(SCALE, SCALE))
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, size / SCALE), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# dunkler Verlauf nach unten, damit Text lesbar bleibt
	var steps := 8
	for i in steps:
		var t := float(i) / steps
		draw_rect(Rect2(0, size.y * t, size.x, size.y / steps + 1), Color(0.07, 0.07, 0.12, 0.35 + t * 0.45))
