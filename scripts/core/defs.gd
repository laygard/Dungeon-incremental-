class_name Defs
extends RefCounted
## Statische Spieldaten: Klassen, Helden, Waffen, Fähigkeiten, Gegner, Dungeons.
## Balancing-Werte sind hier gesammelt, damit man ohne Logik-Änderungen tunen kann.

# --- Farben (Comic-Noir-Palette) ---------------------------------------------
const INK := Color(0.0, 0.0, 0.0)
const BONE := Color(0.91, 0.89, 0.82)

# --- Seltenheiten --------------------------------------------------------------
const RARITY_MULT := [1.0, 1.35, 1.8, 2.5, 3.5]
const RARITY_KEYS := ["RAR_0", "RAR_1", "RAR_2", "RAR_3", "RAR_4"]
const RARITY_COLORS := [
	Color(0.62, 0.62, 0.62),
	Color(0.31, 0.56, 0.84),
	Color(0.64, 0.36, 0.84),
	Color(0.88, 0.65, 0.15),
	Color(0.88, 0.25, 0.25),
]
const RARITY_WEIGHTS := [60.0, 28.0, 10.0, 2.0, 0.0]

# --- Klassen -------------------------------------------------------------------
const CLASSES := {
	"warrior": {"name": "CL_WARRIOR", "hp": 60.0, "atk": 8.0, "abilities": ["slash", "bulwark"], "weapon": "sword", "shape": "warrior"},
	"rogue": {"name": "CL_ROGUE", "hp": 40.0, "atk": 10.0, "abilities": ["stab", "pickpocket"], "weapon": "daggers", "shape": "rogue"},
	"mage": {"name": "CL_MAGE", "hp": 34.0, "atk": 11.0, "abilities": ["firebolt", "frost_nova"], "weapon": "staff", "shape": "mage"},
	"gambler": {"name": "CL_GAMBLER", "hp": 38.0, "atk": 9.0, "abilities": ["coin_shot", "lucky_potion"], "weapon": "dice", "shape": "gambler"},
	"cleric": {"name": "CL_CLERIC", "hp": 46.0, "atk": 7.0, "abilities": ["smite", "prayer"], "weapon": "mace", "shape": "cleric"},
	"ranger": {"name": "CL_RANGER", "hp": 38.0, "atk": 10.0, "abilities": ["aimed_shot", "mark"], "weapon": "bow", "shape": "ranger"},
	"berserker": {"name": "CL_BERSERKER", "hp": 58.0, "atk": 10.0, "abilities": ["rage_strike", "blood_frenzy"], "weapon": "greataxe", "shape": "berserker"},
}

const HEROES := [
	{"id": "brakka", "name": "HERO_BRAKKA", "class": "warrior", "slot": 0, "accent": Color(0.75, 0.20, 0.18)},
	{"id": "finn", "name": "HERO_FINN", "class": "rogue", "slot": 1, "accent": Color(0.55, 0.80, 0.35)},
	{"id": "mirabell", "name": "HERO_MIRABELL", "class": "mage", "slot": 2, "accent": Color(0.95, 0.50, 0.15)},
	{"id": "lou", "name": "HERO_LOU", "class": "gambler", "slot": 3, "accent": Color(0.90, 0.72, 0.20)},
	{"id": "sera", "name": "HERO_SERA", "class": "cleric", "slot": 3, "accent": Color(0.95, 0.90, 0.55)},
	{"id": "vex", "name": "HERO_VEX", "class": "ranger", "slot": 2, "accent": Color(0.35, 0.75, 0.70), "unlock": 0},
	{"id": "grom", "name": "HERO_GROM", "class": "berserker", "slot": 0, "accent": Color(0.85, 0.30, 0.10), "unlock": 1},
]
## unlock = Index des Dungeons, dessen Boss besiegt sein muss (fehlt = von Anfang an)
const START_PARTY := ["brakka", "finn", "mirabell", "lou"]

# --- Waffentypen (jede Waffe bringt 2 Fähigkeiten mit) --------------------------
const WEAPON_TYPES := {
	"sword": {"name": "WT_SWORD", "abilities": ["shield_bash", "cleave"]},
	"daggers": {"name": "WT_DAGGERS", "abilities": ["throw_knife", "poison_blade"]},
	"staff": {"name": "WT_STAFF", "abilities": ["fireball", "arcane_shield"]},
	"dice": {"name": "WT_DICE", "abilities": ["loaded_dice", "double_or_nothing"]},
	"mace": {"name": "WT_MACE", "abilities": ["holy_light", "sanctuary"]},
	"bow": {"name": "WT_BOW", "abilities": ["volley", "snare"]},
	"greataxe": {"name": "WT_GREATAXE", "abilities": ["whirlwind", "execute"]},
}

# --- Fähigkeiten -----------------------------------------------------------------
# range:  melee = nur aus vorderer Reihe, trifft vordere Gegner zuerst; ranged = überall
# target: enemy | ally | self | all_enemies | front_enemies | all_allies
# fx:     Liste von Effekten; m = Multiplikator auf ATK
const ABILITIES := {
	"slash": {"name": "AB_SLASH", "cost": 1, "cd": 0, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.0}]},
	"bulwark": {"name": "AB_BULWARK", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.7}]},
	"shield_bash": {"name": "AB_SHIELD_BASH", "cost": 1, "cd": 1, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.6}, {"t": "self_block", "m": 0.8}, {"t": "self_taunt", "n": 1}]},
	"cleave": {"name": "AB_CLEAVE", "cost": 2, "cd": 1, "range": "melee", "target": "front_enemies",
		"fx": [{"t": "dmg", "m": 0.9}]},

	"stab": {"name": "AB_STAB", "cost": 1, "cd": 0, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.9, "crit": 0.3}]},
	"pickpocket": {"name": "AB_PICKPOCKET", "cost": 1, "cd": 2, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.5}, {"t": "steal", "m": 0.3}]},
	"throw_knife": {"name": "AB_THROW_KNIFE", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.7}, {"t": "status", "s": "vuln", "n": 2}]},
	"poison_blade": {"name": "AB_POISON_BLADE", "cost": 2, "cd": 1, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.6}, {"t": "poison", "m": 0.5}]},

	"firebolt": {"name": "AB_FIREBOLT", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.9}, {"t": "burn", "m": 0.4, "n": 2}]},
	"frost_nova": {"name": "AB_FROST_NOVA", "cost": 2, "cd": 2, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.5}, {"t": "status", "s": "weak", "n": 1}]},
	"fireball": {"name": "AB_FIREBALL", "cost": 3, "cd": 3, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 1.0}, {"t": "burn", "m": 0.4, "n": 2}]},
	"arcane_shield": {"name": "AB_ARCANE_SHIELD", "cost": 1, "cd": 0, "range": "ranged", "target": "ally",
		"fx": [{"t": "block", "m": 0.9}]},

	"coin_shot": {"name": "AB_COIN_SHOT", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.8, "coin": true}]},
	"lucky_potion": {"name": "AB_LUCKY_POTION", "cost": 1, "cd": 1, "range": "ranged", "target": "ally",
		"fx": [{"t": "heal", "m": 1.0, "rand": true}]},
	"loaded_dice": {"name": "AB_LOADED_DICE", "cost": 2, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dice_dmg", "m": 0.4}]},
	"double_or_nothing": {"name": "AB_DOUBLE_OR_NOTHING", "cost": 0, "cd": 3, "range": "ranged", "target": "self",
		"fx": [{"t": "energy_gamble"}]},

	"smite": {"name": "AB_SMITE", "cost": 1, "cd": 0, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.8}, {"t": "heal_lowest", "m": 0.5}]},
	"prayer": {"name": "AB_PRAYER", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "heal", "m": 0.8}]},
	"holy_light": {"name": "AB_HOLY_LIGHT", "cost": 1, "cd": 1, "range": "ranged", "target": "ally",
		"fx": [{"t": "heal", "m": 1.5}, {"t": "cleanse"}]},
	"sanctuary": {"name": "AB_SANCTUARY", "cost": 2, "cd": 3, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.6}, {"t": "cleanse"}]},

	"aimed_shot": {"name": "AB_AIMED_SHOT", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.0, "marked": 0.5}]},
	"mark": {"name": "AB_MARK", "cost": 1, "cd": 1, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.4}, {"t": "status", "s": "vuln", "n": 2}]},
	"volley": {"name": "AB_VOLLEY", "cost": 2, "cd": 1, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.6}]},
	"snare": {"name": "AB_SNARE", "cost": 2, "cd": 3, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.3}, {"t": "status", "s": "stun", "n": 1}]},

	"rage_strike": {"name": "AB_RAGE_STRIKE", "cost": 1, "cd": 0, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.0, "rage": 1.5}]},
	"blood_frenzy": {"name": "AB_BLOOD_FRENZY", "cost": 0, "cd": 2, "range": "melee", "target": "self",
		"fx": [{"t": "blood_energy", "m": 0.12}]},
	"whirlwind": {"name": "AB_WHIRLWIND", "cost": 2, "cd": 1, "range": "melee", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.75, "rage": 1.0}]},
	"execute": {"name": "AB_EXECUTE", "cost": 1, "cd": 1, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.7, "execute": 3.0}]},
}

# --- Gegner ----------------------------------------------------------------------
# pattern: Absichten, die reihum ausgeführt werden: [typ, wert]
const ENEMIES := {
	# Dungeon 1 – Aschekrypta
	"skeleton": {"name": "EN_SKELETON", "hp": 18.0, "atk": 5.0, "row": "front", "shape": "skeleton", "revive": true,
		"pattern": [["attack", 1.0], ["attack", 1.0], ["block", 1.2]]},
	"ghoul": {"name": "EN_GHOUL", "hp": 28.0, "atk": 6.0, "row": "front", "shape": "ghoul",
		"pattern": [["attack", 1.2], ["weak", 1], ["attack", 1.0]]},
	"bone_hound": {"name": "EN_BONE_HOUND", "hp": 14.0, "atk": 7.0, "row": "front", "shape": "hound",
		"pattern": [["attack", 1.0], ["attack", 1.3]]},
	"cultist": {"name": "EN_CULTIST", "hp": 16.0, "atk": 5.0, "row": "back", "shape": "cultist",
		"pattern": [["attack_all", 0.5], ["guard_all", 0.8], ["burn", 0.6]]},
	"ash_lord": {"name": "EN_ASH_LORD", "hp": 170.0, "atk": 8.0, "row": "front", "shape": "boss_crown", "boss": true,
		"pattern": [["attack", 1.3], ["burn_all", 0.5], ["attack_all", 0.7], ["block", 2.0]]},
	# Dungeon 2 – Rattenkönigs Unterstadt
	"rat": {"name": "EN_RAT", "hp": 10.0, "atk": 4.0, "row": "front", "shape": "rat",
		"pattern": [["attack", 1.0], ["poison", 0.6]]},
	"ratman": {"name": "EN_RATMAN", "hp": 24.0, "atk": 7.0, "row": "front", "shape": "ratman",
		"pattern": [["attack", 1.1], ["poison", 0.8], ["attack", 1.0]]},
	"slime": {"name": "EN_SLIME", "hp": 36.0, "atk": 5.0, "row": "front", "shape": "slime",
		"pattern": [["block", 1.5], ["attack", 1.5]]},
	"plague_doc": {"name": "EN_PLAGUE_DOC", "hp": 20.0, "atk": 5.0, "row": "back", "shape": "plague",
		"pattern": [["poison_all", 0.4], ["heal_allies", 1.5], ["attack", 0.9]]},
	"rat_king": {"name": "EN_RAT_KING", "hp": 280.0, "atk": 10.0, "row": "front", "shape": "boss_rat", "boss": true,
		"pattern": [["poison_all", 0.5], ["attack", 1.5], ["attack_all", 0.8], ["block", 2.0]]},
}

# --- Dungeons ----------------------------------------------------------------------
const DUNGEONS := [
	{"id": "crypt", "name": "DG_CRYPT", "desc": "DG_CRYPT_D", "floors": 10, "playable": true,
		"accent": Color(0.75, 0.14, 0.17),
		"front": ["skeleton", "ghoul", "bone_hound"], "back": ["cultist"],
		"boss": "ash_lord", "boss_adds": ["skeleton", "skeleton", "cultist"]},
	{"id": "sewer", "name": "DG_SEWER", "desc": "DG_SEWER_D", "floors": 12, "playable": true,
		"accent": Color(0.44, 0.66, 0.23),
		"front": ["rat", "ratman", "slime", "rat"], "back": ["plague_doc"],
		"boss": "rat_king", "boss_adds": ["rat", "rat", "plague_doc"]},
	{"id": "cathedral", "name": "DG_CATHEDRAL", "desc": "DG_SOON", "floors": 12, "playable": false, "accent": Color(0.25, 0.55, 0.75)},
	{"id": "mines", "name": "DG_MINES", "desc": "DG_SOON", "floors": 14, "playable": false, "accent": Color(0.95, 0.45, 0.10)},
	{"id": "market", "name": "DG_MARKET", "desc": "DG_SOON", "floors": 14, "playable": false, "accent": Color(0.60, 0.25, 0.70)},
	{"id": "mirror", "name": "DG_MIRROR", "desc": "DG_SOON", "floors": 15, "playable": false, "accent": Color(0.70, 0.75, 0.80)},
	{"id": "maw", "name": "DG_MAW", "desc": "DG_SOON", "floors": 15, "playable": false, "accent": Color(0.85, 0.65, 0.15)},
]

# --- Talente (Seelen-Altar) ---------------------------------------------------------
const TALENTS := {
	"hp": {"name": "TL_HP", "desc": "TL_HP_D", "base": 3.0, "growth": 1.6, "max": 50},
	"atk": {"name": "TL_ATK", "desc": "TL_ATK_D", "base": 3.0, "growth": 1.6, "max": 50},
	"gold": {"name": "TL_GOLD", "desc": "TL_GOLD_D", "base": 4.0, "growth": 1.7, "max": 50},
	"dice": {"name": "TL_DICE", "desc": "TL_DICE_D", "base": 12.0, "growth": 3.0, "max": 2},
	"energy": {"name": "TL_ENERGY", "desc": "TL_ENERGY_D", "base": 60.0, "growth": 1.0, "max": 1},
}

# --- Expeditionen ---------------------------------------------------------------------
const EXPEDITIONS := {
	"scout": {"name": "EX_SCOUT", "minutes": 30.0, "mult": 1.0, "weapon": 0.05, "souls": 0.0},
	"raid": {"name": "EX_RAID", "minutes": 120.0, "mult": 4.5, "weapon": 0.20, "souls": 1.0},
	"delve": {"name": "EX_DELVE", "minutes": 480.0, "mult": 16.0, "weapon": 0.55, "souls": 3.0},
}

# --- Formeln -------------------------------------------------------------------------
const DEBT_BASE := 66666.0
const ENEMY_HP_BASE := 1.7      # globaler Faktor auf Gegner-LP
const ENEMY_ATK_BASE := 1.15    # globaler Faktor auf Gegner-Angriff
const ENEMY_HP_GROWTH := 1.19   # pro Etage
const ENEMY_ATK_GROWTH := 1.12  # pro Etage
const HERO_LEVEL_GROWTH := 1.07

static func enemy_hp_mult(dungeon: int, depth: int, floors: int) -> float:
	var m := ENEMY_HP_BASE * pow(ENEMY_HP_GROWTH, depth - 1) * pow(4.0, dungeon)
	if depth > floors:
		m *= pow(1.10, depth - floors)
	return m

static func enemy_atk_mult(dungeon: int, depth: int, floors: int) -> float:
	var m := ENEMY_ATK_BASE * pow(ENEMY_ATK_GROWTH, depth - 1) * pow(2.6, dungeon)
	if depth > floors:
		m *= pow(1.08, depth - floors)
	return m

static func floor_gold(dungeon: int, depth: int) -> float:
	return 10.0 * pow(1.15, depth - 1) * pow(3.5, dungeon)

static func fight_xp(dungeon: int, depth: int) -> float:
	return 20.0 * pow(1.12, depth - 1) * pow(3.0, dungeon)

static func xp_needed(level: int) -> float:
	return 40.0 * pow(1.18, level - 1)

static func weapon_mult(w: Dictionary) -> float:
	var r: int = int(w.get("rarity", 0))
	var lvl: int = int(w.get("level", 1))
	var plus: int = int(w.get("plus", 0))
	return RARITY_MULT[r] * pow(1.08, lvl - 1) * (1.0 + 0.10 * plus)

static func weapon_level_cost(w: Dictionary) -> float:
	return 25.0 * pow(1.12, int(w.get("level", 1)) - 1) * (1.0 + 0.5 * int(w.get("rarity", 0)))

static func upgrade_cost(w: Dictionary) -> float:
	return 60.0 * pow(1.9, int(w.get("plus", 0))) * (1.0 + 0.5 * int(w.get("rarity", 0)))

static func upgrade_chance(plus: int) -> float:
	# 100 % bis +6, danach je Stufe −8 %
	if plus < 6:
		return 1.0
	return maxf(0.2, 1.0 - 0.08 * (plus - 5))

static func souls_for(dungeon: int, depth: int) -> float:
	if depth <= 1:
		return 0.0
	return floor(pow(depth, 1.3) / 3.0 * (1.0 + 0.75 * dungeon)) + 1.0

static func talent_cost(id: String, level: int) -> float:
	var t: Dictionary = TALENTS[id]
	return ceil(float(t["base"]) * pow(float(t["growth"]), level))

static func class_of(hero_id: String) -> String:
	for h in HEROES:
		if h["id"] == hero_id:
			return h["class"]
	return ""

static func hero_def(hero_id: String) -> Dictionary:
	for h in HEROES:
		if h["id"] == hero_id:
			return h
	return {}

static func playable_dungeons() -> int:
	var n := 0
	for d in DUNGEONS:
		if d["playable"]:
			n += 1
	return n
