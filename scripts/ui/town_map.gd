class_name TownMap
extends Control
## Das Dorf auf der Landkarte in Iso-Ansicht (Pseudo-3D). Wird in niedriger Auflösung
## gezeichnet und pixelgenau hochskaliert → echter Pixel-Look. Mit dem Finger verschieben,
## Gebäude antippen öffnet sie (die Kamera fährt zum Gebäude).

signal building_tapped(id: String)

var shrink := 3                     # Pixelgröße (Hochformat 2 → mehr Dorf sichtbar)
const TW := 14.0                    # halbe Kachelbreite (niedrige Auflösung)
const TH := 7.0                     # halbe Kachelhöhe
const GRID := 14
const CENTER := Vector2(7, 7)        # Mitte des Dorfplatzes (Brunnen)

## Lage (Raster), Grundfläche, Wandhöhe, Farben, Besonderheit.
## Platz = Kacheln 5..8, Straßen = Kacheln 6..7 (Kreuz); Gebäude stehen luftig in den Vierteln.
const LAYOUT := {
	"crypt":    {"g": Vector2(1, 1), "w": 3, "d": 3, "h": 15, "wall": Color("6a6377"), "roof": Color("4f4a5c"), "style": "crypt"},
	"temple":   {"g": Vector2(5.5, -1.6), "w": 3, "d": 2.2, "h": 22, "wall": Color("c2c3c7"), "roof": Color("3b5dc9"), "style": "temple"},
	"tavern":   {"g": Vector2(9.6, 1.2), "w": 2.4, "d": 2.4, "h": 18, "wall": Color("a0704a"), "roof": Color("b13e53"), "style": "tavern"},
	"guild":    {"g": Vector2(1.2, 9.6), "w": 2.4, "d": 2.4, "h": 20, "wall": Color("8a6f5a"), "roof": Color("29366f"), "style": "guild"},
	"merchant": {"g": Vector2(13.0, 6.0), "w": 2, "d": 2, "h": 12, "wall": Color("ef7d57"), "roof": Color("ffcd75"), "style": "tent"},
	"forge":    {"g": Vector2(13.0, 2.0), "w": 2, "d": 1.8, "h": 16, "wall": Color("566c86"), "roof": Color("333c57"), "style": "forge"},
	"store":    {"g": Vector2(9.6, 9.6), "w": 2.4, "d": 2.2, "h": 16, "wall": Color("94b0c2"), "roof": Color("38b764"), "style": "store"},
	"treasury": {"g": Vector2(6.0, 12.6), "w": 2.0, "d": 1.8, "h": 18, "wall": Color("ffcd75"), "roof": Color("ef7d57"), "style": "treasury"},
}

var selected := ""
var hero_shape := "warrior"
var hero_accent := Color("b13e53")
var hero_evo := 0
var container: SubViewportContainer
var scene: TownScene
var overlay: Control
var plates := {}                     # id -> Button (Namensschild über dem Gebäude)
var world: Node2D                     # verschiebbare Welt (Boden, Gebäude, Lichter)
var cam := Vector2.ZERO               # Weltpunkt in der Bildmitte (niedrige Auflösung)
var cam_goal := Vector2.ZERO
var focus_bottom := 0.0               # unten verdeckter Bereich (Gebäudekarte), in Pixeln
var _press := Vector2.ZERO
var _dragged := 0.0
var _down := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	container = SubViewportContainer.new()
	container.stretch = true
	shrink = 2 if UIKit.portrait() else 3
	container.stretch_shrink = shrink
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
	world = Node2D.new()
	vp.add_child(world)
	var ground := TownGround.new()
	ground.scene = scene
	world.add_child(ground)
	world.add_child(scene)
	# Abendstimmung über allem (Lichter sind additiv und leuchten darüber)
	var dusk := CanvasModulate.new()
	dusk.color = Color(0.78, 0.8, 0.95)
	vp.add_child(dusk)
	var glow := TownGlow.new()
	glow.scene = scene
	world.add_child(glow)
	if Game.data.get("fx", true):
		var ff := FX.motes("spore", Vector2(420, 220), Color("ffcd75"), 26)
		ff.scale_amount_min = 0.22
		ff.scale_amount_max = 0.4
		ff.position = scene.iso(CENTER)
		world.add_child(ff)
	cam = scene.iso(CENTER) + Vector2(0, -12)
	# Mittelpunkt aller Gebäude statt Rastermitte – so steht das Dorf mittig im Bild
	var lo := Vector2(INF, INF)
	var hi := -lo
	for id in LAYOUT.keys():
		var an := scene.anchor(id)
		lo = lo.min(an)
		hi = hi.max(an)
	if lo.x < INF and UIKit.portrait():
		cam = ((lo + hi) / 2.0).round() + Vector2(0, 10)
	cam_goal = cam
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	resized.connect(_layout)
	_layout.call_deferred()

## Namensschild (antippbar) über einem Gebäude.
func add_plate(id: String, text: String, col: Color, action := Callable()) -> Button:
	var b := Button.new()
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.text = text
	b.add_theme_font_size_override("font_size", 15 if UIKit.portrait() else 16)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col.lightened(0.2))
	b.add_theme_color_override("font_pressed_color", col)
	var sb := UIKit.box(Color(0.04, 0.04, 0.08, 0.82), Color(col, 0.6), 2, 0, 6)
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.set_corner_radius_all(9)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	if action.is_valid():
		b.pressed.connect(action)
	else:
		b.pressed.connect(func(): _tap(id))
	overlay.add_child(b)
	plates[id] = b
	_layout.call_deferred()
	return b

var _last_off := Vector2(-1, -1)
func _process(d: float) -> void:
	if scene == null:
		return
	cam = _clamp(cam.lerp(cam_goal, minf(1.0, d * 8.0)) if not _down else cam_goal)
	var off := (scene.vs() / 2.0 - cam).round()
	world.position = off
	if off != _last_off:
		_last_off = off
		_layout()

## Kamera nicht über den Rand der Landkarte hinaus.
func _clamp(c: Vector2) -> Vector2:
	var s := scene.vs()
	var lo := scene.iso(Vector2(-3, -3))
	var tl := Vector2(scene.iso(Vector2(-3, GRID + 3)).x, lo.y - 40.0)
	var br := Vector2(scene.iso(Vector2(GRID + 3, -3)).x, scene.iso(Vector2(GRID + 3, GRID + 3)).y)
	# Ist der Ausschnitt größer als das Dorf, wächst der erlaubte Bereich mit (Wald drumherum)
	var grow := Vector2(maxf(0.0, s.x - (br.x - tl.x)), maxf(0.0, s.y - (br.y - tl.y))) / 2.0 + Vector2(1, 1)
	tl -= grow
	br += grow
	var half := s / 2.0
	var r := c
	r.x = clampf(r.x, tl.x + half.x, br.x - half.x) if br.x - tl.x > s.x else (tl.x + br.x) / 2.0
	r.y = clampf(r.y, tl.y + half.y, br.y - half.y) if br.y - tl.y > s.y else (tl.y + br.y) / 2.0
	return r

func _layout() -> void:
	if world == null:
		return
	for id in plates.keys():
		var b: Button = plates[id]
		b.reset_size()
		var a := (scene.anchor(id) + world.position) * shrink
		b.position = (a - Vector2(b.size.x / 2.0, 0)).round()

## Kamera zu einem Gebäude fahren (es landet über der Gebäudekarte).
func focus(id: String) -> void:
	if not LAYOUT.has(id):
		return
	var L: Dictionary = LAYOUT[id]
	var c := scene.iso(L["g"] + Vector2(L["w"], L["d"]) / 2.0) + Vector2(0, -scene.bh(id) * 0.5)
	cam_goal = _clamp(c + Vector2(0, focus_bottom / shrink / 2.0))

func _tap(id: String) -> void:
	selected = id
	building_tapped.emit(id)

## Ziehen verschiebt die Karte, kurzes Antippen wählt ein Gebäude.
## Nur Maus-Ereignisse (Touch wird von Godot als Maus nachgebildet) → kein Doppel-Tippen.
func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_down = true
			_press = ev.position
			_dragged = 0.0
		else:
			_down = false
			if _dragged < 14.0:
				var id := scene.hit(ev.position / shrink - world.position)
				if id != "":
					_tap(id)
			accept_event()
	elif ev is InputEventMouseMotion and _down:
		_dragged += ev.relative.length()
		if _dragged >= 14.0:
			cam_goal = _clamp(cam_goal - ev.relative / shrink)
			cam = cam_goal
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
		return Vector2.ZERO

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
		var h: float = bh(id) + (14.0 if unlocked(id) else 0.0)
		var T := iso(g)
		var R := iso(g + Vector2(w, 0))
		var B := iso(g + Vector2(w, d))
		var Lf := iso(g + Vector2(0, d))
		var up := Vector2(0, -h)
		return PackedVector2Array([Lf, B, R, R + up, T + up, Lf + up])

	## Gebäudehöhe je Evolutionsstufe: ausgebaute Häuser wachsen in die Höhe.
	func bh(id: String) -> float:
		var h := float(LAYOUT[id]["h"])
		if id == "crypt":
			return h
		match Defs.building_stage(id, Game.building_level(id)):
			3: return round(h * 1.2)
			4: return round(h * 1.35)
			5: return round(h * 1.5)
		return h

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
			if not hero_drawn and _depth(id) > CENTER.x + CENTER.y + 0.5:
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
		var walkers := [["cleric", Color("ffcd75"), Vector2(6.5, 1.0), Vector2(6.5, 12.0), 0.03],
			["gambler", Color("38b764"), Vector2(-5.0, 7.5), Vector2(12.5, 7.5), 0.022],
			["rogue", Color("ef7d57"), Vector2(7.5, 12.0), Vector2(7.5, 1.0), 0.026],
			["ranger", Color("a7f070"), Vector2(2.5, 4.6), Vector2(2.5, 6.6), 0.05]]
		for w in walkers:
			var k := fmod(t * float(w[4]), 2.0)
			var f := k if k < 1.0 else 2.0 - k
			var g: Vector2 = (w[2] as Vector2).lerp(w[3], f)
			if g.x >= 5.6 and g.x <= 8.4 and g.y >= 5.6 and g.y <= 8.4:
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
		var c := iso(CENTER)
		# Brunnen
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(0, -5), c + Vector2(9, 0), c + Vector2(0, 5)]), Color("333c57"))
		draw_rect(Rect2(c + Vector2(-9, 0), Vector2(18, 5)), Color("566c86"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(0, -3), c + Vector2(6, 0), c + Vector2(0, 3)]), Color("3b5dc9"))
		var sh := sin(t * 2.0)
		draw_rect(Rect2(c + Vector2(-2 + sh, -1), Vector2(2, 1)), Color("73eff7"))
		# Anführer der Party steht am Brunnen
		var tex := Figure.texture_for(map.hero_shape, map.hero_accent, false, map.hero_evo, HeroArt.EVO_COLS[map.hero_evo])
		var hp := iso(CENTER + Vector2(1.2, 0.6))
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

	## Evolutionsstufen sichtbar machen.
	##  2: Steinsockel + Laternen.  3: höher, 2. Fensterreihe.  4: goldener First + Banner.
	##  5: Legendär – noch höher, goldene Dachkante, Funkeln und Lichtschein.
	func _evolve(b: Dictionary, st: int, accent: Color, rl: Vector2, rr: Vector2) -> void:
		if st < 2:
			return
		var L: Vector2 = b["L"]
		var B: Vector2 = b["B"]
		var R: Vector2 = b["R"]
		var stone := Color("566c86")
		var ink := Color("1a1c2c")
		draw_colored_polygon(PackedVector2Array([L, B, B + Vector2(0, -3), L + Vector2(0, -3)]), stone.darkened(0.25))
		draw_colored_polygon(PackedVector2Array([B, R, R + Vector2(0, -3), B + Vector2(0, -3)]), stone)
		draw_line(L + Vector2(0, -3), B + Vector2(0, -3), ink, 1.0)
		draw_line(B + Vector2(0, -3), R + Vector2(0, -3), ink, 1.0)
		var flick := 0.8 + 0.2 * sin(t * 6.0 + L.x)
		for f in [0.3, 0.7]:
			var lp := L.lerp(B, f) + Vector2(-3, 1)
			draw_rect(Rect2(lp + Vector2(0, -8), Vector2(1, 8)), ink)
			draw_rect(Rect2(lp + Vector2(-1, -10), Vector2(3, 2)), Color("ffcd75") * flick)
		if st < 4:
			return
		var gold := Color("ffcd75")
		draw_line(rl, rr, gold, 2.0)
		draw_rect(Rect2(rl.round() + Vector2(-1, -2), Vector2(3, 3)), gold)
		draw_rect(Rect2(rr.round() + Vector2(-1, -2), Vector2(3, 3)), gold)
		var up: Vector2 = b["up"]
		for f in [0.08, 0.92]:
			var bp := L.lerp(B, f) + up * 0.92
			var wave := sin(t * 3.0 + f * 9.0)
			draw_colored_polygon(PackedVector2Array([bp, bp + Vector2(3, 0), bp + Vector2(3, 9 + wave), bp + Vector2(1.5, 7 + wave), bp + Vector2(0, 9 + wave)]), accent)
			draw_rect(Rect2(bp + Vector2(-1, -1), Vector2(5, 1)), gold)
		if st < 5:
			return
		draw_line(b["L"] + up, b["B"] + up, gold, 1.0)
		draw_line(b["B"] + up, b["R"] + up, gold, 1.0)
		for k in 5:
			var tt := fmod(t * 0.5 + k * 0.23, 1.0)
			var sp := rl.lerp(rr, 0.1 + 0.2 * k) + Vector2(sin(tt * 6.0 + k) * 2.0, -4 - tt * 14.0)
			draw_rect(Rect2(sp.round(), Vector2(1, 1)), Color(1, 0.95, 0.7, 1.0 - tt))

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
		var h: float = bh(id)
		var wall: Color = Ly["wall"]
		var st := Defs.building_stage(id, Game.building_level(id))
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
				_evolve(b, st, roof, top, top)
			"crypt":
				_crypt(g, w, d, h, wall)
			_:
				var b := _box(g, w, d, h, wall)
				var rh := 9.0 if id != "temple" else 6.0
				if id == "treasury":
					rh = 7.0
				_roof(b, roof, rh)
				var up0: Vector2 = b["up"]
				_evolve(b, st, roof, (b["T"] + b["L"]) / 2.0 + up0 + Vector2(0, -rh), (b["R"] + b["B"]) / 2.0 + up0 + Vector2(0, -rh))
				if st >= 3:     # zweite Fensterreihe ab Evolution 3
					_window(b["L"], b["B"], 0.35, h * 0.82, warm)
					_window(b["L"], b["B"], 0.65, h * 0.82, warm)
					_window(b["B"], b["R"], 0.5, h * 0.82, warm)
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

	## Die Gruft: alter, gemauerter Eingang – schwere Steinblöcke, Zinnen, ein Torbogen
	## mit Stufen hinab ins rote Glühen, Fackeln links und rechts, Totenkopf im Schlussstein.
	func _crypt(g: Vector2, w: float, d: float, h: float, stone: Color) -> void:
		var ink := Color("1a1c2c")
		var T := iso(g)
		var R := iso(g + Vector2(w, 0))
		var B := iso(g + Vector2(w, d))
		var L := iso(g + Vector2(0, d))
		var up := Vector2(0, -h)
		# Sockel (eine Stufe breiter)
		var s0 := iso(g + Vector2(-0.25, d + 0.25))
		var s1 := iso(g + Vector2(w + 0.25, d + 0.25))
		var s2 := iso(g + Vector2(w + 0.25, -0.25))
		draw_colored_polygon(PackedVector2Array([s0, s1, s1 + Vector2(0, -3), s0 + Vector2(0, -3)]), stone.darkened(0.45))
		draw_colored_polygon(PackedVector2Array([s1, s2, s2 + Vector2(0, -3), s1 + Vector2(0, -3)]), stone.darkened(0.3))
		# Wände
		var left := PackedVector2Array([L, B, B + up, L + up])
		var right := PackedVector2Array([B, R, R + up, B + up])
		draw_colored_polygon(left, stone.darkened(0.22))
		draw_colored_polygon(right, stone.darkened(0.05))
		# Quadermauerwerk: Lagerfugen + versetzte Stoßfugen
		var rows := int(h / 4.0)
		for k in rows:
			var y0 := float(k) * 4.0 + 3.0
			draw_line(L + Vector2(0, -y0), B + Vector2(0, -y0), stone.darkened(0.5), 1.0)
			draw_line(B + Vector2(0, -y0), R + Vector2(0, -y0), stone.darkened(0.32), 1.0)
			var off := 0.5 if k % 2 == 0 else 0.0
			for f in range(0, 6):
				var ff := (float(f) + off) / 6.0
				if ff <= 0.02 or ff >= 0.98:
					continue
				var pl := L.lerp(B, ff) + Vector2(0, -y0)
				draw_line(pl, pl + Vector2(0, -3), stone.darkened(0.5), 1.0)
				var pr := B.lerp(R, ff) + Vector2(0, -y0)
				draw_line(pr, pr + Vector2(0, -3), stone.darkened(0.32), 1.0)
		# Moos und Risse
		for k in 5:
			var f := 0.1 + 0.19 * k
			var pm := L.lerp(B, f) + Vector2(0, -1)
			draw_rect(Rect2(pm.round(), Vector2(2, 1)), Color("38b764", 0.8))
		draw_line(B.lerp(R, 0.7) + Vector2(0, -h + 1), B.lerp(R, 0.62) + Vector2(0, -h * 0.5), ink, 1.0)
		# Dachfläche + Zinnen
		draw_colored_polygon(PackedVector2Array([T + up, R + up, B + up, L + up]), stone.darkened(0.12))
		# Grasbüschel und Platten auf dem flachen Steindach
		for k in 7:
			var q := iso(g + Vector2(w * (0.2 + 0.1 * k), d * (0.75 - 0.08 * k))) + up
			draw_rect(Rect2(q.round(), Vector2(2, 1)), Color("38b764") if k % 2 == 0 else stone.darkened(0.3))
		for e in [[L, B], [B, R]]:
			var a: Vector2 = e[0]
			var bb: Vector2 = e[1]
			for k in 6:
				if k % 2 == 1:
					continue
				var p0 := a.lerp(bb, float(k) / 6.0) + up
				var p1 := a.lerp(bb, float(k + 1) / 6.0) + up
				draw_colored_polygon(PackedVector2Array([p0, p1, p1 + Vector2(0, -3), p0 + Vector2(0, -3)]), stone.lightened(0.05))
				draw_line(p0 + Vector2(0, -3), p1 + Vector2(0, -3), ink, 1.0)
		draw_polyline(PackedVector2Array([L + up, L, B, R, R + up]), ink, 1.0)
		draw_line(B, B + up, ink, 1.0)
		# Torbogen auf der Vorderseite (L→B), Stufen hinab ins Dunkel
		var pulse := 0.7 + 0.3 * sin(t * 3.0)
		var arch := PackedVector2Array()
		var a0 := 0.3
		var a1 := 0.7
		var ah := h * 0.55
		var bump := h * 0.25
		arch.append(L.lerp(B, a0))
		for k in 9:
			var f := a0 + (a1 - a0) * float(k) / 8.0
			var u := (f - 0.5) / ((a1 - a0) / 2.0)
			arch.append(L.lerp(B, f) + Vector2(0, -(ah + bump * sqrt(maxf(0.0, 1.0 - u * u)))))
		arch.append(L.lerp(B, a1))
		# Rahmen aus hellerem Stein
		var frame := PackedVector2Array()
		for q in arch:
			frame.append(q)
		draw_polyline(frame, stone.lightened(0.25), 3.0)
		draw_colored_polygon(arch, Color("0b0a12"))
		for k in 4:
			var f0 := a0 + 0.03 * (k + 1)
			var f1 := a1 - 0.03 * (k + 1)
			var yy := -2.0 - float(k) * 2.0
			var col := Color("b13e53").lerp(Color("0b0a12"), float(k) / 4.0) * pulse
			col.a = 1.0
			draw_line(L.lerp(B, f0) + Vector2(0, yy), L.lerp(B, f1) + Vector2(0, yy), col, 1.0)
		draw_polyline(arch, ink, 1.0)
		# Schlussstein mit Totenkopf
		var ks := L.lerp(B, 0.5) + Vector2(0, -(ah + bump) - 3)
		draw_rect(Rect2(ks.round() + Vector2(-2, -1), Vector2(5, 4)), Color("f4f4f4"))
		draw_rect(Rect2(ks.round() + Vector2(-1, 0), Vector2(1, 1)), ink)
		draw_rect(Rect2(ks.round() + Vector2(1, 0), Vector2(1, 1)), ink)
		# Fackeln an der Wand
		for f in [0.14, 0.86]:
			var tp := L.lerp(B, f) + Vector2(0, -h * 0.5)
			draw_rect(Rect2(tp.round() + Vector2(0, 0), Vector2(1, 4)), Color("4a3328"))
			draw_rect(Rect2(tp.round() + Vector2(-1, 0), Vector2(3, 1)), ink)
			var fl := 1.0 if fmod(t * 8.0 + f * 5.0, 1.0) < 0.5 else 0.0
			draw_rect(Rect2(tp.round() + Vector2(-1, -3 - fl), Vector2(3, 3 + fl)), Color("ef7d57"))
			draw_rect(Rect2(tp.round() + Vector2(0, -2 - fl), Vector2(1, 2)), Color("ffcd75"))
		# Steinhaufen davor
		var rb := L.lerp(B, 0.92) + Vector2(2, 3)
		draw_rect(Rect2(rb.round(), Vector2(3, 2)), stone.darkened(0.3))
		draw_rect(Rect2(rb.round() + Vector2(-2, 1), Vector2(2, 2)), stone.darkened(0.45))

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
		for g in TownGround.LANTERNS:
			_l(scene.iso(g) + Vector2(0, -16), 22.0, Color("ffcd75"), 0.35 * (0.85 + 0.15 * sin(t * 9.0 + g.x)))
		for id in LAYOUT.keys():
			if not scene.unlocked(id):
				continue
			var Ly: Dictionary = LAYOUT[id]
			var c := scene.iso(Ly["g"] + Vector2(Ly["w"], Ly["d"]) / 2.0)
			# Legendäre Gebäude (Evolution 5) leuchten golden
			if id != "crypt" and Defs.building_stage(id, Game.building_level(id)) >= 5:
				_l(c + Vector2(0, -scene.bh(id) * 0.6), 40.0, Color("ffcd75"), 0.28 * (0.85 + 0.15 * sin(t * 2.0)))
			match id:
				"crypt":
					var Lc := scene.iso(Ly["g"] + Vector2(Ly["w"] * 0.5, Ly["d"]))
					_l(Lc + Vector2(0, -4), 34.0, Color("b13e53"), 0.5 * (0.7 + 0.3 * sin(t * 3.0)))
					for f in [0.14, 0.86]:
						var tp := scene.iso(Ly["g"] + Vector2(Ly["w"] * f, Ly["d"])) + Vector2(0, -11)
						_l(tp, 16.0, Color("ef7d57"), 0.55 * (0.8 + 0.2 * sin(t * 13.0 + f * 9.0)))
				"temple":
					_l(c + Vector2(0, -scene.bh(id) - 18), 26.0, Color("41a6f6"), 0.5)
				"forge":
					_l(c + Vector2(-6, -2), 24.0, Color("ef7d57"), 0.4 * (0.8 + 0.2 * sin(t * 11.0)))
				_:
					_l(c + Vector2(0, -6), 20.0, Color("ffcd75"), 0.18)
		_l(scene.iso(CENTER), 16.0, Color("73eff7"), 0.25)


## Landschaft rund ums Dorf: Wiesen, Wald, Fluss mit Brücke, Felder, Wege, Friedhof.
## Wird nur neu gezeichnet, wenn sich die Größe ändert (spart Leistung).
class TownGround extends Node2D:
	var scene: TownScene
	const LANTERNS := [Vector2(5, 5), Vector2(9, 5), Vector2(5, 9), Vector2(9, 9), Vector2(3, 5.2)]

	func _ready() -> void:
		get_viewport().size_changed.connect(queue_redraw)

	func _h(x: int, y: int) -> int:
		var h := (x * 374761393 + y * 668265263) & 0x7fffffff
		h = (h ^ (h >> 13)) * 1274126177
		return (h ^ (h >> 16)) & 0x7fffffff

	func kind(gx: int, gy: int) -> String:
		if gx >= -8 and gx <= -7:
			return "bridge" if gy == 6 or gy == 7 else "water"
		if gx >= -1 and gx <= GRID and gy >= -1 and gy <= GRID:
			if gx >= 5 and gx <= 8 and gy >= 5 and gy <= 8:
				return "plaza"
			if (gx >= 6 and gx <= 7) or (gy >= 6 and gy <= 7):
				return "road"
			# Pfad von der Gruft hinunter zur Straße
			if gx >= 2 and gx <= 3 and gy >= 4 and gy <= 5:
				return "road"
			if gx >= 0 and gx <= 4 and gy >= 0 and gy <= 4:
				return "grave"
			return "green"
		if (gx >= 6 and gx <= 7 and gy > -16) or (gy >= 6 and gy <= 7 and gx < 0):
			return "road"
		if gx >= 16 and gx <= 21 and gy >= 0 and gy <= 4:
			return "field"
		if gx >= 0 and gx <= 4 and gy >= 16 and gy <= 20:
			return "field2"
		return "wild"

	func _draw() -> void:
		# Ganze Landkarte einmal zeichnen (die Welt wird nur verschoben)
		var lo := scene.iso(Vector2(-3, -3)) + Vector2(0, -360)
		var hi := scene.iso(Vector2(GRID + 3, GRID + 3)) + Vector2(0, 320)
		var lx := scene.iso(Vector2(-3, GRID + 3)).x - 300.0
		var rx := scene.iso(Vector2(GRID + 3, -3)).x + 300.0
		var tiles: Array = []
		for gy in range(-30, 46):
			for gx in range(-30, 46):
				var c := scene.iso(Vector2(gx + 0.5, gy + 0.5))
				if c.x < lx or c.x > rx or c.y < lo.y or c.y > hi.y:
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
		for gy in range(-30, 46):
			for edge in [-8, -6]:
				var a := scene.iso(Vector2(edge, gy))
				var b := scene.iso(Vector2(edge, gy + 1))
				if a.y > lo.y and a.y < hi.y:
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
				var near := gx >= -2 and gx <= GRID + 2 and gy >= -3 and gy <= GRID + 1
				var dense := 2 if absi(gx - 7) + absi(gy - 7) > 15 else 4
				if not near and h % dense == 0:
					if h % 3 == 0:
						_pine(m + Vector2(float(h % 5) - 2.0, 0))
					else:
						_tree(m + Vector2(float(h % 5) - 2.0, 0), h)
				elif not near and h % 13 == 1:
					_rock(m)
			elif k == "grave" and h % 2 == 0 and not (gx >= 1 and gx <= 3 and gy >= 1 and gy <= 3):
				_tomb(m, h)
		# Friedhofszaun (mit Tor zum Pfad)
		var fz := [[Vector2(-0.2, 5), Vector2(2, 5)], [Vector2(4, 5), Vector2(5, 5)], [Vector2(5, 5), Vector2(5, -0.2)]]
		for seg in fz:
			var a: Vector2 = seg[0]
			var b: Vector2 = seg[1]
			var n := int(a.distance_to(b) * 4.0)
			for j in n + 1:
				var p := scene.iso(a.lerp(b, float(j) / maxf(1.0, n)))
				draw_rect(Rect2(p + Vector2(0, -5), Vector2(1, 5)), Color("1a1c2c"))
			draw_line(scene.iso(a) + Vector2(0, -4), scene.iso(b) + Vector2(0, -4), Color("1a1c2c"), 1.0)
		# Torpfosten
		for g in [Vector2(2, 5), Vector2(4, 5)]:
			var p := scene.iso(g)
			draw_rect(Rect2(p + Vector2(-1, -9), Vector2(3, 9)), Color("566c86"))
			draw_rect(Rect2(p + Vector2(-1, -10), Vector2(3, 1)), Color("1a1c2c"))
		# Laternen am Platz und am Friedhofstor
		for g in LANTERNS:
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
