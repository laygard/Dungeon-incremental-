extends Screen
## Goblin-Würfel und Mimik-Truhen. Einsatz kommt aus dem Beutel (Spielwährung, kein Echtgeld).

var stake_slider: HSlider
var stake_lbl: Label
var area: VBoxContainer
var result_lbl: Label
var busy := false
var room := false

func build() -> void:
	room = params.get("room", false)
	root.add_child(RunHeader.new())
	root.add_child(UIKit.title(tr("GAMBLE_ROOM_T") if room else tr("GAMBLE_T"), UIKit.GREEN, 44))
	root.add_child(UIKit.label(tr("GAMBLE_ROOM_SUB") if room else tr("GAMBLE_SUB"), 22, UIKit.GREY))
	var sp := UIKit.panel(UIKit.GREEN)
	root.add_child(sp)
	var sv := UIKit.vbox(6)
	sp.add_child(sv)
	stake_lbl = UIKit.label("", 24, UIKit.GOLD)
	sv.add_child(stake_lbl)
	stake_slider = HSlider.new()
	stake_slider.min_value = 10
	stake_slider.max_value = 100
	stake_slider.step = 10
	stake_slider.value = 100
	stake_slider.custom_minimum_size = Vector2(0, 40)
	stake_slider.value_changed.connect(func(_v): _update())
	sv.add_child(stake_slider)

	result_lbl = UIKit.label("", 30, UIKit.BONE)
	result_lbl.custom_minimum_size = Vector2(0, 80)
	root.add_child(result_lbl)
	area = UIKit.vbox(12)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(area)
	_menu()
	root.add_child(UIKit.button(tr("BTN_LEAVE_TABLE"), func(): go("floor" if room else "decision"), 24, 72))
	_update()

func stake() -> float:
	return Game.run.bag * stake_slider.value / 100.0

func _update() -> void:
	stake_lbl.text = tr("STAKE_LINE") % [Fmt.num(stake()), int(stake_slider.value)]

func _clear_area() -> void:
	for c in area.get_children():
		c.queue_free()

func _menu() -> void:
	_clear_area()
	var chance := Gamble.dice_win_chance(Game.dice_min_face())
	var dice := UIKit.accent_button(tr("GM_DICE") + "\n" + tr("GM_DICE_D") % [Fmt.pct(chance)], _play_dice, UIKit.GREEN, 24, 120)
	dice.disabled = Game.run.bag <= 0.0
	area.add_child(dice)
	var chest_free := room or not Game.run.chest_used
	var chest := UIKit.accent_button(tr("GM_CHEST") + "\n" + tr("GM_CHEST_D"), _play_chests, UIKit.GOLD, 24, 120)
	chest.disabled = Game.run.bag <= 0.0 or not chest_free
	if not chest_free:
		chest.text = tr("GM_CHEST") + "\n" + tr("GM_CHEST_USED")
	area.add_child(chest)

# --- Goblin-Würfel ---------------------------------------------------------------
func _play_dice() -> void:
	if busy or Game.run.bag <= 0.0:
		return
	busy = true
	var bet := stake()
	var r := Game.run.rng
	var mf := Game.dice_min_face()
	var p1 := Gamble.roll_die(r, mf)
	var p2 := Gamble.roll_die(r, mf)
	var g1 := r.randi_range(1, 6)
	var g2 := r.randi_range(1, 6)
	_clear_area()
	var lbl := UIKit.label("", 34, UIKit.BONE)
	area.add_child(lbl)
	# kurze "Rollen"-Animation
	for i in 10:
		lbl.text = tr("DICE_YOU") % [randi_range(1, 6), randi_range(1, 6)] + "\n" + tr("DICE_GOBLIN") % [randi_range(1, 6), randi_range(1, 6)]
		await get_tree().create_timer(0.06).timeout
	lbl.text = tr("DICE_YOU") % [p1, p2] + "  = " + str(p1 + p2) + "\n" + tr("DICE_GOBLIN") % [g1, g2] + "  = " + str(g1 + g2)
	if p1 + p2 > g1 + g2:
		Game.run.bag += bet
		result_lbl.text = tr("WIN_X") % [Fmt.num(bet)]
		result_lbl.add_theme_color_override("font_color", UIKit.GOLD)
	else:
		Game.run.bag -= bet
		result_lbl.text = tr("LOSE_X") % [Fmt.num(bet)]
		result_lbl.add_theme_color_override("font_color", UIKit.RED)
	_after_round()

# --- Mimik-Truhen ----------------------------------------------------------------
func _play_chests() -> void:
	if busy or Game.run.bag <= 0.0:
		return
	if not room:
		Game.run.chest_used = true
		Game.save_run()
	var layout := Gamble.chest_layout(Game.run.rng)
	var bet := stake()
	_clear_area()
	area.add_child(UIKit.label(tr("PICK_CHEST"), 26))
	var row := UIKit.hbox(12)
	area.add_child(row)
	var buttons: Array = []
	for i in 3:
		var idx := i
		var b := UIKit.accent_button(tr("CHEST") + "\n?", func(): _open_chest(idx, layout, bet, buttons), UIKit.GOLD, 26, 160)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.append(b)
		row.add_child(b)

func _open_chest(idx: int, layout: Array, bet: float, buttons: Array) -> void:
	if busy:
		return
	busy = true
	var mult: float = layout[idx]
	# Alle Truhen aufdecken (Beinahe-Gewinn sichtbar machen)
	for i in 3:
		var m: float = layout[i]
		var b: Button = buttons[i]
		b.disabled = true
		b.text = (tr("MIMIC") if m == 0.0 else "×" + Fmt._dec(m, 1)) + ("\n" + tr("YOUR_PICK") if i == idx else "")
		var col := UIKit.RED if m == 0.0 else (UIKit.GOLD if m >= 3.0 else UIKit.BONE)
		var picked := i == idx
		b.add_theme_stylebox_override("disabled", UIKit.box(Color(col.r * 0.3, col.g * 0.3, col.b * 0.3) if picked else UIKit.PANEL, col, 6 if picked else 2, 0, 14))
		b.add_theme_color_override("font_disabled_color", col)
		b.add_theme_font_size_override("font_size", 34 if picked else 26)
	var delta := bet * (mult - 1.0)
	Game.run.bag += delta
	if mult == 0.0:
		result_lbl.text = tr("MIMIC_BITE") % [Fmt.num(bet)]
		result_lbl.add_theme_color_override("font_color", UIKit.RED)
	else:
		result_lbl.text = tr("WIN_X") % [Fmt.num(delta)]
		result_lbl.add_theme_color_override("font_color", UIKit.GOLD)
	_after_round()

func _after_round() -> void:
	Game.save_run()
	await get_tree().create_timer(0.4).timeout
	busy = false
	# Header aktualisieren
	var hdr := root.get_child(0)
	var nh := RunHeader.new()
	root.add_child(nh)
	root.move_child(nh, 0)
	hdr.queue_free()
	_update()
	var again := UIKit.button(tr("BTN_AGAIN"), _menu, 24, 70)
	again.disabled = Game.run.bag <= 0.0
	area.add_child(again)
