extends Node
## Globaler Spielzustand: Speicherstand, Meta-Progression, Run-Ablauf.

signal changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var data: Dictionary = {}
var run: RunState = null
var rng := RandomNumberGenerator.new()
var persist := true            # Tests schalten das Speichern ab
var time_offset := 0.0         # Tests können damit "in die Zukunft reisen"


func _ready() -> void:
	rng.randomize()
	load_game()
	I18n.apply_locale(String(data.get("locale", "")))


# --- Speichern / Laden ------------------------------------------------------------
func default_data() -> Dictionary:
	var d := {
		"version": SAVE_VERSION,
		"vault": 0.0, "souls": 0.0,
		"debt_tier": 1, "debt_paid": 0.0, "favor": 0,
		"heroes": {}, "weapons": [],
		"talents": {"hp": 0, "atk": 0, "gold": 0, "dice": 0, "energy": 0, "xp": 0, "loot": 0, "mana": 0, "spell": 0, "pouch": 0, "vaultx": 0},
		"unlocked": 1, "best": {},
		"locale": "", "intro_seen": false, "tut": {}, "tut_off": false, "missions_done": [], "max_tier": 0, "daily": {}, "next_uid": 1, "runs": 0,
		"party": Defs.START_PARTY.duplicate(), "bosses": [],
		"expeditions": [], "wounded": {}, "run": null,
		"hired": [], "recruits": [], "buildings": {"tavern": 1, "forge": 1, "temple": 1},
		"consumables": {"potion": 1}, "treasury_t": 0.0,
		"merchant": {}, "guild": {},
		"seals": 0, "pacts": 0, "pact": {}, "pact_paid": 0.0, "pity": 0, "commissions": 0,
		"mats": {},
	}
	for h in Defs.HEROES:
		var cls: Dictionary = Defs.CLASSES[h["class"]]
		var uid: int = d["next_uid"]
		d["next_uid"] = uid + 1
		d["weapons"].append({"uid": uid, "type": cls["weapon"], "rarity": 0, "level": 1, "plus": 0, "xp": 0.0})
		d["heroes"][h["id"]] = {"level": 1, "xp": 0.0, "weapon": uid, "stars": 0}
	return d

func load_game() -> void:
	data = default_data()
	_load_file()
	# ältere Spielstände: seltene Waffen bekommen nachträglich Beinamen und Boni
	for w in data["weapons"]:
		ItemGen.ensure(w)
	sync_recruits()

func _load_file() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in parsed.keys():
			data[k] = parsed[k]
		# Spielstände von vor dem Solo-Start: Start-Helden gelten als angeheuert
		if not parsed.has("hired"):
			data["hired"] = ["finn", "mirabell", "lou", "sera"]
		# Fehlende Felder/Helden/Talente nach Updates ergänzen
		var fresh := default_data()
		for k in fresh.keys():
			if not data.has(k):
				data[k] = fresh[k]
		for h in Defs.HEROES:
			if not data["heroes"].has(h["id"]):
				var w := {"uid": 0, "type": Defs.CLASSES[h["class"]]["weapon"], "rarity": 0, "level": 1, "plus": 0}
				add_weapon(w)
				data["heroes"][h["id"]] = {"level": 1, "xp": 0.0, "weapon": w["uid"]}
		for t in fresh["talents"].keys():
			if not data["talents"].has(t):
				data["talents"][t] = 0
		# Waffen-Zahlen wieder zu int (JSON kennt nur float)
		for w in data["weapons"]:
			for k in ["uid", "rarity", "level", "plus"]:
				w[k] = int(w[k])
			w["xp"] = float(w.get("xp", 0.0))
		for hid in data["heroes"].keys():
			data["heroes"][hid]["stars"] = int(data["heroes"][hid].get("stars", 0))
			data["heroes"][hid]["level"] = int(data["heroes"][hid]["level"])
		for k in data["buildings"].keys():
			data["buildings"][k] = int(data["buildings"][k])
		for k in data["consumables"].keys():
			data["consumables"][k] = int(data["consumables"][k])
		for k in data["pact"].keys():
			data["pact"][k] = int(data["pact"][k])
		data["seals"] = int(data["seals"])
		for k in data["mats"].keys():
			data["mats"][k] = int(data["mats"][k])
		data["pacts"] = int(data["pacts"])
		if data.get("run") is Dictionary:
			run = RunState.from_dict(data["run"])
			# alter Spielstand ohne Karte → Etage neu erzeugen
			if run.map.is_empty() and not run.resolved and run.in_combat == "":
				gen_doors()

func save_game() -> void:
	if not persist:
		changed.emit()
		return
	data["run"] = run.to_dict() if run else null
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
	changed.emit()

func reset_game() -> void:
	var loc: String = data.get("locale", "")
	data = default_data()
	data["locale"] = loc
	data["intro_seen"] = true
	run = null
	sync_recruits()
	save_game()


# --- Helden & Waffen -------------------------------------------------------------
func hero(hid: String) -> Dictionary:
	return data["heroes"][hid]

## Evolutionsstufe eines Helden (fürs Bild): 0 Rekrut · 1 Veteran (Lv 10) · 2 Elite (1 Stern)
## · 3 Champion (2 Sterne) · 4 Legende (4 Sterne).
func hero_evo(hid: String) -> int:
	if not data["heroes"].has(hid):
		return 0
	var st := int(hero(hid).get("stars", 0))
	if st >= 4:
		return 4
	if st >= 2:
		return 3
	if st >= 1:
		return 2
	return 1 if hero_level(hid) >= 10 else 0

## Evolutionsstufe einer Waffe: Seltenheit, ab +5 eine Stufe mehr (max. 4).
static func weapon_evo(w: Dictionary) -> int:
	if w.is_empty():
		return 0
	return mini(4, int(w.get("rarity", 0)) + (1 if int(w.get("plus", 0)) >= 5 else 0))

func hero_level(hid: String) -> int:
	return int(hero(hid)["level"])

func weapon_by_uid(uid) -> Dictionary:
	for w in data["weapons"]:
		if int(w["uid"]) == int(uid):
			return w
	return {}

func hero_weapon(hid: String) -> Dictionary:
	return weapon_by_uid(hero(hid)["weapon"])

func talent(id: String) -> int:
	return int(data["talents"].get(id, 0))

## Heldenpfad einer Klasse: Multiplikator auf Angriff und Leben.
func path_mult(cls: String) -> float:
	return 1.0 + Defs.PATH_POWER * talent("p_%s_power" % cls) + Defs.PATH_MASTER * talent("p_%s_master" % cls)

## Heldenpfad-Boni auf eine Kampfeinheit übertragen (Signatur, Passiv, Verstärkung).
func apply_path(u: Combat.Unit, cls: String) -> void:
	if not Defs.PATH_SIG.has(cls):
		return
	var sig: String = Defs.PATH_SIG[cls]
	if talent("p_%s_sig" % cls) >= 1 and not u.abilities.has(sig):
		u.abilities.insert(0, sig)
		u.ab_boost[sig] = 1.0 + Defs.PATH_SIGUP * talent("p_%s_sigup" % cls)
	var pl := talent("p_%s_passive" % cls)
	if pl > 0:
		var v := float(Defs.PASSIVE_PER[Defs.PATH_PASSIVE[cls]]) * pl
		match String(Defs.PATH_PASSIVE[cls]):
			"start_block":
				u.start_block = v
			"thorns":
				u.reflect = v
			"lifesteal":
				u.lifesteal = v
			"crit":
				u.crit_bonus = v

func hero_stats(hid: String) -> Dictionary:
	var cls: Dictionary = Defs.CLASSES[Defs.class_of(hid)]
	var lvl := hero_level(hid)
	var lm := pow(Defs.HERO_LEVEL_GROWTH, lvl - 1)
	var w := hero_weapon(hid)
	var star := (1.0 + Defs.STAR_BONUS * int(hero(hid).get("stars", 0))) * pact_mult("power") * float(Defs.GRADE_MULT[clampi(Defs.hero_grade(hid), 0, 4)]) * path_mult(Defs.class_of(hid))
	return {
		"max_hp": ceilf(float(cls["hp"]) * lm * star * (1.0 + 0.08 * talent("hp") + tbonus("hp")) * (1.0 + trait_value(hid, "tough")) * (1.0 + ItemGen.bonus(w, "hp"))),
		"atk": float(cls["atk"]) * lm * star * Defs.weapon_mult(w) * (1.0 + 0.08 * talent("atk") + tbonus("atk")) * (1.0 + trait_value(hid, "brutal")) * (1.0 + ItemGen.bonus(w, "atk")),
	}

## Stärke einer Eigenschaft eines Helden (0 wenn er sie nicht hat).
func trait_value(hid: String, trait_id: String) -> float:
	var h := Defs.hero_def(hid)
	var n := 0
	if String(h.get("trait", "")) == trait_id:
		n += 1
	if String(h.get("trait2", "")) == trait_id:
		n += 1
	if n == 0:
		return 0.0
	return float(n) * float(Defs.TRAITS[trait_id]["v"]) * float(Defs.TIER_MULT[int(h.get("tier", 0))])

func party_trait(trait_id: String) -> float:
	var t := 0.0
	if run:
		for hid in run.party:
			t += trait_value(hid, trait_id)
	return t

# --- Prestige (Aufstieg) ----------------------------------------------------------------
func prestige_level(hid: String) -> int:
	return Defs.PRESTIGE_LEVEL + Defs.PRESTIGE_STEP * int(hero(hid).get("stars", 0))

func can_prestige(hid: String) -> bool:
	return hero_level(hid) >= prestige_level(hid) and not (run and run.party.has(hid))

func prestige(hid: String) -> bool:
	if not can_prestige(hid):
		return false
	var h := hero(hid)
	h["stars"] = int(h.get("stars", 0)) + 1
	h["level"] = 1
	h["xp"] = 0.0
	save_game()
	return true

func add_xp(hid: String, amount: float) -> int:
	var h := hero(hid)
	h["xp"] = float(h["xp"]) + amount * (1.0 + trait_value(hid, "learner")) * (1.0 + ItemGen.bonus(hero_weapon(hid), "xp")) * (1.0 + 0.08 * talent("xp") + tbonus("xp")) * pact_mult("xp")
	var ups := 0
	while float(h["xp"]) >= Defs.xp_needed(int(h["level"])):
		h["xp"] = float(h["xp"]) - Defs.xp_needed(int(h["level"]))
		h["level"] = int(h["level"]) + 1
		ups += 1
	return ups

func weapon_name(w: Dictionary) -> String:
	if w.is_empty():
		return "-"
	var s := "%s %s" % [tr(Defs.RARITY_KEYS[int(w["rarity"])]), ItemGen.title(w)]
	s += "  " + tr("LV") + " " + str(int(w["level"]))
	if int(w["plus"]) > 0:
		s += "  +" + str(int(w["plus"]))
	return s

func hero_for_weapon_type(wtype: String) -> String:
	for h in Defs.all_heroes():
		if Defs.CLASSES[h["class"]]["weapon"] == wtype:
			return h["id"]
	return ""

func equipped_uids() -> Array:
	var arr: Array = []
	for hid in data["heroes"].keys():
		arr.append(int(data["heroes"][hid]["weapon"]))
	return arr

func spare_weapons() -> Array:
	var eq := equipped_uids()
	return data["weapons"].filter(func(w): return not eq.has(int(w["uid"])))

func weapons_of_type(wtype: String) -> Array:
	return data["weapons"].filter(func(w): return w["type"] == wtype)

func cycle_weapon(hid: String) -> void:
	var wtype: String = Defs.CLASSES[Defs.class_of(hid)]["weapon"]
	var list := weapons_of_type(wtype)
	if list.size() < 2:
		return
	list.sort_custom(func(a, b): return Defs.weapon_mult(a) > Defs.weapon_mult(b))
	var cur := int(hero(hid)["weapon"])
	var idx := 0
	for i in list.size():
		if int(list[i]["uid"]) == cur:
			idx = i
	hero(hid)["weapon"] = int(list[(idx + 1) % list.size()]["uid"])
	save_game()

## Helden (freigeschaltet), die diese Waffenart führen.
func heroes_for_type(wtype: String) -> Array:
	return unlocked_heroes().filter(func(hid): return String(Defs.CLASSES[Defs.class_of(hid)]["weapon"]) == wtype)

## Verbesserungen übertragen kostet die Hälfte der nächsten Verbesserung der alten Waffe.
func transfer_cost(old_w: Dictionary) -> float:
	if old_w.is_empty() or int(old_w["plus"]) <= 0:
		return 0.0
	return ceilf(Defs.upgrade_cost(old_w) * 0.5)

func can_transfer(old_w: Dictionary, new_w: Dictionary) -> bool:
	return not old_w.is_empty() and int(old_w["plus"]) > int(new_w["plus"]) and float(data["vault"]) >= transfer_cost(old_w)

## Waffe einem Helden anlegen; mit transfer wandern die Verbesserungen (+n) der bisherigen
## Waffe auf die neue (die alte fällt auf +0 zurück).
func equip_weapon(hid: String, w: Dictionary, transfer := false) -> bool:
	if run and run.party.has(hid):
		return false
	var old := hero_weapon(hid)
	if transfer:
		if not can_transfer(old, w):
			return false
		data["vault"] = float(data["vault"]) - transfer_cost(old)
		w["plus"] = int(old["plus"])
		old["plus"] = 0
	hero(hid)["weapon"] = int(w["uid"])
	save_game()
	return true

func equip_best_all() -> void:
	for h in Defs.all_heroes():
		var wtype: String = Defs.CLASSES[h["class"]]["weapon"]
		var list := weapons_of_type(wtype)
		list.sort_custom(func(a, b): return Defs.weapon_mult(a) > Defs.weapon_mult(b))
		if not list.is_empty():
			hero(h["id"])["weapon"] = int(list[0]["uid"])
	save_game()

func melt_value(w: Dictionary) -> float:
	return ceilf(8.0 * pow(2.2, int(w["rarity"])) * int(w["level"]))

func melt_spares() -> float:
	var total := 0.0
	var eq := equipped_uids()
	var keep: Array = []
	for w in data["weapons"]:
		if eq.has(int(w["uid"])):
			keep.append(w)
		else:
			total += melt_value(w)
	data["weapons"] = keep
	data["vault"] = float(data["vault"]) + total
	save_game()
	return total

func level_weapon(w: Dictionary) -> bool:
	var cost := weapon_level_cost(w)
	var mc := Defs.weapon_level_mats(w)
	if float(data["vault"]) < cost or not has_mats(mc):
		return false
	pay_mats(mc)
	data["vault"] = float(data["vault"]) - cost
	w["level"] = int(w["level"]) + 1
	track("forge")
	save_game()
	return true

## Auto-Upgrade: Waffen der Party reihum aufwerten (immer die schwächste zuerst),
## solange Gold und Material reichen. Nur sichere Stufen, kein riskantes +n.
## Gibt [Stufen, ausgegebenes Gold] zurück.
func auto_level_weapons(max_steps := 500) -> Array:
	var steps := 0
	var spent := 0.0
	var ws: Array = []
	for hid in data["party"]:
		var w := hero_weapon(hid)
		if not w.is_empty():
			ws.append(w)
	while steps < max_steps and not ws.is_empty():
		ws.sort_custom(func(a, b): return weapon_level_cost(a) < weapon_level_cost(b))
		var done := false
		for w in ws:
			var cost := weapon_level_cost(w)
			if float(data["vault"]) >= cost and has_mats(Defs.weapon_level_mats(w)):
				pay_mats(Defs.weapon_level_mats(w))
				data["vault"] = float(data["vault"]) - cost
				w["level"] = int(w["level"]) + 1
				spent += cost
				steps += 1
				done = true
				break
		if not done:
			break
	if steps > 0:
		track("forge", mini(steps, 2))
		save_game()
	return [steps, spent]

## Verbessern +n: "ok", "fail", "down" oder "" (zu wenig Gold).
func upgrade_weapon(w: Dictionary) -> String:
	var cost := Defs.upgrade_cost(w)
	var mc := Defs.upgrade_mats(w)
	if float(data["vault"]) < cost or not has_mats(mc):
		return ""
	pay_mats(mc)
	data["vault"] = float(data["vault"]) - cost
	var plus := int(w["plus"])
	var res := "ok"
	track("forge")
	if rng.randf() < upgrade_chance(plus):
		w["plus"] = plus + 1
	elif plus >= 9:
		w["plus"] = plus - 1
		res = "down"
	else:
		res = "fail"
	save_game()
	return res

func roll_weapon(min_rarity := 0) -> Dictionary:
	var total := 0.0
	for i in range(min_rarity, Defs.RARITY_WEIGHTS.size()):
		total += float(Defs.RARITY_WEIGHTS[i])
	var roll := rng.randf() * total
	var rarity := min_rarity
	for i in range(min_rarity, Defs.RARITY_WEIGHTS.size()):
		roll -= float(Defs.RARITY_WEIGHTS[i])
		if roll <= 0.0:
			rarity = i
			break
	var types: Array = []
	for h in Defs.all_heroes():
		if hero_unlocked(h["id"]):
			types.append(Defs.CLASSES[h["class"]]["weapon"])
	var wtype: String = types[rng.randi_range(0, types.size() - 1)]
	var dw := {"uid": 0, "type": wtype, "rarity": rarity, "level": drop_level(wtype), "plus": 0, "xp": 0.0}
	ItemGen.ensure(dw, rng)
	return dw

## Stufe neuer Waffen: wächst mit Fortschritt (Dungeon, Tiefe, Schwierigkeit) und zieht
## an die eigenen Waffen heran (ca. 80 % der besten Stufe dieser Art). So sind Funde
## höherer Seltenheit fast immer ein echtes Upgrade und nicht wertlos gegen die alte Waffe.
func drop_level(wtype: String) -> int:
	var prog := 1
	if run:
		prog = (1 + run.depth + int(run.sd() * 4.0)) if run.is_main() else (1 + run.depth + 4 * run.dungeon + 3 * run.tier())
	var best := 0
	for w in weapons_of_type(wtype):
		best = maxi(best, int(w["level"]))
	return maxi(prog, int(best * 0.8)) + rng.randi_range(0, 2)

## Wie viel stärker (Anteil, z. B. 0.25 = +25 %) wäre w als die beste angelegte Waffe gleicher Art?
func weapon_gain(w: Dictionary) -> float:
	var cur := 0.0
	var eq := equipped_uids()
	for o in weapons_of_type(String(w["type"])):
		if eq.has(int(o["uid"])) and int(o["uid"]) != int(w.get("uid", -1)):
			cur = maxf(cur, Defs.weapon_mult(o))
	if cur <= 0.0:
		return 0.0
	return Defs.weapon_mult(w) / cur - 1.0

func add_weapon(w: Dictionary) -> void:
	w["uid"] = int(data["next_uid"])
	data["next_uid"] = int(data["next_uid"]) + 1
	ItemGen.ensure(w, rng)
	data["weapons"].append(w)


# --- Freischaltung & Party ----------------------------------------------------------
func hero_unlocked(hid: String) -> bool:
	var h := Defs.hero_def(hid)
	if h.has("price"):
		return data["hired"].has(hid)
	if not h.has("unlock"):
		return true
	return data["bosses"].has(int(h["unlock"]))

func unlocked_heroes() -> Array:
	return Defs.all_heroes().filter(func(h): return hero_unlocked(h["id"])).map(func(h): return h["id"])

func now() -> float:
	return Time.get_unix_time_from_system() + time_offset

func hero_on_expedition(hid: String) -> bool:
	for e in data["expeditions"]:
		if e["hero"] == hid:
			return true
	return false

func wounded_left(hid: String) -> float:
	return maxf(0.0, float(data["wounded"].get(hid, 0.0)) - now())

func hero_busy(hid: String) -> bool:
	return hero_on_expedition(hid) or wounded_left(hid) > 0.0

## "" wenn die Party startklar ist, sonst Grund-Schlüssel.
func party_problem() -> String:
	var p: Array = data["party"]
	if p.is_empty() or p.size() > 4:
		return "PARTY_NEED_4"
	for hid in p:
		if not hero_unlocked(hid):
			return "PARTY_NEED_4"
		if hero_busy(hid):
			return "PARTY_BUSY"
	return ""

func toggle_party(hid: String) -> void:
	var p: Array = data["party"]
	if p.has(hid):
		p.erase(hid)
	elif p.size() < 4 and hero_unlocked(hid) and not hero_busy(hid):
		p.append(hid)
	save_game()

func move_in_party(hid: String, dir: int) -> void:
	var p: Array = data["party"]
	var i := p.find(hid)
	var j := i + dir
	if i < 0 or j < 0 or j >= p.size():
		return
	p[i] = p[j]
	p[j] = hid
	save_game()


# --- Expeditionen (Idle-Teil) ------------------------------------------------------
func expedition_slots() -> int:
	return 1 + int(data["unlocked"]) + int(building_level("tavern") / 2)

## Grundwert einer Expedition, skaliert mit dem Fortschritt (tiefster freigeschalteter Dungeon).
func expedition_preview(hid: String, type: String, risky: bool) -> Dictionary:
	var ex: Dictionary = Defs.EXPEDITIONS[type]
	var d := int(data["unlocked"]) - 1
	var best := maxi(5, int(data["best"].get(str(d), 5)))
	var m := float(ex["mult"]) * (2.0 if risky else 1.0)
	var cls := Defs.class_of(hid)
	var gold := Defs.floor_gold(d, best) * 4.0 * m * gold_mult() * (1.3 if cls == "rogue" else 1.0)
	var xm := float(ex.get("xp", ex["mult"])) * (2.0 if risky else 1.0)
	var xp := Defs.fight_xp(d, best) * 1.5 * xm * (1.25 if cls in ["warrior", "mage", "berserker"] else 1.0)
	var wchance := minf(0.95, float(ex["weapon"]) * (2.0 if risky else 1.0) + (0.15 if cls == "ranger" else 0.0))
	var wound := (0.30 if risky else 0.0) * (0.35 if cls == "cleric" else 1.0)
	return {"gold": gold, "xp": xp, "souls": float(ex["souls"]) * (1 + d) * (2.0 if risky else 1.0),
		"weapon": wchance, "wound": wound, "jackpot": cls == "gambler", "duration": float(ex["minutes"]) * 60.0}

func start_expedition(hid: String, type: String, risky: bool) -> bool:
	if hero_busy(hid) or data["expeditions"].size() >= expedition_slots() or not hero_unlocked(hid):
		return false
	var pv := expedition_preview(hid, type, risky)
	data["expeditions"].append({"hero": hid, "type": type, "risky": risky, "start": now(), "end": now() + float(pv["duration"])})
	data["party"].erase(hid)
	track("expedition")
	save_game()
	return true

func expedition_done(e: Dictionary) -> bool:
	return now() >= float(e["end"])

func expeditions_ready() -> int:
	var n := 0
	for e in data["expeditions"]:
		if expedition_done(e):
			n += 1
	return n

## Holt eine fertige Expedition ab und verteilt die Beute.
func claim_expedition(idx: int) -> Dictionary:
	var e: Dictionary = data["expeditions"][idx]
	if not expedition_done(e):
		return {}
	var hid: String = e["hero"]
	var pv := expedition_preview(hid, e["type"], bool(e["risky"]))
	var gold: float = pv["gold"] * rng.randf_range(0.85, 1.15)
	var jackpot := false
	if pv["jackpot"] and rng.randf() < 0.25:
		gold *= 2.0
		jackpot = true
	data["vault"] = float(data["vault"]) + gold
	data["souls"] = float(data["souls"]) + floor(float(pv["souls"]) * pact_mult("souls"))
	var ups := add_xp(hid, pv["xp"])
	add_weapon_xp(hero_weapon(hid), float(pv["xp"]) * 0.5)
	var res := {"hero": hid, "gold": gold, "souls": pv["souls"], "levels": ups, "jackpot": jackpot, "weapon": {}, "wounded": false}
	if rng.randf() < float(pv["weapon"]):
		var w := roll_weapon(1 if e["type"] == "delve" else 0)
		add_weapon(w)
		res["weapon"] = w
	if rng.randf() < float(pv["wound"]):
		data["wounded"][hid] = now() + 4.0 * 3600.0
		res["wounded"] = true
	data["expeditions"].remove_at(idx)
	save_game()
	return res

func cancel_expedition(idx: int) -> void:
	data["expeditions"].remove_at(idx)
	save_game()


# --- Talente -----------------------------------------------------------------------
func talent_available(id: String) -> bool:
	var t := Defs.talent_def(id)
	if t.is_empty() or int(t["pos"].y) >= talent_rows():
		return false
	var par: String = t["parent"]
	return par == "" or talent(par) >= 1

func talent_total() -> int:
	var n := 0
	for k in data["talents"].keys():
		n += int(data["talents"][k])
	return n

## Sichtbare Ebenen des Talentbaums: 5 feste + eine je 5 gekaufte Stufen (endlos).
func talent_rows() -> int:
	return Defs.TREE_BASE_ROWS + talent_total() / Defs.TREE_STEP

## Summe der Boni aus den prozeduralen Knoten (z. B. "atk" → 0.12 = +12 %).
## Schlüsselknoten ("all") zählen für Angriff, Leben und Gold mit.
func tbonus(kind: String) -> float:
	var v := 0.0
	for k in data["talents"].keys():
		var lvl := int(data["talents"][k])
		if lvl <= 0 or Defs.TALENTS.has(k):
			continue
		var d := Defs.talent_def(k)
		if not d.get("gen", false):
			continue
		if d["kind"] == kind or (d["kind"] == "all" and kind in ["atk", "hp", "gold"]):
			v += float(d["per"]) * lvl
	return v

func buy_talent(id: String) -> bool:
	var lvl := talent(id)
	if lvl >= int(Defs.talent_def(id)["max"]) or not talent_available(id):
		return false
	var cost := Defs.talent_cost(id, lvl)
	if float(data["souls"]) < cost:
		return false
	data["souls"] = float(data["souls"]) - cost
	data["talents"][id] = lvl + 1
	save_game()
	return true

## Auto-Lernen im Tempel: immer das günstigste erlernbare Talent kaufen, solange Seelen reichen.
## Heldenpfade zählen mit, aber nur für Klassen, die in der Party sind.
func auto_talents(max_steps := 500) -> Array:
	var steps := 0
	var spent := 0.0
	while steps < max_steps:
		var best := ""
		var best_cost := INF
		var ids: Array = []
		for r in talent_rows():
			ids.append_array(Defs.tree_row(r))
		for c in party_classes():
			ids.append_array(Defs.path_ids(c))
		for id in ids:
			var lvl := talent(id)
			if lvl >= int(Defs.talent_def(id)["max"]) or not talent_available(id):
				continue
			var cost := Defs.talent_cost(id, lvl)
			if cost < best_cost:
				best_cost = cost
				best = id
		if best == "" or float(data["souls"]) < best_cost:
			break
		buy_talent(best)
		spent += best_cost
		steps += 1
	return [steps, spent]

func party_classes() -> Array:
	var out: Array = []
	for hid in data["party"]:
		var c := Defs.class_of(hid)
		if not out.has(c):
			out.append(c)
	return out

## Energie wächst mit der Gruppe: allein 2, zu zweit 3, ab drei Helden 4.
func max_energy() -> int:
	var p := run.party.size() if run else int(data["party"].size())
	return clampi(p + 1, 2, 4) + talent("energy")

## Taverne: festen Helden anheuern.
func hire_price(hid: String) -> float:
	return float(Defs.hero_def(hid).get("price", 0.0))

func hire_hero(hid: String) -> bool:
	var price := hire_price(hid)
	if price <= 0.0 or data["hired"].has(hid) or float(data["vault"]) < price:
		return false
	data["vault"] = float(data["vault"]) - price
	data["hired"].append(hid)
	if data["party"].size() < 4:
		data["party"].append(hid)
	save_game()
	return true

## Gegnerzahl an die Gruppengröße anpassen (allein ≈ 40 %, volle Gruppe 100 %).
func _scaled_count(n: int) -> int:
	var p := run.party.size()
	return maxi(1, int(round(n * (p + 1) / 5.0)))

func dice_min_face() -> int:
	return 1 + talent("dice")

func gold_mult() -> float:
	return (1.0 + 0.10 * talent("gold") + tbonus("gold")) * (1.0 + 0.05 * int(data["favor"])) * (1.0 + party_trait("greedy")) * pact_mult("gold") * (1.0 + party_weapon_bonus("gold"))

## Summe eines Waffen-Affixes über die Gruppe (im Run die Run-Gruppe).
func party_weapon_bonus(id: String) -> float:
	var t := 0.0
	var ids: Array = run.party if run else data["party"]
	for hid in ids:
		t += ItemGen.bonus(hero_weapon(hid), id)
	return t


# --- Dämonenschuld (Story-Beiwerk + Gold-Senke) --------------------------------------
func debt_total() -> float:
	return Defs.DEBT_BASE * pow(6.0, int(data["debt_tier"]) - 1)

func debt_left() -> float:
	return debt_total() - float(data["debt_paid"])

## Zahlt so viel wie möglich. Gibt Liste von Story-Schlüsseln für erreichte Meilensteine zurück.
func pay_debt() -> Array:
	var msgs: Array = []
	var amount := minf(float(data["vault"]), debt_left())
	if amount <= 0.0:
		return msgs
	var before := int(floor(float(data["debt_paid"]) / debt_total() * 10.0))
	data["vault"] = float(data["vault"]) - amount
	data["debt_paid"] = float(data["debt_paid"]) + amount
	data["pact_paid"] = float(data["pact_paid"]) + amount
	var after := int(floor(float(data["debt_paid"]) / debt_total() * 10.0 + 0.0001))
	if after > before:
		data["favor"] = int(data["favor"]) + (after - before)
		msgs.append("STORY_FAVOR")
	if debt_left() <= 0.01:
		data["debt_tier"] = int(data["debt_tier"]) + 1
		data["debt_paid"] = 0.0
		msgs.append("STORY_DEBT_PAID")
	save_game()
	return msgs


# --- Pakt mit Vorrax (großer Neustart) ----------------------------------------------
## Pakt-Stufe eines Paktsegens.
func pact_level(id: String) -> int:
	return int(data["pact"].get(id, 0))

## Multiplikator eines prozentualen Segens (1.0 ohne Segen).
func pact_mult(id: String) -> float:
	var p: Dictionary = Defs.PACT.get(id, {})
	if p.is_empty() or not p.has("per"):
		return 1.0
	return 1.0 + float(p["per"]) * pact_level(id)

## Gier-Bonus je Gier-Stufe im Run (Grund 10 %).
func greed_step() -> float:
	return 0.10 + 0.02 * pact_level("greed")

## Den Pakt darf man schließen, sobald die erste Schuld getilgt ist.
func pact_unlocked() -> bool:
	return int(data["debt_tier"]) >= 2 or int(data["pacts"]) > 0

## Siegel, die ein Pakt jetzt einbrächte: aus dem an Vorrax gezahlten Gold
## und der tiefsten erreichten Gruft.
func pact_preview() -> int:
	var paid := float(data["pact_paid"]) / Defs.DEBT_BASE
	if paid <= 0.0:
		return 0
	return int(floor(3.0 * sqrt(paid))) + maxi(0, int(data["unlocked"]) - 1) + int(data.get("main_cp", 0)) / 10

func can_pact() -> bool:
	return pact_unlocked() and run == null and pact_preview() > 0

## Startgold nach einem Pakt.
func pact_start_gold() -> float:
	var l := pact_level("start")
	return 0.0 if l <= 0 else 1000.0 * pow(4.0, l - 1)

## Schließt den Pakt: Stadt, Gold, Seelen, Talente, Heldenstufen und Waffen
## fallen an Vorrax. Es bleiben: Helden (mit Sternen), Siegel, Paktsegen,
## besiegte Bosse, Einstellungen und Tutorial-Fortschritt.
func make_pact() -> int:
	if not can_pact():
		return 0
	var gain := pact_preview()
	var fresh := default_data()
	var keep := ["locale", "intro_seen", "tut", "tut_off", "missions_done", "daily", "runs",
		"bosses", "hired", "recruits", "merchant", "guild", "seals", "pacts", "pact", "bounty"]
	var old := data
	data = fresh
	for k in keep:
		if old.has(k):
			data[k] = old[k]
	data["next_uid"] = maxi(int(old["next_uid"]), int(fresh["next_uid"]))
	# Helden behalten ihre Sterne und bekommen frische Startwaffen
	for hid in old["heroes"].keys():
		var cls: Dictionary = Defs.CLASSES[Defs.class_of(hid)]
		var w := {"uid": 0, "type": cls["weapon"], "rarity": 0, "level": 1, "plus": 0, "xp": 0.0}
		add_weapon(w)
		data["heroes"][hid] = {"level": 1, "xp": 0.0, "weapon": w["uid"], "stars": int(old["heroes"][hid].get("stars", 0))}
	# Startwaffen aus default_data ohne Helden-Bezug entfernen
	var eq := equipped_uids()
	data["weapons"] = data["weapons"].filter(func(w): return eq.has(int(w["uid"])))
	var party: Array = old["party"].filter(func(h): return hero_unlocked(h))
	data["party"] = party if not party.is_empty() else Defs.START_PARTY.duplicate()
	data["seals"] = int(old["seals"]) + gain
	data["pacts"] = int(old["pacts"]) + 1
	data["vault"] = pact_start_gold()
	data["treasury_t"] = now()
	sync_recruits()
	save_game()
	return gain

func pact_cost(id: String) -> int:
	var p: Dictionary = Defs.PACT[id]
	return int(p["cost"]) + int(p.get("grow", 1)) * pact_level(id)

func buy_pact(id: String) -> bool:
	var p: Dictionary = Defs.PACT[id]
	if pact_level(id) >= int(p["max"]):
		return false
	var c := pact_cost(id)
	if int(data["seals"]) < c:
		return false
	data["seals"] = int(data["seals"]) - c
	data["pact"][id] = pact_level(id) + 1
	save_game()
	return true


# --- Run-Ablauf --------------------------------------------------------------------
func start_run(dungeon: int, mission := {}) -> void:
	run = RunState.new()
	run.rng.randomize()
	run.dungeon = dungeon
	run.mission = mission.duplicate()
	run.party = data["party"].duplicate()
	for i in run.party.size():
		var hid: String = run.party[i]
		run.hp[hid] = hero_stats(hid)["max_hp"]
		run.slots[hid] = i
	gen_doors()
	save_game()

## Neue Etage erzeugen: begehbare Karte mit Räumen (Kampf, Elite, Schatz, Goblin, Schrein, Treppe).
func gen_doors() -> void:
	run.resolved = false
	var weights := {"fight": 3.0, "elite": 2.0 if run.depth >= 3 else 0.0, "treasure": 2.0, "shrine": 1.2, "event": 1.4}
	var mod: Dictionary = Defs.MISSION_MODS.get(String(run.mission.get("mod", "")), Defs.MISSION_MODS[""])
	if mod.get("elite_early", false) and run.depth < 3:
		weights["elite"] = 1.0
	for k in (mod["w"] as Dictionary).keys():
		weights[k] = float(weights.get(k, 1.0)) * float(mod["w"][k])
	# Goblin-Höhle ist sehr selten (das Würfeln gibt es in der Taverne), höchstens einmal je Etage.
	# Goldene Schatzkammer: fast nur Schätze und Goldgoblins
	if run.element() == "gold":
		weights["treasure"] = float(weights["treasure"]) * 2.5
		weights["shrine"] = float(weights["shrine"]) * 0.6
		weights["event"] = float(weights["event"]) * 0.5
	var den := run.depth >= 3 and run.rng.randf() < 0.08
	if den:
		weights["gamble"] = 1.0
	run.map = FloorMap.generate(run.rng, run.is_boss_floor(), weights, int(run.mission.get("size", 1)))
	var dens := 0
	for r in run.map["rooms"]:
		if r["t"] == "gamble":
			dens += 1
			if dens > 1:
				r["t"] = "fight"
	# Auftragsart spürbar machen: je Level wird ein Raum passend umgewandelt
	var conv: Dictionary = {"hunt": ["fight", "elite"], "treasure": ["fight", "treasure"],
		"mystery": ["fight", "event"], "purge": ["shrine", "fight"]}
	var mk := String(run.mission.get("mod", ""))
	if conv.has(mk) and not run.is_boss_floor():
		for rm in run.map["rooms"]:
			if rm["t"] == conv[mk][0]:
				rm["t"] = conv[mk][1]
				break
	run.map["npc"] = _stairs_npc()
	FloorMap.enter(run.map, 0)
	var doors: Array = []
	for r in run.map["rooms"]:
		if not ["start", "empty", "stairs"].has(r["t"]):
			doors.append(r["t"])
	run.doors = doors

## Wer an der Treppe wartet: Schlepper (bringt dich gegen Gebühr raus), Händler oder niemand.
## Spätestens jedes 3. Level steht ein Schlepper da. Nach dem letzten Level wartet Mortis am Ausgang.
func _stairs_npc() -> String:
	if run.is_boss_floor():
		return ""
	var r := run.rng.randf()
	if run.depth % 3 == 0 or r < 0.2 or (run.in_abyss() and r < 0.5):
		return "guide"
	if r < 0.55:
		return "merchant"
	return ""

func stairs_npc() -> String:
	return String(run.map.get("npc", "")) if run else ""

## Am Ausgang ist der Weg frei: Letztes Level geschafft (Boss besiegt).
func at_exit() -> bool:
	return run.boss_done and run.depth >= run.floors()

## Hauptgruft: Wächter dieser Ebene besiegt → Rastplatz an der Treppe.
func at_rest() -> bool:
	return run != null and run.is_main() and run.is_boss_floor() and run.boss_done

## Freigeschaltete Startebenen der Hauptgruft: 1 und je eine nach jedem erreichten Rastplatz.
func main_starts() -> Array:
	var out: Array = [1]
	var cp := int(data.get("main_cp", 0))
	var d := Defs.MAIN_CHAPTER
	while d <= cp:
		out.append(d + 1)
		d += Defs.MAIN_CHAPTER
	return out

## Hauptgruft betreten – ab Ebene 1 oder ab einem erreichten Rastplatz.
func start_main(from_depth := 1) -> void:
	if not main_starts().has(from_depth):
		from_depth = 1
	start_run(Defs.main_theme(from_depth), {"main": true, "element": Defs.main_element(from_depth), "size": Defs.main_size(from_depth)})
	if from_depth > 1:
		run.depth = from_depth
		run.greed = 0
		gen_doors()
		save_game()

## Empfohlene Gruppenstärke für eine Startebene der Hauptgruft.
func main_power(depth: int) -> float:
	var e := Defs.element(Defs.main_element(depth))
	var base := Defs.enemy_hp_mult(Defs.main_scale(depth + 2), 1, 100000) / Defs.enemy_hp_mult(0, 5, 10)
	return floor(260.0 * base * sqrt(float(e["hp"]) * float(e["atk"])))

## Gebühr des Schleppers (Anteil am Beutel)
func guide_fee() -> float:
	return maxf(0.02, 0.12 - 0.02 * pact_level("guide"))

func leave_with_guide() -> Dictionary:
	run.bag -= floor(run.bag * guide_fee())
	return end_run(false)

## Einen Teil des Beutels vom Schlepper hochbringen lassen (Gebühr auf den Anteil).
func send_up(p: float) -> float:
	var part := run.bag * p
	var fee: float = floor(part * guide_fee())
	run.bag -= fee
	# Anteil q vom verbleibenden Beutel, so dass genau (part - fee) gesichert wird
	return share(clampf((part - fee) / maxf(1.0, run.bag), 0.0, 1.0))

func flee_loss() -> float:
	return maxf(0.1, 0.5 - 0.08 * pact_level("flee"))

## Panische Flucht ohne Schlepper: die Hälfte des Beutels bleibt liegen.
func flee() -> Dictionary:
	var lost: float = floor(run.bag * flee_loss())
	run.bag -= lost
	for k in run.mats.keys():
		run.mats[k] = int(run.mats[k]) - int(floor(int(run.mats[k]) * flee_loss()))
	var s := end_run(false)
	s["fled_lost"] = lost
	return s

## Händler an der Treppe: verkauft Verbrauchsgüter gegen Gold aus dem Beutel.
func npc_price(id: String) -> float:
	return ceilf(item_price(id) * 1.3)

func npc_buy(id: String) -> bool:
	var price := npc_price(id)
	if item_count(id) >= item_cap() or run.bag < price:
		return false
	run.bag -= price
	data["consumables"][id] = item_count(id) + 1
	save_game()
	return true

## Auto-Erkunden: nächstes sinnvolles Ziel (Raumindex) oder -1.
## Reihenfolge: Beute (Schatz/Münzen, Schrein nur wenn verletzt) → Treppe, falls frei →
## Kampf (normal vor Elite) → unbesuchte leere Räume.
func auto_target() -> int:
	var m: Dictionary = run.map
	var pos: int = m["pos"]
	var stairs := -1
	var best := -1
	var best_len := 999
	for i in m["rooms"].size():
		var r: Dictionary = m["rooms"][i]
		if r["t"] == "stairs":
			if r["seen"] and i != pos and not FloorMap.find_path(m, pos, i).is_empty():
				stairs = i
			continue
		if not r["seen"] or r["done"] or i == pos:
			continue
		var path := FloorMap.find_path(m, pos, i)
		if path.is_empty():
			continue
		# Bekannte Beute zuerst, sonst der nächste unerforschte Raum
		var l := path.size() - (5 if r["known"] and ["treasure", "coins"].has(String(r["t"])) else 0)
		if l < best_len:
			best_len = l
			best = i
	if explore_all():
		return best if best >= 0 else stairs
	return stairs if stairs >= 0 else best

## Erkundungsmodus: "manual" (selbst wählen), "all" (alle Räume), "stairs" (direkt zur Treppe)
func explore_mode() -> String:
	if not data.get("auto_explore", false):
		return "manual"
	return "all" if data.get("explore_all", true) else "stairs"

func explore_all() -> bool:
	return data.get("explore_all", true)

func cycle_explore() -> void:
	match explore_mode():
		"manual":
			data["auto_explore"] = true
			data["explore_all"] = true
		"all":
			data["explore_all"] = false
		_:
			data["auto_explore"] = false
	save_game()

func current_room() -> Dictionary:
	if run == null or run.map.is_empty():
		return {}
	return run.map["rooms"][int(run.map["pos"])]

func _room_done() -> void:
	var r := current_room()
	if not r.is_empty():
		if not r["done"]:
			run.rooms_done += 1
		r["done"] = true

## Party betritt Raum i (Weg wurde vorher geprüft). Gibt zurück, was passieren soll:
## "combat:<art>", "gamble", "decision", "reward" oder "" (nichts).
func enter_room(i: int) -> String:
	FloorMap.enter(run.map, i)
	var r := current_room()
	var res := ""
	if not r["done"]:
		match String(r["t"]):
			"fight", "elite", "boss":
				res = "combat:" + String(r["t"])
			"treasure":
				open_treasure()
				res = "reward"
			"shrine":
				use_shrine()
				res = "reward"
			"coins":
				var g := Defs.floor_gold(run.sd(), run.sk()) * 0.4 * run.greed_mult() * gold_mult() * run.reward_mult()
				run.bag += g
				run.last_reward = {"gold": g, "levels": [], "weapon": {}}
				_room_done()
				res = "reward"
			"gamble":
				_room_done()
				run.last_reward = {}
				res = "gamble"
			"event":
				if not r.has("ev"):
					r["ev"] = Defs.EVENTS.keys()[run.rng.randi_range(0, Defs.EVENTS.size() - 1)]
				res = "event"
			_:
				_room_done()
	if String(r["t"]) == "stairs":
		run.resolved = true
		run.last_reward = {}
		res = "decision"
	save_game()
	return res

# --- Full-Auto: läuft selbst über eine gewählte Zahl an Ebenen -------------------------
const AUTOPILOT_STEPS := [1, 3, 5, 10, 25]
const AUTOPILOT_MIN_HP := 0.3

func autopilot_on() -> bool:
	return run != null and run.autopilot > 0

## Startet Full-Auto für n Ebenen (die aktuelle zählt mit).
func start_autopilot(levels: int) -> void:
	run.autopilot = run.depth + maxi(1, levels) - 1
	save_game()

func stop_autopilot() -> void:
	if run:
		run.autopilot = 0
		save_game()

## Durchschnittliche Lebenspunkte der Gruppe (0..1); Gefallene zählen mit 0.
func party_hp_frac() -> float:
	var sum := 0.0
	for hid in run.party:
		var mx := float(hero_stats(hid)["max_hp"])
		sum += clampf(float(run.hp[hid]) / maxf(1.0, mx), 0.0, 1.0)
	return sum / maxf(1.0, float(run.party.size()))

## Entscheidung an der Treppe im Full-Auto:
## "deeper", "home" (sicher heim: Rastplatz/Ausgang), "guide" (Schlepper) oder "stop:<grund>".
func autopilot_decide() -> String:
	if not party_alive():
		return "stop:dead"
	var fallen := false
	for hid in run.party:
		if float(run.hp[hid]) <= 0.0:
			fallen = true
	if fallen or party_hp_frac() < AUTOPILOT_MIN_HP:
		return "stop:weak"
	var reached := run.depth >= run.autopilot
	if at_exit():
		return "home"
	if not reached:
		return "deeper"
	if at_rest():
		return "home"
	if stairs_npc() == "guide":
		return "guide"
	# Kein sicherer Ausgang hier: weiter bis zum nächsten – aber nicht endlos
	if run.depth >= run.autopilot + 4:
		return "stop:noexit"
	return "deeper"

func party_alive() -> bool:
	for hid in run.hp.keys():
		if float(run.hp[hid]) > 0.0:
			return true
	return false

func _make_enemy(eid: String, slot: int, elite := false) -> Combat.Unit:
	var d: Dictionary = Defs.enemy_def(eid)
	var u := Combat.Unit.new()
	u.id = eid
	u.name_key = d["name"]
	u.shape = d["shape"]
	u.accent = Defs.DUNGEONS[run.dungeon]["accent"] if run.element() == "none" else Defs.element(run.element())["accent"]
	u.on_hit = String(Defs.element(run.element())["on_hit"])
	u.row = d["row"]
	u.slot = slot
	u.boss = d.get("boss", false)
	u.revive = d.get("revive", false)
	u.pattern = d["pattern"]
	u.pattern2 = d.get("pattern2", [])
	if d.has("tint"):
		u.accent = d["tint"]
	u.loot = float(d.get("loot", 0.0))
	u.flee_at = int(d.get("flees", 0))
	u.reflect = float(d.get("reflect", 0.0))
	u.regen = float(d.get("regen", 0.0))
	u.explode = float(d.get("explode", 0.0))
	if d.get("mirror_hero", false) and run and not run.party.is_empty():
		# Spiegelbild eines eigenen Helden: gleiche Gestalt, kaltes Spiegelglas
		var hid: String = run.party[run.rng.randi_range(0, run.party.size() - 1)]
		u.shape = String(Defs.CLASSES[Defs.hero_def(hid)["class"]]["shape"])
		u.accent = Color("c2c3c7")
		if d.get("fallen", false):
			u.accent = Color("8a3c6c")
	var hm := Defs.enemy_hp_mult(run.sd(), run.sk(), run.floors()) * run.hp_mult()
	var am := Defs.enemy_atk_mult(run.sd(), run.sk(), run.floors()) * run.atk_mult()
	if elite:
		hm *= 2.2
		am *= 1.5
		u.elite = true
	u.max_hp = ceilf(float(d["hp"]) * hm)
	u.hp = u.max_hp
	u.atk = float(d["atk"]) * am
	return u

func build_enemies(kind: String) -> Array:
	var dg: Dictionary = run.foes()
	var front: Array = dg["front"]
	var back: Array = dg["back"]
	var list: Array = []
	var r := run.rng
	match kind:
		"boss":
			list.append(_make_enemy(dg["boss"], 0))
			var adds: Array = dg["boss_adds"]
			var na := _scaled_count(4) - 1
			if na >= 1:
				var a1 := _make_enemy(adds[0], 1)
				if a1.boss:
					# Doppelboss auf Siegel-Ebenen: der Kapitelboss mit weniger Leben
					a1.max_hp = ceilf(a1.max_hp * 0.6)
					a1.hp = a1.max_hp
				list.append(a1)
			if na >= 2:
				list.append(_make_enemy(adds[2], 2))
			if na >= 3 and run.depth > 1:
				var a3: String = adds[1]
				# Ab Kapitel 2 der Hauptgruft schickt Vorrax einen seiner Brut als Leibwache
				if run.is_main() and Defs.main_chapter(run.depth) >= 1 and dg["boss"] != "seal_keeper":
					a3 = _brood_pick(r, false)
				list.append(_make_enemy(a3, 3))
		"elite":
			var ef: String = front[r.randi_range(0, front.size() - 1)]
			if run.is_main() and r.randf() < Defs.brood_chance(run.depth):
				ef = _brood_pick(r, false)
			list.append(_make_enemy(ef, 0, true))
			var ne := _scaled_count(3 if run.depth >= 5 else 2) - 1
			if ne >= 1:
				list.append(_make_enemy(front[r.randi_range(0, front.size() - 1)], 1))
			if ne >= 2:
				list.append(_make_enemy(back[r.randi_range(0, back.size() - 1)], 2))
		_:
			var n := 2
			if run.depth >= 3 or run.in_abyss():
				n += 1
			if run.depth >= 6 and r.randf() < 0.4:
				n += 1
			n = _scaled_count(n)
			for i in n:
				var is_back := not (i < 2 or r.randf() < 0.35)
				var pool: Array = back if is_back else front
				var eid: String = pool[r.randi_range(0, pool.size() - 1)]
				if run.is_main() and r.randf() < Defs.brood_chance(run.depth):
					eid = _brood_pick(r, is_back)
				list.append(_make_enemy(eid, i))
	return list

func _brood_pick(r: RandomNumberGenerator, back: bool) -> String:
	var pool: Array = Defs.BROOD["back"] if back else Defs.BROOD["front"]
	return pool[r.randi_range(0, pool.size() - 1)]

func build_heroes() -> Array:
	var list: Array = []
	for hid in run.party:
		var h := Defs.hero_def(hid)
		var cls: Dictionary = Defs.CLASSES[h["class"]]
		var st := hero_stats(hid)
		var u := Combat.Unit.new()
		u.id = hid
		u.name_key = h["name"]
		u.is_hero = true
		u.cls = h["class"]
		u.shape = cls["shape"]
		u.accent = h["accent"]
		u.max_hp = st["max_hp"]
		u.hp = minf(float(run.hp[hid]), u.max_hp)
		u.atk = st["atk"]
		u.slot = int(run.slots[hid])
		u.abilities = cls["abilities"].duplicate()
		u.abilities.append_array(Defs.WEAPON_TYPES[cls["weapon"]]["abilities"])
		apply_path(u, h["class"])
		# Unikat-Waffe: Krit, Lebensraub, Startschild
		var hw := hero_weapon(hid)
		u.crit_bonus += ItemGen.bonus(hw, "crit")
		u.lifesteal += ItemGen.bonus(hw, "leech")
		u.start_block += ItemGen.bonus(hw, "guard")
		list.append(u)
	return list

func create_combat(kind: String) -> Combat:
	# Zustand merken → nach App-Neustart startet derselbe Kampf neu
	if run.in_combat == kind and run.room_rng_state != "":
		run.rng.state = run.room_rng_state.to_int()
	else:
		run.in_combat = kind
		run.room_rng_state = str(run.rng.state)
		save_game()
	var steal_base := Defs.floor_gold(run.sd(), run.sk()) * run.greed_mult() * gold_mult() * run.reward_mult()
	var c := Combat.new(build_heroes(), build_enemies(kind), run.rng, max_energy(), steal_base)
	c.mana += talent("mana")
	c.spell_mult = 1.0 + 0.10 * talent("spell") + tbonus("spell")
	return c

## Kampfwerte in die Run-Auswertung übernehmen (Schaden, Kills, Heilung …).
func absorb_stats(c: Combat) -> void:
	if run == null or c == null:
		return
	for id in c.stats.keys():
		if not run.stats.has(id):
			run.stats[id] = {}
		for k in c.stats[id].keys():
			run.stats[id][k] = float(run.stats[id].get(k, 0.0)) + float(c.stats[id][k])
	c.stats = {}

## Beute-Tagebuch: Gold je Quelle und Zähler (Kämpfe, Elite, Bosse, Truhen, Ereignisse).
func journal(k: String, v: float = 1.0) -> void:
	if run:
		run.journal[k] = float(run.journal.get(k, 0.0)) + v

## Nach gewonnenem Kampf: HP übernehmen, Beute & EP vergeben.
func on_combat_won(kind: String, c: Combat) -> Dictionary:
	absorb_stats(c)
	journal({"fight": "fights", "elite": "elites", "boss": "bosses"}.get(kind, "fights"))
	run.in_combat = ""
	run.room_rng_state = ""
	for u in c.heroes:
		run.hp[u.id] = u.hp
		run.slots[u.id] = u.slot
	var slain := c.enemies.filter(func(e): return not e.fled).size()
	track("kill", slain)
	run.kills += slain
	for e in c.enemies:
		if not e.fled and not e.alive():
			bounty_hit(e.id)
	if kind != "fight":
		track("elite")
	var mult := {"fight": 1.0, "elite": 2.2, "boss": 5.0}.get(kind, 1.0) as float
	var gold := maxf(0.0, Defs.floor_gold(run.sd(), run.sk()) * mult * run.greed_mult() * gold_mult() * run.reward_mult() + c.stolen)
	run.bag += gold
	journal("g_fight", gold)
	var reward := {"gold": gold, "levels": [], "weapon": {}, "unlocked": false}
	var xp := Defs.fight_xp(run.sd(), run.sk()) * mult * sqrt(float(Defs.tier(run.tier())["reward"]))
	for u in c.heroes:
		if u.alive():
			var ups := add_xp(u.id, xp)
			if ups > 0:
				reward["levels"].append(u.id)
				# Level-Up erhöht auch die aktuellen HP
				var new_max: float = hero_stats(u.id)["max_hp"]
				run.hp[u.id] = minf(new_max, float(run.hp[u.id]) + (new_max - u.max_hp))
	# Waffen-EP für die ausgerüsteten Waffen der Überlebenden
	reward["wlevels"] = []
	for u in c.heroes:
		if u.alive():
			if add_weapon_xp(hero_weapon(u.id), xp * 0.6 * (1.0 + trait_value(u.id, "smith"))) > 0:
				reward["wlevels"].append(u.id)
			var bl := trait_value(u.id, "blessed")
			if bl > 0.0:
				for hid in run.party:
					if float(run.hp[hid]) > 0.0:
						var mx: float = hero_stats(hid)["max_hp"]
						run.hp[hid] = minf(mx, float(run.hp[hid]) + mx * bl)
	if kind == "elite" or kind == "boss" or run.rng.randf() < 0.08 + 0.03 * talent("loot") + tbonus("loot"):
		var w := roll_weapon(1 if kind == "boss" else 0)
		run.items.append(w)
		reward["weapon"] = w
	reward["mats"] = roll_mats(kind)
	if kind == "boss":
		track("boss")
	if kind == "boss" and not run.boss_done:
		run.boss_done = true
		if run.is_main():
			var cp_old := int(data.get("main_cp", 0))
			if run.depth > cp_old:
				data["main_cp"] = run.depth
				reward["checkpoint"] = run.depth
		if not data["bosses"].has(run.dungeon):
			data["bosses"].append(run.dungeon)
			for h in Defs.HEROES:
				if int(h.get("unlock", -1)) == run.dungeon:
					reward["hero"] = h["id"]
		var nxt := run.dungeon + 2
		if nxt > int(data["unlocked"]) and nxt <= Defs.playable_dungeons():
			data["unlocked"] = nxt
			reward["unlocked"] = true
	if kind == "boss" and not run.mission.is_empty() and not run.is_main() and not bool(run.mission.get("paid", false)):
		_complete_mission(reward)
	_room_done()
	run.last_reward = reward
	save_game()
	return reward

func open_treasure() -> Dictionary:
	track("treasure")
	var gold := Defs.floor_gold(run.sd(), run.sk()) * 1.6 * run.greed_mult() * gold_mult() * run.reward_mult()
	run.bag += gold
	journal("chests")
	journal("g_chest", gold)
	var reward := {"gold": gold, "levels": [], "weapon": {}, "mats": roll_mats("treasure")}
	if run.rng.randf() < 0.35:
		var w := roll_weapon()
		run.items.append(w)
		reward["weapon"] = w
	_room_done()
	run.last_reward = reward
	save_game()
	return reward

func use_shrine() -> Dictionary:
	for hid in run.party:
		var mx: float = hero_stats(hid)["max_hp"]
		var cur := float(run.hp[hid])
		run.hp[hid] = maxf(mx * 0.3, minf(mx, cur + mx * 0.35))
	track("shrine")
	_room_done()
	run.last_reward = {"shrine": true}
	save_game()
	return run.last_reward

## --- Ereignisräume: kleine Entscheidungen mit Risiko -----------------------------------
func current_event() -> String:
	return String(current_room().get("ev", ""))

func _fgold(f: float) -> float:
	return floor(Defs.floor_gold(run.sd(), run.sk()) * f * run.greed_mult() * gold_mult() * run.reward_mult())

## Werte, die in den Optionstexten stehen (Gold, Chance …).
func event_info(ev: String) -> Dictionary:
	match ev:
		"altar":
			return {"gold": _fgold(1.8), "hp": 25}
		"fountain":
			return {"heal": 50}
		"prisoner":
			return {"gold": _fgold(0.8), "souls": 2 + run.depth}
		"idol":
			return {"gold": _fgold(2.6), "chance": 50, "hp": 30}
		"corpse":
			return {"gold": _fgold(0.7), "souls": 3 + run.depth}
	return {}

## Wahl a oder b treffen. Ergebnis landet in run.last_reward (mit "ev_text").
func resolve_event(choice: String) -> Dictionary:
	var ev := current_event()
	var info := event_info(ev)
	var rw := {"levels": [], "weapon": {}}
	var key := "EV_%s_%s_R" % [ev.to_upper(), choice.to_upper()]
	match ev + ":" + choice:
		"altar:a":
			for hid in run.party:
				var mx: float = hero_stats(hid)["max_hp"]
				if float(run.hp[hid]) > 0.0:
					run.hp[hid] = maxf(1.0, float(run.hp[hid]) - mx * 0.25)
			run.bag += info["gold"]
			rw["gold"] = info["gold"]
		"fountain:a":
			for hid in run.party:
				var mx: float = hero_stats(hid)["max_hp"]
				if float(run.hp[hid]) > 0.0:
					run.hp[hid] = minf(mx, float(run.hp[hid]) + mx * 0.5)
		"fountain:b":
			data["consumables"]["potion"] = mini(item_cap(), item_count("potion") + 1)
		"prisoner:a":
			for r in run.map["rooms"]:
				r["seen"] = true
				r["known"] = true
			data["souls"] = float(data["souls"]) + info["souls"]
			rw["souls"] = info["souls"]
		"prisoner:b":
			run.bag += info["gold"]
			rw["gold"] = info["gold"]
			run.greed += 1
		"idol:a":
			run.bag += info["gold"]
			rw["gold"] = info["gold"]
			if run.rng.randf() * 100.0 >= float(info["chance"]):
				key = "EV_IDOL_A_CURSE"
				for hid in run.party:
					var mx: float = hero_stats(hid)["max_hp"]
					if float(run.hp[hid]) > 0.0:
						run.hp[hid] = maxf(1.0, float(run.hp[hid]) - mx * 0.3)
		"corpse:a":
			run.bag += info["gold"]
			rw["gold"] = info["gold"]
			rw["mats"] = roll_mats("event")
			if run.rng.randf() < 0.3:
				var w := roll_weapon()
				run.items.append(w)
				rw["weapon"] = w
		"corpse:b":
			data["souls"] = float(data["souls"]) + info["souls"]
			rw["souls"] = info["souls"]
		_:
			key = "EV_LEAVE_R"
	rw["ev_text"] = key
	journal("events")
	if rw.has("gold"):
		journal("g_event", float(rw["gold"]))
	track("event")
	_room_done()
	run.last_reward = rw
	save_game()
	return rw

# --- Materialien ---------------------------------------------------------------------
func mat(id: String) -> int:
	return int(data["mats"].get(id, 0))

func has_mats(need: Dictionary) -> bool:
	for k in need.keys():
		if mat(k) < int(need[k]):
			return false
	return true

func pay_mats(need: Dictionary) -> void:
	for k in need.keys():
		data["mats"][k] = mat(k) - int(need[k])

## Materialfund im Run: kind = fight / elite / boss / treasure / event.
## Grundmaterial der Gruft überall, Tiefenmaterial erst ab Ebene 5, Element-Material im
## Element-Auftrag, Obsidian ab höherer Schwierigkeit, Seelenstein vom Boss, Abyss-Splitter
## nur ganz selten im Abgrund.
func roll_mats(kind: String) -> Dictionary:
	var r := run.rng
	var out := {}
	var scale := (1.0 + 0.08 * run.depth) * sqrt(float(Defs.tier(run.tier())["reward"]))
	var add := func(id: String, n: float) -> void:
		var k := int(floor(n * scale + r.randf()))
		if k > 0:
			out[id] = int(out.get(id, 0)) + k
	var base: Dictionary = {"fight": 0.7, "elite": 2.0, "boss": 4.0, "treasure": 2.5, "event": 1.0}
	var b: float = base.get(kind, 0.5)
	add.call(Defs.dungeon_mat(run.dungeon), b * (0.6 + r.randf() * 0.8))
	if run.depth >= Defs.DEEP_DEPTH and r.randf() < {"fight": 0.35, "elite": 0.7, "boss": 1.0, "treasure": 0.6}.get(kind, 0.3):
		add.call(Defs.deep_mat(run.dungeon), b * 0.5)
	var el := run.element()
	if Defs.ELEMENT_MAT.has(el) and r.randf() < {"fight": 0.45, "elite": 0.8, "boss": 1.0, "treasure": 0.7}.get(kind, 0.4):
		add.call(Defs.ELEMENT_MAT[el], b * 0.5)
	if run.tier() >= Defs.OBSIDIAN_TIER and run.depth >= 3 and r.randf() < {"fight": 0.12, "elite": 0.4, "boss": 1.0, "treasure": 0.3}.get(kind, 0.1) * (0.6 + 0.4 * run.tier()):
		add.call("obsidian", maxf(0.6, b * 0.25))
	if kind == "boss" or (kind == "elite" and r.randf() < 0.08):
		out["gem"] = int(out.get("gem", 0)) + (1 + run.tier() / 2 if kind == "boss" else 1)
	if run.in_abyss() and r.randf() < {"fight": 0.02, "elite": 0.06, "boss": 0.3, "treasure": 0.08}.get(kind, 0.02):
		out["void"] = int(out.get("void", 0)) + 1
	var mm := float(Defs.MISSION_MODS.get(String(run.mission.get("mod", "")), Defs.MISSION_MODS[""])["mats"])
	var total := 0
	for k in out.keys():
		if mm != 1.0 and k != "void" and k != "gem":
			out[k] = maxi(1, int(round(int(out[k]) * mm)))
		run.mats[k] = int(run.mats.get(k, 0)) + int(out[k])
		total += int(out[k])
	if total > 0:
		track("mats", total)
	return out

## Weiter in die nächste Etage.
func go_deeper() -> void:
	run.greed += 2 if run.in_abyss() else 1
	var rested := at_rest()
	run.depth += 1
	if run.is_main():
		# neues Kapitel: anderes Dungeon-Gesicht, ggf. Element, längere Ebenen
		run.dungeon = Defs.main_theme(run.depth)
		run.mission["element"] = Defs.main_element(run.depth)
		run.mission["size"] = Defs.main_size(run.depth)
		run.boss_done = false
		if rested:
			for hid in run.party:
				run.hp[hid] = hero_stats(hid)["max_hp"]
	track("floor", run.depth)
	if run.element() != "none":
		track("deep")
	for hid in run.party:
		if float(run.hp[hid]) > 0.0:
			var mx: float = hero_stats(hid)["max_hp"]
			run.hp[hid] = minf(mx, float(run.hp[hid]) + mx * 0.10)
	run.last_reward = {}
	gen_doors()
	save_game()

## Teilen: Anteil p (0..1) des Gold-Beutels + alle Waffen sichern.
func share(p: float) -> float:
	var amount := run.bag * p
	track("gold", amount)
	run.bag -= amount
	data["vault"] = float(data["vault"]) + amount
	for w in run.items:
		add_weapon(w)
	run.items.clear()
	run.greed = int(floor(run.greed * (1.0 - p)))
	save_game()
	return amount

func _record_best() -> void:
	var key := "main" if run.is_main() else str(run.dungeon)
	data["best"][key] = maxi(int(data["best"].get(key, 0)), run.depth)

## Run beenden. died = true → Beutel verloren.
## Nach Glücksspiel o. Ä. den Run-Zustand sichern.
func save_run() -> void:
	save_game()

func end_run(died: bool) -> Dictionary:
	var souls: float = floor((Defs.souls_for(run.sd() * 0.5, run.depth) if run.is_main() else Defs.souls_for(run.dungeon, run.depth)) * (1.0 + 0.10 * (building_level("temple") - 1) + tbonus("souls")) * float(Defs.tier(run.tier())["reward"]) * pact_mult("souls"))
	var summary := {"died": died, "depth": run.depth, "dungeon": run.dungeon, "souls": souls,
		"gold": 0.0, "lost": 0.0, "items": run.items.size(), "rooms": run.rooms_done, "kills": run.kills,
		"stats": run.stats.duplicate(true), "journal": run.journal.duplicate(), "party": run.party.duplicate(),
		"weapons": run.items.duplicate(true), "element": run.element()}
	if bool(run.mission.get("paid", false)):
		summary["mission"] = {"gold": float(run.mission["gold"]), "souls": float(run.mission["souls"]), "story": bool(run.mission.get("story", false))}
	if died:
		summary["lost"] = run.bag
		summary["mats_lost"] = run.mats.duplicate()
	else:
		summary["gold"] = run.bag
		summary["mats"] = run.mats.duplicate()
		for k in run.mats.keys():
			data["mats"][k] = mat(k) + int(run.mats[k])
		track("gold", run.bag)
		data["vault"] = float(data["vault"]) + run.bag
		for w in run.items:
			add_weapon(w)
	data["souls"] = float(data["souls"]) + souls
	data["runs"] = int(data["runs"]) + 1
	_record_best()
	run = null
	save_game()
	return summary

## Prognose für die nächste Etage (für die Entscheidungs-Anzeige).
func next_floor_preview() -> Dictionary:
	var d := run.depth + 1
	var greed_next := run.greed + (2 if d > run.floors() + 1 else 1)
	return {
		"gold": Defs.floor_gold(run.scale_at(d).x, int(run.scale_at(d).y)) * (1.0 + greed_step() * greed_next) * gold_mult() * run.reward_mult(),
		"threat": Defs.enemy_hp_mult(run.scale_at(d).x, int(run.scale_at(d).y), run.floors()) / Defs.enemy_hp_mult(run.sd(), run.sk(), run.floors()),
	}


# --- Waffen-EP & Schmiede ------------------------------------------------------------
## Gibt die Zahl der Stufenaufstiege zurück.
func add_weapon_xp(w: Dictionary, amount: float) -> int:
	if w.is_empty():
		return 0
	w["xp"] = float(w.get("xp", 0.0)) + amount
	var ups := 0
	while float(w["xp"]) >= Defs.weapon_xp_needed(int(w["level"])):
		w["xp"] = float(w["xp"]) - Defs.weapon_xp_needed(int(w["level"]))
		w["level"] = int(w["level"]) + 1
		ups += 1
	return ups

func weapon_level_cost(w: Dictionary) -> float:
	return ceilf(Defs.weapon_level_cost(w) * maxf(0.5, 1.0 - 0.05 * (building_level("forge") - 1)))

func upgrade_chance(plus: int) -> float:
	return minf(1.0, Defs.upgrade_chance(plus) + 0.03 * (building_level("forge") - 1))

## Kombinierbare Gruppen: 3 Waffen gleicher Art & Seltenheit → 1 der nächsten Seltenheit.
func merge_groups() -> Array:
	var groups := {}
	for w in data["weapons"]:
		if int(w["rarity"]) >= Defs.RARITY_MULT.size() - 1:
			continue
		var key := "%s|%d" % [w["type"], int(w["rarity"])]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(w)
	var out: Array = []
	for k in groups.keys():
		if groups[k].size() >= 3:
			out.append({"type": groups[k][0]["type"], "rarity": int(groups[k][0]["rarity"]), "count": groups[k].size()})
	out.sort_custom(func(a, b): return a["rarity"] > b["rarity"])
	return out

## Kombiniert, solange möglich und bezahlbar (niedrige Seltenheit zuerst). Gibt die Anzahl zurück.
func merge_all() -> int:
	var n := 0
	var guard := 0
	while guard < 200:
		guard += 1
		var gs := merge_groups()
		gs.sort_custom(func(x, y): return x["rarity"] < y["rarity"])
		var done := false
		for g in gs:
			if not merge(g["type"], int(g["rarity"])).is_empty():
				n += 1
				done = true
				break
		if not done:
			break
	return n

func merge_cost(rarity: int) -> float:
	return ceilf(50.0 * pow(3.0, rarity))

## Kombiniert 3 Waffen. Basis = ausgerüstete bzw. stärkste; behält beste Stufe und +n.
func merge(wtype: String, rarity: int) -> Dictionary:
	var cost := merge_cost(rarity)
	var mc := Defs.merge_mats(rarity)
	if float(data["vault"]) < cost or not has_mats(mc):
		return {}
	var list: Array = data["weapons"].filter(func(w): return w["type"] == wtype and int(w["rarity"]) == rarity)
	if list.size() < 3:
		return {}
	pay_mats(mc)
	var eq := equipped_uids()
	list.sort_custom(func(a, b):
		var ea := eq.has(int(a["uid"]))
		var eb := eq.has(int(b["uid"]))
		if ea != eb:
			return ea
		return Defs.weapon_mult(a) > Defs.weapon_mult(b))
	var base: Dictionary = list[0]
	var used: Array = [list[0], list[1], list[2]]
	var lvl := 1
	var plus := 0
	for w in used:
		lvl = maxi(lvl, int(w["level"]))
		plus = maxi(plus, int(w["plus"]))
	for w in [list[1], list[2]]:
		# ausgerüstete Opfer-Waffen: Held bekommt die neue Waffe
		for hid in data["heroes"].keys():
			if int(data["heroes"][hid]["weapon"]) == int(w["uid"]):
				data["heroes"][hid]["weapon"] = int(base["uid"])
		data["weapons"].erase(w)
	base["rarity"] = rarity + 1
	ItemGen.ensure(base, rng)
	base["level"] = lvl
	base["plus"] = plus
	data["vault"] = float(data["vault"]) - cost
	save_game()
	return base


# --- Stadt: Gebäude ----------------------------------------------------------------
func building_level(id: String) -> int:
	return int(data["buildings"].get(id, 0))

func building_next_cost(id: String) -> float:
	return Defs.building_cost(id, building_level(id))

func building_maxed(id: String) -> bool:
	return building_level(id) >= int(Defs.BUILDINGS[id]["max"])

func upgrade_building(id: String) -> bool:
	if building_maxed(id):
		return false
	var cost := building_next_cost(id)
	var mc := Defs.building_mats(id, building_level(id))
	if float(data["vault"]) < cost or not has_mats(mc):
		return false
	pay_mats(mc)
	if id == "treasury" and building_level(id) > 0:
		collect_treasury()
	data["vault"] = float(data["vault"]) - cost
	data["buildings"][id] = building_level(id) + 1
	if id == "treasury" and building_level(id) == 1:
		data["treasury_t"] = now()
	save_game()
	return true

const TREASURY_CAP_H := 8.0

func treasury_stored() -> float:
	var lvl := building_level("treasury")
	if lvl <= 0:
		return 0.0
	var hours := clampf((now() - float(data["treasury_t"])) / 3600.0, 0.0, TREASURY_CAP_H)
	return floor(hours * Defs.treasury_rate(lvl) * gold_mult() * (1.0 + 0.15 * talent("vaultx") + tbonus("treasury")))

func collect_treasury() -> float:
	var g := treasury_stored()
	data["vault"] = float(data["vault"]) + g
	data["treasury_t"] = now()
	save_game()
	return g


# --- Krämer: Verbrauchsgüter ---------------------------------------------------------
func item_count(id: String) -> int:
	return int(data["consumables"].get(id, 0))

func item_cap() -> int:
	return 2 + building_level("store") + talent("pouch")

func item_price(id: String) -> float:
	return ceilf(float(Defs.ITEMS[id]["price"]) * pow(1.6, int(data["unlocked"]) - 1))

func buy_item(id: String) -> bool:
	var price := item_price(id)
	if building_level("store") <= 0 or item_count(id) >= item_cap() or float(data["vault"]) < price:
		return false
	data["vault"] = float(data["vault"]) - price
	data["consumables"][id] = item_count(id) + 1
	save_game()
	return true

## Gegenstand auf der Karte nutzen. Gibt einen Text-Schlüssel zurück ("" = nicht möglich).
func use_map_item(id: String) -> String:
	if run == null or item_count(id) <= 0:
		return ""
	match id:
		"potion":
			for hid in run.party:
				if float(run.hp[hid]) > 0.0:
					var mx: float = hero_stats(hid)["max_hp"]
					run.hp[hid] = minf(mx, float(run.hp[hid]) + mx * 0.40)
		"salts":
			var any := false
			for hid in run.party:
				if float(run.hp[hid]) <= 0.0:
					run.hp[hid] = float(hero_stats(hid)["max_hp"]) * 0.30
					any = true
			if not any:
				return ""
		"lantern":
			for r in run.map["rooms"]:
				r["seen"] = true
				r["known"] = true
		_:
			return ""
	data["consumables"][id] = item_count(id) - 1
	save_game()
	return "USED_" + id.to_upper()

## Feuerbombe im Kampf: Schaden an allen Gegnern.
func use_bomb(c: Combat) -> bool:
	if item_count("bomb") <= 0 or c.result != "":
		return false
	data["consumables"]["bomb"] = item_count("bomb") - 1
	c.bomb(9.0 * Defs.enemy_hp_mult(run.sd(), run.sk(), run.floors()))
	save_game()
	return true


# --- Händler: Waffen-Angebote (wechseln alle 4 Stunden) ------------------------------
const OFFER_PERIOD := 4.0 * 3600.0

func _period() -> int:
	return int(floor(now() / OFFER_PERIOD))

func offer_time_left() -> float:
	return OFFER_PERIOD - fmod(now(), OFFER_PERIOD)

# --- Tägliche Aufgaben ----------------------------------------------------------------
## Kalendertag in Ortszeit des Geräts.
func today() -> int:
	var bias := float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0
	return int(floor((now() + bias) / 86400.0))

func daily() -> Dictionary:
	var d: Dictionary = data.get("daily", {})
	if int(d.get("day", -1)) != today():
		var r := RandomNumberGenerator.new()
		r.seed = hash("daily" + str(today()))
		var kinds: Array = Defs.DAILY_POOL.keys()
		if int(data["unlocked"]) < 1 or int(data["runs"]) < 1:
			kinds.erase("contract")
		if expedition_slots() <= 0:
			kinds.erase("expedition")
		var qs: Array = []
		while qs.size() < Defs.DAILY_COUNT and not kinds.is_empty():
			var k: String = kinds[r.randi_range(0, kinds.size() - 1)]
			kinds.erase(k)
			qs.append(_daily_quest(k))
		d = {"day": today(), "quests": qs, "bonus": false, "claimed_n": 0, "refills": 0}
		data["daily"] = d
	return d

func _daily_kinds() -> Array:
	var kinds: Array = Defs.DAILY_POOL.keys()
	if int(data["unlocked"]) < 1 or int(data["runs"]) < 1:
		kinds.erase("contract")
	if expedition_slots() <= 0:
		kinds.erase("expedition")
	return kinds

func _daily_quest(k: String) -> Dictionary:
	var scale := pow(3.5, maxi(0, int(data["unlocked"]) - 1))
	var goal := int(Defs.DAILY_POOL[k]["goal"])
	if k == "gold":
		goal = int(goal * scale)
	# Schwere Aufgaben (Boss, Element-Tiefe, Auftrag) zahlen mehr
	var hard := ["boss", "deep", "contract", "elite"].has(k)
	return {"k": k, "goal": goal, "prog": 0, "claimed": false,
		"gold": floor((180.0 if hard else 120.0) * scale), "souls": 4.0 if hard else 2.0}

# --- Kopfgelder (Monsterjagd) --------------------------------------------------------
const BOUNTY_COUNT := 4

## In welchem Dungeon lebt ein Gegner (für den Steckbrief)?
static func foe_home(eid: String) -> int:
	for i in Defs.DUNGEONS.size():
		var dg: Dictionary = Defs.DUNGEONS[i]
		if (dg["front"] as Array).has(eid) or (dg["back"] as Array).has(eid) or dg["boss"] == eid:
			return i
	return 0

## Tägliches Kopfgeldbrett: jage bestimmte Gegner – zählt über alle Runs hinweg.
func bounties() -> Dictionary:
	var b: Dictionary = data.get("bounty", {})
	if int(b.get("day", -1)) != today():
		var r := RandomNumberGenerator.new()
		r.seed = hash("bounty" + str(today()))
		var reach := clampi(maxi(int(data["unlocked"]), Defs.main_theme(int(data.get("main_cp", 0)) + 1) + 1), 1, Defs.DUNGEONS.size())
		var pool: Array = []
		for i in reach:
			var dg: Dictionary = Defs.DUNGEONS[i]
			for eid in (dg["front"] as Array) + (dg["back"] as Array):
				if not pool.has(eid):
					pool.append(eid)
		var list: Array = []
		var scale := pow(3.5, maxi(0, reach - 1))
		while list.size() < BOUNTY_COUNT - 1 and not pool.is_empty():
			var eid: String = pool[r.randi_range(0, pool.size() - 1)]
			pool.erase(eid)
			var back := String(Defs.enemy_def(eid)["row"]) == "back"
			var goal := r.randi_range(4, 8) if back else r.randi_range(8, 16)
			list.append({"foe": eid, "goal": goal, "prog": 0, "claimed": false,
				"gold": floor(14.0 * goal * scale * (1.4 if back else 1.0)), "souls": 3.0 if back else 2.0,
				"mat": Defs.dungeon_mat(foe_home(eid)), "mat_n": 2 + goal / 4})
		# ein großes Kopfgeld auf einen Boss
		var bi := r.randi_range(0, reach - 1)
		var boss: String = Defs.DUNGEONS[bi]["boss"]
		list.append({"foe": boss, "goal": 1, "prog": 0, "claimed": false, "boss": true,
			"gold": floor(260.0 * pow(3.5, bi)), "souls": 8.0, "mat": Defs.deep_mat(bi), "mat_n": 3})
		b = {"day": today(), "list": list}
		data["bounty"] = b
	return b

func bounty_hit(eid: String) -> void:
	for q in bounties()["list"]:
		if String(q["foe"]) == eid and not q["claimed"]:
			q["prog"] = mini(int(q["goal"]), int(q["prog"]) + 1)

func bounty_claimable() -> int:
	return bounties()["list"].filter(func(q): return not q["claimed"] and int(q["prog"]) >= int(q["goal"])).size()

func claim_bounty(i: int) -> bool:
	var q: Dictionary = bounties()["list"][i]
	if q["claimed"] or int(q["prog"]) < int(q["goal"]):
		return false
	q["claimed"] = true
	data["vault"] = float(data["vault"]) + float(q["gold"])
	data["souls"] = float(data["souls"]) + float(q["souls"])
	data["mats"][String(q["mat"])] = mat(String(q["mat"])) + int(q["mat_n"])
	track("gold", float(q["gold"]))
	save_game()
	return true

## Abgeholte Aufgaben heute (für den Tagesbonus).
func daily_claimed_n() -> int:
	var d := daily()
	if d.has("claimed_n"):
		return int(d["claimed_n"])
	return d["quests"].filter(func(q): return q["claimed"]).size()

## Fortschritt melden (n addieren); "floor" zählt die größte erreichte Tiefe.
func track(kind: String, n: float = 1.0) -> void:
	var d := daily()
	for q in d["quests"]:
		if q["k"] != kind:
			continue
		if kind == "floor":
			q["prog"] = maxi(int(q["prog"]), int(n))
		else:
			q["prog"] = mini(int(q["goal"]), int(q["prog"]) + int(n))

func daily_done(q: Dictionary) -> bool:
	return int(q["prog"]) >= int(q["goal"])

func claim_daily(i: int) -> bool:
	var q: Dictionary = daily()["quests"][i]
	if q["claimed"] or not daily_done(q):
		return false
	q["claimed"] = true
	data["vault"] = float(data["vault"]) + float(q["gold"])
	data["souls"] = float(data["souls"]) + float(q["souls"])
	var d := daily()
	d["claimed_n"] = daily_claimed_n() + 1
	# Nachschub: eine neue Aufgabe rückt an die Stelle der erledigten
	if int(d.get("refills", 0)) < Defs.DAILY_REFILLS:
		var used := {}
		for o in d["quests"]:
			used[o["k"]] = true
		var kinds := _daily_kinds().filter(func(k): return not used.has(k))
		if not kinds.is_empty():
			var r := RandomNumberGenerator.new()
			r.seed = hash("daily" + str(today()) + "_" + str(d.get("refills", 0)))
			var nq := _daily_quest(kinds[r.randi_range(0, kinds.size() - 1)])
			nq["new"] = true
			d["quests"][i] = nq
			d["refills"] = int(d.get("refills", 0)) + 1
	save_game()
	return true

func daily_bonus_ready() -> bool:
	var d := daily()
	if d["bonus"]:
		return false
	return daily_claimed_n() >= Defs.DAILY_COUNT

## Bonus für alle drei: Seelen + ein Heiltrank + eine Bombe.
func claim_daily_bonus() -> bool:
	if not daily_bonus_ready():
		return false
	daily()["bonus"] = true
	data["souls"] = float(data["souls"]) + 25.0
	for it in ["potion", "potion", "bomb"]:
		data["consumables"][it] = mini(item_cap(), item_count(it) + 1)
	save_game()
	return true

func daily_claimable() -> int:
	var n := 0
	for q in daily()["quests"]:
		if daily_done(q) and not q["claimed"]:
			n += 1
	return n + (1 if daily_bonus_ready() else 0)

# --- Auftragsbrett der Abenteurergilde ---------------------------------------------
func mission_period() -> int:
	return int(now() / float(Defs.MISSION_PERIOD))

func mission_time_left() -> float:
	return float(Defs.MISSION_PERIOD) * (mission_period() + 1) - now()

## Hauptaufträge (Story-Dungeons, fest) + wechselnde Gilden-Aufträge mit Element & Stufe.
func mission_board() -> Array:
	var out: Array = []
	var unlocked := mini(int(data["unlocked"]), Defs.playable_dungeons())
	for i in unlocked:
		out.append(_mission(i, "none", 0, int(Defs.DUNGEONS[i]["floors"]), true, "story_%d" % i))
	var r := RandomNumberGenerator.new()
	r.seed = hash("missions" + str(mission_period()))
	var top := mini(int(data.get("max_tier", 0)) + 1, Defs.TIERS.size() - 1)
	var mods: Array = Defs.MISSION_MODS.keys()
	var done: Array = data.get("missions_done", [])
	for k in Defs.MISSION_COUNT:
		r.seed = hash("missions" + str(mission_period()) + "_" + str(k))
		var dg := r.randi_range(0, unlocked - 1)
		var el: String = Defs.ELEMENT_ORDER[r.randi_range(0, Defs.ELEMENT_ORDER.size() - 1)]
		# Jeder vierte Auftrag ohne Element, die Hälfte mit besonderer Auftragsart
		if k % 4 == 3:
			el = "none"
		var mod: String = "" if r.randf() < 0.45 else String(mods[r.randi_range(1, mods.size() - 1)])
		var t := r.randi_range(0, top)
		var full := int(Defs.DUNGEONS[dg]["floors"])
		var fl: int = [3, 5, 7, full][r.randi_range(0, 3)]
		var id := "c%d_%d" % [mission_period(), k]
		var sz := r.randi_range(0, 2)
		# Eigenes Gesicht je Auftrag: Ortsname + Leitgegner
		var fo: Dictionary = Defs.foes(dg, el)
		var pool: Array = (fo["front"] as Array) + (fo["back"] as Array)
		var foe: String = pool[r.randi_range(0, pool.size() - 1)]
		var nm := r.randi_range(0, 99)
		if done.has(id):
			continue
		var ms := _mission(dg, el, t, mini(fl, full), false, id, sz, mod)
		ms["foe"] = foe
		ms["place"] = nm
		out.append(ms)
	# Ganz selten: die Goldene Schatzkammer (im schwersten freigeschalteten Dungeon)
	var gv := gold_vault(unlocked, top)
	if not gv.is_empty() and not done.has(String(gv["id"])):
		out.insert(unlocked, gv)
	return out

## Gibt es in dieser Stunde eine Goldene Schatzkammer? Leeres Dictionary = nein.
func gold_vault(unlocked: int, top: int, period := -1) -> Dictionary:
	var p := mission_period() if period < 0 else period
	var r := RandomNumberGenerator.new()
	r.seed = hash("goldvault" + str(p))
	if r.randf() >= Defs.GOLD_VAULT_CHANCE:
		return {}
	var dg := maxi(0, unlocked - 1)
	var ms := _mission(dg, "gold", r.randi_range(0, top), Defs.GOLD_VAULT_FLOORS, false, "c%d_gold" % p, 1, "")
	ms["foe"] = "gold_goblin"
	ms["place"] = r.randi_range(0, 99)
	ms["rare"] = true
	return ms

func _mission(dg: int, el: String, t: int, fl: int, story: bool, id: String, size_i := 1, mod := "") -> Dictionary:
	var md: Dictionary = Defs.MISSION_MODS.get(mod, Defs.MISSION_MODS[""])
	var tr_mult := float(Defs.tier(t)["reward"]) * float(Defs.element(el)["gold"]) * float(md["gold"])
	var gold: float = floor(Defs.floor_gold(dg, fl) * fl * 0.8 * tr_mult)
	var souls: float = ceil((fl * 0.4 * float(Defs.tier(t)["reward"]) + (0.0 if story else 2.0)) * float(md["souls"]))
	return {"id": id, "dungeon": dg, "element": el, "tier": t, "floors": fl, "story": story, "mod": mod,
		"size": size_i, "rooms": FloorMap.rooms_for(size_i),
		"gold": gold, "souls": souls, "min_heroes": clampi(t + (1 if fl >= 7 else 0), 1, 4),
		"power": recommended_power(dg, el, t, fl)}

## Grobe Kampfkraft der Gruppe (zum Vergleich mit der Empfehlung eines Auftrags).
func party_power(party: Array = []) -> float:
	var p: Array = party if not party.is_empty() else data["party"]
	var sum := 0.0
	for hid in p:
		var st := hero_stats(hid)
		sum += float(st["atk"]) * 6.0 + float(st["max_hp"]) * 0.5
	return floor(sum)

func recommended_power(dg: int, el: String, t: int, fl: int) -> float:
	var mid := maxi(1, int(ceil(fl * 0.6)))
	var base := Defs.enemy_hp_mult(dg, mid, fl) / Defs.enemy_hp_mult(0, 5, 10)
	var e := Defs.element(el)
	return floor(260.0 * base * float(Defs.tier(t)["mult"]) * sqrt(float(e["hp"]) * float(e["atk"])))

func mission_problem(m: Dictionary) -> String:
	var prob := party_problem()
	if prob != "":
		return prob
	if data["party"].size() < int(m["min_heroes"]):
		return "MS_NEED_HEROES"
	return ""

func start_mission(m: Dictionary) -> void:
	start_run(int(m["dungeon"]), m)

## Auftrag erfüllt (Boss der letzten Etage besiegt): Belohnung sofort sicher im Tresor.
func _complete_mission(reward: Dictionary) -> void:
	var m := run.mission
	m["paid"] = true
	data["vault"] = float(data["vault"]) + float(m["gold"])
	data["souls"] = float(data["souls"]) + float(m["souls"])
	if not bool(m.get("story", false)):
		# Nur Aufträge der laufenden Periode merken (Liste wächst nicht endlos)
		var pre := "c%d_" % mission_period()
		data["missions_done"] = data["missions_done"].filter(func(x): return String(x).begins_with(pre))
		data["missions_done"].append(String(m["id"]))
		track("contract")
	if int(m["tier"]) >= int(data.get("max_tier", 0)) and int(m["tier"]) < Defs.TIERS.size() - 1:
		data["max_tier"] = int(m["tier"]) + 1
		reward["tier_up"] = int(data["max_tier"])
	reward["mission"] = {"gold": m["gold"], "souls": m["souls"]}

func merchant_offers() -> Array:
	var m: Dictionary = data["merchant"]
	if int(m.get("period", -1)) != _period() or not m.has("offers"):
		_roll_merchant()
	return data["merchant"]["offers"]

func _roll_merchant() -> void:
	var lvl := building_level("merchant")
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(_period()) + "m" + str(data["next_uid"]))
	var offers: Array = []
	for i in 3 + lvl / 2:
		var roll := r.randf() * 100.0
		var rarity := 0
		if roll < 3.0 + lvl * 1.5:
			rarity = 3
		elif roll < 15.0 + lvl * 4.0:
			rarity = 2
		elif roll < 50.0:
			rarity = 1
		var types: Array = []
		for h in Defs.all_heroes():
			if hero_unlocked(h["id"]):
				types.append(Defs.CLASSES[h["class"]]["weapon"])
		var w := {"uid": 0, "type": types[r.randi() % types.size()], "rarity": rarity,
			"level": 1 + int(data["unlocked"]) * 2 + r.randi_range(0, 3), "plus": 0, "xp": 0.0}
		ItemGen.ensure(w, r)
		var price := ceilf(90.0 * pow(2.8, rarity) * pow(1.12, int(w["level"]) - 1))
		offers.append({"w": w, "price": price, "sold": false})
	data["merchant"] = {"period": _period(), "offers": offers}

func buy_offer(i: int) -> bool:
	var offers := merchant_offers()
	var o: Dictionary = offers[i]
	if bool(o["sold"]) or float(data["vault"]) < float(o["price"]):
		return false
	data["vault"] = float(data["vault"]) - float(o["price"])
	var w: Dictionary = o["w"].duplicate()
	w["rarity"] = int(w["rarity"])
	w["level"] = int(w["level"])
	add_weapon(w)
	o["sold"] = true
	save_game()
	return true

func reroll_cost() -> float:
	return ceilf(60.0 * pow(2.0, int(data["unlocked"]) - 1))

func reroll_merchant() -> bool:
	if float(data["vault"]) < reroll_cost():
		return false
	data["vault"] = float(data["vault"]) - reroll_cost()
	data["next_uid"] = int(data["next_uid"]) + 1   # anderer Seed
	_roll_merchant()
	save_game()
	return true


# --- Gildenhaus: Rekruten ------------------------------------------------------------
func sync_recruits() -> void:
	var list: Array = []
	for r in data.get("recruits", []):
		var nm = r["name"]
		if r.has("sur"):
			nm = ItemGen.name_key("RN_" + String(r["id"]), String(r["first"]), r["sur"])
		list.append({"id": r["id"], "name": nm, "class": r["class"], "accent": Color(String(r["accent"])),
			"trait": r["trait"], "trait2": String(r.get("trait2", "")), "tier": int(r["tier"])})
	Defs.RECRUITS = list

func guild_offers() -> Array:
	var g: Dictionary = data["guild"]
	if int(g.get("period", -1)) != _period() or not g.has("offers"):
		_roll_guild()
	var offers: Array = data["guild"]["offers"]
	for i in offers.size():
		var o: Dictionary = offers[i]
		if o.has("sur"):
			o["name"] = ItemGen.name_key("RN_off%d" % i, String(o["first"]), o["sur"])
	return offers

## Neuer Held aus dem Generator: Name, Farbe, Klasse, Eigenschaft(en) je Grad.
func gen_hero(r: RandomNumberGenerator, tier: int) -> Dictionary:
	var classes: Array = Defs.CLASSES.keys()
	var traits: Array = Defs.TRAITS.keys()
	var nm := ItemGen.roll_name(r)
	var t1: String = traits[r.randi() % traits.size()]
	var t2 := ""
	if tier >= 3:
		var rest := traits.filter(func(t): return t != t1)
		t2 = rest[r.randi() % rest.size()]
	return {"first": nm["first"], "sur": nm["sur"], "name": ItemGen.full_name(nm["first"], nm["sur"], true),
		"class": classes[r.randi() % classes.size()], "trait": t1, "trait2": t2, "tier": tier,
		"accent": ItemGen.ACCENTS[r.randi() % ItemGen.ACCENTS.size()]}

func _roll_guild() -> void:
	var lvl := building_level("guild")
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(_period()) + "g" + str(data["recruits"].size()) + str(data["next_uid"]))
	var offers: Array = []
	for i in 2 + lvl / 2:
		var roll := r.randf() * 100.0
		var tier := 0
		if roll < 4.0 + lvl * 3.0:
			tier = 2
		elif roll < 25.0 + lvl * 5.0:
			tier = 1
		var o := gen_hero(r, tier)
		o["hired"] = false
		offers.append(o)
	data["guild"] = {"period": _period(), "offers": offers}

# --- Heldenaufträge: Gold → zufälliger Held mit Grad ---------------------------------
func commission_price(kind: String) -> float:
	var c: Dictionary = Defs.COMMISSIONS[kind]
	return ceilf(float(c["base"]) * pow(1.15, data["recruits"].size()) * pow(1.5, maxi(0, int(data["unlocked"]) - 1)))

## Chancen je Grad in Prozent (Gildenstufe verschiebt etwas von Gewöhnlich nach oben).
func commission_odds(kind: String) -> Array:
	var o: Array = (Defs.COMMISSIONS[kind]["odds"] as Array).duplicate()
	var shift := 2.0 * maxi(0, building_level("guild") - 1)
	var take := minf(shift, float(o[0]) if float(o[0]) > 0.0 else float(o[1]) * 0.5)
	if float(o[0]) > 0.0:
		o[0] = float(o[0]) - take
	else:
		o[1] = float(o[1]) - take
	o[2] = float(o[2]) + take * 0.6
	o[3] = float(o[3]) + take * 0.3
	o[4] = float(o[4]) + take * 0.1
	var total := 0.0
	for v in o:
		total += float(v)
	return o.map(func(v): return float(v) / total * 100.0)

func can_commission(kind: String) -> bool:
	return building_level("guild") > 0 and float(data["vault"]) >= commission_price(kind)

## Auftrag aufgeben: kostet Gold, bringt einen zufälligen Helden (Klasse, Name, Eigenschaft, Grad).
## Gibt die ID des neuen Helden zurück ("" wenn nicht möglich).
func commission(kind: String, r: RandomNumberGenerator = rng) -> String:
	if not can_commission(kind):
		return ""
	data["vault"] = float(data["vault"]) - commission_price(kind)
	var odds := commission_odds(kind)
	var roll := r.randf() * 100.0
	var grade := 0
	for i in odds.size():
		roll -= float(odds[i])
		if roll <= 0.0:
			grade = i
			break
	data["pity"] = int(data.get("pity", 0)) + 1
	if grade < 2 and int(data["pity"]) >= Defs.PITY:
		grade = 2
	if grade >= 2:
		data["pity"] = 0
	data["commissions"] = int(data.get("commissions", 0)) + 1
	var g := gen_hero(r, grade)
	var cls: String = g["class"]
	var hid := "r%d" % int(data["next_uid"])
	data["next_uid"] = int(data["next_uid"]) + 1
	g["id"] = hid
	data["recruits"].append(g)
	var w := {"uid": 0, "type": Defs.CLASSES[cls]["weapon"], "rarity": mini(grade, 3), "level": 1, "plus": 0, "xp": 0.0}
	add_weapon(w)
	data["heroes"][hid] = {"level": 1, "xp": 0.0, "weapon": w["uid"], "stars": 0}
	if data["party"].size() < 4:
		data["party"].append(hid)
	sync_recruits()
	save_game()
	return hid

func recruit_price(o: Dictionary) -> float:
	return Defs.recruit_price(int(o["tier"]), data["recruits"].size())

func hire(i: int) -> String:
	var offers := guild_offers()
	var o: Dictionary = offers[i]
	var price := recruit_price(o)
	if bool(o["hired"]) or float(data["vault"]) < price or building_level("guild") <= 0:
		return ""
	data["vault"] = float(data["vault"]) - price
	var hid := "r%d" % int(data["next_uid"])
	data["next_uid"] = int(data["next_uid"]) + 1
	var rec := {"id": hid, "name": o["name"], "class": o["class"], "accent": o["accent"], "trait": o["trait"], "tier": int(o["tier"])}
	for k in ["first", "sur", "trait2"]:
		if o.has(k):
			rec[k] = o[k]
	data["recruits"].append(rec)
	var w := {"uid": 0, "type": Defs.CLASSES[o["class"]]["weapon"], "rarity": 0, "level": 1, "plus": 0, "xp": 0.0}
	add_weapon(w)
	data["heroes"][hid] = {"level": 1, "xp": 0.0, "weapon": w["uid"], "stars": 0}
	o["hired"] = true
	sync_recruits()
	save_game()
	return hid
