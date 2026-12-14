class_name RunHeader
extends PanelContainer
## Kopfzeile während eines Runs: Dungeon, Etage, Beutel, Gier.

func _init() -> void:
	var r := Game.run
	var dg: Dictionary = Defs.DUNGEONS[r.dungeon]
	add_theme_stylebox_override("panel", UIKit.box(UIKit.PANEL, dg["accent"], 3, 5, 10))
	var v := UIKit.vbox(2)
	add_child(v)
	var where := tr("FLOOR_OF") % [r.depth, r.floors()]
	if r.in_abyss():
		where = tr("ABYSS_FLOOR") % [r.depth - r.floors()]
	v.add_child(UIKit.label(tr(dg["name"]).to_upper() + "  ·  " + where, 24, dg["accent"]))
	var h := UIKit.hbox(8)
	v.add_child(h)
	var bag := UIKit.label(tr("BAG") + ": " + Fmt.num(r.bag) + (("  +" + str(r.items.size()) + " " + tr("ITEMS")) if not r.items.is_empty() else ""), 22, UIKit.GOLD)
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(bag)
	var greed := UIKit.label(tr("GREED") + ": " + str(r.greed) + "  (×" + Fmt._dec(r.greed_mult(), 1) + ")", 22, UIKit.RED)
	greed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(greed)
