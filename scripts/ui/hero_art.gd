class_name HeroArt
extends RefCounted
## Fabrik für Figuren-Grafiken. Einzige Stelle, die entscheidet, wie Helden/Gegner gezeichnet werden.

static func make(shape: String, accent: Color, size := 96.0) -> Figure:
	return Figure.new(shape, accent, size)

## Evolutionsfarben der Heldenstufen: Rekrut, Veteran (Silber), Elite (Gold), Champion (Gold + Krone),
## Legende (Krone + leuchtende Aura).
const EVO_COLS := [Color(0, 0, 0, 0), Color("c2c3c7"), Color("ffcd75"), Color("ffcd75"), Color("ffe08a")]

## Figur eines Helden mit seiner Evolutionsstufe.
static func hero(hid: String, size := 96.0) -> Figure:
	var h := Defs.hero_def(hid)
	var f := Figure.new(Defs.CLASSES[h["class"]]["shape"], h["accent"], size)
	var e := Game.hero_evo(hid)
	f.evo = e
	f.evo_col = EVO_COLS[e]
	return f

## Einheit im Kampf/auf der Karte: Helden mit Evolution, Gegner normal.
static func unit(u, size := 96.0) -> Figure:
	if u.is_hero:
		var f := hero(u.id, size)
		f.kind = u.shape
		f.accent = u.accent
		return f
	return Figure.new(u.shape, u.accent, size)

## Bild einer Klasse (für Klassen-Auswahl und Pfad-Knoten).
static func class_texture(cls: String) -> Texture2D:
	return Figure.texture_for(String(Defs.CLASSES[cls]["shape"]), Color("b13e53"))
