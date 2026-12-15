class_name WeaponCompare
extends RefCounted
## Seite-an-Seite-Vergleich einer Waffe mit der angelegten Waffe des Helden
## (Händler, gefundene Waffen im Lager, Anlegen-Dialog).

static func _t(k) -> String:
	return TranslationServer.translate(k)

## Vergleich: angelegte Waffe | Angebot – Stufe, Verbesserung, Stärke, Boni und was der Held gewinnt.
static func build(w: Dictionary, who: String) -> Control:
	var cur: Dictionary = Game.hero_weapon(who) if who != "" and Game.hero_unlocked(who) else {}
	var box := UIKit.vbox(2)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 1)
	box.add_child(grid)
	var cell := func(t: String, col: Color, align := HORIZONTAL_ALIGNMENT_RIGHT) -> void:
		var l := UIKit.label(t, 13, col, align)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		if align == HORIZONTAL_ALIGNMENT_LEFT:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
	var cmp_col := func(a: float, b: float) -> Color:
		return UIKit.GREEN if b > a + 0.0001 else (UIKit.RED if b < a - 0.0001 else UIKit.BONE)
	cell.call("", UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	cell.call(_t("CMP_NOW"), UIKit.GREY)
	cell.call(_t("CMP_NEW"), UIKit.GOLD)
	var has_cur := not cur.is_empty()
	var cr := int(cur.get("rarity", 0))
	cell.call(_t("CMP_RARITY"), UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	cell.call(_t(Defs.RARITY_KEYS[cr]) if has_cur else "–", Defs.RARITY_COLORS[cr] if has_cur else UIKit.DIM)
	cell.call(_t(Defs.RARITY_KEYS[int(w["rarity"])]), Defs.RARITY_COLORS[int(w["rarity"])])
	cell.call(_t("CMP_LEVEL"), UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	cell.call(str(int(cur.get("level", 0))) if has_cur else "–", UIKit.BONE)
	cell.call(str(int(w["level"])), cmp_col.call(float(cur.get("level", 0)), float(w["level"])))
	cell.call(_t("CMP_PLUS"), UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	cell.call("+%d" % int(cur.get("plus", 0)) if has_cur else "–", UIKit.BONE)
	cell.call("+%d" % int(w["plus"]), cmp_col.call(float(cur.get("plus", 0)), float(w["plus"])))
	var cm := Defs.weapon_mult(cur) if has_cur else 0.0
	var nm := Defs.weapon_mult(w)
	cell.call(_t("CMP_POWER"), UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	cell.call("×" + Fmt._dec(cm, 2) if has_cur else "–", UIKit.BONE)
	cell.call("×" + Fmt._dec(nm, 2), cmp_col.call(cm, nm))
	# Wachstum je Stufe: ab hier legt jede Stufe +8 % zu, jede Verbesserung +10 %
	cell.call(_t("CMP_NEXT"), UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	cell.call("×" + Fmt._dec(cm * 1.08, 2) if has_cur else "–", UIKit.GREY)
	cell.call("×" + Fmt._dec(nm * 1.08, 2), UIKit.GREY)
	var ca := ItemGen.affix_text(cur) if has_cur else ""
	var na := ItemGen.affix_text(w)
	if ca != "" or na != "":
		var al := UIKit.label(_t("CMP_BONUS_NOW") % [ca if ca != "" else "–"], 12, Color("c9a0ef"), HORIZONTAL_ALIGNMENT_LEFT)
		al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(al)
		var bl := UIKit.label(_t("CMP_BONUS_NEW") % [na if na != "" else "–"], 12, Color("c9a0ef"), HORIZONTAL_ALIGNMENT_LEFT)
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(bl)
	# Was der Held davon hat
	if has_cur and cm > 0.0:
		var st := Game.hero_stats(who)
		var ratio := nm / cm * (1.0 + ItemGen.bonus(w, "atk")) / (1.0 + ItemGen.bonus(cur, "atk"))
		var new_atk := float(st["atk"]) * ratio
		var pct := int(round((ratio - 1.0) * 100.0))
		var col: Color = UIKit.GREEN if pct > 0 else (UIKit.RED if pct < 0 else UIKit.GREY)
		var gl := UIKit.label(_t("CMP_ATK") % [Fmt.num(float(st["atk"])), Fmt.num(new_atk), ("+" if pct > 0 else "") + str(pct)], 14, col)
		gl.autowrap_mode = TextServer.AUTOWRAP_OFF
		box.add_child(gl)
		var hr := (1.0 + ItemGen.bonus(w, "hp")) / (1.0 + ItemGen.bonus(cur, "hp"))
		if absf(hr - 1.0) > 0.001:
			var hp_pct := int(round((hr - 1.0) * 100.0))
			box.add_child(UIKit.label(_t("CMP_HP") % [Fmt.num(float(st["max_hp"])), Fmt.num(float(st["max_hp"]) * hr), ("+" if hp_pct > 0 else "") + str(hp_pct)], 13, UIKit.GREEN if hp_pct > 0 else UIKit.RED))
	elif not has_cur:
		box.add_child(UIKit.label(_t("CMP_NONE"), 13, UIKit.GREY))
	return box
