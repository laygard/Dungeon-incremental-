extends Screen
## Gildenhaus: Rekruten mit besonderen Eigenschaften anheuern. Neue Bewerber alle 4 Stunden.

var timer: Label

func _init() -> void:
	nav_tab = "hub"
	nav_title = TranslationServer.translate("BLD_GUILD")

func build() -> void:
	root.add_child(UIKit.label(tr("GUILD_SUB"), 18, UIKit.GREY))
	timer = UIKit.label("", 16, UIKit.DIM)
	root.add_child(timer)
	var grid := GridContainer.new()
	grid.columns = 2 if UIKit.portrait() else 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)
	var offers := Game.guild_offers()
	for i in offers.size():
		grid.add_child(_recruit_card(i, offers[i]))
	if not Defs.RECRUITS.is_empty():
		root.add_child(UIKit.label(tr("GUILD_OWNED") % [Defs.RECRUITS.size()], 17, UIKit.GREY))
	root.add_child(UIKit.button(tr("BACK_TOWN"), func(): go("hub"), 18, 52))

func _process(_d: float) -> void:
	if timer:
		var s := int(Game.offer_time_left())
		timer.text = tr("NEW_RECRUITS_IN") % ["%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]]

func _recruit_card(i: int, o: Dictionary) -> Control:
	var tier := int(o["tier"])
	var tc: Color = Defs.RARITY_COLORS[tier]
	var acc := Color(String(o["accent"]))
	var cls: Dictionary = Defs.CLASSES[o["class"]]
	var p := UIKit.panel(tc)
	p.custom_minimum_size = Vector2(318 if UIKit.portrait() else 360, 0)
	var v := UIKit.vbox(4)
	p.add_child(v)
	var fig := HeroArt.make(cls["shape"], acc, 96)
	fig.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(fig)
	v.add_child(UIKit.label(String(o["name"]), 22, acc))
	v.add_child(UIKit.label(tr(cls["name"]) + " · " + tr(Defs.TIER_KEYS[tier]), 15, tc))
	var tr_def: Dictionary = Defs.TRAITS[o["trait"]]
	var val := float(tr_def["v"]) * float(Defs.TIER_MULT[tier])
	v.add_child(UIKit.label(tr(tr_def["name"]), 18, UIKit.GOLD))
	v.add_child(UIKit.label(tr(tr_def["desc"]) % [int(round(val * 100.0))], 14, UIKit.GREY))
	var b: Button
	if bool(o["hired"]):
		b = UIKit.button(tr("HIRED"), func(): pass, 17, 50)
		b.disabled = true
	else:
		var price := Game.recruit_price(o)
		b = UIKit.accent_button(tr("BTN_HIRE") % [Fmt.num(price)], func():
			var hid := Game.hire(i)
			if hid != "":
				go("guild")
				main.message(tr("HIRED_T"), tr("HIRED_D") % [String(o["name"])]), UIKit.GREEN, 17, 50)
		b.disabled = float(Game.data["vault"]) < price
	v.add_child(b)
	return p
