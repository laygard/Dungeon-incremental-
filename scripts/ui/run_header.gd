class_name RunHeader
extends PanelContainer
## Kopfzeile während eines Runs: Dungeon, Etage, Beutel, Gier.

func _init() -> void:
	var r := Game.run
	var dg: Dictionary = Defs.DUNGEONS[r.dungeon]
	add_theme_stylebox_override("panel", UIKit.box(UIKit.PANEL, dg["accent"], 3, 5, 6))
	var pt := UIKit.portrait()
	var h := UIKit.hbox(16)
	var row := h
	if pt:
		var v := UIKit.vbox(2)
		add_child(v)
		v.add_child(h)
		row = UIKit.hbox(12)
		v.add_child(row)
	else:
		add_child(h)
	var where := tr("FLOOR_OF") % [r.depth, r.floors()]
	if r.is_main():
		var next_rest := (r.depth + Defs.MAIN_CHAPTER - 1) / Defs.MAIN_CHAPTER * Defs.MAIN_CHAPTER
		where = tr("MAIN_FLOOR") % [r.depth, next_rest]
	elif r.in_abyss():
		where = tr("ABYSS_FLOOR") % [r.depth - r.floors()]
	var nm := tr(dg["name"]).to_upper()
	if r.is_main():
		nm = tr("MAIN_T").to_upper() + " · " + tr(dg["name"])
	var col: Color = dg["accent"]
	if r.element() != "none":
		nm = tr(Defs.element(r.element())["name"]).to_upper() + ": " + nm
		col = Defs.element(r.element())["accent"]
	if r.tier() > 0:
		nm += " (" + tr(Defs.tier(r.tier())["name"]) + ")"
	var title := UIKit.label(nm + "  ·  " + where, 20 if pt else 22, col)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF   # lange Titel kürzen statt umbrechen (sonst unsichtbar)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(title)
	var bag := UIKit.label(tr("BAG") + ": " + Fmt.num(r.bag) + (("  +" + str(r.items.size()) + " " + tr("ITEMS")) if not r.items.is_empty() else ""), 18 if pt else 20, UIKit.GOLD)
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bag)
	var greed := UIKit.label(tr("GREED") + ": " + str(r.greed) + "  (×" + Fmt._dec(r.greed_mult(), 1) + ")", 18 if pt else 20, UIKit.RED)
	greed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(greed)
