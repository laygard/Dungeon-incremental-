extends Screen
## Tempel: endloser Talentbaum. Knoten antippen → rechts Details & Kaufen mit Seelen.
## Ein Talent wird erst erlernbar, wenn sein Eltern-Knoten mindestens Stufe 1 hat.
## Für alle 5 gekauften Talentstufen erwacht eine neue Ebene (prozedural, endlos);
## jede 5. Ebene ist ein Schlüsselknoten. Die nächste, noch schlafende Ebene wird
## abgedunkelt als Vorschau gezeigt.

const NODE := 76.0
const GAP := Vector2(132, 112)
const TOP := 34.0

var sel := "atk"
var tree: Control
var scroll: ScrollContainer
var detail: VBoxContainer
var rows := 5
var _down_scroll := 0

func _init() -> void:
	building_id = "temple"
	nav_tab = "talents"
	nav_title = TranslationServer.translate("BLD_TEMPLE")
	scrollable = false

func build() -> void:
	sel = String(params.get("sel", "atk"))
	rows = Game.talent_rows()
	var h := UIKit.split(18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)
	var tp := UIKit.panel(UIKit.BLUE)
	tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(tp)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tp.add_child(scroll)
	tree = Control.new()
	# Wischgesten müssen bis zum ScrollContainer durchkommen (Control blockt sonst).
	tree.mouse_filter = Control.MOUSE_FILTER_PASS
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var th := TOP + (rows + 1) * GAP.y + 30
	tree.custom_minimum_size = Vector2(0, th)
	if UIKit.portrait():
		# Hochformat: Baum nur so hoch wie nötig, Rest für die Details
		tp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		scroll.custom_minimum_size = Vector2(0, minf(th, UIKit.view_size().y - 700.0))
	tree.draw.connect(_draw_links)
	scroll.add_child(tree)
	for r in rows + 1:
		for id in Defs.tree_row(r):
			tree.add_child(_node(id, r >= rows))
	# Scrollposition nach dem Neuaufbau wiederherstellen
	var sv := int(params.get("scroll", 0))
	if sv > 0:
		_restore.call_deferred(sv)
	var dp := UIKit.panel(UIKit.GOLD)
	dp.custom_minimum_size = Vector2(0 if UIKit.portrait() else 400, 0)
	if UIKit.portrait():
		dp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(dp)
	detail = UIKit.vbox(10)
	detail.alignment = BoxContainer.ALIGNMENT_CENTER
	dp.add_child(detail)
	_show_detail()

func _restore(v: int) -> void:
	await get_tree().process_frame
	scroll.scroll_vertical = v

## Spaltenabstand: schrumpft, wenn der Baum sonst nicht in die Breite passt.
func _gx() -> float:
	return clampf((tree.size.x - 44.0 - NODE) / float(Defs.TREE_COLS - 1), 92.0, GAP.x)

func _origin() -> Vector2:
	var w := _gx() * (Defs.TREE_COLS - 1) + NODE
	return Vector2(maxf(40.0 if UIKit.portrait() else 60.0, (tree.size.x - w) / 2.0 + 20.0), TOP)

func _node_pos(id: String) -> Vector2:
	var p: Vector2i = Defs.talent_def(id)["pos"]
	return Vector2(p.x * _gx(), p.y * GAP.y)

func _node(id: String, sleeping: bool) -> Control:
	var t: Dictionary = Defs.talent_def(id)
	var lvl := Game.talent(id)
	var avail := Game.talent_available(id)
	var key: bool = t.get("keystone", false)
	var b := Button.new()
	b.custom_minimum_size = Vector2(NODE, NODE)
	b.size = Vector2(NODE, NODE)
	b.icon = Figure.texture_for(t["icon"], UIKit.BLUE)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var col := UIKit.GREEN if lvl > 0 else (UIKit.BONE if avail else UIKit.DIM)
	if key and lvl == 0:
		col = UIKit.ORANGE if avail else UIKit.DIM
	if id == sel:
		col = UIKit.GOLD
	var face := Color(0.16, 0.08, 0.14, 0.97) if key else Color(0.05, 0.06, 0.1, 0.95)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := UIKit.box(face, col, 3, 6, 38 if key else 10)
		sb.set_border_width_all(4 if (id == sel or key) else 3)
		b.add_theme_stylebox_override(st, sb)
	if sleeping:
		b.modulate = Color(0.35, 0.35, 0.42, 0.7)
	elif not avail:
		b.modulate = Color(0.55, 0.55, 0.6)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.button_down.connect(func(): _down_scroll = scroll.scroll_vertical)
	b.pressed.connect(func():
		# Wurde gewischt statt getippt? Dann nichts auswählen.
		if absi(scroll.scroll_vertical - _down_scroll) > 6:
			return
		sel = id
		go("talents", {"sel": id, "scroll": scroll.scroll_vertical}))
	UIKit.juice(b)
	# Stufen-Pille unter dem Knoten
	var pill := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.03, 0.03, 0.06, 0.95)
	ps.border_color = col
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(8)
	ps.content_margin_left = 6
	ps.content_margin_right = 6
	pill.add_theme_stylebox_override("panel", ps)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(UIKit.label("?" if sleeping else "%d/%d" % [lvl, int(t["max"])], 13, col))
	b.add_child(pill)
	pill.position = Vector2(NODE / 2.0 - 26, NODE - 10)
	pill.custom_minimum_size = Vector2(52, 0)
	tree.resized.connect(func(): b.position = _origin() + _node_pos(id))
	return b

func _draw_links() -> void:
	var o := _origin()
	var font := UIKit.font_black()
	for r in rows + 1:
		var sleeping := r >= rows
		# Ebenen-Beschriftung links
		var y := o.y + r * GAP.y + NODE / 2.0 + 6
		var cap := str(r + 1) if o.x < 60.0 else tr("TREE_ROW") % (r + 1)
		tree.draw_string(font, Vector2(8, y), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.18 if sleeping else 0.35))
		if Defs.is_keystone_row(r):
			tree.draw_line(Vector2(8, y + 22), Vector2(tree.size.x - 8, y + 22), Color(UIKit.ORANGE, 0.12), 2.0)
		for id in Defs.tree_row(r):
			var par: String = Defs.talent_def(id)["parent"]
			if par == "":
				continue
			var a := o + _node_pos(par) + Vector2(NODE, NODE) / 2.0
			var b := o + _node_pos(id) + Vector2(NODE, NODE) / 2.0
			var on := Game.talent(par) >= 1 and not sleeping
			var col := Color("8b7355") if on else Color(1, 1, 1, 0.08 if sleeping else 0.12)
			tree.draw_line(a, b, Color(0, 0, 0, 0.6), 10.0)
			tree.draw_line(a, b, col, 6.0 if on else 3.0)
			if Game.talent(id) >= 1:
				tree.draw_line(a, b, UIKit.GREEN, 2.0)
	# Hinweis auf die nächste Ebene
	var left := Defs.TREE_STEP - Game.talent_total() % Defs.TREE_STEP
	var msg := tr("TREE_NEXT") % left
	var tw := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var ty := o.y + (rows + 1) * GAP.y + 4
	tree.draw_string(font, Vector2((tree.size.x - tw) / 2.0, ty), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UIKit.ORANGE)

func _desc(t: Dictionary) -> String:
	if t.get("gen", false):
		return tr(t["desc"]) % _pct(float(t["per"]))
	return tr(t["desc"])

func _pct(v: float) -> String:
	var p := v * 100.0
	return str(int(round(p))) if absf(p - round(p)) < 0.05 else "%.1f" % p

func _show_detail() -> void:
	var t: Dictionary = Defs.talent_def(sel)
	if t.is_empty():
		sel = "atk"
		t = Defs.talent_def(sel)
	var lvl := Game.talent(sel)
	var sleeping := int(t["pos"].y) >= rows
	detail.add_child(Chrome.pill("skull", Fmt.num(float(Game.data["souls"])) + " " + tr("SOULS"), UIKit.BLUE))
	var ic := Chrome.icon(t["icon"], 88, UIKit.BLUE)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail.add_child(ic)
	detail.add_child(UIKit.title(tr(t["name"]), UIKit.ORANGE if t.get("keystone", false) else UIKit.BONE, 28))
	detail.add_child(UIKit.label(_desc(t), 18, UIKit.GREY))
	detail.add_child(UIKit.label(tr("LVL_OF") % [lvl, int(t["max"])], 20, UIKit.GOLD))
	detail.add_child(UIKit.bar(lvl, int(t["max"]), UIKit.GOLD, 10))
	if t.get("gen", false) and lvl > 0:
		detail.add_child(UIKit.label(tr("TREE_TOTAL") % _pct(float(t["per"]) * lvl), 17, UIKit.GREEN))
	if sleeping:
		detail.add_child(UIKit.label(tr("TALENT_HIDDEN"), 18, UIKit.DIM))
	elif lvl >= int(t["max"]):
		detail.add_child(UIKit.label(tr("MAXED"), 22, UIKit.GOLD))
	elif not Game.talent_available(sel):
		detail.add_child(UIKit.label(tr("TALENT_LOCKED") % [tr(Defs.talent_def(t["parent"])["name"])], 18, UIKit.RED))
	else:
		var cost := Defs.talent_cost(sel, lvl)
		var b := UIKit.accent_button(tr("BUY_FOR") % [Fmt.num(cost), tr("SOULS")], func():
			Game.buy_talent(sel)
			go("talents", {"sel": sel, "scroll": scroll.scroll_vertical}), UIKit.BLUE, 20, 60)
		b.disabled = float(Game.data["souls"]) < cost
		detail.add_child(b)
	detail.add_child(UIKit.label(tr("TREE_INFO"), 15, UIKit.DIM))
