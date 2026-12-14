extends Screen
## An der Treppe: Level geschafft. Links die Lage, in der Mitte wer an der Treppe
## wartet, rechts der Weg nach unten.
##  - Schlepper: bringt dich gegen Gebühr hinaus oder einen Teil des Beutels hoch.
##  - Händler: verkauft Verbrauchsgüter gegen Gold aus dem Beutel.
##  - Mortis (nach dem letzten Level): Ausgang – sichern oder ein letztes Spiel.
##  - Niemand: Nur der Weg nach unten.

var share_slider: HSlider
var share_lbl: Label

func _init() -> void:
	scrollable = false

func build() -> void:
	var r := Game.run
	accent = Defs.DUNGEONS[r.dungeon]["accent"]
	root.add_child(RunHeader.new())
	var h := UIKit.split(16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)

	# Links: Ergebnis und Lage
	var left := UIKit.vbox(10)
	left.custom_minimum_size = Vector2(0 if UIKit.portrait() else 360, 0)
	h.add_child(left)
	var res := UIKit.panel(UIKit.GOLD)
	left.add_child(res)
	var rv := UIKit.vbox(4)
	res.add_child(rv)
	RewardBox.fill(rv, r.last_reward, "STAIRS_DONE", 20)
	var info := UIKit.panel(UIKit.DIM)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(info)
	var iv := UIKit.vbox(6)
	info.add_child(iv)
	var pv := Game.next_floor_preview()
	iv.add_child(UIKit.label(tr("AT_RISK") % [Fmt.num(r.bag), r.items.size()], 22, UIKit.GOLD))
	iv.add_child(UIKit.label(tr("SAFE_VAULT") % [Fmt.num(float(Game.data["vault"]))], 18, UIKit.BONE))
	var alive := 0
	for hid in r.party:
		if float(r.hp[hid]) > 0.0:
			alive += 1
	iv.add_child(UIKit.label(tr("PARTY_ALIVE") % [alive], 18, UIKit.GREEN if alive * 2 >= r.party.size() else UIKit.RED))
	if not Game.at_exit():
		iv.add_child(UIKit.label(tr("NEXT_PREVIEW") % [Fmt.num(pv["gold"]), Fmt._dec(pv["threat"], 2)], 17, UIKit.GREY))

	# Mitte: Begegnung an der Treppe
	var npc := Game.stairs_npc()
	if Game.at_exit():
		npc = "exit"
	var mid := UIKit.panel(_npc_col(npc))
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mid)
	var mv := UIKit.vbox(10)
	mid.add_child(mv)
	var head := UIKit.hbox(14)
	mv.add_child(head)
	if npc != "":
		var fig := HeroArt.make(_npc_shape(npc), _npc_col(npc), 112)
		fig.custom_minimum_size = Vector2(112, 112)
		fig.flip = true
		head.add_child(fig)
	var hv := UIKit.vbox(4)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	var key := npc.to_upper() if npc != "" else "NONE"
	hv.add_child(UIKit.title(tr("NPC_" + key + "_T"), _npc_col(npc), 28))
	var say_txt := tr("NPC_" + key + "_SAY")
	if npc == "guide":
		say_txt = say_txt % [int(Game.guide_fee() * 100)]
	var say := UIKit.label(say_txt, 18, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say.custom_minimum_size = Vector2(300, 0)
	hv.add_child(say)
	var target: Control = mid
	match npc:
		"guide":
			target = _guide(mv)
		"merchant":
			target = _merchant(mv)
		"exit":
			var ex := UIKit.accent_button(tr("BTN_TO_EXIT") + "\n" + tr("BTN_TO_EXIT_D"), func(): go("gamble", {"exit": true, "back": "decision", "stake": 50}), UIKit.GOLD, 22, 96)
			mv.add_child(ex)
			target = ex

	# Rechts: Tiefer
	var right := UIKit.vbox(10)
	right.custom_minimum_size = Vector2(290, 0)
	h.add_child(right)
	var deeper_txt := tr("BTN_DEEPER")
	if Game.at_exit():
		deeper_txt = tr("BTN_ABYSS")
	var deeper := UIKit.accent_button(deeper_txt + "\n" + tr("BTN_DEEPER_D") % [r.greed + (2 if r.depth >= r.floors() else 1)], _deeper, UIKit.RED, 24, 150)
	deeper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deeper.disabled = not Game.party_alive()
	right.add_child(deeper)
	right.add_child(UIKit.label(tr("DEEPER_HINT"), 16, UIKit.DIM))
	var steps: Array = [{"id": "decide", "target": info}, {"id": "stairs_npc", "target": mid}]
	if npc == "guide":
		steps.append({"id": "guide", "target": target})
	elif npc == "merchant":
		steps.append({"id": "merchant", "target": target})
	steps.append({"id": "deeper", "target": deeper})
	Tutorial.offer(self, steps)

func _npc_col(npc: String) -> Color:
	match npc:
		"guide":
			return UIKit.ORANGE
		"merchant":
			return UIKit.GREEN
		"exit":
			return UIKit.GOLD
	return UIKit.DIM

func _npc_shape(npc: String) -> String:
	match npc:
		"guide":
			return "rogue"
		"merchant":
			return "gambler"
	return "warden"

## Schlepper: komplett rausbringen lassen oder einen Teil hochschicken.
func _guide(mv: VBoxContainer) -> Control:
	var r := Game.run
	var keep: float = r.bag - floor(r.bag * Game.guide_fee())
	var out := UIKit.accent_button(tr("BTN_GUIDE_OUT") % [Fmt.num(keep)], func():
		var s := Game.leave_with_guide()
		go("run_end", s), UIKit.ORANGE, 21, 72)
	mv.add_child(out)
	var sp := UIKit.panel(UIKit.DIM, Color(0.05, 0.05, 0.09, 0.9), 10)
	mv.add_child(sp)
	var sv := UIKit.vbox(4)
	sp.add_child(sv)
	share_lbl = UIKit.label("", 17)
	sv.add_child(share_lbl)
	share_slider = HSlider.new()
	share_slider.min_value = 10
	share_slider.max_value = 90
	share_slider.step = 10
	share_slider.value = 50
	share_slider.custom_minimum_size = Vector2(0, 40)
	share_slider.value_changed.connect(func(_v): _update_share())
	sv.add_child(share_slider)
	var sb := UIKit.button(tr("BTN_SEND_UP"), func():
		Game.send_up(share_slider.value / 100.0)
		Game.run.last_reward = {}
		go("decision"), 18, 56)
	sb.disabled = r.bag <= 0.0 and r.items.is_empty()
	sv.add_child(sb)
	_update_share()
	return out

## Händler: drei Verbrauchsgüter gegen Gold aus dem Beutel.
func _merchant(mv: VBoxContainer) -> Control:
	var row := UIKit.hbox(10)
	mv.add_child(row)
	for id in ["potion", "bomb", "salts"]:
		var it: Dictionary = Defs.ITEMS[id]
		var price := Game.npc_price(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 120)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.icon = Figure.texture_for(it["icon"], UIKit.RED)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_constant_override("icon_max_width", 48)
		b.add_theme_font_size_override("font_size", 16)
		b.text = tr(it["name"]) + " (" + str(Game.item_count(id)) + ")\n" + Fmt.num(price) + " " + tr("GOLD")
		UIKit.paint_button(b, Color("1f5a35"))
		UIKit.juice(b)
		b.disabled = Game.run.bag < price or Game.item_count(id) >= Game.item_cap()
		var item: String = id
		b.pressed.connect(func():
			Game.npc_buy(item)
			go("decision"))
		row.add_child(b)
	mv.add_child(UIKit.label(tr("NPC_MERCHANT_NOTE"), 15, UIKit.DIM))
	return row

func _update_share() -> void:
	var p := share_slider.value / 100.0
	var part := Game.run.bag * p
	var fee: float = floor(part * Game.guide_fee())
	share_lbl.text = tr("SEND_UP_LINE") % [int(share_slider.value), Fmt.num(part - fee), Fmt.num(fee)]

func _deeper() -> void:
	Game.go_deeper()
	go("floor")
