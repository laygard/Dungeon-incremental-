extends Screen
## Das Lager: Schuld beim Dämon, Tresor, Navigation.

func build() -> void:
	var d: Dictionary = Game.data
	root.add_child(UIKit.title(tr("GAME_TITLE"), UIKit.RED, 64))
	root.add_child(UIKit.label(tr("HUB_SUB"), 22, UIKit.GREY))

	# --- Dämonenschuld ---
	var dp := UIKit.panel(UIKit.RED)
	root.add_child(dp)
	var dv := UIKit.vbox(8)
	dp.add_child(dv)
	dv.add_child(UIKit.label(tr("DEBT_TITLE") % [int(d["debt_tier"])], 28, UIKit.RED))
	dv.add_child(UIKit.label(Fmt.num(float(d["debt_paid"])) + " / " + Fmt.num(Game.debt_total()) + " " + tr("GOLD"), 24))
	dv.add_child(UIKit.bar(float(d["debt_paid"]), Game.debt_total(), UIKit.RED, 20))
	dv.add_child(UIKit.label(tr("FAVOR") % [int(d["favor"]), int(d["favor"]) * 5], 20, UIKit.GOLD))
	var pay := UIKit.button(tr("DEBT_PAY"), _pay)
	pay.disabled = float(d["vault"]) <= 0.0
	dv.add_child(pay)

	# --- Tresor ---
	var vp := UIKit.panel(UIKit.GOLD)
	root.add_child(vp)
	var vh := UIKit.hbox(10)
	vp.add_child(vh)
	var g := UIKit.label(tr("VAULT") + "\n" + Fmt.num(float(d["vault"])) + " " + tr("GOLD"), 26, UIKit.GOLD)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vh.add_child(g)
	var s := UIKit.label(tr("SOULS") + "\n" + Fmt.num(float(d["souls"])), 26, UIKit.BLUE)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vh.add_child(s)

	root.add_child(UIKit.spacer(6))
	if Game.run:
		var dg: Dictionary = Defs.DUNGEONS[Game.run.dungeon]
		root.add_child(UIKit.accent_button(tr("BTN_RESUME") + "\n" + tr("RESUME_INFO") % [tr(dg["name"]), Game.run.depth, Fmt.num(Game.run.bag)], func(): main.resume_run(), UIKit.GOLD, 28, 110))
	else:
		root.add_child(UIKit.accent_button(tr("BTN_DESCEND"), func(): go("dungeons"), UIKit.RED, 34, 110))
	var n_ready := Game.expeditions_ready()
	var tav_txt := tr("BTN_TAVERN")
	if n_ready > 0:
		tav_txt += "  " + tr("EX_READY_BADGE") % [n_ready]
	var tav := UIKit.button(tav_txt, func(): go("tavern"))
	if n_ready > 0:
		tav.add_theme_stylebox_override("normal", UIKit.box(UIKit.PANEL, UIKit.GOLD, 4, 6, 14))
	root.add_child(tav)
	root.add_child(UIKit.button(tr("BTN_HEROES"), func(): go("heroes")))
	root.add_child(UIKit.button(tr("BTN_TALENTS"), func(): go("talents")))
	var bottom := UIKit.hbox(10)
	root.add_child(bottom)
	var lang := UIKit.button(tr("BTN_LANG"), _toggle_lang, 22, 60)
	lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(lang)
	var reset := UIKit.button(tr("BTN_RESET"), _reset, 22, 60)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(reset)
	root.add_child(UIKit.label(tr("HUB_RUNS") % [int(d["runs"])], 18, UIKit.DIM))

func _pay() -> void:
	var msgs := Game.pay_debt()
	go("hub")
	for m in msgs:
		main.message(tr(m + "_T"), tr(m))

func _toggle_lang() -> void:
	var nl := "en" if TranslationServer.get_locale().begins_with("de") else "de"
	Game.data["locale"] = nl
	I18n.apply_locale(nl)
	Game.save_game()
	go("hub")

var _reset_armed := false
func _reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		main.message(tr("RESET_T"), tr("RESET_CONFIRM"))
		return
	Game.reset_game()
	go("hub")
