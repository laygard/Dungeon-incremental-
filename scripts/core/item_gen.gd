class_name ItemGen
## Generator für Unikat-Waffen und Heldennamen.
## Waffen ab „Selten“ bekommen aus ihrem Samen ("gen") einen Beinamen und Boni (Affixe).
## Der Same bleibt in der Waffe gespeichert → Name und Boni sind immer gleich.

const W_A := [["Seelen", "Soul"], ["Blut", "Blood"], ["Gold", "Gold"], ["Sturm", "Storm"], ["Frost", "Frost"],
	["Schatten", "Shadow"], ["Gier", "Greed"], ["Grab", "Grave"], ["Glut", "Ember"], ["Stern", "Star"],
	["Donner", "Thunder"], ["Knochen", "Bone"], ["Nacht", "Night"], ["Rost", "Rust"], ["Mond", "Moon"],
	["Drachen", "Dragon"], ["Ketten", "Chain"], ["Gift", "Venom"], ["Asche", "Ash"], ["Sonnen", "Sun"]]
const W_B := [["fresser", "eater"], ["durst", "thirst"], ["sänger", "singer"], ["brecher", "breaker"], ["biss", "bite"],
	["zorn", "wrath"], ["ruf", "call"], ["hauch", "breath"], ["splitter", "shard"], ["wächter", "warden"],
	["fänger", "catcher"], ["flüsterer", "whisper"], ["dorn", "thorn"], ["schwur", "oath"], ["fluch", "curse"],
	["funke", "spark"], ["schlag", "strike"], ["glanz", "gleam"]]

## Affixe: Wert je Seltenheit (Selten, Episch, Legendär)
const AFFIXES := {
	"atk": {"v": [0.08, 0.12, 0.16], "key": "AFX_ATK"},
	"hp": {"v": [0.10, 0.15, 0.20], "key": "AFX_HP"},
	"crit": {"v": [0.06, 0.09, 0.12], "key": "AFX_CRIT"},
	"leech": {"v": [0.05, 0.08, 0.12], "key": "AFX_LEECH"},
	"guard": {"v": [0.08, 0.12, 0.16], "key": "AFX_GUARD"},
	"gold": {"v": [0.06, 0.09, 0.12], "key": "AFX_GOLD"},
	"xp": {"v": [0.10, 0.15, 0.20], "key": "AFX_XP"},
}
const MIN_RARITY := 2

static func de() -> bool:
	return TranslationServer.get_locale().begins_with("de")

## Weist einer Waffe einen Samen zu, wenn sie selten genug ist.
static func ensure(w: Dictionary, r: RandomNumberGenerator = null) -> void:
	if int(w.get("rarity", 0)) < MIN_RARITY or w.has("gen"):
		return
	w["gen"] = (r.randi() % 1000000) if r else absi(hash("w" + str(w.get("uid", 0)))) % 1000000

static func is_unique(w: Dictionary) -> bool:
	return w.has("gen") and int(w.get("rarity", 0)) >= MIN_RARITY

static func _rng(w: Dictionary) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("wpn" + str(int(w["gen"])))
	return r

## Beiname, z. B. „Seelenfresser“
static func epithet(w: Dictionary) -> String:
	if not is_unique(w):
		return ""
	var r := _rng(w)
	var a: Array = W_A[r.randi_range(0, W_A.size() - 1)]
	var b: Array = W_B[r.randi_range(0, W_B.size() - 1)]
	return (a[0] + b[0]) if de() else (a[1] + b[1])

## Waffenname mit Beinamen: Schwert »Seelenfresser«
static func title(w: Dictionary) -> String:
	var t := TranslationServer.translate(Defs.WEAPON_TYPES[w["type"]]["name"])
	var e := epithet(w)
	return t + " »" + e + "«" if e != "" else t

## Affixe: [[id, wert], …] – Legendär hat zwei.
static func affixes(w: Dictionary) -> Array:
	if not is_unique(w):
		return []
	var r := _rng(w)
	r.randi()
	r.randi()   # gleiche Reihenfolge wie beim Namen überspringen
	var keys := AFFIXES.keys()
	var tier := clampi(int(w["rarity"]) - MIN_RARITY, 0, 2)
	var n := 2 if int(w["rarity"]) >= 4 else 1
	var out: Array = []
	var used := {}
	while out.size() < n:
		var k: String = keys[r.randi_range(0, keys.size() - 1)]
		if used.has(k):
			continue
		used[k] = true
		out.append([k, float(AFFIXES[k]["v"][tier])])
	return out

static func bonus(w: Dictionary, id: String) -> float:
	var t := 0.0
	for a in affixes(w):
		if a[0] == id:
			t += float(a[1])
	return t

## Lesbare Zeile: „+12 % Angriff · 8 % Lebensraub“
static func affix_text(w: Dictionary) -> String:
	var parts: Array = []
	for a in affixes(w):
		parts.append(TranslationServer.translate(AFFIXES[a[0]]["key"]) % int(round(float(a[1]) * 100.0)))
	return " · ".join(parts)

# --- Heldennamen ------------------------------------------------------------------------
const FIRST := ["Bor", "Kal", "Mira", "Ten", "Ul", "Fen", "Rag", "Is", "Dor", "Vel", "Gra", "Sel", "Ash", "Nim", "Tor", "Yra",
	"Bryn", "Cass", "Dagna", "Eik", "Frey", "Gunn", "Hild", "Ivo", "Jor", "Kira", "Lio", "Maev", "Nox", "Odo", "Pia", "Quill",
	"Runa", "Sig", "Tamsin", "Ulf", "Vara", "Wido", "Xan", "Ylva", "Zora"]
const SUR_A := [["Eisen", "Iron"], ["Sturm", "Storm"], ["Blut", "Blood"], ["Gold", "Gold"], ["Schatten", "Shadow"],
	["Frost", "Frost"], ["Grab", "Grave"], ["Aschen", "Ash"], ["Stern", "Star"], ["Donner", "Thunder"], ["Wolfs", "Wolf"],
	["Raben", "Raven"], ["Glut", "Ember"], ["Stein", "Stone"], ["Nebel", "Mist"], ["Knochen", "Bone"], ["Silber", "Silver"],
	["Dorn", "Thorn"], ["Flammen", "Flame"], ["Eichen", "Oak"]]
const SUR_B := [["faust", "fist"], ["herz", "heart"], ["klinge", "blade"], ["auge", "eye"], ["zahn", "fang"],
	["schwur", "oath"], ["bart", "beard"], ["hand", "hand"], ["schild", "shield"], ["brecher", "breaker"], ["sang", "song"],
	["feder", "feather"], ["dorn", "thorn"], ["mantel", "cloak"], ["horn", "horn"], ["kralle", "claw"], ["wind", "wind"]]
const ACCENTS := ["ef7d57", "41a6f6", "a7f070", "ffcd75", "b13e53", "73eff7", "94b0c2", "b06cd6", "38b764", "f4a4c0",
	"e0b060", "6f88a2", "d65a2a", "5dd6b0"]

## Zufälliger Heldenname als Teile: {"first", "sur": [a, b]}
static func roll_name(r: RandomNumberGenerator) -> Dictionary:
	return {"first": FIRST[r.randi_range(0, FIRST.size() - 1)], "sur": [r.randi_range(0, SUR_A.size() - 1), r.randi_range(0, SUR_B.size() - 1)]}

static func full_name(first: String, sur: Array, german: bool) -> String:
	var a: Array = SUR_A[int(sur[0]) % SUR_A.size()]
	var b: Array = SUR_B[int(sur[1]) % SUR_B.size()]
	return "%s %s" % [first, (a[0] + b[0]) if german else (a[1] + b[1])]

## Namen als Übersetzungsschlüssel hinterlegen und den Schlüssel zurückgeben.
static func name_key(key: String, first: String, sur: Array) -> String:
	var ml := Engine.get_main_loop()
	if ml:
		var i18n = (ml as SceneTree).root.get_node_or_null("I18n")
		if i18n and i18n.has_method("add_runtime"):
			i18n.add_runtime(key, full_name(first, sur, true), full_name(first, sur, false))
			return key
	return full_name(first, sur, true)
