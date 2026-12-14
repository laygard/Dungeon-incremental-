class_name TownMap
extends Control
## Die Stadt als schwebende Insel in Iso-Ansicht (Pseudo-3D). Wird in niedriger Auflösung
## gezeichnet und pixelgenau hochskaliert → echter Pixel-Look. Gebäude antippen öffnet sie.

signal building_tapped(id: String)

const SHRINK := 3
const TW := 14.0                    # halbe Kachelbreite (niedrige Auflösung)
const TH := 7.0                     # halbe Kachelhöhe
const GRID := 10

## Lage (Raster), Grundfläche, Wandhöhe, Farben, Besonderheit
const LAYOUT := {
	"crypt":    {"g": Vector2(0.5, 0.5), "w": 2, "d": 2, "h": 20, "wall": Color("333c57"), "roof": Color("1a1c2c"), "style": "crypt"},
	"temple":   {"g": Vector2(4, 0), "w": 2, "d": 2, "h": 22, "wall": Color("c2c3c7"), "roof": Color("3b5dc9"), "style": "temple"},
	"guild":    {"g": Vector2(0, 4), "w": 2, "d": 2, "h": 20, "wall": Color("8a6f5a"), "roof": Color("29366f"), "style": "guild"},
	"tavern":   {"g": Vector2(7, 2), "w": 2, "d": 2, "h": 18, "wall": Color("a0704a"), "roof": Color("b13e53"), "style": "tavern"},
	"forge":    {"g": Vector2(2, 7), "w": 2, "d": 2, "h": 16, "wall": Color("566c86"), "roof": Color("333c57"), "style": "forge"},
	"merchant": {"g": Vector2(7, 5), "w": 2, "d": 2, "h": 12, "wall": Color("ef7d57"), "roof": Color("ffcd75"), "style": "tent"},
	"store":    {"g": Vector2(5, 7), "w": 2, "d": 2, "h": 16, "wall": Color("94b0c2"), "roof": Color("38b764"), "style": "store"},
	"treasury": {"g": Vector2(8, 8), "w": 1.6, "d": 1.6, "h": 18, "wall": Color("ffcd75"), "roof": Color("ef7d57"), "style": "treasury"},
}

var selected := ""
var hero_shape := "warrior"
var hero_accent := Color("b13e53")
var container: SubViewportContainer
var scene: TownScene
var overlay: Control
var plates := {}                     # id -> Button (Namensschild über dem Gebäude)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	container = SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = SHRINK
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(container)
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	container.add_child(vp)
	scene = TownScene.new()
	scene.map = self
	var ground := TownGround.new()
	ground.scene = scene
	vp.add_child(ground)
	vp.add_child(scene)
	# Abendstimmung über allem (Lichter sind additiv und leuchten darüber)
	var dusk := CanvasModulate.new()
	dusk.color = Color(0.78, 0.8, 0.95)
	vp.add_child(dusk)
	var glow := TownGlow.new()
	glow.scene = scene
	vp.add_child(glow)
	if Game.data.get("fx", true):
		var ff := FX.motes("spore", Vector2(420, 150), Color("ffcd75"), 22)
		ff.scale_amount_min = 0.22
		ff.scale_amount_max = 0.4
		ff.position = Vector2(210, 110)
		vp.add_child(ff)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	resized.connect(_layout)
	_layout.call_deferred()

## Namensschild (antippbar) über einem Gebäude.
func add_plate(id: String, text: String, col: Color) -> Button:
	var b := Button.new()
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.text = text
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col.lightened(0.2))
	b.add_theme_color_override("font_pressed_color", col)
	var sb := UIKit.box(Color(0.04, 0.04, 0.08, 0.82), Color(col, 0.6), 2, 0, 6)
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.set_corner_radius_all(9)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func(): _tap(id))
	overlay.add_child(b)
	plates[id] = b
	_layout.call_deferred()
	return b

var _last_vs := Vector2.ZERO
func _process(_d: float) -> void:
	if scene and scene.vs() != _last_vs:
		_last_vs = scene.vs()
		_layout()

func _layout() -> void:
	for id in plates.keys():
		var b: Button = plates[id]
		b.reset_size()
		var a := scene.anchor(id) * SHRINK
		b.position = (a - Vector2(b.size.x / 2.0, 0)).round()

func _tap(id: String) -> void:
	selected = id
	building_tapped.emit(id)

func _gui_input(ev: InputEvent) -> void:
	var pressed: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if not pressed:
		return
	var id := scene.hit(ev.position / SHRINK)
	if id != "":
		_tap(id)
		accept_event()


## Die gezeichnete Szene (niedrige Auflösung).
class TownScene extends Node2D:
	var map: TownMap
	var t := 0.0

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func vs() -> Vector2:
		return get_viewport_rect().size

	func origin() -> Vector2:
		var s := vs()
		return Vector2(floor(s.x / 2.0), floor((s.y - GRID * TH * 2.0) / 2.0) + 16.0)

	func iso(g: Vector2) -> Vector2:
		return origin() + Vector2((g.x - g.y) * TW, (g.x + g.y) * TH)

	func unlocked(id: String) -> bool:
		return id == "crypt" or Game.building_level(id) > 0

	## Ankerpunkt für das Namensschild: oben Mitte, direkt vor der Vorderkante des Gebäudes.
	func anchor(id: String) -> Vector2:
		var L: Dictionary = LAYOUT[id]
		var g: Vector2 = L["g"]
		var c := iso(g + Vector2(L["w"], L["d"]) / 2.0)
		return c + Vector2(0, TH * (float(L["w"]) + float(L["d"])) * 0.5 - 4.0)

	## Umriss (für Antippen und Hervorhebung).
	func outline(id: String) -> PackedVector2Array:
		var L: Dictionary = LAYOUT[id]
		var g: Vector2 = L["g"]
		var w: float = L["w"]
		var d: float = L["d"]
		var h: float = L["h"] + (14.0 if unlocked(id) else 0.0)
		var T := iso(g)
		var R := iso(g + Vector2(w, 0))
		var B := iso(g + Vector2(w, d))
		var Lf := iso(g + Vector2(0, d))
		var up := Vector2(0, -h)
		return PackedVector2Array([Lf, B, R, R + up, T + up, Lf + up])

	func hit(p: Vector2) -> String:
		var ids: Array = LAYOUT.keys()
		ids.sort_custom(func(a, b): return _depth(a) > _depth(b))
		for id in ids:
			if Geometry2D.is_point_in_polygon(p, outline(id)):
				return id
		return ""

	func _depth(id: String) -> float:
		var L: Dictionary = LAYOUT[id]
		var g: Vector2 = L["g"]
		return g.x + g.y + float(L["w"]) + float(L["d"])

	# --- Zeichnen ---------------------------------------------------------------
	func _draw() -> void:
		_villagers()
		var ids: Array = LAYOUT.keys()
		ids.sort_custom(func(a, b): return _depth(a) < _depth(b))
		var hero_drawn := false
		for id in ids:
			if not hero_drawn and _depth(id) > 10.5:
				_well_and_hero()
				hero_drawn = true
			if unlocked(id):
				_building(id)
			else:
				_ruin(id)
		if not hero_drawn:
			_well_and_hero()
		# Hervorhebung des gewählten Gebäudes
		if map.selected != "" and LAYOUT.has(map.selected):
			var a := 0.5 + 0.5 * sin(t * 6.0)
			var o := outline(map.selected)
			o.append(o[0])
			draw_polyline(o, Color(UIKit.GOLD, 0.5 + a * 0.5), 1.0)

	## Dorfbewohner laufen die Straßen entlang.
	func _villagers() -> void:
		var walkers := [["cleric", Color("ffcd75"), Vector2(4.5, -3.0), Vector2(4.5, 13.0), 0.035],
			["gambler", Color("38b764"), Vector2(-3.0, 5.5), Vector2(13.0, 5.5), 0.028],
			["rogue", Color("ef7d57"), Vector2(5.5, 13.0), Vector2(5.5, -2.0), 0.03]]
		for w in walkers:
			var k := fmod(t * float(w[4]), 2.0)
			var f := k if k < 1.0 else 2.0 - k
			var g: Vector2 = (w[2] as Vector2).lerp(w[3], f)
			if g.x >= 3.0 and g.x <= 7.0 and g.y >= 3.0 and g.y <= 7.0:
				continue
			var p := iso(g)
			var bob := -1.0 if fmod(t * 3.0, 1.0) < 0.5 else 0.0
			draw_rect(Rect2(p + Vector2(-3, -1), Vector2(6, 1)), Color(0, 0, 0, 0.35))
			draw_texture_rect(Figure.texture_for(w[0], w[1]), Rect2(p + Vector2(-6, -12 + bob), Vector2(12, 12)), false)

	func _is_path(gx: int, gy: int) -> bool:
		return (gx >= 4 and gx <= 5) or (gy >= 4 and gy <= 5)

	func _tile_color(gx: int, gy: int) -> Color:
		var h := (gx * 73 + gy * 151) % 5
		if gx >= 3 and gx <= 6 and gy >= 3 and gy <= 6:
			return Color("566c86") if (gx + gy) % 2 == 0 else Color("4d6079")
		if _is_path(gx, gy):
			return Color("6a6377") if h > 1 else Color("5d5669")
		return Color("2f5a3a") if (gx + gy) % 2 == 0 else (Color("2a5235") if h > 2 else Color("335f3c"))

	func _well_and_hero() -> void:
		var c := iso(Vector2(5, 5))
		# Brunnen
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(0, -5), c + Vector2(9, 0), c + Vector2(0, 5)]), Color("333c57"))
		draw_rect(Rect2(c + Vector2(-9, 0), Vector2(18, 5)), Color("566c86"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(0, -3), c + Vector2(6, 0), c + Vector2(0, 3)]), Color("3b5dc9"))
		var sh := sin(t * 2.0)
		draw_rect(Rect2(c + Vector2(-2 + sh, -1), Vector2(2, 1)), Color("73eff7"))
		# Anführer der Party steht am Brunnen
		var tex := Figure.texture_for(map.hero_shape, map.hero_accent)
		var hp := iso(Vector2(6.2, 5.6))
		var bob := -1.0 if fmod(t, 1.0) < 0.5 else 0.0
		draw_rect(Rect2(hp + Vector2(-5, -1), Vector2(10, 2)), Color(0, 0, 0, 0.4))
		draw_texture_rect(tex, Rect2(hp + Vector2(-8, -16 + bob), Vector2(16, 16)), false)

	func _box(g: Vector2, w: float, d: float, h: float, wall: Color) -> Dictionary:
		var T := iso(g)
		var R := iso(g + Vector2(w, 0))
		var B := iso(g + Vector2(w, d))
		var L := iso(g + Vector2(0, d))
		var up := Vector2(0, -h)
		var ink := Color("1a1c2c")
		var left := PackedVector2Array([L, B, B + up, L + up])
		var right := PackedVector2Array([B, R, R + up, B + up])
		draw_colored_polygon(left, wall.darkened(0.28))
		draw_colored_polygon(right, wall)
		# Steinfugen
		for k in range(3, int(h), 4):
			draw_line(L + Vector2(0, -k), B + Vector2(0, -k), wall.darkened(0.4), 1.0)
			draw_line(B + Vector2(0, -k), R + Vector2(0, -k), wall.darkened(0.18), 1.0)
		draw_polyline(PackedVector2Array([L + up, L, B, R, R + up]), ink, 1.0)
		draw_line(B, B + up, ink, 1.0)
		return {"T": T, "R": R, "B": B, "L": L, "up": up}

	func _roof(b: Dictionary, roof: Color, rh: float) -> void:
		var up: Vector2 = b["up"]
		var T: Vector2 = b["T"] + up
		var R: Vector2 = b["R"] + up
		var B: Vector2 = b["B"] + up
		var L: Vector2 = b["L"] + up
		var rl := (T + L) / 2.0 + Vector2(0, -rh)
		var rr := (R + B) / 2.0 + Vector2(0, -rh)
		draw_colored_polygon(PackedVector2Array([T, R, rr, rl]), roof.darkened(0.35))
		draw_colored_polygon(PackedVector2Array([L, B, rr, rl]), roof)
		draw_colored_polygon(PackedVector2Array([B, R, rr]), roof.darkened(0.15).lerp(Color("1a1c2c"), 0.2))
		for k in 3:
			var f := (float(k) + 1.0) / 4.0
			draw_line(L.lerp(rl, f), B.lerp(rr, f), roof.darkened(0.2), 1.0)
		draw_polyline(PackedVector2Array([L, rl, rr, B, L]), Color("1a1c2c"), 1.0)
		draw_line(rr, R, Color("1a1c2c"), 1.0)

	func _window(a: Vector2, b: Vector2, f: float, hgt: float, col: Color) -> void:
		# Fenster auf einer Wand: a→b ist die Wandkante unten, f = Position (0..1)
		var p := a.lerp(b, f) + Vector2(0, -hgt)
		draw_rect(Rect2(p.round() + Vector2(-1, -3), Vector2(3, 4)), Color("1a1c2c"))
		draw_rect(Rect2(p.round() + Vector2(0, -2), Vector2(1, 2)), col)

	func _building(id: String) -> void:
		var Ly: Dictionary = LAYOUT[id]
		var g: Vector2 = Ly["g"]
		var w: float = Ly["w"]
		var d: float = Ly["d"]
		var h: float = Ly["h"]
		var wall: Color = Ly["wall"]
		var roof: Color = Ly["roof"]
		var warm := Color("ffcd75") * (0.85 + 0.15 * sin(t * 7.0 + g.x))
		match String(Ly["style"]):
			"tent":
				var b := _box(g, w, d, h, wall)
				# gestreiftes Zeltdach (Pyramide)
				var up: Vector2 = b["up"]
				var top := iso(g + Vector2(w, d) / 2.0) + up + Vector2(0, -14)
				draw_colored_polygon(PackedVector2Array([b["L"] + up, b["B"] + up, top]), roof)
				draw_colored_polygon(PackedVector2Array([b["B"] + up, b["R"] + up, top]), roof.darkened(0.2))
				for k in 4:
					var f := (float(k) + 0.5) / 4.0
					draw_line((b["L"] + up).lerp(b["B"] + up, f), top, Color("b13e53"), 1.0)
				draw_rect(Rect2(top + Vector2(0, -5), Vector2(1, 5)), Color("1a1c2c"))
				draw_rect(Rect2(top + Vector2(1, -5), Vector2(3, 2)), Color("b13e53"))
				_window(b["L"], b["B"], 0.5, 1.0, warm)
			"crypt":
				var b := _box(g, w, d, h, wall)
				var up: Vector2 = b["up"]
				# Giebel mit Totenkopf, rot glühender Torbogen, Stufen
				var gl: Vector2 = b["L"] + up
				var gb: Vector2 = b["B"] + up
				var peak := (gl + gb) / 2.0 + Vector2(0, -10)
				draw_colored_polygon(PackedVector2Array([gl, gb, peak]), wall.darkened(0.1))
				draw_polyline(PackedVector2Array([gl, peak, gb]), Color("1a1c2c"), 1.0)
				draw_colored_polygon(PackedVector2Array([b["T"] + up, b["R"] + up, gb, gl]), Color("1a1c2c"))
				var door := (b["L"] as Vector2).lerp(b["B"], 0.5)
				var pulse := 0.7 + 0.3 * sin(t * 3.0)
				draw_rect(Rect2(door + Vector2(-4, -12), Vector2(8, 12)), Color("1a1c2c"))
				draw_rect(Rect2(door + Vector2(-3, -11), Vector2(6, 11)), Color("b13e53") * pulse)
				draw_rect(Rect2(door + Vector2(-2, -9), Vector2(4, 9)), Color("5d275d"))
				for k in 3:
					draw_rect(Rect2(door + Vector2(-5 - k, k * 2), Vector2(10 + k * 2, 2)), Color("566c86").darkened(0.1 * k))
				draw_rect(Rect2(peak + Vector2(-1, 4), Vector2(3, 2)), Color("f4f4f4"))
			_:
				var b := _box(g, w, d, h, wall)
				var rh := 9.0 if id != "temple" else 6.0
				if id == "treasury":
					rh = 7.0
				_roof(b, roof, rh)
				# Tür + Fenster
				var door := (b["L"] as Vector2).lerp(b["B"], 0.5)
				draw_rect(Rect2(door + Vector2(-2, -7), Vector2(4, 7)), Color("1a1c2c"))
				draw_rect(Rect2(door + Vector2(-1, -6), Vector2(2, 6)), Color("4a3328") if id != "forge" else Color("ef7d57") * warm.r)
				_window(b["L"], b["B"], 0.2, h * 0.55, warm)
				_window(b["L"], b["B"], 0.8, h * 0.55, warm)
				_window(b["B"], b["R"], 0.5, h * 0.55, warm)
				var ridge: Vector2 = (b["R"] + b["B"]) / 2.0 + b["up"] + Vector2(0, -rh)
				match String(Ly["style"]):
					"tavern", "forge":
						var ch: Vector2 = ridge + Vector2(-6, -2)
						draw_rect(Rect2(ch + Vector2(0, -6), Vector2(3, 8)), Color("566c86"))
						draw_rect(Rect2(ch + Vector2(0, -7), Vector2(3, 1)), Color("1a1c2c"))
						for k in 3:
							var tt := fmod(t * 0.6 + k * 0.33, 1.0)
							var sp := ch + Vector2(1 + sin(tt * 6.0 + k) * 2.0, -8 - tt * 16.0)
							draw_rect(Rect2(sp.round(), Vector2(2, 2)), Color("94b0c2", 0.5 * (1.0 - tt)))
						if id == "tavern":
							# Schild mit Krug
							var sg: Vector2 = (b["L"] as Vector2).lerp(b["B"], 0.1) + Vector2(-3, -h * 0.75)
							draw_rect(Rect2(sg, Vector2(5, 4)), Color("ffcd75"))
							draw_rect(Rect2(sg + Vector2(1, 1), Vector2(3, 2)), Color("8a5a3c"))
						else:
							# Esse mit Glut + Amboss
							var an: Vector2 = (b["L"] as Vector2).lerp(b["B"], 0.15) + Vector2(-6, 2)
							draw_rect(Rect2(an, Vector2(6, 2)), Color("333c57"))
							draw_rect(Rect2(an + Vector2(2, 2), Vector2(2, 3)), Color("333c57"))
					"temple":
						# schwebender Kristall
						var cp: Vector2 = ridge + Vector2(-TW * w * 0.25, -8 + sin(t * 2.0) * 1.5)
						draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -6), cp + Vector2(3, 0), cp + Vector2(0, 5), cp + Vector2(-3, 0)]), Color("41a6f6"))
						draw_line(cp + Vector2(0, -5), cp + Vector2(0, 4), Color("73eff7"), 1.0)
						for k in 2:
							var col_p := (b["L"] as Vector2).lerp(b["B"], 0.3 + k * 0.4)
							draw_rect(Rect2(col_p + Vector2(-1, -h), Vector2(2, h)), Color("f4f4f4"))
					"guild":
						var fl: Vector2 = ridge + Vector2(-TW * w * 0.3, -2)
						draw_rect(Rect2(fl + Vector2(0, -12), Vector2(1, 12)), Color("1a1c2c"))
						var wave := sin(t * 4.0) * 1.0
						draw_colored_polygon(PackedVector2Array([fl + Vector2(1, -12), fl + Vector2(8, -11 + wave), fl + Vector2(1, -8)]), Color("b13e53"))
					"store":
						var aw: Vector2 = (b["L"] as Vector2).lerp(b["B"], 0.0) + Vector2(0, -h * 0.45)
						var aw2: Vector2 = (b["B"] as Vector2) + Vector2(0, -h * 0.45)
						for k in 6:
							var f := float(k) / 6.0
							var f2 := float(k + 1) / 6.0
							var p1 := aw.lerp(aw2, f)
							var p2 := aw.lerp(aw2, f2)
							draw_colored_polygon(PackedVector2Array([p1, p2, p2 + Vector2(-2, 3), p1 + Vector2(-2, 3)]), Color("f4f4f4") if k % 2 == 0 else Color("38b764"))
					"treasury":
						var cp: Vector2 = ridge + Vector2(-TW * w * 0.25, -3)
						draw_circle(cp, 3.0, Color("ffcd75"))
						draw_rect(Rect2(cp + Vector2(-1, -1), Vector2(1, 2)), Color("8a5a3c"))

	func _ruin(id: String) -> void:
		var Ly: Dictionary = LAYOUT[id]
		var g: Vector2 = Ly["g"]
		var w: float = Ly["w"]
		var d: float = Ly["d"]
		var T := iso(g)
		var R := iso(g + Vector2(w, 0))
		var B := iso(g + Vector2(w, d))
		var L := iso(g + Vector2(0, d))
		draw_colored_polygon(PackedVector2Array([T, R, B, L]), Color("4a3328"))
		# Baugerüst
		for p in [T, R, B, L]:
			draw_rect(Rect2(p + Vector2(0, -10), Vector2(1, 10)), Color("8a5a3c"))
		draw_line(L + Vector2(0, -7), B + Vector2(0, -7), Color("8a5a3c"), 1.0)
		draw_line(B + Vector2(0, -7), R + Vector2(0, -7), Color("8a5a3c"), 1.0)
		draw_line(L + Vector2(0, -2), B + Vector2(0, -9), Color("8a5a3c", 0.8), 1.0)
		# Steinhaufen
		var c := iso(g + Vector2(w, d) / 2.0)
		draw_rect(Rect2(c + Vector2(-4, -3), Vector2(4, 3)), Color("566c86"))
		draw_rect(Rect2(c + Vector2(0, -2), Vector2(3, 2)), Color("333c57"))


## Additive Lichter: Fenster, Laternen, Gruft-Glühen, Kristall.
class TownGlow extends Node2D:
	var scene: TownScene

	func _ready() -> void:
		material = FX.add_material()

	func _process(_d: float) -> void:
		queue_redraw()

	func _l(c: Vector2, r: float, col: Color, a: float) -> void:
		draw_texture_rect(FX.glow(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col.r * a, col.g * a, col.b * a, 1.0))

	func _draw() -> void:
		if scene == null:
			return
		var t := scene.t
		for g in [Vector2(3.5, 3.5), Vector2(6.5, 3.5), Vector2(3.5, 6.5), Vector2(6.5, 6.5)]:
			_l(scene.iso(g) + Vector2(0, -16), 22.0, Color("ffcd75"), 0.35 * (0.85 + 0.15 * sin(t * 9.0 + g.x)))
		for id in LAYOUT.keys():
			if not scene.unlocked(id):
				continue
			var Ly: Dictionary = LAYOUT[id]
			var c := scene.iso(Ly["g"] + Vector2(Ly["w"], Ly["d"]) / 2.0)
			match id:
				"crypt":
					_l(c + Vector2(0, -2), 40.0, Color("b13e53"), 0.45 * (0.7 + 0.3 * sin(t * 3.0)))
				"temple":
					_l(c + Vector2(0, -Ly["h"] - 18), 26.0, Color("41a6f6"), 0.5)
				"forge":
					_l(c + Vector2(-6, -2), 24.0, Color("ef7d57"), 0.4 * (0.8 + 0.2 * sin(t * 11.0)))
				_:
					_l(c + Vector2(0, -6), 20.0, Color("ffcd75"), 0.18)
		_l(scene.iso(Vector2(5, 5)), 16.0, Color("73eff7"), 0.25)


## Landschaft rund ums Dorf: Wiesen, Wald, Fluss mit Brücke, Felder, Wege, Friedhof.
## Wird nur neu gezeichnet, wenn sich die Größe ändert (spart Leistung).
class TownGround extends Node2D:
	var scene: TownScene

	func _ready() -> void:
		get_viewport().size_changed.connect(queue_redraw)

	func _h(x: int, y: int) -> int:
		var h := (x * 374761393 + y * 668265263) & 0x7fffffff
		h = (h ^ (h >> 13)) * 1274126177
		return (h ^ (h >> 16)) & 0x7fffffff

	func kind(gx: int, gy: int) -> String:
		if gx >= -5 and gx <= -4:
			return "bridge" if gy == 4 or gy == 5 else "water"
		if gx >= 0 and gx < GRID and gy >= 0 and gy < GRID:
			if gx < 3 and gy < 3:
				return "grave"
			if gx >= 3 and gx <= 6 and gy >= 3 and gy <= 6:
				return "plaza"
			if (gx >= 4 and gx <= 5) or (gy >= 4 and gy <= 5):
				return "road"
			return "green"
		if (gx >= 4 and gx <= 5 and gy > -12) or (gy >= 4 and gy <= 5):
			return "road"
		if gx >= 12 and gx <= 17 and gy >= 0 and gy <= 3:
			return "field"
		if gx >= 0 and gx <= 3 and gy >= 12 and gy <= 16:
			return "field2"
		return "wild"

	func _draw() -> void:
		var s := get_viewport_rect().size
		var o := scene.origin()
		var tiles: Array = []
		for gy in range(-22, 34):
			for gx in range(-22, 34):
				var c := scene.iso(Vector2(gx + 0.5, gy + 0.5))
				if c.x < -TW * 2 or c.x > s.x + TW * 2 or c.y < -TH * 2 or c.y > s.y + TH * 4:
					continue
				tiles.append(Vector2i(gx, gy))
		# 1) Boden
		for tg in tiles:
			var gx: int = tg.x
			var gy: int = tg.y
			var k := kind(gx, gy)
			var h := _h(gx, gy)
			var col := Color("38b764")
			match k:
				"water":
					col = Color("3b5dc9") if (gx + gy) % 2 == 0 else Color("3554b8")
				"bridge":
					col = Color("8a5a3c")
				"grave":
					col = Color("4f5a45") if h % 3 else Color("47513f")
				"plaza":
					col = Color("94b0c2") if (gx + gy) % 2 == 0 else Color("86a1b4")
				"road":
					col = Color("b08a5a") if h % 4 else Color("9c7a4e")
				"field":
					col = Color("ffcd75") if gx % 2 == 0 else Color("e0b05a")
				"field2":
					col = Color("6aa84f") if gy % 2 == 0 else Color("5a9442")
				_:
					col = [Color("38b764"), Color("33a85c"), Color("3fbf6a"), Color("2f9e55")][h % 4]
			var p := PackedVector2Array([scene.iso(Vector2(gx, gy)), scene.iso(Vector2(gx + 1, gy)), scene.iso(Vector2(gx + 1, gy + 1)), scene.iso(Vector2(gx, gy + 1))])
			draw_colored_polygon(p, col)
			var m := scene.iso(Vector2(gx + 0.5, gy + 0.5))
			match k:
				"water":
					draw_line(m + Vector2(-4, 0), m + Vector2(2, 0), Color("73eff7", 0.7), 1.0)
				"bridge":
					for j in 3:
						draw_line(scene.iso(Vector2(gx, gy + 0.33 * j)), scene.iso(Vector2(gx + 1, gy + 0.33 * j)), Color("4a3328"), 1.0)
				"field":
					draw_line(scene.iso(Vector2(gx + 0.5, gy)), scene.iso(Vector2(gx + 0.5, gy + 1)), Color("c9a04a"), 1.0)
				"wild", "green":
					if h % 5 == 0:
						draw_rect(Rect2(m + Vector2(-2, -1), Vector2(1, 2)), Color("a7f070"))
						draw_rect(Rect2(m + Vector2(1, 0), Vector2(1, 2)), Color("a7f070"))
					elif h % 11 == 0:
						draw_rect(Rect2(m, Vector2(2, 2)), Color("f4f4f4") if h % 2 else Color("ffcd75"))
		# Flussufer
		for gy in range(-22, 34):
			for edge in [-5, -3]:
				var a := scene.iso(Vector2(edge, gy))
				var b := scene.iso(Vector2(edge, gy + 1))
				if a.y > -10 and a.y < s.y + 10:
					draw_line(a, b, Color("1a1c2c", 0.6), 1.0)
		# 2) Objekte (von hinten nach vorne): Bäume, Grabsteine, Zaun, Laternen
		tiles.sort_custom(func(a, b): return a.x + a.y < b.x + b.y)
		for tg in tiles:
			var gx: int = tg.x
			var gy: int = tg.y
			var k := kind(gx, gy)
			var h := _h(gx, gy)
			var m := scene.iso(Vector2(gx + 0.5, gy + 0.5))
			if k == "wild":
				var near := gx >= -2 and gx <= GRID + 1 and gy >= -2 and gy <= GRID + 1
				var dense := 2 if absi(gx - 5) + absi(gy - 5) > 12 else 4
				if not near and h % dense == 0:
					if h % 3 == 0:
						_pine(m + Vector2(float(h % 5) - 2.0, 0))
					else:
						_tree(m + Vector2(float(h % 5) - 2.0, 0), h)
				elif not near and h % 13 == 1:
					_rock(m)
			elif k == "grave" and h % 2 == 0 and not (gx >= 0 and gx <= 2 and gy >= 0 and gy <= 2 and Vector2(gx, gy).distance_to(Vector2(1.5, 1.5)) < 1.2):
				_tomb(m, h)
		# Friedhofszaun
		var fz := [Vector2(0, 3), Vector2(3, 3), Vector2(3, 0)]
		for i in range(fz.size() - 1):
			var a: Vector2 = fz[i]
			var b: Vector2 = fz[i + 1]
			for j in 13:
				var p := scene.iso(a.lerp(b, j / 12.0))
				draw_rect(Rect2(p + Vector2(0, -5), Vector2(1, 5)), Color("1a1c2c"))
			draw_line(scene.iso(a) + Vector2(0, -4), scene.iso(b) + Vector2(0, -4), Color("1a1c2c"), 1.0)
		# Laternen am Platz
		for g in [Vector2(3.5, 3.5), Vector2(6.5, 3.5), Vector2(3.5, 6.5), Vector2(6.5, 6.5)]:
			var p := scene.iso(g)
			draw_rect(Rect2(p + Vector2(0, -14), Vector2(1, 14)), Color("1a1c2c"))
			draw_rect(Rect2(p + Vector2(-1, -17), Vector2(3, 3)), Color("ffcd75"))

	func _tree(p: Vector2, h: int) -> void:
		var ink := Color("1a1c2c")
		var crown: Color = [Color("257179"), Color("38b764"), Color("2f8a4f")][h % 3]
		draw_rect(Rect2(p + Vector2(-1, -6), Vector2(3, 7)), Color("4a3328"))
		draw_rect(Rect2(p + Vector2(-5, -1), Vector2(11, 2)), Color(0, 0, 0, 0.3))
		draw_circle(p + Vector2(0, -11), 7.0, ink)
		draw_circle(p + Vector2(0, -11), 6.0, crown)
		draw_circle(p + Vector2(-2, -13), 3.0, crown.lightened(0.18))
		draw_rect(Rect2(p + Vector2(-3, -15), Vector2(2, 1)), crown.lightened(0.35))

	func _pine(p: Vector2) -> void:
		var ink := Color("1a1c2c")
		draw_rect(Rect2(p + Vector2(-4, -1), Vector2(9, 2)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 4)), Color("4a3328"))
		for k in 3:
			var y := -4.0 - k * 5.0
			var w := 7.0 - k * 1.5
			draw_colored_polygon(PackedVector2Array([p + Vector2(-w - 1, y + 1), p + Vector2(w + 1, y + 1), p + Vector2(0, y - 8)]), ink)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-w, y), p + Vector2(w, y), p + Vector2(0, y - 7)]), Color("257179") if k % 2 == 0 else Color("2a8a7a"))

	func _rock(p: Vector2) -> void:
		draw_rect(Rect2(p + Vector2(-3, -3), Vector2(6, 4)), Color("1a1c2c"))
		draw_rect(Rect2(p + Vector2(-2, -3), Vector2(4, 3)), Color("94b0c2"))
		draw_rect(Rect2(p + Vector2(-2, -3), Vector2(2, 1)), Color("f4f4f4"))

	func _tomb(p: Vector2, h: int) -> void:
		var ink := Color("1a1c2c")
		if h % 3 == 0:
			# Kreuz
			draw_rect(Rect2(p + Vector2(-1, -8), Vector2(3, 8)), ink)
			draw_rect(Rect2(p + Vector2(-3, -6), Vector2(7, 3)), ink)
			draw_rect(Rect2(p + Vector2(0, -7), Vector2(1, 7)), Color("94b0c2"))
			draw_rect(Rect2(p + Vector2(-2, -5), Vector2(5, 1)), Color("94b0c2"))
		else:
			draw_rect(Rect2(p + Vector2(-3, -7), Vector2(6, 7)), ink)
			draw_rect(Rect2(p + Vector2(-2, -6), Vector2(4, 6)), Color("566c86"))
			draw_rect(Rect2(p + Vector2(-1, -5), Vector2(2, 1)), Color("94b0c2"))
