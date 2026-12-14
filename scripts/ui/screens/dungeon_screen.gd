extends Screen
## Auftragsbrett der Abenteurergilde: Zettel hängen an einer Holzwand und wiegen sich
## leicht. Antippen hebt den Zettel hervor, rechts steht der ganze Auftrag:
## Beschreibung, Element, Schwierigkeit, Tiefe, Anforderungen und Belohnung.

var board: Control
var detail: VBoxContainer
var notes: Array = []
var missions: Array = []
var sel := 0
var timer_lbl: Label

func _init() -> void:
	nav_tab = "dungeons"
	nav_title = TranslationServer.translate("MS_BOARD")
	scrollable = false

func build() -> void:
	missions = Game.mission_board()
	sel = clampi(int(params.get("sel", 0)), 0, maxi(0, missions.size() - 1))
	var h := UIKit.hbox(16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color("3e281c"), Color("8a5a3c"), 6, 0, 8))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(frame)
	board = Control.new()
	board.clip_contents = true
	board.draw.connect(_draw_board)
	frame.add_child(board)
	for i in missions.size():
		var n := _note(i)
		board.add_child(n)
		notes.append(n)
	board.resized.connect(_layout)
	timer_lbl = UIKit.label("", 16, Color("f4e4c1"))
	board.add_child(timer_lbl)
	var dp := UIKit.panel(UIKit.GOLD)
	dp.custom_minimum_size = Vector2(430, 0)
	h.add_child(dp)
	detail = UIKit.vbox(8)
	dp.add_child(detail)
	_show_detail()
	Tutorial.offer(self, [{"id": "board", "target": frame}, {"id": "dungeon", "target": dp}])

func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in notes.size():
		var n: Control = notes[i]
		if i != sel:
			n.rotation = n.get_meta("rot") + sin(t * 1.3 + i * 1.7) * 0.018
	if timer_lbl:
		var left := int(Game.mission_time_left())
		timer_lbl.text = tr("MS_REFRESH") % ["%d:%02d" % [left / 3600, (left % 3600) / 60]]

func _layout() -> void:
	var cols := 3
	var cw := board.size.x / cols
	var rh := 196.0
	for i in notes.size():
		var n: Control = notes[i]
		var c := i % cols
		var r := i / cols
		n.position = Vector2(c * cw + (cw - n.size.x) / 2.0, 26 + r * rh + (8 if c % 2 else 0))
		n.pivot_offset = Vector2(n.size.x / 2.0, 6)
	timer_lbl.position = Vector2(14, board.size.y - 30)
	timer_lbl.size = Vector2(board.size.x - 28, 24)
	timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	board.queue_redraw()

## Holzwand mit Brettern
func _draw_board() -> void:
	var s := board.size
	board.draw_rect(Rect2(Vector2.ZERO, s), Color("5a3a28"))
	var pw := 90.0
	for i in int(s.x / pw) + 1:
		board.draw_rect(Rect2(i * pw, 0, pw - 4, s.y), Color("664430") if i % 2 else Color("6e4a32"))
		board.draw_rect(Rect2(i * pw + pw - 4, 0, 4, s.y), Color("3e281c"))
		for k in 3:
			board.draw_rect(Rect2(i * pw + 20 + k * 17, fmod(i * 131.0 + k * 77.0, s.y), 3, 3), Color("3e281c"))

func _title(m: Dictionary) -> String:
	var dn := tr(Defs.DUNGEONS[int(m["dungeon"])]["name"])
	if m["story"]:
		return dn
	return tr(Defs.element(m["element"])["name"]) + ": " + dn

func _note(i: int) -> Control:
	var m: Dictionary = missions[i]
	var story: bool = m["story"]
	var el := Defs.element(m["element"])
	var b := Button.new()
	b.custom_minimum_size = Vector2(216, 172)
	b.size = Vector2(216, 172)
	b.focus_mode = Control.FOCUS_NONE
	var paper := Color("f4e4c1") if not story else Color("ffe9b0")
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = paper if st != "pressed" else paper.darkened(0.08)
		sb.set_corner_radius_all(3)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(3, 5)
		sb.border_color = UIKit.GOLD if i == sel else Color(0, 0, 0, 0.15)
		sb.set_border_width_all(4 if i == sel else 1)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 16
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ink := Color("3e281c")
	var kind := UIKit.label(tr("MS_STORY") if story else tr("MS_CONTRACT"), 16, Color("b13e53") if story else Color("566c86"))
	v.add_child(kind)
	var t := UIKit.label(_title(m), 19, ink)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_override("font", UIKit.font_black())
	v.add_child(t)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var ic := TextureRect.new()
	ic.texture = Figure.texture_for(el["icon"] if not story else "skull", el["accent"])
	ic.custom_minimum_size = Vector2(34, 34)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(ic)
	row.add_child(UIKit.label("  " + _skulls(int(m["tier"])) + "   " + tr("MS_FLOORS_SHORT") % int(m["floors"]), 17, ink))
	# Nadel oben
	var pin := Control.new()
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.position = Vector2(108, 8)
	var pc: Color = UIKit.RED if story else el["accent"]
	pin.draw.connect(func():
		pin.draw_circle(Vector2(2, 3), 9, Color(0, 0, 0, 0.35))
		pin.draw_circle(Vector2.ZERO, 9, pc)
		pin.draw_circle(Vector2(-3, -3), 3, Color(1, 1, 1, 0.7)))
	b.add_child(pin)
	b.set_meta("rot", randf_range(-0.05, 0.05))
	b.rotation = b.get_meta("rot")
	if i == sel:
		b.scale = Vector2(1.06, 1.06)
		b.z_index = 5
	_no_outline(b)
	b.pressed.connect(func(): _select(i))
	return b

## Tinte auf Papier: ohne den dunklen Umriss des Standard-Themes
func _no_outline(n: Node) -> void:
	for c in n.get_children():
		if c is Label:
			c.add_theme_constant_override("outline_size", 0)
		_no_outline(c)

func _skulls(t: int) -> String:
	return "%s %d" % [tr("MS_LVL"), t + 1]

func _select(i: int) -> void:
	if i == sel:
		return
	var old: Control = notes[sel]
	old.create_tween().tween_property(old, "scale", Vector2.ONE, 0.15)
	old.z_index = 0
	_restyle(old, false)
	sel = i
	var n: Control = notes[i]
	n.z_index = 5
	_restyle(n, true)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2(1.12, 1.12), 0.12)
	tw.parallel().tween_property(n, "rotation", 0.0, 0.12)
	tw.tween_property(n, "scale", Vector2(1.06, 1.06), 0.1)
	for c in detail.get_children():
		c.queue_free()
	_show_detail()
	detail.modulate.a = 0.0
	detail.create_tween().tween_property(detail, "modulate:a", 1.0, 0.2)

func _restyle(n: Button, on: bool) -> void:
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = (n.get_theme_stylebox(st) as StyleBoxFlat).duplicate()
		sb.border_color = UIKit.GOLD if on else Color(0, 0, 0, 0.15)
		sb.set_border_width_all(4 if on else 1)
		n.add_theme_stylebox_override(st, sb)

func _show_detail() -> void:
	if missions.is_empty():
		detail.add_child(UIKit.label(tr("MS_EMPTY"), 20, UIKit.GREY))
		return
	var m: Dictionary = missions[sel]
	var el := Defs.element(m["element"])
	var dg: Dictionary = Defs.DUNGEONS[int(m["dungeon"])]
	detail.add_child(UIKit.label(tr("MS_STORY") if m["story"] else tr("MS_CONTRACT"), 16, UIKit.RED if m["story"] else UIKit.GREY))
	detail.add_child(UIKit.title(_title(m), el["accent"] if not m["story"] else dg["accent"], 28))
	var desc := tr(dg["desc"]) if m["story"] else tr(el["desc"])
	detail.add_child(UIKit.label(desc, 17, UIKit.GREY))
	# Werte als Zeilen
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	detail.add_child(grid)
	var power := Game.party_power()
	var rec := float(m["power"])
	var pc := UIKit.GREEN if power >= rec else (UIKit.ORANGE if power >= rec * 0.7 else UIKit.RED)
	var rows := [
		[tr("MS_DIFF"), tr(Defs.tier(int(m["tier"]))["name"]), UIKit.RED if int(m["tier"]) > 0 else UIKit.BONE],
		[tr("MS_DEPTH"), tr("MS_FLOORS") % int(m["floors"]), UIKit.BONE],
		[tr("MS_REQ"), tr("MS_REQ_HEROES") % int(m["min_heroes"]), UIKit.GREEN if Game.data["party"].size() >= int(m["min_heroes"]) else UIKit.RED],
		[tr("MS_POWER"), "%s / %s" % [Fmt.num(power), Fmt.num(rec)], pc],
		[tr("MS_REWARD"), tr("MS_REWARD_V") % [Fmt.num(float(m["gold"])), Fmt.num(float(m["souls"]))], UIKit.GOLD],
	]
	for r in rows:
		grid.add_child(UIKit.label(r[0], 17, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(UIKit.label(r[1], 18, r[2], HORIZONTAL_ALIGNMENT_LEFT))
	if float(Defs.element(m["element"])["gold"]) > 1.0 or int(m["tier"]) > 0:
		detail.add_child(UIKit.label(tr("MS_LOOT_BONUS") % [int(round((float(Defs.tier(int(m["tier"]))["reward"]) * float(el["gold"]) - 1.0) * 100.0))], 16, UIKit.GOLD))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(sp)
	var prob := Game.mission_problem(m)
	if Game.run:
		detail.add_child(UIKit.label(tr("MS_RUNNING"), 17, UIKit.ORANGE))
		detail.add_child(UIKit.accent_button(tr("BTN_RESUME"), func(): main.resume_run(), UIKit.GOLD, 20, 64))
		return
	if prob != "":
		detail.add_child(UIKit.label(tr(prob) if prob != "MS_NEED_HEROES" else tr(prob) % int(m["min_heroes"]), 17, UIKit.RED))
		detail.add_child(UIKit.button(tr("BTN_TO_TAVERN"), func(): go("tavern"), 18, 56))
		return
	var acc := UIKit.accent_button(tr("MS_ACCEPT"), func():
		Game.start_mission(m)
		go("floor"), UIKit.RED, 24, 72)
	detail.add_child(acc)
