class_name BossGen
## Boss-Generator: baut aus Gestalt, Name, Kampfstil, Eigenart und Farbe einen Boss.
## Derselbe Schlüssel ergibt immer denselben Boss (z. B. je Kapitel der Hauptgruft).
## IDs: "gen_<zahl>" – Defs.enemy_def() löst sie hierüber auf.

## Gestalt (Sprite) + Grundname DE/EN
const BASES := [
	["boss_crown", "Aschenkönig", "Ash King"], ["boss_rat", "Rattenfürst", "Rat Prince"],
	["boss_ice", "Frostmatriarchin", "Frost Matriarch"], ["boss_wyrm", "Glutwurm", "Ember Wyrm"],
	["boss_spider", "Netzmutter", "Web Mother"], ["boss_abbess", "Flutäbtissin", "Flood Abbess"],
	["boss_smith", "Schlackenschmied", "Slag Smith"], ["boss_fence", "Hehlerbaron", "Fence Baron"],
	["boss_mirror", "Scherbenprinz", "Shard Prince"], ["boss_maw", "Schlundgott", "Maw God"],
	["boss_seal", "Kettenhüter", "Chain Keeper"], ["mb_bone_colossus", "Knochenkoloss", "Bone Colossus"],
	["mb_grave_bride", "Grabesbraut", "Grave Bride"], ["mb_lich", "Lich", "Lich"],
	["mb_plague_mother", "Pestmutter", "Plague Mother"], ["mb_sludge_titan", "Schlammtitan", "Sludge Titan"],
	["mb_croc_king", "Kaimankönig", "Caiman King"], ["mb_bishop", "Bischof", "Bishop"],
	["mb_bell_golem", "Glockengolem", "Bell Golem"], ["mb_siren", "Sirene", "Siren"],
	["mb_drill", "Bohrkoloss", "Drill Colossus"], ["mb_slag_queen", "Schlackenkönigin", "Slag Queen"],
	["mb_deep_wurm", "Tiefenwurm", "Deep Wurm"], ["mb_auctioneer", "Auktionator", "Auctioneer"],
	["mb_masked_duke", "Maskenherzog", "Masked Duke"], ["mb_smuggler", "Schmugglerkönigin", "Smuggler Queen"],
	["mb_shattered_king", "Splitterkönig", "Splinter King"], ["mb_void_twin", "Leerzwilling", "Void Twin"],
	["mb_prism_dragon", "Prismadrache", "Prism Dragon"], ["mb_gold_hydra", "Goldhydra", "Gold Hydra"],
	["mb_hunger_saint", "Hungerheiliger", "Hunger Saint"], ["mb_vorrax_shade", "Schattenfürst", "Shadow Lord"],
]
## Herkunft (passt zu jedem Geschlecht): „Knochenkoloss der Ewigen Nacht“
const ORIGINS := [
	["der Ewigen Nacht", "of the Endless Night"], ["des Siebten Siegels", "of the Seventh Seal"],
	["der Hungernden Tiefe", "of the Hungering Deep"], ["der Vergessenen Gruft", "of the Forgotten Crypt"],
	["des Blutmonds", "of the Blood Moon"], ["der Tausend Schulden", "of a Thousand Debts"],
	["der Gebrochenen Krone", "of the Broken Crown"], ["des Schwarzen Goldes", "of Black Gold"],
	["der Letzten Glocke", "of the Last Bell"], ["der Stillen Flut", "of the Silent Flood"],
	["des Ewigen Feuers", "of Eternal Fire"], ["der Gierigen Hand", "of the Greedy Hand"],
	["der Zerbrochenen Spiegel", "of Shattered Mirrors"], ["des Tiefen Frosts", "of the Deep Frost"],
	["der Verlorenen Seelen", "of Lost Souls"], ["des Rostigen Throns", "of the Rusted Throne"],
	["der Gierschlucht", "of Greed Gorge"], ["des Vorrax", "of Vorrax"],
	["der Knochenhallen", "of the Bone Halls"], ["der Letzten Münze", "of the Last Coin"],
]
## Kampfstile: Absichten in Phase 1 und (ab halbem Leben) Phase 2
const STYLES := {
	"brute": {"de": "Zermalmer", "p1": [["attack", 1.5], ["block", 1.4], ["attack_all", 0.8], ["stun", 1]],
		"p2": [["attack", 1.9], ["execute", 1.6], ["enrage", 0.15]]},
	"caster": {"de": "Hexer", "p1": [["burn_all", 0.5], ["vuln", 2], ["attack_all", 0.8], ["guard_all", 1.2]],
		"p2": [["attack_all", 1.1], ["burn_all", 0.7], ["execute", 1.4]]},
	"vampire": {"de": "Blutsauger", "p1": [["drain", 1.3], ["weak", 2], ["drain", 1.1], ["attack_all", 0.7]],
		"p2": [["drain", 1.6], ["execute", 1.5], ["drain", 1.4]]},
	"warden": {"de": "Wächter", "p1": [["guard_all", 1.5], ["stun", 1], ["attack", 1.5], ["heal_allies", 1.2]],
		"p2": [["attack_all", 1.0], ["stun", 1], ["attack", 1.8], ["guard_all", 1.2]]},
	"plague": {"de": "Seuchenbringer", "p1": [["poison_all", 0.5], ["attack", 1.3], ["weak", 2], ["heal_allies", 1.0]],
		"p2": [["poison_all", 0.7], ["attack_all", 1.0], ["execute", 1.4]]},
	"thief": {"de": "Raffzahn", "p1": [["rob_all", 0.5], ["attack", 1.4], ["vuln", 2], ["attack_all", 0.8]],
		"p2": [["rob_all", 0.6], ["execute", 1.6], ["attack_all", 1.0]]},
	"glutton": {"de": "Vielfraß", "p1": [["devour", 0.12], ["attack_all", 0.9], ["attack", 1.5]],
		"p2": [["devour", 0.15], ["attack_all", 1.1], ["execute", 1.5]]},
}
## Eigenarten
const AFFIXES := ["none", "reflect", "explode", "loot", "tough", "fierce"]
const TINTS := ["b13e53", "ef7d57", "ffcd75", "a7f070", "38b764", "41a6f6", "73eff7", "b06cd6", "5d275d", "f4f4f4"]

static var _cache := {}

static func id_for(key: int) -> String:
	return "gen_%d" % key

static func is_gen(id: String) -> bool:
	return id.begins_with("gen_")

## Boss-Definition (gleiches Format wie Defs.ENEMIES) für einen Schlüssel.
static func make(key: int) -> Dictionary:
	if _cache.has(key):
		return _cache[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash("boss" + str(key))
	var base: Array = BASES[r.randi_range(0, BASES.size() - 1)]
	var origin: Array = ORIGINS[r.randi_range(0, ORIGINS.size() - 1)]
	var skeys := STYLES.keys()
	var style: String = skeys[r.randi_range(0, skeys.size() - 1)]
	var sd: Dictionary = STYLES[style]
	var affix: String = AFFIXES[r.randi_range(0, AFFIXES.size() - 1)]
	var p1: Array = (sd["p1"] as Array).duplicate()
	var p2: Array = (sd["p2"] as Array).duplicate()
	# leicht durchmischen, damit gleiche Stile sich nicht gleich anfühlen
	for i in range(p1.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = p1[i]
		p1[i] = p1[j]
		p1[j] = t
	var d := {
		"name": "GEN_BOSS_%d" % key, "shape": base[0], "row": "front", "boss": true,
		"hp": snappedf(r.randf_range(300.0, 400.0), 10.0), "atk": snappedf(r.randf_range(10.0, 12.5), 0.5),
		"pattern": p1, "pattern2": p2, "style": style, "affix": affix,
		"tint": Color(TINTS[r.randi_range(0, TINTS.size() - 1)]),
	}
	match affix:
		"reflect":
			d["reflect"] = 0.15
		"explode":
			d["explode"] = 1.5
		"loot":
			d["loot"] = 6.0
		"tough":
			d["hp"] = float(d["hp"]) * 1.3
		"fierce":
			d["atk"] = float(d["atk"]) * 1.2
	# Name in beiden Sprachen hinterlegen
	var de := "%s %s" % [base[1], origin[0]]
	var en := "%s %s" % [base[2], origin[1]]
	_register(d["name"], de, en)
	_register("GEN_STYLE_%d" % key, tr_style(style, true), tr_style(style, false))
	_cache[key] = d
	return d

static func tr_style(style: String, de: bool) -> String:
	if de:
		return String(STYLES[style]["de"])
	return {"brute": "Crusher", "caster": "Hexer", "vampire": "Bloodsucker", "warden": "Warden",
		"plague": "Plaguebringer", "thief": "Grabber", "glutton": "Glutton"}[style]

static func _register(key: String, de: String, en: String) -> void:
	var ml := Engine.get_main_loop()
	if ml == null:
		return
	var i18n = (ml as SceneTree).root.get_node_or_null("I18n")
	if i18n and i18n.has_method("add_runtime"):
		i18n.add_runtime(key, de, en)
