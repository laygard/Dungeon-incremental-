extends Node
## Deutsch/Englisch. Texte stehen hier zentral; zur Laufzeit als Translation registriert,
## damit überall tr("SCHLÜSSEL") funktioniert. Format: KEY: [Deutsch, English]

const STRINGS := {
	# --- Allgemein ---
	"GAME_TITLE": ["GIER & GRUFT", "GREED & GRAVE"],
	"HUB_SUB": ["Das Lager am Rand der Gruft.", "The camp at the edge of the grave."],
	"OK": ["Verstanden", "Got it"],
	"BACK": ["Zurück", "Back"],
	"GOLD": ["Gold", "gold"],
	"SOULS": ["Seelen", "Souls"],
	"VAULT": ["Tresor", "Vault"],
	"LV": ["Lv", "Lv"],
	"ITEMS": ["Waffen", "weapons"],
	"MAXED": ["Maximal", "Maxed"],
	"BUY_FOR": ["Kaufen: %s %s", "Buy: %s %s"],
	"ELITE": ["Elite-", "Elite"],
	"DEAD": ["TOT", "DEAD"],
	"BLOCK_SHORT": ["Block", "Block"],
	"ENERGY": ["Energie", "Energy"],

	# --- Story (Beiwerk) ---
	"STORY_INTRO_T": ["Die Schuld", "The Debt"],
	"STORY_INTRO": [
		"Ihr wart Söldner. Gute Söldner. Dann kam das Würfelspiel mit dem Fremden mit den Hörnern.\n\nJetzt schuldet eure Truppe dem Dämon VORRAX 66.666 Gold. Er nimmt Zahlungen in Gold – oder in Seelen.\n\nUnter euch liegt die Gruft. Voll mit Gold. Voll mit Tod.\nNehmt, was ihr tragen könnt. Und wisst, wann ihr aufhören müsst.",
		"You were mercenaries. Good ones. Then came the dice game with the stranger with horns.\n\nNow your crew owes the demon VORRAX 66,666 gold. He accepts payment in gold – or in souls.\n\nBeneath you lies the grave. Full of gold. Full of death.\nTake what you can carry. And know when to stop."],
	"STORY_FAVOR_T": ["Vorrax grinst", "Vorrax grins"],
	"STORY_FAVOR": ["„Pünktlich. Das mag ich.“\nDie Gunst des Dämons steigt: +5 % Gold pro Gunst-Stufe.", "\"Punctual. I like that.\"\nThe demon's favor rises: +5% gold per favor level."],
	"STORY_DEBT_PAID_T": ["Schuld beglichen?", "Debt paid?"],
	"STORY_DEBT_PAID": ["Vorrax lacht, bis die Wände bluten.\n„Und jetzt … die Zinsen.“\nDie nächste Schuld ist sechsmal so hoch.", "Vorrax laughs until the walls bleed.\n\"And now… the interest.\"\nThe next debt is six times higher."],
	"DEBT_TITLE": ["Schuld bei Vorrax · Stufe %d", "Debt to Vorrax · Tier %d"],
	"DEBT_PAY": ["Tilgen (gesamter Tresor)", "Pay (entire vault)"],
	"FAVOR": ["Gunst: %d  (+%d %% Gold)", "Favor: %d  (+%d%% gold)"],

	# --- Lager ---
	"BTN_DESCEND": ["IN DIE GRUFT", "INTO THE GRAVE"],
	"BTN_HEROES": ["Helden & Schmiede", "Heroes & Forge"],
	"BTN_TALENTS": ["Seelen-Altar", "Soul Altar"],
	"BTN_LANG": ["Sprache: Deutsch", "Language: English"],
	"BTN_RESET": ["Spielstand löschen", "Reset save"],
	"RESET_T": ["Sicher?", "Sure?"],
	"RESET_CONFIRM": ["Tippe nochmal auf „Spielstand löschen“, um ALLES zu löschen.", "Tap \"Reset save\" again to delete EVERYTHING."],
	"HUB_RUNS": ["Abstiege bisher: %d", "Descents so far: %d"],

	# --- Dungeons ---
	"DUNGEONS_T": ["Die Dungeon-Kette", "The Dungeon Chain"],
	"DUNGEONS_SUB": ["Besiege den Boss, um den nächsten Dungeon zu öffnen.", "Defeat the boss to open the next dungeon."],
	"DG_INFO": ["%d Etagen + Boss · Gegnerstärke ×%s", "%d floors + boss · enemy power ×%s"],
	"DG_BEST": ["Tiefste Etage: %d", "Deepest floor: %d"],
	"DG_LOCKED": ["Gesperrt – besiege zuerst den vorherigen Boss.", "Locked – defeat the previous boss first."],
	"BTN_ENTER": ["Betreten", "Enter"],
	"DG_SOON": ["Noch versiegelt … (kommt in einer späteren Version)", "Still sealed… (coming in a later version)"],
	"DG_CRYPT": ["Aschekrypta", "Ash Crypt"],
	"DG_CRYPT_D": ["Untote, die nicht liegen bleiben. Skelette stehen einmal wieder auf.", "Undead that won't stay down. Skeletons rise once more."],
	"DG_SEWER": ["Rattenkönigs Unterstadt", "Rat King's Undercity"],
	"DG_SEWER_D": ["Gift in jedem Biss. Schwärme und Seuchendoktoren.", "Poison in every bite. Swarms and plague doctors."],
	"DG_CATHEDRAL": ["Die Ertrunkene Kathedrale", "The Drowned Cathedral"],
	"DG_MINES": ["Glutminen von Karrag", "Embermines of Karrag"],
	"DG_MARKET": ["Schwarzmarkt der Verdammten", "Black Market of the Damned"],
	"DG_MIRROR": ["Spiegelabgrund", "Mirror Abyss"],
	"DG_MAW": ["Gierschlund", "The Greedmaw"],

	# --- Run ---
	"FLOOR_OF": ["Etage %d/%d", "Floor %d/%d"],
	"ABYSS_FLOOR": ["TIEFE %d", "ABYSS %d"],
	"BAG": ["Beutel", "Bag"],
	"GREED": ["Gier", "Greed"],
	"DOORS_T": ["Wähle eine Tür", "Choose a door"],
	"BOSS_DOOR_T": ["Der Boss wartet.", "The boss awaits."],
	"DOORS_SUB": ["Was hinter den Türen liegt, ahnst du nur.", "You can only guess what lies behind the doors."],
	"DOOR_FIGHT": ["KAMPF", "FIGHT"],
	"DOOR_FIGHT_D": ["Normale Gegner, normale Beute.", "Regular foes, regular loot."],
	"DOOR_ELITE": ["ELITE", "ELITE"],
	"DOOR_ELITE_D": ["Harter Gegner. Doppelte Beute + sichere Waffe.", "Tough foe. Double loot + guaranteed weapon."],
	"DOOR_BOSS": ["BOSS", "BOSS"],
	"DOOR_BOSS_D": ["Sieg öffnet den nächsten Dungeon.", "Victory opens the next dungeon."],
	"DOOR_TREASURE": ["SCHATZKAMMER", "TREASURE VAULT"],
	"DOOR_TREASURE_D": ["Gold ohne Kampf. Vielleicht eine Waffe.", "Gold without a fight. Maybe a weapon."],
	"DOOR_GAMBLE": ["GOBLIN-HÖHLE", "GOBLIN DEN"],
	"DOOR_GAMBLE_D": ["Würfel und Truhen. Truhenspiel hier ohne Limit.", "Dice and chests. Chest game unlimited here."],
	"DOOR_SHRINE": ["SCHREIN", "SHRINE"],
	"DOOR_SHRINE_D": ["Heilt die Party und weckt Gefallene.", "Heals the party and revives the fallen."],
	"BTN_FLEE": ["Mit dem Beutel abhauen", "Run off with the bag"],

	# --- Kampf ---
	"VS_LINE": ["— — — —   GEGEN   — — — —", "— — — —   VERSUS   — — — —"],
	"BTN_SWAP": ["Platz tauschen [1]", "Swap row [1]"],
	"BTN_END_TURN": ["Zug beenden", "End turn"],
	"HINT_PICK_ABILITY": ["%s: Fähigkeit wählen. Andere Helden antippen zum Wechseln.", "%s: choose an ability. Tap another hero to switch."],
	"HINT_PICK_TARGET": ["» Ziel antippen", "» Tap a target"],
	"HINT_SWAPPED": ["Plätze getauscht.", "Rows swapped."],
	"BOSS_BANNER": ["BOSS!", "BOSS!"],
	"WIN_BANNER": ["SIEG.", "VICTORY."],
	"LOSE_BANNER": ["AUSGELÖSCHT.", "WIPED OUT."],
	"SFX_HIT": ["KRACK!|BAM!|ZACK!|WUMM!|KNIRSCH!", "CRACK!|BAM!|WHACK!|THUD!|CRUNCH!"],
	"R_OVER": ["Der Kampf ist vorbei.", "The fight is over."],
	"R_DEAD": ["Dieser Held ist gefallen.", "This hero has fallen."],
	"R_STUNNED": ["Betäubt – setzt diesen Zug aus.", "Stunned – skips this turn."],
	"R_ENERGY": ["Nicht genug Energie.", "Not enough energy."],
	"R_COOLDOWN": ["Lädt noch auf.", "Still on cooldown."],
	"R_BACKROW": ["Nahkampf nur aus der vorderen Reihe.", "Melee only from the front row."],
	"TXT_HEADS": ["KOPF! ×2", "HEADS! ×2"],
	"TXT_TAILS": ["Zahl … ×½", "Tails… ×½"],
	"TXT_DICE": ["W6: %d", "D6: %d"],
	"TXT_ENERGY_WIN": ["+2 ENERGIE!", "+2 ENERGY!"],
	"TXT_ENERGY_LOSE": ["Pech gehabt.", "Bad luck."],
	"TXT_REVIVE": ["STEHT WIEDER AUF!", "RISES AGAIN!"],
	"TXT_STUNNED": ["betäubt", "stunned"],
	"TXT_BLOCKED": ["GEBLOCKT", "BLOCKED"],
	"TXT_DEATH": ["ERLEDIGT", "DOWN"],

	# --- Absichten ---
	"IN_ATTACK": ["Angriff", "Attack"],
	"IN_ATTACK_ALL": ["Flächenangriff", "Sweep"],
	"IN_BLOCK": ["Block", "Block"],
	"IN_GUARD_ALL": ["Schützt alle", "Guards all"],
	"IN_WEAK": ["Schwächen", "Weaken"],
	"IN_BURN": ["Brand", "Burn"],
	"IN_BURN_ALL": ["Aschesturm", "Ash storm"],
	"IN_POISON": ["Gift", "Poison"],
	"IN_POISON_ALL": ["Seuchenwolke", "Plague cloud"],
	"IN_HEAL_ALLIES": ["Heilt", "Heals"],

	# --- Status ---
	"ST_BURN": ["Brand", "Burn"],
	"ST_POISON": ["Gift", "Poison"],
	"ST_STUN": ["Betäubt", "Stunned"],
	"ST_VULN": ["Verwundbar", "Vulnerable"],
	"ST_WEAK": ["Schwach", "Weak"],
	"ST_TAUNT": ["Provoziert", "Taunting"],
	"ST_UNDEAD": ["Untot", "Undead"],

	# --- Klassen & Helden ---
	"CL_WARRIOR": ["Krieger", "Warrior"],
	"CL_ROGUE": ["Schurke", "Rogue"],
	"CL_MAGE": ["Magierin", "Mage"],
	"CL_GAMBLER": ["Glücksritter", "Gambler"],
	"HERO_BRAKKA": ["Brakka", "Brakka"],
	"HERO_FINN": ["Finn Fingerflink", "Finn Quickfingers"],
	"HERO_MIRABELL": ["Mirabell", "Mirabell"],
	"HERO_LOU": ["Lucky Lou", "Lucky Lou"],
	"HERO_LINE": ["Lv %d · LP %s · ANG %s", "Lv %d · HP %s · ATK %s"],

	# --- Waffen ---
	"WT_SWORD": ["Schwert & Schild", "Sword & Shield"],
	"WT_DAGGERS": ["Dolche", "Daggers"],
	"WT_STAFF": ["Stab", "Staff"],
	"WT_DICE": ["Würfel-Handschuh", "Dice Gauntlet"],
	"RAR_0": ["Gewöhnlich", "Common"],
	"RAR_1": ["Selten", "Rare"],
	"RAR_2": ["Episch", "Epic"],
	"RAR_3": ["Legendär", "Legendary"],
	"RAR_4": ["Mythisch", "Mythic"],

	# --- Fähigkeiten ---
	"AB_SLASH": ["Hieb", "Slash"],
	"AB_SLASH_D": ["Nahkampf: 100 % Schaden.", "Melee: 100% damage."],
	"AB_BULWARK": ["Bollwerk", "Bulwark"],
	"AB_BULWARK_D": ["Ganze Party erhält Block (70 % ANG).", "Whole party gains block (70% ATK)."],
	"AB_SHIELD_BASH": ["Schildstoß", "Shield Bash"],
	"AB_SHIELD_BASH_D": ["60 % Schaden, Block für sich, provoziert alle Gegner.", "60% damage, self block, taunts all enemies."],
	"AB_CLEAVE": ["Spalter", "Cleave"],
	"AB_CLEAVE_D": ["Trifft alle Gegner in der vorderen Reihe (90 %).", "Hits all front-row enemies (90%)."],
	"AB_STAB": ["Stich", "Stab"],
	"AB_STAB_D": ["90 % Schaden, 30 % Chance auf Doppelschaden.", "90% damage, 30% chance to deal double."],
	"AB_PICKPOCKET": ["Taschendieb", "Pickpocket"],
	"AB_PICKPOCKET_D": ["50 % Schaden und stiehlt Gold direkt in den Beutel.", "50% damage and steals gold straight into the bag."],
	"AB_THROW_KNIFE": ["Wurfmesser", "Throwing Knife"],
	"AB_THROW_KNIFE_D": ["Fernkampf 70 %, Ziel wird verwundbar (+50 % Schaden).", "Ranged 70%, target becomes vulnerable (+50% damage)."],
	"AB_POISON_BLADE": ["Giftklinge", "Poison Blade"],
	"AB_POISON_BLADE_D": ["60 % Schaden + Gift für 3 Züge.", "60% damage + poison for 3 turns."],
	"AB_FIREBOLT": ["Feuerpfeil", "Firebolt"],
	"AB_FIREBOLT_D": ["90 % Schaden + Brand.", "90% damage + burn."],
	"AB_FROST_NOVA": ["Frostnova", "Frost Nova"],
	"AB_FROST_NOVA_D": ["Alle Gegner: 50 % Schaden + Schwäche.", "All enemies: 50% damage + weak."],
	"AB_FIREBALL": ["Feuerball", "Fireball"],
	"AB_FIREBALL_D": ["Alle Gegner: 100 % Schaden + Brand.", "All enemies: 100% damage + burn."],
	"AB_ARCANE_SHIELD": ["Arkanschild", "Arcane Shield"],
	"AB_ARCANE_SHIELD_D": ["Ein Verbündeter erhält Block (90 % ANG).", "One ally gains block (90% ATK)."],
	"AB_COIN_SHOT": ["Münzschuss", "Coin Shot"],
	"AB_COIN_SHOT_D": ["Münzwurf: Kopf ×2 Schaden, Zahl ×½.", "Coin flip: heads ×2 damage, tails ×½."],
	"AB_LUCKY_POTION": ["Glückstrank", "Lucky Potion"],
	"AB_LUCKY_POTION_D": ["Heilt einen Verbündeten – wie viel, entscheidet das Glück.", "Heals an ally – luck decides how much."],
	"AB_LOADED_DICE": ["Gezinkte Würfel", "Loaded Dice"],
	"AB_LOADED_DICE_D": ["Schaden = W6 × 40 %. Bei einer 6: Betäubung!", "Damage = D6 × 40%. On a 6: stun!"],
	"AB_DOUBLE_OR_NOTHING": ["Doppelt oder nichts", "Double or Nothing"],
	"AB_DOUBLE_OR_NOTHING_D": ["50 %: +2 Energie. 50 %: verliert 15 % LP.", "50%: +2 energy. 50%: lose 15% HP."],

	# --- Gegner ---
	"EN_SKELETON": ["Skelett", "Skeleton"],
	"EN_GHOUL": ["Ghul", "Ghoul"],
	"EN_BONE_HOUND": ["Knochenhund", "Bone Hound"],
	"EN_CULTIST": ["Aschekultist", "Ash Cultist"],
	"EN_ASH_LORD": ["Der Aschenfürst", "The Ash Lord"],
	"EN_RAT": ["Kanalratte", "Sewer Rat"],
	"EN_RATMAN": ["Rattenmensch", "Ratman"],
	"EN_SLIME": ["Kloakenschleim", "Sewer Slime"],
	"EN_PLAGUE_DOC": ["Seuchendoktor", "Plague Doctor"],
	"EN_RAT_KING": ["Der Rattenkönig", "The Rat King"],

	# --- Entscheidung ---
	"LOOT_GOLD": ["Beute: +%s Gold in den Beutel", "Loot: +%s gold into the bag"],
	"LOOT_WEAPON": ["Waffe gefunden: %s", "Weapon found: %s"],
	"LEVEL_UP": ["%s steigt auf!", "%s levels up!"],
	"DUNGEON_UNLOCKED": ["Der nächste Dungeon ist offen!", "The next dungeon is open!"],
	"SHRINE_DONE": ["Der Schrein heilt deine Party.", "The shrine heals your party."],
	"ROOM_DONE": ["Raum erledigt.", "Room cleared."],
	"SAFE_VAULT": ["Sicher im Tresor: %s Gold", "Safe in vault: %s gold"],
	"AT_RISK": ["IM RISIKO: %s Gold + %d Waffen", "AT RISK: %s gold + %d weapons"],
	"NEXT_PREVIEW": ["Nächste Etage: ~%s Gold pro Kampf · Gegner ×%s stärker", "Next floor: ~%s gold per fight · enemies ×%s stronger"],
	"PARTY_ALIVE": ["Helden am Leben: %d/4", "Heroes alive: %d/4"],
	"BTN_BANK": ["SICHERN", "BANK IT"],
	"BTN_BANK_D": ["Alles in den Tresor. Run endet.", "Everything to the vault. Run ends."],
	"SHARE_LINE": ["TEILEN: %d %% sichern (%s) · %s bleibt im Spiel", "SPLIT: bank %d%% (%s) · %s stays in play"],
	"BTN_SHARE": ["Teilen (+ alle Waffen sichern)", "Split (+ bank all weapons)"],
	"BTN_ALLIN": ["ALLES SETZEN", "GO ALL IN"],
	"BTN_ALLIN_D": ["Spiele mit dem Goblin um deinen Beutel.", "Gamble your bag against the goblin."],
	"BTN_DEEPER": ["TIEFER", "GO DEEPER"],
	"BTN_ABYSS": ["IN DIE TIEFE", "INTO THE ABYSS"],
	"BTN_DEEPER_D": ["Gier steigt auf %d. Tod = Beutel weg.", "Greed rises to %d. Death = bag lost."],

	# --- Glücksspiel ---
	"GAMBLE_T": ["Alles setzen", "All In"],
	"GAMBLE_SUB": ["Ein Goblin mit schiefen Zähnen deutet auf deinen Beutel.", "A goblin with crooked teeth points at your bag."],
	"GAMBLE_ROOM_T": ["Goblin-Höhle", "Goblin Den"],
	"GAMBLE_ROOM_SUB": ["Hier wird gespielt. Die Truhen dürfen beliebig oft.", "They play here. Chests as often as you like."],
	"STAKE_LINE": ["Einsatz: %s Gold (%d %% des Beutels)", "Stake: %s gold (%d%% of bag)"],
	"GM_DICE": ["GOBLIN-WÜRFEL", "GOBLIN DICE"],
	"GM_DICE_D": ["2W6 gegen den Goblin. Höher gewinnt ×2, Gleichstand gewinnt der Goblin. Chance: %s", "2D6 vs. the goblin. Higher wins ×2, goblin wins ties. Chance: %s"],
	"GM_CHEST": ["MIMIK-TRUHEN", "MIMIC CHESTS"],
	"GM_CHEST_D": ["Drei Truhen: ×3, ×1,5 – und eine Mimik, die alles frisst.", "Three chests: ×3, ×1.5 – and a mimic that eats it all."],
	"GM_CHEST_USED": ["(nur 1× pro Run – außer in der Goblin-Höhle)", "(once per run – except in the Goblin Den)"],
	"DICE_YOU": ["Du:      %d + %d", "You:     %d + %d"],
	"DICE_GOBLIN": ["Goblin: %d + %d", "Goblin: %d + %d"],
	"WIN_X": ["GEWONNEN! +%s", "WON! +%s"],
	"LOSE_X": ["Verloren. -%s", "Lost. -%s"],
	"PICK_CHEST": ["Wähle eine Truhe.", "Pick a chest."],
	"CHEST": ["Truhe", "Chest"],
	"YOUR_PICK": ["(deine Wahl)", "(your pick)"],
	"MIMIC": ["MIMIK!", "MIMIC!"],
	"MIMIC_BITE": ["Die Mimik frisst %s Gold.", "The mimic eats %s gold."],
	"BTN_AGAIN": ["Nochmal", "Again"],
	"BTN_LEAVE_TABLE": ["Zurück zur Entscheidung", "Back to the decision"],

	# --- Run-Ende ---
	"END_DIED_T": ["GEFALLEN.", "FALLEN."],
	"END_DIED": ["Die Gruft behält, was ihr nicht gesichert habt.", "The grave keeps what you didn't bank."],
	"END_SAFE_T": ["ZURÜCK IM LAGER", "BACK AT CAMP"],
	"END_SAFE": ["Ihr habt gewusst, wann Schluss ist.", "You knew when to stop."],
	"END_DEPTH": ["Erreichte Etage: %d", "Floor reached: %d"],
	"END_LOST": ["Verloren: %s Gold, %d Waffen", "Lost: %s gold, %d weapons"],
	"END_GOLD": ["Gesichert: %s Gold", "Banked: %s gold"],
	"END_ITEMS": ["+%d Waffen ins Lager", "+%d weapons to camp"],
	"END_SOULS": ["+%s Seelen", "+%s souls"],
	"BTN_TO_CAMP": ["Zum Lager", "To camp"],

	# --- Helden & Schmiede ---
	"HEROES_T": ["Helden & Schmiede", "Heroes & Forge"],
	"SPARE_WEAPONS": ["Ungenutzte Waffen: %d", "Unused weapons: %d"],
	"BTN_EQUIP_BEST": ["Beste ausrüsten", "Equip best"],
	"BTN_MELT": ["Einschmelzen (+%s)", "Melt down (+%s)"],
	"BTN_WLEVEL": ["Waffe +1 Lv\n%s Gold", "Weapon +1 Lv\n%s gold"],
	"BTN_UPGRADE": ["Verbessern +%d\n%s · %s", "Upgrade +%d\n%s · %s"],
	"BTN_SWITCH": ["Waffe wechseln (%d)", "Switch weapon (%d)"],
	"UPG_OK": ["Erfolg! Waffe ist jetzt +%d.", "Success! Weapon is now +%d."],
	"UPG_FAIL": ["Fehlschlag. Das Gold ist weg.", "Failed. The gold is gone."],
	"UPG_DOWN": ["Fehlschlag! Waffe fällt auf +%d.", "Failed! Weapon drops to +%d."],

	# --- Talente ---
	"TALENTS_T": ["Seelen-Altar", "Soul Altar"],
	"TL_HP": ["Zähe Söldner", "Tough Mercs"],
	"TL_HP_D": ["+8 % Lebenspunkte für alle Helden pro Stufe.", "+8% HP for all heroes per level."],
	"TL_ATK": ["Blutdurst", "Bloodlust"],
	"TL_ATK_D": ["+8 % Angriff für alle Helden pro Stufe.", "+8% attack for all heroes per level."],
	"TL_GOLD": ["Goldgier", "Gold Greed"],
	"TL_GOLD_D": ["+10 % Gold aus allen Quellen pro Stufe.", "+10% gold from all sources per level."],
	"TL_DICE": ["Gezinkte Würfel", "Loaded Dice"],
	"TL_DICE_D": ["Deine Würfel beim Goblin zeigen mindestens 2 (Stufe 1) bzw. 3 (Stufe 2).", "Your goblin dice always show at least 2 (level 1) or 3 (level 2)."],
	"TL_ENERGY": ["Fünfte Kraft", "Fifth Force"],
	"TL_ENERGY_D": ["+1 Energie pro Kampfzug.", "+1 energy per combat turn."],
}

var _translations := {}


func _ready() -> void:
	_register()

func _register() -> void:
	if not _translations.is_empty():
		return
	for idx in 2:
		var loc := "de" if idx == 0 else "en"
		var t := Translation.new()
		t.locale = loc
		for k in STRINGS.keys():
			t.add_message(k, STRINGS[k][idx])
		TranslationServer.add_translation(t)
		_translations[loc] = t

## Leerer Wert = Systemsprache (Deutsch, wenn Gerät auf Deutsch steht, sonst Englisch).
func apply_locale(loc: String) -> void:
	_register()
	if loc == "":
		loc = "de" if OS.get_locale_language() == "de" else "en"
	TranslationServer.set_locale(loc)
