class_name UnitView
extends Control
## Einheit im Kampfraum: Absicht über dem Kopf, Pixel-Figur, Bodenring (Auswahl/Ziel),
## kurzer LP-Balken + Name/Status unter den Füßen. Kein Kartenrahmen – die Szene bleibt frei.

signal tapped(unit)

const W := 170.0
const H := 166.0
const FEET := 116.0        # y der Füße innerhalb der View

var unit: Combat.Unit
var fig: Figure
var intent_lbl: Label
var name_lbl: Label
var hp_bar: ProgressBar
var st_lbl: Label
var block_lbl: Label
var _sel := false
var _tgt := false
var _t := 0.0


func _init(u: Combat.Unit) -> void:
	unit = u
	size = Vector2(W, H)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	intent_lbl = UIKit.label("", 17, UIKit.GOLD)
	intent_lbl.position = Vector2(0, -6)
	intent_lbl.size = Vector2(W, 22)
	intent_lbl.add_theme_constant_override("outline_size", 6)
	intent_lbl.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	add_child(intent_lbl)
	var fsize := 112.0 if u.boss else 96.0
	fig = HeroArt.unit(u, fsize)
	fig.flip = not u.is_hero
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fig.position = Vector2((W - fsize) / 2.0, FEET - fsize)
	fig.size = Vector2(fsize, fsize)
	add_child(fig)
	hp_bar = UIKit.bar(u.hp, u.max_hp, UIKit.RED if not u.is_hero else UIKit.GREEN, 8)
	hp_bar.position = Vector2(W * 0.2, FEET + 6)
	hp_bar.size = Vector2(W * 0.6, 8)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hp_bar)
	name_lbl = _small(FEET + 15, UIKit.BONE)
	st_lbl = _small(FEET + 31, UIKit.GOLD)
	block_lbl = UIKit.label("", 16, UIKit.BLUE)
	block_lbl.position = Vector2(W * 0.2 - 30, FEET - 2)
	block_lbl.size = Vector2(28, 20)
	block_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(block_lbl)
	gui_input.connect(_on_input)

func _small(y: float, col: Color) -> Label:
	var l := UIKit.label("", 13, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.position = Vector2(0, y)
	l.size = Vector2(W, 16)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	add_child(l)
	return l

func _process(delta: float) -> void:
	if _tgt:
		_t += delta
		queue_redraw()

func _draw() -> void:
	if not unit.alive():
		return
	# pixeliger Bodenring unter den Füßen
	var col := Color(0, 0, 0, 0)
	if _tgt:
		col = UIKit.GOLD if int(_t * 4.0) % 2 == 0 else UIKit.ORANGE
	elif _sel:
		col = unit.accent.lightened(0.2)
	if col.a == 0.0:
		return
	var cx := W / 2.0
	var y := FEET - 4.0
	var p := 4.0
	# Ellipse aus Pixelreihen
	draw_rect(Rect2(cx - 11 * p, y - 2 * p, 22 * p, p), col)
	draw_rect(Rect2(cx - 11 * p, y + 2 * p, 22 * p, p), col)
	draw_rect(Rect2(cx - 14 * p, y - p, 3 * p, p), col)
	draw_rect(Rect2(cx + 11 * p, y - p, 3 * p, p), col)
	draw_rect(Rect2(cx - 14 * p, y + p, 3 * p, p), col)
	draw_rect(Rect2(cx + 11 * p, y + p, 3 * p, p), col)
	draw_rect(Rect2(cx - 15 * p, y, p, p), col)
	draw_rect(Rect2(cx + 14 * p, y, p, p), col)
	if _tgt:
		# hüpfender Zielpfeil über dem Kopf
		var top := fig.position.y - 8.0 + (4.0 if int(_t * 4.0) % 2 == 0 else 0.0)
		for i in 4:
			draw_rect(Rect2(cx - (4 - i) * p, top + i * p, (8 - 2 * i) * p, p), col)

func _on_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		tapped.emit(unit)
		accept_event()

func refresh(c: Combat, selected: bool, targetable: bool) -> void:
	var u := unit
	var nm := tr(u.name_key)
	if u.elite:
		nm = tr("ELITE") + " " + nm
	name_lbl.text = nm
	hp_bar.max_value = u.max_hp
	hp_bar.value = u.hp
	hp_bar.visible = u.alive()
	block_lbl.text = ("[" + Fmt.num(u.block) + "]") if u.block > 0.0 else ""
	fig.set_dead(not u.alive())
	if not u.is_hero and u.alive():
		var kind: String = u.intent[0]
		var val := c.intent_value(u)
		intent_lbl.text = tr("IN_" + kind.to_upper()) + (" " + Fmt.num(val) if not ["weak", "vuln", "flee", "devour", "stun", "enrage"].has(kind) else "")
	else:
		intent_lbl.text = ""
	var stt := status_text(u)
	if u.alive():
		st_lbl.text = Fmt.num(ceilf(u.hp)) + "/" + Fmt.num(u.max_hp) + ("  " + stt if stt != "" else "")
	else:
		st_lbl.text = ""
	_sel = selected
	_tgt = targetable and u.alive()
	queue_redraw()
	modulate = Color(1, 1, 1, 0.7) if not u.alive() else Color.WHITE

static func status_text(u: Combat.Unit) -> String:
	var parts: Array = []
	var s: Dictionary = u.st
	if int(s["burn_t"]) > 0:
		parts.append(TranslationServer.translate("ST_BURN") + str(int(s["burn_t"])))
	if int(s["poison_t"]) > 0:
		parts.append(TranslationServer.translate("ST_POISON") + str(int(s["poison_t"])))
	if int(s["stun"]) > 0:
		parts.append(TranslationServer.translate("ST_STUN"))
	if int(s["vuln"]) > 0:
		parts.append(TranslationServer.translate("ST_VULN") + str(int(s["vuln"])))
	if int(s["weak"]) > 0:
		parts.append(TranslationServer.translate("ST_WEAK") + str(int(s["weak"])))
	if int(s["taunt"]) > 0:
		parts.append(TranslationServer.translate("ST_TAUNT"))
	if u.reflect > 0.0 and u.alive():
		parts.append(TranslationServer.translate("ST_REFLECT") + " %d%%" % int(round(u.reflect * 100.0)))
	if u.revive and u.alive():
		parts.append(TranslationServer.translate("ST_UNDEAD"))
	return " ".join(parts)
