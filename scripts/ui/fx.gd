class_name FX
extends RefCounted
## Stimmungs-Effekte: weiche Lichtkegel (additiv), wabernder Nebel und schwebende Partikel
## (Staub, Glut, Schnee, Sporen). Alles prozedural, keine Bilddateien nötig.

static var _glow: GradientTexture2D = null
static var _add: CanvasItemMaterial = null
static var _fog: ImageTexture = null
static var _dot: ImageTexture = null

## Runder, weicher Lichtfleck (weiß → transparent). Mit modulate einfärben.
static func glow() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.55))
		g.add_point(0.55, Color(1, 1, 1, 0.16))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow

## Additives Mischen: Licht hellt auf, statt zu überdecken.
static func add_material() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add

## Nahtlos kachelbare Nebel-Textur (weiß, Alpha = Rauschen).
static func fog_texture() -> ImageTexture:
	if _fog == null:
		var n := FastNoiseLite.new()
		n.seed = 4242
		n.frequency = 0.035
		n.fractal_octaves = 3
		var src := n.get_seamless_image(128, 128)
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var v := src.get_pixel(x, y).r
				var a := clampf((v - 0.42) * 2.2, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_fog = ImageTexture.create_from_image(img)
	return _fog

static func dot() -> ImageTexture:
	if _dot == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 1))
		for p in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
			img.set_pixel(p.x, p.y, Color(1, 1, 1, 0))
		_dot = ImageTexture.create_from_image(img)
	return _dot

## Stimmungsfarbe je Element (für Licht, Nebel, Partikel).
static func mood(element: String) -> Color:
	match element:
		"fire":
			return Color("ef7d57")
		"ice":
			return Color("73eff7")
		"venom":
			return Color("a7f070")
		"gold":
			return Color("ffcd75")
	return Color("8a7bd6")

## Schwebende Teilchen über einer Fläche: "dust" (steigt langsam), "ember" (Glut, steigt),
## "snow" (fällt), "spore" (schwebt).
static func motes(kind: String, area: Vector2, color: Color, amount := 36) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.texture = dot()
	p.material = add_material()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area / 2.0
	p.position = area / 2.0
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color, 0.0))
	ramp.set_color(1, Color(color, 0.0))
	ramp.add_point(0.2, Color(color, 0.55))
	ramp.add_point(0.75, Color(color, 0.35))
	p.color_ramp = ramp
	match kind:
		"ember":
			p.initial_velocity_min = 14.0
			p.initial_velocity_max = 34.0
			p.lifetime = 5.0
			p.preprocess = 5.0
		"snow":
			p.direction = Vector2(0.2, 1)
			p.initial_velocity_min = 10.0
			p.initial_velocity_max = 24.0
			p.scale_amount_min = 0.7
			p.scale_amount_max = 1.6
		"spore":
			p.spread = 180.0
			p.initial_velocity_min = 3.0
			p.initial_velocity_max = 9.0
	return p

static func motes_kind(element: String) -> String:
	return {"fire": "ember", "ice": "snow", "venom": "spore"}.get(element, "dust")


## Wabernder Nebel: zwei gegenläufig treibende Schichten der Rausch-Textur.
class Fog extends Control:
	var tint := Color(0.55, 0.5, 0.85)
	var strength := 0.10
	var speed := 9.0
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var tex := FX.fog_texture()
		var sc := 5.0
		var tile := 128.0 * sc
		for layer in 2:
			var dir := 1.0 if layer == 0 else -0.6
			var off := Vector2(fmod(_t * speed * dir, tile), fmod(_t * speed * 0.35, tile))
			if off.x > 0.0:
				off.x -= tile
			if off.y > 0.0:
				off.y -= tile
			draw_set_transform(off, 0.0, Vector2(sc, sc) * (1.0 + layer * 0.4))
			var a := strength * (1.0 if layer == 0 else 0.7)
			draw_texture_rect(tex, Rect2(Vector2.ZERO, (size + Vector2(tile, tile) * 2.0) / sc), true, Color(tint, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
