extends Screen
## Glücksspiel am Tisch. Zwei Orte:
##  - Goblin-Höhle (Raum im Dungeon, params.room): Würfel und Truhen beliebig oft.
##  - Gruft-Ausgang (params.exit): Mortis, der Gruftwächter, bietet vor dem Verlassen
##    ein letztes Spiel an. Von hier geht es mit dem Beutel hinaus (Run endet, alles
##    gesichert) oder zurück in die Gruft (params.back).
## Einsatz kommt aus dem Beutel (Spielwährung, kein Echtgeld).

var stake_slider: HSlider
var stake_lbl: Label
var table: DiceTable
var area: VBoxContainer          # Truhen-Spiel (ersetzt kurz den Tisch)
var menu: VBoxContainer
var result_lbl: Label
var busy := false
var room := false
var exit := false
var town := false        # Würfeltisch in der Taverne: Einsatz aus dem Tresor
var vault_lbl: Label

func _init() -> void:
	scrollable = false

func build() -> void:
	town = params.get("town", false)
	room = params.get("room", false) or town
	exit = not room
	if town:
		vault_lbl = UIKit.label("", 24, UIKit.GOLD)
		root.add_child(vault_lbl)
	else:
		root.add_child(RunHeader.new())
	var h := UIKit.split(16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)
	# Links: der Tisch (oder die Truhen)
	var stage := PanelContainer.new()
	stage.add_theme_stylebox_override("panel", UIKit.box(Color("0d0e17"), UIKit.GREEN if room else UIKit.GOLD, 3, 0, 10))
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(stage)
	table = DiceTable.new()
	table.setup(exit, tr("YOU"), _opp())
	stage.add_child(table)
	area = UIKit.vbox(14)
	area.alignment = BoxContainer.ALIGNMENT_CENTER
	area.visible = false
	stage.add_child(area)
	# Rechts: Bedienung
	var side := UIKit.panel(UIKit.GREEN if room else UIKit.GOLD)
	side.custom_minimum_size = Vector2(0 if UIKit.portrait() else 420, 0)
	h.add_child(side)
	var v := UIKit.vbox(10)
	side.add_child(v)
	var tt := tr("TAVERN_DICE_T") if town else (tr("GAMBLE_ROOM_T") if room else tr("EXIT_T"))
	var ts := tr("TAVERN_DICE_SUB") if town else (tr("GAMBLE_ROOM_SUB") if room else tr("EXIT_SUB"))
	v.add_child(UIKit.title(tt, UIKit.GREEN if room else UIKit.GOLD, 32))
	var sl := UIKit.label(ts, 17, UIKit.GREY)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sl)
	stake_lbl = UIKit.label("", 19, UIKit.GOLD)
	v.add_child(stake_lbl)
	stake_slider = HSlider.new()
	stake_slider.min_value = 5 if town else 10
	stake_slider.max_value = 25 if town else 100
	stake_slider.step = 5 if town else 10
	stake_slider.value = float(params.get("stake", 10 if town else 50))
	stake_slider.custom_minimum_size = Vector2(0, 44)
	stake_slider.value_changed.connect(func(_v): _update())
	v.add_child(stake_slider)
	result_lbl = UIKit.label("", 22, UIKit.BONE)
	result_lbl.custom_minimum_size = Vector2(0, 34)
	v.add_child(result_lbl)
	menu = UIKit.vbox(8)
	menu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(menu)
	_menu()
	_update()

func bank() -> float:
	return float(Game.data["vault"]) if town else Game.run.bag

func add_bank(d: float) -> void:
	if town:
		Game.data["vault"] = maxf(0.0, float(Game.data["vault"]) + d)
	else:
		Game.run.bag += d

func rng() -> RandomNumberGenerator:
	return Game.rng if town else Game.run.rng

func stake() -> float:
	return floor(bank() * stake_slider.value / 100.0)

func _opp() -> String:
	return tr("TUT_WARDEN").split(",")[0] if exit else "Goblin"

func _update() -> void:
	stake_lbl.text = (tr("STAKE_LINE_TOWN") if town else tr("STAKE_LINE")) % [Fmt.num(stake()), int(stake_slider.value)]
	if vault_lbl:
		vault_lbl.text = tr("VAULT_LINE") % [Fmt.num(bank())]

func _menu() -> void:
	for c in menu.get_children():
		c.queue_free()
	var chance := Gamble.dice_win_chance(Game.dice_min_face())
	var dice := UIKit.accent_button(tr("GM_ROLL") + "\n" + tr("GM_ROLL_D") % [_opp(), Fmt.pct(chance)], _play_dice, UIKit.GREEN, 20, 84)
	dice.disabled = stake() <= 0.0 or busy
	menu.add_child(dice)
	var chest_free := room or not Game.run.chest_used
	var chest := UIKit.accent_button(tr("GM_CHEST") + "\n" + (tr("GM_CHEST_D") if chest_free else tr("GM_CHEST_USED")), _play_chests, UIKit.GOLD, 18, 76)
	chest.disabled = stake() <= 0.0 or not chest_free or busy
	menu.add_child(chest)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_child(sp)
	if exit:
		menu.add_child(UIKit.accent_button(tr("BTN_EXIT_LEAVE") % [Fmt.num(Game.run.bag)], _leave, UIKit.GOLD, 19, 64))
		var back := UIKit.button(tr("BTN_BACK_IN"), func(): go(String(params.get("back", "decision"))), 17, 54)
		back.disabled = not Game.party_alive()
		menu.add_child(back)
	elif town:
		menu.add_child(UIKit.button(tr("BACK"), func(): go("tavern", {"tab": "dice"}), 18, 60))
	else:
		menu.add_child(UIKit.button(tr("BTN_LEAVE_DEN"), func(): go("floor"), 18, 60))

func _leave() -> void:
	var s := Game.end_run(false)
	go("run_end", s)

func _result(text: String, col: Color) -> void:
	result_lbl.text = text
	result_lbl.add_theme_color_override("font_color", col)
	result_lbl.pivot_offset = result_lbl.size / 2.0
	result_lbl.scale = Vector2(0.6, 0.6)
	result_lbl.create_tween().tween_property(result_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)

# --- Würfeln mit Becher -----------------------------------------------------------
func _play_dice() -> void:
	if busy or stake() <= 0.0:
		return
	busy = true
	_show_table()
	_menu()
	var bet := stake()
	var r := rng()
	var mf := Game.dice_min_face()
	var p := [Gamble.roll_die(r, mf), Gamble.roll_die(r, mf)]
	var o := [r.randi_range(1, 6), r.randi_range(1, 6)]
	result_lbl.text = ""
	table.reset_cups()
	await table.roll("p", p)
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.25).timeout
	await table.roll("o", o)
	if not is_inside_tree():
		return
	var win: bool = int(p[0]) + int(p[1]) > int(o[0]) + int(o[1])
	if win:
		Game.track("dice")
		add_bank(bet)
		_result(tr("WIN_X") % [Fmt.num(bet)], UIKit.GOLD)
	else:
		add_bank(-bet)
		_result(tr("LOSE_X") % [Fmt.num(bet)], UIKit.RED)
	table.coin_burst(win)
	_after_round()

# --- Mimik-Truhen ----------------------------------------------------------------
func _show_table() -> void:
	table.visible = true
	area.visible = false

func _play_chests() -> void:
	if busy or stake() <= 0.0:
		return
	if not room:
		Game.run.chest_used = true
		Game.save_run()
	var layout := Gamble.chest_layout(rng())
	var bet := stake()
	for c in area.get_children():
		c.queue_free()
	table.visible = false
	area.visible = true
	area.add_child(UIKit.label(tr("PICK_CHEST"), 26))
	var row := UIKit.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	area.add_child(row)
	var buttons: Array = []
	for i in 3:
		var idx := i
		var b := Button.new()
		b.custom_minimum_size = Vector2(190, 220)
		b.icon = Figure.texture_for("chest", UIKit.GOLD)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_font_size_override("font_size", 26)
		b.text = "?"
		UIKit.paint_button(b, Color("3d372f"))
		UIKit.juice(b)
		b.pressed.connect(func(): _open_chest(idx, layout, bet, buttons))
		buttons.append(b)
		row.add_child(b)
		# Truhen wackeln leicht
		var tw := b.create_tween().set_loops()
		b.pivot_offset = Vector2(95, 200)
		tw.tween_property(b, "rotation", 0.04, 0.4 + i * 0.07)
		tw.tween_property(b, "rotation", -0.04, 0.4 + i * 0.07)
	_menu()

func _open_chest(idx: int, layout: Array, bet: float, buttons: Array) -> void:
	if busy:
		return
	busy = true
	var mult: float = layout[idx]
	# Alle Truhen aufdecken (Beinahe-Gewinn sichtbar machen) – die gewählte zuerst
	var order := [idx]
	for i in 3:
		if i != idx:
			order.append(i)
	for i in order:
		var m: float = layout[i]
		var b: Button = buttons[i]
		b.disabled = true
		b.rotation = 0.0
		b.text = (tr("MIMIC") if m == 0.0 else "×" + Fmt._dec(m, 1)) + ("\n" + tr("YOUR_PICK") if i == idx else "")
		b.icon = Figure.texture_for("ghoul" if m == 0.0 else "coins", UIKit.RED)
		var col := UIKit.RED if m == 0.0 else (UIKit.GOLD if m >= 3.0 else UIKit.BONE)
		var picked: bool = i == idx
		b.add_theme_stylebox_override("disabled", UIKit.box(Color(col.r * 0.3, col.g * 0.3, col.b * 0.3) if picked else UIKit.PANEL, col, 6 if picked else 2, 0, 14))
		b.add_theme_color_override("font_disabled_color", col)
		b.add_theme_font_size_override("font_size", 30 if picked else 22)
		b.pivot_offset = b.size / 2.0
		b.scale = Vector2(1.15, 1.15)
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.25)
		if is_inside_tree():
			await get_tree().create_timer(0.35 if picked else 0.15).timeout
	var delta := bet * (mult - 1.0)
	add_bank(delta)
	if mult == 0.0:
		_result(tr("MIMIC_BITE") % [Fmt.num(bet)], UIKit.RED)
	else:
		_result(tr("WIN_X") % [Fmt.num(delta)], UIKit.GOLD)
	_after_round()

func _after_round() -> void:
	busy = false
	if town:
		Game.save_game()
		_update()
		_menu()
		return
	Game.save_run()
	# Header aktualisieren
	var hdr := root.get_child(0)
	var nh := RunHeader.new()
	root.add_child(nh)
	root.move_child(nh, 0)
	hdr.queue_free()
	_update()
	_menu()
