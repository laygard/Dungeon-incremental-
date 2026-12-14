extends Screen
## Etage erkunden (Draufsicht): Raum antippen → Party läuft hin → Raum-Ereignis.
## Kämpfe laufen automatisch direkt im Raum ab; der Spieler wirkt Spezial-Zauber (Mana)
## und nutzt Gegenstände. Optional: taktisch selbst kämpfen (eigener Kampfbildschirm).

const STEP := 0.42                  # Sekunden je Kampfaktion (bei Tempo ×1)

var map_view: MapView
var hint: Label
var toast: PanelContainer
var combat: Combat = null
var spell_bar: HBoxContainer
var mana_bar: ProgressBar
var mana_lbl: Label
var spell_btns := {}
var item_row: HBoxContainer
var busy := false

func _init() -> void:
	scrollable = false

func build() -> void:
	var r := Game.run
	var dg: Dictionary = Defs.DUNGEONS[r.dungeon]
	accent = dg["accent"]
	root.add_child(RunHeader.new())

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color("0d0e17"), Color(1, 1, 1, 0.15), 2, 0, 0))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(frame)
	var vp := Control.new()
	vp.clip_contents = true
	frame.add_child(vp)
	map_view = MapView.new()
	var front: Array = dg.get("front", ["skeleton"])
	map_view.setup(r.map, accent, Defs.ENEMIES[front[0]]["shape"], Defs.ENEMIES[dg.get("boss", "ash_lord")]["shape"])
	vp.add_child(map_view)
	for hid in _party_order():
		var hd := Defs.hero_def(hid)
		map_view.add_hero(hid, Defs.CLASSES[hd["class"]]["shape"], hd["accent"])
	map_view.room_tapped.connect(_on_room_tapped)
	map_view.arrived.connect(_on_arrived)
	# Hinweis oben links über der Karte
	hint = UIKit.label(tr("MAP_HINT"), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	hint.position = Vector2(14, 8)
	hint.size = Vector2(900, 24)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	vp.add_child(hint)
	# Schalter oben rechts: Auto-Erkunden, Auto-Kampf, Tempo
	var tog := UIKit.hbox(6)
	vp.add_child(tog)
	tog.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tog.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tog.position.y = 8
	tog.position.x -= 8
	var auto_btn := UIKit.button(tr("AUTO_ON") if _auto() else tr("AUTO_OFF"), func():
		Game.data["auto_battle"] = not _auto()
		Game.save_game()
		if not busy:
			go("floor"), 14, 40)
	tog.add_child(auto_btn)
	var spd := UIKit.button("×" + str(_speed()), func():
		Game.data["battle_speed"] = 1 if _speed() >= 3 else _speed() + 1
		Game.save_game()
		if not busy:
			go("floor"), 14, 40)
	spd.custom_minimum_size.x = 56
	tog.add_child(spd)
	var explore_btn := UIKit.button(tr("EXPLORE_ON") if _explore() else tr("EXPLORE_OFF"), func():
		Game.data["auto_explore"] = not _explore()
		Game.save_game()
		if not busy and not map_view.walking:
			go("floor"), 14, 40)
	tog.add_child(explore_btn)
	tog.move_child(explore_btn, 0)

	# Untere Leiste: Party | Zauber / Gegenstände | Fliehen
	var bottom := UIKit.hbox(12)
	root.add_child(bottom)
	bottom.add_child(_party_strip())
	var mid := UIKit.vbox(2)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(mid)
	spell_bar = UIKit.hbox(6)
	spell_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(spell_bar)
	var mrow := UIKit.hbox(6)
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(mrow)
	mana_bar = UIKit.bar(0, Defs.MANA_MAX, UIKit.BLUE, 8)
	mana_bar.custom_minimum_size.x = 300
	mrow.add_child(mana_bar)
	mana_lbl = UIKit.label("", 13, UIKit.BLUE)
	mrow.add_child(mana_lbl)
	for sp in Defs.SPELL_ORDER:
		var spell: String = sp
		var b := Button.new()
		b.custom_minimum_size = Vector2(104, 52)
		b.tooltip_text = tr(Defs.SPELLS[spell]["desc"])
		b.text = str(int(Defs.SPELLS[spell]["cost"]))
		b.icon = Figure.texture_for(Defs.SPELLS[spell]["icon"], UIKit.BLUE)
		b.expand_icon = false
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_constant_override("icon_max_width", 32)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		UIKit.paint_button(b, Color("29366f"))
		UIKit.juice(b)
		b.pressed.connect(func(): _cast(spell))
		spell_bar.add_child(b)
		spell_btns[spell] = b
	item_row = UIKit.hbox(6)
	item_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(item_row)
	_build_items()
	var flee := UIKit.button(tr("BTN_FLEE"), _flee, 16, 52)
	flee.custom_minimum_size.x = 170
	bottom.add_child(flee)
	_show_battle_ui(false)

	# Beute des letzten Raums kurz einblenden
	if not r.last_reward.is_empty():
		_show_toast(r.last_reward)
		r.last_reward = {}
	# Nach Neustart mitten im Kampf: Auto-Kampf im aktuellen Raum fortsetzen
	if r.in_combat != "" and _auto():
		_auto_battle.call_deferred(r.in_combat)
	elif _explore():
		_auto_next.call_deferred()

func _explore() -> bool:
	return bool(Game.data.get("auto_explore", true))

## Auto-Erkunden: nach kurzer Pause selbst zum nächsten Raum laufen.
func _auto_next() -> void:
	await _wait(0.9)
	if not is_inside_tree() or busy or map_view.walking or not _explore():
		return
	var t := Game.auto_target()
	if t >= 0:
		_on_room_tapped(t)

func _auto() -> bool:
	return bool(Game.data.get("auto_battle", true))

func _speed() -> int:
	return int(Game.data.get("battle_speed", 1))

## Lebende Helden in Slot-Reihenfolge (vorne zuerst) → Anführer = vorderster Held.
func _party_order() -> Array:
	var out: Array = []
	var ids: Array = Game.run.party.duplicate()
	ids.sort_custom(func(a, b): return int(Game.run.slots.get(a, 0)) < int(Game.run.slots.get(b, 0)))
	for hid in ids:
		if float(Game.run.hp[hid]) > 0.0:
			out.append(hid)
	return out

func _party_strip() -> Control:
	var h := UIKit.hbox(8)
	for hid in Game.run.party:
		var hd := Defs.hero_def(hid)
		var mx: float = Game.hero_stats(hid)["max_hp"]
		var cur := float(Game.run.hp[hid])
		var v := UIKit.vbox(2)
		v.custom_minimum_size = Vector2(92, 0)
		var n := UIKit.label(tr(hd["name"]).split(" ")[0], 14, hd["accent"] if cur > 0.0 else UIKit.DIM)
		v.add_child(n)
		v.add_child(UIKit.bar(cur, mx, UIKit.GREEN, 8))
		v.add_child(UIKit.label(Fmt.num(ceilf(cur)) + "/" + Fmt.num(mx), 13, UIKit.GREY))
		h.add_child(v)
	return h

func _build_items() -> void:
	for c in item_row.get_children():
		c.queue_free()
	for id in Defs.ITEM_ORDER:
		var it: Dictionary = Defs.ITEMS[id]
		var n := Game.item_count(id)
		if n <= 0:
			continue
		var item: String = id
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 44)
		b.text = "×%d" % n
		b.tooltip_text = tr(it["name"]) + ": " + tr(it["desc"])
		b.icon = Figure.texture_for(it["icon"], UIKit.RED)
		b.add_theme_constant_override("icon_max_width", 28)
		b.add_theme_font_size_override("font_size", 15)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		UIKit.juice(b)
		b.pressed.connect(func(): _use_item(item))
		b.disabled = (it["where"] == "combat") != (combat != null)
		item_row.add_child(b)

func _show_battle_ui(on: bool) -> void:
	spell_bar.visible = on
	mana_bar.get_parent().visible = on
	_build_items()

func _process(_d: float) -> void:
	if combat and mana_bar:
		mana_bar.value = combat.mana
		mana_lbl.text = tr("MANA") + " " + str(int(combat.mana)) + "/" + str(int(Defs.MANA_MAX))
		for sp in spell_btns.keys():
			spell_btns[sp].disabled = combat.result != "" or combat.mana < float(Defs.SPELLS[sp]["cost"])

# --- Laufen ----------------------------------------------------------------------------
func _on_room_tapped(i: int) -> void:
	if busy:
		return
	var m: Dictionary = Game.run.map
	var pos := int(m["pos"])
	if i == pos:
		return
	var path := FloorMap.find_path(m, pos, i)
	if path.is_empty():
		_hint(tr("MAP_BLOCKED"), UIKit.RED)
		return
	_hint(tr("MAP_HINT"), UIKit.GREY)
	if toast:
		toast.queue_free()
		toast = null
	# Durchquerte Räume decken ihre Nachbarn auf
	for k in range(1, path.size() - 1):
		FloorMap.enter(m, int(path[k]))
	m["pos"] = pos
	map_view.walk(path)

func _hint(t: String, col: Color) -> void:
	hint.text = t
	hint.add_theme_color_override("font_color", col)

func _on_arrived(i: int) -> void:
	var res := Game.enter_room(i)
	map_view.rebuild()
	if res.begins_with("combat:"):
		var kind := res.substr(7)
		if _auto():
			_auto_battle(kind)
		else:
			await _flash()
			go("combat", {"kind": kind})
	elif res == "gamble":
		go("gamble", {"room": true})
	elif res == "" and _explore():
		_auto_next()
	elif res == "decision":
		go("decision")
	elif res == "reward":
		go("floor")      # Kopfzeile + Leiste aktualisieren, Beute wird eingeblendet

# --- Auto-Kampf im Raum ----------------------------------------------------------------
func _wait(t: float) -> void:
	await get_tree().create_timer(t / float(_speed())).timeout

func _auto_battle(kind: String) -> void:
	busy = true
	combat = Game.create_combat(kind)
	_hint(tr("BATTLE_HINT"), UIKit.GOLD)
	_show_battle_ui(true)
	map_view.start_battle(combat)
	await _wait(0.6)
	var turns := 0
	while combat.result == "" and turns < 80:
		var guard := 0
		while guard < 40 and combat.result == "" and combat.auto_step():
			guard += 1
			combat.gain_mana(0.5)
			map_view.play_events(combat.take_events())
			await _wait(STEP)
			if not is_inside_tree():
				return
		if combat.result != "":
			break
		combat.begin_enemy_phase()
		map_view.play_events(combat.take_events())
		for k in combat.enemies.size():
			if combat.result != "":
				break
			combat.enemy_act(k)
			var evs := combat.take_events()
			if not evs.is_empty():
				combat.gain_mana(0.5)
				map_view.play_events(evs)
				await _wait(STEP)
				if not is_inside_tree():
					return
		combat.end_enemy_phase()
		map_view.play_events(combat.take_events())
		turns += 1
	await _wait(0.7)
	if not is_inside_tree():
		return
	if combat.result == "win":
		Game.on_combat_won(kind, combat)
		go("floor")
	else:
		var s := Game.end_run(true)
		go("run_end", s)

func _cast(spell: String) -> void:
	if combat == null or not combat.cast(spell):
		return
	map_view.play_events(combat.take_events())
	_pop_center(tr(Defs.SPELLS[spell]["name"]), UIKit.BLUE)

func _use_item(id: String) -> void:
	if id == "bomb":
		if combat and Game.use_bomb(combat):
			map_view.play_events(combat.take_events())
			_pop_center(tr("IT_BOMB"), UIKit.ORANGE)
			_build_items()
		return
	if busy:
		return
	var res := Game.use_map_item(id)
	if res == "":
		_hint(tr("ITEM_NO_EFFECT"), UIKit.RED)
		return
	go("floor", {})
	main.current.call_deferred("_hint", tr(res), UIKit.GREEN)

func _pop_center(t: String, col: Color) -> void:
	var l := UIKit.title(t, col, 40)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(l)
	l.position = Vector2(0, size.y * 0.35)
	l.size = Vector2(size.x, 60)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 40, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_callback(l.queue_free)

func _flash() -> void:
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	var tw := c.create_tween()
	tw.tween_property(c, "color:a", 0.8, 0.12)
	tw.tween_property(c, "color:a", 0.0, 0.12)
	await tw.finished

func _show_toast(rw: Dictionary) -> void:
	toast = UIKit.panel(UIKit.GOLD)
	var v := UIKit.vbox(2)
	toast.add_child(v)
	RewardBox.fill(v, rw, "ROOM_DONE", 20)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)
	toast.position = Vector2(400, 90)
	toast.custom_minimum_size = Vector2(480, 0)
	var tw := toast.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		if is_instance_valid(toast):
			toast.queue_free())

## Fliehen = Run mit Beutel beenden.
func _flee() -> void:
	if busy:
		return
	var s := Game.end_run(false)
	go("run_end", s)
