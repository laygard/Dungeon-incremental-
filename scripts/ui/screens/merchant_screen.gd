extends Screen
## Waffenhändler: wechselndes Angebot alle 4 Stunden, neu würfeln gegen Gold.

var timer: Label

func _init() -> void:
	building_id = "merchant"
	nav_tab = "hub"
	nav_title = TranslationServer.translate("BLD_MERCHANT")

func build() -> void:
	var head := UIKit.hbox(10)
	root.add_child(head)
	timer = UIKit.label("", 18, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	timer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(timer)
	var rr := UIKit.button(tr("BTN_REROLL") % [Fmt.num(Game.reroll_cost())], func():
		Game.reroll_merchant()
		go("merchant"), 17, 50)
	rr.disabled = float(Game.data["vault"]) < Game.reroll_cost()
	head.add_child(rr)
	var grid := GridContainer.new()
	grid.columns = 2 if UIKit.portrait() else 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)
	var offers := Game.merchant_offers()
	for i in offers.size():
		grid.add_child(_offer_card(i, offers[i]))
	root.add_child(UIKit.button(tr("BACK_TOWN"), func(): go("hub"), 18, 52))

func _process(_d: float) -> void:
	if timer:
		var s := int(Game.offer_time_left())
		timer.text = tr("NEW_OFFERS_IN") % ["%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]]

func _offer_card(i: int, o: Dictionary) -> Control:
	var w: Dictionary = o["w"]
	var r := int(w["rarity"])
	var rc: Color = Defs.RARITY_COLORS[r]
	var p := UIKit.panel(rc)
	p.custom_minimum_size = Vector2(318 if UIKit.portrait() else 360, 0)
	var v := UIKit.vbox(6)
	p.add_child(v)
	var ic := Chrome.icon("w_" + String(w["type"]), 80)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	v.add_child(UIKit.label(Game.weapon_name(w), 18, rc))
	var who := Game.hero_for_weapon_type(w["type"])
	v.add_child(UIKit.label(tr("FOR_HERO") % [tr(Defs.hero_def(who)["name"]) if who != "" else "-"] + " · ×" + Fmt._dec(Defs.weapon_mult(w), 2), 14, UIKit.GREY))
	var b: Button
	if bool(o["sold"]):
		b = UIKit.button(tr("SOLD"), func(): pass, 17, 50)
		b.disabled = true
	else:
		b = UIKit.accent_button(tr("BTN_BUY") % [Fmt.num(float(o["price"]))], func():
			Game.buy_offer(i)
			go("merchant"), UIKit.GOLD, 17, 50)
		b.disabled = float(Game.data["vault"]) < float(o["price"])
	v.add_child(b)
	return p
