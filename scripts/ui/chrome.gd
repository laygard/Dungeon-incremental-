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

static func top_bar(title_text: String) -> Control:
	var bar := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.05, 0.85)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.border_color = Color(1, 1, 1, 0.06)
	sb.border_width_bottom = 2
	bar.add_theme_stylebox_override("panel", sb)
	var h := UIKit.hbox(14)
	bar.add_child(h)
	h.add_child(_counter(pill("coins", "", UIKit.GOLD), "vault"))
	h.add_child(_counter(pill("skull", "", UIKit.BLUE), "souls"))
	var t := UIKit.title(title_text, UIKit.BONE, 30)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(t)
	return bar

static func nav_bar(active: String, screen: Screen) -> Control:
	var bar := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.05, 0.92)
	sb.border_color = Color(1, 1, 1, 0.06)
	sb.border_width_top = 2
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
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
