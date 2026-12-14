extends Screen
## Auswahl des Dungeons (Dungeon-Kette).

func _init() -> void:
	nav_tab = "dungeons"
	nav_title = TranslationServer.translate("NAV_DUNGEON")

func build() -> void:
	root.add_child(UIKit.label(tr("DUNGEONS_SUB"), 22, UIKit.GREY))
	var list := scroll_area()
	var unlocked := int(Game.data["unlocked"])
	var first_btn: Control = null
	for i in Defs.DUNGEONS.size():
		var dg: Dictionary = Defs.DUNGEONS[i]
		var ok: bool = dg["playable"] and i < unlocked
		var p := UIKit.panel(dg["accent"] if ok else UIKit.DIM)
		list.add_child(p)
		var v := UIKit.vbox(6)
		p.add_child(v)
		var head := "%d · %s" % [i + 1, tr(dg["name"])]
		v.add_child(UIKit.label(head, 30, dg["accent"] if ok else UIKit.DIM))
		v.add_child(UIKit.label(tr(dg["desc"]), 20, UIKit.GREY if ok else UIKit.DIM))
		v.add_child(UIKit.label(tr("DG_INFO") % [int(dg["floors"]), Fmt.num(Defs.enemy_hp_mult(i, 1, 99))], 18, UIKit.GREY))
		if ok:
			var best := int(Game.data["best"].get(str(i), 0))
			if best > 0:
				v.add_child(UIKit.label(tr("DG_BEST") % [best], 18, UIKit.GOLD))
			var idx := i
			var eb := UIKit.accent_button(tr("BTN_ENTER"), func(): _enter(idx), dg["accent"], 28, 76)
			v.add_child(eb)
			if first_btn == null:
				first_btn = eb
		elif dg["playable"]:
			v.add_child(UIKit.label(tr("DG_LOCKED"), 20, UIKit.DIM))
	Tutorial.offer(self, [{"id": "dungeon", "target": first_btn, "tap": true}])

func _enter(i: int) -> void:
	var prob := Game.party_problem()
	if prob != "":
		main.message(tr("PARTY_T"), tr(prob), func(): go("tavern"))
		return
	Game.start_run(i)
	go("floor")
