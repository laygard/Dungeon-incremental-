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
var flee_btn: Button
var flee_armed := false
var choice_box: PanelContainer
var boss_box: VBoxContainer       # großer Boss-Balken oben über der Karte
var boss_bar: ProgressBar
var boss_unit: Combat.Unit = null
var vp_ref: Control
var strip_ref: Control

func _init() -> void:
	scrollable = false

func build() -> void:
	var r := Game.run
	var dg: Dictionary = Defs.DUNGEONS[r.dungeon]
	accent = dg["accent"]
	root.add_child(RunHeader.new())
	# Hochformat: Schalter und Hinweis über der Karte statt darauf
	var ptop: VBoxContainer = null
	if UIKit.portrait():
		ptop = UIKit.vbox(4)
		root.add_child(ptop)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color("0d0e17"), Color(1, 1, 1, 0.15), 2, 0, 0))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(frame)
	var vp := Control.new()
	vp.clip_contents = true
	frame.add_child(vp)
	map_view = MapView.new()
	map_view.transposed = UIKit.portrait()
	map_view.dtheme = DungeonTheme.make(r.dungeon, r.element())
	var fo: Dictionary = r.foes()
	var front: Array = fo["front"]
	map_view.setup(r.map, accent, Defs.enemy_def(front[0])["shape"], Defs.enemy_def(fo["boss"])["shape"])
	vp.add_child(map_view)
	map_view.set_element(r.element())
	# Stimmung über der Karte: Nebel + schwebende Teilchen in Elementfarbe
	var fog := FX.Fog.new()
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog.tint = FX.mood(r.element())
	fog.strength = 0.09
	vp.add_child(fog)
	fog.visible = Game.data.get("fx", true)
	var motes := FX.motes(FX.motes_kind(r.element()), Vector2(1240, 560), FX.mood(r.element()).lightened(0.3), 30)
	if Game.data.get("fx", true):
		vp.add_child(motes)
	vp_ref = vp
	for hid in _party_order():
		var hd := Defs.hero_def(hid)
		map_view.add_hero(hid, Defs.CLASSES[hd["class"]]["shape"], hd["accent"])
	map_view.room_tapped.connect(_on_room_tapped)
	map_view.arrived.connect(_on_arrived)
	# Hinweis oben links über der Karte
	hint = UIKit.label(tr("MAP_HINT"), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	var tog := UIKit.hbox(6)
	if ptop:
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(0, 22)
		tog.alignment = BoxContainer.ALIGNMENT_CENTER
		ptop.add_child(tog)
		ptop.add_child(hint)
	else:
		hint.position = Vector2(14, 8)
		hint.size = Vector2(900, 24)
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		hint.z_index = 1000
		vp.add_child(hint)
		# Schalter oben rechts: Auto-Erkunden, Auto-Kampf, Tempo
		tog.z_index = 1000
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
	var explore_btn := UIKit.button(tr("EXPLORE_" + Game.explore_mode().to_upper()), func():
		Game.cycle_explore()
		if not busy and not map_view.walking:
			go("floor"), 14, 40)
	tog.add_child(explore_btn)
	tog.move_child(explore_btn, 0)
	# Full-Auto: läuft selbst über mehrere Ebenen
	var fa_txt := tr("FULLAUTO_ON") % [r.autopilot] if Game.autopilot_on() else tr("FULLAUTO")
	var fa := UIKit.accent_button(fa_txt, func():
		if Game.autopilot_on():
			Game.stop_autopilot()
			if not busy and not map_view.walking:
				go("floor")
			else:
				_hint(tr("FULLAUTO_STOPPED"), UIKit.ORANGE)
		else:
			_autopilot_picker(), UIKit.RED if Game.autopilot_on() else UIKit.GOLD, 14, 40)
	tog.add_child(fa)
	if Game.autopilot_on():
		explore_btn.disabled = true
		auto_btn.disabled = true

	# Untere Leiste: Party | Zauber / Gegenstände | Fliehen
	# Hochformat: Party + Fliehen oben, darunter Zauber und Gegenstände
	var pt := UIKit.portrait()
	var bottom: BoxContainer = UIKit.vbox(6) if pt else UIKit.hbox(12)
	root.add_child(bottom)
	var top_row: BoxContainer = UIKit.hbox(12) if pt else bottom
	if pt:
		bottom.add_child(top_row)
	var strip := _party_strip()
	strip_ref = strip
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL if pt else Control.SIZE_FILL
	top_row.add_child(strip)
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
		b.custom_minimum_size = Vector2(118, 60)
		b.tooltip_text = tr(Defs.SPELLS[spell]["desc"])
		b.text = str(int(Defs.SPELLS[spell]["cost"]))
		b.icon = Figure.texture_for(Defs.SPELLS[spell]["icon"], UIKit.BLUE)
		b.expand_icon = true
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_constant_override("icon_max_width", 44)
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
	var flee := UIKit.button(tr("BTN_FLEE") % [int(round(Game.flee_loss() * 100.0))], _flee, 16, 52)
	flee_btn = flee
	flee.custom_minimum_size.x = 170
	top_row.add_child(flee)
	_show_battle_ui(false)
	Tutorial.offer(self, [{"id": "map", "target": frame}, {"id": "goal"}, {"id": "toggles", "target": tog}, {"id": "flee", "target": flee}])

	# Beute des letzten Raums kurz einblenden
	if not r.last_reward.is_empty():
		_show_toast(r.last_reward)
		r.last_reward = {}
	# Nach Neustart mitten im Kampf: Auto-Kampf im aktuellen Raum fortsetzen
	if r.in_combat != "" and _auto():
		_auto_battle.call_deferred(r.in_combat)
	elif Game.current_event() != "" and not bool(Game.current_room().get("done", true)):
		if Game.autopilot_on():
			Game.resolve_event("x")
			go.call_deferred("floor")
		else:
			_show_event.call_deferred()
	elif _explore():
		_auto_next.call_deferred()
	else:
		_show_choices.call_deferred()

func _explore() -> bool:
	return Game.autopilot_on() or bool(Game.data.get("auto_explore", false))

## Erreichbare, noch offene Räume – sortiert nach Weglänge (höchstens 4).
func _choices() -> Array:
	var m: Dictionary = Game.run.map
	var pos := int(m["pos"])
	var opts: Array = []
	for i in m["rooms"].size():
		var r: Dictionary = m["rooms"][i]
		if i == pos or not r["seen"] or r["done"]:
			continue
		var path := FloorMap.find_path(m, pos, i)
		if path.is_empty():
			continue
		opts.append([path.size(), i])
	opts.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for o in opts.slice(0, 4):
		out.append(o[1])
	return out

## Nach jedem Raum: „Wohin als Nächstes?“ – markierte Räume + große Wahl-Buttons.
func _show_choices() -> void:
	if not is_inside_tree() or busy or map_view.walking:
		return
	_hide_choices()
	var list := _choices()
	if list.is_empty():
		return
	map_view.set_choices(list)
	_hint(tr("CHOOSE_HINT"), UIKit.GOLD)
	choice_box = UIKit.panel(UIKit.GOLD, Color(0.05, 0.05, 0.09, 0.92), 12)
	choice_box.z_index = 1000
	vp_ref.add_child(choice_box)
	var v := UIKit.vbox(8)
	choice_box.add_child(v)
	v.add_child(UIKit.label(tr("CHOOSE_T"), 20, UIKit.GOLD))
	var row: Container
	if UIKit.portrait():
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 8)
		row = g
	else:
		var hb := UIKit.hbox(10)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		row = hb
	v.add_child(row)
	var m: Dictionary = Game.run.map
	for i in list:
		var r: Dictionary = m["rooms"][i]
		var t := String(r["t"])
		var col := UIKit.FACE
		match t:
			"fight":
				col = Color("5a2a35")
			"elite", "boss":
				col = Color("7a1f30")
			"treasure", "coins", "stairs":
				col = Color("6a5320")
			"shrine":
				col = Color("1f4a6e")
			"gamble":
				col = Color("1f5a35")
			"event":
				col = Color("4a2a6e")
		if not r.get("known", true):
			t = "unknown"
			col = Color("3a3550")
		var b := Button.new()
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.text = tr("DOOR_" + t.to_upper())
		var shape := map_view._icon_for(r)
		if shape != "":
			b.icon = Figure.texture_for(shape, accent)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 48)
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size = Vector2(190, 70)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		UIKit.paint_button(b, col)
		UIKit.juice(b)
		var idx: int = i
		b.pressed.connect(func(): _on_room_tapped(idx))
		row.add_child(b)
	await get_tree().process_frame
	if choice_box:
		var cy := vp_ref.size.y - choice_box.size.y - 12
		# Hochformat: Auswahl auf die Seite, auf der die Party gerade nicht steht
		if UIKit.portrait() and map_view.party_screen_y() > vp_ref.size.y * 0.5:
			cy = 12.0
		choice_box.position = Vector2((vp_ref.size.x - choice_box.size.x) / 2.0, cy).round()
	if Game.run.depth == 1:
		Tutorial.offer(self, [{"id": "choose", "target": choice_box}])

func _hide_choices() -> void:
	if choice_box:
		choice_box.queue_free()
		choice_box = null
	map_view.set_choices([])

## Auto-Erkunden: nach kurzer Pause selbst zum nächsten Raum laufen.
func _auto_next() -> void:
	await _wait(0.35)
	if not is_inside_tree() or busy or map_view.walking or not _explore():
		return
	var t := Game.auto_target()
	if t >= 0:
		_on_room_tapped(t)

func _auto() -> bool:
	return Game.autopilot_on() or bool(Game.data.get("auto_battle", true))

## Auswahl: Wie viele Ebenen soll Full-Auto laufen?
func _autopilot_picker() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 1000
	add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(cc)
	var p := UIKit.panel(UIKit.GOLD, UIKit.PANEL, 20)
	p.custom_minimum_size = Vector2(minf(620.0, UIKit.view_size().x - 40.0), 0)
	cc.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.label(tr("FULLAUTO_T"), 28, UIKit.GOLD))
	var d := UIKit.label(tr("FULLAUTO_D") % [int(round(Game.AUTOPILOT_MIN_HP * 100.0))], 17, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	var dep := Game.run.depth
	for n in Game.AUTOPILOT_STEPS:
		var lv: int = n
		var txt := (tr("FULLAUTO_N1") if lv == 1 else tr("FULLAUTO_N") % [lv]) + "\n" + tr("FULLAUTO_TO") % [dep + lv - 1]
		var b := UIKit.accent_button(txt, func():
			Game.start_autopilot(lv)
			shade.queue_free()
			if not busy and not map_view.walking:
				go("floor"), UIKit.GOLD, 17, 70)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	if Game.run.is_main():
		var to_rest := Defs.MAIN_CHAPTER - ((dep - 1) % Defs.MAIN_CHAPTER)
		var rb := UIKit.accent_button(tr("FULLAUTO_REST") + "\n" + tr("FULLAUTO_TO") % [dep + to_rest - 1], func():
			Game.start_autopilot(to_rest)
			shade.queue_free()
			if not busy and not map_view.walking:
				go("floor"), UIKit.ORANGE, 17, 70)
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(rb)
	v.add_child(UIKit.button(tr("CANCEL"), func(): shade.queue_free(), 17, 54))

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
		v.custom_minimum_size = Vector2(96, 0)
		var n := UIKit.label(tr(hd["name"]).split(" ")[0], 17, hd["accent"] if cur > 0.0 else UIKit.DIM)
		v.add_child(n)
		v.add_child(UIKit.bar(cur, mx, UIKit.GREEN, 12))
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
		b.custom_minimum_size = Vector2(118, 56)
		b.expand_icon = true
		b.text = "×%d" % n
		b.tooltip_text = tr(it["name"]) + ": " + tr(it["desc"])
		b.icon = Figure.texture_for(it["icon"], UIKit.RED)
		b.add_theme_constant_override("icon_max_width", 40)
		b.add_theme_font_size_override("font_size", 19)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		UIKit.juice(b)
		b.pressed.connect(func(): _use_item(item))
		b.disabled = (it["where"] == "combat") != (combat != null)
		item_row.add_child(b)

## Zauberleiste bleibt immer im Layout (nur abgedunkelt) – so ändert sich die Kartengröße
## beim Kampfbeginn nicht und nichts muss neu gezeichnet werden.
func _show_battle_ui(on: bool) -> void:
	spell_bar.modulate.a = 1.0 if on else 0.35
	mana_bar.get_parent().modulate.a = 1.0 if on else 0.0
	if not on:
		for sp in spell_btns.keys():
			spell_btns[sp].disabled = true
	_build_items()

func _make_boss_bar() -> void:
	boss_unit = null
	for u in combat.enemies:
		if u.boss:
			boss_unit = u
	if boss_unit == null:
		return
	boss_box = UIKit.vbox(2)
	boss_box.z_index = 1000
	vp_ref.add_child(boss_box)
	boss_box.add_child(UIKit.title(tr(boss_unit.name_key), UIKit.RED, 34))
	boss_bar = UIKit.bar(boss_unit.hp, boss_unit.max_hp, UIKit.RED, 14)
	boss_bar.custom_minimum_size = Vector2(520, 14)
	boss_box.add_child(boss_bar)
	boss_box.position = Vector2((vp_ref.size.x - 520.0) / 2.0, vp_ref.size.y - 70.0 if UIKit.portrait() else 36.0)
	boss_box.modulate.a = 0.0
	boss_box.create_tween().tween_property(boss_box, "modulate:a", 1.0, 0.4)

func _process(_d: float) -> void:
	if boss_bar and boss_unit:
		boss_bar.value = lerpf(boss_bar.value, maxf(0.0, boss_unit.hp), 0.25)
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
	_hide_choices()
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
	var fresh := not bool(Game.run.map["rooms"][i].get("known", true))
	var res := Game.enter_room(i)
	map_view.rebuild()
	# Erstes Betreten: Inhalt wird aufgedeckt (Lichtblitz + Schriftzug)
	if fresh:
		map_view.reveal(i)
		busy = true
		await _wait(0.5 if res != "" else 0.25)
		busy = false
		if not is_inside_tree():
			return
	if res.begins_with("combat:"):
		var kind := res.substr(7)
		if _auto():
			_auto_battle(kind)
		else:
			await _flash()
			go("combat", {"kind": kind})
	elif res == "gamble":
		go("gamble", {"room": true})
	elif res == "gamble" and Game.autopilot_on():
		_auto_next()
	elif res == "event" and Game.autopilot_on():
		Game.resolve_event("x")
		go("floor")
	elif res == "event":
		_show_event()
	elif res == "" and _explore():
		_auto_next()
	elif res == "":
		_show_choices()
	elif res == "decision":
		go("decision")
	elif res == "reward":
		go("floor")      # Kopfzeile + Leiste aktualisieren, Beute wird eingeblendet

# --- Auto-Kampf im Raum ----------------------------------------------------------------
func _wait(t: float) -> void:
	await get_tree().create_timer(t / float(_speed())).timeout
	# Während das Tutorial erklärt, steht alles still
	while Tutorial.active and is_inside_tree():
		await get_tree().process_frame

func _auto_battle(kind: String) -> void:
	busy = true
	_hide_choices()
	combat = Game.create_combat(kind)
	_hint(tr("BATTLE_HINT"), UIKit.GOLD)
	_show_battle_ui(true)
	map_view.start_battle(combat)
	_make_boss_bar()
	Tutorial.offer(self, [{"id": "battle", "target": spell_bar.get_parent()}])
	await _wait(0.3)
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
	await _wait(0.4)
	if not is_inside_tree():
		return
	if combat.result == "win":
		Game.on_combat_won(kind, combat)
		go("floor")
	else:
		Game.absorb_stats(combat)
		var s := Game.end_run(true)
		go("run_end", s)

func _cast(spell: String) -> void:
	if combat == null or not combat.cast(spell):
		return
	Game.track("spell")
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
	# Beim Laufen nichts neu aufbauen – sonst springt die Gruppe an den Startpunkt zurück
	if map_view.walking:
		_refresh_party()
		_build_items()
		map_view.rebuild()
		_hint(tr(res), UIKit.GREEN)
		return
	go("floor", {})
	main.current.call_deferred("_hint", tr(res), UIKit.GREEN)

## Lebensbalken der Gruppe an Ort und Stelle erneuern.
func _refresh_party() -> void:
	if strip_ref == null:
		return
	var parent := strip_ref.get_parent()
	var idx := strip_ref.get_index()
	var fresh := _party_strip()
	fresh.size_flags_horizontal = strip_ref.size_flags_horizontal
	parent.add_child(fresh)
	parent.move_child(fresh, idx)
	strip_ref.queue_free()
	strip_ref = fresh

func _pop_center(t: String, col: Color) -> void:
	var l := UIKit.title(t, col, 40)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.z_index = 1000
	add_child(l)
	l.position = Vector2(0, size.y * 0.35)
	l.size = Vector2(size.x, 60)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 40, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_callback(l.queue_free)

## Ereignisraum: Szene mit zwei Wahlmöglichkeiten (plus Weitergehen).
func _show_event() -> void:
	var ev := Game.current_event()
	if ev == "":
		return
	busy = true
	_hide_choices()
	var info := Game.event_info(ev)
	var col: Color = Defs.EVENTS[ev]["col"]
	var up := ev.to_upper()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 1000
	add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(cc)
	var p := UIKit.panel(col, UIKit.PANEL, 22)
	p.custom_minimum_size = Vector2(minf(660.0, UIKit.view_size().x - 40.0), 0)
	cc.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	var head := UIKit.hbox(14)
	v.add_child(head)
	var art := TextureRect.new()
	art.texture = Figure.texture_for("event", col)
	art.custom_minimum_size = Vector2(72, 72)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(art)
	var hv := UIKit.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	hv.add_child(UIKit.label(tr("EV_HEAD"), 16, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
	hv.add_child(UIKit.label(tr("EV_%s_T" % up), 30, col, HORIZONTAL_ALIGNMENT_LEFT))
	var d := UIKit.label(tr("EV_%s_D" % up), 20, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var pick := func(c: String) -> void:
		Game.resolve_event(c)
		busy = false
		go("floor")
	for c in ["a", "b"]:
		var key := "EV_%s_%s" % [up, c.to_upper()]
		var txt := tr(key)
		if txt == key:
			continue
		txt = _ev_fmt(txt, info)
		var b := UIKit.accent_button(txt, pick.bind(c), col if c == "a" else UIKit.FACE.lightened(0.15), 19, 72)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(b)
	v.add_child(UIKit.button(tr("EV_LEAVE"), pick.bind("x"), 17, 54))
	# Einblenden: Schatten dunkelt ab, Panel springt auf
	p.pivot_offset = p.custom_minimum_size / 2.0
	p.scale = Vector2(0.85, 0.85)
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(shade, "color:a", 0.6, 0.2)
	tw.tween_property(p, "modulate:a", 1.0, 0.18)
	tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _ev_fmt(txt: String, info: Dictionary) -> String:
	for k in info.keys():
		var val = info[k]
		txt = txt.replace("{" + k + "}", Fmt.num(float(val)) if k == "gold" else str(int(val)))
	return txt

func _flash() -> void:
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.z_index = 1000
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
	toast.z_index = 1000
	add_child(toast)
	var tw_ := minf(480.0, size.x - 40.0)
	toast.custom_minimum_size = Vector2(tw_, 0)
	var ty := 150.0 if UIKit.portrait() else 90.0
	toast.position = Vector2((size.x - tw_) / 2.0, ty - 24.0)
	toast.modulate.a = 0.0
	var tw := toast.create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(toast, "position:y", ty, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(2.4)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		if is_instance_valid(toast):
			toast.queue_free())

## Fliehen = Run mit Beutel beenden.
func _flee() -> void:
	if busy:
		return
	# Ohne Schlepper: Hals über Kopf raus – die Hälfte des Beutels bleibt liegen.
	if not flee_armed and Game.run.bag > 0.0:
		flee_armed = true
		flee_btn.text = tr("BTN_FLEE_CONFIRM") % [Fmt.num(floor(Game.run.bag * Game.flee_loss()))]
		UIKit.paint_button(flee_btn, UIKit.RED)
		return
	var s := Game.flee()
	go("run_end", s)
