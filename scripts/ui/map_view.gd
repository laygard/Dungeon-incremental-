class_name MapView
extends Control
## Draufsicht einer Etage im Pixel-Stil: Räume + Gänge mit Steinwänden, Nebel über
## Unentdecktem, Licht um die Party. Die vier Helden laufen als Kette hintereinander.

signal room_tapped(index: int)
signal arrived(index: int)

const PX := 4
const SPEED := 360.0
const GAP := 40.0                     # Abstand der Helden in der Kette
const ZOOM := 1.8                     # Karte ist größer als der Ausschnitt → Kamera folgt der Party

var m: Dictionary
var accent := Color("b13e53")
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
var _shots: Array = []                # Geschosse im Auto-Kampf: {a, b, t, col}
const RANGED := {"mage": Color("ef7d57"), "ranger": Color("f4f4f4"), "cleric": Color("ffcd75"), "gambler": Color("ffcd75"), "cultist": Color("b13e53"), "plague": Color("a7f070"), "boss_crown": Color("b13e53")}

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
	# Größe sofort beim Layout setzen – sonst bleibt der erste Frame nach jedem Raum schwarz.
	var vp := get_parent() as Control
	if vp:
		vp.resized.connect(func(): _follow(0.0, true))
		_follow.call_deferred(0.0, true)

func add_hero(hid: String, shape: String, acc: Color) -> void:
	var f := HeroArt.make(shape, acc, 64)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.size = Vector2(64, 64)
	add_child(f)
	_figs.append(f)
	_fig_ids.append(hid)

# --- Auto-Kampf im Raum ------------------------------------------------------------
func start_battle(c: Combat) -> void:
	in_battle = true
	battle.clear()
	for u in c.heroes:
		var k := _fig_ids.find(u.id)
		if k >= 0:
			battle[u] = _figs[k]
	for u in c.enemies:
		var fs := 80.0 if u.boss else 64.0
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

func battle_pos(u: Combat.Unit) -> Vector2:
	var rr := room_rect(int(m["pos"]))
	var front := u.slot < 2
	var lane := u.slot % 2
	var fx := 0.37 if front else 0.14
	if not u.is_hero:
		fx = 1.0 - fx
	var feet := Vector2(rr.position.x + rr.size.x * fx, rr.position.y + rr.size.y * (0.48 if lane == 0 else 0.90))
	var f: Figure = battle[u]
	return (feet - Vector2(f.size.x / 2.0, f.size.y)).round()

func layout_battle(animated := false) -> void:
	for u in battle.keys():
		var f: Figure = battle[u]
		f.z_index = int(battle_pos(u).y + f.size.y)
		if u.is_hero:
			f.flip = false
		if animated:
			f.create_tween().tween_property(f, "position", battle_pos(u), 0.25)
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
				_pop(f, "+" + Fmt.num(e["amount"]), UIKit.GOLD, 18)
			"death":
				f.set_dead(true)
			"swap":
				layout_battle(true)
			"text":
				if e["text"] == "TXT_REVIVE":
					f.set_dead(false)
	queue_redraw()

func _pop(f: Control, text: String, col: Color, fs: int) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UIKit.pixel_font())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	l.z_index = 4000
	add_child(l)
	l.position = f.position + Vector2(f.size.x / 2.0 - 16 + randf_range(-10, 10), -14)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 36, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.35)
	tw.tween_callback(l.queue_free)

func end_battle() -> void:
	_shots.clear()
	for f in _enemy_figs:
		f.queue_free()
	_enemy_figs.clear()
	battle.clear()
	in_battle = false
	queue_redraw()

# --- Geometrie --------------------------------------------------------------------
func cell_size() -> Vector2:
	return Vector2(size.x / int(m.get("cols", FloorMap.COLS)), size.y / int(m.get("rows", FloorMap.ROWS)))

func room_center(i: int) -> Vector2:
	var c := FloorMap.cell_of(m, i)
	var cs := cell_size()
	return Vector2(floor((c.x + 0.5) * cs.x / PX) * PX, floor((c.y + 0.5) * cs.y / PX) * PX + 8)

func room_rect(i: int) -> Rect2:
	var cs := cell_size()
	var rs := Vector2(floor(cs.x * 0.74 / PX) * PX, floor(cs.y * 0.74 / PX) * PX)
	return Rect2(room_center(i) - rs / 2.0 - Vector2(0, 8), rs)

func _on_resized() -> void:
	_img_tex = null
	if not walking:
		place_party_idle()
		_first = true
	queue_redraw()

## Party in einer Reihe im aktuellen Raum aufstellen (Blick nach rechts).
func place_party_idle() -> void:
	if m.is_empty() or size.x < 10:
		return
	var c := room_center(int(m["pos"]))
	_trail = PackedVector2Array()
	for k in range(_figs.size() + 1, -1, -1):
		_trail.append(c - Vector2(GAP * k * 0.8, 0))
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
	_route = PackedVector2Array()
	for i in path:
		_route.append(room_center(int(i)))
	_route_i = 1
	_target = int(path[path.size() - 1])
	walking = true

## Kamera: Karte im (beschneidenden) Elternteil verschieben, Party bleibt mittig.
func _follow(delta: float, snap := false) -> void:
	var vp := get_parent() as Control
	if vp == null or vp.size.x < 10:
		return
	var grid := Vector2(int(m.get("cols", FloorMap.COLS)) / float(FloorMap.COLS), int(m.get("rows", FloorMap.ROWS)) / float(FloorMap.ROWS))
	var want := (vp.size * ZOOM * grid).floor()
	if size != want:
		size = want
	if _trail.is_empty():
		return
	var lead := _trail[_trail.size() - 1]
	var target := vp.size / 2.0 - lead
	target.x = clampf(target.x, vp.size.x - size.x, 0.0)
	target.y = clampf(target.y, vp.size.y - size.y, 0.0)
	position = target if snap else position.lerp(target, minf(1.0, delta * 6.0))
	position = position.round()

func _process(delta: float) -> void:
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
		var p := _point_back(GAP * k)
		var f: Figure = _figs[k]
		var np := p - Vector2(32, 54)
		if absf(np.x - f.position.x) > 0.5:
			f.flip = np.x < f.position.x
		f.position = np
		f.z_index = int(p.y)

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
	var pressed: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if not pressed or walking:
		return
	var cs := cell_size()
	var c := Vector2i(int(ev.position.x / cs.x), int(ev.position.y / cs.y))
	var i := FloorMap.room_at(m, c)
	if i >= 0 and m["rooms"][i]["seen"]:
		room_tapped.emit(i)
		accept_event()

# --- Zeichnen ----------------------------------------------------------------------
func _draw() -> void:
	if m.is_empty() or size.x < 10 or size.y < 10:
		return
	if _img_tex == null or _img_size != size:
		_img_size = size
		_img_tex = ImageTexture.create_from_image(_render())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(PX, PX))
	draw_texture(_img_tex, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Raum-Symbole
	var font := UIKit.font()
	for i in m["rooms"].size():
		var r: Dictionary = m["rooms"][i]
		if not r["seen"] or (in_battle and i == int(m["pos"])):
			continue
		var shape := _icon_for(r)
		if shape == "":
			continue
		var c := room_center(i)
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
			var cap := TranslationServer.translate("DOOR_" + String(r["t"]).to_upper())
			var col := UIKit.BONE
			match String(r["t"]):
				"elite", "boss":
					col = UIKit.RED
				"treasure", "coins":
					col = UIKit.GOLD
				"gamble":
					col = UIKit.GREEN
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
		"coins":
			return "coins" if not r["done"] else ""
	return ""

static func _hash(x: int, y: int) -> int:
	var n := x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return absi(n ^ (n >> 16))

## Statisches Kartenbild in Low-Res: Boden, Wände (Ziegelfront oben), Nebel.
func _render() -> Image:
	var W := int(ceil(size.x / PX))
	var H := int(ceil(size.y / PX))
	var walk := PackedByteArray()
	walk.resize(W * H)
	walk.fill(0)
	var vis := PackedByteArray()          # 1 = gesehen, 2 = besucht/erledigt (heller)
	vis.resize(W * H)
	vis.fill(0)
	var mark := func(rect: Rect2i, level: int) -> void:
		for y in range(maxi(0, rect.position.y), mini(H, rect.end.y)):
			for x in range(maxi(0, rect.position.x), mini(W, rect.end.x)):
				walk[y * W + x] = 1
				vis[y * W + x] = maxi(vis[y * W + x], level)
	for i in m["rooms"].size():
		var r: Dictionary = m["rooms"][i]
		if not r["seen"]:
			continue
		var rr := room_rect(i)
		var lvl := 2 if (r["done"] or i == int(m["pos"])) else 1
		mark.call(Rect2i(Vector2i(rr.position / PX), Vector2i(rr.size / PX)), lvl)
	for l in m["links"]:
		var a: int = l[0]
		var b: int = l[1]
		if not (m["rooms"][a]["seen"] and m["rooms"][b]["seen"]):
			continue
		var ca := room_center(a) / PX
		var cb := room_center(b) / PX
		var half := 3
		var r0 := Vector2i(int(minf(ca.x, cb.x)) - half, int(minf(ca.y, cb.y)) - half - 2)
		var r1 := Vector2i(int(maxf(ca.x, cb.x)) + half, int(maxf(ca.y, cb.y)) + half - 2)
		var lvl := 2 if (m["rooms"][a]["done"] and m["rooms"][b]["done"]) else 1
		mark.call(Rect2i(r0, r1 - r0), lvl)
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color("0d0e17"))
	var floor_a := Color("2e2a40")
	var floor_b := Color("27243a")
	var mortar := Color("1f1c2e")
	var stone := Color("566c86")
	var stone_hi := Color("94b0c2")
	var stone_dk := Color("333c57")
	for y in H:
		for x in W:
			var idx := y * W + x
			var c := Color(0, 0, 0, 0)
			var lvl := 0
			if walk[idx] == 1:
				lvl = vis[idx]
				# Bodenplatten 6×6 versetzt
				var row := y / 6
				var bx := (x + (row % 2) * 3) / 6
				c = floor_a if _hash(bx, row) % 3 > 0 else floor_b
				if y % 6 == 0 or (x + (row % 2) * 3) % 6 == 0:
					c = mortar
				if _hash(x, y) % 31 == 0:
					c = c.lightened(0.12)
			else:
				# Wand? Ziegelfront, wenn 1–5 Pixel darunter Boden ist
				var below := 0
				for k in range(1, 6):
					if y + k < H and walk[(y + k) * W + x] == 1:
						below = k
						lvl = vis[(y + k) * W + x]
						break
				if below > 0:
					var brow := (y + 50) / 3
					c = stone if (x + (brow % 2) * 2) % 5 != 0 and (y + 50) % 3 != 0 else stone_dk
					if (y + 50) % 3 == 1 and (x + (brow % 2) * 2) % 5 != 0:
						c = stone_hi if _hash(x / 5, brow) % 4 == 0 else stone
					if below == 5:
						c = stone_hi.darkened(0.15)
				else:
					# Rand rings um den Boden (Seiten/unten)
					for dy in [-1, 0, 1]:
						for dx in [-1, 0, 1]:
							var nx: int = x + dx
							var ny: int = y + dy
							if nx >= 0 and ny >= 0 and nx < W and ny < H and walk[ny * W + nx] == 1:
								lvl = maxi(lvl, vis[ny * W + nx])
					if lvl > 0:
						c = stone_dk
			if c.a > 0.0:
				if lvl == 1:
					c = c.darkened(0.45)
				img.set_pixel(x, y, c)
	return img
