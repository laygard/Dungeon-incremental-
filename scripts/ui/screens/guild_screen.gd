extends Screen
## Gildenhaus: Heldenaufträge. Gold bezahlen → ein zufälliger Held meldet sich,
## mit Grad von Gewöhnlich bis Heroisch. Darunter die bisher angeworbenen Helden.

func _init() -> void:
	building_id = "guild"
	nav_tab = "hub"
	nav_title = TranslationServer.translate("BLD_GUILD")

func build() -> void:
	root.add_child(UIKit.label(tr("CM_TITLE"), 26, UIKit.GOLD))
	var sub := UIKit.label(tr("CM_SUB"), 16, UIKit.GREY)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(sub)
	if Game.building_level("guild") <= 0:
		root.add_child(UIKit.label(tr("CM_LOCKED"), 18, UIKit.RED))
	var row := UIKit.split(12)
	root.add_child(row)
	for kind in Defs.COMMISSIONS.keys():
		row.add_child(_notice(kind))
	var left := Defs.PITY - int(Game.data.get("pity", 0))
	root.add_child(UIKit.label(tr("CM_PITY") % [maxi(1, left)], 15, UIKit.DIM))

	# Angeworbene Helden
	if not Defs.RECRUITS.is_empty():
		root.add_child(UIKit.label(tr("CM_ROSTER") % [Defs.RECRUITS.size()], 20, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
		var grid := GridContainer.new()
		grid.columns = 2 if UIKit.portrait() else 4
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		root.add_child(grid)
		var list: Array = Defs.RECRUITS.duplicate()
		list.sort_custom(func(a, b): return int(a["tier"]) > int(b["tier"]))
		for h in list:
			grid.add_child(_mini_card(h))
	root.add_child(UIKit.button(tr("BACK_TOWN"), func(): go("hub"), 18, 52))
	if params.has("reveal"):
		_reveal.call_deferred(String(params["reveal"]), String(params.get("kind", "small")))

## Ein Aushang: Name, Beschreibung, Chancen-Leiste, Preis-Knopf.
func _notice(kind: String) -> Control:
	var c: Dictionary = Defs.COMMISSIONS[kind]
	var grand := kind == "grand"
	var p := UIKit.panel(UIKit.GOLD if grand else Color("c2a36b"), Color("2a2016") if grand else Color("221c16"), 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(8)
	p.add_child(v)
	var head := UIKit.hbox(10)
	v.add_child(head)
	head.add_child(Chrome.icon("chest" if grand else "bag", 48))
	var hv := UIKit.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	hv.add_child(UIKit.label(tr(c["name"]), 22, UIKit.GOLD if grand else UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
	var d := UIKit.label(tr(c["desc"]), 15, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(d)
	# Chancen je Grad
	v.add_child(UIKit.label(tr("CM_ODDS"), 14, UIKit.DIM, HORIZONTAL_ALIGNMENT_LEFT))
	var odds := Game.commission_odds(kind)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	bar.custom_minimum_size = Vector2(0, 14)
	v.add_child(bar)
	var legend := UIKit.hbox(8)
	v.add_child(legend)
	for g in odds.size():
		var pct := float(odds[g])
		if pct <= 0.0:
			continue
		var seg := ColorRect.new()
		seg.color = Defs.GRADE_COLORS[g]
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.size_flags_stretch_ratio = maxf(0.04, pct / 100.0)
		bar.add_child(seg)
		var txt := tr(Defs.TIER_KEYS[g]) + " " + (Fmt._dec(pct, 1) if pct < 10.0 else str(int(round(pct)))) + "%"
		var l := UIKit.label(txt, 13, Defs.GRADE_COLORS[g])
		legend.add_child(l)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	var price := Game.commission_price(kind)
	var b := UIKit.accent_button(tr("CM_BTN") % [Fmt.num(price)], func(): _post(kind), UIKit.GOLD if grand else UIKit.GREEN, 19, 58)
	b.disabled = not Game.can_commission(kind)
	v.add_child(b)
	return p

func _post(kind: String) -> void:
	var hid := Game.commission(kind)
	if hid != "":
		go("guild", {"reveal": hid, "kind": kind})

func _stars(grade: int, size := 18) -> Label:
	var l := UIKit.label("★".repeat(Defs.GRADE_STARS[grade]), size, Defs.GRADE_COLORS[grade])
	return l

func _mini_card(h: Dictionary) -> Control:
	var g := int(h["tier"])
	var col: Color = Defs.GRADE_COLORS[g]
	var p := UIKit.panel(col, UIKit.PANEL, 8)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := UIKit.hbox(8)
	p.add_child(hb)
	hb.add_child(HeroArt.make(Defs.CLASSES[h["class"]]["shape"], h["accent"], 56))
	var v := UIKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(v)
	v.add_child(UIKit.label(tr(String(h["name"])), 17, h["accent"], HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(UIKit.label(tr(Defs.CLASSES[h["class"]]["name"]), 13, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var gl := _stars(g, 14)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gl.text += " " + tr(Defs.TIER_KEYS[g])
	v.add_child(gl)
	return p

## Enthüllung: versiegelter Brief bebt, platzt in der Farbe des Grades auf, der Held erscheint,
## Sterne kommen nacheinander.
func _reveal(hid: String, kind: String) -> void:
	var h := Defs.hero_def(hid)
	if h.is_empty():
		return
	var g := int(h.get("tier", 0))
	var col: Color = Defs.GRADE_COLORS[g]
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	main.dialog_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var v := UIKit.vbox(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size = Vector2(minf(560, UIKit.view_size().x - 40.0), 0)
	center.add_child(v)
	var title := UIKit.label(tr("CM_REVEAL_T"), 24, UIKit.GREY)
	v.add_child(title)
	# Brief mit Siegel
	var letter := Chrome.icon("seal", 140, col)
	letter.pivot_offset = Vector2(70, 70)
	letter.custom_minimum_size = Vector2(140, 140)
	var lh := HBoxContainer.new()
	lh.alignment = BoxContainer.ALIGNMENT_CENTER
	lh.add_child(letter)
	v.add_child(lh)
	var tw := create_tween()
	for k in 6 + g * 2:
		tw.tween_property(letter, "rotation", 0.12 if k % 2 == 0 else -0.12, 0.07)
	tw.tween_property(letter, "rotation", 0.0, 0.05)
	tw.tween_property(letter, "scale", Vector2(1.5, 1.5), 0.12)
	tw.parallel().tween_property(letter, "modulate", Color(col.r * 2.0, col.g * 2.0, col.b * 2.0, 0.0), 0.18)
	await tw.finished
	if not is_instance_valid(shade):
		return
	lh.queue_free()
	# Lichtblitz in Gradfarbe
	var flash := ColorRect.new()
	flash.color = Color(col.r, col.g, col.b, 0.55)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(flash)
	flash.create_tween().tween_property(flash, "color:a", 0.0, 0.5)
	title.text = tr(Defs.TIER_KEYS[g]).to_upper() + "!"
	title.add_theme_color_override("font_color", col)
	title.add_theme_font_size_override("font_size", 40 + g * 4)
	var card := UIKit.panel(col, Color(col.r * 0.15, col.g * 0.15, col.b * 0.15, 0.97), 18)
	v.add_child(card)
	var cv := UIKit.vbox(6)
	card.add_child(cv)
	var fig := HeroArt.make(Defs.CLASSES[h["class"]]["shape"], h["accent"], 160)
	fig.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cv.add_child(fig)
	cv.add_child(UIKit.label(tr(String(h["name"])), 30, h["accent"]))
	cv.add_child(UIKit.label(tr(Defs.CLASSES[h["class"]]["name"]), 18, UIKit.BONE))
	var stars := _stars(g, 34)
	stars.visible_characters = 0
	cv.add_child(stars)
	cv.add_child(UIKit.label(tr("GRADE_LINE") % [tr(Defs.TIER_KEYS[g]), Fmt._dec(float(Defs.GRADE_MULT[g]), 2)], 16, col))
	var td: Dictionary = Defs.TRAITS[h["trait"]]
	cv.add_child(UIKit.label(tr(td["name"]) + ": " + tr(td["desc"]) % [int(round(float(td["v"]) * float(Defs.TIER_MULT[g]) * 100.0))], 15, UIKit.GOLD))
	if String(h.get("trait2", "")) != "":
		var td2: Dictionary = Defs.TRAITS[h["trait2"]]
		cv.add_child(UIKit.label(tr(td2["name"]) + ": " + tr(td2["desc"]) % [int(round(float(td2["v"]) * float(Defs.TIER_MULT[g]) * 100.0))], 15, UIKit.GOLD))
	card.scale = Vector2(0.6, 0.6)
	card.pivot_offset = Vector2(card.size.x / 2.0, 80)
	card.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(card, "scale", Vector2.ONE, 0.35)
	var st := create_tween()
	for k in Defs.GRADE_STARS[g]:
		st.tween_interval(0.18)
		st.tween_property(stars, "visible_characters", k + 1, 0.01)
	var btns := UIKit.hbox(10)
	v.add_child(btns)
	var again := UIKit.accent_button(tr("CM_AGAIN"), func():
		shade.queue_free()
		_post(kind), UIKit.GOLD, 18, 56)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.disabled = not Game.can_commission(kind)
	btns.add_child(again)
	var to_h := UIKit.button(tr("CM_TO_HEROES"), func():
		shade.queue_free()
		go("heroes"), 18, 56)
	to_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(to_h)
	var ok := UIKit.button(tr("OK"), func(): shade.queue_free(), 18, 56)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(ok)
