class_name HeroArt
extends RefCounted
## Fabrik für Figuren-Grafiken. Einzige Stelle, die entscheidet, wie Helden/Gegner gezeichnet werden.

static func make(shape: String, accent: Color, size := 96.0) -> Figure:
	return Figure.new(shape, accent, size)
