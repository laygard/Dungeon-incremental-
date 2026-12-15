extends Screen
## Taktischer Kampf: Held antippen → Fähigkeit wählen → Ziel antippen. Energie teilt sich die Party.

var combat: Combat
var kind := "fight"
var views := {}            # Combat.Unit -> UnitView
var stage: Stage
var selected: Combat.Unit = null
var busy := false
var info: Label
var energy_lbl: Label
var ability_grid: GridContainer
var end_btn: Button
var auto_btn: Button
var turn_lbl: Label
var focus: Combat.Unit = null   # vom Spieler markiertes Ziel (optional)
var swap_btn: Button
var fx_layer: Control
var sfx_words: PackedStringArray


func _init() -> void:
	scrollable = false

func build() -> void:
	kind = String(params.get("kind", "fight"))
	combat = Game.create_combat(kind)
	accent = Defs.DUNGEONS[Game.run.dungeon]["accent"]
	sfx_words = tr("SFX_HIT").split("|")
	root.add_theme_constant_override("separation", 6)
	root.add_child(RunHeader.new())

	# Kampfbühne in Seitenansicht: Helden links, Gegner rechts
	stage = Stage.new(accent)
	stage.dtheme = DungeonTheme.make(Game.run.dungeon, Game.run.element())
	stage.custom_minimum_size = Vector2(0, 380)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(stage)
	for u in combat.enemies:
		_add_view(u)
	for u in combat.heroes:
		_add_view(u)
	stage.resized.connect(_layout_units)

	info = UIKit.label("", 17, UIKit.BONE)
	info.custom_minimum_size = Vector2(0, 24)
	root.add_child(info)

	# Aktionsleiste – bewusst einfach: Wer ist dran + Energie, darunter große Fähigkeitskarten
	# (1× tippen = ausführen, Ziel automatisch), unten „Auto-Zug“ und „Zug beenden“.
	var pt := UIKit.portrait()
	var bottom := UIKit.vbox(6)
	root.add_child(bottom)
	var row1 := UIKit.hbox(8)
	bottom.add_child(row1)
	turn_lbl = UIKit.label("", 20, UIKit.BONE)
	turn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(turn_lbl)
	energy_lbl = UIKit.label("", 24, UIKit.GOLD)
	energy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row1.add_child(energy_lbl)
	ability_grid = GridContainer.new()
	ability_grid.columns = 2 if pt else 4
	ability_grid.add_theme_constant_override("h_separation", 8)
	ability_grid.add_theme_constant_override("v_separation", 6)
	ability_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(ability_grid)
	var row2 := UIKit.hbox(8)
	bottom.add_child(row2)
	swap_btn = UIKit.button(tr("BTN_SWAP"), _on_swap, 16, 56)
	swap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(swap_btn)
	auto_btn = UIKit.button(tr("BTN_AUTO_TURN"), _on_auto_turn, 17, 56)
	auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(auto_btn)
	end_btn = UIKit.accent_button(tr("BTN_END_TURN"), _on_end_turn, accent, 18, 56)
	end_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(end_btn)

	fx_layer = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)

	_auto_select()
	refresh()
	if kind == "boss":
		_banner(tr("BOSS_BANNER"), UIKit.RED)

func _add_view(u: Combat.Unit) -> void:
	var v := UnitView.new(u)
	v.tapped.connect(_on_unit_tapped)
	stage.add_child(v)
	views[u] = v

## Position einer Einheit im Raum. Slots 0/1 = vorne (zur Mitte), 2/3 = hinten (zum Rand).
## Spur 0 steht weiter hinten im Raum (höher), Spur 1 vorne (tiefer, etwas zur Mitte versetzt).
func _slot_pos(u: Combat.Unit) -> Vector2:
	var w := stage.size.x
	var h := stage.size.y
	var front := u.slot < 2
	var lane := u.slot % 2
	if UIKit.portrait():
		# Hochformat: Gegner oben, Helden unten; vordere Reihe jeweils zur Mitte
		var px := 0.27 + 0.46 * lane + (0.04 if front else -0.04)
		var py := (0.66 if front else 0.93) if u.is_hero else (0.48 if front else 0.24)
		return Vector2(floor(w * px - UnitView.W / 2.0), floor(h * py - UnitView.FEET))
	var fx := 0.31 if front else 0.13
	fx += 0.04 * lane
	if not u.is_hero:
		fx = 1.0 - fx
	var feet_y := h * (0.50 if lane == 0 else 0.86)
	return Vector2(floor(w * fx - UnitView.W / 2.0), floor(feet_y - UnitView.FEET))

func _layout_units(animated := false) -> void:
	for u in views.keys():
		var v: UnitView = views[u]
		var p := _slot_pos(u)
		if animated:
			create_tween().tween_property(v, "position", p, 0.2)
		else:
			v.position = p

# --- Anzeige ------------------------------------------------------------------------
const _TGT := {"all_enemies": "TGT_ALL_ENEMIES", "front_enemies": "TGT_FRONT", "all_allies": "TGT_PARTY", "self": "TGT_SELF"}

## Kurze, verständliche Wirkung einer Fähigkeit („12 Schaden · alle Gegner“).
func _effect_line(h: Combat.Unit, ab: Dictionary) -> String:
	var parts := PackedStringArray()
	for fx in ab["fx"]:
		var m := float(fx.get("m", 0.0)) * h.atk
		match String(fx["t"]):
			"dmg":
				parts.append(tr("FX_DMG") % int(round(m)))
			"dice_dmg":
				parts.append(tr("FX_DICE"))
			"heal", "heal_lowest":
				parts.append(tr("FX_HEAL") % int(round(m)))
			"block", "self_block":
				parts.append(tr("FX_BLOCK") % int(round(m)))
			"burn":
				parts.append(tr("FX_BURN"))
			"poison":
				parts.append(tr("FX_POISON"))
			"status":
				parts.append(tr("ST_" + String(fx["s"]).to_upper()))
			"self_taunt":
				parts.append(tr("ST_TAUNT"))
			"cleanse":
				parts.append(tr("FX_CLEANSE"))
			"steal":
				parts.append(tr("FX_GOLD"))
			"blood_energy", "energy_gamble":
				parts.append(tr("FX_ENERGY"))
	if parts.size() > 2:
		parts = parts.slice(0, 2)
	var tg := String(ab["target"])
	if _TGT.has(tg):
		parts.append(tr(_TGT[tg]))
	return " · ".join(parts)

func _reason_text(reason: String, h: Combat.Unit, ab_id: String) -> String:
	match reason:
		"R_COOLDOWN":
			return tr("FX_CD") % int(h.cooldowns.get(ab_id, 0))
		"R_BACKROW":
			return tr("FX_BACKROW")
		"R_ENERGY":
			return tr("FX_NO_ENERGY")
	return tr(reason)

func refresh() -> void:
	if focus and not focus.alive():
		focus = null
	for u in views.keys():
		views[u].refresh(combat, u == selected, u == focus)
	energy_lbl.text = tr("ENERGY") + " " + str(combat.energy) + "/" + str(combat.max_energy)
	turn_lbl.text = (tr("TURN_OF") % tr(selected.name_key)) if selected and selected.alive() and combat.result == "" else ""
	for c in ability_grid.get_children():
		c.queue_free()
	if selected and selected.alive():
		for ab_id in selected.abilities:
			var ab: Dictionary = Defs.ABILITIES[ab_id]
			var reason := combat.can_use(selected, ab_id)
			var line2 := _effect_line(selected, ab) if reason == "" else _reason_text(reason, selected, ab_id)
			var txt := "%s  (%d)\n%s" % [tr(ab["name"]), int(ab["cost"]), line2]
			var b := UIKit.button(txt, func(): _on_ability(ab_id), 15, 64)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = reason != "" or busy
			ability_grid.add_child(b)
	end_btn.disabled = busy or combat.result != ""
	auto_btn.disabled = busy or combat.result != ""
	# Platztausch nur anbieten, wenn er gerade hilft: Nahkämpfer steht hinten
	var need_swap := false
	if selected and selected.alive() and not selected.front():
		for ab_id in selected.abilities:
			if Defs.ABILITIES[ab_id]["range"] == "melee":
				need_swap = true
	swap_btn.visible = need_swap
	swap_btn.disabled = busy or not combat.can_swap(selected)
	if info.text == "" and selected:
		info.text = tr("HINT_PICK_ABILITY")

func _reposition_heroes() -> void:
	_layout_units(true)

## Kann dieser Held gerade irgendeine Fähigkeit einsetzen?
func _can_act(h: Combat.Unit) -> bool:
	if h == null or not h.alive() or h.st["stun"] > 0:
		return false
	for ab_id in h.abilities:
		if combat.can_use(h, ab_id) == "" and (not combat.needs_target(ab_id) or not combat.valid_targets(h, ab_id).is_empty()):
			return true
	return false

func _auto_select() -> void:
	if selected and _can_act(selected):
		return
	_next_hero()

## Nächsten Helden (in Platzreihenfolge, nach dem aktuellen) wählen, der noch handeln kann.
func _next_hero() -> bool:
	var order: Array = []
	for slot in 4:
		var h := combat.hero_in_slot(slot)
		if h:
			order.append(h)
	var start := order.find(selected) + 1 if selected else 0
	for k in order.size():
		var h: Combat.Unit = order[(start + k) % order.size()]
		if _can_act(h):
			selected = h
			return true
	if selected == null or not selected.alive():
		for h in order:
			if h.alive():
				selected = h
				break
	return false

## Ziel automatisch: markiertes Ziel, sonst der schwächste erreichbare Gegner / verletzteste Verbündete.
func _auto_target(ab_id: String) -> Combat.Unit:
	var ts: Array = combat.valid_targets(selected, ab_id)
	if ts.is_empty():
		return null
	if Defs.ABILITIES[ab_id]["target"] == "ally":
		ts.sort_custom(func(a, b): return a.hp / a.max_hp < b.hp / b.max_hp)
		return ts[0]
	if focus and ts.has(focus):
		return focus
	ts.sort_custom(func(a, b): return a.hp < b.hp)
	return ts[0]


# --- Eingaben --------------------------------------------------------------------------
func _on_unit_tapped(u: Combat.Unit) -> void:
	if busy or combat.result != "" or not u.alive():
		return
	if u.is_hero:
		selected = u
		info.text = tr("HINT_PICK_ABILITY")
	else:
		focus = null if focus == u else u
		info.text = (tr("HINT_FOCUS") % tr(u.name_key)) if focus else tr("HINT_PICK_ABILITY")
	refresh()

func _on_ability(ab_id: String) -> void:
	if busy or selected == null:
		return
	var reason := combat.can_use(selected, ab_id)
	if reason != "":
		info.text = _reason_text(reason, selected, ab_id)
		return
	var target: Combat.Unit = null
	if combat.needs_target(ab_id):
		target = _auto_target(ab_id)
		if target == null:
			return
	if combat.use(selected, ab_id, target):
		info.text = tr(Defs.ABILITIES[ab_id]["name"] + "_D")
		_play(combat.take_events())
		_after_action()

## Nach jeder Aktion: nächster Held ist dran; kann keiner mehr, ist automatisch der Gegner dran.
func _after_action() -> void:
	if combat.result != "":
		refresh()
		_check_result()
		return
	if not _next_hero():
		busy = true
		info.text = tr("HINT_NO_MOVES")
		refresh()
		await get_tree().create_timer(0.7).timeout
		busy = false
		_on_end_turn()
		return
	refresh()

func _on_swap() -> void:
	if busy or selected == null:
		return
	if combat.swap(selected):
		combat.take_events()
		_reposition_heroes()
		info.text = tr("HINT_SWAPPED")
		_after_action()
		return
	refresh()

## Auto-Zug: die KI spielt die restlichen Aktionen dieses Zugs (sichtbar), dann sind die Gegner dran.
func _on_auto_turn() -> void:
	if busy or combat.result != "":
		return
	busy = true
	refresh()
	while combat.result == "" and combat.auto_step():
		_play(combat.take_events())
		_layout_units(true)
		refresh()
		await get_tree().create_timer(0.45).timeout
	busy = false
	if combat.result != "":
		_check_result()
		return
	_on_end_turn()

func _on_end_turn() -> void:
	if busy or combat.result != "":
		return
	busy = true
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
	selected = null
	_auto_select()
	info.text = ""
	refresh()
	_check_result()


# --- Effekte ----------------------------------------------------------------------------
const RANGED := {"shaman_sewer": Color("a7f070"), "monk_censer": Color("ef7d57"), "prism": Color("73eff7"), "spitter": Color("a7f070"), "wraith_crypt": Color("c2c3c7"), "mage": Color("ef7d57"), "ranger": Color("f4f4f4"), "necro": Color("a7f070"), "bard": Color("73eff7"), "cleric": Color("ffcd75"), "gambler": Color("ffcd75"), "cultist": Color("b13e53"), "plague": Color("a7f070"), "boss_crown": Color("b13e53"), "choir": Color("73eff7"), "alchemist": Color("a7f070"), "foreman": Color("ef7d57"), "banker": Color("ffcd75"), "witch_mirror": Color("c9a0ef"), "lasher": Color("b13e53"), "hunter": Color("c2c3c7"), "shaman": Color("73eff7"), "druid": Color("a7f070")}

func _play(evs: Array) -> void:
	var big_hit := false
	var shooter: Combat.Unit = null
	var shots := 0
	for e in evs:
		var u: Combat.Unit = e["unit"]
		if u == null or not views.has(u):
			continue
		var v: UnitView = views[u]
		match e["kind"]:
			"ability":
				shooter = u
				shots = 0
				if not RANGED.has(u.shape):
					v.fig.lunge()
			"dmg":
				if shooter and shooter != u and shooter.is_hero != u.is_hero and RANGED.has(shooter.shape) and views.has(shooter) and shots < 4:
					_projectile(views[shooter], v, shooter.shape, shots * 0.06)
					shots += 1
				else:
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
				if float(e["amount"]) < 0.0:
					_pop(v, "-" + Fmt.num(-float(e["amount"])) + " " + tr("GOLD") + "!", UIKit.ORANGE, 26, Vector2(0, -20))
				else:
					_pop(v, "+" + Fmt.num(e["amount"]) + " " + tr("GOLD"), UIKit.GOLD, 26)
			"text":
				var txt := tr(e["text"])
				if e["text"] == "TXT_REFLECT":
					txt = txt % [int(e["amount"])]
				elif e["text"] == "TXT_DICE":
					txt = txt % [int(e["amount"])]
				_pop(v, txt, UIKit.BONE, 28, Vector2(0, -40))
			"death":
				if not e.get("fled", false):
					_pop(v, tr("TXT_DEATH"), UIKit.RED, 34, Vector2(0, -30))
			"enemy_act":
				shooter = u
				shots = 0
				if not RANGED.has(u.shape):
					v.fig.lunge()
				_pop(v, tr(e["text"]), UIKit.ORANGE, 22, Vector2(0, -70))
	if big_hit:
		_shake()

## Pixel-Geschoss vom Schützen zum Ziel; Treffer-Blitz beim Einschlag.
func _projectile(from: UnitView, to: UnitView, shape: String, delay: float) -> void:
	var col: Color = RANGED[shape]
	var b := Bolt.new()
	b.col = col
	b.arrow = shape == "ranger"
	b.dir = 1.0 if from.unit.is_hero else -1.0
	fx_layer.add_child(b)
	var off := fx_layer.global_position
	var a := from.global_position - off + Vector2(UnitView.W / 2.0 + 30.0 * b.dir, UnitView.FEET - 56)
	var z := to.global_position - off + Vector2(UnitView.W / 2.0, UnitView.FEET - 50)
	b.position = a
	b.modulate.a = 0.0
	var tw := b.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(b, "modulate:a", 1.0, 0.01)
	tw.tween_property(b, "position", z, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(to):
			to.fig.hit()
		b.burst())
	tw.tween_interval(0.18)
	tw.tween_callback(b.queue_free)

class Bolt extends Control:
	var col := Color.WHITE
	var arrow := false
	var dir := 1.0
	var boom := false
	func burst() -> void:
		boom = true
		queue_redraw()
	func _draw() -> void:
		var p := 4.0
		if boom:
			for o in [Vector2(-3, -1), Vector2(2, -2), Vector2(-1, 2), Vector2(3, 1), Vector2(0, 0)]:
				draw_rect(Rect2(o * p * 2.0 - Vector2(p, p), Vector2(p * 2, p * 2)), col)
			draw_rect(Rect2(-p, -p, p * 2, p * 2), Color.WHITE)
			return
		if arrow:
			draw_rect(Rect2(-6 * p * dir if dir > 0 else 0, -p * 0.5, 6 * p, p), Color("8a5a3c"))
			draw_rect(Rect2(0 if dir > 0 else -2 * p, -p, 2 * p, 2 * p), Color("f4f4f4"))
			draw_rect(Rect2((-7 * p) * dir - (p if dir < 0 else 0), -p * 1.5, p, 3 * p), Color("94b0c2"))
			return
		# Feuerball mit Schweif
		for i in 3:
			var s := (3 - i) * p * 0.8
			draw_rect(Rect2(Vector2(-dir * (i + 1) * p * 2.5 - s / 2.0, -s / 2.0), Vector2(s, s)), Color(col.r, col.g, col.b, 0.6 - i * 0.18))
		draw_rect(Rect2(-p * 2, -p * 2, p * 4, p * 4), col)
		draw_rect(Rect2(-p, -p, p * 2, p * 2), Color("ffcd75") if col != Color("ffcd75") else Color.WHITE)

func _pop(v: Control, text: String, col: Color, size := 26, offset := Vector2.ZERO) -> void:
	var l := UIKit.label(text, size, col)
	l.add_theme_font_override("font", UIKit.pixel_font())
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
	l.position = Vector2(0, size.y * 0.35)
	l.size = Vector2(size.x, 100)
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
		go("floor")
	else:
		Game.absorb_stats(combat)
		var s := Game.end_run(true)
		go("run_end", s)
