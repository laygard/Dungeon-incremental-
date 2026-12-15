extends Screen
## Helden: Stufe, Werte, Eigenschaft, Sterne – und Aufstieg (Prestige) für dauerhafte Stärke.

func _init() -> void:
	nav_tab = "heroes"
	nav_title = TranslationServer.translate("NAV_HEROES")

func build() -> void:
	var info := String(params.get("info", ""))
	if info != "":
		root.add_child(UIKit.label(info, 20, UIKit.GOLD))
	root.add_child(UIKit.label(tr("HEROES_SUB") % [Defs.PRESTIGE_LEVEL, int(Defs.STAR_BONUS * 100)], 16, UIKit.GREY))
	var por := UIKit.portrait()
	root.add_child(UIKit.paged("heroes", Game.unlocked_heroes(), func(hid): return _hero_card(Defs.hero_def(hid)),
		5 if por else 4, 1 if por else 2, 12))
	root.add_child(UIKit.button(tr("BTN_TO_FORGE"), func(): go("forge"), 18, 52))

func _hero_card(h: Dictionary) -> Control:
	var hid: String = h["id"]
	var cls: Dictionary = Defs.CLASSES[h["class"]]
	var grade := clampi(Defs.hero_grade(hid), 0, 4)
	var gcol: Color = Defs.GRADE_COLORS[grade]
	var p := UIKit.panel(gcol)
	p.custom_minimum_size = Vector2(minf(550, UIKit.view_size().x - 56.0), 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := UIKit.hbox(12)
	p.add_child(hb)
	var left := UIKit.vbox(2)
	hb.add_child(left)
	left.add_child(HeroArt.hero(hid, 96))
	var gl := UIKit.label("★".repeat(Defs.GRADE_STARS[grade]), 15, gcol)
	left.add_child(gl)
	left.add_child(UIKit.label(tr(Defs.TIER_KEYS[grade]), 13, gcol))
	# Evolutionsstufe des Bildes (Rekrut → Legende)
	var ev := Game.hero_evo(hid)
	var el := UIKit.label(tr("EVO_%d" % ev), 13, HeroArt.EVO_COLS[ev] if ev > 0 else UIKit.GREY)
	el.autowrap_mode = TextServer.AUTOWRAP_OFF
	left.add_child(el)
	var stars := int(Game.hero(hid).get("stars", 0))
	if stars > 0:
		var sr := UIKit.hbox(0)
		sr.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in mini(stars, 5):
			sr.add_child(Chrome.icon("coins", 18))
		if stars > 5:
			sr.add_child(UIKit.label("+%d" % (stars - 5), 13, UIKit.GOLD))
		left.add_child(sr)
	var v := UIKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(v)
	var hd := Game.hero(hid)
	var lvl := int(hd["level"])
	var head := tr(h["name"]) + " – " + tr(cls["name"])
	v.add_child(UIKit.label(head, 24, h["accent"], HORIZONTAL_ALIGNMENT_LEFT))
	if h.has("trait"):
		var td: Dictionary = Defs.TRAITS[h["trait"]]
		var val := Game.trait_value(hid, h["trait"])
		var tt := tr(td["name"])
		if String(h.get("trait2", "")) != "":
			tt += " · " + tr(Defs.TRAITS[h["trait2"]]["name"])
			val = maxf(val, Game.trait_value(hid, h["trait2"]))
		v.add_child(UIKit.label(tt + " +" + str(int(round(val * 100.0))) + " %", 17, gcol, HORIZONTAL_ALIGNMENT_LEFT))
	var st := Game.hero_stats(hid)
	v.add_child(UIKit.label(tr("HERO_LINE") % [lvl, Fmt.num(st["max_hp"]), Fmt.num(st["atk"])] + ("   " + tr("STARS") % [stars] if stars > 0 else ""), 16, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UIKit.bar(float(hd["xp"]), Defs.xp_needed(lvl), UIKit.BLUE, 10))
	var w := Game.hero_weapon(hid)
	v.add_child(UIKit.label(Game.weapon_name(w), 16, Defs.RARITY_COLORS[int(w["rarity"])], HORIZONTAL_ALIGNMENT_LEFT))
	if Game.can_prestige(hid):
		v.add_child(UIKit.accent_button(tr("BTN_PRESTIGE") % [int(Defs.STAR_BONUS * 100)], func():
			Game.prestige(hid)
			go("heroes", {"info": tr("PRESTIGE_OK") % [tr(h["name"]), int(Game.hero(hid)["stars"])]}), UIKit.GOLD, 16, 50))
	return p
