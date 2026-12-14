extends Node
## Globaler Spielzustand: Speicherstand, Meta-Progression, Run-Ablauf.

signal changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var data: Dictionary = {}
var run: RunState = null
var rng := RandomNumberGenerator.new()
var persist := true            # Tests schalten das Speichern ab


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
		"talents": {"hp": 0, "atk": 0, "gold": 0, "dice": 0, "energy": 0},
		"unlocked": 1, "best": {},
		"locale": "", "intro_seen": false, "next_uid": 1, "runs": 0,
	}
	for h in Defs.HEROES:
		var cls: Dictionary = Defs.CLASSES[h["class"]]
		var uid: int = d["next_uid"]
		d["next_uid"] = uid + 1
		d["weapons"].append({"uid": uid, "type": cls["weapon"], "rarity": 0, "level": 1, "plus": 0})
		d["heroes"][h["id"]] = {"level": 1, "xp": 0.0, "weapon": uid}
	return d

func load_game() -> void:
	data = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in parsed.keys():
			data[k] = parsed[k]
		# Fehlende Helden/Talente nach Updates ergänzen
		var fresh := default_data()
		for hid in fresh["heroes"].keys():
			if not data["heroes"].has(hid):
				data["heroes"][hid] = fresh["heroes"][hid]
		for t in fresh["talents"].keys():
			if not data["talents"].has(t):
				data["talents"][t] = 0

func save_game() -> void:
	if not persist:
		changed.emit()
		return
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
	save_game()


# --- Helden & Waffen -------------------------------------------------------------
func hero(hid: String) -> Dictionary:
	return data["heroes"][hid]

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

func hero_stats(hid: String) -> Dictionary:
	var cls: Dictionary = Defs.CLASSES[Defs.class_of(hid)]
	var lvl := hero_level(hid)
	var lm := pow(Defs.HERO_LEVEL_GROWTH, lvl - 1)
	var w := hero_weapon(hid)
	return {
		"max_hp": ceilf(float(cls["hp"]) * lm * (1.0 + 0.08 * talent("hp"))),
		"atk": float(cls["atk"]) * lm * Defs.weapon_mult(w) * (1.0 + 0.08 * talent("atk")),
	}

func add_xp(hid: String, amount: float) -> int:
	var h := hero(hid)
	h["xp"] = float(h["xp"]) + amount
	var ups := 0
	while float(h["xp"]) >= Defs.xp_needed(int(h["level"])):
		h["xp"] = float(h["xp"]) - Defs.xp_needed(int(h["level"]))
		h["level"] = int(h["level"]) + 1
		ups += 1
	return ups

func weapon_name(w: Dictionary) -> String:
	if w.is_empty():
		return "-"
	var s := "%s %s" % [tr(Defs.RARITY_KEYS[int(w["rarity"])]), tr(Defs.WEAPON_TYPES[w["type"]]["name"])]
	s += "  " + tr("LV") + " " + str(int(w["level"]))
	if int(w["plus"]) > 0:
		s += "  +" + str(int(w["plus"]))
	return s

func hero_for_weapon_type(wtype: String) -> String:
	for h in Defs.HEROES:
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

func equip_best_all() -> void:
	for h in Defs.HEROES:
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
	var cost := Defs.weapon_level_cost(w)
	if float(data["vault"]) < cost:
		return false
	data["vault"] = float(data["vault"]) - cost
	w["level"] = int(w["level"]) + 1
	save_game()
	return true

## Verbessern +n: "ok", "fail", "down" oder "" (zu wenig Gold).
func upgrade_weapon(w: Dictionary) -> String:
	var cost := Defs.upgrade_cost(w)
	if float(data["vault"]) < cost:
		return ""
	data["vault"] = float(data["vault"]) - cost
	var plus := int(w["plus"])
	var res := "ok"
	if rng.randf() < Defs.upgrade_chance(plus):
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
	var types := Defs.WEAPON_TYPES.keys()
	var lvl := 1 + rng.randi_range(0, 2) + (run.depth / 3 if run else 0)
	return {"uid": 0, "type": types[rng.randi_range(0, types.size() - 1)], "rarity": rarity, "level": lvl, "plus": 0}

func add_weapon(w: Dictionary) -> void:
	w["uid"] = int(data["next_uid"])
	data["next_uid"] = int(data["next_uid"]) + 1
	data["weapons"].append(w)


# --- Talente -----------------------------------------------------------------------
func buy_talent(id: String) -> bool:
	var lvl := talent(id)
	if lvl >= int(Defs.TALENTS[id]["max"]):
		return false
	var cost := Defs.talent_cost(id, lvl)
	if float(data["souls"]) < cost:
		return false
	data["souls"] = float(data["souls"]) - cost
	data["talents"][id] = lvl + 1
	save_game()
	return true

func max_energy() -> int:
	return 4 + talent("energy")

func dice_min_face() -> int:
	return 1 + talent("dice")

func gold_mult() -> float:
	return (1.0 + 0.10 * talent("gold")) * (1.0 + 0.05 * int(data["favor"]))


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


# --- Run-Ablauf --------------------------------------------------------------------
func start_run(dungeon: int) -> void:
	run = RunState.new()
	run.rng.randomize()
	run.dungeon = dungeon
	for h in Defs.HEROES:
		run.hp[h["id"]] = hero_stats(h["id"])["max_hp"]
		run.slots[h["id"]] = int(h["slot"])
	gen_doors()

func gen_doors() -> void:
	run.resolved = false
	if run.is_boss_floor():
		run.doors = ["boss"]
		return
	var weights := {"fight": 5.0, "elite": 2.0 if run.depth >= 3 else 0.0, "treasure": 1.5, "gamble": 1.3, "shrine": 1.0}
	var count := 3 if run.rng.randf() < 0.5 else 2
	var doors: Array = []
	while doors.size() < count:
		var total := 0.0
		for k in weights.keys():
			if not doors.has(k):
				total += float(weights[k])
		var r := run.rng.randf() * total
		for k in weights.keys():
			if doors.has(k):
				continue
			r -= float(weights[k])
			if r <= 0.0:
				doors.append(k)
				break
	if not doors.has("fight") and not doors.has("elite"):
		doors[0] = "fight"
	run.doors = doors

func party_alive() -> bool:
	for hid in run.hp.keys():
		if float(run.hp[hid]) > 0.0:
			return true
	return false

func _make_enemy(eid: String, slot: int, elite := false) -> Combat.Unit:
	var d: Dictionary = Defs.ENEMIES[eid]
	var u := Combat.Unit.new()
	u.id = eid
	u.name_key = d["name"]
	u.shape = d["shape"]
	u.accent = Defs.DUNGEONS[run.dungeon]["accent"]
	u.row = d["row"]
	u.slot = slot
	u.boss = d.get("boss", false)
	u.revive = d.get("revive", false)
	u.pattern = d["pattern"]
	var hm := Defs.enemy_hp_mult(run.dungeon, run.depth, run.floors())
	var am := Defs.enemy_atk_mult(run.dungeon, run.depth, run.floors())
	if elite:
		hm *= 2.2
		am *= 1.5
		u.elite = true
	u.max_hp = ceilf(float(d["hp"]) * hm)
	u.hp = u.max_hp
	u.atk = float(d["atk"]) * am
	return u

func build_enemies(kind: String) -> Array:
	var dg: Dictionary = Defs.DUNGEONS[run.dungeon]
	var front: Array = dg["front"]
	var back: Array = dg["back"]
	var list: Array = []
	var r := run.rng
	match kind:
		"boss":
			list.append(_make_enemy(dg["boss"], 0))
			var adds: Array = dg["boss_adds"]
			list.append(_make_enemy(adds[0], 1))
			list.append(_make_enemy(adds[2], 2))
			if run.depth > 1:
				list.append(_make_enemy(adds[1], 3))
		"elite":
			list.append(_make_enemy(front[r.randi_range(0, front.size() - 1)], 0, true))
			list.append(_make_enemy(front[r.randi_range(0, front.size() - 1)], 1))
			if run.depth >= 5:
				list.append(_make_enemy(back[r.randi_range(0, back.size() - 1)], 2))
		_:
			var n := 2
			if run.depth >= 3 or run.in_abyss():
				n += 1
			if run.depth >= 6 and r.randf() < 0.4:
				n += 1
			for i in n:
				var pool: Array = front if i < 2 or r.randf() < 0.35 else back
				list.append(_make_enemy(pool[r.randi_range(0, pool.size() - 1)], i))
	return list

func build_heroes() -> Array:
	var list: Array = []
	for h in Defs.HEROES:
		var hid: String = h["id"]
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
		list.append(u)
	return list

func create_combat(kind: String) -> Combat:
	var steal_base := Defs.floor_gold(run.dungeon, run.depth) * run.greed_mult() * gold_mult()
	return Combat.new(build_heroes(), build_enemies(kind), run.rng, max_energy(), steal_base)

## Nach gewonnenem Kampf: HP übernehmen, Beute & EP vergeben.
func on_combat_won(kind: String, c: Combat) -> Dictionary:
	for u in c.heroes:
		run.hp[u.id] = u.hp
		run.slots[u.id] = u.slot
	var mult := {"fight": 1.0, "elite": 2.2, "boss": 5.0}.get(kind, 1.0) as float
	var gold := Defs.floor_gold(run.dungeon, run.depth) * mult * run.greed_mult() * gold_mult() + c.stolen
	run.bag += gold
	var reward := {"gold": gold, "levels": [], "weapon": {}, "unlocked": false}
	var xp := Defs.fight_xp(run.dungeon, run.depth) * mult
	for u in c.heroes:
		if u.alive():
			var ups := add_xp(u.id, xp)
			if ups > 0:
				reward["levels"].append(u.id)
				# Level-Up erhöht auch die aktuellen HP
				var new_max: float = hero_stats(u.id)["max_hp"]
				run.hp[u.id] = minf(new_max, float(run.hp[u.id]) + (new_max - u.max_hp))
	if kind == "elite" or kind == "boss" or run.rng.randf() < 0.08:
		var w := roll_weapon(1 if kind == "boss" else 0)
		run.items.append(w)
		reward["weapon"] = w
	if kind == "boss" and not run.boss_done:
		run.boss_done = true
		var nxt := run.dungeon + 2
		if nxt > int(data["unlocked"]) and nxt <= Defs.playable_dungeons():
			data["unlocked"] = nxt
			reward["unlocked"] = true
	run.resolved = true
	run.last_reward = reward
	save_game()
	return reward

func open_treasure() -> Dictionary:
	var gold := Defs.floor_gold(run.dungeon, run.depth) * 1.6 * run.greed_mult() * gold_mult()
	run.bag += gold
	var reward := {"gold": gold, "levels": [], "weapon": {}}
	if run.rng.randf() < 0.35:
		var w := roll_weapon()
		run.items.append(w)
		reward["weapon"] = w
	run.resolved = true
	run.last_reward = reward
	return reward

func use_shrine() -> Dictionary:
	for h in Defs.HEROES:
		var hid: String = h["id"]
		var mx: float = hero_stats(hid)["max_hp"]
		var cur := float(run.hp[hid])
		run.hp[hid] = maxf(mx * 0.3, minf(mx, cur + mx * 0.35))
	run.resolved = true
	run.last_reward = {"shrine": true}
	return run.last_reward

## Weiter in die nächste Etage.
func go_deeper() -> void:
	run.greed += 2 if run.in_abyss() else 1
	run.depth += 1
	for h in Defs.HEROES:
		var hid: String = h["id"]
		if float(run.hp[hid]) > 0.0:
			var mx: float = hero_stats(hid)["max_hp"]
			run.hp[hid] = minf(mx, float(run.hp[hid]) + mx * 0.10)
	run.last_reward = {}
	gen_doors()

## Teilen: Anteil p (0..1) des Gold-Beutels + alle Waffen sichern.
func share(p: float) -> float:
	var amount := run.bag * p
	run.bag -= amount
	data["vault"] = float(data["vault"]) + amount
	for w in run.items:
		add_weapon(w)
	run.items.clear()
	run.greed = int(floor(run.greed * (1.0 - p)))
	save_game()
	return amount

func _record_best() -> void:
	var key := str(run.dungeon)
	data["best"][key] = maxi(int(data["best"].get(key, 0)), run.depth)

## Run beenden. died = true → Beutel verloren.
func end_run(died: bool) -> Dictionary:
	var souls := Defs.souls_for(run.dungeon, run.depth)
	var summary := {"died": died, "depth": run.depth, "dungeon": run.dungeon, "souls": souls,
		"gold": 0.0, "lost": 0.0, "items": run.items.size()}
	if died:
		summary["lost"] = run.bag
	else:
		summary["gold"] = run.bag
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
		"gold": Defs.floor_gold(run.dungeon, d) * (1.0 + 0.10 * greed_next) * gold_mult(),
		"threat": Defs.enemy_hp_mult(run.dungeon, d, run.floors()) / Defs.enemy_hp_mult(run.dungeon, run.depth, run.floors()),
	}
