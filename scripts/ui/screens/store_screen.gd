extends Screen
## Krämerladen: Verbrauchsgüter für Runs (Tränke, Bomben, Riechsalz, Laternen).

func _init() -> void:
	building_id = "store"
	nav_tab = "hub"
	nav_title = TranslationServer.translate("BLD_STORE")

func build() -> void:
	root.add_child(UIKit.label(tr("STORE_SUB") % [Game.item_cap()], 18, UIKit.GREY))
	var grid := GridContainer.new()
	grid.columns = 1 if UIKit.portrait() else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)
	for id in Defs.ITEM_ORDER:
		grid.add_child(_item_card(id))
	root.add_child(UIKit.button(tr("BACK_TOWN"), func(): go("hub"), 18, 52))

func _item_card(id: String) -> Control:
	var it: Dictionary = Defs.ITEMS[id]
	var p := UIKit.panel(UIKit.GREEN)
	p.custom_minimum_size = Vector2(minf(550, UIKit.view_size().x - 56.0), 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := UIKit.hbox(12)
	p.add_child(hb)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.12), 2, 0, 6))
	frame.add_child(Chrome.icon(it["icon"], 64))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(frame)
	var v := UIKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(v)
	var head := UIKit.hbox(8)
	v.add_child(head)
	var n := UIKit.label(tr(it["name"]), 20, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(n)
	head.add_child(UIKit.label("%d/%d" % [Game.item_count(id), Game.item_cap()], 18, UIKit.GOLD))
	v.add_child(UIKit.label(tr(it["desc"]), 15, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var price := Game.item_price(id)
	var b := UIKit.accent_button(tr("BTN_BUY") % [Fmt.num(price)], func():
		Game.buy_item(id)
		go("store"), UIKit.GOLD, 17, 50)
	b.disabled = Game.item_count(id) >= Game.item_cap() or float(Game.data["vault"]) < price
	v.add_child(b)
	return p
