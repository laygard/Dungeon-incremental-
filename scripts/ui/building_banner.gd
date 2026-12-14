class_name BuildingBanner
extends RefCounted
## Ausbau-Leiste oben in jedem Gebäude: Evolutionsstufe (Sterne statt Zahl), aktueller Effekt,
## Knopf zum Ausbauen. Nach dem Ausbau wird der Bildschirm neu aufgebaut.

static func make(id: String, screen: Screen) -> Control:
	var b: Dictionary = Defs.BUILDINGS[id]
	var lvl := Game.building_level(id)
	var st := Defs.building_stage(id, lvl)
	var col: Color = [UIKit.GREY, UIKit.BONE, UIKit.GREEN, UIKit.BLUE, Color("b06cd6"), UIKit.GOLD][st]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.3), Color(col.r, col.g, col.b, 0.5), 2, 0, 10))
	var h := UIKit.hbox(10)
	p.add_child(h)
	h.add_child(Chrome.icon(b["icon"], 44))
	var v := UIKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var head := UIKit.hbox(8)
	v.add_child(head)
	head.add_child(UIKit.label(tr_(b["name"]), 19, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
	head.add_child(UIKit.label(tr_("STAGE_%d" % st), 15, col, HORIZONTAL_ALIGNMENT_LEFT))
	# Fortschritt bis zum Prachtbau als kleine Pips
	var pips := UIKit.hbox(3)
	v.add_child(pips)
	for i in int(b["max"]):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12 if int(b["max"]) <= 5 else 7, 5)
		pip.color = col if i < lvl else Color(1, 1, 1, 0.12)
		pips.add_child(pip)
	var eff := UIKit.label(effect_text(id, lvl), 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(eff)
	var mc := Defs.building_mats(id, lvl)
	if not Game.building_maxed(id) and not mc.is_empty():
		var mr := Chrome.mat_row(mc, 14)
		v.add_child(mr)
	if Game.building_maxed(id):
		h.add_child(UIKit.label(tr_("BLD_MAXED"), 16, UIKit.GOLD))
	else:
		var cost := Game.building_next_cost(id)
		var nst := Defs.building_stage(id, lvl + 1)
		var txt := tr_("BTN_BUILD2") % [Fmt.num(cost)]
		if nst > st:
			txt = tr_("BTN_EVOLVE") % [Fmt.num(cost)]
		var up := UIKit.accent_button(txt, func():
			if Game.upgrade_building(id):
				var msg := tr_("BUILT_OK") if Defs.building_stage(id, Game.building_level(id)) == st else tr_("EVOLVED_OK") % [tr_("STAGE_%d" % Defs.building_stage(id, Game.building_level(id)))]
				var pp: Dictionary = screen.params.duplicate()
				pp["info"] = msg
				if "tab" in screen:
					pp["tab"] = screen.get("tab")
				screen.go(screen.main.current_name, pp), UIKit.GOLD if nst > st else UIKit.GREEN, 15, 56)
		up.custom_minimum_size.x = 140
		up.disabled = float(Game.data["vault"]) < cost or not Game.has_mats(mc)
		h.add_child(up)
	return p

static func tr_(k: String) -> String:
	return TranslationServer.translate(k)

static func effect_text(id: String, lvl: int) -> String:
	var l := maxi(1, lvl)
	match id:
		"tavern":
			return tr_("BLD_TAVERN_D") % [Game.expedition_slots()]
		"forge":
			return tr_("BLD_FORGE_D") % [mini(50, 5 * (l - 1)), 3 * (l - 1)]
		"store":
			return tr_("BLD_STORE_D") % [2 + lvl]
		"merchant":
			return tr_("BLD_MERCHANT_D") % [3 + l / 2]
		"guild":
			return tr_("BLD_GUILD_D") % [2 * (l - 1)]
		"temple":
			return tr_("BLD_TEMPLE_D") % [10 * (l - 1)]
		"treasury":
			return tr_("BLD_TREASURY_D") % [Fmt.num(Defs.treasury_rate(l) * Game.gold_mult())]
	return ""
