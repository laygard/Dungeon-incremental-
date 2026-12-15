extends Screen
## Taktischer Kampf: Held antippen → Fähigkeit wählen → Ziel antippen. Energie teilt sich die Party.

var combat: Combat
var kind := "fight"
var views := {}            # Combat.Unit -> UnitView
var stage: Stage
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

	# Aktionsleiste (Querformat): Energie | 4 Fähigkeiten | Tauschen | Zug beenden
	# Hochformat: Energie + Tauschen + Zug beenden oben, Fähigkeiten darunter
	var pt := UIKit.portrait()
	var bottom: BoxContainer = UIKit.vbox(6) if pt else UIKit.hbox(8)
	root.add_child(bottom)
	var row1: BoxContainer = UIKit.hbox(8) if pt else bottom
	if pt:
		bottom.add_child(row1)
	energy_lbl = UIKit.label("", 24, UIKit.GOLD)
	energy_lbl.custom_minimum_size = Vector2(130, 0)
	row1.add_child(energy_lbl)
	ability_grid = GridContainer.new()
	ability_grid.columns = 4
	ability_grid.add_theme_constant_override("h_separation", 8)
	ability_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(ability_grid)
	if pt:
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row1.add_child(sp)
	swap_btn = UIKit.button(tr("BTN_SWAP"), _on_swap, 17, 60)
	swap_btn.custom_minimum_size.x = 150
	row1.add_child(swap_btn)
	end_btn = UIKit.accent_button(tr("BTN_END_TURN"), _on_end_turn, accent, 19, 60)
	end_btn.custom_minimum_size.x = 170
	row1.add_child(end_btn)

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
		var na: int = selected.abilities.size()
		ability_grid.columns = 3 if na > 4 and UIKit.portrait() else maxi(4, na)
		for ab_id in selected.abilities:
			var ab: Dictionary = Defs.ABILITIES[ab_id]
			var reason := combat.can_use(selected, ab_id)
			var txt := "%s [%d]" % [tr(ab["name"]), int(ab["cost"])]
			var cd := int(selected.cooldowns.get(ab_id, 0))
			if cd > 0:
				txt += "  (" + str(cd) + ")"
			var b := UIKit.button(txt, func(): _on_ability(ab_id), 16, 60)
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
	_layout_units(true)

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
const RANGED := {"mage": Color("ef7d57"), "ranger": Color("f4f4f4"), "necro": Color("a7f070"), "bard": Color("73eff7"), "cleric": Color("ffcd75"), "gambler": Color("ffcd75"), "cultist": Color("b13e53"), "plague": Color("a7f070"), "boss_crown": Color("b13e53"), "choir": Color("73eff7"), "alchemist": Color("a7f070"), "foreman": Color("ef7d57"), "banker": Color("ffcd75"), "witch_mirror": Color("c9a0ef"), "lasher": Color("b13e53"), "hunter": Color("c2c3c7"), "shaman": Color("73eff7"), "druid": Color("a7f070")}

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
