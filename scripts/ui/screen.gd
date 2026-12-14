class_name Screen
extends Control
## Basisklasse für alle Bildschirme. Unterklassen überschreiben build().

var main
var params: Dictionary = {}
var root: VBoxContainer
var accent := UIKit.RED


## Feste Layouts (Kampf, Erkundung) setzen das auf false; Menüs scrollen im Querformat
## und werden auf eine lesbare Breite zentriert.
var scrollable := true
const MENU_W := 1120.0

## Menü-Bildschirme mit Navigation setzen nav_tab (z. B. "hub") – dann gibt es
## oben die Währungsleiste und unten die Icon-Leiste.
var nav_tab := ""
var nav_title := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer := UIKit.vbox(0)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(outer)
	if nav_tab != "":
		outer.add_child(Chrome.top_bar(nav_title))
	var m := MarginContainer.new()
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 28)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	outer.add_child(m)
	root = UIKit.vbox(10)
	if scrollable:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		m.add_child(sc)
		var center := HBoxContainer.new()
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		center.alignment = BoxContainer.ALIGNMENT_CENTER
		sc.add_child(center)
		root.custom_minimum_size = Vector2(minf(MENU_W, UIKit.view_size().x - 56.0), 0)
		center.add_child(root)
	else:
		m.add_child(root)
	build()
	if nav_tab != "":
		outer.add_child(Chrome.nav_bar(nav_tab, self))

func build() -> void:
	pass

## Inhaltsbereich für Listen (scrollt mit dem ganzen Bildschirm).
func scroll_area() -> VBoxContainer:
	var v := UIKit.vbox(14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(v)
	return v

func go(screen: String, p := {}) -> void:
	main.go(screen, p)
