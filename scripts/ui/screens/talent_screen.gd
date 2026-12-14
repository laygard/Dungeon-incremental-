extends Screen
## Seelen-Altar: permanente Talente.

func build() -> void:
	root.add_child(UIKit.title(tr("TALENTS_T"), UIKit.BLUE, 48))
	root.add_child(UIKit.label(tr("SOULS") + ": " + Fmt.num(float(Game.data["souls"])), 28, UIKit.BLUE))
	var list := scroll_area()
	for id in Defs.TALENTS.keys():
		var t: Dictionary = Defs.TALENTS[id]
		var lvl := Game.talent(id)
		var p := UIKit.panel(UIKit.BLUE)
		list.add_child(p)
		var v := UIKit.vbox(6)
		p.add_child(v)
		v.add_child(UIKit.label("%s  (%d/%d)" % [tr(t["name"]), lvl, int(t["max"])], 28, UIKit.BONE))
		v.add_child(UIKit.label(tr(t["desc"]), 20, UIKit.GREY))
		if lvl < int(t["max"]):
			var cost := Defs.talent_cost(id, lvl)
			var b := UIKit.button(tr("BUY_FOR") % [Fmt.num(cost), tr("SOULS")], func(): _buy(id), 24, 64)
			b.disabled = float(Game.data["souls"]) < cost
			v.add_child(b)
		else:
			v.add_child(UIKit.label(tr("MAXED"), 22, UIKit.GOLD))
	root.add_child(UIKit.button(tr("BACK"), func(): go("hub")))

func _buy(id: String) -> void:
	Game.buy_talent(id)
	go("talents")
