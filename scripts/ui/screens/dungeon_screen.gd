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
var action: VBoxContainer          # feste Knöpfe unter den Details (scrollen nicht weg)

func _init() -> void:
	nav_tab = "dungeons"
	nav_title = TranslationServer.translate("MS_BOARD")
	scrollable = false

const PER_PAGE := 6                 # Zettel je Seite (kein Scrollen: lieber blättern)
var tab := "main"
var page := 0
var page_lbl: Label
var first_contract := 3              # Index des ersten echten Auftrags in missions

func build() -> void:
	missions = Game.mission_board()
	missions.insert(0, {"daily": true})
	missions.insert(1, {"main": true})
	missions.insert(2, {"bounty": true})
	# Tab aus den Parametern; alte Aufrufe mit "sel" landen im passenden Tab
	if params.has("tab"):
		tab = String(params["tab"])
	elif params.has("sel"):
		tab = ["daily", "main", "bounty"][int(params["sel"])] if int(params["sel"]) < first_contract else "contracts"
	match tab:
		"daily":
			sel = 0
		"main":
			sel = 1
		"bounty":
			sel = 2
		_:
			sel = clampi(int(params.get("sel", first_contract)), first_contract, maxi(first_contract, missions.size() - 1))
	page = clampi(int(params.get("page", (sel - first_contract) / PER_PAGE)), 0, _pages() - 1)
	if tab == "contracts" and (sel - first_contract) / PER_PAGE != page:
		sel = first_contract + page * PER_PAGE
	# Reiter oben – mit Hinweis-Zahl, wenn etwas abzuholen ist
	var items := [["main", tr("MAIN_T")], ["contracts", tr("MS_TAB_CONTRACTS")],
		["bounty", tr("BT_T"), Game.bounty_claimable()], ["daily", tr("MS_TAB_DAILY"), Game.daily_claimable()]]
	root.add_child(UIKit.tab_bar(items, tab, func(id): go("dungeons", {"tab": id})))
	var h := UIKit.split(12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)
	if tab == "contracts":
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", UIKit.box(Color("3e281c"), Color("8a5a3c"), 6, 0, 8))
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.custom_minimum_size = Vector2(0, 410) if UIKit.portrait() else Vector2(0, 0)
		h.add_child(frame)
		var bv := UIKit.vbox(4)
		frame.add_child(bv)
		board = Control.new()
		board.clip_contents = true
		board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		board.size_flags_vertical = Control.SIZE_EXPAND_FILL
		board.draw.connect(_draw_board)
		bv.add_child(board)
		for i in range(first_contract + page * PER_PAGE, mini(missions.size(), first_contract + (page + 1) * PER_PAGE)):
			var n := _note(i)
			board.add_child(n)
			n.set_meta("idx", i)
			notes.append(n)
		board.resized.connect(_layout)
		# Blättern statt Scrollen
		var pr := UIKit.hbox(10)
		pr.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_child(pr)
		var prev := UIKit.button("◀", func(): go("dungeons", {"tab": "contracts", "page": page - 1}), 20, 48)
		prev.custom_minimum_size.x = 90
		prev.disabled = page <= 0
		pr.add_child(prev)
		page_lbl = UIKit.label(tr("MS_PAGE") % [page + 1, _pages()], 17, Color("f4e4c1"))
		page_lbl.custom_minimum_size.x = 120
		pr.add_child(page_lbl)
		var nxt := UIKit.button("▶", func(): go("dungeons", {"tab": "contracts", "page": page + 1}), 20, 48)
		nxt.custom_minimum_size.x = 90
		nxt.disabled = page >= _pages() - 1
		pr.add_child(nxt)
		timer_lbl = UIKit.label("", 14, Color("f4e4c1"))
		bv.add_child(timer_lbl)
	var dp := UIKit.panel(UIKit.GOLD)
	dp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if tab == "contracts" and not UIKit.portrait():
		dp.custom_minimum_size = Vector2(430, 0)
		dp.size_flags_horizontal = Control.SIZE_FILL
	h.add_child(dp)
	var dcol := UIKit.vbox(8)
	dp.add_child(dcol)
	var dscroll := ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dcol.add_child(dscroll)
	action = UIKit.vbox(6)
	dcol.add_child(action)
	detail = UIKit.vbox(8)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(detail)
	dscroll.resized.connect(func(): detail.custom_minimum_size.y = dscroll.size.y)
	_show_detail()
	Tutorial.offer(self, [{"id": "dungeon", "target": dp}])

func _pages() -> int:
	return maxi(1, ceili(float(missions.size() - first_contract) / float(PER_PAGE)))

func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for k in notes.size():
		var n: Control = notes[k]
		if int(n.get_meta("idx", -1)) != sel:
			n.rotation = n.get_meta("rot") + sin(t * 1.3 + k * 1.7) * 0.018
	if timer_lbl:
		var left := int(Game.mission_time_left())
		timer_lbl.text = tr("MS_REFRESH") % ["%d:%02d" % [left / 3600, (left % 3600) / 60]]

func _layout() -> void:
	if board == null:
		return
	var cols := 3
	var rows := 2
	var cw := board.size.x / cols
	var rh := board.size.y / rows
	for k in notes.size():
		var n: Control = notes[k]
		var c := k % cols
		var r := k / cols
		n.position = Vector2(c * cw + (cw - n.size.x) / 2.0, r * rh + (rh - n.size.y) / 2.0 + (6 if c % 2 else 0))
		n.pivot_offset = Vector2(n.size.x / 2.0, 6)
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
	if m["story"] or not m.has("place"):
		if m["story"] or m["element"] == "none":
			return dn
		return tr(Defs.element(m["element"])["name"]) + ": " + dn
	if String(m.get("mod", "")) == "hunt" and m.has("foe"):
		return tr("MS_WANTED") % tr(Defs.ENEMIES[m["foe"]]["name"])
	var th := DungeonTheme.id_for(int(m["dungeon"]), String(m["element"]))
	return tr("PLACE_%s_%d" % [th.to_upper(), int(m["place"]) % 6])

## Jeder Zettel hat ein eigenes Aussehen: Papierfarbe nach Element, Form nach Auftragsart
## (Steckbrief, Schatzkarte, Säuberungsbefehl, Rätselpergament) und den Leitgegner als Bild.
const PAPER := {"none": "f4e4c1", "ice": "d6ecf3", "fire": "f7d4b4", "venom": "dcedc2", "gold": "ffe08a"}
const MOD_STYLE := {
	"hunt": {"paper": "e8cf98", "ink": "3e281c", "kind": "8f1d21"},
	"treasure": {"paper": "efd9a4", "ink": "4a3020", "kind": "8a5a3c"},
	"purge": {"paper": "d3cfc8", "ink": "1a1c2c", "kind": "b13e53"},
	"mystery": {"paper": "3b2a4f", "ink": "efe2ff", "kind": "c9a0ef"},
}

func _note(i: int) -> Control:
	var m: Dictionary = missions[i]
	if m.has("daily"):
		return _daily_note(i)
	if m.has("main"):
		return _main_note(i)
	if m.has("bounty"):
		return _bounty_note(i)
	var story: bool = m["story"]
	var el := Defs.element(m["element"])
	var mod := String(m.get("mod", ""))
	var rare := bool(m.get("rare", false))
	var ms: Dictionary = MOD_STYLE.get(mod, {})
	var b := Button.new()
	b.custom_minimum_size = Vector2(216, 152)
	b.size = Vector2(216, 152)
	b.focus_mode = Control.FOCUS_NONE
	var paper := Color("ffe9b0") if story else Color(ms.get("paper", PAPER.get(String(m["element"]), "f4e4c1")))
	var ink := Color(ms.get("ink", "3e281c"))
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = paper if st != "pressed" else paper.darkened(0.08)
		sb.set_corner_radius_all(3 if mod != "hunt" else 0)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(3, 5)
		var edge := Color(0, 0, 0, 0.15)
		if rare:
			edge = Color("ef7d57")
		elif mod == "hunt":
			edge = Color("5a3a28")
		elif mod == "purge":
			edge = Color("b13e53")
		sb.border_color = UIKit.GOLD if i == sel else edge
		sb.set_border_width_all(4 if i == sel or rare else (3 if mod == "hunt" or mod == "purge" else 1))
		if rare:
			sb.shadow_color = Color("ffcd75", 0.55)
			sb.shadow_size = 14
			sb.shadow_offset = Vector2.ZERO
		b.add_theme_stylebox_override(st, sb)
	# Hintergrund-Motiv je Auftragsart
	var deco := Control.new()
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var seed_v := hash(String(m["id"]))
	deco.draw.connect(func(): _draw_note_deco(deco, "gold" if rare else mod, el["accent"], seed_v))
	if rare:
		# funkelt ständig
		var tw := deco.create_tween().set_loops()
		tw.tween_callback(deco.queue_redraw).set_delay(0.12)
	b.add_child(deco)
	# Leitgegner groß rechts (bei Hauptaufträgen der Boss)
	var foe := String(m.get("foe", ""))
	if story:
		foe = String(Defs.DUNGEONS[int(m["dungeon"])]["boss"])
	if foe != "":
		var fr := TextureRect.new()
		fr.texture = Figure.texture_for(Defs.ENEMIES[foe]["shape"], el["accent"] if not story else UIKit.RED)
		fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fr.flip_h = true
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var big := mod == "hunt"
		fr.size = Vector2(74, 74) if big else Vector2(58, 58)
		fr.position = Vector2(136, 46) if big else Vector2(150, 54)
		fr.modulate = Color(1, 1, 1, 0.95 if big else 0.85)
		b.add_child(fr)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 16
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ktxt := tr("MS_STORY") if story else (tr("MS_CONTRACT") if mod == "" else tr("MOD_" + mod.to_upper()).to_upper())
	if rare:
		ktxt = tr("MS_GOLD")
	var kc := Color("b13e53") if story else Color(ms.get("kind", "566c86"))
	if not story and mod == "":
		kc = (el["accent"] as Color).darkened(0.45)
	if rare:
		kc = Color("8f1d21")
	var kind := UIKit.label(ktxt, 15, kc)
	kind.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(kind)
	var ttl := _title(m)
	var longest := 0
	for w in ttl.split(" "):
		longest = maxi(longest, w.length())
	# Lange Einzelwörter kleiner setzen statt mitten im Wort umzubrechen
	var t := UIKit.label(ttl, 18 if longest <= 11 or foe == "" else (16 if longest <= 13 else 14), ink)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	t.max_lines_visible = 2
	t.custom_minimum_size = Vector2(190 if foe == "" else 132, 0)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if foe != "" else HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", UIKit.font_black())
	if foe != "":
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(t)
	if not story:
		var sub := UIKit.label(tr(Defs.DUNGEONS[int(m["dungeon"])]["name"]), 13, Color(ink, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
		sub.autowrap_mode = TextServer.AUTOWRAP_OFF
		sub.clip_text = true
		sub.custom_minimum_size = Vector2(132, 0)
		sub.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(sub)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var ic := TextureRect.new()
	ic.texture = Figure.texture_for(el["icon"] if not story else "skull", el["accent"])
	if mod != "" and Defs.MISSION_MOD_ICON.has(mod):
		ic.texture = Figure.texture_for(Defs.MISSION_MOD_ICON[mod], el["accent"])
	ic.custom_minimum_size = Vector2(30, 30)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(ic)
	var rl := UIKit.label(" " + _skulls(int(m["tier"])) + "  " + tr("MS_FLOORS_SHORT") % int(m["floors"]), 16, ink)
	rl.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(rl)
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
	if story and Game.data["bosses"].has(int(m["dungeon"])):
		b.add_child(_stamp(tr("MS_BEATEN"), UIKit.GREEN, Vector2(92, 84), -0.2))
	if rare:
		b.add_child(_stamp(tr("MS_RARE"), Color("b13e53"), Vector2(118, 98), -0.18))
	b.set_meta("rot", randf_range(-0.05, 0.05))
	b.rotation = b.get_meta("rot")
	if i == sel:
		b.scale = Vector2(1.06, 1.06)
		b.z_index = 5
	_no_outline(b)
	_tap(b, i)
	return b

## Motiv auf dem Zettel: Schatzkarte (Pfad + X), Steckbrief (Rahmen), Säuberung (rotes Band),
## Rätsel (Runen), sonst Elementzeichen (Eiskristalle, Flammen, Tropfen) dezent im Papier.
func _draw_note_deco(c: Control, mod: String, acc: Color, sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var s := c.size
	match mod:
		"gold":
			# Münzen und Funkeln (Funkeln wandert mit der Zeit)
			for k in 12:
				var at := Vector2(r.randf() * s.x, 20 + r.randf() * (s.y - 26))
				c.draw_circle(at, 4.0 + r.randf() * 3.0, Color("ef7d57", 0.35))
				c.draw_circle(at + Vector2(-1, -1), 2.5 + r.randf() * 2.0, Color("ffcd75", 0.8))
			var tt := Time.get_ticks_msec() / 1000.0
			for k in 5:
				var sp := Vector2(r.randf() * s.x, r.randf() * s.y)
				var a := maxf(0.0, sin(tt * 3.0 + k * 1.7))
				var ln := 3.0 + 5.0 * a
				c.draw_line(sp - Vector2(ln, 0), sp + Vector2(ln, 0), Color(1, 1, 1, a), 2.0)
				c.draw_line(sp - Vector2(0, ln), sp + Vector2(0, ln), Color(1, 1, 1, a), 2.0)
		"treasure":
			var p := Vector2(20, s.y - 30)
			for k in 7:
				var q := p + Vector2(18 + r.randf() * 6, -8 + r.randf() * 14)
				c.draw_dashed_line(p, q, Color("8a5a3c", 0.55), 2.0, 5.0)
				p = q
			c.draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), Color("b13e53"), 3.0)
			c.draw_line(p + Vector2(-6, 6), p + Vector2(6, -6), Color("b13e53"), 3.0)
		"hunt":
			c.draw_rect(Rect2(Vector2(6, 6), s - Vector2(12, 12)), Color("5a3a28", 0.5), false, 2.0)
			for k in 4:
				c.draw_circle(Vector2(r.randf() * s.x, r.randf() * s.y), 2 + r.randf() * 4, Color("8a5a3c", 0.25))
		"purge":
			c.draw_colored_polygon(PackedVector2Array([Vector2(s.x - 70, 0), Vector2(s.x - 40, 0), Vector2(s.x, 40), Vector2(s.x, 70)]), Color("b13e53", 0.35))
		"mystery":
			for k in 9:
				var at := Vector2(r.randf() * s.x, 30 + r.randf() * (s.y - 40))
				c.draw_string(UIKit.font_black(), at, ["ᚱ", "ᛟ", "ᚦ", "ᛉ", "?"][r.randi_range(0, 4)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("c9a0ef", 0.22))
		_:
			for k in 6:
				var at := Vector2(r.randf() * s.x, 24 + r.randf() * (s.y - 30))
				var rad := 3.0 + r.randf() * 4.0
				c.draw_circle(at, rad, Color(acc, 0.12))

## Schräger Stempel auf einem Zettel.
func _stamp(txt: String, col: Color, pos: Vector2, rot: float) -> Control:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.12)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.label(txt, 13, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_override("font", UIKit.font_black())
	pc.add_child(l)
	pc.position = pos
	pc.rotation = rot
	return pc

## Tinte auf Papier: ohne den dunklen Umriss des Standard-Themes
## Antippen wählt aus, Wischen scrollt das Brett (ohne versehentliche Auswahl).
func _tap(b: Button, i: int) -> void:
	b.pressed.connect(func(): _select(i))

func _no_outline(n: Node) -> void:
	for c in n.get_children():
		if c is Label:
			c.add_theme_constant_override("outline_size", 0)
		_no_outline(c)

## Roter Zettel „Tagesaufgaben“ mit Häkchen-Zähler und Hinweis-Punkt.
func _daily_note(i: int) -> Control:
	var d := Game.daily()
	var done := 0
	for q in d["quests"]:
		if Game.daily_done(q):
			done += 1
	var b := Button.new()
	b.custom_minimum_size = Vector2(216, 152)
	b.size = Vector2(216, 152)
	b.focus_mode = Control.FOCUS_NONE
	var paper := Color("e8b4a0")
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
	v.offset_top = 18
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(UIKit.label(tr("DQ_NOTE"), 16, Color("5d275d")))
	var t := UIKit.label(tr("DQ_T"), 22, Color("3e281c"))
	t.add_theme_font_override("font", UIKit.font_black())
	v.add_child(t)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	v.add_child(UIKit.label("%d / %d" % [mini(Game.daily_claimed_n(), Defs.DAILY_COUNT), Defs.DAILY_COUNT], 22, Color("3e281c")))
	var pin := Control.new()
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.position = Vector2(108, 8)
	var ready := Game.daily_claimable() > 0
	pin.draw.connect(func():
		pin.draw_circle(Vector2(2, 3), 9, Color(0, 0, 0, 0.35))
		pin.draw_circle(Vector2.ZERO, 9, UIKit.GOLD)
		if ready:
			var a := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 200.0)
			pin.draw_circle(Vector2(96, 4), 11, Color(UIKit.RED, a))
			pin.draw_string(UIKit.font_black(), Vector2(91, 11), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE))
	if ready:
		pin.set_process(true)
		var tw := pin.create_tween().set_loops()
		tw.tween_callback(pin.queue_redraw).set_delay(0.05)
	b.add_child(pin)
	b.set_meta("rot", randf_range(-0.05, 0.05))
	b.rotation = b.get_meta("rot")
	if i == sel:
		b.scale = Vector2(1.06, 1.06)
		b.z_index = 5
	_no_outline(b)
	_tap(b, i)
	return b

func _show_daily() -> void:
	var d := Game.daily()
	detail.add_child(UIKit.label(tr("DQ_NOTE"), 16, UIKit.RED))
	detail.add_child(UIKit.title(tr("DQ_T"), UIKit.GOLD, 28))
	for i in d["quests"].size():
		var q: Dictionary = d["quests"][i]
		var p := UIKit.panel(UIKit.GREEN if q["claimed"] else (UIKit.GOLD if Game.daily_done(q) else UIKit.DIM), Color(0.05, 0.05, 0.09, 0.9), 8)
		detail.add_child(p)
		var h := UIKit.hbox(10)
		p.add_child(h)
		var ic := Chrome.icon(Defs.DAILY_POOL[q["k"]]["icon"], 40)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var v := UIKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var qt := tr("DQ_" + String(q["k"]).to_upper()) % [Fmt.num(float(q["goal"]))]
		if bool(q.get("new", false)) and not q["claimed"]:
			qt = tr("MS_NEW") + "  " + qt
		v.add_child(UIKit.label(qt, 17, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(UIKit.bar(float(q["prog"]), float(q["goal"]), UIKit.GOLD, 10))
		v.add_child(UIKit.label("%s / %s   ·   %s" % [Fmt.num(float(q["prog"])), Fmt.num(float(q["goal"])), tr("MS_REWARD_V") % [Fmt.num(float(q["gold"])), Fmt.num(float(q["souls"]))]], 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
		if q["claimed"]:
			h.add_child(UIKit.label(tr("DQ_CLAIMED"), 17, UIKit.GREEN))
		elif Game.daily_done(q):
			var idx: int = i
			var cb := UIKit.accent_button(tr("DQ_CLAIM"), func():
				Game.claim_daily(idx)
				go("dungeons", {"tab": tab, "sel": sel, "page": page}), UIKit.GOLD, 17, 54)
			cb.custom_minimum_size.x = 120
			h.add_child(cb)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(sp)
	detail.add_child(UIKit.label(tr("DQ_PROGRESS") % [mini(Game.daily_claimed_n(), Defs.DAILY_COUNT), Defs.DAILY_COUNT], 16, UIKit.GOLD))
	var left_r := Defs.DAILY_REFILLS - int(d.get("refills", 0))
	if left_r > 0:
		detail.add_child(UIKit.label(tr("DQ_REFILL") % left_r, 14, UIKit.GREY))
	var bonus := UIKit.accent_button(tr("DQ_BONUS"), func():
		Game.claim_daily_bonus()
		go("dungeons", {"tab": tab, "sel": sel, "page": page}), UIKit.RED, 18, 60)
	bonus.disabled = not Game.daily_bonus_ready()
	if d["bonus"]:
		bonus.text = tr("DQ_BONUS_DONE")
	action.add_child(bonus)
	var left := 86400 - int(fposmod(Game.now() + float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0, 86400.0))
	detail.add_child(UIKit.label(tr("DQ_RESET") % ["%d:%02d" % [left / 3600, (left % 3600) / 60]], 15, UIKit.DIM))

# --- Hauptgruft ---------------------------------------------------------------------
var main_from := -1

## Großer dunkler Zettel mit Siegel: die Hauptgeschichte.
func _main_note(i: int) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(216, 152)
	b.size = Vector2(216, 152)
	b.focus_mode = Control.FOCUS_NONE
	var paper := Color("2b1d2e")
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = paper if st != "pressed" else paper.darkened(0.1)
		sb.set_corner_radius_all(3)
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = 7
		sb.shadow_offset = Vector2(3, 5)
		sb.border_color = UIKit.GOLD if i == sel else Color("b13e53")
		sb.set_border_width_all(4 if i == sel else 2)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 14
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(UIKit.label(tr("MAIN_NOTE"), 15, Color("ef7d57")))
	var t := UIKit.label(tr("MAIN_T"), 23, UIKit.GOLD)
	t.add_theme_font_override("font", UIKit.font_black())
	v.add_child(t)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var cp := int(Game.data.get("main_cp", 0))
	v.add_child(UIKit.label(tr("MAIN_NOTE_FROM") % [cp + 1] if cp > 0 else tr("MAIN_START_1"), 16, Color("f4e4c1")))
	# Wachssiegel
	var seal := Control.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.position = Vector2(178, 112)
	seal.draw.connect(func():
		seal.draw_circle(Vector2.ZERO, 17, Color("8f1d21"))
		seal.draw_circle(Vector2.ZERO, 12, Color("b13e53"))
		seal.draw_string(UIKit.font_black(), Vector2(-7, 7), "V", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffcd75")))
	b.add_child(seal)
	b.set_meta("rot", randf_range(-0.03, 0.03))
	b.rotation = b.get_meta("rot")
	if i == sel:
		b.scale = Vector2(1.06, 1.06)
		b.z_index = 5
	_no_outline(b)
	_tap(b, i)
	return b

func _show_main() -> void:
	var starts := Game.main_starts()
	if main_from < 0 or not starts.has(main_from):
		main_from = starts[starts.size() - 1]
	detail.add_child(UIKit.label(tr("MAIN_NOTE"), 16, UIKit.RED))
	detail.add_child(UIKit.title(tr("MAIN_T"), UIKit.GOLD, 30))
	var d := UIKit.label(tr("MAIN_D"), 17, UIKit.GREY)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(d)
	var cp := int(Game.data.get("main_cp", 0))
	var best := int(Game.data["best"].get("main", 0))
	detail.add_child(UIKit.label(tr("MAIN_PROGRESS") % [cp, best] if cp > 0 else tr("MAIN_NONE"), 16, UIKit.ORANGE))
	detail.add_child(UIKit.label(tr("MAIN_PICK"), 19, UIKit.BONE))
	var grid := GridContainer.new()
	grid.columns = 2 if UIKit.portrait() else 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(grid)
	for st in starts:
		var depth: int = st
		var txt := tr("MAIN_START_1") if depth == 1 else tr("MAIN_START_N") % [depth - 1, tr(Defs.DUNGEONS[Defs.main_theme(depth)]["name"])]
		var b := UIKit.button(txt, func():
			main_from = depth
			for c in action.get_children():
				c.queue_free()
			for c in detail.get_children():
				c.queue_free()
			_show_detail(), 15, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if depth == main_from:
			UIKit.paint_button(b, UIKit.GOLD)
		grid.add_child(b)
	# Was den Einstieg erwartet
	var ch := Defs.main_chapter(main_from)
	var el := Defs.main_element(main_from)
	var chn := tr(Defs.DUNGEONS[Defs.main_theme(main_from)]["name"])
	if el != "none":
		chn = tr(Defs.element(el)["name"]) + ": " + chn
	detail.add_child(UIKit.label(tr("MAIN_CHAPTER_L") % [ch + 1, chn], 18, Defs.DUNGEONS[Defs.main_theme(main_from)]["accent"]))
	# Wächter am Ende dieses Kapitels – mit Figur
	var bd := (ch + 1) * Defs.MAIN_CHAPTER
	var bid := Defs.main_boss(bd)
	var bdef := Defs.enemy_def(bid)
	var brow := UIKit.hbox(10)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_child(brow)
	var bf := HeroArt.make(String(bdef["shape"]), bdef.get("tint", UIKit.RED), 56)
	bf.custom_minimum_size = Vector2(56, 56)
	bf.flip = true
	brow.add_child(bf)
	var bl := UIKit.label(tr("MAIN_WARDEN") % [bd, tr(String(bdef["name"]))], 16, UIKit.RED, HORIZONTAL_ALIGNMENT_LEFT)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(bl)
	var power := Game.party_power()
	var rec := Game.main_power(main_from)
	var pc := UIKit.GREEN if power >= rec else (UIKit.ORANGE if power >= rec * 0.7 else UIKit.RED)
	detail.add_child(UIKit.label("%s: %s / %s" % [tr("MS_POWER"), Fmt.num(power), Fmt.num(rec)], 17, pc))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(sp)
	if Game.run:
		detail.add_child(UIKit.label(tr("MS_RUNNING"), 17, UIKit.ORANGE))
		action.add_child(UIKit.accent_button(tr("BTN_RESUME"), func(): main.resume_run(), UIKit.GOLD, 20, 64))
		return
	if Game.data["party"].is_empty():
		action.add_child(UIKit.button(tr("BTN_TO_TAVERN"), func(): go("tavern"), 18, 56))
		return
	var from := main_from
	action.add_child(UIKit.accent_button(tr("MAIN_GO"), func():
		Game.start_main(from)
		go("floor"), UIKit.RED, 24, 72))

# --- Kopfgeldbrett (Monsterjagd) ------------------------------------------------------
func _bounty_note(i: int) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(216, 152)
	b.size = Vector2(216, 152)
	b.focus_mode = Control.FOCUS_NONE
	var paper := Color("e8cf98")
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = paper if st != "pressed" else paper.darkened(0.08)
		sb.set_corner_radius_all(2)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(3, 5)
		sb.border_color = UIKit.GOLD if i == sel else Color("8f1d21")
		sb.set_border_width_all(4 if i == sel else 2)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 12
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(UIKit.label(tr("BT_NOTE"), 15, Color("8f1d21")))
	var t := UIKit.label(tr("BT_T"), 22, Color("3e281c"))
	t.add_theme_font_override("font", UIKit.font_black())
	v.add_child(t)
	# drei kleine Steckbrief-Köpfe
	var heads := HBoxContainer.new()
	heads.alignment = BoxContainer.ALIGNMENT_CENTER
	heads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(heads)
	var list: Array = Game.bounties()["list"]
	for k in mini(4, list.size()):
		var q: Dictionary = list[k]
		var f := HeroArt.make(String(Defs.ENEMIES[q["foe"]]["shape"]), Color("b13e53"), 40)
		f.custom_minimum_size = Vector2(40, 40)
		f.flip = true
		f.modulate = Color(1, 1, 1, 0.35) if q["claimed"] else Color.WHITE
		heads.add_child(f)
	var done := list.filter(func(q): return q["claimed"]).size()
	v.add_child(UIKit.label("%d / %d" % [done, list.size()], 18, Color("3e281c")))
	var ready := Game.bounty_claimable() > 0
	if ready:
		var dot := Control.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.position = Vector2(200, 10)
		dot.draw.connect(func():
			dot.draw_circle(Vector2.ZERO, 11, UIKit.RED)
			dot.draw_string(UIKit.font_black(), Vector2(-5, 7), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE))
		b.add_child(dot)
	b.set_meta("rot", randf_range(-0.05, 0.05))
	b.rotation = b.get_meta("rot")
	if i == sel:
		b.scale = Vector2(1.06, 1.06)
		b.z_index = 5
	_no_outline(b)
	_tap(b, i)
	return b

func _show_bounty() -> void:
	detail.add_child(UIKit.label(tr("BT_NOTE"), 16, UIKit.RED))
	detail.add_child(UIKit.title(tr("BT_T"), UIKit.GOLD, 28))
	var dd := UIKit.label(tr("BT_D"), 16, UIKit.GREY)
	dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(dd)
	var list: Array = Game.bounties()["list"]
	for i in list.size():
		var q: Dictionary = list[i]
		var ed: Dictionary = Defs.ENEMIES[q["foe"]]
		var ready: bool = not q["claimed"] and int(q["prog"]) >= int(q["goal"])
		var p := UIKit.panel(UIKit.GREEN if q["claimed"] else (UIKit.GOLD if ready else (UIKit.RED if q.get("boss", false) else UIKit.DIM)), Color(0.05, 0.05, 0.09, 0.9), 8)
		detail.add_child(p)
		var h := UIKit.hbox(10)
		p.add_child(h)
		var f := HeroArt.make(String(ed["shape"]), Color("b13e53"), 56)
		f.custom_minimum_size = Vector2(56, 56)
		f.flip = true
		f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(f)
		var v := UIKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var head := (tr("BT_BOSS") if q.get("boss", false) else tr("BT_HUNT")) % [int(q["goal"]), tr(ed["name"])]
		v.add_child(UIKit.label(head, 17, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(UIKit.label(tr("BT_WHERE") % tr(Defs.DUNGEONS[Game.foe_home(q["foe"])]["name"]), 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
		v.add_child(UIKit.bar(float(q["prog"]), float(q["goal"]), UIKit.GOLD, 10))
		var rw := tr("MS_REWARD_V") % [Fmt.num(float(q["gold"])), Fmt.num(float(q["souls"]))] + "  ·  +%d %s" % [int(q["mat_n"]), tr("MAT_" + String(q["mat"]).to_upper())]
		var rl := UIKit.label("%d / %d   ·   %s" % [int(q["prog"]), int(q["goal"]), rw], 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(rl)
		if q["claimed"]:
			h.add_child(UIKit.label(tr("DQ_CLAIMED"), 16, UIKit.GREEN))
		elif ready:
			var idx: int = i
			var cb := UIKit.accent_button(tr("DQ_CLAIM"), func():
				Game.claim_bounty(idx)
				go("dungeons", {"tab": tab, "sel": sel, "page": page}), UIKit.GOLD, 17, 54)
			cb.custom_minimum_size.x = 110
			h.add_child(cb)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(sp)
	var left := 86400 - int(fposmod(Game.now() + float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0, 86400.0))
	detail.add_child(UIKit.label(tr("BT_RESET") % ["%d:%02d" % [left / 3600, (left % 3600) / 60]], 15, UIKit.DIM))

func _skulls(t: int) -> String:
	return "%s %d" % [tr("MS_LVL"), t + 1]

func _select(i: int) -> void:
	if i == sel:
		return
	var old := _note_of(sel)
	if old:
		old.create_tween().tween_property(old, "scale", Vector2.ONE, 0.15)
		old.z_index = 0
		_restyle(old, false)
	sel = i
	var n := _note_of(i)
	if n == null:
		return
	n.z_index = 5
	_restyle(n, true)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2(1.12, 1.12), 0.12)
	tw.parallel().tween_property(n, "rotation", 0.0, 0.12)
	tw.tween_property(n, "scale", Vector2(1.06, 1.06), 0.1)
	for c in action.get_children():
		c.queue_free()
	for c in detail.get_children():
		c.queue_free()
	_show_detail()
	detail.modulate.a = 0.0
	detail.create_tween().tween_property(detail, "modulate:a", 1.0, 0.2)

func _note_of(i: int) -> Button:
	for n in notes:
		if int(n.get_meta("idx", -1)) == i:
			return n
	return null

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
	if m.has("daily"):
		_show_daily()
		return
	if m.has("main"):
		_show_main()
		return
	if m.has("bounty"):
		_show_bounty()
		return
	var el := Defs.element(m["element"])
	var dg: Dictionary = Defs.DUNGEONS[int(m["dungeon"])]
	detail.add_child(UIKit.label(tr("MS_STORY") if m["story"] else tr("MS_CONTRACT"), 16, UIKit.RED if m["story"] else UIKit.GREY))
	detail.add_child(UIKit.title(_title(m), el["accent"] if not m["story"] else dg["accent"], 28))
	if not m["story"]:
		var where := tr(dg["name"]) if m["element"] == "none" else tr(el["name"]) + " · " + tr(dg["name"])
		detail.add_child(UIKit.label(where, 16, UIKit.BONE))
	var desc := tr(dg["desc"]) if m["story"] else tr(el["desc"])
	detail.add_child(UIKit.label(desc, 17, UIKit.GREY))
	if m["story"] and Game.data["bosses"].has(int(m["dungeon"])):
		detail.add_child(UIKit.label(tr("MS_BEATEN_D"), 16, UIKit.GREEN))
	if m.get("rare", false):
		detail.add_child(UIKit.label("★ " + tr("MS_GOLD_D"), 17, UIKit.GOLD))
	var mod := String(m.get("mod", ""))
	if mod != "":
		var mh := UIKit.hbox(8)
		mh.alignment = BoxContainer.ALIGNMENT_CENTER
		mh.add_child(Chrome.icon(Defs.MISSION_MOD_ICON[mod], 30))
		var ml := UIKit.label(tr("MOD_" + mod.to_upper()) + ": " + tr("MOD_" + mod.to_upper() + "_D"), 16, UIKit.ORANGE)
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mh.add_child(ml)
		detail.add_child(mh)
	# Werte als Zeilen
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	detail.add_child(grid)
	var power := Game.party_power()
	var rec := float(m["power"])
	var pc := UIKit.GREEN if power >= rec else (UIKit.ORANGE if power >= rec * 0.7 else UIKit.RED)
	var rows := [
		[tr("MS_DIFF"), tr(Defs.tier(int(m["tier"]))["name"]), UIKit.RED if int(m["tier"]) > 0 else UIKit.BONE],
		[tr("MS_DEPTH"), tr("MS_FLOORS") % [int(m["floors"]), int(m.get("rooms", FloorMap.rooms_for(1)))], UIKit.BONE],
		[tr("MS_REQ"), tr("MS_REQ_HEROES") % int(m["min_heroes"]), UIKit.GREEN if Game.data["party"].size() >= int(m["min_heroes"]) else UIKit.RED],
		[tr("MS_POWER"), "%s / %s" % [Fmt.num(power), Fmt.num(rec)], pc],
		[tr("MS_REWARD"), tr("MS_REWARD_V") % [Fmt.num(float(m["gold"])), Fmt.num(float(m["souls"]))], UIKit.GOLD],
	]
	for r in rows:
		grid.add_child(UIKit.label(r[0], 17, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
		var vl := UIKit.label(r[1], 18, r[2], HORIZONTAL_ALIGNMENT_LEFT)
		vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(vl)
	detail.add_child(_mat_info(m))
	if float(Defs.element(m["element"])["gold"]) > 1.0 or int(m["tier"]) > 0:
		detail.add_child(UIKit.label(tr("MS_LOOT_BONUS") % [int(round((float(Defs.tier(int(m["tier"]))["reward"]) * float(el["gold"]) - 1.0) * 100.0))], 16, UIKit.GOLD))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(sp)
	var prob := Game.mission_problem(m)
	if Game.run:
		detail.add_child(UIKit.label(tr("MS_RUNNING"), 17, UIKit.ORANGE))
		action.add_child(UIKit.accent_button(tr("BTN_RESUME"), func(): main.resume_run(), UIKit.GOLD, 20, 64))
		return
	if prob != "":
		detail.add_child(UIKit.label(tr(prob) if prob != "MS_NEED_HEROES" else tr(prob) % int(m["min_heroes"]), 17, UIKit.RED))
		action.add_child(UIKit.button(tr("BTN_TO_TAVERN"), func(): go("tavern"), 18, 56))
		return
	var acc := UIKit.accent_button(tr("MS_ACCEPT"), func():
		Game.start_mission(m)
		go("floor"), UIKit.RED, 24, 72)
	action.add_child(acc)

## Welche Materialien es in diesem Auftrag gibt (mit Hinweis, wo genau).
func _mat_info(m: Dictionary) -> Control:
	var v := UIKit.vbox(2)
	v.add_child(UIKit.label(tr("MS_MATS"), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	var list := []
	var d := int(m["dungeon"])
	list.append([Defs.dungeon_mat(d), ""])
	if int(m["floors"]) >= Defs.DEEP_DEPTH:
		list.append([Defs.deep_mat(d), tr("MTAG_DEEP") % Defs.DEEP_DEPTH])
	if Defs.ELEMENT_MAT.has(String(m["element"])) and not list.any(func(e): return e[0] == Defs.ELEMENT_MAT[m["element"]]):
		list.append([Defs.ELEMENT_MAT[m["element"]], ""])
	if int(m["tier"]) >= Defs.OBSIDIAN_TIER:
		list.append(["obsidian", tr("MTAG_TIER")])
	list.append(["gem", tr("MTAG_BOSS")])
	list.append(["void", tr("MTAG_ABYSS")])
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 4)
	v.add_child(flow)
	for e in list:
		var md: Dictionary = Defs.MATS[e[0]]
		var c := UIKit.hbox(3)
		c.add_child(Chrome.icon(md["icon"], 26))
		var ml := UIKit.label(tr(md["name"]) + ("" if e[1] == "" else " (" + e[1] + ")"), 14, md["col"])
		ml.autowrap_mode = TextServer.AUTOWRAP_OFF
		c.add_child(ml)
		flow.add_child(c)
	return v
