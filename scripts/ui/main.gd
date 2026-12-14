extends Control
## Hauptknoten: hält den aktuellen Bildschirm und Dialoge.

const SCREENS := {
	"hub": preload("res://scripts/ui/screens/hub_screen.gd"),
	"dungeons": preload("res://scripts/ui/screens/dungeon_screen.gd"),
	"heroes": preload("res://scripts/ui/screens/heroes_screen.gd"),
	"talents": preload("res://scripts/ui/screens/talent_screen.gd"),
	"floor": preload("res://scripts/ui/screens/floor_screen.gd"),
	"combat": preload("res://scripts/ui/screens/combat_screen.gd"),
	"decision": preload("res://scripts/ui/screens/decision_screen.gd"),
	"gamble": preload("res://scripts/ui/screens/gamble_screen.gd"),
	"run_end": preload("res://scripts/ui/screens/run_end_screen.gd"),
	"tavern": preload("res://scripts/ui/screens/tavern_screen.gd"),
	"forge": preload("res://scripts/ui/screens/forge_screen.gd"),
	"store": preload("res://scripts/ui/screens/store_screen.gd"),
	"merchant": preload("res://scripts/ui/screens/merchant_screen.gd"),
	"guild": preload("res://scripts/ui/screens/guild_screen.gd"),
	"settings": preload("res://scripts/ui/screens/settings_screen.gd"),
	"pact": preload("res://scripts/ui/screens/pact_screen.gd"),
}

var current: Control
var current_name := ""
var dialog_layer: Control
var backdrop: Backdrop

## Effekte (Nebel, Partikel) an/aus übernehmen.
func refresh_backdrop() -> void:
	backdrop.set_fx(Game.data.get("fx", true))


var _portrait := false

## Hoch- oder Querformat: logische Auflösung passend drehen, damit Schrift und Buttons gleich
## groß bleiben. Beim Wechsel wird der aktuelle Bildschirm neu aufgebaut.
func _apply_orientation(rebuild := true) -> void:
	var ws := Vector2(get_tree().root.size)
	var p := ws.y > ws.x
	get_tree().root.content_scale_size = Vector2i(720, 1280) if p else Vector2i(1280, 720)
	if p != _portrait:
		_portrait = p
		if rebuild and current:
			go(current_name, current.params)

func _ready() -> void:
	_apply_orientation(false)
	get_tree().root.size_changed.connect(_apply_orientation)
	theme = UIKit.build_theme()
	backdrop = Backdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	dialog_layer = Control.new()
	dialog_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dialog_layer)
	go("hub")
	if not Game.data.get("intro_seen", false):
		message(tr("STORY_INTRO_T"), tr("STORY_INTRO"), func():
			Game.data["intro_seen"] = true
			Game.save_game()
			go("hub"))

## Speichern, wenn Android die App pausiert oder schließt.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Game.save_game()

## Gespeicherten Run an der richtigen Stelle fortsetzen.
func resume_run() -> void:
	var r: RunState = Game.run
	if r == null:
		go("hub")
	elif r.in_combat != "":
		if bool(Game.data.get("auto_battle", true)):
			go("floor")
		else:
			go("combat", {"kind": r.in_combat})
	elif r.resolved:
		go("decision")
	else:
		go("floor")

func go(screen: String, p := {}) -> void:
	if current:
		current.queue_free()
	current = SCREENS[screen].new()
	current_name = screen
	current.main = self
	current.params = p
	add_child(current)
	if screen in ["heroes", "talents", "forge", "tavern", "guild", "store", "merchant", "gamble", "combat"]:
		Tutorial.offer(current, [{"id": "scr_" + screen}])
	if dialog_layer:
		move_child(dialog_layer, -1)
	# Hinter Vollbild-Ansichten (Karte, Kampf) braucht der Hintergrund keine Effekte
	if backdrop:
		backdrop.set_fx(Game.data.get("fx", true) and not screen in ["floor", "combat"])

## Comic-Panel-Dialog mit Titel, Text und OK.
func message(title_text: String, body: String, on_close := Callable()) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var p := UIKit.panel(UIKit.RED, UIKit.PANEL, 26)
	p.custom_minimum_size = Vector2(620, 0)
	center.add_child(p)
	var v := UIKit.vbox(18)
	p.add_child(v)
	v.add_child(UIKit.title(title_text, UIKit.RED, 40))
	var body_lbl := UIKit.label(body, 25, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	body_lbl.custom_minimum_size = Vector2(560, 0)
	v.add_child(body_lbl)
	v.add_child(UIKit.button(tr("OK"), func():
		shade.queue_free()
		if on_close.is_valid():
			on_close.call()))
