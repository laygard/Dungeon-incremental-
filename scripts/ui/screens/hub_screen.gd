extends Screen
## Die Stadt: Gebäude ausbauen und betreten, Dämonenschuld, Abstieg in die Gruft.

func _init() -> void:
	nav_tab = "hub"
	nav_title = TranslationServer.translate("TOWN_T")

func build() -> void:
	var d: Dictionary = Game.data
	# Kopf: Schuld + großer Abstiegs-Button
	var top := UIKit.hbox(14)
	root.add_child(top)
	var dp := UIKit.panel(UIKit.RED)
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(dp)
	var dv := UIKit.vbox(4)
	dp.add_child(dv)
	dv.add_child(UIKit.label(tr("DEBT_TITLE") % [int(d["debt_tier"])], 22, UIKit.RED))
	dv.add_child(UIKit.bar(float(d["debt_paid"]), Game.debt_total(), UIKit.RED, 14))
	var drow := UIKit.hbox(10)
	dv.add_child(drow)
	var dl := UIKit.label(Fmt.num(float(d["debt_paid"])) + " / " + Fmt.num(Game.debt_total()) + "   ·   " + tr("FAVOR") % [int(d["favor"]), int(d["favor"]) * 5], 17, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drow.add_child(dl)
	var pay := UIKit.button(tr("DEBT_PAY"), _pay, 17, 48)
	pay.disabled = float(d["vault"]) <= 0.0
	drow.add_child(pay)
	dp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var cta: Button
	if Game.run:
		var dg: Dictionary = Defs.DUNGEONS[Game.run.dungeon]
		cta = CryptGate.make(tr("BTN_RESUME"), tr("RESUME_INFO") % [tr(dg["name"]), Game.run.depth, Fmt.num(Game.run.bag)], func(): main.resume_run())
	else:
		cta = CryptGate.make(tr("BTN_DESCEND"), "", func(): go("dungeons"))
	top.add_child(cta)

	# Gebäude
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	root.add_child(grid)
	var cards := {}
	for id in Defs.BUILDING_ORDER:
		cards[id] = _building_card(id)
		grid.add_child(cards[id])

	var bottom := UIKit.hbox(10)
	root.add_child(bottom)
	var lang := UIKit.button(tr("BTN_LANG"), _toggle_lang, 18, 52)
	bottom.add_child(lang)
	bottom.add_child(UIKit.button(tr("BTN_TUT_RESET"), func():
		Game.data["tut"] = {}
		Game.data["tut_off"] = false
		Game.save_game()
		go("hub"), 18, 52))
	var reset := UIKit.button(tr("BTN_RESET"), _reset, 18, 52)
	bottom.add_child(reset)
	var runs := UIKit.label(tr("HUB_RUNS") % [int(d["runs"])], 16, UIKit.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	runs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(runs)
	_tutorial(dp, cta, grid, cards)

func _tutorial(dp: Control, cta: Control, grid: Control, cards: Dictionary) -> void:
	if not Game.data.get("intro_seen", false):
		return     # erst nach dem Story-Intro
	var d: Dictionary = Game.data
	var steps: Array = [{"id": "welcome"}, {"id": "debt", "target": dp}]
	if int(d["runs"]) == 0 and Game.run == null:
		steps.append({"id": "descend", "target": cta, "tap": true})
	if int(d["runs"]) >= 1:
		steps.append({"id": "town", "target": grid})
		if not d["hired"].has("finn"):
			steps.append({"id": "hire", "target": cards["tavern"], "tap": true})
	if float(d["souls"]) > 0.0:
		steps.append({"id": "temple", "target": cards["temple"]})
	if int(d["runs"]) >= 2:
		steps.append({"id": "forge", "target": cards["forge"]})
	Tutorial.offer(self, steps)

## Gebäude-Karte: Symbol, Name, Stufe + Balken, Effekt, Betreten / Ausbauen.
func _building_card(id: String) -> Control:
	var b: Dictionary = Defs.BUILDINGS[id]
	var lvl := Game.building_level(id)
	var locked := lvl <= 0
	var p := UIKit.panel(UIKit.GOLD if not locked else UIKit.DIM)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(540, 0)
	var h := UIKit.hbox(14)
	p.add_child(h)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.12), 2, 0, 6))
	frame.add_child(Chrome.icon(b["icon"], 72))
	h.add_child(frame)
	var v := UIKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var head := UIKit.hbox(8)
	v.add_child(head)
	var nm := UIKit.label(tr(b["name"]), 22, UIKit.BONE if not locked else UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	head.add_child(UIKit.label(tr("LVL_OF") % [lvl, int(b["max"])] if not locked else tr("LOCKED"), 17, UIKit.GOLD if not locked else UIKit.DIM, HORIZONTAL_ALIGNMENT_RIGHT))
	v.add_child(UIKit.label(_effect_text(id, lvl), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var row := UIKit.hbox(8)
	v.add_child(row)
	if not locked and b["screen"] != "":
		var enter := UIKit.accent_button(tr("BTN_ENTER"), func(): go(b["screen"]), UIKit.GREEN, 17, 50)
		enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(enter)
	if id == "treasury" and not locked:
		var stored := Game.treasury_stored()
		var col := UIKit.accent_button(tr("BTN_COLLECT") % [Fmt.num(stored)], func():
			Game.collect_treasury()
			go("hub"), UIKit.GOLD, 17, 50)
		col.disabled = stored < 1.0
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
	if not Game.building_maxed(id):
		var cost := Game.building_next_cost(id)
		var up := UIKit.button((tr("BTN_UNLOCK") if locked else tr("BTN_BUILD")) % [Fmt.num(cost)], func():
			Game.upgrade_building(id)
			go("hub"), 17, 50)
		up.disabled = float(Game.data["vault"]) < cost
		up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(up)
	if locked:
		p.modulate = Color(0.75, 0.75, 0.8)
	if id == "tavern" and Game.expeditions_ready() > 0:
		nm.text += "  " + tr("EX_READY_BADGE") % [Game.expeditions_ready()]
		nm.add_theme_color_override("font_color", UIKit.GOLD)
	return p

func _effect_text(id: String, lvl: int) -> String:
	var l := maxi(1, lvl)
	match id:
		"tavern":
			return tr("BLD_TAVERN_D") % [Game.expedition_slots()]
		"forge":
			return tr("BLD_FORGE_D") % [mini(50, 5 * (l - 1)), 3 * (l - 1)]
		"store":
			return tr("BLD_STORE_D") % [2 + lvl]
		"merchant":
			return tr("BLD_MERCHANT_D") % [3 + l / 2]
		"guild":
			return tr("BLD_GUILD_D") % [2 + l / 2]
		"temple":
			return tr("BLD_TEMPLE_D") % [10 * (l - 1)]
		"treasury":
			return tr("BLD_TREASURY_D") % [Fmt.num(Defs.treasury_rate(l) * Game.gold_mult())]
	return ""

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
