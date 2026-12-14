extends Screen
## Die Stadt: Gebäude ausbauen und betreten, Dämonenschuld, Abstieg in die Gruft.

func _init() -> void:
	nav_tab = "hub"
	scrollable = false
	nav_title = TranslationServer.translate("TOWN_T")

var town: TownMap
var sheet: Control = null

func build() -> void:
	var d: Dictionary = Game.data
	town = TownMap.new()
	town.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lead: String = d["party"][0] if not d["party"].is_empty() else "brakka"
	var hd := Defs.hero_def(lead)
	town.hero_shape = Defs.CLASSES[hd["class"]]["shape"]
	town.hero_accent = hd["accent"]
	root.add_child(town)
	town.building_tapped.connect(_on_tapped)
	# Namensschilder
	for id in Defs.BUILDING_ORDER:
		var lvl := Game.building_level(id)
		var txt := tr(Defs.BUILDINGS[id]["name"]) + ("  " + str(lvl) if lvl > 0 else "  · " + tr("LOCKED"))
		var col := UIKit.BONE if lvl > 0 else UIKit.GREY
		if id == "tavern" and Game.expeditions_ready() > 0:
			txt += "  !"
			col = UIKit.GOLD
		if id == "treasury" and lvl > 0 and Game.treasury_stored() >= 1.0:
			txt += "  +" + Fmt.num(Game.treasury_stored())
			col = UIKit.GOLD
		town.add_plate(id, txt, col)
	var cta_txt := tr("BTN_DESCEND")
	if Game.run:
		var dg: Dictionary = Defs.DUNGEONS[Game.run.dungeon]
		cta_txt = tr("BTN_RESUME") + " · " + tr(dg["name"]) + " " + str(Game.run.depth)
	var cta := town.add_plate("crypt", cta_txt, UIKit.RED, _descend)
	cta.add_theme_font_size_override("font_size", 22)
	var csb := UIKit.box(Color("5a1f2e"), UIKit.RED, 2, 0, 10)
	csb.set_corner_radius_all(10)
	for st in ["normal", "hover", "pressed", "focus"]:
		cta.add_theme_stylebox_override(st, csb)
	cta.add_theme_color_override("font_color", Color.WHITE)
	cta.add_theme_color_override("font_hover_color", Color.WHITE)
	UIKit.juice(cta)

	# Schuld oben links, klein
	var dp := UIKit.panel(UIKit.RED, Color(0.05, 0.04, 0.08, 0.88), 10)
	dp.position = Vector2(6, 6)
	dp.custom_minimum_size = Vector2(330, 0)
	town.add_child(dp)
	var dv := UIKit.vbox(4)
	dp.add_child(dv)
	dv.add_child(UIKit.label(tr("DEBT_TITLE") % [int(d["debt_tier"])], 18, UIKit.RED, HORIZONTAL_ALIGNMENT_LEFT))
	dv.add_child(UIKit.bar(float(d["debt_paid"]), Game.debt_total(), UIKit.RED, 10))
	var drow := UIKit.hbox(8)
	dv.add_child(drow)
	var dl := UIKit.label(Fmt.num(float(d["debt_paid"])) + " / " + Fmt.num(Game.debt_total()) + "\n" + tr("FAVOR") % [int(d["favor"]), int(d["favor"]) * 5], 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drow.add_child(dl)
	var pay := UIKit.button(tr("DEBT_PAY_SHORT"), _pay, 16, 54)
	pay.disabled = float(d["vault"]) <= 0.0
	drow.add_child(pay)
	if Game.pact_unlocked():
		var prow := UIKit.hbox(8)
		dv.add_child(prow)
		prow.add_child(Chrome.icon("seal", 30))
		var pl := UIKit.label(tr("BTN_SEALS") % [int(d["seals"])] + ("  ·  " + tr("PACT_COUNT_SHORT") % [int(d["pacts"])] if int(d["pacts"]) > 0 else ""), 15, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prow.add_child(pl)
		var pb := UIKit.accent_button(tr("BTN_PACT_SHORT") + ("  +" + str(Game.pact_preview()) if Game.pact_preview() > 0 else ""), func(): go("pact"), Color("c0304a"), 16, 46)
		prow.add_child(pb)
	dv.add_child(UIKit.label(tr("HUB_RUNS") % [int(d["runs"])], 14, UIKit.DIM, HORIZONTAL_ALIGNMENT_LEFT))
	if params.has("open"):
		_on_tapped.call_deferred(String(params["open"]))
	_tutorial.call_deferred(dp, cta, town, town.plates)

func _descend() -> void:
	if Game.run:
		main.resume_run()
	else:
		go("dungeons")

## Jedes Gebäude (auch die Gruft) öffnet beim Antippen dieselbe Karte unten;
## die Kamera fährt zum Gebäude, damit klar ist, worum es geht.
func _on_tapped(id: String) -> void:
	_close_sheet()
	town.selected = id
	# Gebäudekarte als Blatt unten über der Stadt
	var shade := Control.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			# anderes Gebäude angetippt → direkt dorthin wechseln, sonst schließen
			var other := town.scene.hit(ev.position / town.shrink - town.world.position)
			if other != "" and other != id:
				_on_tapped.call_deferred(other)
			else:
				_close_sheet())
	town.add_child(shade)
	sheet = shade
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_END
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(col)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hb)
	var card := _crypt_card() if id == "crypt" else _building_card(id)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size = Vector2(minf(640, UIKit.view_size().x - 70.0), 0)
	hb.add_child(card)
	col.add_child(UIKit.spacer(8))
	card.modulate.a = 0.0
	card.create_tween().tween_property(card, "modulate:a", 1.0, 0.12)
	await get_tree().process_frame
	if is_instance_valid(card):
		town.focus_bottom = card.size.y + 16.0
		town.focus(id)

func _close_sheet() -> void:
	if sheet:
		sheet.queue_free()
		sheet = null
	if town:
		town.selected = ""
		town.focus_bottom = 0.0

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
	if Game.pact_unlocked() and int(d["pacts"]) == 0:
		steps.append({"id": "pact", "target": dp})
	Tutorial.offer(self, steps)

## Karte der Gruft: was einen unten erwartet, ein großer Knopf zum Hinabsteigen.
func _crypt_card() -> Control:
	var p := UIKit.panel(UIKit.RED, Color(0.1, 0.03, 0.06, 0.95))
	var h := UIKit.hbox(14)
	p.add_child(h)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.35), Color(1, 1, 1, 0.12), 2, 0, 6))
	frame.add_child(Chrome.icon("stairs", 72))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(frame)
	var v := UIKit.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UIKit.label(tr("CRYPT_T"), 22, UIKit.RED, HORIZONTAL_ALIGNMENT_LEFT))
	var dl := UIKit.label(tr("CRYPT_D") if Game.run == null else tr("CRYPT_RUN_D"), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)
	var txt := tr("BTN_DESCEND")
	if Game.run:
		txt = tr("BTN_RESUME")
	v.add_child(UIKit.accent_button(txt, _descend, UIKit.RED, 20, 56))
	return p

## Gebäude-Karte: Symbol, Name, Stufe + Balken, Effekt, Betreten / Ausbauen.
func _building_card(id: String) -> Control:
	var b: Dictionary = Defs.BUILDINGS[id]
	var lvl := Game.building_level(id)
	var locked := lvl <= 0
	var p := UIKit.panel(UIKit.GOLD if not locked else UIKit.DIM)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(minf(540, UIKit.view_size().x - 56.0), 0)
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
	var eff := UIKit.label(_effect_text(id, lvl), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(eff)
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
			go("hub", {"open": id}), UIKit.GOLD, 17, 50)
		col.disabled = stored < 1.0
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
	if not Game.building_maxed(id):
		var cost := Game.building_next_cost(id)
		var up := UIKit.button((tr("BTN_UNLOCK") if locked else tr("BTN_BUILD")) % [Fmt.num(cost)], func():
			Game.upgrade_building(id)
			go("hub", {"open": id}), 17, 50)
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
			return tr("BLD_GUILD_D") % [2 * (l - 1)]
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
