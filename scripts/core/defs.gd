class_name Defs
extends RefCounted
## Statische Spieldaten: Klassen, Helden, Waffen, Fähigkeiten, Gegner, Dungeons.
## Balancing-Werte sind hier gesammelt, damit man ohne Logik-Änderungen tunen kann.

# --- Farben (Comic-Noir-Palette) ---------------------------------------------
const INK := Color(0.0, 0.0, 0.0)
const BONE := Color(0.91, 0.89, 0.82)

# --- Seltenheiten --------------------------------------------------------------
const RARITY_MULT := [1.0, 1.45, 2.1, 3.0, 4.4]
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
	# Nur über Heldenaufträge der Gilde zu bekommen:
	"paladin": {"name": "CL_PALADIN", "hp": 56.0, "atk": 8.0, "abilities": ["judgement", "aegis"], "weapon": "hammer", "shape": "paladin"},
	"necro": {"name": "CL_NECRO", "hp": 32.0, "atk": 11.5, "abilities": ["soul_drain", "curse"], "weapon": "tome", "shape": "necro"},
	"monk": {"name": "CL_MONK", "hp": 48.0, "atk": 9.5, "abilities": ["flurry", "meditate"], "weapon": "quarterstaff", "shape": "monk"},
	"bard": {"name": "CL_BARD", "hp": 38.0, "atk": 8.5, "abilities": ["dissonance", "ballad"], "weapon": "lute", "shape": "bard"},
	"druid": {"name": "CL_DRUID", "hp": 46.0, "atk": 9.0, "abilities": ["thorn_lash", "regrowth"], "weapon": "sickle", "shape": "druid"},
	"hunter": {"name": "CL_HUNTER", "hp": 44.0, "atk": 10.5, "abilities": ["silver_bolt", "witch_brand"], "weapon": "crossbow", "shape": "hunter"},
	"shaman": {"name": "CL_SHAMAN", "hp": 42.0, "atk": 9.0, "abilities": ["spirit_bolt", "storm_call"], "weapon": "totem", "shape": "shaman"},
	"dancer": {"name": "CL_DANCER", "hp": 44.0, "atk": 10.0, "abilities": ["dance_strike", "evade"], "weapon": "glaive", "shape": "dancer"},
}

const HEROES := [
	{"id": "brakka", "name": "HERO_BRAKKA", "class": "warrior", "slot": 0, "accent": Color(0.75, 0.20, 0.18)},
	{"id": "finn", "name": "HERO_FINN", "class": "rogue", "slot": 1, "accent": Color(0.55, 0.80, 0.35), "price": 120.0},
	{"id": "mirabell", "name": "HERO_MIRABELL", "class": "mage", "slot": 2, "accent": Color(0.95, 0.50, 0.15), "price": 350.0},
	{"id": "lou", "name": "HERO_LOU", "class": "gambler", "slot": 3, "accent": Color(0.90, 0.72, 0.20), "price": 800.0},
	{"id": "sera", "name": "HERO_SERA", "class": "cleric", "slot": 3, "accent": Color(0.95, 0.90, 0.55), "price": 1600.0},
	{"id": "vex", "name": "HERO_VEX", "class": "ranger", "slot": 2, "accent": Color(0.35, 0.75, 0.70), "unlock": 0},
	{"id": "grom", "name": "HERO_GROM", "class": "berserker", "slot": 0, "accent": Color(0.85, 0.30, 0.10), "unlock": 1},
	{"id": "elowen", "name": "HERO_ELOWEN", "class": "druid", "slot": 2, "accent": Color(0.40, 0.70, 0.30), "unlock": 2},
	{"id": "kaspar", "name": "HERO_KASPAR", "class": "hunter", "slot": 2, "accent": Color(0.60, 0.20, 0.25), "unlock": 3},
	{"id": "yara", "name": "HERO_YARA", "class": "shaman", "slot": 3, "accent": Color(0.25, 0.60, 0.75), "unlock": 4},
	{"id": "liora", "name": "HERO_LIORA", "class": "dancer", "slot": 1, "accent": Color(0.75, 0.25, 0.55), "unlock": 5},
]
## unlock = Index des Dungeons, dessen Boss besiegt sein muss; price = in der Taverne anheuern.
## Man startet allein mit Brakka und baut die Gruppe nach und nach auf.
const START_PARTY := ["brakka"]
const CLASSIC_PARTY := ["brakka", "finn", "mirabell", "lou"]

# --- Waffentypen (jede Waffe bringt 2 Fähigkeiten mit) --------------------------
const WEAPON_TYPES := {
	"sword": {"name": "WT_SWORD", "abilities": ["shield_bash", "cleave"]},
	"daggers": {"name": "WT_DAGGERS", "abilities": ["throw_knife", "poison_blade"]},
	"staff": {"name": "WT_STAFF", "abilities": ["fireball", "arcane_shield"]},
	"dice": {"name": "WT_DICE", "abilities": ["loaded_dice", "double_or_nothing"]},
	"mace": {"name": "WT_MACE", "abilities": ["holy_light", "sanctuary"]},
	"bow": {"name": "WT_BOW", "abilities": ["volley", "snare"]},
	"greataxe": {"name": "WT_GREATAXE", "abilities": ["whirlwind", "execute"]},
	"hammer": {"name": "WT_HAMMER", "abilities": ["hammer_slam", "divine_shield"]},
	"tome": {"name": "WT_TOME", "abilities": ["plague_cloud", "bone_wall"]},
	"quarterstaff": {"name": "WT_QUARTERSTAFF", "abilities": ["sweep", "ki_strike"]},
	"lute": {"name": "WT_LUTE", "abilities": ["anthem", "lullaby"]},
	"sickle": {"name": "WT_SICKLE", "abilities": ["vine_snare", "barkskin"]},
	"crossbow": {"name": "WT_CROSSBOW", "abilities": ["piercing_bolt", "net_trap"]},
	"totem": {"name": "WT_TOTEM", "abilities": ["ancestral_ward", "earth_shock"]},
	"glaive": {"name": "WT_GLAIVE", "abilities": ["whirl", "riposte"]},
}

# --- Fähigkeiten -----------------------------------------------------------------
# range:  melee = nur aus vorderer Reihe, trifft vordere Gegner zuerst; ranged = überall
# target: enemy | ally | self | all_enemies | front_enemies | all_allies
# fx:     Liste von Effekten; m = Multiplikator auf ATK
const ABILITIES := {
	# Druidin: Dornen, Gift und Heilung über Zeit
	"thorn_lash": {"name": "AB_THORN_LASH", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.7}, {"t": "poison", "m": 0.4}]},
	"regrowth": {"name": "AB_REGROWTH", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "heal", "m": 0.35}]},
	"vine_snare": {"name": "AB_VINE_SNARE", "cost": 2, "cd": 1, "range": "ranged", "target": "front_enemies",
		"fx": [{"t": "dmg", "m": 0.5}, {"t": "status", "s": "weak", "n": 1}]},
	"barkskin": {"name": "AB_BARKSKIN", "cost": 1, "cd": 1, "range": "ranged", "target": "ally",
		"fx": [{"t": "block", "m": 1.0}]},
	"nature_wrath": {"name": "AB_NATURE_WRATH", "cost": 2, "cd": 3, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "poison", "m": 0.6}, {"t": "status", "s": "weak", "n": 1}]},
	# Hexenjäger: markieren und hinrichten
	"silver_bolt": {"name": "AB_SILVER_BOLT", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.9, "marked": 1.0}]},
	"witch_brand": {"name": "AB_WITCH_BRAND", "cost": 1, "cd": 1, "range": "ranged", "target": "enemy",
		"fx": [{"t": "status", "s": "vuln", "n": 2}, {"t": "burn", "m": 0.4, "n": 2}]},
	"piercing_bolt": {"name": "AB_PIERCING_BOLT", "cost": 2, "cd": 1, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.45}]},
	"net_trap": {"name": "AB_NET_TRAP", "cost": 1, "cd": 3, "range": "ranged", "target": "enemy",
		"fx": [{"t": "status", "s": "stun", "n": 1}]},
	"purge": {"name": "AB_PURGE", "cost": 2, "cd": 2, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.3, "marked": 1.0, "execute": 2.0}]},
	# Schamanin: Geister, Sturm und Schutz
	"spirit_bolt": {"name": "AB_SPIRIT_BOLT", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.8}, {"t": "heal_lowest", "m": 0.3}]},
	"storm_call": {"name": "AB_STORM_CALL", "cost": 2, "cd": 2, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.55, "crit": 0.15}]},
	"ancestral_ward": {"name": "AB_ANCESTRAL_WARD", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.35}]},
	"earth_shock": {"name": "AB_EARTH_SHOCK", "cost": 2, "cd": 1, "range": "ranged", "target": "front_enemies",
		"fx": [{"t": "dmg", "m": 0.6}, {"t": "status", "s": "weak", "n": 1}]},
	"thunderstorm": {"name": "AB_THUNDERSTORM", "cost": 3, "cd": 3, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.9, "crit": 0.25}]},
	# Klingentänzerin: schnelle Doppelschläge, ausweichen, kontern
	"dance_strike": {"name": "AB_DANCE_STRIKE", "cost": 1, "cd": 0, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.5, "crit": 0.25}, {"t": "dmg", "m": 0.5, "crit": 0.25}]},
	"evade": {"name": "AB_EVADE", "cost": 1, "cd": 1, "range": "ranged", "target": "self",
		"fx": [{"t": "self_block", "m": 1.2}]},
	"whirl": {"name": "AB_WHIRL", "cost": 2, "cd": 1, "range": "melee", "target": "front_enemies",
		"fx": [{"t": "dmg", "m": 0.7}]},
	"riposte": {"name": "AB_RIPOSTE", "cost": 1, "cd": 1, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.6}, {"t": "self_block", "m": 0.8}, {"t": "self_taunt", "n": 1}]},
	"blade_storm": {"name": "AB_BLADE_STORM", "cost": 2, "cd": 2, "range": "melee", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.55}, {"t": "dmg", "m": 0.55, "crit": 0.2}]},
	# Signatur-Fähigkeiten aus den Heldenpfaden des Tempels (je Klasse eine)
	"warcry": {"name": "AB_WARCRY", "cost": 2, "cd": 3, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.5}, {"t": "self_taunt", "n": 1}]},
	"shadow_strike": {"name": "AB_SHADOW_STRIKE", "cost": 2, "cd": 2, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.5, "crit": 0.5, "execute": 2.0}]},
	"chain_lightning": {"name": "AB_CHAIN_LIGHTNING", "cost": 2, "cd": 2, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.75}, {"t": "status", "s": "vuln", "n": 1}]},
	"jackpot": {"name": "AB_JACKPOT", "cost": 2, "cd": 3, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dice_dmg", "m": 0.7}, {"t": "steal", "m": 0.5}]},
	"sanctum": {"name": "AB_SANCTUM", "cost": 2, "cd": 3, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "heal", "m": 0.6}, {"t": "cleanse"}]},
	"arrow_storm": {"name": "AB_ARROW_STORM", "cost": 2, "cd": 2, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.7, "crit": 0.2}]},
	"rampage": {"name": "AB_RAMPAGE", "cost": 2, "cd": 2, "range": "melee", "target": "front_enemies",
		"fx": [{"t": "dmg", "m": 1.0, "rage": 1.5}]},
	"radiance": {"name": "AB_RADIANCE", "cost": 2, "cd": 2, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.0}, {"t": "heal_lowest", "m": 0.8}]},
	"death_coil": {"name": "AB_DEATH_COIL", "cost": 2, "cd": 2, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.1, "execute": 2.5}, {"t": "heal_lowest", "m": 0.3}]},
	"palm_strike": {"name": "AB_PALM_STRIKE", "cost": 2, "cd": 3, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.0}, {"t": "status", "s": "stun", "n": 1}]},
	"hero_anthem": {"name": "AB_HERO_ANTHEM", "cost": 2, "cd": 3, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.4}, {"t": "heal", "m": 0.3}]},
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

	"judgement": {"name": "AB_JUDGEMENT", "cost": 1, "cd": 0, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.8}, {"t": "heal_lowest", "m": 0.3}]},
	"aegis": {"name": "AB_AEGIS", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.6}]},
	"hammer_slam": {"name": "AB_HAMMER_SLAM", "cost": 2, "cd": 1, "range": "melee", "target": "front_enemies",
		"fx": [{"t": "dmg", "m": 0.7}, {"t": "status", "s": "weak", "n": 1}]},
	"divine_shield": {"name": "AB_DIVINE_SHIELD", "cost": 1, "cd": 1, "range": "ranged", "target": "ally",
		"fx": [{"t": "block", "m": 1.2}]},

	"soul_drain": {"name": "AB_SOUL_DRAIN", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.8}, {"t": "heal_lowest", "m": 0.4}]},
	"curse": {"name": "AB_CURSE", "cost": 1, "cd": 1, "range": "ranged", "target": "enemy",
		"fx": [{"t": "status", "s": "vuln", "n": 2}, {"t": "poison", "m": 0.4}]},
	"plague_cloud": {"name": "AB_PLAGUE_CLOUD", "cost": 2, "cd": 2, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "poison", "m": 0.6}]},
	"bone_wall": {"name": "AB_BONE_WALL", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.45}]},

	"flurry": {"name": "AB_FLURRY", "cost": 1, "cd": 0, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.45}, {"t": "dmg", "m": 0.45, "crit": 0.3}]},
	"meditate": {"name": "AB_MEDITATE", "cost": 1, "cd": 2, "range": "ranged", "target": "self",
		"fx": [{"t": "heal", "m": 0.8}, {"t": "self_block", "m": 0.6}]},
	"sweep": {"name": "AB_SWEEP", "cost": 2, "cd": 1, "range": "melee", "target": "front_enemies",
		"fx": [{"t": "dmg", "m": 0.6}, {"t": "status", "s": "weak", "n": 1}]},
	"ki_strike": {"name": "AB_KI_STRIKE", "cost": 2, "cd": 2, "range": "melee", "target": "enemy",
		"fx": [{"t": "dmg", "m": 1.3}]},

	"dissonance": {"name": "AB_DISSONANCE", "cost": 1, "cd": 0, "range": "ranged", "target": "enemy",
		"fx": [{"t": "dmg", "m": 0.6}, {"t": "status", "s": "vuln", "n": 1}]},
	"ballad": {"name": "AB_BALLAD", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "heal", "m": 0.5}]},
	"anthem": {"name": "AB_ANTHEM", "cost": 2, "cd": 2, "range": "ranged", "target": "all_allies",
		"fx": [{"t": "block", "m": 0.5}, {"t": "cleanse"}]},
	"lullaby": {"name": "AB_LULLABY", "cost": 2, "cd": 3, "range": "ranged", "target": "all_enemies",
		"fx": [{"t": "dmg", "m": 0.3}, {"t": "status", "s": "weak", "n": 2}]},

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
	# Eis-Gegner: zäh, schwächen die Helden
	"frost_wight": {"name": "EN_FROST_WIGHT", "hp": 22.0, "atk": 5.0, "row": "front", "shape": "wight",
		"pattern": [["attack", 1.0], ["weak", 1], ["attack", 1.2]]},
	"ice_golem": {"name": "EN_ICE_GOLEM", "hp": 44.0, "atk": 5.0, "row": "front", "shape": "golem_ice",
		"pattern": [["block", 1.8], ["attack", 1.4], ["attack", 1.0]]},
	"snow_wolf": {"name": "EN_SNOW_WOLF", "hp": 16.0, "atk": 7.0, "row": "front", "shape": "wolf",
		"pattern": [["attack", 1.1], ["attack", 1.2], ["weak", 1]]},
	"frost_witch": {"name": "EN_FROST_WITCH", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "witch_ice",
		"pattern": [["attack_all", 0.55], ["weak", 2], ["guard_all", 0.9]]},
	"ice_queen": {"name": "EN_ICE_QUEEN", "hp": 230.0, "atk": 8.0, "row": "front", "shape": "boss_ice", "boss": true,
		"pattern": [["attack_all", 0.7], ["weak", 2], ["attack", 1.4], ["guard_all", 1.5]]},
	# Feuer-Gegner: schlagen hart zu, verbrennen
	"imp": {"name": "EN_IMP", "hp": 12.0, "atk": 6.0, "row": "front", "shape": "imp",
		"pattern": [["burn", 0.6], ["attack", 1.1]]},
	"magma_golem": {"name": "EN_MAGMA_GOLEM", "hp": 38.0, "atk": 6.0, "row": "front", "shape": "golem_magma",
		"pattern": [["attack", 1.3], ["block", 1.4], ["burn", 0.7]]},
	"hellhound": {"name": "EN_HELLHOUND", "hp": 15.0, "atk": 8.0, "row": "front", "shape": "hound_fire",
		"pattern": [["attack", 1.2], ["burn", 0.5], ["attack", 1.0]]},
	"pyromancer": {"name": "EN_PYROMANCER", "hp": 16.0, "atk": 6.0, "row": "back", "shape": "pyro",
		"pattern": [["burn_all", 0.5], ["attack_all", 0.6], ["attack", 1.0]]},
	"magma_wyrm": {"name": "EN_MAGMA_WYRM", "hp": 210.0, "atk": 10.0, "row": "front", "shape": "boss_wyrm", "boss": true,
		"pattern": [["burn_all", 0.6], ["attack", 1.6], ["attack_all", 0.9], ["block", 1.8]]},
	# Gift-Gegner: vergiften, heilen sich gegenseitig
	"spider": {"name": "EN_SPIDER", "hp": 14.0, "atk": 5.0, "row": "front", "shape": "spider",
		"pattern": [["poison", 0.7], ["attack", 1.0], ["attack", 1.1]]},
	"bog_toad": {"name": "EN_BOG_TOAD", "hp": 34.0, "atk": 5.0, "row": "front", "shape": "toad",
		"pattern": [["block", 1.4], ["poison", 0.8], ["attack", 1.3]]},
	"viper": {"name": "EN_VIPER", "hp": 15.0, "atk": 7.0, "row": "front", "shape": "snake",
		"pattern": [["attack", 1.0], ["poison", 0.9]]},
	"bog_witch": {"name": "EN_BOG_WITCH", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "witch_bog",
		"pattern": [["poison_all", 0.45], ["heal_allies", 1.4], ["attack", 0.9]]},
	"spider_queen": {"name": "EN_SPIDER_QUEEN", "hp": 240.0, "atk": 9.0, "row": "front", "shape": "boss_spider", "boss": true,
		"pattern": [["poison_all", 0.55], ["attack", 1.4], ["heal_allies", 2.0], ["attack_all", 0.8]]},
	# Dungeon 3 – Die Ertrunkene Kathedrale: zäh, schwächen, heilen
	"drowned": {"name": "EN_DROWNED", "hp": 26.0, "atk": 6.0, "row": "front", "shape": "drowned",
		"pattern": [["attack", 1.1], ["weak", 1], ["attack", 1.0]]},
	"eel": {"name": "EN_EEL", "hp": 15.0, "atk": 8.0, "row": "front", "shape": "eel",
		"pattern": [["attack", 1.2], ["vuln", 1], ["attack", 1.0]]},
	"drowned_knight": {"name": "EN_DROWNED_KNIGHT", "hp": 40.0, "atk": 6.0, "row": "front", "shape": "knight_drowned",
		"pattern": [["block", 1.6], ["attack", 1.4], ["guard_all", 0.8]]},
	"choir_ghost": {"name": "EN_CHOIR", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "choir",
		"pattern": [["attack_all", 0.5], ["heal_allies", 1.3], ["weak", 2]]},
	"abbess": {"name": "EN_ABBESS", "hp": 300.0, "atk": 10.0, "row": "front", "shape": "boss_abbess", "boss": true,
		"pattern": [["attack_all", 0.8], ["heal_allies", 2.0], ["attack", 1.5], ["weak", 2]]},
	# Dungeon 4 – Glutminen von Karrag: harte Schläge, Brand, Schutz
	"kobold": {"name": "EN_KOBOLD", "hp": 14.0, "atk": 7.0, "row": "front", "shape": "kobold",
		"pattern": [["attack", 1.1], ["burn", 0.5], ["attack", 1.0]]},
	"minecart": {"name": "EN_MINECART", "hp": 30.0, "atk": 9.0, "row": "front", "shape": "cart",
		"pattern": [["block", 1.0], ["attack", 1.8]]},
	"ember_spirit": {"name": "EN_EMBER", "hp": 22.0, "atk": 6.0, "row": "front", "shape": "ember",
		"pattern": [["burn", 0.7], ["attack", 1.1], ["burn_all", 0.4]]},
	"foreman": {"name": "EN_FOREMAN", "hp": 20.0, "atk": 6.0, "row": "back", "shape": "foreman",
		"pattern": [["guard_all", 1.0], ["attack_all", 0.6], ["burn", 0.6]]},
	"karrag": {"name": "EN_KARRAG", "hp": 320.0, "atk": 11.0, "row": "front", "shape": "boss_smith", "boss": true,
		"pattern": [["attack", 1.6], ["burn_all", 0.6], ["block", 2.2], ["attack_all", 0.9]]},
	# Dungeon 5 – Schwarzmarkt der Verdammten: Diebe klauen Beute (zurück, wenn man sie erwischt)
	"pickpocket": {"name": "EN_PICKPOCKET", "hp": 14.0, "atk": 5.0, "row": "front", "shape": "thief", "flees": 4,
		"pattern": [["rob", 0.6], ["attack", 1.0], ["rob", 0.6]]},
	"mimic": {"name": "EN_MIMIC", "hp": 42.0, "atk": 7.0, "row": "front", "shape": "mimic", "loot": 1.5,
		"pattern": [["block", 1.2], ["attack", 1.6], ["vuln", 1]]},
	"assassin": {"name": "EN_ASSASSIN", "hp": 18.0, "atk": 8.0, "row": "front", "shape": "assassin",
		"pattern": [["vuln", 1], ["attack", 1.5]]},
	"alchemist": {"name": "EN_ALCHEMIST", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "alchemist",
		"pattern": [["poison_all", 0.4], ["heal_allies", 1.3], ["attack", 0.9]]},
	"fence": {"name": "EN_FENCE", "hp": 300.0, "atk": 11.0, "row": "front", "shape": "boss_fence", "boss": true, "loot": 4.0,
		"pattern": [["rob_all", 0.5], ["attack", 1.5], ["vuln", 2], ["attack_all", 0.9]]},
	# Dungeon 6 – Spiegelabgrund: Spiegelwesen werfen einen Teil des Schadens zurück (reflect),
	# Spiegelbilder sehen aus wie deine eigenen Helden (mirror_hero)
	"shard_wraith": {"name": "EN_SHARD", "hp": 18.0, "atk": 7.0, "row": "front", "shape": "shard", "reflect": 0.25,
		"pattern": [["attack", 1.2], ["vuln", 1], ["attack", 1.0]]},
	"mirror_knight": {"name": "EN_MIRROR_KNIGHT", "hp": 40.0, "atk": 6.0, "row": "front", "shape": "knight_mirror", "reflect": 0.2,
		"pattern": [["block", 1.6], ["attack", 1.4], ["guard_all", 0.8]]},
	"doppelganger": {"name": "EN_DOPPEL", "hp": 26.0, "atk": 7.0, "row": "front", "shape": "warrior", "mirror_hero": true,
		"pattern": [["attack", 1.3], ["weak", 1], ["attack", 1.1]]},
	"glass_golem": {"name": "EN_GLASS_GOLEM", "hp": 34.0, "atk": 6.0, "row": "front", "shape": "golem_glass", "reflect": 0.4,
		"pattern": [["block", 1.2], ["attack", 1.5]]},
	"mirror_witch": {"name": "EN_MIRROR_WITCH", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "witch_mirror", "reflect": 0.15,
		"pattern": [["attack_all", 0.55], ["heal_allies", 1.3], ["vuln", 2]]},
	"narcis": {"name": "EN_NARCIS", "hp": 300.0, "atk": 11.0, "row": "front", "shape": "boss_mirror", "boss": true, "reflect": 0.2,
		"pattern": [["attack_all", 0.8], ["vuln", 2], ["attack", 1.6], ["guard_all", 1.5]]},
	# Dungeon 7 – Der Gierschlund: Gegner fressen sich stärker (devour) und verschlingen Beute
	"maw_worm": {"name": "EN_MAW_WORM", "hp": 30.0, "atk": 6.0, "row": "front", "shape": "worm",
		"pattern": [["attack", 1.1], ["devour", 0.15], ["attack", 1.2]]},
	"coin_wraith": {"name": "EN_COIN_WRAITH", "hp": 16.0, "atk": 6.0, "row": "front", "shape": "wraith_coin", "flees": 4,
		"pattern": [["rob", 0.6], ["attack", 1.1]]},
	"greed_demon": {"name": "EN_GREED_DEMON", "hp": 36.0, "atk": 8.0, "row": "front", "shape": "demon",
		"pattern": [["attack", 1.4], ["devour", 0.2], ["burn", 0.6]]},
	"lasher": {"name": "EN_LASHER", "hp": 20.0, "atk": 6.0, "row": "back", "shape": "lasher",
		"pattern": [["attack_all", 0.6], ["vuln", 1], ["heal_allies", 1.2]]},
	"greedmaw": {"name": "EN_GREEDMAW", "hp": 340.0, "atk": 11.0, "row": "front", "shape": "boss_maw", "boss": true, "loot": 6.0,
		"pattern": [["devour", 0.15], ["attack_all", 0.9], ["rob_all", 0.5], ["attack", 1.7]]},
	# --- v0.19: neue Gegner je Dungeon ---
	"plague_zombie": {"name": "EN_PLAGUE_ZOMBIE", "hp": 30.0, "atk": 6.0, "row": "front", "shape": "zombie_bloat", "explode": 1.2,
		"pattern": [["attack", 1.0], ["poison", 0.5], ["attack", 1.1]]},
	"wraith": {"name": "EN_WRAITH", "hp": 18.0, "atk": 6.0, "row": "back", "shape": "wraith_crypt",
		"pattern": [["drain", 0.9], ["weak", 1], ["drain", 1.0]]},
	"sewer_croc": {"name": "EN_CROC", "hp": 38.0, "atk": 7.0, "row": "front", "shape": "croc",
		"pattern": [["block", 1.0], ["enrage", 0.25], ["attack", 1.6]]},
	"sewer_shaman": {"name": "EN_SEWER_SHAMAN", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "shaman_sewer",
		"pattern": [["poison_all", 0.4], ["heal_allies", 1.1], ["stun", 1]]},
	"gargoyle": {"name": "EN_GARGOYLE", "hp": 44.0, "atk": 6.0, "row": "front", "shape": "gargoyle", "reflect": 0.1,
		"pattern": [["block", 1.6], ["stun", 1], ["attack", 1.4]]},
	"censer_monk": {"name": "EN_CENSER_MONK", "hp": 20.0, "atk": 5.0, "row": "back", "shape": "monk_censer",
		"pattern": [["burn_all", 0.4], ["heal_allies", 1.0], ["attack_all", 0.5]]},
	"powder_kobold": {"name": "EN_POWDER_KOBOLD", "hp": 16.0, "atk": 7.0, "row": "front", "shape": "kobold_powder", "explode": 1.6,
		"pattern": [["attack", 0.9], ["burn", 0.6], ["attack", 1.0]]},
	"tunnel_bat": {"name": "EN_TUNNEL_BAT", "hp": 14.0, "atk": 6.0, "row": "front", "shape": "bat",
		"pattern": [["drain", 1.0], ["drain", 1.1], ["vuln", 1]]},
	"bouncer": {"name": "EN_BOUNCER", "hp": 46.0, "atk": 7.0, "row": "front", "shape": "bouncer",
		"pattern": [["stun", 1], ["attack", 1.4], ["enrage", 0.2]]},
	"loan_shark": {"name": "EN_LOAN_SHARK", "hp": 20.0, "atk": 6.0, "row": "back", "shape": "shark", "loot": 1.5,
		"pattern": [["rob", 0.5], ["vuln", 1], ["drain", 0.8]]},
	"prism_sprite": {"name": "EN_PRISM", "hp": 16.0, "atk": 6.0, "row": "back", "shape": "prism", "reflect": 0.3,
		"pattern": [["attack_all", 0.6], ["stun", 1], ["guard_all", 0.6]]},
	"echo": {"name": "EN_ECHO", "hp": 26.0, "atk": 7.0, "row": "front", "shape": "echo", "reflect": 0.15,
		"pattern": [["drain", 1.0], ["attack", 1.2], ["weak", 1]]},
	"gut_hound": {"name": "EN_GUT_HOUND", "hp": 32.0, "atk": 7.0, "row": "front", "shape": "gut_hound",
		"pattern": [["enrage", 0.2], ["attack", 1.2], ["devour", 0.1]]},
	"bile_spitter": {"name": "EN_BILE_SPITTER", "hp": 20.0, "atk": 6.0, "row": "back", "shape": "spitter", "explode": 0.8,
		"pattern": [["poison_all", 0.5], ["attack", 1.0], ["vuln", 1]]},
	# --- v0.23: neue Gegner der normalen Dungeons (regen = heilt sich jede Runde um diesen Anteil) ---
	"crypt_knight": {"name": "EN_CRYPT_KNIGHT", "hp": 42.0, "atk": 6.0, "row": "front", "shape": "crypt_knight",
		"pattern": [["block", 1.5], ["attack_front", 0.8], ["guard_all", 0.7]]},
	"bone_archer": {"name": "EN_BONE_ARCHER", "hp": 16.0, "atk": 6.0, "row": "back", "shape": "bone_archer", "revive": true,
		"pattern": [["attack", 1.2], ["vuln", 1], ["attack", 1.1]]},
	"ghast": {"name": "EN_GHAST", "hp": 30.0, "atk": 6.0, "row": "front", "shape": "ghast", "regen": 0.05,
		"pattern": [["drain", 1.0], ["attack", 1.1], ["weak", 1]]},
	"sludge": {"name": "EN_SLUDGE", "hp": 40.0, "atk": 5.0, "row": "front", "shape": "sludge", "regen": 0.08,
		"pattern": [["attack", 1.0], ["poison", 0.5], ["block", 1.2]]},
	"rat_swarm": {"name": "EN_RAT_SWARM", "hp": 24.0, "atk": 6.0, "row": "front", "shape": "rat_swarm",
		"pattern": [["attack_front", 0.7], ["attack_front", 0.8], ["poison", 0.4]]},
	"leech_priest": {"name": "EN_LEECH_PRIEST", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "leech_priest",
		"pattern": [["drain", 0.9], ["heal_allies", 1.1], ["poison_all", 0.35]]},
	"bell_ringer": {"name": "EN_BELL_RINGER", "hp": 18.0, "atk": 5.0, "row": "back", "shape": "bell_ringer",
		"pattern": [["stun", 1], ["attack_all", 0.55], ["guard_all", 0.7]]},
	"drowned_statue": {"name": "EN_DROWNED_STATUE", "hp": 48.0, "atk": 6.0, "row": "front", "shape": "drowned_statue", "reflect": 0.15,
		"pattern": [["block", 1.6], ["attack_front", 0.9], ["attack", 1.3]]},
	"tide_wisp": {"name": "EN_TIDE_WISP", "hp": 14.0, "atk": 6.0, "row": "front", "shape": "tide_wisp", "flees": 5,
		"pattern": [["drain", 1.0], ["weak", 1], ["drain", 1.1]]},
	"ore_golem": {"name": "EN_ORE_GOLEM", "hp": 50.0, "atk": 6.0, "row": "front", "shape": "ore_golem", "regen": 0.04, "loot": 1.2,
		"pattern": [["block", 2.0], ["attack", 1.5], ["attack_front", 0.8]]},
	"pit_spider": {"name": "EN_PIT_SPIDER", "hp": 16.0, "atk": 7.0, "row": "front", "shape": "pit_spider",
		"pattern": [["poison", 0.6], ["attack", 1.2], ["weak", 1]]},
	"smelter": {"name": "EN_SMELTER", "hp": 20.0, "atk": 5.0, "row": "back", "shape": "smelter",
		"pattern": [["burn_all", 0.45], ["guard_all", 0.8], ["attack", 1.0]]},
	"lamp_kobold": {"name": "EN_LAMP_KOBOLD", "hp": 16.0, "atk": 5.0, "row": "back", "shape": "lamp_kobold",
		"pattern": [["guard_all", 0.9], ["weak", 1], ["attack", 1.0]]},
	"cutthroat": {"name": "EN_CUTTHROAT", "hp": 18.0, "atk": 8.0, "row": "front", "shape": "cutthroat",
		"pattern": [["attack", 1.1], ["execute", 1.3], ["vuln", 1]]},
	"pawnbroker": {"name": "EN_PAWNBROKER", "hp": 20.0, "atk": 5.0, "row": "back", "shape": "pawnbroker", "loot": 1.8,
		"pattern": [["rob", 0.5], ["weak", 1], ["heal_allies", 1.0]]},
	"guard_dog": {"name": "EN_GUARD_DOG", "hp": 22.0, "atk": 7.0, "row": "front", "shape": "guard_dog",
		"pattern": [["attack_front", 0.8], ["attack", 1.2], ["enrage", 0.15]]},
	"shard_hound": {"name": "EN_SHARD_HOUND", "hp": 20.0, "atk": 7.0, "row": "front", "shape": "shard_hound", "reflect": 0.2,
		"pattern": [["attack", 1.2], ["attack_front", 0.8]]},
	"kaleidoscope": {"name": "EN_KALEIDOSCOPE", "hp": 16.0, "atk": 6.0, "row": "back", "shape": "kaleidoscope",
		"pattern": [["vuln", 2], ["stun", 1], ["attack_all", 0.6]]},
	"quicksilver": {"name": "EN_QUICKSILVER", "hp": 34.0, "atk": 6.0, "row": "front", "shape": "quicksilver", "regen": 0.06, "reflect": 0.1,
		"pattern": [["attack", 1.1], ["block", 1.3], ["weak", 1]]},
	"greedling": {"name": "EN_GREEDLING", "hp": 14.0, "atk": 5.0, "row": "front", "shape": "greedling", "flees": 3, "loot": 2.0,
		"pattern": [["rob", 0.5], ["attack", 1.0]]},
	"acid_brood": {"name": "EN_ACID_BROOD", "hp": 20.0, "atk": 6.0, "row": "front", "shape": "acid_brood", "explode": 1.0,
		"pattern": [["poison_all", 0.3], ["attack", 1.1]]},
	"maw_preacher": {"name": "EN_MAW_PREACHER", "hp": 22.0, "atk": 6.0, "row": "back", "shape": "maw_preacher",
		"pattern": [["devour", 0.1], ["heal_allies", 1.1], ["attack_all", 0.6]]},
	"yeti": {"name": "EN_YETI", "hp": 44.0, "atk": 7.0, "row": "front", "shape": "yeti",
		"pattern": [["attack_front", 0.9], ["stun", 1], ["attack", 1.5]]},
	"salamander": {"name": "EN_SALAMANDER", "hp": 20.0, "atk": 7.0, "row": "front", "shape": "salamander", "regen": 0.05,
		"pattern": [["burn", 0.6], ["attack", 1.2]]},
	"myconid": {"name": "EN_MYCONID", "hp": 22.0, "atk": 5.0, "row": "back", "shape": "myconid", "regen": 0.05,
		"pattern": [["poison_all", 0.4], ["heal_allies", 1.2], ["weak", 1]]},
	# --- Hauptgruft: Vorrax-Brut (nur in der Hauptgruft, je tiefer desto häufiger) ---
	"chain_ghoul": {"name": "EN_CHAIN_GHOUL", "hp": 34.0, "atk": 7.0, "row": "front", "shape": "chain_ghoul",
		"pattern": [["stun", 1], ["attack", 1.3], ["weak", 1]]},
	"soul_eater": {"name": "EN_SOUL_EATER", "hp": 30.0, "atk": 7.0, "row": "front", "shape": "soul_eater",
		"pattern": [["drain", 1.1], ["enrage", 0.2], ["drain", 1.2]]},
	"greed_imp": {"name": "EN_GREED_IMP", "hp": 14.0, "atk": 6.0, "row": "front", "shape": "greed_imp", "flees": 3, "loot": 2.0,
		"pattern": [["rob", 0.5], ["attack", 1.0]]},
	"fallen_hero": {"name": "EN_FALLEN_HERO", "hp": 32.0, "atk": 7.0, "row": "front", "shape": "warrior", "mirror_hero": true, "fallen": true,
		"pattern": [["attack", 1.3], ["block", 1.2], ["attack_all", 0.6]]},
	"seal_warden": {"name": "EN_SEAL_WARDEN", "hp": 50.0, "atk": 6.0, "row": "front", "shape": "seal_warden", "reflect": 0.1,
		"pattern": [["guard_all", 1.0], ["attack", 1.5], ["stun", 1]]},
	"herald": {"name": "EN_HERALD", "hp": 20.0, "atk": 5.0, "row": "back", "shape": "herald",
		"pattern": [["attack_all", 0.6], ["guard_all", 0.9], ["vuln", 2]]},
	"debt_collector": {"name": "EN_COLLECTOR", "hp": 22.0, "atk": 6.0, "row": "back", "shape": "collector", "loot": 1.5,
		"pattern": [["rob_all", 0.4], ["drain", 0.9], ["weak", 1]]},
	"seal_keeper": {"name": "EN_SEAL_KEEPER", "hp": 360.0, "atk": 12.0, "row": "front", "shape": "boss_seal", "boss": true, "reflect": 0.1, "loot": 3.0,
		"pattern": [["guard_all", 1.5], ["stun", 1], ["attack_all", 1.0], ["enrage", 0.2], ["attack", 1.8]]},
	# --- Hauptgruft: Kapitelbosse (je Thema drei; pattern2 = zweite Phase ab halbem Leben) ---
	"mb_bone_colossus": {"name": "EN_MB_BONE_COLOSSUS", "hp": 380.0, "atk": 11.0, "row": "front", "shape": "mb_bone_colossus", "boss": true,
		"pattern": [["block", 1.5], ["attack_all", 0.8], ["stun", 1], ["attack", 1.5]], "pattern2": [["attack_all", 1.1], ["execute", 1.6], ["block", 1.2]]},
	"mb_grave_bride": {"name": "EN_MB_GRAVE_BRIDE", "hp": 320.0, "atk": 11.0, "row": "front", "shape": "mb_grave_bride", "boss": true,
		"pattern": [["drain", 1.2], ["weak", 2], ["heal_allies", 1.2], ["drain", 1.0]], "pattern2": [["drain", 1.6], ["drain", 1.4], ["execute", 1.4]]},
	"mb_lich": {"name": "EN_MB_LICH", "hp": 330.0, "atk": 12.0, "row": "front", "shape": "mb_lich", "boss": true, "revive": true,
		"pattern": [["burn_all", 0.5], ["vuln", 2], ["attack_all", 0.8], ["guard_all", 1.2]], "pattern2": [["poison_all", 0.6], ["attack_all", 1.1], ["execute", 1.5]]},
	"mb_plague_mother": {"name": "EN_MB_PLAGUE_MOTHER", "hp": 360.0, "atk": 10.0, "row": "front", "shape": "mb_plague_mother", "boss": true, "explode": 1.4,
		"pattern": [["poison_all", 0.5], ["heal_allies", 1.3], ["attack", 1.3], ["weak", 1]], "pattern2": [["poison_all", 0.8], ["attack_all", 1.0], ["heal_allies", 1.0]]},
	"mb_sludge_titan": {"name": "EN_MB_SLUDGE_TITAN", "hp": 440.0, "atk": 10.0, "row": "front", "shape": "mb_sludge_titan", "boss": true,
		"pattern": [["block", 2.0], ["attack", 1.4], ["poison", 0.6], ["enrage", 0.1]], "pattern2": [["attack_all", 1.0], ["enrage", 0.15], ["attack", 1.8]]},
	"mb_croc_king": {"name": "EN_MB_CROC_KING", "hp": 380.0, "atk": 12.0, "row": "front", "shape": "mb_croc_king", "boss": true,
		"pattern": [["block", 1.2], ["execute", 1.4], ["enrage", 0.15], ["attack", 1.3]], "pattern2": [["execute", 1.8], ["attack_all", 0.9], ["execute", 1.6]]},
	"mb_bishop": {"name": "EN_MB_BISHOP", "hp": 340.0, "atk": 11.0, "row": "front", "shape": "mb_bishop", "boss": true,
		"pattern": [["heal_allies", 1.4], ["attack_all", 0.8], ["stun", 1], ["guard_all", 1.2]], "pattern2": [["attack_all", 1.2], ["stun", 1], ["heal_allies", 1.6]]},
	"mb_bell_golem": {"name": "EN_MB_BELL_GOLEM", "hp": 420.0, "atk": 10.0, "row": "front", "shape": "mb_bell_golem", "boss": true, "reflect": 0.15,
		"pattern": [["stun", 1], ["attack_all", 0.9], ["block", 1.8]], "pattern2": [["stun", 1], ["attack_all", 1.2], ["stun", 1], ["attack", 1.8]]},
	"mb_siren": {"name": "EN_MB_SIREN", "hp": 320.0, "atk": 12.0, "row": "front", "shape": "mb_siren", "boss": true,
		"pattern": [["weak", 2], ["drain", 1.2], ["vuln", 2], ["attack_all", 0.7]], "pattern2": [["drain", 1.5], ["stun", 1], ["execute", 1.5]]},
	"mb_drill": {"name": "EN_MB_DRILL", "hp": 400.0, "atk": 12.0, "row": "front", "shape": "mb_drill", "boss": true, "explode": 1.6,
		"pattern": [["attack", 1.4], ["attack", 1.4], ["block", 1.4], ["execute", 1.5]], "pattern2": [["execute", 1.7], ["attack_all", 1.0], ["enrage", 0.15]]},
	"mb_slag_queen": {"name": "EN_MB_SLAG_QUEEN", "hp": 350.0, "atk": 11.0, "row": "front", "shape": "mb_slag_queen", "boss": true,
		"pattern": [["burn_all", 0.6], ["guard_all", 1.4], ["attack", 1.4], ["heal_allies", 1.0]], "pattern2": [["burn_all", 0.9], ["attack_all", 1.1], ["guard_all", 1.2]]},
	"mb_deep_wurm": {"name": "EN_MB_DEEP_WURM", "hp": 420.0, "atk": 11.0, "row": "front", "shape": "mb_deep_wurm", "boss": true,
		"pattern": [["devour", 0.12], ["attack_all", 0.9], ["stun", 1]], "pattern2": [["devour", 0.15], ["execute", 1.6], ["attack_all", 1.1]]},
	"mb_auctioneer": {"name": "EN_MB_AUCTIONEER", "hp": 330.0, "atk": 11.0, "row": "front", "shape": "mb_auctioneer", "boss": true, "loot": 6.0,
		"pattern": [["rob_all", 0.5], ["vuln", 2], ["attack", 1.5], ["guard_all", 1.2]], "pattern2": [["rob_all", 0.7], ["execute", 1.5], ["attack_all", 1.0]]},
	"mb_masked_duke": {"name": "EN_MB_MASKED_DUKE", "hp": 340.0, "atk": 12.0, "row": "front", "shape": "mb_masked_duke", "boss": true,
		"pattern": [["weak", 2], ["execute", 1.4], ["guard_all", 1.3], ["attack", 1.4]], "pattern2": [["execute", 1.8], ["vuln", 2], ["execute", 1.6]]},
	"mb_smuggler": {"name": "EN_MB_SMUGGLER", "hp": 320.0, "atk": 11.0, "row": "front", "shape": "mb_smuggler", "boss": true, "loot": 4.0,
		"pattern": [["rob", 0.8], ["poison", 0.7], ["attack_all", 0.8], ["attack", 1.4]], "pattern2": [["poison_all", 0.6], ["rob_all", 0.5], ["attack_all", 1.1]]},
	"mb_shattered_king": {"name": "EN_MB_SHATTERED_KING", "hp": 360.0, "atk": 11.0, "row": "front", "shape": "mb_shattered_king", "boss": true, "reflect": 0.3,
		"pattern": [["attack_all", 0.8], ["vuln", 2], ["guard_all", 1.2], ["attack", 1.5]], "pattern2": [["attack_all", 1.1], ["vuln", 2], ["execute", 1.5]]},
	"mb_void_twin": {"name": "EN_MB_VOID_TWIN", "hp": 340.0, "atk": 12.0, "row": "front", "shape": "mb_void_twin", "boss": true,
		"pattern": [["drain", 1.2], ["weak", 2], ["execute", 1.3]], "pattern2": [["drain", 1.5], ["execute", 1.7], ["drain", 1.5]]},
	"mb_prism_dragon": {"name": "EN_MB_PRISM_DRAGON", "hp": 380.0, "atk": 12.0, "row": "front", "shape": "mb_prism_dragon", "boss": true, "reflect": 0.15,
		"pattern": [["burn_all", 0.6], ["attack_all", 0.9], ["stun", 1], ["block", 1.4]], "pattern2": [["burn_all", 0.9], ["attack_all", 1.2], ["stun", 1]]},
	"mb_gold_hydra": {"name": "EN_MB_GOLD_HYDRA", "hp": 420.0, "atk": 11.0, "row": "front", "shape": "mb_gold_hydra", "boss": true, "loot": 8.0,
		"pattern": [["devour", 0.12], ["attack_all", 0.9], ["rob_all", 0.5]], "pattern2": [["attack_all", 1.0], ["attack_all", 1.0], ["devour", 0.15]]},
	"mb_hunger_saint": {"name": "EN_MB_HUNGER_SAINT", "hp": 360.0, "atk": 12.0, "row": "front", "shape": "mb_hunger_saint", "boss": true,
		"pattern": [["drain", 1.2], ["devour", 0.1], ["heal_allies", 1.3], ["weak", 2]], "pattern2": [["drain", 1.6], ["devour", 0.15], ["execute", 1.5]]},
	"mb_vorrax_shade": {"name": "EN_MB_VORRAX_SHADE", "hp": 400.0, "atk": 13.0, "row": "front", "shape": "mb_vorrax_shade", "boss": true, "reflect": 0.1,
		"pattern": [["attack_all", 0.9], ["rob_all", 0.4], ["vuln", 2], ["drain", 1.2], ["stun", 1]], "pattern2": [["execute", 1.7], ["attack_all", 1.2], ["devour", 0.15], ["stun", 1]]},
	# Goldene Schatzkammer (ganz selten): Goldgoblins fliehen mit ihrer Beute, wenn man zu langsam ist
	"gold_goblin": {"name": "EN_GOLD_GOBLIN", "hp": 20.0, "atk": 4.0, "row": "front", "shape": "goblin_gold", "flees": 3, "loot": 3.0,
		"pattern": [["attack", 0.8], ["block", 1.0]]},
	"coin_golem": {"name": "EN_COIN_GOLEM", "hp": 44.0, "atk": 6.0, "row": "front", "shape": "golem_coin", "loot": 1.5,
		"pattern": [["block", 1.6], ["attack", 1.4]]},
	"goblin_banker": {"name": "EN_BANKER", "hp": 16.0, "atk": 4.0, "row": "back", "shape": "banker", "flees": 4, "loot": 4.0,
		"pattern": [["guard_all", 1.0], ["heal_allies", 1.2]]},
	"goblin_king": {"name": "EN_GOBLIN_KING", "hp": 260.0, "atk": 9.0, "row": "front", "shape": "boss_goblin", "boss": true, "loot": 12.0,
		"pattern": [["rob_all", 0.5], ["attack", 1.4], ["guard_all", 1.5], ["attack_all", 0.8]]},
}
## Element-Dungeons bringen eigene Gegner mit (gemischt mit einzelnen Einheimischen).
const ELEMENT_FOES := {
	"ice": {"front": ["frost_wight", "ice_golem", "snow_wolf", "yeti"], "back": ["frost_witch"],
		"boss": "ice_queen", "boss_adds": ["snow_wolf", "frost_wight", "frost_witch"]},
	"fire": {"front": ["imp", "magma_golem", "hellhound", "salamander"], "back": ["pyromancer"],
		"boss": "magma_wyrm", "boss_adds": ["imp", "hellhound", "pyromancer"]},
	"venom": {"front": ["spider", "bog_toad", "viper"], "back": ["bog_witch", "myconid"],
		"boss": "spider_queen", "boss_adds": ["spider", "viper", "bog_witch"]},
	# pure = keine einheimischen Gegner dazwischen
	"gold": {"front": ["gold_goblin", "gold_goblin", "coin_golem"], "back": ["goblin_banker"], "pure": true,
		"boss": "goblin_king", "boss_adds": ["gold_goblin", "goblin_banker", "coin_golem"]},
}

## Gegnerliste eines Laufs: Element-Gegner ersetzen die Einheimischen größtenteils,
## je ein einheimischer Frontgegner bleibt dabei.
static func foes(dungeon: int, element: String) -> Dictionary:
	var dg: Dictionary = DUNGEONS[dungeon]
	if not ELEMENT_FOES.has(element):
		return {"front": dg["front"], "back": dg["back"], "boss": dg["boss"], "boss_adds": dg["boss_adds"]}
	var ef: Dictionary = ELEMENT_FOES[element]
	var fr: Array = (ef["front"] as Array).duplicate()
	if not ef.get("pure", false):
		fr.append((dg["front"] as Array)[0])
	return {"front": fr, "back": ef["back"], "boss": ef["boss"], "boss_adds": ef["boss_adds"]}

# --- Dungeons ----------------------------------------------------------------------
const DUNGEONS := [
	{"id": "crypt", "name": "DG_CRYPT", "desc": "DG_CRYPT_D", "floors": 10, "playable": true,
		"accent": Color(0.75, 0.14, 0.17),
		"front": ["skeleton", "ghoul", "bone_hound", "plague_zombie", "crypt_knight", "ghast"], "back": ["cultist", "wraith", "bone_archer"],
		"boss": "ash_lord", "boss_adds": ["skeleton", "skeleton", "cultist"]},
	{"id": "sewer", "name": "DG_SEWER", "desc": "DG_SEWER_D", "floors": 12, "playable": true,
		"accent": Color(0.44, 0.66, 0.23),
		"front": ["rat", "ratman", "slime", "rat", "sewer_croc", "sludge", "rat_swarm"], "back": ["plague_doc", "sewer_shaman", "leech_priest"],
		"boss": "rat_king", "boss_adds": ["rat", "rat", "plague_doc"]},
	{"id": "cathedral", "name": "DG_CATHEDRAL", "desc": "DG_CATHEDRAL_D", "floors": 12, "playable": true,
		"accent": Color(0.25, 0.55, 0.75),
		"front": ["drowned", "eel", "drowned_knight", "gargoyle", "drowned_statue", "tide_wisp"], "back": ["choir_ghost", "censer_monk", "bell_ringer"],
		"boss": "abbess", "boss_adds": ["drowned", "choir_ghost", "drowned_knight"]},
	{"id": "mines", "name": "DG_MINES", "desc": "DG_MINES_D", "floors": 14, "playable": true,
		"accent": Color(0.95, 0.45, 0.10),
		"front": ["kobold", "minecart", "ember_spirit", "powder_kobold", "tunnel_bat", "ore_golem", "pit_spider"], "back": ["foreman", "smelter", "lamp_kobold"],
		"boss": "karrag", "boss_adds": ["kobold", "foreman", "minecart"]},
	{"id": "market", "name": "DG_MARKET", "desc": "DG_MARKET_D", "floors": 14, "playable": true,
		"accent": Color(0.60, 0.25, 0.70),
		"front": ["pickpocket", "mimic", "assassin", "bouncer", "cutthroat", "guard_dog"], "back": ["alchemist", "loan_shark", "pawnbroker"],
		"boss": "fence", "boss_adds": ["pickpocket", "alchemist", "assassin"]},
	{"id": "mirror", "name": "DG_MIRROR", "desc": "DG_MIRROR_D", "floors": 15, "playable": true,
		"accent": Color(0.70, 0.75, 0.80),
		"front": ["shard_wraith", "mirror_knight", "doppelganger", "glass_golem", "echo", "shard_hound", "quicksilver"], "back": ["mirror_witch", "prism_sprite", "kaleidoscope"],
		"boss": "narcis", "boss_adds": ["doppelganger", "mirror_witch", "shard_wraith"]},
	{"id": "maw", "name": "DG_MAW", "desc": "DG_MAW_D", "floors": 15, "playable": true,
		"accent": Color(0.85, 0.65, 0.15),
		"front": ["maw_worm", "coin_wraith", "greed_demon", "gut_hound", "greedling", "acid_brood"], "back": ["lasher", "bile_spitter", "maw_preacher"],
		"boss": "greedmaw", "boss_adds": ["greed_demon", "lasher", "maw_worm"]},
]

# --- Talente (Seelen-Altar) ---------------------------------------------------------
## Skill-Baum im Tempel: pos = Rasterplatz (Spalte, Zeile), parent = Voraussetzung (Stufe ≥ 1).
const TALENTS := {
	"atk": {"name": "TL_ATK", "desc": "TL_ATK_D", "base": 3.0, "growth": 1.6, "max": 50, "pos": Vector2i(2, 0), "parent": "", "icon": "w_sword"},
	"hp": {"name": "TL_HP", "desc": "TL_HP_D", "base": 3.0, "growth": 1.6, "max": 50, "pos": Vector2i(1, 1), "parent": "atk", "icon": "sp_heal"},
	"gold": {"name": "TL_GOLD", "desc": "TL_GOLD_D", "base": 4.0, "growth": 1.7, "max": 50, "pos": Vector2i(3, 1), "parent": "atk", "icon": "coins"},
	"xp": {"name": "TL_XP", "desc": "TL_XP_D", "base": 5.0, "growth": 1.7, "max": 20, "pos": Vector2i(0, 2), "parent": "hp", "icon": "shrine"},
	"energy": {"name": "TL_ENERGY", "desc": "TL_ENERGY_D", "base": 60.0, "growth": 1.0, "max": 1, "pos": Vector2i(2, 2), "parent": "atk", "icon": "sp_fire"},
	"loot": {"name": "TL_LOOT", "desc": "TL_LOOT_D", "base": 8.0, "growth": 1.9, "max": 5, "pos": Vector2i(4, 2), "parent": "gold", "icon": "chest"},
	"mana": {"name": "TL_MANA", "desc": "TL_MANA_D", "base": 10.0, "growth": 2.2, "max": 3, "pos": Vector2i(1, 3), "parent": "hp", "icon": "sp_frost"},
	"spell": {"name": "TL_SPELL", "desc": "TL_SPELL_D", "base": 8.0, "growth": 1.8, "max": 10, "pos": Vector2i(2, 3), "parent": "energy", "icon": "w_staff"},
	"dice": {"name": "TL_DICE", "desc": "TL_DICE_D", "base": 12.0, "growth": 3.0, "max": 2, "pos": Vector2i(3, 3), "parent": "gold", "icon": "dice"},
	"pouch": {"name": "TL_POUCH", "desc": "TL_POUCH_D", "base": 15.0, "growth": 2.5, "max": 3, "pos": Vector2i(1, 4), "parent": "mana", "icon": "bag"},
	"vaultx": {"name": "TL_VAULT", "desc": "TL_VAULT_D", "base": 20.0, "growth": 1.9, "max": 10, "pos": Vector2i(3, 4), "parent": "dice", "icon": "anvil"},
}

# --- Expeditionen ---------------------------------------------------------------------
# xp = EP-Faktor (ohne Angabe = mult). "train" = Trainingsmission: viel EP, kaum Gold.
const EXPEDITIONS := {
	"train": {"name": "EX_TRAIN", "minutes": 60.0, "mult": 0.2, "xp": 5.0, "weapon": 0.0, "souls": 0.0},
	"scout": {"name": "EX_SCOUT", "minutes": 30.0, "mult": 1.0, "weapon": 0.05, "souls": 0.0},
	"raid": {"name": "EX_RAID", "minutes": 120.0, "mult": 4.5, "weapon": 0.20, "souls": 1.0},
	"delve": {"name": "EX_DELVE", "minutes": 480.0, "mult": 16.0, "weapon": 0.55, "souls": 3.0},
}

# --- Formeln -------------------------------------------------------------------------
const DEBT_BASE := 66666.0

## Pakt mit Vorrax: dauerhafte Segen, bezahlt mit Siegeln.
## per = Bonus je Stufe (Multiplikator), cost/grow = Kosten in Siegeln.
const PACT := {
	"gold":  {"name": "PACT_GOLD",  "desc": "PACT_GOLD_D",  "icon": "coins",   "per": 0.25, "max": 20, "cost": 1, "grow": 1},
	"souls": {"name": "PACT_SOULS", "desc": "PACT_SOULS_D", "icon": "skull",   "per": 0.25, "max": 20, "cost": 1, "grow": 1},
	"power": {"name": "PACT_POWER", "desc": "PACT_POWER_D", "icon": "w_greataxe", "per": 0.10, "max": 20, "cost": 2, "grow": 1},
	"xp":    {"name": "PACT_XP",    "desc": "PACT_XP_D",    "icon": "sp_frost", "per": 0.25, "max": 20, "cost": 1, "grow": 1},
	"greed": {"name": "PACT_GREED", "desc": "PACT_GREED_D", "icon": "bag",     "max": 10, "cost": 2, "grow": 2},
	"start": {"name": "PACT_START", "desc": "PACT_START_D", "icon": "chest",   "max": 6,  "cost": 2, "grow": 2},
	"guide": {"name": "PACT_GUIDE", "desc": "PACT_GUIDE_D", "icon": "stairs",  "max": 5,  "cost": 1, "grow": 1},
	"flee":  {"name": "PACT_FLEE",  "desc": "PACT_FLEE_D",  "icon": "potion",  "max": 5,  "cost": 1, "grow": 1},
}
const ENEMY_HP_BASE := 1.7      # globaler Faktor auf Gegner-LP
const ENEMY_ATK_BASE := 1.15    # globaler Faktor auf Gegner-Angriff
const ENEMY_HP_GROWTH := 1.19   # pro Etage
const ENEMY_ATK_GROWTH := 1.12  # pro Etage
const HERO_LEVEL_GROWTH := 1.07

# --- Hauptgruft: eine lange Story-Gruft, alle 5 Ebenen Wächter + Rastplatz ---------------
const MAIN_CHAPTER := 5
const MAIN_ELEMENTS := ["none", "ice", "fire", "venom"]
## Kapitel (0-basiert) einer Ebene der Hauptgruft.
## Vorrax-Brut: eigene Gegner der Hauptgruft. Alle 25 Ebenen wartet statt des Kapitelbosses der Siegelhüter.
const BROOD := {"front": ["chain_ghoul", "soul_eater", "greed_imp", "fallen_hero", "seal_warden"], "back": ["herald", "debt_collector"]}
const MAIN_WARDEN_EVERY := 25

## Kapitelbosse der Hauptgruft je Thema (Krypta, Kanal, Kathedrale, Minen, Markt, Spiegel, Schlund).
## Die ersten drei Durchläufe sind handgemacht, danach übernimmt der Boss-Generator.
const MAIN_BOSSES := [
	["mb_bone_colossus", "mb_grave_bride", "mb_lich"],
	["mb_plague_mother", "mb_sludge_titan", "mb_croc_king"],
	["mb_bishop", "mb_bell_golem", "mb_siren"],
	["mb_drill", "mb_slag_queen", "mb_deep_wurm"],
	["mb_auctioneer", "mb_masked_duke", "mb_smuggler"],
	["mb_shattered_king", "mb_void_twin", "mb_prism_dragon"],
	["mb_gold_hydra", "mb_hunger_saint", "mb_vorrax_shade"],
]

## Wer auf der Wächter-Ebene dieser Tiefe wartet.
static func main_boss(depth: int) -> String:
	if depth % MAIN_WARDEN_EVERY == 0:
		return "seal_keeper"
	return chapter_boss(depth)

## Kapitelboss (auf Siegel-Ebenen kämpft er an der Seite des Siegelhüters).
static func chapter_boss(depth: int) -> String:
	var ch := main_chapter(depth)
	var cycle := ch / DUNGEONS.size()
	if cycle < 3:
		return MAIN_BOSSES[ch % DUNGEONS.size()][cycle]
	return BossGen.id_for(ch)

## Gegnerdaten – auch für generierte Bosse („gen_…“).
static func enemy_def(id: String) -> Dictionary:
	if BossGen.is_gen(id):
		return BossGen.make(id.substr(4).to_int())
	return ENEMIES[id]

static func brood_chance(depth: int) -> float:
	return clampf(0.12 + float(depth) * 0.008, 0.12, 0.45)

static func main_chapter(depth: int) -> int:
	return (maxi(1, depth) - 1) / MAIN_CHAPTER

## Welches Dungeon-Gesicht (Thema, Gegner, Boss) ein Kapitel trägt.
static func main_theme(depth: int) -> int:
	return main_chapter(depth) % DUNGEONS.size()

## Ab dem 2. Durchlauf der Themen kommen Elemente dazu (Eis, Feuer, Gift).
static func main_element(depth: int) -> String:
	return MAIN_ELEMENTS[(main_chapter(depth) / DUNGEONS.size()) % MAIN_ELEMENTS.size()]

## Ebenen werden länger: Kartengröße nach Tiefe.
static func main_size(depth: int) -> int:
	if depth <= 5:
		return 0
	if depth <= 15:
		return 1
	if depth <= 30:
		return 2
	return 3

## Schwierigkeit als „gleichwertiger Dungeon“ (stetig): 5 Ebenen ≈ ein Dungeon weiter,
## ab Ebene 36 zieht es zusätzlich an.
static func main_scale(depth: int) -> float:
	return float(depth - 1) / float(MAIN_CHAPTER) + maxf(0.0, float(depth - 36)) * 0.06

static func enemy_hp_mult(dungeon: float, depth: int, floors: int) -> float:
	var m := ENEMY_HP_BASE * pow(ENEMY_HP_GROWTH, depth - 1) * pow(4.0, dungeon)
	if depth > floors:
		m *= pow(1.10, depth - floors)
	return m

static func enemy_atk_mult(dungeon: float, depth: int, floors: int) -> float:
	var m := ENEMY_ATK_BASE * pow(ENEMY_ATK_GROWTH, depth - 1) * pow(2.6, dungeon)
	if depth > floors:
		m *= pow(1.08, depth - floors)
	return m

static func floor_gold(dungeon: float, depth: int) -> float:
	return 10.0 * pow(1.15, depth - 1) * pow(3.5, dungeon)

static func fight_xp(dungeon: float, depth: int) -> float:
	return 20.0 * pow(1.12, depth - 1) * pow(3.0, dungeon)

static func xp_needed(level: int) -> float:
	return 40.0 * pow(1.18, level - 1)

static func weapon_mult(w: Dictionary) -> float:
	var r: int = int(w.get("rarity", 0))
	var lvl: int = int(w.get("level", 1))
	var plus: int = int(w.get("plus", 0))
	return RARITY_MULT[r] * pow(1.08, lvl - 1) * (1.0 + 0.10 * plus)

static func weapon_level_cost(w: Dictionary) -> float:
	return 40.0 * pow(1.12, int(w.get("level", 1)) - 1) * (1.0 + 0.5 * int(w.get("rarity", 0)))

static func upgrade_cost(w: Dictionary) -> float:
	return 90.0 * pow(1.9, int(w.get("plus", 0))) * (1.0 + 0.5 * int(w.get("rarity", 0)))

static func upgrade_chance(plus: int) -> float:
	# 100 % bis +6, danach je Stufe −8 %
	if plus < 6:
		return 1.0
	return maxf(0.2, 1.0 - 0.08 * (plus - 5))

static func souls_for(dungeon: float, depth: int) -> float:
	if depth <= 1:
		return 0.0
	return floor(pow(depth, 1.3) / 3.0 * (1.0 + 0.75 * dungeon)) + 1.0

# --- Auftragsbrett der Abenteurergilde -------------------------------------------------
## Elemente verändern einen Dungeon: Gegner zäher/stärker, Treffer mit Nebenwirkung, mehr Gold.
const ELEMENTS := {
	"none": {"name": "EL_NONE", "desc": "EL_NONE_D", "accent": Color("94b0c2"), "hp": 1.0, "atk": 1.0, "gold": 1.0, "icon": "skull", "on_hit": ""},
	"fire": {"name": "EL_FIRE", "desc": "EL_FIRE_D", "accent": Color("ef7d57"), "hp": 1.0, "atk": 1.2, "gold": 1.3, "icon": "sp_fire", "on_hit": "burn"},
	"ice": {"name": "EL_ICE", "desc": "EL_ICE_D", "accent": Color("73eff7"), "hp": 1.35, "atk": 0.95, "gold": 1.3, "icon": "sp_frost", "on_hit": "weak"},
	"venom": {"name": "EL_VENOM", "desc": "EL_VENOM_D", "accent": Color("a7f070"), "hp": 1.1, "atk": 1.05, "gold": 1.3, "icon": "potion", "on_hit": "poison"},
	"gold": {"name": "EL_GOLD", "desc": "EL_GOLD_D", "accent": Color("ffcd75"), "hp": 0.9, "atk": 0.85, "gold": 3.5, "icon": "coins", "on_hit": ""},
}
## Goldene Schatzkammer: taucht ganz selten am Gildenbrett auf (Chance je Stunde), kurz und voller Gold.
const GOLD_VAULT_CHANCE := 0.06
const GOLD_VAULT_FLOORS := 5
const ELEMENT_ORDER := ["fire", "ice", "venom"]
## Schwierigkeitsgrade: Gegner-Multiplikator, Belohnungs-Multiplikator, Totenköpfe.
const TIERS := [
	{"name": "DIFF_0", "mult": 1.0, "reward": 1.0},
	{"name": "DIFF_1", "mult": 1.7, "reward": 2.0},
	{"name": "DIFF_2", "mult": 2.9, "reward": 3.8},
	{"name": "DIFF_3", "mult": 4.8, "reward": 7.0},
	{"name": "DIFF_4", "mult": 8.0, "reward": 13.0},
]
## Tägliche Aufgaben: Art → Zielwert (Gold wird mit dem Fortschritt skaliert).
const DAILY_POOL := {
	"kill": {"goal": 25, "icon": "skull"},
	"elite": {"goal": 3, "icon": "w_greataxe"},
	"floor": {"goal": 5, "icon": "stairs"},
	"dice": {"goal": 2, "icon": "dice"},
	"gold": {"goal": 300, "icon": "coins"},
	"contract": {"goal": 1, "icon": "chest"},
	"spell": {"goal": 6, "icon": "sp_fire"},
	"treasure": {"goal": 3, "icon": "chest"},
	"event": {"goal": 3, "icon": "event"},
	"boss": {"goal": 1, "icon": "boss_crown"},
	"mats": {"goal": 25, "icon": "bag"},
	"shrine": {"goal": 2, "icon": "shrine"},
	"forge": {"goal": 2, "icon": "anvil"},
	"expedition": {"goal": 2, "icon": "stairs"},
	"deep": {"goal": 3, "icon": "sp_frost"},
}
const DAILY_COUNT := 6
const DAILY_REFILLS := 0   # Aufgaben, die nach dem Abholen nachrücken (aus)
## Auftragsarten am Gildenbrett: verändern Raumverteilung und Belohnung.
## w = Gewichte der Raumarten (multipliziert), gold/souls/mats = Belohnungsfaktoren.
const MISSION_MODS := {
	"": {"w": {}, "gold": 1.0, "souls": 1.0, "mats": 1.0},
	"hunt": {"w": {"elite": 3.0, "treasure": 0.6}, "elite_early": true, "gold": 1.5, "souls": 1.5, "mats": 1.0},
	"treasure": {"w": {"treasure": 3.0, "fight": 0.7}, "gold": 0.8, "souls": 1.0, "mats": 1.8},
	"purge": {"w": {"fight": 2.2, "shrine": 0.5, "event": 0.5}, "gold": 1.3, "souls": 2.0, "mats": 1.2},
	"mystery": {"w": {"event": 3.0, "shrine": 1.5}, "gold": 1.1, "souls": 1.2, "mats": 1.2},
}
const MISSION_MOD_ICON := {"hunt": "w_greataxe", "treasure": "chest", "purge": "skull", "mystery": "event"}

const MISSION_PERIOD := 3600           # neue Gilden-Aufträge jede Stunde
const MISSION_COUNT := 8

static func element(id: String) -> Dictionary:
	return ELEMENTS.get(id, ELEMENTS["none"])

static func tier(t: int) -> Dictionary:
	return TIERS[clampi(t, 0, TIERS.size() - 1)]

static func talent_cost(id: String, level: int) -> float:
	var t: Dictionary = talent_def(id)
	return ceil(float(t["base"]) * pow(float(t["growth"]), level))

# --- Endloser Talentbaum ------------------------------------------------------------
# Unter den festen Talenten (Ebenen 0–4) wächst der Baum prozedural weiter: Für alle
# TREE_STEP gekauften Talentstufen wird eine neue Ebene sichtbar. Jede 5. Ebene ist ein
# einzelner Schlüsselknoten („Pforte“), an dem die nächste Ebene hängt.
const TREE_BASE_ROWS := 5
const TREE_STEP := 5
const TREE_COLS := 5
const GEN_KINDS := {
	"atk": {"per": 0.04, "icon": "w_sword"},
	"hp": {"per": 0.04, "icon": "sp_heal"},
	"gold": {"per": 0.05, "icon": "coins"},
	"xp": {"per": 0.05, "icon": "shrine"},
	"souls": {"per": 0.05, "icon": "skull"},
	"spell": {"per": 0.06, "icon": "w_staff"},
	"treasury": {"per": 0.08, "icon": "anvil"},
	"loot": {"per": 0.01, "icon": "chest"},
}
const GEN_ORDER := ["atk", "hp", "gold", "xp", "souls", "spell", "treasury", "loot"]
static var _tree_rows := {}
static var _gen_defs := {}

static func is_keystone_row(r: int) -> bool:
	return r >= TREE_BASE_ROWS and (r - TREE_BASE_ROWS) % 5 == 4

## IDs der Knoten in Ebene r (fest oder prozedural, deterministisch).
static func tree_row(r: int) -> Array:
	if _tree_rows.has(r):
		return _tree_rows[r]
	var ids: Array = []
	if r < TREE_BASE_ROWS:
		for id in TALENTS.keys():
			if TALENTS[id]["pos"].y == r:
				ids.append(id)
		ids.sort_custom(func(a, b): return TALENTS[a]["pos"].x < TALENTS[b]["pos"].x)
		_tree_rows[r] = ids
		return ids
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * r + 13
	var prev: Array = tree_row(r - 1)
	var cols: Array = []
	if is_keystone_row(r):
		cols = [2]
	else:
		var pool := range(TREE_COLS)
		var n := rng.randi_range(2, 4)
		for i in n:
			var k := rng.randi_range(0, pool.size() - 1)
			cols.append(pool[k])
			pool.remove_at(k)
		cols.sort()
	for x in cols:
		var id := "g%d_%d" % [r, x]
		# Eltern-Knoten: nächstgelegener in der Ebene darüber
		var par: String = prev[0]
		var best := 99
		for pid in prev:
			var d := absi(int(talent_def(pid)["pos"].x) - int(x))
			if d < best:
				best = d
				par = pid
		var depth := r - TREE_BASE_ROWS
		var d: Dictionary
		if is_keystone_row(r):
			d = {"name": "TLG_ALL", "desc": "TLG_ALL_D", "kind": "all", "per": 0.10, "icon": "sp_ward",
				"base": ceil(40.0 * pow(1.3, depth)), "growth": 2.5, "max": 3, "keystone": true}
		else:
			var kind: String = GEN_ORDER[rng.randi_range(0, GEN_ORDER.size() - 1)]
			var gk: Dictionary = GEN_KINDS[kind]
			d = {"name": "TLG_" + kind.to_upper(), "desc": "TLG_" + kind.to_upper() + "_D", "kind": kind,
				"per": float(gk["per"]) * (1.0 + 0.1 * float(depth / 5)), "icon": gk["icon"],
				"base": ceil(8.0 * pow(1.3, depth)), "growth": 1.4, "max": 10, "keystone": false}
		d["pos"] = Vector2i(x, r)
		d["parent"] = par
		d["gen"] = true
		_gen_defs[id] = d
		ids.append(id)
	_tree_rows[r] = ids
	return ids

static func talent_def(id: String) -> Dictionary:
	if TALENTS.has(id):
		return TALENTS[id]
	if id.begins_with("p_"):
		if not _gen_defs.has(id):
			_gen_defs[id] = _path_def(id)
		return _gen_defs[id]
	if not _gen_defs.has(id):
		var r := int(id.substr(1).split("_")[0])
		tree_row(r)
	return _gen_defs.get(id, {})

# --- Heldenpfade (Tempel) -------------------------------------------------------------
# Jede Klasse hat einen eigenen kleinen Ast: Pfad (Angriff+Leben) → Passiv-Talent und
# Signatur-Fähigkeit → Verstärkung der Fähigkeit → Meisterschaft.
const PATH_SIG := {"warrior": "warcry", "rogue": "shadow_strike", "mage": "chain_lightning", "gambler": "jackpot",
	"cleric": "sanctum", "ranger": "arrow_storm", "berserker": "rampage", "paladin": "radiance",
	"necro": "death_coil", "monk": "palm_strike", "bard": "hero_anthem",
	"druid": "nature_wrath", "hunter": "purge", "shaman": "thunderstorm", "dancer": "blade_storm"}
## Passiv je Klasse: start_block (Schild zu Kampfbeginn), thorns (Dornen: Schaden zurück),
## lifesteal (heilt sich beim Treffen), crit (zusätzliche Krit-Chance).
const PATH_PASSIVE := {"warrior": "start_block", "rogue": "crit", "mage": "crit", "gambler": "crit",
	"cleric": "start_block", "ranger": "crit", "berserker": "lifesteal", "paladin": "thorns",
	"necro": "lifesteal", "monk": "thorns", "bard": "start_block",
	"druid": "thorns", "hunter": "crit", "shaman": "start_block", "dancer": "lifesteal"}
const PASSIVE_PER := {"start_block": 0.06, "thorns": 0.08, "lifesteal": 0.05, "crit": 0.04}
const PASSIVE_ICON := {"start_block": "sp_ward", "thorns": "w_mace", "lifesteal": "sp_heal", "crit": "w_daggers"}
const PATH_KEYS := ["power", "passive", "sig", "sigup", "master"]
const PATH_POWER := 0.05      # +5 % ANG & LP je Stufe des Pfads
const PATH_MASTER := 0.12     # +12 % ANG & LP je Meisterschaftsstufe
const PATH_SIGUP := 0.20      # +20 % Wirkung der Signatur je Stufe

static func path_ids(cls: String) -> Array:
	var out: Array = []
	for k in PATH_KEYS:
		out.append("p_%s_%s" % [cls, k])
	return out

static func _path_def(id: String) -> Dictionary:
	var parts := id.split("_")
	if parts.size() != 3 or not CLASSES.has(parts[1]):
		return {}
	var cls := parts[1]
	var key := parts[2]
	var d := {"path": true, "cls": cls, "key": key, "gen": false}
	match key:
		"power":
			d.merge({"name": "TP_POWER", "desc": "TP_POWER_D", "icon": CLASSES[cls]["shape"], "base": 3.0, "growth": 1.5, "max": 10, "pos": Vector2i(1, 0), "parent": ""})
		"passive":
			var pk: String = PATH_PASSIVE[cls]
			d.merge({"name": "TP_" + pk.to_upper(), "desc": "TP_" + pk.to_upper() + "_D", "icon": PASSIVE_ICON[pk], "base": 6.0, "growth": 1.7, "max": 5, "pos": Vector2i(0, 1), "parent": "p_%s_power" % cls, "per": PASSIVE_PER[pk]})
		"sig":
			d.merge({"name": ABILITIES[PATH_SIG[cls]]["name"], "desc": "TP_SIG_D", "icon": "sp_frost", "base": 15.0, "growth": 1.0, "max": 1, "pos": Vector2i(2, 1), "parent": "p_%s_power" % cls})
		"sigup":
			d.merge({"name": "TP_SIGUP", "desc": "TP_SIGUP_D", "icon": "sp_fire", "base": 10.0, "growth": 1.8, "max": 5, "pos": Vector2i(2, 2), "parent": "p_%s_sig" % cls})
		"master":
			d.merge({"name": "TP_MASTER", "desc": "TP_MASTER_D", "icon": "w_greataxe", "base": 40.0, "growth": 2.5, "max": 3, "pos": Vector2i(1, 3), "parent": "p_%s_sigup" % cls})
		_:
			return {}
	return d

## Angeheuerte Rekruten (vom Spielstand gefüllt) – gleiche Felder wie HEROES + "trait", "tier".
static var RECRUITS: Array = []

static func all_heroes() -> Array:
	return HEROES + RECRUITS

static func class_of(hero_id: String) -> String:
	return String(hero_def(hero_id).get("class", ""))

static func hero_def(hero_id: String) -> Dictionary:
	for h in HEROES:
		if h["id"] == hero_id:
			return h
	for h in RECRUITS:
		if h["id"] == hero_id:
			return h
	return {}

# --- Spezial-Zauber des Spielers (im Auto-Kampf, kosten Mana) ------------------------
const SPELLS := {
	"meteor": {"name": "SP_METEOR", "desc": "SP_METEOR_D", "icon": "sp_fire", "cost": 5},
	"heal_wave": {"name": "SP_HEAL", "desc": "SP_HEAL_D", "icon": "sp_heal", "cost": 4},
	"ward": {"name": "SP_WARD", "desc": "SP_WARD_D", "icon": "sp_ward", "cost": 3},
	"frost": {"name": "SP_FROST", "desc": "SP_FROST_D", "icon": "sp_frost", "cost": 7},
}
const SPELL_ORDER := ["meteor", "heal_wave", "ward", "frost"]
const MANA_MAX := 10.0

# --- Prestige ----------------------------------------------------------------------
const PRESTIGE_LEVEL := 15       # Mindeststufe für den ersten Aufstieg
const PRESTIGE_STEP := 5         # +5 Stufen je weiterem Stern
const STAR_BONUS := 0.25         # +25 % LP/ANG je Stern

# --- Waffen-EP --------------------------------------------------------------------
static func weapon_xp_needed(level: int) -> float:
	return 30.0 * pow(1.16, level - 1)

# --- Stadt: Gebäude -----------------------------------------------------------------
# unlock: Gold zum Freischalten (0 = von Anfang an). cost: Ausbau-Basis, wächst ×growth je Stufe.
const BUILDINGS := {
	"tavern": {"name": "BLD_TAVERN", "desc": "BLD_TAVERN_D", "icon": "mug", "unlock": 0.0, "cost": 120.0, "growth": 2.4, "max": 5, "screen": "tavern"},
	"forge": {"name": "BLD_FORGE", "desc": "BLD_FORGE_D", "icon": "anvil", "unlock": 0.0, "cost": 150.0, "growth": 2.2, "max": 10, "screen": "forge"},
	"store": {"name": "BLD_STORE", "desc": "BLD_STORE_D", "icon": "potion", "unlock": 100.0, "cost": 200.0, "growth": 2.3, "max": 5, "screen": "store"},
	"merchant": {"name": "BLD_MERCHANT", "desc": "BLD_MERCHANT_D", "icon": "bag", "unlock": 350.0, "cost": 400.0, "growth": 2.4, "max": 5, "screen": "merchant"},
	"guild": {"name": "BLD_GUILD", "desc": "BLD_GUILD_D", "icon": "w_sword", "unlock": 700.0, "cost": 700.0, "growth": 2.5, "max": 5, "screen": "guild"},
	"temple": {"name": "BLD_TEMPLE", "desc": "BLD_TEMPLE_D", "icon": "shrine", "unlock": 0.0, "cost": 300.0, "growth": 2.6, "max": 5, "screen": "talents"},
	"treasury": {"name": "BLD_TREASURY", "desc": "BLD_TREASURY_D", "icon": "chest", "unlock": 1500.0, "cost": 1500.0, "growth": 2.2, "max": 10, "screen": ""},
}
const BUILDING_ORDER := ["tavern", "forge", "store", "merchant", "guild", "temple", "treasury"]

## Evolutionsstufe eines Gebäudes (0 = Ruine, 1 = Grundbau, 2 = ausgebaut, 3 = Prachtbau).
## Evolutionsstufe eines Gebäudes: 0 = Ruine, 1 … 5 (Hütte, Haus, Ausgebaut, Prachtbau, Legendär).
## Stufen sind gleichmäßig über die Ausbaustufen verteilt (max 5: jede Stufe; max 10: 1, 3, 6, 8, 10).
static func building_stage(id: String, level: int) -> int:
	if level <= 0:
		return 0
	var mx := int(BUILDINGS[id]["max"])
	var st := 0
	for k in 5:
		if level >= int(round(1.0 + (mx - 1) * k / 4.0)):
			st = k + 1
	return st

static func building_cost(id: String, level: int) -> float:
	var b: Dictionary = BUILDINGS[id]
	if level <= 0:
		return float(b["unlock"])
	return ceil(float(b["cost"]) * 1.8 * pow(float(b["growth"]), level - 1))

## --- Materialien ---------------------------------------------------------------------
## Wo was fällt (siehe Game.roll_mats):
##  - Grundmaterial der Gruft (überall):            Knochen (Aschekrypta), Rostschrott (Kanalisation)
##  - Tiefenmaterial (erst ab Ebene 5):             Grabsilber (Krypta), Ätzschleim (Kanalisation)
##  - Element des Auftrags:                         Glutstein (Feuer), Frostkristall (Eis), Giftdrüse (Gift)
##  - Schwierigkeit ab „Gefährlich“ (Ebene ≥ 3):     Obsidian
##  - Bosse (selten auch Elite):                    Seelenstein
##  - Nur im Abgrund, ganz selten:                  Abyss-Splitter
const MATS := {
	"bone": {"name": "MAT_BONE", "icon": "m_bone", "col": Color("f4f4f4"), "src": "MSRC_BONE"},
	"scrap": {"name": "MAT_SCRAP", "icon": "m_scrap", "col": Color("c28a5a"), "src": "MSRC_SCRAP"},
	"silver": {"name": "MAT_SILVER", "icon": "m_silver", "col": Color("94b0c2"), "src": "MSRC_SILVER"},
	"slime": {"name": "MAT_SLIME", "icon": "m_slime", "col": Color("38b764"), "src": "MSRC_SLIME"},
	"ember": {"name": "MAT_EMBER", "icon": "m_ember", "col": Color("ef7d57"), "src": "MSRC_EMBER"},
	"frost": {"name": "MAT_FROST", "icon": "m_frost", "col": Color("73eff7"), "src": "MSRC_FROST"},
	"venom": {"name": "MAT_VENOM", "icon": "m_venom", "col": Color("a7f070"), "src": "MSRC_VENOM"},
	"obsidian": {"name": "MAT_OBSIDIAN", "icon": "m_obsidian", "col": Color("8a7bd6"), "src": "MSRC_OBSIDIAN"},
	"gem": {"name": "MAT_GEM", "icon": "m_gem", "col": Color("b06cd6"), "src": "MSRC_GEM"},
	"void": {"name": "MAT_VOID", "icon": "m_void", "col": Color("41a6f6"), "src": "MSRC_VOID"},
}
const MAT_ORDER := ["bone", "scrap", "silver", "slime", "ember", "frost", "venom", "obsidian", "gem", "void"]
const DUNGEON_MAT := ["bone", "scrap", "bone", "scrap", "bone", "scrap", "bone"]
const DEEP_MAT := ["silver", "slime", "silver", "slime", "silver", "slime", "silver"]
const DEEP_DEPTH := 5
const OBSIDIAN_TIER := 1
const ELEMENT_MAT := {"fire": "ember", "ice": "frost", "venom": "venom", "gold": "silver"}
## Welches Element-Material ein Gebäude ab dem 4. Ausbau braucht – und welches Tiefenmaterial ab dem 5.
const BUILDING_ELEM := {"tavern": "frost", "forge": "ember", "store": "venom", "merchant": "ember", "guild": "venom", "temple": "frost", "treasury": "ember"}
const BUILDING_DEEP := {"tavern": "silver", "forge": "slime", "store": "slime", "merchant": "silver", "guild": "silver", "temple": "silver", "treasury": "slime"}

static func dungeon_mat(i: int) -> String:
	return DUNGEON_MAT[clampi(i, 0, DUNGEON_MAT.size() - 1)]

static func deep_mat(i: int) -> String:
	return DEEP_MAT[clampi(i, 0, DEEP_MAT.size() - 1)]

## Material-Kosten, um ein Gebäude von Stufe level auf level+1 zu bringen.
## Je höher, desto seltener die Zutaten: Knochen → Schrott → Element → Tiefe → Obsidian → Seelenstein → Abyss.
static func building_mats(id: String, level: int) -> Dictionary:
	var out := {}
	if level <= 0:
		return out
	var L := level + 1
	out["bone"] = int(ceil(3.0 * pow(1.5, L - 2)))
	if L >= 3:
		out["scrap"] = int(ceil(2.0 * pow(1.45, L - 3)))
	if L >= 4:
		out[BUILDING_ELEM.get(id, "ember")] = int(ceil(2.0 * pow(1.4, L - 4)))
	if L >= 5:
		out[BUILDING_DEEP.get(id, "silver")] = int(ceil(2.0 * pow(1.35, L - 5)))
	if L >= 7:
		out["obsidian"] = int(ceil(1.0 * pow(1.35, L - 7)))
	var st := building_stage(id, L)
	if st > building_stage(id, level):
		if st >= 3:
			out["gem"] = st - 2
		if st >= 5:
			out["void"] = 1
	return out

## Waffe eine Stufe hochsetzen: ab Lv 5 Knochen, ab Lv 15 Schrott, ab Lv 25 Grabsilber.
static func weapon_level_mats(w: Dictionary) -> Dictionary:
	var lv := int(w.get("level", 1))
	var out := {}
	if lv >= 5:
		out["bone"] = int(ceil(lv / 5.0))
	if lv >= 15:
		out["scrap"] = int(ceil((lv - 10) / 5.0))
	if lv >= 25:
		out["silver"] = int(ceil((lv - 20) / 5.0))
	return out

## +n schmieden: Schrott, ab +3 Seelenstein, ab +6 Obsidian, ab +9 Abyss-Splitter.
static func upgrade_mats(w: Dictionary) -> Dictionary:
	var pl := int(w.get("plus", 0))
	var out := {"scrap": int(ceil(2.0 * pow(1.4, pl)))}
	if pl >= 3:
		out["gem"] = pl - 2
	if pl >= 6:
		out["obsidian"] = pl - 4
	if pl >= 9:
		out["void"] = 1
	return out

## Kombinieren: Knochen; ab Selten Seelensteine, Episch → Legendär Obsidian, darüber Abyss.
static func merge_mats(rarity: int) -> Dictionary:
	var out := {"bone": 3 * (rarity + 1)}
	if rarity >= 1:
		out["gem"] = rarity
	if rarity >= 2:
		out["obsidian"] = 2 * (rarity - 1)
	if rarity >= 3:
		out["void"] = 1
	return out

## Schatzkammer: Gold pro Stunde (Idle), Lager max. 8 h.
static func treasury_rate(level: int) -> float:
	if level <= 0:
		return 0.0
	return 40.0 * pow(1.9, level - 1)

# --- Krämer: Verbrauchsgüter ----------------------------------------------------------
# where: map = auf der Karte nutzbar, combat = im Kampf
const ITEMS := {
	"potion": {"name": "IT_POTION", "desc": "IT_POTION_D", "icon": "potion", "price": 40.0, "where": "map"},
	"salts": {"name": "IT_SALTS", "desc": "IT_SALTS_D", "icon": "skull", "price": 90.0, "where": "map"},
	"lantern": {"name": "IT_LANTERN", "desc": "IT_LANTERN_D", "icon": "stairs", "price": 60.0, "where": "map"},
	"bomb": {"name": "IT_BOMB", "desc": "IT_BOMB_D", "icon": "coins", "price": 70.0, "where": "combat"},
}
const ITEM_ORDER := ["potion", "bomb", "salts", "lantern"]

# --- Gildenhaus: Rekruten mit Eigenschaften ------------------------------------------
# v = Stärke je Stufe (Gewöhnlich ×1, Selten ×1.5, Episch ×2)
const TRAITS := {
	"tough": {"name": "TR_TOUGH", "desc": "TR_TOUGH_D", "v": 0.20},
	"brutal": {"name": "TR_BRUTAL", "desc": "TR_BRUTAL_D", "v": 0.15},
	"greedy": {"name": "TR_GREEDY", "desc": "TR_GREEDY_D", "v": 0.10},
	"learner": {"name": "TR_LEARNER", "desc": "TR_LEARNER_D", "v": 0.30},
	"blessed": {"name": "TR_BLESSED", "desc": "TR_BLESSED_D", "v": 0.06},
	"smith": {"name": "TR_SMITH", "desc": "TR_SMITH_D", "v": 0.40},
}
const TIER_MULT := [1.0, 1.5, 2.0, 2.6, 3.3]
const TIER_KEYS := ["GR_0", "GR_1", "GR_2", "GR_3", "GR_4"]

# --- Heldengrade: Gewöhnlich, Selten, Episch, Legendär, Heroisch ---------------------
## Grad multipliziert Leben und Angriff (Selten = Grundwert) und die Eigenschaft (TIER_MULT).
const GRADE_MULT := [0.85, 1.0, 1.25, 1.6, 2.1]
const GRADE_COLORS := [Color("94b0c2"), Color("41a6f6"), Color("b55ce0"), Color("ffcd75"), Color("ff5a5a")]
const GRADE_STARS := [1, 2, 3, 4, 5]

## Heldenaufträge an der Gildenwand: Gold rein, zufälliger Held raus.
## odds = Gewichte je Grad (Gewöhnlich … Heroisch); base = Grundpreis.
## Ereignisräume: kleine Entscheidungen (Optionen a/b, Texte EV_<ID>_*)
const EVENTS := {
	"altar": {"col": Color("b13e53")},
	"fountain": {"col": Color("41a6f6")},
	"prisoner": {"col": Color("ef7d57")},
	"idol": {"col": Color("ffcd75")},
	"corpse": {"col": Color("94b0c2")},
}

const COMMISSIONS := {
	"small": {"name": "CM_SMALL", "desc": "CM_SMALL_D", "base": 300.0, "odds": [60.0, 29.0, 9.0, 2.0, 0.0]},
	"grand": {"name": "CM_GRAND", "desc": "CM_GRAND_D", "base": 2400.0, "odds": [0.0, 52.0, 33.0, 12.0, 3.0]},
}
const PITY := 10                      # spätestens jeder 10. Auftrag bringt mindestens Episch

static func hero_grade(hero_id: String) -> int:
	return int(hero_def(hero_id).get("tier", 1))
const NAME_A := ["Bor", "Kal", "Mira", "Ten", "Ul", "Fen", "Rag", "Is", "Dor", "Vel", "Gra", "Sel", "Ash", "Nim", "Tor", "Yra"]
const NAME_B := ["dor", "ka", "wen", "rik", "ma", "nar", "bert", "lin", "gar", "ia", "vik", "olf", "ena", "mund"]
const RECRUIT_ACCENTS := [Color("ef7d57"), Color("41a6f6"), Color("a7f070"), Color("ffcd75"), Color("b13e53"), Color("73eff7"), Color("94b0c2")]

static func recruit_price(tier: int, n_owned: int) -> float:
	return ceil(250.0 * pow(2.2, tier) * pow(1.35, n_owned))

static func playable_dungeons() -> int:
	var n := 0
	for d in DUNGEONS:
		if d["playable"]:
			n += 1
	return n
