extends Screen
## Pakt mit Vorrax: großer Neustart gegen Siegel, Siegel gegen dauerhafte Segen.

const BLOOD := Color("c0304a")

var _armed := false

func _init() -> void:
	nav_tab = "hub"
	nav_title = TranslationServer.translate("PACT_T")
	accent = BLOOD

func build() -> void:
	var d: Dictionary = Game.data
	if params.has("done"):
		root.add_child(_banner(tr("PACT_DONE") % [int(params["done"])]))
	# Kopf: Vorrax spricht
	var head := UIKit.panel(BLOOD, Color(0.08, 0.02, 0.05, 0.92), 16)
	root.add_child(head)
	var hh := UIKit.hbox(16)
	head.add_child(hh)
	var fig := Figure.new("vorrax", BLOOD, 128.0 if not UIKit.portrait() else 112.0)
	fig.flip = true
	fig.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hh.add_child(fig)
	var hv := UIKit.vbox(6)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(hv)
	hv.add_child(UIKit.label("VORRAX", 26, BLOOD, HORIZONTAL_ALIGNMENT_LEFT))
	var line := tr("PACT_SAY_LOCKED") if not Game.pact_unlocked() else tr("PACT_SAY")
	var say := UIKit.label(line, 17, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(say)
	var pills := UIKit.hbox(10)
	hv.add_child(pills)
	pills.add_child(Chrome.pill("seal", str(int(d["seals"])), UIKit.GOLD))
	pills.add_child(UIKit.label(tr("PACT_COUNT") % [int(d["pacts"])], 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))

	# Pakt schließen
	var row := UIKit.split(14)
	root.add_child(row)
	row.add_child(_pact_box())
	row.add_child(_keep_box())

	# Segen
	root.add_child(UIKit.label(tr("PACT_BOONS"), 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var grid := GridContainer.new()
	grid.columns = 1 if UIKit.portrait() else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)
	for id in Defs.PACT.keys():
		grid.add_child(_boon_card(id))
	root.add_child(UIKit.button(tr("BACK_TOWN"), func(): go("hub"), 18, 52))

func _banner(text: String) -> Control:
	var p := UIKit.panel(UIKit.GOLD, Color(0.25, 0.08, 0.05, 0.95), 14)
	var l := UIKit.label(text, 20, UIKit.GOLD)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p

func _pact_box() -> Control:
	var p := UIKit.panel(BLOOD, Color(0.1, 0.03, 0.06, 0.9), 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(8)
	p.add_child(v)
	v.add_child(UIKit.label(tr("PACT_MAKE_T"), 21, BLOOD, HORIZONTAL_ALIGNMENT_LEFT))
	var gain := Game.pact_preview()
	var big := UIKit.hbox(8)
	big.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(big)
	big.add_child(Chrome.icon("seal", 48))
	big.add_child(UIKit.label("+" + str(gain), 34, UIKit.GOLD))
	var info := UIKit.label(tr("PACT_GAIN_INFO") % [Fmt.num(float(Game.data["pact_paid"])), maxi(0, int(Game.data["unlocked"]) - 1)], 15, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var lose := UIKit.label(tr("PACT_LOSE"), 15, Color("e88a8a"), HORIZONTAL_ALIGNMENT_LEFT)
	lose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(lose)
	var txt := tr("BTN_PACT")
	if not Game.pact_unlocked():
		txt = tr("PACT_LOCKED")
	elif Game.run:
		txt = tr("PACT_IN_RUN")
	var b := UIKit.accent_button(txt, _make, BLOOD, 20, 60)
	b.disabled = not Game.can_pact()
	v.add_child(b)
	return p

func _keep_box() -> Control:
	var p := UIKit.panel(UIKit.GREEN, Color(0.03, 0.08, 0.05, 0.9), 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIKit.vbox(6)
	p.add_child(v)
	v.add_child(UIKit.label(tr("PACT_KEEP_T"), 21, UIKit.GREEN, HORIZONTAL_ALIGNMENT_LEFT))
	var k := UIKit.label(tr("PACT_KEEP"), 15, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(k)
	var tip := UIKit.label(tr("PACT_TIP"), 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(UIKit.spacer(4))
	v.add_child(tip)
	if Game.pact_start_gold() > 0.0:
		v.add_child(UIKit.label(tr("PACT_START_NOW") % [Fmt.num(Game.pact_start_gold())], 15, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	return p

func _make() -> void:
	if not _armed:
		_armed = true
		main.message(tr("PACT_CONFIRM_T"), tr("PACT_CONFIRM") % [Game.pact_preview()])
		return
	var gain := Game.make_pact()
	go("pact", {"done": gain})

## Text "jetzt → nächste Stufe" für einen Segen.
func _effect(id: String, lvl: int) -> String:
	match id:
		"greed":
			return "+%d %%" % [10 + 2 * lvl]
		"start":
			return Fmt.num(0.0 if lvl <= 0 else 1000.0 * pow(4.0, lvl - 1))
		"guide":
			return "%d %%" % [maxi(2, 12 - 2 * lvl)]
		"flee":
			return "-%d %%" % [int(round(maxf(0.1, 0.5 - 0.08 * lvl) * 100.0))]
	return "+%d %%" % [int(round(float(Defs.PACT[id]["per"]) * lvl * 100.0))]

func _boon_card(id: String) -> Control:
	var pd: Dictionary = Defs.PACT[id]
	var lvl := Game.pact_level(id)
	var mx := int(pd["max"])
	var p := UIKit.panel(BLOOD if lvl > 0 else UIKit.GREY)
	p.custom_minimum_size = Vector2(minf(550, UIKit.view_size().x - 56.0), 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := UIKit.hbox(12)
	p.add_child(hb)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color(0.2, 0.02, 0.06, 0.6), Color(BLOOD, 0.5), 2, 0, 6))
	frame.add_child(Chrome.icon(pd["icon"], 56, BLOOD))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(frame)
	var v := UIKit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(v)
	var head := UIKit.hbox(8)
	v.add_child(head)
	var n := UIKit.label(tr(pd["name"]), 19, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(n)
	head.add_child(UIKit.label("%d/%d" % [lvl, mx], 17, UIKit.GOLD))
	var desc := UIKit.label(tr(pd["desc"]), 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	var eff := _effect(id, lvl) + ("" if lvl >= mx else "  →  " + _effect(id, lvl + 1))
	v.add_child(UIKit.label(eff, 16, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var cost := Game.pact_cost(id)
	var b := UIKit.accent_button(tr("MAXED") if lvl >= mx else tr("BTN_SEALS") % [cost], func():
		if Game.buy_pact(id):
			go("pact"), UIKit.GOLD, 16, 46)
	b.disabled = lvl >= mx or int(Game.data["seals"]) < cost
	v.add_child(b)
	return p
