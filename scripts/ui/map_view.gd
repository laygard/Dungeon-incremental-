class_name MapView
extends Control
## Draufsicht einer Etage im Pixel-Stil: Räume + Gänge mit Steinwänden, Nebel über
## Unentdecktem, Licht um die Party. Die vier Helden laufen als Kette hintereinander.

signal room_tapped(index: int)
signal arrived(index: int)

const PX := 4
const SPEED := 360.0
const GAP := 40.0                     # Abstand der Helden in der Kette
const ZOOM := 2.5                     # Karte ist größer als der Ausschnitt → Kamera folgt der Party

var m: Dictionary
var accent := Color("b13e53")
var dtheme := DungeonTheme.make(0, "none")   # Farben/Deko je Dungeon-Art (Eis, Feuer, Gift …)
var walking := false
var _img_tex: ImageTexture
var _img_size := Vector2.ZERO
var _figs: Array = []                 # Figure je lebendem Helden (Anführer zuerst)
var _trail: PackedVector2Array = []   # bisherige Positionen des Anführers (neueste zuletzt)
var _route: PackedVector2Array = []
var _route_i := 0
var _target := -1
var _light: GradientTexture2D
var _enemy_shape := "skeleton"
var _boss_shape := "boss_crown"
var _first := true
var _fig_ids: Array = []              # Helden-ID je Figur
var battle := {}                      # Combat.Unit -> Figure (während eines Auto-Kampfs)
var _enemy_figs: Array = []
var in_battle := false
var choices: Array = []               # Räume, die nach dem aktuellen Raum zur Wahl stehen
var _pulse := 0.0
var element := "none"
var _time := 0.0
var _reveal := {}                     # Raumindex -> Startzeit des Aufdeck-Effekts
var _glow_layer: Control
var _shots: Array = []                # Geschosse im Auto-Kampf: {a, b, t, col}
var _space := 0.0                     # Abstand der Helden in der Reihe (0 = GAP)
var transposed := false               # Hochformat: Karte gedreht (Spalten ↔ Zeilen)
const RANGED := {"lamp_kobold": Color("ffcd75"), "bone_archer": Color("f4f4f4"), "leech_priest": Color("a7f070"), "bell_ringer": Color("ffcd75"), "smelter": Color("ef7d57"), "pawnbroker": Color("ffcd75"), "kaleidoscope": Color("73eff7"), "maw_preacher": Color("b13e53"), "myconid": Color("a7f070"), "herald": Color("b06cd6"), "collector": Color("ffcd75"), "shaman_sewer": Color("a7f070"), "monk_censer": Color("ef7d57"), "prism": Color("73eff7"), "spitter": Color("a7f070"), "wraith_crypt": Color("c2c3c7"), "mage": Color("ef7d57"), "ranger": Color("f4f4f4"), "necro": Color("a7f070"), "bard": Color("73eff7"), "cleric": Color("ffcd75"), "gambler": Color("ffcd75"), "cultist": Color("b13e53"), "plague": Color("a7f070"), "boss_crown": Color("b13e53"), "witch_ice": Color("73eff7"), "pyro": Color("ef7d57"), "witch_bog": Color("a7f070"), "choir": Color("73eff7"), "alchemist": Color("a7f070"), "foreman": Color("ef7d57"), "banker": Color("ffcd75"), "witch_mirror": Color("c9a0ef"), "lasher": Color("b13e53"), "hunter": Color("c2c3c7"), "shaman": Color("73eff7"), "druid": Color("a7f070")}

func setup(map: Dictionary, acc: Color, enemy_shape: String, boss_shape: String) -> void:
	m = map
	accent = acc
	_enemy_shape = enemy_shape
	_boss_shape = boss_shape

func _ready() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.72))
	g.add_point(0.22, Color(0, 0, 0, 0))
	_light = GradientTexture2D.new()
	_light.gradient = g
	_light.fill = GradientTexture2D.FILL_RADIAL
	_light.fill_from = Vector2(0.5, 0.5)
	_light.fill_to = Vector2(1.0, 0.5)
	_light.width = 256
	_light.height = 256
	resized.connect(_on_resized)
	_glow_layer = GlowLayer.new()
	_glow_layer.map = self
	_glow_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_glow_layer)
	# Größe sofort beim Layout setzen – sonst bleibt der erste Frame nach jedem Raum schwarz.
	var vp := get_parent() as Control
	if vp:
		vp.resized.connect(func(): _follow(0.0, true))
		_follow.call_deferred(0.0, true)

## Stimmung je Element: Dunkelheit leicht eingefärbt.
func set_element(el: String) -> void:
	element = el
	var tint := FX.mood(el).darkened(0.85)
	_light.gradient.set_color(1, Color(tint.r * 0.4, tint.g * 0.4, tint.b * 0.4, 0.78))

func add_hero(hid: String, shape: String, acc: Color) -> void:
	var f := HeroArt.make(shape, acc, 64)
	if Game.data["heroes"].has(hid):
		f.evo = Game.hero_evo(hid)
		f.evo_col = HeroArt.EVO_COLS[f.evo]
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.size = Vector2(64, 64)
	add_child(f)
	_figs.append(f)
	_fig_ids.append(hid)

# --- Auto-Kampf im Raum ------------------------------------------------------------
func start_battle(c: Combat) -> void:
	in_battle = true
	battle.clear()
	var bs := battle_fig_size()
	for u in c.heroes:
		var k := _fig_ids.find(u.id)
		if k >= 0:
			battle[u] = _figs[k]
			_figs[k].size = Vector2(bs, bs)
	for u in c.enemies:
		var fs := bs + 16.0 if u.boss else bs
		var f := HeroArt.make(u.shape, u.accent, fs)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.size = Vector2(fs, fs)
		f.flip = true
		add_child(f)
		_enemy_figs.append(f)
		battle[u] = f
		f.position = battle_pos(u) + Vector2(40, 0)
		f.modulate.a = 0.0
		f.create_tween().tween_property(f, "modulate:a", 1.0, 0.3)
	layout_battle(true)

## Figurengröße im Raumkampf: so, dass beide Reihen (4 Figuren nebeneinander) in den Raum passen.
func battle_fig_size() -> float:
	var rr := room_rect(int(m["pos"]))
	var s := minf(rr.size.x / 4.4, rr.size.y * 0.44)
	return clampf(floor(s / 16.0) * 16.0, 32.0, 64.0)

func battle_pos(u: Combat.Unit) -> Vector2:
	var rr := room_rect(int(m["pos"]))
	var front := u.slot < 2
	var lane := u.slot % 2
	var odd := room_shape(int(m["pos"])) != 0
	var fx := (0.38 if front else 0.15) + (0.05 if odd else 0.0)
	if not u.is_hero:
		fx = 1.0 - fx
	var f: Figure = battle[u]
	var feet := Vector2(rr.position.x + rr.size.x * fx, rr.position.y + rr.size.y * ((0.52 if lane == 0 else 0.82) if odd else (0.50 if lane == 0 else 0.94)))
	# vollständig im Raum halten
	feet.x = clampf(feet.x, rr.position.x + f.size.x / 2.0, rr.end.x - f.size.x / 2.0)
	feet.y = clampf(feet.y, rr.position.y + f.size.y - 6.0, rr.end.y)
	return (feet - Vector2(f.size.x / 2.0, f.size.y)).round()

var _btw := {}                         # Figure -> laufender Positions-Tween
func layout_battle(animated := false) -> void:
	for u in battle.keys():
		var f: Figure = battle[u]
		f.z_index = _zy(battle_pos(u).y + f.size.y)
		if u.is_hero:
			f.flip = false
		if _btw.has(f) and is_instance_valid(_btw[f]):
			_btw[f].kill()
		if animated:
			_btw[f] = f.create_tween()
			_btw[f].tween_property(f, "position", battle_pos(u), 0.25)
		else:
			f.position = battle_pos(u)

func play_events(evs: Array) -> void:
	var actor: Combat.Unit = null
	var shots := 0
	for e in evs:
		var u: Combat.Unit = e["unit"]
		if u == null or not battle.has(u):
			continue
		var f: Figure = battle[u]
		match e["kind"]:
			"ability", "enemy_act":
				actor = u
				if not RANGED.has(u.shape):
					f.lunge()
			"dmg":
				if actor != null and actor.is_hero != u.is_hero and RANGED.has(actor.shape) and battle.has(actor) and shots < 4:
					var af: Figure = battle[actor]
					_shots.append({"a": af.position + af.size * Vector2(0.5, 0.45), "b": f.position + f.size * Vector2(0.5, 0.45), "t": -0.06 * shots, "col": RANGED[actor.shape], "arrow": actor.shape == "ranger"})
					shots += 1
				f.hit()
				_pop(f, "-" + Fmt.num(e["amount"]), UIKit.RED if not u.is_hero else UIKit.ORANGE, 24 if e.get("crit", false) else 18)
			"dot":
				_pop(f, "-" + Fmt.num(e["amount"]), UIKit.LIME if e["text"] == "ST_POISON" else UIKit.ORANGE, 16)
			"heal":
				_pop(f, "+" + Fmt.num(e["amount"]), UIKit.GREEN, 18)
			"block":
				_pop(f, "+" + Fmt.num(e["amount"]), UIKit.BLUE, 16)
			"blocked":
				_pop(f, TranslationServer.translate("TXT_BLOCKED"), UIKit.BLUE, 15)
			"gold":
				var ga := float(e["amount"])
				_pop(f, ("+" if ga >= 0.0 else "-") + Fmt.num(absf(ga)), UIKit.GOLD if ga >= 0.0 else UIKit.ORANGE, 18)
			"death":
				f.set_dead(true)
			"swap":
				layout_battle(true)
			"text":
				if e["text"] == "TXT_REVIVE":
					f.set_dead(false)
				elif e["text"] == "TXT_FLED":
					_pop(f, TranslationServer.translate("TXT_FLED"), UIKit.ORANGE, 16)
	queue_redraw()

func _pop(f: Control, text: String, col: Color, fs: int) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UIKit.pixel_font())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	l.z_index = 900
	add_child(l)
	l.position = f.position + Vector2(f.size.x / 2.0 - 16 + randf_range(-10, 10), -14)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 36, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.35)
	tw.tween_callback(l.queue_free)

func end_battle() -> void:
	_shots.clear()
	for f in _figs:
		f.size = Vector2(64, 64)
	for f in _enemy_figs:
		f.queue_free()
	_enemy_figs.clear()
	battle.clear()
	in_battle = false
	queue_redraw()

# --- Geometrie --------------------------------------------------------------------
## Höhe des Anführers im sichtbaren Ausschnitt.
func party_screen_y() -> float:
	if _trail.is_empty():
		return 0.0
	return position.y + _trail[_trail.size() - 1].y

func dims() -> Vector2i:
	var d := Vector2i(int(m.get("cols", FloorMap.COLS)), int(m.get("rows", FloorMap.ROWS)))
	return Vector2i(d.y, d.x) if transposed else d

## Rasterzelle eines Raums in Bildschirm-Ausrichtung.
func _cell(i: int) -> Vector2i:
	var c := FloorMap.cell_of(m, i)
	return Vector2i(c.y, c.x) if transposed else c

func cell_size() -> Vector2:
	var d := dims()
	return Vector2(size.x / d.x, size.y / d.y)

## Räume sind nicht starr im Raster: leicht versetzt und unterschiedlich groß (fest je Raum).
func _room_hash(i: int) -> int:
	var c := FloorMap.cell_of(m, i)
	return _hash(c.x * 13 + 3 + int(m["rooms"][i].get("look", 0)) * 5, c.y * 29 + 7)

func _jitter(i: int) -> Vector2:
	var h := _room_hash(i)
	# große Räume wackeln weniger, damit sie Nachbarn nicht berühren
	var free := (Vector2.ONE - _room_scale(i)) / 0.38
	return Vector2((float(h % 15) - 7.0) / 7.0 * 0.07 * minf(free.x, 1.0), (float((h / 15) % 13) - 6.0) / 6.0 * 0.06 * minf(free.y, 1.0))

## Größenklasse: 0 klein, 1 mittel, 2 groß (Kampfräume nie klein, Boss immer groß).
func room_size_class(i: int) -> int:
	var t := String(m["rooms"][i]["t"])
	if t == "boss":
		return 2
	var k: int = [0, 1, 1, 2, 0, 2, 1][(_room_hash(i) / 31) % 7]
	if FloorMap.BLOCKING.has(t) or i == 0:
		k = maxi(k, 1)
	return k

const _SIZE_BASE := [0.5, 0.6, 0.72]
const _SIZE_SPAN := [0.06, 0.08, 0.08]
func _room_scale(i: int) -> Vector2:
	var h := _room_hash(i) / 195
	var k := room_size_class(i)
	var b: float = _SIZE_BASE[k]
	var sp: float = _SIZE_SPAN[k]
	return Vector2(b + float(h % 9) / 8.0 * sp, b - 0.02 + float((h / 9) % 9) / 8.0 * sp)

## Raumform: 0 Rechteck, 1 Oval, 2 Achteck, 3 Kreuz, 4/5 L-Form, 6 umgedrehtes T, 7 abgerundet.
func room_shape(i: int) -> int:
	if i == 0:
		return 7
	if String(m["rooms"][i]["t"]) == "boss":
		return 2
	return [0, 1, 2, 3, 4, 5, 6, 7, 1, 2][(_room_hash(i) / 7) % 10]

## Liegt der Punkt (u, v ∈ 0..1 relativ zur Raumfläche) im Boden der Form?
static func in_shape(shape: int, u: float, v: float) -> bool:
	match shape:
		1:
			return pow(u * 2.0 - 1.0, 2) + pow(v * 2.0 - 1.0, 2) <= 1.04
		2:
			return absf(u - 0.5) + absf(v - 0.5) <= 0.78
		3:
			return (v >= 0.26 and v <= 0.9) or (u >= 0.3 and u <= 0.7)
		4:
			return not (u < 0.42 and v < 0.42)
		5:
			return not (u > 0.58 and v < 0.42)
		6:
			return v >= 0.42 or (u >= 0.3 and u <= 0.7)
		7:
			var cu := clampf(u, 0.2, 0.8)
			var cv := clampf(v, 0.2, 0.8)
			return Vector2((u - cu) / 0.2, (v - cv) / 0.2).length() <= 1.0
	return true

## Oberste Bodenkante der Form bei u (0..1 der Raumhöhe).
func _shape_top(i: int, u: float) -> float:
	var sh := room_shape(i)
	var v := 0.0
	while v < 1.0 and not in_shape(sh, u, v):
		v += 0.02
	return v

func room_center(i: int) -> Vector2:
	var c := Vector2(_cell(i)) + Vector2(0.5, 0.5) + _jitter(i)
	var cs := cell_size()
	return Vector2(floor(c.x * cs.x / PX) * PX, floor(c.y * cs.y / PX) * PX + 8)

func room_rect(i: int) -> Rect2:
	var cs := cell_size()
	var sc := (_room_scale(i) + (Vector2(0.06, 0.0) if transposed else Vector2.ZERO)).min(Vector2(0.92, 0.92))
	var rs := Vector2(floor(cs.x * sc.x / PX) * PX, floor(cs.y * sc.y / PX) * PX)
	var r := Rect2(room_center(i) - rs / 2.0 - Vector2(0, 8), rs)
	var t := String(m["rooms"][i]["t"])
	if t == "boss":
		r = _grow_into_free(i, r, 0.6, 0.55)
	elif FloorMap.BLOCKING.has(t):
		r = _grow_into_free(i, r, 0.28, 0.26)
	return r

## Kampf- und Bossräume breiten sich in freie Nachbarzellen aus (Platz für alle Figuren).
## Normale Kampfräume höchstens 0,28 Zellen je Seite – zwei Räume treffen sich so nie.
func _grow_into_free(i: int, r: Rect2, fx: float, fy: float) -> Rect2:
	var cs := cell_size()
	var d := dims()
	var occ := {}
	for k in m["rooms"].size():
		occ[_cell(k)] = true
	var c := _cell(i)
	var free := func(v: Vector2i) -> bool:
		return v.x >= 0 and v.y >= 0 and v.x < d.x and v.y < d.y and not occ.has(v)
	var gx: float = floor(cs.x * fx / PX) * PX
	var gy: float = floor(cs.y * fy / PX) * PX
	var left: bool = free.call(c + Vector2i(-1, 0))
	var right: bool = free.call(c + Vector2i(1, 0))
	if left:
		r.position.x -= gx
		r.size.x += gx
	if right:
		r.size.x += gx
	for dy in [-1, 1]:
		var ok: bool = free.call(c + Vector2i(0, dy))
		if left:
			ok = ok and free.call(c + Vector2i(-1, dy))
		if right:
			ok = ok and free.call(c + Vector2i(1, dy))
		if ok:
			if dy < 0:
				r.position.y -= gy
			r.size.y += gy
	return r

## Knickpunkte des Gangs zwischen zwei Nachbarräumen (Bildschirmkoordinaten).
func corridor_corners(a: int, b: int) -> Array:
	var ca := room_center(a)
	var cb := room_center(b)
	var horiz := _cell(a).y == _cell(b).y
	if horiz:
		var mx: float = floor((ca.x + cb.x) / 2.0 / PX) * PX
		return [Vector2(mx, ca.y), Vector2(mx, cb.y)]
	var my: float = floor((ca.y + cb.y) / 2.0 / PX) * PX
	return [Vector2(ca.x, my), Vector2(cb.x, my)]

func _on_resized() -> void:
	_img_tex = null
	if in_battle:
		layout_battle(false)
	elif not walking:
		place_party_idle()
		_first = true
	queue_redraw()

## Party in einer Reihe im aktuellen Raum aufstellen (Blick nach rechts).
func place_party_idle() -> void:
	if m.is_empty() or size.x < 10:
		return
	var i := int(m["pos"])
	var c := room_center(i)
	# Reihe mittig im Raum; in schmalen Räumen rücken die Helden zusammen
	var n := maxi(1, _figs.size())
	_space = minf(GAP, room_rect(i).size.x * 0.8 / float(n))
	var lead := c + Vector2(_space * float(n - 1) / 2.0, 0)
	_trail = PackedVector2Array()
	for k in range(_figs.size() + 1, -1, -1):
		_trail.append(lead - Vector2(_space * k, 0))
	_update_figs()

func rebuild() -> void:
	_img_tex = null
	queue_redraw()

# --- Laufen ------------------------------------------------------------------------
func set_choices(list: Array) -> void:
	choices = list
	queue_redraw()

func walk(path: Array) -> void:
	choices = []
	_space = 0.0
	_route = PackedVector2Array()
	for k in path.size():
		if k > 0:
			for p in corridor_corners(int(path[k - 1]), int(path[k])):
				_route.append(p)
		_route.append(room_center(int(path[k])))
	_route_i = 1
	_target = int(path[path.size() - 1])
	walking = true

## Kamera: Karte im (beschneidenden) Elternteil verschieben, Party bleibt mittig.
func _follow(delta: float, snap := false) -> void:
	var vp := get_parent() as Control
	if vp == null or vp.size.x < 10:
		return
	# Zellen etwa gleich groß wie im Querformat – im Hochformat wird einfach mehr gescrollt
	var cell := maxf(vp.size.x, vp.size.y) * ZOOM / float(FloorMap.COLS)
	if transposed:
		# Hochformat: 3 Spalten füllen die Breite, die Kamera folgt nach unten
		# Hochformat: 3 Spalten etwas breiter als der Schirm, Zeilen höher → Platz für Gänge,
		# die Kamera folgt der Party nach unten
		cell = vp.size.x / float(dims().x) * 1.6
	var want := (Vector2(dims()) * Vector2(cell, cell * (1.3 if transposed else 0.92))).floor()
	if size != want:
		size = want
	if _trail.is_empty():
		return
	var lead := _trail[_trail.size() - 1]
	var target := vp.size / 2.0 - lead
	target.x = clampf(target.x, vp.size.x - size.x, 0.0) if size.x > vp.size.x else (vp.size.x - size.x) / 2.0
	target.y = clampf(target.y, vp.size.y - size.y, 0.0) if size.y > vp.size.y else (vp.size.y - size.y) / 2.0
	position = target if snap else position.lerp(target, minf(1.0, delta * 6.0))
	position = position.round()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	_glow_layer.queue_redraw()
	_follow(delta, _first)
	_first = false
	if not choices.is_empty():
		_pulse += delta
		queue_redraw()
	if in_battle:
		for sh in _shots:
			sh["t"] += delta * 3.2
		_shots = _shots.filter(func(sh): return sh["t"] < 1.0)
		queue_redraw()
	if not walking:
		return
	var lead := _trail[_trail.size() - 1]
	var step := SPEED * delta
	while step > 0.0 and _route_i < _route.size():
		var goal := _route[_route_i]
		var d := lead.distance_to(goal)
		if d <= step:
			lead = goal
			step -= d
			_route_i += 1
		else:
			lead = lead + (goal - lead) / d * step
			step = 0.0
		_trail.append(lead)
	if _trail.size() > 400:
		_trail = _trail.slice(_trail.size() - 400)
	_update_figs()
	queue_redraw()
	if _route_i >= _route.size():
		walking = false
		arrived.emit(_target)

## Helden entlang der Spur verteilen: Anführer vorne, die anderen jeweils GAP dahinter.
func _update_figs() -> void:
	if _trail.is_empty():
		return
	for k in _figs.size():
		var p := _point_back((_space if _space > 0.0 else GAP) * k)
		var f: Figure = _figs[k]
		var np := p - Vector2(32, 54)
		if absf(np.x - f.position.x) > 0.5:
			f.flip = np.x < f.position.x
		f.position = np
		f.z_index = _zy(p.y)

## Tiefensortierung der Figuren in einem kleinen z-Bereich (0..600), damit Fenster
## über der Karte (Ereignisse, Auswahl, Dialoge) immer darüber liegen.
func _zy(y: float) -> int:
	return clampi(int(y / 4.0), 0, 600)

func _point_back(dist: float) -> Vector2:
	var i := _trail.size() - 1
	var p := _trail[i]
	var left := dist
	while i > 0 and left > 0.0:
		var q := _trail[i - 1]
		var d := p.distance_to(q)
		if d >= left:
			return p + (q - p) / maxf(d, 0.001) * left
		left -= d
		p = q
		i -= 1
	return p

func _gui_input(ev: InputEvent) -> void:
	var pressed: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT)
	if not pressed or walking:
		return
	var cs := cell_size()
	var c := Vector2i(int(ev.position.x / cs.x), int(ev.position.y / cs.y))
	if transposed:
		c = Vector2i(c.y, c.x)
	var i := FloorMap.room_at(m, c)
	if i >= 0 and m["rooms"][i]["seen"]:
		room_tapped.emit(i)
		accept_event()

# --- Licht & Stimmung -----------------------------------------------------------------
func _torch_spots(i: int) -> Array:
	var rr := room_rect(i)
	var out: Array = []
	for u in [0.25, 0.75]:
		out.append(Vector2(rr.position.x + rr.size.x * u, rr.position.y + rr.size.y * _shape_top(i, u) - 12))
	return out

func _flick(seed_f: float) -> float:
	return 0.82 + 0.1 * sin(_time * 11.0 + seed_f * 3.7) + 0.08 * sin(_time * 23.0 + seed_f * 1.3)

## Wandfackeln an der Rückwand eines Raums (Halter + flackernde Flamme).
func _draw_torches(i: int) -> void:
	var k := 0
	for p in _torch_spots(i):
		k += 1
		var f := _flick(float(i * 3 + k))
		draw_rect(Rect2((p + Vector2(-3, 2)).round(), Vector2(6, 12)), Color("4a3328"))
		draw_rect(Rect2((p + Vector2(-5, 0)).round(), Vector2(10, 4)), Color("8a5a3c"))
		var h := roundf(10.0 * f)
		draw_rect(Rect2((p + Vector2(-5, -h)).round(), Vector2(10, h)), dtheme["flame_out"])
		draw_rect(Rect2((p + Vector2(-3, -h * 0.7)).round(), Vector2(6, h * 0.7)), dtheme["flame_in"])
		draw_rect(Rect2((p + Vector2(-1, -h * 0.4)).round(), Vector2(2, h * 0.3)), dtheme["flame_core"])

## Lichtquellen (additiv) – vom GlowLayer aufgerufen.
func draw_glow(ci: Control) -> void:
	if m.is_empty():
		return
	var tex := FX.glow()
	var light := func(c: Vector2, r: float, col: Color, a: float) -> void:
		ci.draw_texture_rect(tex, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col.r * a, col.g * a, col.b * a, 1.0))
	for i in m["rooms"].size():
		var r: Dictionary = m["rooms"][i]
		if not r["seen"]:
			continue
		var k := 0
		for p in _torch_spots(i):
			k += 1
			var f := _flick(float(i * 3 + k))
			light.call(p + Vector2(0, -4), 26.0, dtheme["flame_in"], 0.55 * f)
			light.call(p + Vector2(0, 30), 110.0 * (0.95 + f * 0.05), dtheme["light"], 0.22 * f)
		# Themen-Licht im Raum: Lavaglut, Eisschimmer, Giftblasen
		var tc := room_center(i)
		var rs := room_rect(i).size
		match String(dtheme["deco"]):
			"lava":
				for k2 in 3:
					var hh := _hash(i * 7 + k2, k2 * 13)
					var lp := tc + Vector2(float(hh % 100) / 100.0 - 0.5, float((hh / 100) % 100) / 100.0 - 0.5) * rs * 0.7
					light.call(lp, 46.0, Color("ef7d57"), 0.32 * (0.7 + 0.3 * sin(_time * 2.0 + k2 + i)))
			"ice":
				light.call(tc, rs.x * 0.45, Color("73eff7"), 0.10 * (0.85 + 0.15 * sin(_time * 1.3 + i)))
			"glass":
				light.call(tc + Vector2(sin(_time * 0.7 + i) * rs.x * 0.25, 0), rs.x * 0.35, Color("c9a0ef"), 0.14)
			"flesh":
				light.call(tc, rs.x * 0.5, Color("b13e53"), 0.12 * (0.7 + 0.3 * sin(_time * 1.6 + i)))
			"flood":
				light.call(tc, rs.x * 0.5, Color("41a6f6"), 0.10 * (0.8 + 0.2 * sin(_time * 0.9 + i)))
			"ore":
				for k2 in 2:
					var hh := _hash(i * 3 + k2, k2 * 17)
					var lp := tc + Vector2(float(hh % 100) / 100.0 - 0.5, float((hh / 100) % 100) / 100.0 - 0.5) * rs * 0.7
					light.call(lp, 30.0, Color("ffcd75"), 0.25 * (0.7 + 0.3 * sin(_time * 2.5 + k2 + i)))
			"gold":
				for k2 in 3:
					var hh := _hash(i * 11 + k2, k2 * 7)
					var lp := tc + Vector2(float(hh % 100) / 100.0 - 0.5, float((hh / 100) % 100) / 100.0 - 0.5) * rs * 0.7
					light.call(lp, 26.0, Color("ffcd75"), 0.35 * maxf(0.0, sin(_time * 3.0 + k2 * 2.1 + i)))
				light.call(tc, rs.x * 0.5, Color("ffcd75"), 0.10)
			"slime":
				for k2 in 2:
					var hh := _hash(i * 5 + k2, k2 * 31)
					var lp := tc + Vector2(float(hh % 100) / 100.0 - 0.5, float((hh / 100) % 100) / 100.0 - 0.5) * rs * 0.6
					light.call(lp, 34.0, Color("a7f070"), 0.26 * (0.6 + 0.4 * sin(_time * 3.0 + k2 * 2.0 + i)))
		var c := room_center(i)
		var pulse := 0.75 + 0.25 * sin(_time * 2.2 + i)
		if int(r.get("look", 0)) == 6:
			light.call(c, room_rect(i).size.y * 0.5, Color("b13e53"), 0.22 * pulse)
		if r["done"] or not r.get("known", true):
			continue
		match String(r["t"]):
			"shrine":
				light.call(c, 120.0, Color("41a6f6"), 0.45 * pulse)
			"treasure", "coins":
				light.call(c, 90.0, Color("ffcd75"), 0.35 * pulse)
			"gamble":
				light.call(c, 100.0, Color("38b764"), 0.35 * pulse)
			"event":
				light.call(c, 100.0, Color("b06cd6"), 0.4 * pulse)
			"stairs":
				light.call(c, 130.0, Color("8a7bd6"), 0.5 * pulse)
			"boss", "elite":
				light.call(c, 140.0, Color("b13e53"), 0.4 * pulse)
	# Fackelschein um die Party
	if not _trail.is_empty():
		var lp := _trail[_trail.size() - 1]
		light.call(lp + Vector2(0, -20), 190.0, Color("ffcd75"), 0.16 * _flick(0.5))
	# Aufdeck-Effekt: Lichtring + Blitz
	for i in _reveal.keys():
		var t: float = _time - float(_reveal[i])
		if t > 1.0:
			continue
		var c := room_center(int(i))
		var col := _reveal_color(String(m["rooms"][int(i)]["t"]))
		light.call(c, 60.0 + t * 260.0, col, (1.0 - t) * 0.9)
		light.call(c, 80.0, Color.WHITE, maxf(0.0, 0.6 - t * 1.6))

func _reveal_color(t: String) -> Color:
	match t:
		"fight", "elite", "boss":
			return Color("b13e53")
		"treasure", "coins":
			return Color("ffcd75")
		"shrine":
			return Color("41a6f6")
		"gamble":
			return Color("38b764")
		"event":
			return Color("b06cd6")
	return Color("8a7bd6")

## Raum wird zum ersten Mal betreten: Licht flammt auf, Inhalt springt hervor.
func reveal(i: int) -> void:
	_reveal[i] = _time
	var r: Dictionary = m["rooms"][i]
	var t := String(r["t"])
	var key := "REVEAL_" + t.to_upper()
	var txt := TranslationServer.translate(key)
	if txt == key:
		return
	var l := Label.new()
	l.text = txt
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_override("font", UIKit.font_black())
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", _reveal_color(t).lightened(0.3))
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	l.z_index = 900
	add_child(l)
	l.reset_size()
	var c := room_center(i)
	l.pivot_offset = l.size / 2.0
	l.position = (c - l.size / 2.0 - Vector2(0, 70)).round()
	l.scale = Vector2(0.3, 0.3)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(0.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)

class GlowLayer extends Control:
	var map
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = FX.add_material()
		z_index = 800
	func _draw() -> void:
		map.draw_glow(self)

# --- Zeichnen ----------------------------------------------------------------------
func _draw() -> void:
	if m.is_empty() or size.x < 10 or size.y < 10:
		return
	if _img_tex == null or _img_size != size:
		_img_size = size
		_img_tex = _base_texture()
	draw_rect(Rect2(Vector2.ZERO, size), Color("0d0e17"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(PX, PX))
	_draw_visible(_img_tex)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Raum-Symbole
	var font := UIKit.font()
	for i in m["rooms"].size():
		var r: Dictionary = m["rooms"][i]
		if not r["seen"] or (in_battle and i == int(m["pos"])):
			continue
		var shape := _icon_for(r)
		var c := room_center(i)
		_draw_torches(i)
		if shape == "":
			continue
		var a := 0.35 if r["done"] else 1.0
		var tex := Figure.texture_for(shape, accent)
		var icon := 64.0 if r["t"] == "boss" else 48.0
		var flipped := ["fight", "elite", "boss"].has(r["t"])
		if flipped:
			draw_set_transform(Vector2(c.x * 2.0, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(tex, Rect2(c - Vector2(icon / 2.0, icon - 8), Vector2(icon, icon)), false, Color(1, 1, 1, a))
		if flipped:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if not r["done"]:
			var cap := TranslationServer.translate("DOOR_" + (String(r["t"]).to_upper() if r.get("known", true) else "UNKNOWN"))
			var col := UIKit.BONE
			match String(r["t"]):
				"elite", "boss":
					col = UIKit.RED
				"treasure", "coins":
					col = UIKit.GOLD
				"gamble":
					col = UIKit.GREEN
				"event":
					col = Color("c9a0ef")
				"shrine":
					col = UIKit.BLUE
				"stairs":
					col = UIKit.GOLD
			var tw := font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var tp := Vector2(c.x - tw / 2.0, c.y + 24)
			draw_string_outline(font, tp, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color("1a1c2c"))
			draw_string(font, tp, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
	# Schlepper / Händlerin wartet neben der Treppe
	var npc := String(m.get("npc", ""))
	if npc != "":
		for i in m["rooms"].size():
			var r: Dictionary = m["rooms"][i]
			if r["t"] != "stairs" or not r["seen"]:
				continue
			var c := room_center(i)
			var shape := "warden" if npc == "guide" else "gambler"
			var tint := UIKit.GOLD if npc == "guide" else UIKit.GREEN
			var bob := sin(_pulse * 3.0 + 1.0) * 2.0
			draw_texture_rect(Figure.texture_for(shape, tint), Rect2(c + Vector2(26, -50 + bob), Vector2(44, 44)), false)
			var cap := TranslationServer.translate("NPC_GUIDE_SHORT" if npc == "guide" else "NPC_MERCHANT_SHORT")
			var tw := font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var tp := Vector2(c.x + 48 - tw / 2.0, c.y - 54)
			draw_string_outline(font, tp, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color("1a1c2c"))
			draw_string(font, tp, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tint)
	# LP-Balken im Auto-Kampf
	for u in battle.keys():
		if not u.alive():
			continue
		var f: Figure = battle[u]
		var bw := f.size.x - 16.0
		var bp := f.position + Vector2(8, -6)
		draw_rect(Rect2(bp - Vector2(1, 1), Vector2(bw + 2, 7)), Color("1a1c2c"))
		draw_rect(Rect2(bp, Vector2(bw * clampf(u.hp / u.max_hp, 0.0, 1.0), 5)), UIKit.GREEN if u.is_hero else UIKit.RED)
		if u.block > 0.0:
			draw_rect(Rect2(bp + Vector2(0, -4), Vector2(bw, 2)), UIKit.BLUE)
	# Wahl des nächsten Raums: pulsierende Rahmen
	if not walking:
		for i in choices:
			var rr := room_rect(int(i)).grow(-6)
			var a := 0.45 + 0.45 * sin(_pulse * 5.0)
			draw_rect(rr, Color(UIKit.GOLD, a), false, 4.0)
			draw_rect(rr.grow(4), Color(UIKit.GOLD, a * 0.4), false, 2.0)
	# Geschosse (Feuerball / Pfeil) zwischen Fernkämpfer und Ziel
	for sh in _shots:
		var t: float = sh["t"]
		if t < 0.0:
			continue
		var a: Vector2 = sh["a"]
		var b: Vector2 = sh["b"]
		var p := a.lerp(b, t) - Vector2(0, sin(t * PI) * 18.0)
		var col: Color = sh["col"]
		var dir := signf(b.x - a.x)
		if sh["arrow"]:
			draw_rect(Rect2((p - Vector2(20 * dir if dir > 0 else 0, 2)).round(), Vector2(20, 4)), Color("8a5a3c"))
			draw_rect(Rect2((p - Vector2(4, 4)).round(), Vector2(8, 8)), Color("f4f4f4"))
		else:
			for k in 3:
				var s2 := 10.0 - k * 3.0
				var tp := p - Vector2(dir * (k + 1) * 9.0, 0)
				draw_rect(Rect2((tp - Vector2(s2, s2) / 2.0).round(), Vector2(s2, s2)), Color(col.r, col.g, col.b, 0.6 - k * 0.18))
			draw_rect(Rect2((p - Vector2(8, 8)).round(), Vector2(16, 16)), col)
			draw_rect(Rect2((p - Vector2(4, 4)).round(), Vector2(8, 8)), Color.WHITE)
	# Licht um die Party
	if not _trail.is_empty():
		var lp := _trail[_trail.size() - 1]
		var rad := maxf(get_parent().size.x, get_parent().size.y) * 1.1
		draw_texture_rect(_light, Rect2(lp - Vector2(rad, rad), Vector2(rad, rad) * 2.0), false)

func _icon_for(r: Dictionary) -> String:
	if not r.get("known", true) and not r["done"]:
		return "unknown"
	match String(r["t"]):
		"fight", "elite":
			return _enemy_shape if not r["done"] else "tomb"
		"boss":
			return _boss_shape if not r["done"] else "tomb"
		"treasure":
			return "chest"
		"shrine":
			return "shrine"
		"stairs":
			return "stairs"
		"gamble":
			return "dice"
		"event":
			return "event" if not r["done"] else ""
		"coins":
			return "coins" if not r["done"] else ""
	return ""

static func _hash(x: int, y: int) -> int:
	var n := x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return absi(n ^ (n >> 16))

## Statisches Kartenbild in Low-Res: Boden, Wände (Ziegelfront oben), Nebel.
## Bodenmuster je Raum-Stil.
func _floor_look(look: int, x: int, y: int, rr: Rect2i, c: Color, mortar: Color) -> Color:
	match look:
		1:  # Moos
			c = Color(c.r * 0.85, c.g * 1.1 + 0.03, c.b * 0.9)
			if _hash(x / 2, y / 2) % 7 == 0:
				c = Color("2f5a3a")
			if _hash(x, y) % 37 == 0:
				c = Color("38b764").darkened(0.3)
		2:  # Teppich mit Goldborte
			var cy := rr.position.y + rr.size.y / 2
			var half := maxi(2, rr.size.y / 5)
			if absi(y - cy) <= half and x > rr.position.x + 2 and x < rr.end.x - 3:
				c = Color("5d275d") if absi(y - cy) < half else Color("ef7d57").darkened(0.35)
				if absi(y - cy) < half and (x + y) % 6 == 0:
					c = Color("7a3570")
		3:  # Gebeine
			var h := _hash(x, y)
			if h % 41 == 0:
				c = Color("c2c3c7")
			elif h % 43 == 0:
				c = Color("94b0c2").darkened(0.2)
		4:  # Pfützen
			if _hash(x / 5, y / 3) % 4 == 0:
				c = Color("29366f")
				if _hash(x, y) % 9 == 0:
					c = Color("3b5dc9")
		5:  # Holzdielen
			c = Color("4a3328") if (y / 3) % 2 == 0 else Color("3e2b22")
			if y % 3 == 0 or (x + (y / 3) * 7) % 13 == 0:
				c = Color("2e2019")
		6:  # Ritualkreis
			c = Color("221f30") if c != mortar else Color("1a1726")
			var ctr := Vector2(rr.position) + Vector2(rr.size) / 2.0
			var rad := minf(rr.size.x, rr.size.y) * 0.32
			var d := Vector2(x, y).distance_to(ctr)
			if absf(d - rad) < 0.8 or absf(d - rad * 0.6) < 0.6:
				c = Color("b13e53").darkened(0.15)
	return c

## Boden je Dungeon-Thema: Eisflecken, Lavarisse, Giftpfützen, Abwasserrinnen, Gebeine.
func _theme_floor(deco: String, x: int, y: int, c: Color, mortar: Color) -> Color:
	match deco:
		"ice":
			var hp := _hash(x / 7, y / 5)
			if hp % 5 == 0:
				c = Color("6b8fb0") if (x + y) % 9 != 0 else Color("9fd6ea")
			elif _hash(x, y) % 29 == 0:
				c = Color("dfeef5")
		"lava":
			# Zickzack-Risse mit Glut
			var band := (x + _hash(x / 6, y / 6) % 4) % 23
			if band == 0 and _hash(x / 3, y / 9) % 3 == 0:
				c = Color("ef7d57") if y % 3 else Color("ffcd75")
			elif band == 1 and _hash(x / 3, y / 9) % 3 == 0:
				c = Color("b13e53")
			elif _hash(x, y) % 47 == 0:
				c = Color("5d275d")
		"slime":
			if _hash(x / 6, y / 4) % 6 == 0:
				c = Color("2a5d32") if _hash(x, y) % 5 else Color("a7f070")
			elif _hash(x, y) % 53 == 0:
				c = Color("38b764")
		"water":
			if _hash(x / 9, y / 2) % 9 == 0 and c != mortar:
				c = Color("29366f").lerp(Color("38b764"), 0.3)
				if _hash(x, y) % 11 == 0:
					c = Color("3b5dc9")
		"flood":
			if _hash(x / 8, y / 3) % 4 == 0 and c != mortar:
				c = c.lerp(Color("257179"), 0.6)
				if _hash(x, y) % 17 == 0:
					c = Color("73eff7")
		"ore":
			if _hash(x / 2, y / 2) % 43 == 0:
				c = Color("ffcd75") if _hash(x, y) % 2 else Color("ef7d57")
			elif _hash(x / 4, y / 4) % 19 == 0:
				c = Color("21180f")
		"rugs":
			# Teppichstreifen und verstreute Waren
			if (y / 3) % 11 == 0 and _hash(x / 12, y / 33) % 3 == 0:
				c = Color("8f1d21") if (x / 2) % 3 else Color("ffcd75")
			elif _hash(x, y) % 89 == 0:
				c = Color("b06cd6")
		"glass":
			if (x + y) % 19 == 0 and _hash(x / 8, y / 8) % 3 == 0:
				c = Color("dfe6ee")
			elif _hash(x / 5, y / 4) % 13 == 0:
				c = c.lerp(Color("c9a0ef"), 0.3)
		"flesh":
			if _hash(x / 3, y / 2) % 13 == 0:
				c = Color("b13e53").darkened(0.25)
			elif _hash(x, y) % 97 == 0:
				c = Color("ffcd75")
		"gold":
			var hg := _hash(x / 3, y / 3)
			if hg % 9 == 0:
				c = Color("ffcd75") if _hash(x, y) % 3 else Color("f4f4f4")
			elif hg % 9 == 1 and _hash(x, y) % 2 == 0:
				c = Color("ef7d57").lerp(Color("ffcd75"), 0.4)
		"bones":
			var h := _hash(x, y)
			if h % 211 == 0:
				c = Color("c2c3c7")
	return c

## Grundbild des ganzen Levels (alle Räume + Gänge, voll beleuchtet). Wird nur einmal je
## Level und Größe erzeugt und zwischengespeichert; Sichtbarkeit wird beim Zeichnen darübergelegt.
static var _base_cache := {}

func _base_key() -> String:
	var parts := PackedStringArray([str(Vector2i(size)), str(transposed), String(dtheme["id"])])
	for r in m["rooms"]:
		parts.append("%d,%d,%d,%s" % [int(r["x"]), int(r["y"]), int(r.get("look", 0)), String(r["t"]).left(2)])
	for l in m["links"]:
		parts.append("%d-%d" % [int(l[0]), int(l[1])])
	return ",".join(parts)

func _base_texture() -> ImageTexture:
	var key := _base_key()
	if _base_cache.has(key):
		return _base_cache[key]
	if _base_cache.size() > 3:
		_base_cache.clear()
	var tex := ImageTexture.create_from_image(_render())
	_base_cache[key] = tex
	return tex

func _render() -> Image:
	var W := int(ceil(size.x / PX))
	var H := int(ceil(size.y / PX))
	var walk := PackedByteArray()
	walk.resize(W * H)
	walk.fill(0)
	var rid := PackedInt32Array()         # Raumindex je Pixel (-1 = Gang/Wand)
	rid.resize(W * H)
	rid.fill(-1)
	var rects := {}
	var mark := func(rect: Rect2i, room: int) -> void:
		for y in range(maxi(0, rect.position.y), mini(H, rect.end.y)):
			for x in range(maxi(0, rect.position.x), mini(W, rect.end.x)):
				walk[y * W + x] = 1
				if room >= 0:
					rid[y * W + x] = room
	for l in m["links"]:
		for seg in _corridor_segments(int(l[0]), int(l[1])):
			mark.call(seg, -1)
	for i in m["rooms"].size():
		var rpx := _room_px(i)
		rects[i] = rpx
		var sh := room_shape(i)
		if sh == 0:
			mark.call(rpx, i)
			continue
		var sw := float(maxi(1, rpx.size.x - 1))
		var shh := float(maxi(1, rpx.size.y - 1))
		for y in range(maxi(0, rpx.position.y), mini(H, rpx.end.y)):
			for x in range(maxi(0, rpx.position.x), mini(W, rpx.end.x)):
				if in_shape(sh, float(x - rpx.position.x) / sw, float(y - rpx.position.y) / shh):
					walk[y * W + x] = 1
					rid[y * W + x] = i
	# Abstand zum nächsten Boden darunter (für Wandfronten) und Rand um den Boden
	var below := PackedByteArray()
	below.resize(W * H)
	below.fill(0)
	var rim := PackedByteArray()
	rim.resize(W * H)
	rim.fill(0)
	for x in W:
		var nearest := -100
		for y in range(H - 1, -1, -1):
			var idx := y * W + x
			if walk[idx] == 1:
				nearest = y
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var nx: int = x + dx
						var ny: int = y + dy
						if nx >= 0 and ny >= 0 and nx < W and ny < H:
							rim[ny * W + nx] = 1
			elif nearest >= 0 and nearest - y <= 5:
				below[idx] = nearest - y
	var data := PackedByteArray()
	data.resize(W * H * 4)
	var bg: Color = dtheme["bg"]
	var floor_a: Color = dtheme["floor_a"]
	var floor_b: Color = dtheme["floor_b"]
	var mortar: Color = dtheme["mortar"]
	var stone: Color = dtheme["stone"]
	var stone_hi: Color = dtheme["stone_hi"]
	var stone_dk: Color = dtheme["stone_dk"]
	var deco := String(dtheme["deco"])
	var books := [Color("b13e53"), Color("3b5dc9"), Color("38b764"), Color("ffcd75"), Color("5d275d"), Color("ef7d57")]
	for y in H:
		for x in W:
			var idx := y * W + x
			var c := bg
			if walk[idx] == 1:
				# Bodenplatten 6×6 versetzt
				var row := y / 6
				var bx := (x + (row % 2) * 3) / 6
				c = floor_a if _hash(bx, row) % 3 > 0 else floor_b
				if y % 6 == 0 or (x + (row % 2) * 3) % 6 == 0:
					c = mortar
				elif _hash(x, y) % 31 == 0:
					c = c.lightened(0.12)
				var ri := rid[idx]
				if ri >= 0:
					c = _floor_look(int(m["rooms"][ri].get("look", 0)), x, y, rects[ri], c, mortar)
				c = _theme_floor(deco, x, y, c, mortar)
				# Eiszapfen / Schleimtropfen hängen von der Wand über dem Boden
				if deco == "ice" or deco == "slime":
					var up := 0
					while up < 4 and y - up - 1 >= 0 and walk[(y - up - 1) * W + x] == 1:
						up += 1
					if up < 4 and y - up - 1 >= 0:
						var hx := _hash(x, 77)
						var ln := 1 + hx % 4
						if hx % 3 == 0 and up < ln:
							c = Color("dfeef5") if deco == "ice" else Color("38b764")
							if up == ln - 1:
								c = Color("73eff7") if deco == "ice" else Color("a7f070")
			elif below[idx] > 0:
				var bl := int(below[idx])
				var brow := (y + 50) / 3
				c = stone if (x + (brow % 2) * 2) % 5 != 0 and (y + 50) % 3 != 0 else stone_dk
				if (y + 50) % 3 == 1 and (x + (brow % 2) * 2) % 5 != 0:
					c = stone_hi if _hash(x / 5, brow) % 4 == 0 else stone
				if bl == 5:
					c = stone_hi.darkened(0.15)
				match deco:
					"lava":   # glühende Risse im Gestein
						if _hash(x / 2, (y + 50) / 3) % 11 == 0 and (x + y) % 2 == 0:
							c = Color("b13e53") if _hash(x, y) % 3 else Color("ef7d57")
					"ice":    # Reif auf der Mauerkrone
						if bl >= 4 and _hash(x, y) % 3 == 0:
							c = Color("f4f4f4")
					"slime", "water", "flood":   # Moos und Schleimspuren
						if _hash(x / 2, y) % 13 == 0:
							c = Color("38b764").darkened(0.35)
					"ore":    # Erzadern im Fels
						if _hash(x / 2, (y + 50) / 2) % 23 == 0:
							c = Color("ffcd75") if (x + y) % 2 else Color("ef7d57")
					"glass":  # Spiegelkanten
						if (x + y) % 9 == 0:
							c = Color("dfe6ee")
					"flesh":  # Zähne an der Mauerkrone
						if bl >= 4 and x % 3 != 0:
							c = Color("f4f4f4")
					"gold":   # Goldmauer mit Glitzern
						if _hash(x, y) % 17 == 0:
							c = Color("f4f4f4")
				# Bibliothek: Bücherregal statt Ziegeln
				var wr := rid[(y + bl) * W + x]
				if wr >= 0 and bl >= 2 and int(m["rooms"][wr].get("look", 0)) == 5:
					c = Color("3e2b22") if x % 3 == 0 else (books[_hash(x / 3, y / 4) % books.size()] as Color).darkened(0.25)
			elif rim[idx] == 1:
				c = stone_dk
			var o := idx * 4
			data[o] = c.r8
			data[o + 1] = c.g8
			data[o + 2] = c.b8
			data[o + 3] = 255
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, data)

## Raumfläche in Kunst-Pixeln.
func _room_px(i: int) -> Rect2i:
	var rr := room_rect(i)
	return Rect2i(Vector2i(rr.position / PX), Vector2i(rr.size / PX))

## Gangstücke zwischen zwei Räumen in Kunst-Pixeln.
func _corridor_segments(a: int, b: int) -> Array:
	var pts: Array = [room_center(a)]
	pts.append_array(corridor_corners(a, b))
	pts.append(room_center(b))
	var half := 3
	var out: Array = []
	for k in range(1, pts.size()):
		var ca: Vector2 = pts[k - 1] / PX
		var cb: Vector2 = pts[k] / PX
		var r0 := Vector2i(int(minf(ca.x, cb.x)) - half, int(minf(ca.y, cb.y)) - half - 2)
		var r1 := Vector2i(int(maxf(ca.x, cb.x)) + half + 1, int(maxf(ca.y, cb.y)) + half - 1)
		out.append(Rect2i(r0, r1 - r0))
	return out

## Sichtbare Teile des Grundbilds zeichnen (Kunst-Pixel-Koordinaten, Transform ×PX aktiv).
func _draw_visible(tex: ImageTexture) -> void:
	var shade := Color(0, 0, 0, 0.45)
	var grow := func(r: Rect2i) -> Rect2:
		return Rect2(Vector2(r.position) + Vector2(-1, -6), Vector2(r.size) + Vector2(2, 7))
	for l in m["links"]:
		var a: int = l[0]
		var b: int = l[1]
		if not (m["rooms"][a]["seen"] and m["rooms"][b]["seen"]):
			continue
		var dim: bool = not (m["rooms"][a]["done"] and m["rooms"][b]["done"])
		for seg in _corridor_segments(a, b):
			var rr: Rect2 = grow.call(seg)
			draw_texture_rect_region(tex, rr, rr)
			if dim:
				draw_rect(rr, shade)
	for i in m["rooms"].size():
		var r: Dictionary = m["rooms"][i]
		if not r["seen"]:
			continue
		var rr: Rect2 = grow.call(_room_px(i))
		draw_texture_rect_region(tex, rr, rr)
		if not (r["done"] or i == int(m["pos"])):
			draw_rect(rr, shade)
