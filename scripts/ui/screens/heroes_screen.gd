extends Screen
## Helden & Schmiede: Level, Waffen aufwerten, verbessern (+n Glücksspiel), wechseln.

var info: Label

func build() -> void:
	root.add_child(UIKit.title(tr("HEROES_T"), UIKit.GOLD, 48))
	root.add_child(UIKit.label(tr("VAULT") + ": " + Fmt.num(float(Game.data["vault"])) + " " + tr("GOLD"), 26, UIKit.GOLD))
	info = UIKit.label(String(params.get("info", "")), 22, UIKit.BONE)
	root.add_child(info)
	var list := scroll_area()
	for h in Defs.HEROES:
		if Game.hero_unlocked(h["id"]):
			list.add_child(_hero_card(h))
	var spare := Game.spare_weapons()
	var inv := UIKit.panel(UIKit.DIM)
	list.add_child(inv)
	var iv := UIKit.vbox(8)
	inv.add_child(iv)
	iv.add_child(UIKit.label(tr("SPARE_WEAPONS") % [spare.size()], 24))
	var row := UIKit.hbox(10)
	iv.add_child(row)
	var best := UIKit.button(tr("BTN_EQUIP_BEST"), func():
		Game.equip_best_all()
		go("heroes"), 22, 64)
	best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(best)
	var total := 0.0
	for w in spare:
		total += Game.melt_value(w)
	var melt := UIKit.button(tr("BTN_MELT") % [Fmt.num(total)], func():
		Game.melt_spares()
		go("heroes"), 22, 64)
	melt.disabled = spare.is_empty()
	melt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(melt)
	root.add_child(UIKit.button(tr("BACK"), func(): go("hub")))

func _hero_card(h: Dictionary) -> Control:
	var hid: String = h["id"]
	var cls: Dictionary = Defs.CLASSES[h["class"]]
	var p := UIKit.panel(h["accent"])
	var hb := UIKit.hbox(12)
	p.add_child(hb)
	hb.add_child(HeroArt.make(cls["shape"], h["accent"], 120))
	var v := UIKit.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(v)
	var hd := Game.hero(hid)
	var lvl := int(hd["level"])
	v.add_child(UIKit.label("%s – %s" % [tr(h["name"]), tr(cls["name"])], 26, h["accent"], HORIZONTAL_ALIGNMENT_LEFT))
	var st := Game.hero_stats(hid)
	v.add_child(UIKit.label(tr("HERO_LINE") % [lvl, Fmt.num(st["max_hp"]), Fmt.num(st["atk"])], 20, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UIKit.bar(float(hd["xp"]), Defs.xp_needed(lvl), UIKit.BLUE, 10))
	var w := Game.hero_weapon(hid)
	v.add_child(UIKit.label(Game.weapon_name(w), 22, Defs.RARITY_COLORS[int(w["rarity"])], HORIZONTAL_ALIGNMENT_LEFT))
	var abil: Array = cls["abilities"].duplicate()
	abil.append_array(Defs.WEAPON_TYPES[cls["weapon"]]["abilities"])
	var names: Array = []
	for a in abil:
		names.append(tr(Defs.ABILITIES[a]["name"]))
	v.add_child(UIKit.label(", ".join(names), 17, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var row := UIKit.hbox(8)
	v.add_child(row)
	var lc := Defs.weapon_level_cost(w)
	var b1 := UIKit.button(tr("BTN_WLEVEL") % [Fmt.num(lc)], func():
		Game.level_weapon(w)
		go("heroes"), 18, 64)
	b1.disabled = float(Game.data["vault"]) < lc
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b1)
	var uc := Defs.upgrade_cost(w)
	var ch := Defs.upgrade_chance(int(w["plus"]))
	var b2 := UIKit.button(tr("BTN_UPGRADE") % [int(w["plus"]) + 1, Fmt.num(uc), Fmt.pct(ch)], func(): _upgrade(w), 18, 64)
	b2.disabled = float(Game.data["vault"]) < uc
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b2)
	var count := Game.weapons_of_type(cls["weapon"]).size()
	if count > 1:
		v.add_child(UIKit.button(tr("BTN_SWITCH") % [count], func():
			Game.cycle_weapon(hid)
			go("heroes"), 18, 54))
	return p

func _upgrade(w: Dictionary) -> void:
	var res := Game.upgrade_weapon(w)
	var msg := ""
	match res:
		"ok": msg = tr("UPG_OK") % [int(w["plus"])]
		"fail": msg = tr("UPG_FAIL")
		"down": msg = tr("UPG_DOWN") % [int(w["plus"])]
	go("heroes", {"info": msg})
