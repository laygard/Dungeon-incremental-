class_name Chrome
extends RefCounted
## Rahmen der Menü-Bildschirme: Währungsleiste oben, Icon-Navigation unten.

const TABS := [
	["hub", "chest", "NAV_TOWN"],
	["heroes", "warrior", "NAV_HEROES"],
	["dungeons", "stairs", "NAV_DUNGEON"],
	["talents", "shrine", "NAV_TEMPLE"],
	["settings", "gear", "NAV_SETTINGS"],
]

## Pixel-Symbol als TextureRect.
static func icon(shape: String, sz := 40.0, acc := Color("b13e53")) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Figure.texture_for(shape, acc)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = Vector2(sz, sz)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Abgerundete Pille mit Symbol + Zahl.
static func pill(shape: String, text: String, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.06, 0.75)
	sb.set_corner_radius_all(22)
	sb.border_color = Color(col.r, col.g, col.b, 0.45)
	sb.set_border_width_all(2)
	sb.content_margin_left = 8
	sb.content_margin_right = 18
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	var h := UIKit.hbox(8)
	p.add_child(h)
	h.add_child(icon(shape, 36))
	var l := UIKit.label(text, 24, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(l)
	return p

## Zuletzt angezeigte Werte: Bei Änderung zählt die Zahl sichtbar hoch/runter.
static var shown := {}

static func _counter(p: PanelContainer, key: String) -> PanelContainer:
	var l: Label = p.get_child(0).get_child(1)
	var now := float(Game.data[key])
	var from := float(shown.get(key, now))
	shown[key] = now
	l.text = Fmt.num(from)
	if absf(now - from) < 0.5:
		l.text = Fmt.num(now)
		return p
	l.tree_entered.connect(func():
		var tw := l.create_tween()
		tw.tween_method(func(v: float): l.text = Fmt.num(v), from, now, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		if now > from:
			p.pivot_offset = Vector2(40, 22)
			var t2 := p.create_tween()
			t2.tween_property(p, "scale", Vector2(1.12, 1.12), 0.12)
			t2.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK), CONNECT_ONE_SHOT)
	return p

## Material-Chips: Symbol + „vorhanden/benötigt“ (rot, wenn es nicht reicht).
static func mat_row(need: Dictionary, fs := 15, show_have := true) -> HBoxContainer:
	var h := UIKit.hbox(8)
	for id in Defs.MAT_ORDER:
		if not need.has(id):
			continue
		var n := int(need[id])
		var have := Game.mat(id)
		var c := UIKit.hbox(2)
		c.add_child(icon(Defs.MATS[id]["icon"], fs + 9))
		var txt := ("%s/%d" % [Fmt.num(have), n]) if show_have else ("+%d" % n)
		var ok := have >= n or not show_have
		var tl := UIKit.label(txt, fs, UIKit.BONE if ok else UIKit.RED)
		tl.autowrap_mode = TextServer.AUTOWRAP_OFF
		c.add_child(tl)
		h.add_child(c)
	return h

## Gefundene Materialien als „Symbol +n“ (Beute, Run-Ende).
static func mat_gain(m: Dictionary, fs := 16) -> HBoxContainer:
	var h := mat_row(m, fs, false)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h

## Übersicht aller Materialien mit Fundort (Antippen der Material-Pille).
static func show_mats(main) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	main.dialog_layer.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(cc)
	var p := UIKit.panel(UIKit.GOLD, UIKit.PANEL, 18)
	p.custom_minimum_size = Vector2(minf(620.0, UIKit.view_size().x - 30.0), 0)
	cc.add_child(p)
	var v := UIKit.vbox(6)
	p.add_child(v)
	v.add_child(UIKit.title(TranslationServer.translate("MATS_T"), UIKit.GOLD, 28))
	var sub := UIKit.label(TranslationServer.translate("MATS_SUB"), 15, UIKit.GREY)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	for id in Defs.MAT_ORDER:
		var m: Dictionary = Defs.MATS[id]
		var row := UIKit.hbox(10)
		v.add_child(row)
		row.add_child(icon(m["icon"], 36))
		var tv := UIKit.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tv)
		tv.add_child(UIKit.label(TranslationServer.translate(m["name"]), 18, m["col"], HORIZONTAL_ALIGNMENT_LEFT))
		var src := UIKit.label(TranslationServer.translate(m["src"]), 13, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
		src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(src)
		var have := Game.mat(id)
		row.add_child(UIKit.label(Fmt.num(have), 22, UIKit.BONE if have > 0 else UIKit.DIM))
	v.add_child(UIKit.button(TranslationServer.translate("OK"), func(): shade.queue_free(), 18, 54))
	main.pop_in(shade, p)

## Waffensymbol mit Evolution (Umriss in Seltenheitsfarbe, Funkeln, Doppelumriss).
static func weapon_icon(w: Dictionary, size: float) -> TextureRect:
	var t := icon("w_" + String(w.get("type", "sword")), size)
	var r := clampi(int(w.get("rarity", 0)), 0, Defs.RARITY_COLORS.size() - 1)
	var e := Game.weapon_evo(w)
	if e > 0:
		t.texture = Figure.texture_for("w_" + String(w.get("type", "sword")), Color("b13e53"), false, e, Defs.RARITY_COLORS[r])
	return t

static func top_bar(title_text: String, inset_top := 0.0) -> Control:
	var bar := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0d0e17")
	var por := UIKit.portrait()
	sb.content_margin_left = 16 if por else 24
	sb.content_margin_right = 16 if por else 24
	# Hintergrund reicht unter das Kamera-Loch, der Inhalt beginnt darunter
	sb.content_margin_top = 10 + inset_top
	sb.content_margin_bottom = 10
	sb.border_color = Color(UIKit.GOLD, 0.35)
	sb.border_width_bottom = 2
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	bar.add_theme_stylebox_override("panel", sb)
	var h := UIKit.hbox(8 if por else 14)
	bar.add_child(h)
	h.add_child(_counter(pill("coins", "", UIKit.GOLD), "vault"))
	h.add_child(_counter(pill("skull", "", UIKit.BLUE), "souls"))
	var total := 0
	for k in Defs.MAT_ORDER:
		total += Game.mat(k)
	var mp := pill("bag", Fmt.num(total), UIKit.BONE)
	mp.mouse_filter = Control.MOUSE_FILTER_STOP
	mp.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var ml = mp.get_tree().root.get_node_or_null("Main")
			if ml == null:
				ml = mp.get_tree().current_scene
			show_mats(ml))
	h.add_child(mp)
	var t := UIKit.title(title_text, UIKit.GOLD, 22 if por else 28)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.clip_text = true
	h.add_child(t)
	return bar

static func nav_bar(active: String, screen: Screen, inset_bottom := 0.0) -> Control:
	var bar := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0d0e17")
	sb.border_color = Color(UIKit.GOLD, 0.25)
	sb.border_width_top = 2
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4 + inset_bottom
	bar.add_theme_stylebox_override("panel", sb)
	var h := UIKit.hbox(0)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(h)
	for tab in TABS:
		var id: String = tab[0]
		var b := Button.new()
		b.custom_minimum_size = Vector2(minf(170.0, floor(UIKit.view_size().x / TABS.size())), 76)
		b.flat = true
		var on := id == active
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, empty)
		var v := UIKit.vbox(0)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var ic := icon(tab[1], 48 if on else 40)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not on:
			ic.modulate = Color(0.65, 0.65, 0.75)
		v.add_child(ic)
		var l := UIKit.label(TranslationServer.translate(tab[2]), 15, UIKit.GOLD if on else UIKit.GREY)
		v.add_child(l)
		# Roter Punkt: abholbereite Tagesaufgaben
		if id == "dungeons" and Game.daily_claimable() > 0:
			var dot := Control.new()
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.position = Vector2(112, 8)
			dot.draw.connect(func():
				dot.draw_circle(Vector2.ZERO, 9, UIKit.RED)
				dot.draw_circle(Vector2.ZERO, 9, Color("1a1c2c"), false, 2.0))
			b.add_child(dot)
		if on:
			# leuchtender Punkt unter dem aktiven Tab
			var glow := ColorRect.new()
			glow.color = UIKit.GOLD
			glow.custom_minimum_size = Vector2(36, 4)
			glow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(glow)
		if id == "hub" and Game.expeditions_ready() > 0:
			l.text += " (" + str(Game.expeditions_ready()) + ")"
		b.pressed.connect(func(): screen.go(id))
		UIKit.juice(b)
		h.add_child(b)
	return bar
