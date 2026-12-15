class_name DungeonTheme
extends RefCounted
## Aussehen eines Dungeons: Farben für Boden, Wände, Fackeln, Licht und eine Deko-Art.
## Das Element des Auftrags (Eis, Feuer, Gift) bestimmt den Look; ohne Element die Gruft selbst.

const THEMES := {
	"crypt": {
		"bg": "0d0e17", "floor_a": "2e2a40", "floor_b": "27243a", "mortar": "1f1c2e",
		"stone": "566c86", "stone_hi": "94b0c2", "stone_dk": "333c57",
		"flame_out": "ef7d57", "flame_in": "ffcd75", "flame_core": "ffffff", "light": "ef7d57", "deco": "bones",
	},
	"sewer": {
		"bg": "0b0f0c", "floor_a": "2c3326", "floor_b": "262c21", "mortar": "1b2118",
		"stone": "6b4a3a", "stone_hi": "8a6a52", "stone_dk": "3e2b22",
		"flame_out": "ef7d57", "flame_in": "ffcd75", "flame_core": "ffffff", "light": "ef7d57", "deco": "water",
	},
	"ice": {
		"bg": "0a1020", "floor_a": "2f4560", "floor_b": "283d56", "mortar": "1c2b40",
		"stone": "7f9ab0", "stone_hi": "dfeef5", "stone_dk": "46607a",
		"flame_out": "41a6f6", "flame_in": "73eff7", "flame_core": "ffffff", "light": "73eff7", "deco": "ice",
	},
	"fire": {
		"bg": "140a0a", "floor_a": "3a2422", "floor_b": "32201d", "mortar": "201413",
		"stone": "5a3a36", "stone_hi": "84564a", "stone_dk": "2e1c1c",
		"flame_out": "b13e53", "flame_in": "ef7d57", "flame_core": "ffcd75", "light": "ef7d57", "deco": "lava",
	},
	"venom": {
		"bg": "08100a", "floor_a": "27382b", "floor_b": "213025", "mortar": "16221a",
		"stone": "3f5c3d", "stone_hi": "62844e", "stone_dk": "24362a",
		"flame_out": "38b764", "flame_in": "a7f070", "flame_core": "f4f4f4", "light": "a7f070", "deco": "slime",
	},
	"cathedral": {
		"bg": "07121a", "floor_a": "24404a", "floor_b": "1f3842", "mortar": "142830",
		"stone": "4f6f7a", "stone_hi": "8fb8c0", "stone_dk": "2a434d",
		"flame_out": "41a6f6", "flame_in": "dfeef5", "flame_core": "ffffff", "light": "73eff7", "deco": "flood",
	},
	"mines": {
		"bg": "120c08", "floor_a": "3a2c22", "floor_b": "33261d", "mortar": "21180f",
		"stone": "6b4a3a", "stone_hi": "9a7052", "stone_dk": "3a2820",
		"flame_out": "ef7d57", "flame_in": "ffcd75", "flame_core": "ffffff", "light": "ef7d57", "deco": "ore",
	},
	"market": {
		"bg": "100a14", "floor_a": "3a2a40", "floor_b": "332439", "mortar": "211726",
		"stone": "5d4a6a", "stone_hi": "8f7aa0", "stone_dk": "322640",
		"flame_out": "b13e53", "flame_in": "ef7d57", "flame_core": "ffcd75", "light": "b06cd6", "deco": "rugs",
	},
	"mirror": {
		"bg": "0c0d14", "floor_a": "3c4256", "floor_b": "343a4d", "mortar": "22273a",
		"stone": "7c8698", "stone_hi": "dfe6ee", "stone_dk": "414a60",
		"flame_out": "b06cd6", "flame_in": "dfe6ee", "flame_core": "ffffff", "light": "c9a0ef", "deco": "glass",
	},
	"maw": {
		"bg": "140608", "floor_a": "4a1f24", "floor_b": "411a1f", "mortar": "2a0e12",
		"stone": "7a2e36", "stone_hi": "b4505a", "stone_dk": "3e1218",
		"flame_out": "b13e53", "flame_in": "ffcd75", "flame_core": "ffffff", "light": "ef7d57", "deco": "flesh",
	},
	"gold": {
		"bg": "141005", "floor_a": "5a4420", "floor_b": "4e3b1c", "mortar": "33260f",
		"stone": "a07a30", "stone_hi": "ffcd75", "stone_dk": "5e4518",
		"flame_out": "ef7d57", "flame_in": "ffcd75", "flame_core": "ffffff", "light": "ffcd75", "deco": "gold",
	},
}

static func id_for(dungeon: int, element: String) -> String:
	if THEMES.has(element):
		return element
	var did := String(Defs.DUNGEONS[clampi(dungeon, 0, Defs.DUNGEONS.size() - 1)]["id"])
	return did if THEMES.has(did) else "crypt"

static func make(dungeon: int, element: String) -> Dictionary:
	var id := id_for(dungeon, element)
	var t := {"id": id}
	for k in THEMES[id].keys():
		var v = THEMES[id][k]
		t[k] = Color(v) if k != "deco" else v
	return t
