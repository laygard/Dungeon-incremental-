class_name DiceTable
extends Control
## Animierter Würfeltisch: Hintergrund (Goblin-Höhle oder Gruft-Ausgang), der Gegner
## hinter dem Tisch, zwei Würfelbecher. roll() schüttelt den Becher, knallt ihn auf
## den Tisch, hebt ihn an – die Würfel kullern heraus und bleiben auf dem Ergebnis liegen.

const DIE := 46.0

var exit_mode := false
var names := {"p": "", "o": ""}
var opp: Figure
var layer: Control
var cups := {}           # "p"/"o" -> {base, off, rot, alpha}
var dice: Array = []     # {pos, vel, rot, vrot, face, final, who, tick, settled}
var sums := {}           # "p"/"o" -> String
var coins: Array = []    # fliegende Münzen {pos, vel, t}
var _t := 0.0

func setup(exit: bool, you := "", them := "") -> void:
	exit_mode = exit
	names = {"p": you, "o": them}

func _ready() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	opp = HeroArt.make("warden" if exit_mode else "goblin", UIKit.GOLD if exit_mode else UIKit.RED, 176)
	opp.size = Vector2(176, 176)
	opp.flip = true
	opp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(opp)
	layer = Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.draw.connect(_draw_table)
	add_child(layer)
	cups = {"p": {"off": Vector2.ZERO, "rot": 0.0, "alpha": 1.0}, "o": {"off": Vector2.ZERO, "rot": 0.0, "alpha": 1.0}}
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	opp.position = Vector2(size.x / 2.0 - 88, table_top() - 150)

func table_top() -> float:
	return size.y * 0.44

func cup_base(who: String) -> Vector2:
	var a := dice_area(who)
	return Vector2(a.get_center().x, a.position.y + a.size.y * 0.8)

## Würfelbereiche (innen; die Matte ist 24 px größer): Gegner oben, Spieler unten.
func dice_area(who: String) -> Rect2:
	var top := table_top() + 34.0
	var th := size.y - top - 30.0
	if who == "o":
		return Rect2(size.x * 0.16, top, size.x * 0.68, th * 0.36)
	return Rect2(size.x * 0.10, top + th * 0.36 + 58.0, size.x * 0.80, th * 0.64 - 58.0)

## Spielt einen Wurf von "p" (Spieler) oder "o" (Gegner) mit den gegebenen Augen ab.
func roll(who: String, faces: Array) -> void:
	sums.erase(who)
	for d in dice.duplicate():
		if d["who"] == who:
			dice.erase(d)
	var cup: Dictionary = cups[who]
	cup["alpha"] = 1.0
	cup["off"] = Vector2.ZERO
	# Schütteln
	var t := 0.0
	while t < 0.75:
		var dt := get_process_delta_time()
		t += dt
		cup["off"] = Vector2(sin(t * 46.0) * 10.0, cos(t * 39.0) * 6.0 - 20.0)
		cup["rot"] = sin(t * 41.0) * 0.28
		await get_tree().process_frame
		if not is_inside_tree():
			return
	# Aufknallen
	cup["off"] = Vector2(0, 6)
	cup["rot"] = 0.0
	await get_tree().create_timer(0.14).timeout
	# Becher anheben, Würfel kullern heraus
	var base := cup_base(who)
	var dir := -1.0 if who == "p" else 1.0
	for i in faces.size():
		var side := -1.0 if i == 0 else 1.0
		dice.append({"pos": base + Vector2(side * 14.0, 0), "vel": Vector2(side * randf_range(160, 320), dir * randf_range(60, 200)),
			"rot": randf() * TAU, "vrot": randf_range(-14, 14), "face": randi_range(1, 6), "final": int(faces[i]),
			"who": who, "tick": 0.0, "settled": false})
	var tw := create_tween()
	tw.tween_method(func(v: float): cup["off"] = Vector2(0, -v), 0.0, 110.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v: float): cup["alpha"] = v, 1.0, 0.0, 0.35).set_delay(0.1)
	# warten, bis alle Würfel liegen
	var guard := 0.0
	while guard < 2.5:
		var all := true
		for d in dice:
			if d["who"] == who and not d["settled"]:
				all = false
		if all:
			break
		guard += get_process_delta_time()
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var s := 0
	for f in faces:
		s += int(f)
	sums[who] = str(s)

func reset_cups() -> void:
	for k in cups.keys():
		cups[k]["alpha"] = 1.0
		cups[k]["off"] = Vector2.ZERO
		cups[k]["rot"] = 0.0
	dice.clear()
	sums.clear()

## Münzregen zum Spieler (Gewinn) oder zum Gegner (Verlust).
func coin_burst(to_player: bool) -> void:
	var from := Vector2(size.x / 2.0, table_top() - 40) if to_player else Vector2(size.x / 2.0, size.y - 60)
	for i in 26:
		var tgt := Vector2(size.x / 2.0 + randf_range(-160, 160), size.y + 20) if to_player else Vector2(size.x / 2.0 + randf_range(-60, 60), table_top() - 80)
		coins.append({"pos": from + Vector2(randf_range(-40, 40), randf_range(-20, 20)), "to": tgt, "t": -i * 0.025})
	if to_player:
		opp.hit()
	else:
		opp.lunge()

func _process(delta: float) -> void:
	_t += delta
	for d in dice:
		if d["settled"]:
			continue
		var v: Vector2 = d["vel"]
		d["pos"] += v * delta
		d["vel"] = v * pow(0.05, delta)
		d["rot"] += d["vrot"] * delta
		d["vrot"] *= pow(0.05, delta)
		# an den Rändern des Würfelbereichs abprallen
		var a := dice_area(d["who"])
		var p: Vector2 = d["pos"]
		if p.x < a.position.x or p.x > a.end.x:
			d["vel"].x *= -0.6
			p.x = clampf(p.x, a.position.x, a.end.x)
		if p.y < a.position.y or p.y > a.end.y:
			d["vel"].y *= -0.6
			p.y = clampf(p.y, a.position.y, a.end.y)
		d["pos"] = p
		d["tick"] += delta
		if d["tick"] > 0.07:
			d["tick"] = 0.0
			d["face"] = randi_range(1, 6)
		if (d["vel"] as Vector2).length() < 22.0:
			d["settled"] = true
			d["face"] = d["final"]
			d["rot"] = round(float(d["rot"]) / (PI / 2.0)) * (PI / 2.0) + randf_range(-0.12, 0.12)
	for c in coins:
		c["t"] += delta * 1.6
	coins = coins.filter(func(c): return c["t"] < 1.0)
	queue_redraw()
	layer.queue_redraw()

# --- Zeichnen ----------------------------------------------------------------------
func _draw() -> void:
	var top := table_top()
	if exit_mode:
		# Steinwand mit Ausgang: Treppe hinauf ins Tageslicht
		draw_rect(Rect2(Vector2.ZERO, size), Color("1f1c2e"))
		for row in int(top / 24.0) + 1:
			var off := 0.0 if row % 2 == 0 else 24.0
			for col in range(-1, int(size.x / 48.0) + 2):
				draw_rect(Rect2(col * 48.0 + off, row * 24.0, 44, 20), Color("333c57") if (row + col) % 3 else Color("2b3150"))
		var gw := 260.0
		var gx := size.x / 2.0 - gw / 2.0
		draw_rect(Rect2(gx - 12, 6, gw + 24, top), Color("94b0c2"))
		for i in 12:
			var k := float(i) / 12.0
			draw_rect(Rect2(gx, 18 + i * (top - 18) / 12.0, gw, (top - 18) / 12.0 + 1), Color("ffcd75").lerp(Color("566c86"), k))
		for s in 6:
			var sy := top - 18.0 - s * 18.0
			var sw := gw - s * 26.0
			draw_rect(Rect2(size.x / 2.0 - sw / 2.0, sy, sw, 6), Color("f4f4f4").lerp(Color("94b0c2"), 1.0 - s / 6.0))
		# Lichtschein
		draw_circle(Vector2(size.x / 2.0, 30), 200.0, Color(1.0, 0.85, 0.5, 0.06 + 0.02 * sin(_t * 1.5)))
	else:
		# Goblin-Höhle: grüne Felswand, Fackeln
		draw_rect(Rect2(Vector2.ZERO, size), Color("12201a"))
		for i in 40:
			var x := fmod(i * 97.0, size.x)
			var y := fmod(i * 53.0, top)
			draw_rect(Rect2(x, y, 38, 22), Color("1d3328") if i % 2 else Color("173025"))
		for side in [0.12, 0.88]:
			var tx: float = size.x * side
			draw_rect(Rect2(tx - 5, top - 120, 10, 40), Color("8a5a3c"))
			var fl := 1.0 + 0.3 * sin(_t * 12.0 + side * 9.0)
			draw_rect(Rect2(tx - 10, top - 120 - 22 * fl, 20, 22 * fl), Color("ef7d57"))
			draw_rect(Rect2(tx - 5, top - 120 - 14 * fl, 10, 14 * fl), Color("ffcd75"))
			draw_circle(Vector2(tx, top - 130), 90.0, Color(1, 0.6, 0.3, 0.06))

func _draw_table() -> void:
	var top := table_top()
	var L := layer
	# Tischplatte aus Holzbrettern
	L.draw_rect(Rect2(0, top, size.x, size.y - top), Color("5a3a28"))
	var plank := 44.0
	for i in int((size.y - top) / plank) + 1:
		var y := top + i * plank
		L.draw_rect(Rect2(0, y, size.x, plank - 4), Color("6e4a32") if i % 2 == 0 else Color("664430"))
		L.draw_rect(Rect2(0, y + plank - 4, size.x, 4), Color("3e281c"))
	L.draw_rect(Rect2(0, top - 8, size.x, 12), Color("8a5a3c"))
	L.draw_rect(Rect2(0, top + 4, size.x, 4), Color("3e281c"))
	# Würfelmatten mit Namen
	var nf := UIKit.font_black()
	for who in ["o", "p"]:
		var mr := dice_area(who).grow(24)
		L.draw_rect(mr, Color(0.1, 0.05, 0.04, 0.35))
		L.draw_rect(mr, Color(1, 1, 1, 0.08), false, 2.0)
		L.draw_string_outline(nf, mr.position + Vector2(12, 26), names[who], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color("1a1c2c"))
		L.draw_string(nf, mr.position + Vector2(12, 26), names[who], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UIKit.GOLD if who == "p" else UIKit.RED)
	# Würfel
	for d in dice:
		_draw_die(d["pos"], d["rot"], int(d["face"]))
	# Becher (über den Würfeln)
	for who in ["o", "p"]:
		var c: Dictionary = cups[who]
		if c["alpha"] <= 0.01:
			continue
		_draw_cup(cup_base(who) + c["off"], c["rot"], c["alpha"], 1.0 if who == "p" else 0.8)
	# Augensummen
	var font := UIKit.pixel_font()
	for who in sums.keys():
		var a := dice_area(who)
		var txt := "= " + String(sums[who])
		var p := Vector2(a.end.x - 10, a.get_center().y + 14)
		L.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 10, Color("1a1c2c"))
		L.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UIKit.GOLD if who == "p" else UIKit.RED)
	# Münzen
	for c in coins:
		var t: float = c["t"]
		if t < 0.0:
			continue
		var p2: Vector2 = (c["pos"] as Vector2).lerp(c["to"], t) - Vector2(0, sin(t * PI) * 90.0)
		L.draw_rect(Rect2(p2 - Vector2(7, 7), Vector2(14, 14)), Color("1a1c2c"))
		L.draw_rect(Rect2(p2 - Vector2(5, 5), Vector2(10, 10)), Color("ffcd75"))
		L.draw_rect(Rect2(p2 - Vector2(5, 5), Vector2(4, 4)), Color("f4f4f4"))

func _draw_die(pos: Vector2, rot: float, face: int) -> void:
	var L := layer
	L.draw_set_transform(pos, rot, Vector2.ONE)
	var h := DIE / 2.0
	L.draw_rect(Rect2(-h + 3, -h + 5, DIE, DIE), Color(0, 0, 0, 0.35))
	L.draw_rect(Rect2(-h, -h, DIE, DIE), Color("1a1c2c"))
	L.draw_rect(Rect2(-h + 3, -h + 3, DIE - 6, DIE - 6), Color("f4f4f4"))
	L.draw_rect(Rect2(-h + 3, h - 9, DIE - 6, 6), Color("94b0c2"))
	var pips := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}
	for k in pips[clampi(face, 1, 6)]:
		var px: float = (int(k) % 3 - 1) * 12.0
		var py: float = (int(k) / 3 - 1) * 12.0
		L.draw_rect(Rect2(px - 4, py - 5, 8, 8), Color("b13e53") if face == 1 else Color("1a1c2c"))
	L.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_cup(pos: Vector2, rot: float, alpha: float, sc: float) -> void:
	var L := layer
	L.draw_set_transform(pos, rot, Vector2(sc, sc))
	var m := Color(1, 1, 1, alpha)
	# Schatten
	L.draw_rect(Rect2(-56, -6, 112, 12), Color(0, 0, 0, 0.35 * alpha))
	# Becher (Öffnung unten): Trapez aus Leder mit Metallringen
	var body := PackedVector2Array([Vector2(-52, 0), Vector2(52, 0), Vector2(40, -110), Vector2(-40, -110)])
	L.draw_colored_polygon(body, Color("8a5a3c") * m)
	L.draw_colored_polygon(PackedVector2Array([Vector2(-52, 0), Vector2(-30, 0), Vector2(-22, -110), Vector2(-40, -110)]), Color("a8744e") * m)
	L.draw_rect(Rect2(-54, -14, 108, 12), Color("ffcd75") * m)
	L.draw_rect(Rect2(-54, -14, 108, 3), Color("f4f4f4") * m)
	L.draw_rect(Rect2(-44, -96, 88, 10), Color("ffcd75") * m)
	L.draw_rect(Rect2(-42, -116, 84, 8), Color("5a3a28") * m)
	L.draw_polyline(PackedVector2Array([Vector2(-52, 0), Vector2(-40, -110), Vector2(40, -110), Vector2(52, 0), Vector2(-52, 0)]), Color("1a1c2c") * m, 4.0)
	L.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
