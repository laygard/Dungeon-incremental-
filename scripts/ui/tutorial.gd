class_name Tutorial
extends Control
## Geführtes Tutorial: Mortis, der Gruftwächter, erklärt in einer Sprechblase.
## Der Bildschirm wird abgedunkelt, das erklärte Element bekommt ein pulsierendes
## Spotlight. Schritte mit "tap" lassen sich nur durch Antippen des markierten
## Elements abschließen (der Tipp geht durch das Loch an das Element weiter).
##
## Aufruf aus einem Bildschirm (nach build()):
##   Tutorial.offer(self, [{"id": "map", "target": frame}, {"id": "descend", "target": cta, "tap": true}])
## Jeder Schritt erscheint nur einmal (Game.data["tut"]); „Überspringen“ schaltet alles ab.

static var active := false

var steps: Array = []
var hole := Rect2()
var bubble: PanelContainer
var _t := 0.0

static func enabled() -> bool:
	return not bool(Game.data.get("tut_off", false))

static func seen(id: String) -> bool:
	return Game.data.get("tut", {}).has(id)

## Zeigt die noch nicht gesehenen Schritte der Liste nacheinander.
static func offer(screen: Control, list: Array) -> void:
	if not enabled() or active:
		return
	var todo: Array = []
	for s in list:
		if not seen(String(s["id"])):
			todo.append(s)
	if todo.is_empty():
		return
	active = true
	var tut := Tutorial.new()
	tut.steps = todo
	screen.add_child.call_deferred(tut)

static func mark(id: String) -> void:
	if not Game.data.has("tut") or typeof(Game.data["tut"]) != TYPE_DICTIONARY:
		Game.data["tut"] = {}
	Game.data["tut"][id] = true
	Game.save_game()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 200
	await get_tree().process_frame
	await get_tree().process_frame
	_show()

func _exit_tree() -> void:
	active = false

func _step() -> Dictionary:
	return steps[0] if not steps.is_empty() else {}

func _target() -> Control:
	var s := _step()
	var tg = s.get("target")
	if tg is Control and is_instance_valid(tg) and tg.is_visible_in_tree():
		return tg
	return null

func _tap() -> bool:
	return bool(_step().get("tap", false)) and _target() != null

func _show() -> void:
	if bubble:
		bubble.queue_free()
		bubble = null
	if steps.is_empty():
		queue_free()
		return
	var s := _step()
	var tg := _target()
	# Element in einer Scroll-Liste sichtbar machen
	if tg:
		var p := tg.get_parent()
		while p:
			if p is ScrollContainer:
				(p as ScrollContainer).ensure_control_visible(tg)
				break
			p = p.get_parent()
		await get_tree().process_frame
	_update_hole()
	bubble = UIKit.panel(UIKit.GOLD, Color(0.07, 0.07, 0.12, 0.98), 18)
	bubble.custom_minimum_size = Vector2(620, 0)
	add_child(bubble)
	var h := UIKit.hbox(16)
	bubble.add_child(h)
	var face := HeroArt.make("skeleton", UIKit.GOLD, 88)
	face.custom_minimum_size = Vector2(88, 88)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(face)
	var v := UIKit.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UIKit.label(tr("TUT_GUIDE"), 18, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var txt := UIKit.label(tr("TUT_" + String(s["id"]).to_upper()), 21, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(480, 0)
	v.add_child(txt)
	var row := UIKit.hbox(10)
	v.add_child(row)
	var skip := UIKit.button(tr("TUT_SKIP"), _skip_all, 14, 40)
	row.add_child(skip)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	if _tap():
		row.add_child(UIKit.label(tr("TUT_TAP"), 17, UIKit.ORANGE))
	else:
		var last := steps.size() == 1
		var nb := UIKit.accent_button(tr("TUT_OK") if last else tr("TUT_NEXT"), _next, UIKit.GOLD, 18, 48)
		nb.custom_minimum_size.x = 150
		row.add_child(nb)
	bubble.modulate.a = 0.0
	await get_tree().process_frame
	_place_bubble()
	bubble.create_tween().tween_property(bubble, "modulate:a", 1.0, 0.2)

func _update_hole() -> void:
	var tg := _target()
	if tg == null:
		hole = Rect2()
		return
	var r := tg.get_global_rect()
	var inv := get_global_transform().affine_inverse()
	hole = Rect2(inv * r.position, r.size).grow(8).intersection(Rect2(Vector2.ZERO, size))

func _place_bubble() -> void:
	if bubble == null:
		return
	var bs := bubble.size
	var pos := (size - bs) / 2.0
	if hole.size != Vector2.ZERO:
		var hc := hole.get_center()
		pos.x = clampf(hc.x - bs.x / 2.0, 20.0, size.x - bs.x - 20.0)
		var above := hole.position.y - bs.y - 30.0
		var below := hole.end.y + 30.0
		if hc.y > size.y / 2.0 and above >= 10.0:
			pos.y = above
		elif below + bs.y <= size.y - 10.0:
			pos.y = below
		elif above >= 10.0:
			pos.y = above
		else:
			# Riesiges Ziel (z. B. die Karte): Blase unten in den Bereich legen
			pos.y = clampf(hole.end.y - bs.y - 20.0, 10.0, size.y - bs.y - 10.0)
	bubble.position = pos.round()

func _next() -> void:
	mark(String(_step()["id"]))
	steps.pop_front()
	_show()

func _skip_all() -> void:
	for s in steps:
		mark(String(s["id"]))
	Game.data["tut_off"] = true
	Game.save_game()
	queue_free()

func _has_point(p: Vector2) -> bool:
	# Bei Tipp-Schritten geht ein Tipp ins Loch an das markierte Element weiter.
	if _tap() and hole.has_point(p):
		return false
	return true

func _input(ev: InputEvent) -> void:
	if not _tap():
		return
	var pressed: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if pressed and hole.has_point(get_global_transform().affine_inverse() * ev.position):
		mark(String(_step()["id"]))
		steps.pop_front()
		if steps.is_empty():
			queue_free.call_deferred()
		else:
			_show.call_deferred()

func _process(d: float) -> void:
	_t += d
	if bubble:
		_update_hole()
	queue_redraw()

func _draw() -> void:
	var dim := Color(0, 0, 0, 0.66)
	if hole.size == Vector2.ZERO:
		draw_rect(Rect2(Vector2.ZERO, size), dim)
		return
	# Abdunkeln rund um das Loch
	draw_rect(Rect2(0, 0, size.x, hole.position.y), dim)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), dim)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), dim)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), dim)
	# Pulsierender Rahmen
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	draw_rect(hole.grow(2.0 + pulse * 4.0), Color(UIKit.GOLD, 0.5 + 0.5 * pulse), false, 4.0)
	# Hüpfender Pfeil auf das Element (bei Tipp-Schritten)
	if _tap():
		var tip := Vector2(hole.get_center().x, hole.position.y - 6.0 - pulse * 10.0)
		var up := false
		if hole.position.y < 70.0:
			tip = Vector2(hole.get_center().x, hole.end.y + 6.0 + pulse * 10.0)
			up = true
		var s := -1.0 if up else 1.0
		var pts := PackedVector2Array([tip, tip + Vector2(-18, -26 * s), tip + Vector2(18, -26 * s)])
		draw_colored_polygon(pts, UIKit.GOLD)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color("1a1c2c"), 3.0)
