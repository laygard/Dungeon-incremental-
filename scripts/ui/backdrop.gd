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
	resized.connect(_on_resized)
	# Stimmung: zwei Lichtschimmer, Nebel, schwebender Staub, dunkle Ränder
	_shafts = Shafts.new()
	_shafts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shafts)
	var fog := FX.Fog.new()
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog.strength = 0.07
	add_child(fog)
	_fog = fog
	_motes = FX.motes("dust", Vector2(1280, 720), Color("b8a6ff"), 28)
	add_child(_motes)
	var vig := TextureRect.new()
	vig.texture = vignette()
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vig)
	set_fx.call_deferred(Game.data.get("fx", true))

var _motes: CPUParticles2D
var _shafts: Control
var _fog: Control

func set_fx(on: bool) -> void:
	for n in [_motes, _shafts, _fog]:
		if n:
			n.visible = on
			n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

func _on_resized() -> void:
	if _motes:
		_motes.emission_rect_extents = size / 2.0
		_motes.position = size / 2.0
	queue_redraw()

static var _vig: GradientTexture2D = null
static func vignette() -> GradientTexture2D:
	if _vig == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0.02, 0.01, 0.05, 0.78))
		g.add_point(0.55, Color(0, 0, 0, 0.0))
		_vig = GradientTexture2D.new()
		_vig.gradient = g
		_vig.fill = GradientTexture2D.FILL_RADIAL
		_vig.fill_from = Vector2(0.5, 0.45)
		_vig.fill_to = Vector2(1.05, 0.45)
		_vig.width = 256
		_vig.height = 256
	return _vig

## Zwei schräge, langsam pulsierende Lichtschimmer von oben (additiv).
class Shafts extends Control:
	var _t := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = FX.add_material()
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		var tex := FX.glow()
		for k in 2:
			var cx := size.x * (0.28 if k == 0 else 0.74)
			var a := 0.05 + 0.025 * sin(_t * 0.7 + k * 2.1)
			var col := Color("8a7bd6") if k == 0 else Color("41a6f6")
			draw_texture_rect(tex, Rect2(Vector2(cx - size.x * 0.35, -size.y * 0.55), Vector2(size.x * 0.7, size.y * 1.1)), false, Color(col, a))

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(SCALE, SCALE))
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, size / SCALE), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# dunkler Verlauf nach unten, damit Text lesbar bleibt
	var steps := 8
	for i in steps:
		var t := float(i) / steps
		draw_rect(Rect2(0, size.y * t, size.x, size.y / steps + 1), Color(0.07, 0.07, 0.12, 0.35 + t * 0.45))
