extends Screen
## Schmiede: Waffen der Helden leveln, verbessern (+n), wechseln, kombinieren (3 → 1 höhere Seltenheit).

func _init() -> void:
	nav_tab = "hub"
	nav_title = TranslationServer.translate("BLD_FORGE")

func build() -> void:
	var info := UIKit.label(String(params.get("info", "")), 20, UIKit.GOLD)
	root.add_child(info)
	# --- Amboss: Kombinieren ---
	var anvil := UIKit.panel(UIKit.ORANGE)
	root.add_child(anvil)
	var av := UIKit.vbox(8)
	anvil.add_child(av)
	var ah := UIKit.hbox(12)
	av.add_child(ah)
	ah.add_child(Chrome.icon("anvil", 56))
	var at := UIKit.vbox(2)
	at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ah.add_child(at)
	at.add_child(UIKit.label(tr("MERGE_T"), 24, UIKit.ORANGE, HORIZONTAL_ALIGNMENT_LEFT))
	at.add_child(UIKit.label(tr("MERGE_D"), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var groups := Game.merge_groups()
	if groups.is_empty():
		av.add_child(UIKit.label(tr("MERGE_NONE"), 17, UIKit.DIM))
	for g in groups:
		var r: int = g["rarity"]
		var wt: String = tr(Defs.WEAPON_TYPES[g["type"]]["name"])
		var cost := Game.merge_cost(r)
		var b := UIKit.accent_button(tr("MERGE_BTN") % [int(g["count"]), tr(Defs.RARITY_KEYS[r]), wt, tr(Defs.RARITY_KEYS[r + 1]), Fmt.num(cost)],
			func(): _merge(g["type"], r), Defs.RARITY_COLORS[r + 1], 18, 56)
		b.disabled = float(Game.data["vault"]) < cost
		av.add_child(b)
	# --- Waffen der Helden ---
	var grid := GridContainer.new()
	grid.columns = 1 if UIKit.portrait() else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)
	for hid in Game.unlocked_heroes():
		grid.add_child(_weapon_card(hid))
	# --- Ersatzwaffen ---
	var spare := Game.spare_weapons()
	var row := UIKit.hbox(10)
	root.add_child(row)
	var best := UIKit.button(tr("BTN_EQUIP_BEST"), func():
		Game.equip_best_all()
		go("forge"), 18, 56)
	best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(best)
	var total := 0.0
	for w in spare:
		total += Game.melt_value(w)
	var melt := UIKit.button(tr("BTN_MELT") % [Fmt.num(total)] + "  (" + tr("SPARE_WEAPONS") % [spare.size()] + ")", func():
		Game.melt_spares()
		go("forge"), 18, 56)
	melt.disabled = spare.is_empty()
	melt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(melt)
	root.add_child(UIKit.button(tr("BACK_TOWN"), func(): go("hub"), 18, 52))

func _weapon_card(hid: String) -> Control:
	var h := Defs.hero_def(hid)
	var cls: Dictionary = Defs.CLASSES[h["class"]]
	var w := Game.hero_weapon(hid)
	var rc: Color = Defs.RARITY_COLORS[int(w["rarity"])]
	var p := UIKit.panel(rc)
	p.custom_minimum_size = Vector2(minf(550, UIKit.view_size().x - 56.0), 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := UIKit.hbox(12)
	p.add_child(hb)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color(rc.r, rc.g, rc.b, 0.18), rc, 2, 0, 6))
	frame.add_child(Chrome.icon("w_" + String(cls["weapon"]), 64))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(frame)
	var v := UIKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(v)
	v.add_child(UIKit.label(Game.weapon_name(w), 19, rc, HORIZONTAL_ALIGNMENT_LEFT))
	var need := Defs.weapon_xp_needed(int(w["level"]))
	v.add_child(UIKit.label(tr(h["name"]).split(" ")[0] + "  ·  ×" + Fmt._dec(Defs.weapon_mult(w), 2) + "  ·  " + tr("EP_SHORT") % [Fmt.num(float(w.get("xp", 0.0))), Fmt.num(need)], 17, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UIKit.bar(float(w.get("xp", 0.0)), need, UIKit.BLUE, 10))
	var row := UIKit.hbox(6)
	v.add_child(row)
	var lc := Game.weapon_level_cost(w)
	var b1 := UIKit.button(tr("BTN_WLEVEL") % [Fmt.num(lc)], func():
		Game.level_weapon(w)
		go("forge"), 15, 54)
	b1.disabled = float(Game.data["vault"]) < lc
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b1)
	var uc := Defs.upgrade_cost(w)
	var b2 := UIKit.button(tr("BTN_UPGRADE") % [int(w["plus"]) + 1, Fmt.num(uc), Fmt.pct(Game.upgrade_chance(int(w["plus"])))], func(): _upgrade(w), 15, 54)
	b2.disabled = float(Game.data["vault"]) < uc
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b2)
	var count := Game.weapons_of_type(cls["weapon"]).size()
	if count > 1:
		var b3 := UIKit.button(tr("BTN_SWITCH") % [count], func():
			Game.cycle_weapon(hid)
			go("forge"), 15, 54)
		row.add_child(b3)
	return p

func _merge(wtype: String, rarity: int) -> void:
	var w := Game.merge(wtype, rarity)
	if w.is_empty():
		return
	go("forge", {"info": tr("MERGE_OK") % [Game.weapon_name(w)]})

func _upgrade(w: Dictionary) -> void:
	var res := Game.upgrade_weapon(w)
	var msg := ""
	match res:
		"ok": msg = tr("UPG_OK") % [int(w["plus"])]
		"fail": msg = tr("UPG_FAIL")
		"down": msg = tr("UPG_DOWN") % [int(w["plus"])]
	go("forge", {"info": msg})
