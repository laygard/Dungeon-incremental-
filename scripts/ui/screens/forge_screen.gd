extends Screen
## Schmiede: Waffen der Helden leveln, verbessern (+n), wechseln, kombinieren (3 → 1 höhere Seltenheit).
## Aufbau: oben Sammelaktionen, dann Amboss (kompakte Zeilen), dann je Held eine Waffenkarte.

func _init() -> void:
	building_id = "forge"
	nav_tab = "hub"
	nav_title = TranslationServer.translate("BLD_FORGE")

var tab := "weapons"
var pages := {}

func build() -> void:
	tab = String(params.get("tab", "weapons"))
	var groups := Game.merge_groups()
	var spare := Game.spare_weapons()
	root.add_child(UIKit.tab_bar([
		["weapons", tr("FT_WEAPONS")],
		["anvil", tr("FT_ANVIL"), groups.size()],
		["store", tr("FT_STORE"), spare.size()],
	], tab, _pick, UIKit.ORANGE))
	pages["weapons"] = _page_weapons()
	pages["anvil"] = _page_anvil(groups)
	pages["store"] = _page_store(spare)
	for id in pages.keys():
		root.add_child(pages[id])
		pages[id].visible = id == tab

func _pick(id: String) -> void:
	tab = id
	for k in pages.keys():
		pages[k].visible = k == id
	UIKit.fade_in(pages[id])
	if scroller:
		scroller.scroll_vertical = 0

## Neu aufbauen und im selben Tab bleiben.
func _reload(extra := {}) -> void:
	var p := {"tab": tab}
	p.merge(extra, true)
	go("forge", p)

func _page_weapons() -> Control:
	var v := UIKit.vbox(10)
	var grid := GridContainer.new()
	grid.columns = 1 if UIKit.portrait() else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	var heroes: Array = Game.unlocked_heroes().duplicate()
	var party: Array = Game.data["party"]
	heroes.sort_custom(func(a, b):
		var pa := party.has(a)
		var pb := party.has(b)
		if pa != pb:
			return pa
		return Defs.weapon_mult(Game.hero_weapon(a)) > Defs.weapon_mult(Game.hero_weapon(b)))
	for hid in heroes:
		grid.add_child(_weapon_card(hid, party.has(hid)))
	return v

func _page_anvil(groups: Array) -> Control:
	var anvil := UIKit.panel(UIKit.ORANGE)
	var av := UIKit.vbox(8)
	anvil.add_child(av)
	var ah := UIKit.hbox(12)
	av.add_child(ah)
	ah.add_child(Chrome.icon("anvil", 48))
	var at := UIKit.vbox(0)
	at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ah.add_child(at)
	at.add_child(UIKit.label(tr("MERGE_T"), 22, UIKit.ORANGE, HORIZONTAL_ALIGNMENT_LEFT))
	var md := UIKit.label(tr("MERGE_D2"), 15, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	md.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	at.add_child(md)
	if groups.is_empty():
		var none := UIKit.label(tr("MERGE_NONE"), 16, UIKit.DIM, HORIZONTAL_ALIGNMENT_LEFT)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		av.add_child(none)
	if groups.size() > 1:
		av.add_child(UIKit.accent_button(tr("MERGE_ALL") % [groups.size()], func():
			var n := Game.merge_all()
			_reload({"info": tr("MERGE_ALL_OK") % [n]}), UIKit.ORANGE, 18, 54))
	for g in groups:
		av.add_child(_merge_row(g))
	return anvil

## Lager: ungenutzte Waffen ansehen, beste ausrüsten, Rest einschmelzen.
func _page_store(spare: Array) -> Control:
	var v := UIKit.vbox(10)
	var total := 0.0
	for w in spare:
		total += Game.melt_value(w)
	var row := UIKit.hbox(10)
	v.add_child(row)
	var best := UIKit.button(tr("BTN_EQUIP_BEST"), func():
		Game.equip_best_all()
		_reload({"info": tr("EQUIP_BEST_OK")}), 18, 64)
	best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(best)
	var melt := UIKit.accent_button(tr("BTN_MELT2") % [Fmt.num(total), spare.size()], func():
		var g := Game.melt_spares()
		_reload({"info": tr("MELT_OK") % [Fmt.num(g)]}), UIKit.ORANGE, 18, 64)
	melt.disabled = spare.is_empty()
	melt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(melt)
	var hint := UIKit.label(tr("STORE_HINT"), 15, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	if spare.is_empty():
		v.add_child(UIKit.label(tr("STORE_EMPTY"), 17, UIKit.DIM))
		return v
	var list := spare.duplicate()
	list.sort_custom(func(a, b): return Defs.weapon_mult(a) > Defs.weapon_mult(b))
	var grid := GridContainer.new()
	grid.columns = 2 if UIKit.portrait() else 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for w in list:
		var rc: Color = Defs.RARITY_COLORS[int(w["rarity"])]
		var c := PanelContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", UIKit.box(Color(rc.r, rc.g, rc.b, 0.10), Color(rc.r, rc.g, rc.b, 0.6), 2, 0, 8))
		var h := UIKit.hbox(8)
		c.add_child(h)
		h.add_child(Chrome.icon("w_" + String(w["type"]), 36))
		var tv := UIKit.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tv)
		var nm := UIKit.label(tr(Defs.WEAPON_TYPES[w["type"]]["name"]), 16, rc, HORIZONTAL_ALIGNMENT_LEFT)
		nm.autowrap_mode = TextServer.AUTOWRAP_OFF
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.clip_text = true
		tv.add_child(nm)
		var sub := "Lv %d%s  ·  ×%s" % [int(w["level"]), ("  +%d" % int(w["plus"])) if int(w["plus"]) > 0 else "", Fmt._dec(Defs.weapon_mult(w), 2)]
		tv.add_child(UIKit.label(sub, 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
		# Vergleich mit der angelegten Waffe dieser Art
		var gain := Game.weapon_gain(w)
		if gain > 0.005:
			var gl := UIKit.label(tr("W_BETTER") % int(round(gain * 100.0)), 14, UIKit.GREEN, HORIZONTAL_ALIGNMENT_LEFT)
			gl.autowrap_mode = TextServer.AUTOWRAP_OFF
			tv.add_child(gl)
			c.add_theme_stylebox_override("panel", UIKit.box(Color(0.2, 0.6, 0.3, 0.16), UIKit.GREEN, 2, 0, 8))
		grid.add_child(c)
	return v

## Eine Zeile im Amboss: Symbol, Art + Seltenheit → nächste, Knopf mit Preis.
func _merge_row(g: Dictionary) -> Control:
	var r: int = g["rarity"]
	var wt: String = Defs.WEAPON_TYPES[g["type"]]["name"]
	var cost := Game.merge_cost(r)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.25), Color(1, 1, 1, 0.06), 1, 0, 8))
	var h := UIKit.hbox(10)
	p.add_child(h)
	h.add_child(Chrome.icon("w_" + String(g["type"]), 40))
	var v := UIKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var nm := UIKit.label(tr(wt) + "  ×%d" % int(g["count"]), 18, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.clip_text = true
	v.add_child(nm)
	var rr := UIKit.hbox(6)
	v.add_child(rr)
	rr.add_child(UIKit.label(tr(Defs.RARITY_KEYS[r]), 15, Defs.RARITY_COLORS[r], HORIZONTAL_ALIGNMENT_LEFT))
	rr.add_child(UIKit.label("→", 15, UIKit.GREY))
	rr.add_child(UIKit.label(tr(Defs.RARITY_KEYS[r + 1]), 15, Defs.RARITY_COLORS[r + 1], HORIZONTAL_ALIGNMENT_LEFT))
	var mm := Defs.merge_mats(r)
	v.add_child(Chrome.mat_row(mm, 13))
	var b := UIKit.accent_button(tr("BTN_MERGE") % [Fmt.num(cost)], func(): _merge(g["type"], r), Defs.RARITY_COLORS[r + 1], 16, 52)
	b.custom_minimum_size.x = 150
	b.disabled = float(Game.data["vault"]) < cost or not Game.has_mats(mm)
	h.add_child(b)
	return p

func _weapon_card(hid: String, in_party: bool) -> Control:
	var h := Defs.hero_def(hid)
	var cls: Dictionary = Defs.CLASSES[h["class"]]
	var w := Game.hero_weapon(hid)
	var rc: Color = Defs.RARITY_COLORS[int(w["rarity"])]
	var p := UIKit.panel(rc if in_party else Color(rc.r, rc.g, rc.b, 0.45), UIKit.PANEL, 12)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(6)
	p.add_child(v)
	# Kopf: Symbol | Name + Held | Stärke
	var hb := UIKit.hbox(10)
	v.add_child(hb)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color(rc.r, rc.g, rc.b, 0.18), rc, 2, 0, 4))
	frame.add_child(Chrome.icon("w_" + String(cls["weapon"]), 48))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(frame)
	var tv := UIKit.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(tv)
	var nm := UIKit.label(Game.weapon_name(w), 19, rc, HORIZONTAL_ALIGNMENT_LEFT)
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.clip_text = true
	tv.add_child(nm)
	var who := tr(h["name"]).split(" ")[0] + ("  ·  " + tr("IN_PARTY") if in_party else "")
	tv.add_child(UIKit.label(who, 15, h["accent"] if in_party else UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var pw := UIKit.vbox(0)
	hb.add_child(pw)
	pw.add_child(UIKit.label("×" + Fmt._dec(Defs.weapon_mult(w), 2), 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	pw.add_child(UIKit.label(tr("FORGE_POWER"), 13, UIKit.GREY, HORIZONTAL_ALIGNMENT_RIGHT))
	# EP-Leiste mit Text
	var need := Defs.weapon_xp_needed(int(w["level"]))
	var xr := UIKit.hbox(8)
	v.add_child(xr)
	var bar := UIKit.bar(float(w.get("xp", 0.0)), need, UIKit.BLUE, 8)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xr.add_child(bar)
	xr.add_child(UIKit.label(tr("EP_SHORT") % [Fmt.num(float(w.get("xp", 0.0))), Fmt.num(need)], 13, UIKit.GREY))
	# Knöpfe: Leveln (Gold) · Verbessern (Blau) · Wechseln (schmal)
	var row := UIKit.hbox(8)
	v.add_child(row)
	var lc := Game.weapon_level_cost(w)
	var b1 := UIKit.accent_button(tr("BTN_WLEVEL2") % [int(w["level"]) + 1, Fmt.num(lc)], func():
		Game.level_weapon(w)
		_reload(), UIKit.GOLD, 16, 54)
	var lm := Defs.weapon_level_mats(w)
	b1.disabled = float(Game.data["vault"]) < lc or not Game.has_mats(lm)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b1)
	var uc := Defs.upgrade_cost(w)
	var b2 := UIKit.accent_button(tr("BTN_UPGRADE2") % [int(w["plus"]) + 1, Fmt.num(uc), Fmt.pct(Game.upgrade_chance(int(w["plus"])))], func(): _upgrade(w), UIKit.BLUE, 16, 54)
	var um := Defs.upgrade_mats(w)
	b2.disabled = float(Game.data["vault"]) < uc or not Game.has_mats(um)
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b2)
	var count := Game.weapons_of_type(cls["weapon"]).size()
	if count > 1:
		var b3 := UIKit.button(tr("BTN_SWITCH2") % [count], func():
			Game.cycle_weapon(hid)
			_reload(), 16, 54)
		b3.custom_minimum_size.x = 96
		row.add_child(b3)
	# Materialbedarf unter den Knöpfen (links: Stufe, rechts: +n)
	var mrow := UIKit.hbox(8)
	v.add_child(mrow)
	var ml := Chrome.mat_row(lm, 13)
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ml.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_child(ml)
	var mu := Chrome.mat_row(um, 13)
	mu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mu.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_child(mu)
	if count > 1:
		var sp := Control.new()
		sp.custom_minimum_size.x = 96
		mrow.add_child(sp)
	return p

func _merge(wtype: String, rarity: int) -> void:
	var w := Game.merge(wtype, rarity)
	if w.is_empty():
		return
	_reload({"info": tr("MERGE_OK") % [Game.weapon_name(w)]})

func _upgrade(w: Dictionary) -> void:
	var res := Game.upgrade_weapon(w)
	var msg := ""
	var col := UIKit.GOLD
	match res:
		"ok": msg = tr("UPG_OK") % [int(w["plus"])]
		"fail":
			msg = tr("UPG_FAIL")
			col = UIKit.GREY
		"down":
			msg = tr("UPG_DOWN") % [int(w["plus"])]
			col = UIKit.RED
	_reload({"info": msg, "col": col})
