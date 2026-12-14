extends Screen
## Taverne: Helden anheuern, Party (1–4) zusammenstellen, freie Helden auf Expeditionen schicken.

var timer_labels: Array = []      # [Label, expedition-dict]
var plan_hero := ""
var plan_type := "scout"
var plan_risky := false
var preview_lbl: Label
var _tick := 0.0


func _init() -> void:
	nav_tab = "hub"
	nav_title = TranslationServer.translate("TAVERN_T")

func build() -> void:
	var list := scroll_area()

	# --- Würfeltisch (Goblin in der Ecke) ---
	var dice := UIKit.accent_button(tr("TAVERN_DICE_T") + "\n" + tr("TAVERN_DICE_D"), func(): go("gamble", {"town": true}), UIKit.GREEN, 20, 84)
	dice.disabled = float(Game.data["vault"]) < 20.0
	list.add_child(dice)
	list.add_child(UIKit.spacer(6))

	# --- Party ---
	list.add_child(UIKit.label(tr("PARTY_T"), 30, UIKit.BONE))
	list.add_child(UIKit.label(tr("PARTY_SUB"), 18, UIKit.GREY))
	var party: Array = Game.data["party"]
	var pt := UIKit.portrait()
	var bw := 76 if pt else 96
	for i in 4:
		var row := UIKit.hbox(8)
		list.add_child(row)
		var slot_name := tr("ROW_FRONT") if i < 2 else tr("ROW_BACK")
		if i < party.size():
			var hid: String = party[i]
			var h := Defs.hero_def(hid)
			var lbl := UIKit.label("%d · %s  (%s, %s)" % [i + 1, tr(h["name"]), tr(Defs.CLASSES[h["class"]]["name"]), slot_name], 22, h["accent"], HORIZONTAL_ALIGNMENT_LEFT)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if pt:
				lbl.add_theme_font_size_override("font_size", 18)
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(lbl)
			var up := UIKit.button(tr("BTN_UP"), func(): _move(hid, -1), 18, 56)
			up.custom_minimum_size.x = bw
			up.disabled = i == 0
			row.add_child(up)
			var down := UIKit.button(tr("BTN_DOWN"), func(): _move(hid, 1), 18, 56)
			down.custom_minimum_size.x = bw
			down.disabled = i >= party.size() - 1
			row.add_child(down)
			var rm := UIKit.button("×", func(): _toggle(hid), 26, 56)
			rm.custom_minimum_size.x = 64
			row.add_child(rm)
		else:
			row.add_child(UIKit.label("%d · %s (%s)" % [i + 1, tr("EMPTY_SLOT"), slot_name], 22, UIKit.DIM, HORIZONTAL_ALIGNMENT_LEFT))

	# --- Alle Helden ---
	list.add_child(UIKit.spacer(8))
	list.add_child(UIKit.label(tr("ROSTER_T"), 30, UIKit.BONE))
	var grid := GridContainer.new()
	grid.columns = 2 if UIKit.portrait() else 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	list.add_child(grid)
	for h in Defs.all_heroes():
		grid.add_child(_roster_card(h))

	# --- Expeditionen ---
	list.add_child(UIKit.spacer(8))
	list.add_child(UIKit.label(tr("EXPEDITIONS_T") + "  (%d/%d)" % [Game.data["expeditions"].size(), Game.expedition_slots()], 30, UIKit.BONE))
	list.add_child(UIKit.label(tr("EXPEDITIONS_SUB"), 18, UIKit.GREY))
	for i in Game.data["expeditions"].size():
		list.add_child(_expedition_card(i))
	list.add_child(_planner())

	root.add_child(UIKit.button(tr("BACK_TOWN"), func(): go("hub"), 18, 52))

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
		go("tavern"), 18, 60)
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
		go("tavern"), UIKit.GREEN, 24, 70))
	return p

## Bildschirm neu aufbauen, Auswahl im Planer beibehalten.
func go_keep() -> void:
	main.go("tavern", {"hero": plan_hero, "type": plan_type, "risky": plan_risky})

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
