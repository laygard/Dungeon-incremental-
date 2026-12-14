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
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)
	for hid in Game.unlocked_heroes():
		grid.add_child(_hero_card(Defs.hero_def(hid)))
	root.add_child(UIKit.button(tr("BTN_TO_FORGE"), func(): go("forge"), 18, 52))

func _hero_card(h: Dictionary) -> Control:
	var hid: String = h["id"]
	var cls: Dictionary = Defs.CLASSES[h["class"]]
	var p := UIKit.panel(h["accent"])
	p.custom_minimum_size = Vector2(550, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := UIKit.hbox(12)
	p.add_child(hb)
	var left := UIKit.vbox(2)
	hb.add_child(left)
	left.add_child(HeroArt.make(cls["shape"], h["accent"], 96))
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
	v.add_child(UIKit.label(head, 21, h["accent"], HORIZONTAL_ALIGNMENT_LEFT))
	if h.has("trait"):
		var td: Dictionary = Defs.TRAITS[h["trait"]]
		var val := Game.trait_value(hid, h["trait"])
		v.add_child(UIKit.label(tr(td["name"]) + ": " + tr(td["desc"]) % [int(round(val * 100.0))], 14, Defs.RARITY_COLORS[int(h["tier"])], HORIZONTAL_ALIGNMENT_LEFT))
	var st := Game.hero_stats(hid)
	v.add_child(UIKit.label(tr("HERO_LINE") % [lvl, Fmt.num(st["max_hp"]), Fmt.num(st["atk"])] + ("   " + tr("STARS") % [stars] if stars > 0 else ""), 16, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UIKit.bar(float(hd["xp"]), Defs.xp_needed(lvl), UIKit.BLUE, 8))
	var w := Game.hero_weapon(hid)
	v.add_child(UIKit.label(Game.weapon_name(w), 16, Defs.RARITY_COLORS[int(w["rarity"])], HORIZONTAL_ALIGNMENT_LEFT))
	var abil: Array = cls["abilities"].duplicate()
	abil.append_array(Defs.WEAPON_TYPES[cls["weapon"]]["abilities"])
	var names: Array = []
	for a in abil:
		names.append(tr(Defs.ABILITIES[a]["name"]))
	v.add_child(UIKit.label(", ".join(names), 13, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var need := Game.prestige_level(hid)
	if Game.can_prestige(hid):
		v.add_child(UIKit.accent_button(tr("BTN_PRESTIGE") % [int(Defs.STAR_BONUS * 100)], func():
			Game.prestige(hid)
			go("heroes", {"info": tr("PRESTIGE_OK") % [tr(h["name"]), int(Game.hero(hid)["stars"])]}), UIKit.GOLD, 16, 50))
	else:
		v.add_child(UIKit.label(tr("PRESTIGE_AT") % [need], 14, UIKit.DIM, HORIZONTAL_ALIGNMENT_LEFT))
	return p
