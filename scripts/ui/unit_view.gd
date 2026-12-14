class_name UnitView
extends PanelContainer
## Karte für einen Helden oder Gegner im Kampf.

signal tapped(unit)

var unit: Combat.Unit
var fig: Figure
var intent_lbl: Label
var name_lbl: Label
var hp_bar: ProgressBar
var st_lbl: Label
var block_lbl: Label


func _init(u: Combat.Unit) -> void:
	unit = u
	custom_minimum_size = Vector2(170, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := UIKit.vbox(2)
	add_child(v)
	intent_lbl = UIKit.label("", 20, UIKit.GOLD)
	if not u.is_hero:
		v.add_child(intent_lbl)
	var fig_holder := Control.new()
	fig_holder.custom_minimum_size = Vector2(0, 80 if not u.boss else 104)
	fig_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fig_holder)
	fig = HeroArt.make(u.shape, u.accent, 80 if not u.boss else 104)
	fig.set_anchors_preset(Control.PRESET_CENTER_TOP)
	fig_holder.add_child(fig)
	fig_holder.resized.connect(func(): fig.position = Vector2((fig_holder.size.x - fig.size.x) / 2.0, 0))
	block_lbl = UIKit.label("", 18, UIKit.BLUE)
	block_lbl.position = Vector2(4, 0)
	fig_holder.add_child(block_lbl)
	name_lbl = UIKit.label("", 18)
	v.add_child(name_lbl)
	hp_bar = UIKit.bar(u.hp, u.max_hp, UIKit.RED if not u.is_hero else UIKit.GREEN, 12)
	v.add_child(hp_bar)
	st_lbl = UIKit.label("", 15, UIKit.GOLD)
	v.add_child(st_lbl)
	gui_input.connect(_on_input)

func _on_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
		tapped.emit(unit)
		accept_event()

func refresh(c: Combat, selected: bool, targetable: bool) -> void:
	var u := unit
	var nm := tr(u.name_key)
	if u.elite:
		nm = tr("ELITE") + " " + nm
	name_lbl.text = nm + "  " + Fmt.num(ceilf(u.hp)) + "/" + Fmt.num(u.max_hp)
	hp_bar.max_value = u.max_hp
	hp_bar.value = u.hp
	block_lbl.text = (tr("BLOCK_SHORT") + " " + Fmt.num(u.block)) if u.block > 0.0 else ""
	fig.set_dead(not u.alive())
	if not u.is_hero:
		if u.alive():
			var kind: String = u.intent[0]
			var val := c.intent_value(u)
			intent_lbl.text = tr("IN_" + kind.to_upper()) + (" " + Fmt.num(val) if kind != "weak" else "")
		else:
			intent_lbl.text = tr("DEAD")
	st_lbl.text = status_text(u)
	var border := UIKit.DIM
	var bw := 3
	if not u.alive():
		border = Color(0.15, 0.15, 0.16)
	elif targetable:
		border = UIKit.GOLD
		bw = 5
	elif selected:
		border = u.accent
		bw = 6
	elif u.boss:
		border = UIKit.RED
	add_theme_stylebox_override("panel", UIKit.box(UIKit.PANEL, border, bw, 5 if u.alive() else 0, 6))

static func status_text(u: Combat.Unit) -> String:
	var parts: Array = []
	var s: Dictionary = u.st
	if int(s["burn_t"]) > 0:
		parts.append(TranslationServer.translate("ST_BURN") + " " + str(int(s["burn_t"])))
	if int(s["poison_t"]) > 0:
		parts.append(TranslationServer.translate("ST_POISON") + " " + str(int(s["poison_t"])))
	if int(s["stun"]) > 0:
		parts.append(TranslationServer.translate("ST_STUN"))
	if int(s["vuln"]) > 0:
		parts.append(TranslationServer.translate("ST_VULN") + " " + str(int(s["vuln"])))
	if int(s["weak"]) > 0:
		parts.append(TranslationServer.translate("ST_WEAK") + " " + str(int(s["weak"])))
	if int(s["taunt"]) > 0:
		parts.append(TranslationServer.translate("ST_TAUNT"))
	if u.revive and u.alive():
		parts.append(TranslationServer.translate("ST_UNDEAD"))
	return " · ".join(parts)
