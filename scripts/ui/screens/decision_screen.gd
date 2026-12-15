extends Screen
## An der Treppe: Level geschafft. Eine klare Frage – „Was willst du tun?“ – und große
## Auswahlkarten. Jede Karte sagt in Klartext und Zahlen, was passiert.
##  - Weiter nach unten (immer)
##  - Schlepper: nach Hause bringen lassen / einen Teil hochschicken und weiterspielen
##  - Händlerin: Verbrauchsgüter aus dem Beutel kaufen
##  - Ausgang (nach dem letzten Level): Beute sichern oder ein letztes Spiel
##  - Niemand da: Abhauen als Notausgang (die Hälfte bleibt liegen)

var share_slider: HSlider
var share_lbl: Label
var share_box: Control
var _flee_armed := false

func _init() -> void:
	scrollable = true

func build() -> void:
	var r := Game.run
	accent = Defs.DUNGEONS[r.dungeon]["accent"]
	root.add_child(RunHeader.new())
	var pt := UIKit.portrait()

	# 1) Was gerade passiert ist
	var top := UIKit.split(12)
	root.add_child(top)
	var res := UIKit.panel(UIKit.GOLD, UIKit.PANEL, 12)
	res.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(res)
	var rv := UIKit.vbox(3)
	res.add_child(rv)
	rv.add_child(UIKit.label(tr("STAIRS_HEAD") % [r.depth], 24, UIKit.GOLD))
	if not r.last_reward.is_empty():
		RewardBox.fill(rv, r.last_reward, "STAIRS_DONE", 17)

	# 2) Was auf dem Spiel steht – in Klartext
	var st := UIKit.panel(UIKit.RED, Color(0.12, 0.04, 0.06, 0.92), 12)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(st)
	var sv := UIKit.vbox(4)
	st.add_child(sv)
	var items := (" + " + str(r.items.size()) + " " + tr("ITEMS")) if not r.items.is_empty() else ""
	var bag := UIKit.label(tr("STAIRS_BAG") % [Fmt.num(r.bag), items], 19, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	bag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(bag)
	sv.add_child(UIKit.label(tr("STAIRS_SAFE") % [Fmt.num(float(Game.data["vault"]))], 16, UIKit.GREEN, HORIZONTAL_ALIGNMENT_LEFT))
	var alive := 0
	for hid in r.party:
		if float(r.hp[hid]) > 0.0:
			alive += 1
	sv.add_child(UIKit.label(tr("PARTY_ALIVE") % [alive], 16, UIKit.GREEN if alive * 2 >= r.party.size() else UIKit.RED, HORIZONTAL_ALIGNMENT_LEFT))

	# Full-Auto entscheidet selbst – mit kurzer Gnadenfrist zum Anhalten
	if Game.autopilot_on():
		_autopilot_bar()

	# 3) Die Frage
	var npc := Game.stairs_npc()
	if Game.at_exit():
		npc = "exit"
	if Game.at_rest():
		npc = "rest"
	root.add_child(UIKit.label(tr("STAIRS_ASK"), 26, UIKit.BONE))
	root.add_child(_who(npc))

	var grid := GridContainer.new()
	grid.columns = 1 if pt else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)

	# Weiter nach unten
	var pv := Game.next_floor_preview()
	var nd := r.depth + 1
	var deeper_t := tr("OPT_DEEPER_T") % [nd] if not Game.at_exit() else tr("OPT_ABYSS_T")
	var deeper_d := tr("OPT_DEEPER_D") % [Fmt.num(pv["gold"]), int(round((float(pv["threat"]) - 1.0) * 100.0)), Fmt.num(r.bag)]
	if npc == "rest":
		deeper_t = tr("OPT_REST_ON_T") % [nd, tr(Defs.DUNGEONS[Defs.main_theme(nd)]["name"])]
		deeper_d = tr("OPT_REST_ON_D") % [Fmt.num(pv["gold"]), int(round((float(pv["threat"]) - 1.0) * 100.0)), Fmt.num(r.bag)]
	var deeper := _card("stairs", deeper_t, deeper_d, UIKit.RED, _deeper)
	deeper.get_child(0).disabled = not Game.party_alive()
	var target: Control = null
	match npc:
		"rest":
			target = _card("bag", tr("OPT_REST_HOME_T"), tr("OPT_REST_HOME_D") % [Fmt.num(r.bag), r.depth + 1], UIKit.GREEN, func():
				var s := Game.end_run(false)
				go("run_end", s))
			grid.add_child(target)
		"exit":
			target = _card("chest", tr("OPT_EXIT_T"), tr("OPT_EXIT_D") % [Fmt.num(r.bag)], UIKit.GOLD,
				func(): go("gamble", {"exit": true, "back": "decision", "stake": 50}))
			grid.add_child(target)
		"guide":
			var keep: float = r.bag - floor(r.bag * Game.guide_fee())
			target = _card("bag", tr("OPT_HOME_T"), tr("OPT_HOME_D") % [Fmt.num(keep), Fmt.num(r.bag), int(round(Game.guide_fee() * 100.0))], UIKit.GREEN, func():
				var s := Game.leave_with_guide()
				go("run_end", s))
			grid.add_child(target)
	grid.add_child(deeper)
	if npc == "guide":
		var send := _card("coins", tr("OPT_SEND_T"), tr("OPT_SEND_D"), UIKit.ORANGE, func(): share_box.visible = not share_box.visible)
		send.get_child(0).disabled = r.bag <= 0.0 and r.items.is_empty()
		grid.add_child(send)
		share_box = _share_panel()
		share_box.visible = false
		root.add_child(share_box)
		root.move_child(share_box, grid.get_index() + 1)
	elif npc == "merchant":
		root.add_child(_merchant())
	if npc == "" or npc == "merchant":
		var lost: float = floor(r.bag * Game.flee_loss())
		var flee := _card("potion", tr("OPT_FLEE_T"), tr("OPT_FLEE_D") % [Fmt.num(lost), Fmt.num(r.bag - lost)], UIKit.DIM, Callable())
		var fb: Button = flee.get_child(0)
		fb.pressed.connect(func(): _flee(fb, flee))
		grid.add_child(flee)

	var steps: Array = [{"id": "decide", "target": st}, {"id": "deeper", "target": deeper}]
	if npc == "guide":
		steps.insert(1, {"id": "guide", "target": target})
	elif npc == "merchant":
		steps.insert(1, {"id": "merchant", "target": root.get_child(root.get_child_count() - 1)})
	Tutorial.offer(self, steps)

## Wer an der Treppe wartet – mit Figur und einem Satz.
func _who(npc: String) -> Control:
	var col := _npc_col(npc)
	var p := UIKit.panel(col, Color(0.05, 0.05, 0.09, 0.9), 10)
	var h := UIKit.hbox(12)
	p.add_child(h)
	if npc != "":
		var fig := HeroArt.make(_npc_shape(npc), col, 72)
		fig.custom_minimum_size = Vector2(72, 72)
		fig.flip = true
		h.add_child(fig)
	var v := UIKit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var key := npc.to_upper() if npc != "" else "NONE"
	v.add_child(UIKit.label(tr("NPC_" + key + "_T"), 20, col, HORIZONTAL_ALIGNMENT_LEFT))
	var who_txt := tr("WHO_" + key)
	if npc == "rest":
		var ch := Defs.main_chapter(Game.run.depth)
		who_txt = tr("REST_STORY_%d" % mini(ch, 7)) + "\n" + tr("WHO_REST")
	var line := UIKit.label(who_txt, 15, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(line)
	return p

## Große, ganz antippbare Auswahlkarte: Symbol, Titel, Folge in Klartext.
func _card(icon: String, title: String, desc: String, col: Color, cb: Callable) -> Control:
	var wrap := MarginContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.custom_minimum_size = Vector2(minf(540, UIKit.view_size().x - 56.0), 0)
	var b := Button.new()
	for stn in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(stn, UIKit.box(Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.96), col, 3, 5, 10))
	b.add_theme_stylebox_override("pressed", UIKit.box(Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 0.96), col, 3, 0, 10))
	b.add_theme_stylebox_override("disabled", UIKit.box(Color(0.06, 0.06, 0.08, 0.9), UIKit.DIM, 2, 0, 10))
	if cb.is_valid():
		b.pressed.connect(cb)
	UIKit.juice(b)
	wrap.add_child(b)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(m)
	var h := UIKit.hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	var ic := Chrome.icon(icon, 56, col)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := UIKit.vbox(4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var big := UIKit.portrait()
	var t := UIKit.label(title, 24 if big else 22, col.lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var d := UIKit.label(desc, 18 if big else 16, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var arrow := UIKit.label("›", 40, col)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(arrow)
	return wrap

func _flee(fb: Button, card: Control) -> void:
	if not _flee_armed:
		_flee_armed = true
		var lbls := card.find_children("*", "Label", true, false)
		if lbls.size() > 0:
			(lbls[0] as Label).text = tr("OPT_FLEE_CONFIRM")
		UIKit.paint_button(fb, UIKit.RED)
		return
	go("run_end", Game.flee())

func _npc_col(npc: String) -> Color:
	match npc:
		"guide":
			return UIKit.ORANGE
		"merchant":
			return UIKit.GREEN
		"exit":
			return UIKit.GOLD
		"rest":
			return UIKit.ORANGE
	return UIKit.GREY

func _npc_shape(npc: String) -> String:
	match npc:
		"guide":
			return "rogue"
		"merchant":
			return "gambler"
	return "warden"

## Schlepper: einen Teil hochschicken und weiterspielen.
func _share_panel() -> Control:
	var r := Game.run
	var sp := UIKit.panel(UIKit.ORANGE, Color(0.1, 0.06, 0.03, 0.95), 14)
	var sv := UIKit.vbox(8)
	sp.add_child(sv)
	share_lbl = UIKit.label("", 19, UIKit.BONE)
	share_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(share_lbl)
	share_slider = HSlider.new()
	share_slider.min_value = 10
	share_slider.max_value = 90
	share_slider.step = 10
	share_slider.value = 50
	share_slider.custom_minimum_size = Vector2(0, 44)
	share_slider.value_changed.connect(func(_v): _update_share())
	sv.add_child(share_slider)
	var sb := UIKit.accent_button(tr("BTN_SEND_UP"), func():
		Game.send_up(share_slider.value / 100.0)
		Game.run.last_reward = {}
		go("decision"), UIKit.ORANGE, 19, 58)
	sb.disabled = r.bag <= 0.0 and r.items.is_empty()
	sv.add_child(sb)
	_update_share()
	return sp

## Händlerin: drei Verbrauchsgüter gegen Gold aus dem Beutel.
func _merchant() -> Control:
	var p := UIKit.panel(UIKit.GREEN, Color(0.03, 0.08, 0.05, 0.92), 12)
	var mv := UIKit.vbox(8)
	p.add_child(mv)
	mv.add_child(UIKit.label(tr("OPT_SHOP_T"), 20, UIKit.GREEN, HORIZONTAL_ALIGNMENT_LEFT))
	var row := UIKit.hbox(10)
	mv.add_child(row)
	for id in ["potion", "bomb", "salts"]:
		var it: Dictionary = Defs.ITEMS[id]
		var price := Game.npc_price(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 120)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.icon = Figure.texture_for(it["icon"], UIKit.RED)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_constant_override("icon_max_width", 48)
		b.add_theme_font_size_override("font_size", 15)
		b.text = tr(it["name"]) + " (" + str(Game.item_count(id)) + ")\n" + Fmt.num(price) + " " + tr("GOLD")
		UIKit.paint_button(b, Color("1f5a35"))
		UIKit.juice(b)
		b.disabled = Game.run.bag < price or Game.item_count(id) >= Game.item_cap()
		var item: String = id
		b.pressed.connect(func():
			Game.npc_buy(item)
			go("decision"))
		row.add_child(b)
	mv.add_child(UIKit.label(tr("NPC_MERCHANT_NOTE"), 14, UIKit.DIM))
	return p

func _update_share() -> void:
	var p := share_slider.value / 100.0
	var part := Game.run.bag * p
	var fee: float = floor(part * Game.guide_fee())
	share_lbl.text = tr("SEND_SHARE_LINE") % [Fmt.num(part - fee), Fmt.num(Game.run.bag - part), Fmt.num(fee)]

func _autopilot_bar() -> void:
	var what := Game.autopilot_decide()
	if what.begins_with("stop:"):
		Game.stop_autopilot()
		var p := UIKit.panel(UIKit.ORANGE, Color(0.16, 0.08, 0.02, 0.95), 12)
		var l := UIKit.label(tr("FULLAUTO_STOP_" + what.substr(5).to_upper()), 18, UIKit.ORANGE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(l)
		root.add_child(p)
		return
	var p := UIKit.panel(UIKit.GOLD, Color(0.14, 0.11, 0.03, 0.95), 12)
	root.add_child(p)
	var h := UIKit.hbox(12)
	p.add_child(h)
	var l := UIKit.label("", 18, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var stop := UIKit.button(tr("FULLAUTO_STOP"), func():
		Game.stop_autopilot()
		go("decision"), 17, 54)
	stop.custom_minimum_size.x = 150
	h.add_child(stop)
	var key := "FULLAUTO_DO_" + what.to_upper()
	for t in [3, 2, 1]:
		l.text = tr(key) % [Game.run.autopilot] + "  …" + str(t)
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree() or not Game.autopilot_on():
			return
	match what:
		"deeper":
			_deeper()
		"guide":
			Game.stop_autopilot()
			var s := Game.leave_with_guide()
			go("run_end", s)
		"home":
			Game.stop_autopilot()
			var s := Game.end_run(false)
			go("run_end", s)

func _deeper() -> void:
	Game.go_deeper()
	go("floor")
