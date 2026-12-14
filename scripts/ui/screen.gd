class_name Screen
extends Control
## Basisklasse für alle Bildschirme. Unterklassen überschreiben build().

var main
var params: Dictionary = {}
var root: VBoxContainer
var accent := UIKit.RED


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 22)
	m.add_theme_constant_override("margin_top", 30)
	m.add_theme_constant_override("margin_bottom", 22)
	add_child(m)
	root = UIKit.vbox(14)
	m.add_child(root)
	build()

func build() -> void:
	pass

## Scrollbarer Inhaltsbereich, der den restlichen Platz füllt.
func scroll_area() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	var v := UIKit.vbox(14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v

func go(screen: String, p := {}) -> void:
	main.go(screen, p)
