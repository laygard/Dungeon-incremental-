class_name Backdrop
extends Control
## Noir-Hintergrund: Vignette + diagonale Schraffur, per Code gezeichnet.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UIKit.BG)
	var col := Color(1, 1, 1, 0.025)
	var step := 26.0
	var x := -size.y
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x + size.y, size.y), col, 2.0)
		x += step
	# Vignette (Ringe von transparent nach schwarz)
	var c := size / 2.0
	var r := size.length() / 2.0
	for i in 12:
		var t := float(i) / 12.0
		draw_arc(c, r * (0.55 + t * 0.5), 0, TAU, 64, Color(0, 0, 0, 0.06 + t * 0.05), r * 0.06)
