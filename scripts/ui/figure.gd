class_name Figure
extends Control
## Comic-Noir-Silhouetten, komplett per Code gezeichnet (Vektor, auflösungsunabhängig).
## Zeichenfläche ist ein 100×100-Raster, das auf die Control-Größe skaliert wird.

const INK := Color(0.02, 0.02, 0.03)
const BONE := Color(0.91, 0.89, 0.82)
const SHADE := Color(0.16, 0.16, 0.18)

var kind := "warrior"
var accent := Color(0.75, 0.14, 0.17)
var dead := false
var _u := 1.0
var _off := Vector2.ZERO


func _init(k := "warrior", a := Color(0.75, 0.14, 0.17), sz := 110.0) -> void:
	kind = k
	accent = a
	custom_minimum_size = Vector2(sz, sz)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_dead(v: bool) -> void:
	dead = v
	modulate = Color(1, 1, 1, 0.22) if v else Color.WHITE
	queue_redraw()

func hit() -> void:
	var tw := create_tween()
	modulate = Color(2.2, 1.2, 1.2)
	tw.tween_property(self, "modulate", Color(1, 1, 1, 0.22) if dead else Color.WHITE, 0.25)
	var base := position
	var tw2 := create_tween()
	tw2.tween_property(self, "position", base + Vector2(8, 0), 0.04)
	tw2.tween_property(self, "position", base - Vector2(8, 0), 0.06)
	tw2.tween_property(self, "position", base, 0.04)


# --- Zeichen-Helfer --------------------------------------------------------------
func P(x: float, y: float) -> Vector2:
	return _off + Vector2(x, y) * _u

func poly(pts: Array, fill := INK, line := BONE, w := 2.5) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(P(p[0], p[1]))
	draw_colored_polygon(arr, fill)
	arr.append(arr[0])
	draw_polyline(arr, line, w * _u * 0.5 + 1.0, true)

func circ(x: float, y: float, r: float, fill := INK, line := BONE, w := 2.5) -> void:
	draw_circle(P(x, y), r * _u, fill)
	if w > 0.0:
		draw_arc(P(x, y), r * _u, 0.0, TAU, 32, line, w * _u * 0.5 + 1.0, true)

func ln(x1: float, y1: float, x2: float, y2: float, col := BONE, w := 3.0) -> void:
	draw_line(P(x1, y1), P(x2, y2), col, w * _u * 0.5 + 1.0, true)

func eye(x: float, y: float, r := 2.4) -> void:
	draw_circle(P(x, y), r * 1.9 * _u, Color(accent.r, accent.g, accent.b, 0.25))
	draw_circle(P(x, y), r * _u, accent)

func shadow() -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(P(50 + cos(a) * 34, 96 + sin(a) * 4))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.55))


func _draw() -> void:
	var s := minf(size.x, size.y)
	_u = s / 100.0
	_off = (size - Vector2(100, 100) * _u) / 2.0
	shadow()
	match kind:
		"warrior": _warrior()
		"rogue": _rogue()
		"mage": _mage()
		"gambler": _gambler()
		"skeleton": _skeleton()
		"ghoul": _ghoul()
		"hound": _hound()
		"cultist": _cultist()
		"rat": _rat()
		"ratman": _ratman()
		"plague": _plague()
		"slime": _slime()
		"boss_crown": _boss_crown()
		"boss_rat": _boss_rat()
		_: circ(50, 50, 30)


# --- Helden -----------------------------------------------------------------------
func _warrior() -> void:
	poly([[40, 76], [60, 76], [62, 96], [52, 96], [50, 84], [48, 96], [38, 96]])
	poly([[28, 44], [72, 44], [66, 78], [34, 78]])
	ln(34, 60, 66, 60, SHADE, 3)
	circ(50, 33, 11)
	poly([[37, 34], [63, 34], [61, 20], [50, 15], [39, 20]])
	ln(43, 30, 57, 30, accent, 3)
	poly([[39, 20], [32, 10], [36, 22]], BONE, BONE, 1)
	poly([[61, 20], [68, 10], [64, 22]], BONE, BONE, 1)
	# Schwert
	ln(74, 46, 88, 8, BONE, 5)
	ln(68, 46, 80, 40, BONE, 4)
	# Schild
	poly([[14, 46], [36, 46], [36, 70], [25, 82], [14, 70]])
	ln(25, 49, 25, 78, accent, 5)
	ln(17, 58, 33, 58, accent, 3)

func _rogue() -> void:
	poly([[42, 80], [58, 80], [60, 96], [52, 96], [50, 86], [48, 96], [40, 96]])
	poly([[34, 44], [24, 90], [40, 82]], SHADE)
	poly([[66, 44], [76, 90], [60, 82]], SHADE)
	poly([[37, 46], [63, 46], [59, 82], [41, 82]])
	ln(50, 48, 50, 80, SHADE, 3)
	poly([[50, 10], [66, 38], [62, 50], [38, 50], [34, 38]])
	poly([[42, 34], [58, 34], [56, 44], [44, 44]], Color(0, 0, 0), INK, 1)
	eye(46, 39, 2.0)
	eye(54, 39, 2.0)
	ln(36, 62, 20, 48, BONE, 4)
	ln(64, 62, 80, 48, BONE, 4)
	ln(33, 60, 39, 66, accent, 4)
	ln(67, 60, 61, 66, accent, 4)

func _mage() -> void:
	poly([[38, 46], [62, 46], [72, 96], [28, 96]])
	ln(50, 50, 50, 94, SHADE, 3)
	poly([[42, 60], [58, 60], [56, 70], [44, 70]], accent, INK, 1)
	circ(50, 38, 8)
	eye(47, 38, 1.8)
	eye(53, 38, 1.8)
	poly([[50, 2], [66, 30], [34, 30]])
	ln(28, 31, 72, 31, BONE, 4)
	ln(38, 26, 62, 26, accent, 4)
	ln(80, 18, 80, 96, BONE, 4)
	circ(80, 14, 7, accent, BONE, 2)
	circ(80, 14, 12, Color(accent.r, accent.g, accent.b, 0.18), accent, 0.0)

func _gambler() -> void:
	poly([[42, 82], [58, 82], [60, 96], [52, 96], [50, 88], [48, 96], [40, 96]])
	poly([[34, 44], [66, 44], [70, 86], [30, 86]])
	ln(50, 44, 44, 70, BONE, 2)
	ln(50, 44, 56, 70, BONE, 2)
	poly([[46, 44], [54, 44], [50, 52]], accent, INK, 1)
	circ(50, 34, 9)
	draw_arc(P(54, 33), 3.2 * _u, 0, TAU, 16, accent, 2.0, true)
	poly([[40, 6], [60, 6], [60, 25], [40, 25]])
	ln(32, 26, 68, 26, BONE, 4)
	ln(40, 21, 60, 21, accent, 4)
	# Würfel in der Hand
	poly([[68, 52], [82, 52], [82, 66], [68, 66]], BONE, INK, 2)
	draw_circle(P(72, 56), 1.6 * _u, INK)
	draw_circle(P(75, 59), 1.6 * _u, INK)
	draw_circle(P(78, 62), 1.6 * _u, INK)
	ln(66, 60, 68, 58, BONE, 3)


# --- Gegner ------------------------------------------------------------------------
func _skeleton() -> void:
	ln(42, 78, 38, 96, BONE, 4)
	ln(58, 78, 62, 96, BONE, 4)
	ln(50, 38, 50, 78, BONE, 5)
	for y in [46, 54, 62]:
		ln(38, y, 62, y, BONE, 3)
	poly([[40, 74], [60, 74], [56, 82], [44, 82]], BONE, INK, 1)
	ln(38, 46, 26, 66, BONE, 4)
	ln(62, 46, 74, 64, BONE, 4)
	ln(74, 64, 84, 38, Color(0.55, 0.45, 0.35), 5)
	circ(50, 26, 13, BONE, INK, 2)
	circ(45, 25, 4, INK, INK, 0)
	circ(55, 25, 4, INK, INK, 0)
	eye(45, 25, 1.5)
	eye(55, 25, 1.5)
	ln(44, 34, 56, 34, INK, 2)

func _ghoul() -> void:
	poly([[26, 44], [66, 34], [80, 64], [64, 92], [36, 92], [20, 70]])
	ln(30, 60, 66, 52, SHADE, 3)
	circ(36, 40, 12)
	eye(32, 40, 2.4)
	eye(41, 38, 2.4)
	poly([[30, 47], [42, 45], [40, 50]], BONE, BONE, 1)
	ln(24, 64, 12, 86, BONE, 4)
	ln(12, 86, 8, 92, BONE, 2)
	ln(12, 86, 14, 94, BONE, 2)
	ln(76, 62, 88, 84, BONE, 4)
	ln(88, 84, 92, 92, BONE, 2)
	ln(88, 84, 85, 94, BONE, 2)

func _hound() -> void:
	ln(30, 70, 26, 94, BONE, 4)
	ln(40, 70, 42, 94, BONE, 4)
	ln(62, 68, 60, 94, BONE, 4)
	ln(72, 66, 76, 94, BONE, 4)
	poly([[18, 52], [68, 46], [80, 56], [74, 72], [24, 72]])
	for x in [32, 40, 48, 56]:
		ln(x, 52, x + 2, 68, BONE, 2)
	poly([[66, 40], [92, 50], [90, 56], [74, 60]])
	poly([[68, 40], [72, 30], [76, 42]], INK, BONE, 2)
	eye(78, 47, 2.4)
	ln(80, 56, 90, 54, BONE, 2)
	ln(18, 52, 6, 40, BONE, 3)

func _cultist() -> void:
	poly([[50, 8], [68, 40], [74, 96], [26, 96], [32, 40]])
	ln(50, 46, 50, 94, SHADE, 3)
	circ(50, 32, 10, Color(0, 0, 0), SHADE, 1)
	eye(46, 32, 2.2)
	eye(54, 32, 2.2)
	ln(30, 60, 20, 66, BONE, 3)
	ln(20, 50, 20, 72, BONE, 4)
	poly([[20, 40], [24, 48], [20, 52], [16, 48]], accent, accent, 1)
	poly([[40, 70], [60, 70], [50, 82]], INK, accent, 2)

func _rat() -> void:
	draw_arc(P(18, 70), 12 * _u, PI * 0.5, PI * 1.6, 16, BONE, 2.5, true)
	poly([[20, 72], [40, 56], [66, 58], [78, 70], [68, 84], [28, 84]])
	poly([[66, 58], [94, 70], [70, 78]])
	circ(66, 54, 5, INK, BONE, 2)
	eye(76, 64, 2.2)
	ln(36, 84, 34, 94, BONE, 3)
	ln(60, 84, 62, 94, BONE, 3)
	ln(90, 70, 98, 66, BONE, 1.5)
	ln(90, 72, 98, 74, BONE, 1.5)

func _ratman() -> void:
	draw_arc(P(26, 84), 14 * _u, PI * 0.2, PI * 1.2, 16, BONE, 2.5, true)
	poly([[40, 78], [60, 78], [62, 96], [52, 96], [50, 86], [48, 96], [38, 96]])
	poly([[34, 42], [66, 42], [62, 80], [38, 80]])
	ln(38, 56, 62, 56, SHADE, 3)
	poly([[38, 22], [58, 20], [80, 34], [60, 42], [40, 40]])
	circ(42, 18, 5)
	circ(54, 16, 5)
	eye(58, 28, 2.4)
	ln(78, 34, 84, 30, BONE, 1.5)
	ln(66, 50, 80, 64, BONE, 4)
	poly([[78, 58], [92, 52], [88, 70]], BONE, INK, 1)
	ln(34, 50, 24, 66, BONE, 4)

func _plague() -> void:
	poly([[36, 44], [64, 44], [74, 96], [26, 96]])
	ln(50, 48, 50, 94, SHADE, 3)
	circ(50, 34, 10)
	poly([[54, 32], [82, 44], [56, 40]], BONE, INK, 2)
	circ(46, 31, 3.4, accent, INK, 1)
	poly([[34, 22], [66, 22], [62, 10], [38, 10]])
	ln(26, 23, 74, 23, BONE, 4)
	ln(30, 60, 18, 74, BONE, 3)
	poly([[12, 74], [24, 74], [22, 84], [14, 84]], accent, BONE, 2)

func _slime() -> void:
	var pts: Array = []
	for i in 28:
		var a := PI + PI * i / 27.0
		var r := 34.0 + sin(i * 1.7) * 3.0
		pts.append([50 + cos(a) * r, 92 + sin(a) * r * 1.4])
	pts.append([84, 94])
	pts.append([16, 94])
	poly(pts, INK, accent, 3)
	draw_arc(P(36, 62), 8 * _u, PI * 1.1, PI * 1.6, 12, BONE, 2.5, true)
	eye(42, 70, 3.0)
	eye(58, 70, 3.0)
	circ(66, 52, 3, INK, accent, 1.5)
	circ(30, 80, 2, INK, accent, 1.5)

func _boss_crown() -> void:
	poly([[22, 40], [6, 96], [40, 88]], SHADE)
	poly([[78, 40], [94, 96], [60, 88]], SHADE)
	poly([[36, 80], [64, 80], [66, 98], [54, 98], [50, 88], [46, 98], [34, 98]])
	poly([[22, 40], [78, 40], [70, 82], [30, 82]])
	ln(30, 56, 70, 56, SHADE, 3)
	poly([[42, 52], [58, 52], [50, 66]], accent, INK, 1)
	circ(50, 30, 13)
	eye(45, 30, 2.6)
	eye(55, 30, 2.6)
	poly([[36, 20], [64, 20], [68, 4], [60, 12], [56, 0], [50, 10], [44, 0], [40, 12], [32, 4]], accent, BONE, 2)
	poly([[36, 24], [24, 10], [32, 26]], BONE, BONE, 1)
	poly([[64, 24], [76, 10], [68, 26]], BONE, BONE, 1)
	ln(80, 30, 92, 96, BONE, 5)
	circ(80, 26, 6, accent, BONE, 2)

func _boss_rat() -> void:
	draw_arc(P(14, 74), 14 * _u, PI * 0.4, PI * 1.6, 18, BONE, 3.0, true)
	poly([[14, 74], [36, 46], [70, 46], [86, 70], [74, 92], [22, 92]])
	for x in [36, 46, 56, 66]:
		ln(x, 54, x - 2, 70, SHADE, 2)
	poly([[66, 44], [98, 62], [72, 72]])
	circ(62, 38, 7)
	eye(78, 54, 3.0)
	poly([[50, 40], [72, 34], [74, 20], [68, 28], [64, 16], [60, 30], [54, 22], [52, 34]], accent, BONE, 2)
	ln(30, 92, 28, 99, BONE, 4)
	ln(66, 92, 68, 99, BONE, 4)
	ln(94, 62, 99, 58, BONE, 1.5)
	ln(94, 64, 99, 66, BONE, 1.5)
