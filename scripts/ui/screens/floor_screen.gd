extends Screen
## Etage erkunden (Draufsicht): Raum antippen → Party läuft hin → Raum-Ereignis.
## Kampfräume versperren den Weg; die Treppe führt zur Entscheidung (Sichern/Teilen/Tiefer).

var map_view: MapView
var hint: Label
var toast: PanelContainer

func _init() -> void:
	scrollable = false

func build() -> void:
	var r := Game.run
	var dg: Dictionary = Defs.DUNGEONS[r.dungeon]
	accent = dg["accent"]
	root.add_child(RunHeader.new())

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.box(Color("0d0e17"), UIKit.BONE, 3, 0, 0))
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
		map_view.add_hero(Defs.CLASSES[hd["class"]]["shape"], hd["accent"])
	map_view.room_tapped.connect(_on_room_tapped)
	map_view.arrived.connect(_on_arrived)

	var bottom := UIKit.hbox(12)
	root.add_child(bottom)
	bottom.add_child(_party_strip())
	hint = UIKit.label(tr("MAP_HINT"), 17, UIKit.GREY)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(hint)
	var flee := UIKit.button(tr("BTN_FLEE"), _flee, 18, 56)
	flee.custom_minimum_size.x = 200
	bottom.add_child(flee)

	# Beute des letzten Raums kurz einblenden
	if not r.last_reward.is_empty():
		_show_toast(r.last_reward)
		r.last_reward = {}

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
		var n := UIKit.label(tr(hd["name"]).split(" ")[0], 14, hd["accent"] if cur > 0.0 else UIKit.DIM)
		v.add_child(n)
		v.add_child(UIKit.bar(cur, mx, UIKit.GREEN, 8))
		v.add_child(UIKit.label(Fmt.num(ceilf(cur)) + "/" + Fmt.num(mx), 13, UIKit.GREY))
		h.add_child(v)
	return h

func _on_room_tapped(i: int) -> void:
	var m: Dictionary = Game.run.map
	var pos := int(m["pos"])
	if i == pos:
		return
	var path := FloorMap.find_path(m, pos, i)
	if path.is_empty():
		hint.text = tr("MAP_BLOCKED")
		hint.add_theme_color_override("font_color", UIKit.RED)
		return
	hint.text = tr("MAP_HINT")
	hint.add_theme_color_override("font_color", UIKit.GREY)
	if toast:
		toast.queue_free()
		toast = null
	# Durchquerte Räume decken ihre Nachbarn auf
	for k in range(1, path.size() - 1):
		FloorMap.enter(m, int(path[k]))
	m["pos"] = pos
	map_view.walk(path)

func _on_arrived(i: int) -> void:
	var res := Game.enter_room(i)
	map_view.rebuild()
	if res.begins_with("combat:"):
		await _flash()
		go("combat", {"kind": res.substr(7)})
	elif res == "gamble":
		go("gamble", {"room": true})
	elif res == "decision":
		go("decision")
	elif res == "reward":
		go("floor")      # Kopfzeile + Leiste aktualisieren, Beute wird eingeblendet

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
	var s := Game.end_run(false)
	go("run_end", s)
