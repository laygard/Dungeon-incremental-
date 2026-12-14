extends Screen
## Taverne: Helden anheuern, Party (1–4) zusammenstellen, freie Helden auf Expeditionen schicken.

var timer_labels: Array = []      # [Label, expedition-dict]
var plan_hero := ""
var plan_type := "scout"
var plan_risky := false
var preview_lbl: Label
var _tick := 0.0


func _init() -> void:
	building_id = "tavern"
	nav_tab = "hub"
	nav_title = TranslationServer.translate("TAVERN_T")

var tab := "party"
var pages := {}

func build() -> void:
	tab = String(params.get("tab", "party"))
	var exs: Array = Game.data["expeditions"]
	var ready := 0
	for e in exs:
		if Game.expedition_done(e):
			ready += 1
	root.add_child(UIKit.tab_bar([
		["party", tr("TT_PARTY")],
		["roster", tr("TT_ROSTER")],
		["expeditions", tr("TT_EXPEDITIONS"), ready],
		["dice", tr("TT_DICE")],
	], tab, _pick, UIKit.GOLD))
	pages["party"] = _page_party()
	pages["roster"] = _page_roster()
	pages["expeditions"] = _page_expeditions()
	pages["dice"] = _page_dice()
	for id in pages.keys():
		root.add_child(pages[id])
		pages[id].visible = id == tab

func _pick(id: String) -> void:
	tab = id
	for k in pages.keys():
		pages[k].visible = k == id
	UIKit.fade_in(pages[id])
	if scroller:
		scroller.scroll_vertical = 0

func _page_party() -> Control:
	var list := UIKit.vbox(10)
	list.add_child(UIKit.label(tr("PARTY_SUB"), 17, UIKit.GREY))
	var party: Array = Game.data["party"]
	var pt := UIKit.portrait()
	var bw := 76 if pt else 96
	for i in 4:
		var card := UIKit.panel(UIKit.FACE if i >= party.size() else Defs.hero_def(party[i])["accent"], UIKit.PANEL, 10)
		list.add_child(card)
		var row := UIKit.hbox(8)
		card.add_child(row)
		var slot_name := tr("ROW_FRONT") if i < 2 else tr("ROW_BACK")
		if i < party.size():
			var hid: String = party[i]
			var h := Defs.hero_def(hid)
			row.add_child(HeroArt.make(Defs.CLASSES[h["class"]]["shape"], h["accent"], 56))
			var tv := UIKit.vbox(0)
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(tv)
			var nm := UIKit.label("%d · %s" % [i + 1, tr(h["name"])], 20, h["accent"], HORIZONTAL_ALIGNMENT_LEFT)
			nm.autowrap_mode = TextServer.AUTOWRAP_OFF
			nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nm.clip_text = true
			tv.add_child(nm)
			tv.add_child(UIKit.label("%s · %s" % [tr(Defs.CLASSES[h["class"]]["name"]), slot_name], 15, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
			var up := UIKit.button("▲", func(): _move(hid, -1), 20, 52)
			up.custom_minimum_size.x = 60
			up.disabled = i == 0
			row.add_child(up)
			var down := UIKit.button("▼", func(): _move(hid, 1), 20, 52)
			down.custom_minimum_size.x = 60
			down.disabled = i >= party.size() - 1
			row.add_child(down)
			var rm := UIKit.button("×", func(): _toggle(hid), 26, 52)
			rm.custom_minimum_size.x = 60
			row.add_child(rm)
		else:
			var el := UIKit.label("%d · %s (%s)" % [i + 1, tr("EMPTY_SLOT"), slot_name], 19, UIKit.DIM, HORIZONTAL_ALIGNMENT_LEFT)
			el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(el)
			var add := UIKit.button(tr("TT_ADD_HERO"), func(): _pick_tab("roster"), 17, 52)
			row.add_child(add)
	return list

func _pick_tab(id: String) -> void:
	_pick(id)
	# Tab-Leiste mitziehen: neu aufbauen ist am einfachsten
	go_keep()

func _page_roster() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2 if UIKit.portrait() else 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var list: Array = Defs.all_heroes().duplicate()
	var party: Array = Game.data["party"]
	# Party zuerst, dann verfügbare, dann gesperrte
	list.sort_custom(func(a, b):
		var ka := 0 if party.has(a["id"]) else (1 if Game.hero_unlocked(a["id"]) else 2)
		var kb := 0 if party.has(b["id"]) else (1 if Game.hero_unlocked(b["id"]) else 2)
		return ka < kb)
	for h in list:
		grid.add_child(_roster_card(h))
	return grid

func _page_expeditions() -> Control:
	var list := UIKit.vbox(10)
	list.add_child(UIKit.label(tr("EXPEDITIONS_T") + "  (%d/%d)" % [Game.data["expeditions"].size(), Game.expedition_slots()], 24, UIKit.BONE))
	var sub := UIKit.label(tr("EXPEDITIONS_SUB"), 16, UIKit.GREY)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(sub)
	for i in Game.data["expeditions"].size():
		list.add_child(_expedition_card(i))
	list.add_child(_planner())
	return list

func _page_dice() -> Control:
	var p := UIKit.panel(UIKit.GREEN)
	var v := UIKit.vbox(12)
	p.add_child(v)
	var art := HeroArt.make("goblin", UIKit.RED, 120)
	v.add_child(art)
	v.add_child(UIKit.title(tr("TAVERN_DICE_T"), UIKit.GREEN, 30))
	var d := UIKit.label(tr("TAVERN_DICE_SUB"), 18, UIKit.BONE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var b := UIKit.accent_button(tr("TT_DICE_GO"), func(): go("gamble", {"town": true}), UIKit.GREEN, 22, 72)
	b.disabled = float(Game.data["vault"]) < 20.0
	v.add_child(b)
	return p

func _roster_card(h: Dictionary) -> Control:
	var hid: String = h["id"]
	var p := UIKit.panel(h["accent"] if Game.hero_unlocked(hid) else UIKit.DIM, UIKit.PANEL, 8)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(4)
	p.add_child(v)
	var f := HeroArt.make(Defs.CLASSES[h["class"]]["shape"], h["accent"], 72)
	v.add_child(f)
	v.add_child(UIKit.label(tr(h["name"]), 20, h["accent"]))
	v.add_child(UIKit.label(tr(Defs.CLASSES[h["class"]]["name"]) + " · " + tr("LV") + " " + str(Game.hero_level(hid)), 16, UIKit.GREY))
	if h.has("trait"):
		v.add_child(UIKit.label(tr(Defs.TRAITS[h["trait"]]["name"]), 15, Defs.RARITY_COLORS[int(h["tier"])]))
	var status := ""
	var col := UIKit.GREEN
	if not Game.hero_unlocked(hid) and h.has("price"):
		status = tr("FOR_HIRE")
		col = UIKit.GOLD
		v.add_child(UIKit.label(status, 16, col))
		var hb := UIKit.accent_button(tr("BTN_HIRE") % [Fmt.num(Game.hire_price(hid))], func():
			if Game.hire_hero(hid):
				go_keep()
				main.message(tr("HIRED_T"), tr("HIRED_D") % [tr(h["name"])]), UIKit.GREEN, 17, 50)
		hb.disabled = float(Game.data["vault"]) < Game.hire_price(hid)
		v.add_child(hb)
		return p
	if not Game.hero_unlocked(hid):
		status = tr("LOCKED_BY_BOSS") % [tr(Defs.ENEMIES[Defs.DUNGEONS[int(h["unlock"])]["boss"]]["name"])]
		col = UIKit.DIM
		f.modulate = Color(0, 0, 0, 0.8)
	elif Game.hero_on_expedition(hid):
		status = tr("ON_EXPEDITION")
		col = UIKit.BLUE
	elif Game.wounded_left(hid) > 0.0:
		status = tr("WOUNDED") % [_fmt_time(Game.wounded_left(hid))]
		col = UIKit.RED
	elif Game.data["party"].has(hid):
		status = tr("IN_PARTY")
		col = UIKit.GOLD
	else:
		status = tr("AVAILABLE")
	v.add_child(UIKit.label(status, 16, col))
	if Game.hero_unlocked(hid) and not Game.hero_busy(hid):
		var b := UIKit.button(tr("BTN_REMOVE") if Game.data["party"].has(hid) else tr("BTN_ADD"), func(): _toggle(hid), 18, 48)
		b.disabled = not Game.data["party"].has(hid) and Game.data["party"].size() >= 4
		v.add_child(b)
	return p

func _expedition_card(i: int) -> Control:
	var e: Dictionary = Game.data["expeditions"][i]
	var h := Defs.hero_def(e["hero"])
	var p := UIKit.panel(UIKit.BLUE)
	var v := UIKit.vbox(6)
	p.add_child(v)
	var title_txt := "%s · %s" % [tr(h["name"]), tr(Defs.EXPEDITIONS[e["type"]]["name"])]
	if e["risky"]:
		title_txt += " · " + tr("RISKY")
	v.add_child(UIKit.label(title_txt, 22, h["accent"]))
	var t := UIKit.label("", 22, UIKit.BONE)
	v.add_child(t)
	var bar := UIKit.bar(0, 1, UIKit.BLUE, 12)
	v.add_child(bar)
	timer_labels.append([t, e, bar])
	var row := UIKit.hbox(8)
	v.add_child(row)
	var claim := UIKit.accent_button(tr("BTN_CLAIM"), func(): _claim(i), UIKit.GOLD, 22, 60)
	claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	claim.disabled = not Game.expedition_done(e)
	row.add_child(claim)
	timer_labels[-1].append(claim)
	var cancel := UIKit.button(tr("BTN_RECALL"), func():
		Game.cancel_expedition(i)
		go_keep(), 18, 60)
	cancel.disabled = Game.expedition_done(e)
	row.add_child(cancel)
	_update_timers()
	return p

func _planner() -> Control:
	var p := UIKit.panel(UIKit.GREEN)
	var v := UIKit.vbox(8)
	p.add_child(v)
	v.add_child(UIKit.label(tr("PLAN_T"), 24, UIKit.GREEN))
	var free: Array = Game.unlocked_heroes().filter(func(hid): return not Game.hero_busy(hid) and not Game.data["party"].has(hid))
	if Game.data["expeditions"].size() >= Game.expedition_slots():
		v.add_child(UIKit.label(tr("NO_SLOTS"), 20, UIKit.GREY))
		return p
	if free.is_empty():
		v.add_child(UIKit.label(tr("NO_FREE_HEROES"), 20, UIKit.GREY))
		return p
	if not free.has(plan_hero):
		plan_hero = free[0]
	var hrow := GridContainer.new()
	hrow.columns = 3 if UIKit.portrait() else 5
	hrow.add_theme_constant_override("h_separation", 8)
	hrow.add_theme_constant_override("v_separation", 8)
	v.add_child(hrow)
	for hid in free:
		var h := Defs.hero_def(hid)
		var b := UIKit.button(tr(h["name"]).split(" ")[0], func():
			plan_hero = hid
			go_keep(), 18, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if hid == plan_hero:
			b.add_theme_stylebox_override("normal", UIKit.box(UIKit.PANEL, UIKit.GOLD, 4, 4, 10))
		hrow.add_child(b)
	var trow := GridContainer.new()
	trow.columns = 2 if UIKit.portrait() else 4
	trow.add_theme_constant_override("h_separation", 8)
	trow.add_theme_constant_override("v_separation", 8)
	v.add_child(trow)
	for type in Defs.EXPEDITIONS.keys():
		var ex: Dictionary = Defs.EXPEDITIONS[type]
		var b2 := UIKit.button(tr(ex["name"]) + "\n" + _fmt_time(float(ex["minutes"]) * 60.0), func():
			plan_type = type
			go_keep(), 18, 64)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if type == plan_type:
			b2.add_theme_stylebox_override("normal", UIKit.box(UIKit.PANEL, UIKit.GOLD, 4, 4, 10))
		trow.add_child(b2)
	var risky := CheckButton.new()
	risky.text = tr("RISKY_TOGGLE")
	risky.button_pressed = plan_risky
	risky.add_theme_font_size_override("font_size", 20)
	risky.toggled.connect(func(on):
		plan_risky = on
		go_keep())
	v.add_child(risky)
	var pv := Game.expedition_preview(plan_hero, plan_type, plan_risky)
	var txt := tr("EX_PREVIEW") % [Fmt.num(pv["gold"]), Fmt.num(pv["xp"]), Fmt.pct(pv["weapon"])]
	if float(pv["souls"]) > 0.0:
		txt += "\n" + tr("EX_SOULS") % [Fmt.num(pv["souls"])]
	if float(pv["wound"]) > 0.0:
		txt += "\n" + tr("EX_WOUND") % [Fmt.pct(pv["wound"])]
	if pv["jackpot"]:
		txt += "\n" + tr("EX_JACKPOT")
	v.add_child(UIKit.label(txt, 18, UIKit.BONE))
	v.add_child(UIKit.accent_button(tr("BTN_SEND"), func():
		Game.start_expedition(plan_hero, plan_type, plan_risky)
		go_keep(), UIKit.GREEN, 24, 70))
	return p

## Bildschirm neu aufbauen, Auswahl im Planer beibehalten.
func go_keep() -> void:
	main.go("tavern", {"hero": plan_hero, "type": plan_type, "risky": plan_risky, "tab": tab})

func _ready() -> void:
	plan_hero = String(params.get("hero", ""))
	plan_type = String(params.get("type", "scout"))
	plan_risky = bool(params.get("risky", false))
	super._ready()

func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		_update_timers()

func _update_timers() -> void:
	for entry in timer_labels:
		var l: Label = entry[0]
		var e: Dictionary = entry[1]
		var bar: ProgressBar = entry[2]
		var left := float(e["end"]) - Game.now()
		var total := float(e["end"]) - float(e["start"])
		bar.max_value = total
		bar.value = clampf(total - left, 0.0, total)
		l.text = tr("EX_BACK") if left <= 0.0 else tr("EX_LEFT") % [_fmt_time(left)]
		if entry.size() > 3:
			entry[3].disabled = left > 0.0

static func _fmt_time(sec: float) -> String:
	var s := int(ceil(sec))
	var h := s / 3600
	var m := (s % 3600) / 60
	if h > 0:
		return "%dh %02dm" % [h, m]
	if m > 0:
		return "%dm %02ds" % [m, s % 60]
	return "%ds" % [s]

func _toggle(hid: String) -> void:
	Game.toggle_party(hid)
	go_keep()

func _move(hid: String, dir: int) -> void:
	Game.move_in_party(hid, dir)
	go_keep()

func _claim(i: int) -> void:
	var r := Game.claim_expedition(i)
	go_keep()
	if r.is_empty():
		return
	var h := Defs.hero_def(r["hero"])
	var lines: Array = [tr("CLAIM_GOLD") % [Fmt.num(r["gold"])]]
	if r["jackpot"]:
		lines.append(tr("CLAIM_JACKPOT"))
	if float(r["souls"]) > 0.0:
		lines.append(tr("CLAIM_SOULS") % [Fmt.num(r["souls"])])
	if int(r["levels"]) > 0:
		lines.append(tr("LEVEL_UP") % [tr(h["name"])])
	if not r["weapon"].is_empty():
		lines.append(tr("LOOT_WEAPON") % [Game.weapon_name(r["weapon"])])
	if r["wounded"]:
		lines.append(tr("CLAIM_WOUNDED"))
	main.message(tr("CLAIM_T") % [tr(h["name"])], "\n".join(lines))
