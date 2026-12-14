extends Screen
## Tempel: Talente als Skill-Baum. Knoten antippen → rechts Details & Kaufen mit Seelen.
## Ein Talent wird erst erlernbar, wenn sein Eltern-Knoten mindestens Stufe 1 hat.

const NODE := 76.0
const GAP := Vector2(132, 104)

var sel := "atk"
var tree: Control
var detail: VBoxContainer

func _init() -> void:
	nav_tab = "talents"
	nav_title = TranslationServer.translate("BLD_TEMPLE")
	scrollable = false

func build() -> void:
	sel = String(params.get("sel", "atk"))
	var h := UIKit.hbox(18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)
	var tp := UIKit.panel(UIKit.BLUE)
	tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tp)
	tree = Control.new()
	tree.draw.connect(_draw_links)
	tp.add_child(tree)
	for id in Defs.TALENTS.keys():
		tree.add_child(_node(id))
	var dp := UIKit.panel(UIKit.GOLD)
	dp.custom_minimum_size = Vector2(400, 0)
	h.add_child(dp)
	detail = UIKit.vbox(10)
	dp.add_child(detail)
	_show_detail()

func _origin() -> Vector2:
	var w := GAP.x * 4 + NODE
	return Vector2(maxf(0.0, (tree.size.x - w) / 2.0), 6)

func _node_pos(id: String) -> Vector2:
	var p: Vector2i = Defs.TALENTS[id]["pos"]
	return Vector2(p.x * GAP.x, p.y * GAP.y)

func _node(id: String) -> Control:
	var t: Dictionary = Defs.TALENTS[id]
	var lvl := Game.talent(id)
	var avail := Game.talent_available(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(NODE, NODE)
	b.size = Vector2(NODE, NODE)
	b.icon = Figure.texture_for(t["icon"], UIKit.BLUE)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var col := UIKit.GREEN if lvl > 0 else (UIKit.BONE if avail else UIKit.DIM)
	if id == sel:
		col = UIKit.GOLD
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := UIKit.box(Color(0.05, 0.06, 0.1, 0.95), col, 3, 6, 10)
		sb.set_border_width_all(3 if id != sel else 4)
		b.add_theme_stylebox_override(st, sb)
	if not avail:
		b.modulate = Color(0.55, 0.55, 0.6)
	b.pressed.connect(func():
		sel = id
		go("talents", {"sel": id}))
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
	pill.add_child(UIKit.label("%d/%d" % [lvl, int(t["max"])], 13, col))
	b.add_child(pill)
	pill.position = Vector2(NODE / 2.0 - 26, NODE - 10)
	pill.custom_minimum_size = Vector2(52, 0)
	b.set_meta("tid", id)
	tree.resized.connect(func(): b.position = _origin() + _node_pos(id))
	return b

func _draw_links() -> void:
	var o := _origin()
	for id in Defs.TALENTS.keys():
		var par: String = Defs.TALENTS[id]["parent"]
		if par == "":
			continue
		var a := o + _node_pos(par) + Vector2(NODE, NODE) / 2.0
		var b := o + _node_pos(id) + Vector2(NODE, NODE) / 2.0
		var on := Game.talent(par) >= 1
		var col := Color("8b7355") if on else Color(1, 1, 1, 0.12)
		tree.draw_line(a, b, Color(0, 0, 0, 0.6), 10.0)
		tree.draw_line(a, b, col, 6.0 if on else 3.0)
		if Game.talent(id) >= 1:
			tree.draw_line(a, b, UIKit.GREEN, 2.0)

func _show_detail() -> void:
	var t: Dictionary = Defs.TALENTS[sel]
	var lvl := Game.talent(sel)
	detail.add_child(Chrome.pill("skull", Fmt.num(float(Game.data["souls"])) + " " + tr("SOULS"), UIKit.BLUE))
	var ic := Chrome.icon(t["icon"], 96, UIKit.BLUE)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail.add_child(ic)
	detail.add_child(UIKit.title(tr(t["name"]), UIKit.BONE, 30))
	detail.add_child(UIKit.label(tr(t["desc"]), 18, UIKit.GREY))
	detail.add_child(UIKit.label(tr("LVL_OF") % [lvl, int(t["max"])], 20, UIKit.GOLD))
	detail.add_child(UIKit.bar(lvl, int(t["max"]), UIKit.GOLD, 10))
	if lvl >= int(t["max"]):
		detail.add_child(UIKit.label(tr("MAXED"), 22, UIKit.GOLD))
	elif not Game.talent_available(sel):
		detail.add_child(UIKit.label(tr("TALENT_LOCKED") % [tr(Defs.TALENTS[t["parent"]]["name"])], 18, UIKit.RED))
	else:
		var cost := Defs.talent_cost(sel, lvl)
		var b := UIKit.accent_button(tr("BUY_FOR") % [Fmt.num(cost), tr("SOULS")], func():
			Game.buy_talent(sel)
			go("talents", {"sel": sel}), UIKit.BLUE, 20, 64)
		b.disabled = float(Game.data["souls"]) < cost
		detail.add_child(b)
