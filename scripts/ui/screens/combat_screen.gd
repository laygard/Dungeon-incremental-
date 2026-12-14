extends Screen
## Taktischer Kampf: Held antippen → Fähigkeit wählen → Ziel antippen. Energie teilt sich die Party.

var combat: Combat
var kind := "fight"
var views := {}            # Combat.Unit -> UnitView
var enemy_slots: Array = []   # 4 Platzhalter (0/1 vorne, 2/3 hinten)
var hero_slots: Array = []
var selected: Combat.Unit = null
var pending := ""
var busy := false
var info: Label
var energy_lbl: Label
var ability_grid: GridContainer
var end_btn: Button
var swap_btn: Button
var fx_layer: Control
var sfx_words: PackedStringArray


func build() -> void:
	kind = String(params.get("kind", "fight"))
	combat = Game.create_combat(kind)
	accent = Defs.DUNGEONS[Game.run.dungeon]["accent"]
	sfx_words = tr("SFX_HIT").split("|")
	root.add_theme_constant_override("separation", 6)
	root.add_child(RunHeader.new())

	# Gegner: hintere Reihe oben, vordere Reihe unten
	var erows := UIKit.vbox(6)
	root.add_child(erows)
	var eback := _row()
	var efront := _row()
	erows.add_child(eback)
	erows.add_child(efront)
	enemy_slots = [efront.get_child(0), efront.get_child(1), eback.get_child(0), eback.get_child(1)]

	var vs := UIKit.label(tr("VS_LINE"), 16, accent)
	root.add_child(vs)

	# Helden: vordere Reihe oben (nah am Feind), hintere unten
	var hrows := UIKit.vbox(6)
	root.add_child(hrows)
	var hfront := _row()
	var hback := _row()
	hrows.add_child(hfront)
	hrows.add_child(hback)
	hero_slots = [hfront.get_child(0), hfront.get_child(1), hback.get_child(0), hback.get_child(1)]

	for u in combat.enemies:
		_add_view(u, enemy_slots[u.slot])
	for u in combat.heroes:
		_add_view(u, hero_slots[u.slot])

	info = UIKit.label("", 19, UIKit.BONE)
	info.custom_minimum_size = Vector2(0, 46)
	root.add_child(info)

	ability_grid = GridContainer.new()
	ability_grid.columns = 2
	ability_grid.add_theme_constant_override("h_separation", 8)
	ability_grid.add_theme_constant_override("v_separation", 8)
	root.add_child(ability_grid)

	var bottom := UIKit.hbox(8)
	root.add_child(bottom)
	energy_lbl = UIKit.label("", 28, UIKit.GOLD)
	energy_lbl.custom_minimum_size = Vector2(150, 0)
	bottom.add_child(energy_lbl)
	swap_btn = UIKit.button(tr("BTN_SWAP"), _on_swap, 20, 64)
	swap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(swap_btn)
	end_btn = UIKit.accent_button(tr("BTN_END_TURN"), _on_end_turn, accent, 22, 64)
	end_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(end_btn)

	fx_layer = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)

	_auto_select()
	refresh()
	if kind == "boss":
		_banner(tr("BOSS_BANNER"), UIKit.RED)

func _row() -> HBoxContainer:
	var h := UIKit.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 2:
		var holder := CenterContainer.new()
		holder.custom_minimum_size = Vector2(300, 0)
		h.add_child(holder)
	return h

func _add_view(u: Combat.Unit, holder: Control) -> void:
	var v := UnitView.new(u)
	v.custom_minimum_size = Vector2(290, 0)
	v.tapped.connect(_on_unit_tapped)
	holder.add_child(v)
	views[u] = v


# --- Anzeige ------------------------------------------------------------------------
func refresh() -> void:
	var targets: Array = []
	if pending != "" and selected:
		targets = combat.valid_targets(selected, pending)
	for u in views.keys():
		views[u].refresh(combat, u == selected, targets.has(u))
	energy_lbl.text = tr("ENERGY") + " " + str(combat.energy) + "/" + str(combat.max_energy)
	for c in ability_grid.get_children():
		c.queue_free()
	if selected and selected.alive():
		for ab_id in selected.abilities:
			var ab: Dictionary = Defs.ABILITIES[ab_id]
			var reason := combat.can_use(selected, ab_id)
			var txt := "%s  [%d]" % [tr(ab["name"]), int(ab["cost"])]
			var cd := int(selected.cooldowns.get(ab_id, 0))
			if cd > 0:
				txt += "  (" + str(cd) + ")"
			var b := UIKit.button(txt, func(): _on_ability(ab_id), 20, 62)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = reason != "" or busy
			if pending == ab_id:
				b.add_theme_stylebox_override("normal", UIKit.box(Color(0.25, 0.2, 0.05), UIKit.GOLD, 4, 4, 14))
			ability_grid.add_child(b)
	end_btn.disabled = busy or combat.result != ""
	swap_btn.disabled = busy or selected == null or not combat.can_swap(selected)
	if info.text == "" and selected:
		info.text = tr("HINT_PICK_ABILITY") % [tr(selected.name_key)]

func _reposition_heroes() -> void:
	for u in combat.heroes:
		var v: UnitView = views[u]
		var holder: Control = hero_slots[u.slot]
		if v.get_parent() != holder:
			v.get_parent().remove_child(v)
			holder.add_child(v)

func _auto_select() -> void:
	if selected and selected.alive() and selected.st["stun"] == 0:
		return
	selected = null
	for slot in 4:
		var h := combat.hero_in_slot(slot)
		if h and h.alive() and h.st["stun"] == 0:
			selected = h
			return


# --- Eingaben --------------------------------------------------------------------------
func _on_unit_tapped(u: Combat.Unit) -> void:
	if busy or combat.result != "":
		return
	if pending != "" and selected and combat.valid_targets(selected, pending).has(u):
		_execute(u)
		return
	if u.is_hero and u.alive():
		selected = u
		pending = ""
		info.text = tr("HINT_PICK_ABILITY") % [tr(u.name_key)]
		refresh()

func _on_ability(ab_id: String) -> void:
	if busy or selected == null:
		return
	var reason := combat.can_use(selected, ab_id)
	if reason != "":
		info.text = tr(reason)
		return
	var ab: Dictionary = Defs.ABILITIES[ab_id]
	if combat.needs_target(ab_id):
		pending = ab_id
		info.text = tr(ab["name"]) + ": " + tr(ab["name"] + "_D") + "\n" + tr("HINT_PICK_TARGET")
		refresh()
	else:
		pending = ab_id
		_execute(null)

func _execute(target: Combat.Unit) -> void:
	var ab_id := pending
	pending = ""
	if combat.use(selected, ab_id, target):
		info.text = tr(Defs.ABILITIES[ab_id]["name"] + "_D")
		_play(combat.take_events())
	refresh()
	_check_result()

func _on_swap() -> void:
	if busy or selected == null:
		return
	if combat.swap(selected):
		combat.take_events()
		pending = ""
		_reposition_heroes()
		info.text = tr("HINT_SWAPPED")
	refresh()

func _on_end_turn() -> void:
	if busy or combat.result != "":
		return
	busy = true
	pending = ""
	refresh()
	combat.begin_enemy_phase()
	_play(combat.take_events())
	refresh()
	await get_tree().create_timer(0.35).timeout
	for i in combat.enemies.size():
		if combat.result != "":
			break
		if not combat.enemies[i].alive():
			continue
		combat.enemy_act(i)
		var evs := combat.take_events()
		_play(evs)
		refresh()
		await get_tree().create_timer(0.45).timeout
	combat.end_enemy_phase()
	_play(combat.take_events())
	busy = false
	_auto_select()
	info.text = ""
	refresh()
	_check_result()


# --- Effekte ----------------------------------------------------------------------------
func _play(evs: Array) -> void:
	var big_hit := false
	for e in evs:
		var u: Combat.Unit = e["unit"]
		if u == null or not views.has(u):
			continue
		var v: UnitView = views[u]
		match e["kind"]:
			"dmg":
				v.fig.hit()
				var crit: bool = e.get("crit", false)
				_pop(v, "-" + Fmt.num(e["amount"]), UIKit.RED, 34 if crit else 28)
				if crit or (u.is_hero and e["amount"] > u.max_hp * 0.25):
					big_hit = true
					_pop(v, sfx_words[randi() % sfx_words.size()], UIKit.BONE, 40, Vector2(0, -50))
				_vibrate(30)
			"dot":
				_pop(v, "-" + Fmt.num(e["amount"]) + " " + tr(e["text"]), UIKit.GREEN if e["text"] == "ST_POISON" else UIKit.GOLD, 22)
			"heal":
				_pop(v, "+" + Fmt.num(e["amount"]), UIKit.GREEN, 28)
			"block":
				_pop(v, tr("BLOCK_SHORT") + " +" + Fmt.num(e["amount"]), UIKit.BLUE, 22)
			"blocked":
				_pop(v, tr("TXT_BLOCKED"), UIKit.BLUE, 26)
			"status":
				_pop(v, tr(e["text"]), UIKit.GOLD, 22, Vector2(0, 30))
			"gold":
				_pop(v, "+" + Fmt.num(e["amount"]) + " " + tr("GOLD"), UIKit.GOLD, 26)
			"text":
				var txt := tr(e["text"])
				if e["text"] == "TXT_DICE":
					txt = txt % [int(e["amount"])]
				_pop(v, txt, UIKit.BONE, 28, Vector2(0, -40))
			"death":
				_pop(v, tr("TXT_DEATH"), UIKit.RED, 34, Vector2(0, -30))
			"enemy_act":
				_pop(v, tr(e["text"]), u.accent, 24, Vector2(0, -60))
	if big_hit:
		_shake()

func _pop(v: Control, text: String, col: Color, size := 26, offset := Vector2.ZERO) -> void:
	var l := UIKit.label(text, size, col)
	l.add_theme_constant_override("outline_size", 10)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	fx_layer.add_child(l)
	var center := v.global_position - fx_layer.global_position + v.size / 2.0
	l.position = center + offset - Vector2(80, 20) + Vector2(randf_range(-20, 20), 0)
	l.custom_minimum_size = Vector2(160, 0)
	l.pivot_offset = Vector2(80, 20)
	l.scale = Vector2(0.5, 0.5)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.08)
	tw.tween_property(l, "scale", Vector2.ONE, 0.08)
	tw.parallel().tween_property(l, "position:y", l.position.y - 60, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)

func _banner(text: String, col: Color) -> void:
	var l := UIKit.title(text, col, 72)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	fx_layer.add_child(l)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(0, 520)
	l.size = Vector2(720, 100)
	l.rotation = -0.06
	var tw := l.create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func _shake() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(self, "position", Vector2(randf_range(-10, 10), randf_range(-8, 8)), 0.04)
	tw.tween_property(self, "position", Vector2.ZERO, 0.04)

func _vibrate(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


# --- Ende ----------------------------------------------------------------------------------
func _check_result() -> void:
	if combat.result == "":
		return
	busy = true
	refresh()
	var won := combat.result == "win"
	_banner(tr("WIN_BANNER") if won else tr("LOSE_BANNER"), UIKit.GOLD if won else UIKit.RED)
	await get_tree().create_timer(1.3).timeout
	if won:
		Game.on_combat_won(kind, combat)
		go("decision")
	else:
		var s := Game.end_run(true)
		go("run_end", s)
