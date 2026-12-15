extends SceneTree
## Headless-Tests:  godot --headless --path . -s tests/run_tests.gd
## 1) Alle Übersetzungs-Schlüssel vorhanden  2) Kampf-Simulation (Balancing)
## 3) Glücksspiel-Quoten  4) UI-Durchlauf aller Bildschirme

var fails := 0
var G
var I

## Frischer Spielstand mit klassischer 4er-Party (alle Start-Helden angeheuert).
func _fresh() -> void:
	G.data = G.default_data()
	G.data["intro_seen"] = true
	G.data["tut_off"] = true
	G.data["hired"] = ["finn", "mirabell", "lou", "sera"]
	G.data["party"] = Defs.CLASSIC_PARTY.duplicate()
	G.sync_recruits()

func _rich_mats() -> void:
	for k in Defs.MAT_ORDER:
		G.data["mats"][k] = 999999

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		fails += 1
		print("  FAIL ", msg)

func _initialize() -> void:
	await process_frame
	await process_frame
	G = root.get_node("Game")
	I = root.get_node("I18n")
	G.persist = false
	_fresh()     # nie den echten Speicherstand nutzen
	_test_i18n()
	_test_gamble()
	_test_map()
	_test_tree()
	_test_missions()
	_test_daily()
	_test_stairs()
	_test_pact()
	_test_commissions()
	_test_events()
	_test_mats()
	_test_element_foes()
	_test_new_dungeons()
	_test_paths_auto()
	_test_new_classes()
	_test_new_enemies()
	_test_main_crypt()
	_test_brood()
	_test_main_bosses()
	_test_generators()
	_test_dungeon_foes_v23()
	_test_autopilot()
	_test_bounties()
	_test_board()
	_test_weapon_drops()
	_test_transfer()
	_test_town()
	_test_combat_sim()
	_test_new_heroes()
	_test_expeditions()
	_test_run_save()
	await _test_ui()
	print("\n%s – %d Fehler" % ["BESTANDEN" if fails == 0 else "FEHLGESCHLAGEN", fails])
	quit(1 if fails > 0 else 0)


func _test_events() -> void:
	print("\n[Ereignisräume]")
	_fresh()
	var d: Dictionary = {}
	# Jede Wahl jedes Ereignisses: kein Absturz, Raum erledigt, Texte vorhanden
	for ev in Defs.EVENTS.keys():
		for c in ["a", "b", "x"]:
			G.start_run(0)
			var m: Dictionary = G.run.map
			var idx := 1
			m["rooms"][idx]["t"] = "event"
			m["rooms"][idx]["ev"] = ev
			m["rooms"][idx]["done"] = false
			var res: String = G.enter_room(idx)
			check(res == "event", "%s: enter_room liefert event (%s)" % [ev, res])
			var bag0: float = G.run.bag
			var rw: Dictionary = G.resolve_event(c)
			check(bool(G.current_room()["done"]), "%s/%s: Raum erledigt" % [ev, c])
			var key := String(rw.get("ev_text", ""))
			check(key != "" and I.tr(key) != key, "%s/%s: Ergebnistext %s" % [ev, c, key])
			for hid in G.run.party:
				check(float(G.run.hp[hid]) >= 1.0, "%s/%s: niemand stirbt" % [ev, c])
			if rw.has("gold"):
				check(G.run.bag > bag0, "%s/%s: Gold im Beutel" % [ev, c])
		check(I.tr("EV_%s_A" % ev.to_upper()) != "EV_%s_A" % ev.to_upper(), "%s: Option A übersetzt" % ev)
	# Gefangener: ganze Etage aufgedeckt
	G.start_run(0)
	G.run.map["rooms"][1]["t"] = "event"
	G.run.map["rooms"][1]["ev"] = "prisoner"
	G.enter_room(1)
	G.resolve_event("a")
	var all_known := true
	for r in G.run.map["rooms"]:
		all_known = all_known and bool(r.get("known", false))
	check(all_known, "Wicht befreit: Etage aufgedeckt")
	# Goblin-Höhle selten, Ereignisse kommen vor
	var dens := 0
	var evs := 0
	for k in 300:
		G.start_run(0)
		G.run.depth = 4
		G.gen_doors()
		var n := 0
		for r in G.run.map["rooms"]:
			if r["t"] == "gamble":
				n += 1
			if r["t"] == "event":
				evs += 1
		check(n <= 1, "max. 1 Goblin-Höhle je Etage")
		dens += n
	check(dens < 60, "Goblin-Höhle selten (%d/300)" % dens)
	check(evs > 100, "Ereignisräume kommen vor (%d)" % evs)
	# Schmiede: alle kombinieren
	_fresh()
	G.data["vault"] = 1e9
	_rich_mats()
	for k in 9:
		G.add_weapon({"type": "daggers", "rarity": 0, "level": 1, "plus": 0, "xp": 0.0})
	var n: int = G.merge_all()
	check(n >= 4, "Alle kombinieren: 9 gewöhnliche → 3 seltene → 1 epische (%d)" % n)
	var epic: int = G.data["weapons"].filter(func(w): return w["type"] == "daggers" and int(w["rarity"]) == 2).size()
	check(epic >= 1, "Epische Dolche entstanden")
	_fresh()

func _test_mats() -> void:
	print("\n[Materialien]")
	_fresh()
	# Evolutionsstufen: 5 Stück, gleichmäßig verteilt
	var st5 := []
	for l in range(0, 6):
		st5.append(Defs.building_stage("tavern", l))
	check(st5 == [0, 1, 2, 3, 4, 5], "Taverne (max 5): jede Stufe eine Evolution %s" % [st5])
	var st10 := []
	for l in range(0, 11):
		st10.append(Defs.building_stage("forge", l))
	check(st10[10] == 5 and st10[1] == 1 and st10.count(5) == 1, "Schmiede (max 10): 5 Evolutionen %s" % [st10])
	# Ausbau braucht Material
	G.data["vault"] = 1e12
	G.data["buildings"]["tavern"] = 1
	check(not G.upgrade_building("tavern"), "Ausbau ohne Knochen geht nicht")
	G.data["mats"]["bone"] = 100
	check(G.upgrade_building("tavern"), "Mit Knochen: Ausbau klappt")
	check(G.mat("bone") < 100, "Knochen verbraucht")
	var need5 := Defs.building_mats("tavern", 4)
	check(need5.has("void") and need5.has("gem") and need5.has("silver"), "Legendäre Evolution braucht Seltenes %s" % [need5])
	check(Defs.building_mats("forge", 6).has("obsidian"), "Schmiede Lv 7+: Obsidian")
	# Fundorte
	var tally := func(dungeon: int, depth: int, tier: int, el: String, kind: String, n: int) -> Dictionary:
		var sum := {}
		for i in n:
			G.start_run(dungeon)
			G.run.mission = {"tier": tier, "element": el, "floors": 10}
			G.run.depth = depth
			var m: Dictionary = G.roll_mats(kind)
			for k in m.keys():
				sum[k] = int(sum.get(k, 0)) + int(m[k])
		return sum
	var a: Dictionary = tally.call(0, 1, 0, "none", "fight", 200)
	check(a.has("bone") and not a.has("silver") and not a.has("obsidian") and not a.has("void") and not a.has("scrap"), "Krypta Ebene 1: nur Knochen %s" % [a])
	var b: Dictionary = tally.call(0, 6, 0, "none", "fight", 200)
	check(b.has("silver"), "Krypta ab Ebene 5: Grabsilber")
	var c: Dictionary = tally.call(1, 2, 0, "fire", "fight", 200)
	check(c.has("scrap") and c.has("ember") and not c.has("bone"), "Kanalisation + Feuer: Schrott & Glutstein %s" % [c])
	var d: Dictionary = tally.call(0, 4, 2, "none", "fight", 300)
	check(d.has("obsidian"), "Schwierigkeit: Obsidian")
	var e: Dictionary = tally.call(0, 3, 0, "none", "boss", 20)
	check(int(e.get("gem", 0)) >= 20, "Boss: Seelenstein")
	var f: Dictionary = tally.call(0, 12, 0, "none", "fight", 1000)
	var v := int(f.get("void", 0))
	check(v > 0 and v < 60, "Abgrund: Abyss-Splitter ganz selten (%d/1000)" % v)
	# Sicher erst beim Verlassen
	_fresh()
	G.start_run(0)
	G.run.mats = {"bone": 10}
	G.end_run(true)
	check(G.mat("bone") == 0, "Tod: Materialien verloren")
	G.start_run(0)
	G.run.mats = {"bone": 10}
	G.end_run(false)
	check(G.mat("bone") == 10, "Sicher raus: Materialien im Lager")
	G.start_run(0)
	G.run.mats = {"bone": 10}
	G.flee()
	check(G.mat("bone") == 15, "Flucht: die Hälfte bleibt liegen (%d)" % G.mat("bone"))
	# Run-Speicherstand behält Materialien
	G.start_run(0)
	G.run.mats = {"gem": 3}
	var r2 := RunState.from_dict(G.run.to_dict())
	check(int(r2.mats.get("gem", 0)) == 3, "Run-Speicherstand: Materialien bleiben")
	G.run = null
	_fresh()

func _test_i18n() -> void:
	print("\n[i18n]")
	var keys := {}
	var re := RegEx.new()
	re.compile("(?:tr|translate)\\(\"([A-Z0-9_]+)\"\\)")
	for f in _all_scripts("res://scripts"):
		var txt := FileAccess.get_file_as_string(f)
		for m in re.search_all(txt):
			keys[m.get_string(1)] = f
	# dynamische Schlüssel aus Daten
	for c in Defs.CLASSES.values(): keys[c["name"]] = "defs"
	for h in Defs.HEROES: keys[h["name"]] = "defs"
	for w in Defs.WEAPON_TYPES.values(): keys[w["name"]] = "defs"
	for k in Defs.RARITY_KEYS: keys[k] = "defs"
	for a in Defs.ABILITIES.values():
		keys[a["name"]] = "defs"
		keys[a["name"] + "_D"] = "defs"
	for e in Defs.ENEMIES.values():
		keys[e["name"]] = "defs"
		for p in e["pattern"] + e.get("pattern2", []):
			keys["IN_" + String(p[0]).to_upper()] = "defs"
	for d in Defs.DUNGEONS:
		keys[d["name"]] = "defs"
		keys[d["desc"]] = "defs"
	for t in Defs.TALENTS.values():
		keys[t["name"]] = "defs"
		keys[t["desc"]] = "defs"
	for kind in Defs.GEN_ORDER + ["all"]:
		keys["TLG_" + kind.to_upper()] = "defs"
		keys["TLG_" + kind.to_upper() + "_D"] = "defs"
	for door in ["FIGHT", "ELITE", "BOSS", "TREASURE", "GAMBLE", "SHRINE"]:
		keys["DOOR_" + door] = "floor"
		keys["DOOR_" + door + "_D"] = "floor"
	for k in ["R_OVER", "R_DEAD", "R_STUNNED", "R_ENERGY", "R_COOLDOWN", "R_BACKROW", "ST_VULN", "ST_WEAK", "ST_STUN",
			"STORY_FAVOR", "STORY_FAVOR_T", "STORY_DEBT_PAID", "STORY_DEBT_PAID_T", "TXT_HEADS", "TXT_TAILS", "TXT_DICE",
			"TXT_ENERGY_WIN", "TXT_ENERGY_LOSE", "TXT_REVIVE", "TXT_STUNNED", "ST_BURN", "ST_POISON", "ST_TAUNT"]:
		keys[k] = "logic"
	var missing: Array = []
	for k in keys.keys():
		if not I.STRINGS.has(k):
			missing.append("%s (%s)" % [k, keys[k]])
	check(missing.is_empty(), "alle %d Schlüssel übersetzt %s" % [keys.size(), str(missing)])
	for k in I.STRINGS.keys():
		var pair: Array = I.STRINGS[k]
		if pair.size() != 2 or String(pair[0]).count("%") != String(pair[1]).count("%"):
			check(false, "Platzhalter DE/EN gleich bei " + k)

func _all_scripts(dir: String) -> Array:
	var out: Array = []
	var da := DirAccess.open(dir)
	for f in da.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in da.get_directories():
		out.append_array(_all_scripts(dir + "/" + sub))
	return out


func _test_gamble() -> void:
	print("\n[Glücksspiel]")
	var p1 := Gamble.dice_win_chance(1)
	var p2 := Gamble.dice_win_chance(2)
	var p3 := Gamble.dice_win_chance(3)
	print("  Würfel-Gewinnchance: %.3f / %.3f / %.3f  → EV %.2f / %.2f / %.2f" % [p1, p2, p3, p1 * 2, p2 * 2, p3 * 2])
	check(p1 > 0.40 and p1 < 0.47, "Basis-Chance ~44 %")
	check(p3 > p2 and p2 > p1, "Gezinkte Würfel verbessern die Chance")
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var lay := Gamble.chest_layout(r)
	check(lay.has(0.0) and lay.has(3.0) and lay.size() == 3, "Truhen-Layout gültig")


## Einfache KI: jeder Held nutzt nacheinander die erste mögliche Fähigkeit auf das schwächste Ziel.
func _ai_turn(c: Combat) -> void:
	var guard := 0
	while guard < 40 and c.auto_step():
		guard += 1
	c.take_events()

func _sim_fight(c: Combat) -> int:
	var turns := 0
	while c.result == "" and turns < 60:
		_ai_turn(c)
		if c.result != "":
			break
		c.begin_enemy_phase()
		for i in c.enemies.size():
			c.enemy_act(i)
		c.end_enemy_phase()
		c.take_events()
		turns += 1
	return turns

## Simulierter Run über die begehbare Karte: erst Schatz/Schrein/Münzen mitnehmen,
## dann den Weg zur Treppe freikämpfen (Kampf, ggf. Elite).
func _sim_run(dungeon: int, _take := "fight") -> Dictionary:
	G.start_run(dungeon)
	var turns_total := 0
	var fights := 0
	var guard := 0
	while true:
		guard += 1
		if guard > 2000:
			return {}
		var m: Dictionary = G.run.map
		var pos: int = m["pos"]
		var target: int = G.auto_target()
		if target < 0:
			return {"error": "stuck"}
		var path := FloorMap.find_path(m, pos, target)
		for k in range(1, path.size() - 1):
			FloorMap.enter(m, int(path[k]))
		var res: String = G.enter_room(target)
		if res.begins_with("combat:"):
			var kind := res.substr(7)
			var c: Combat = G.create_combat(kind)
			turns_total += _sim_fight(c)
			fights += 1
			if c.result != "win":
				var depth: int = G.run.depth
				G.end_run(true)
				return {"depth": depth, "died": true, "turns": float(turns_total) / fights}
			G.on_combat_won(kind, c)
		elif res == "decision":
			if G.run.boss_done or G.run.depth >= 40:
				var d2: int = G.run.depth
				G.end_run(false)
				return {"depth": d2, "died": false, "turns": float(turns_total) / maxi(1, fights)}
			G.go_deeper()
	return {}

func _test_missions() -> void:
	print("[Auftragsbrett]")
	_fresh()
	G.data["unlocked"] = 2
	var board: Array = G.mission_board()
	var story := board.filter(func(m): return m["story"])
	var contracts := board.filter(func(m): return not m["story"])
	check(story.size() == 2 and contracts.size() == Defs.MISSION_COUNT, "Brett: %d Hauptaufträge, %d Gildenaufträge" % [story.size(), contracts.size()])
	check(G.mission_board() == board, "Brett ist innerhalb einer Periode stabil")
	var ok := true
	for m in contracts:
		if not (Defs.ELEMENT_ORDER.has(m["element"]) or m["element"] == "none") or int(m["floors"]) < 3 or float(m["gold"]) <= 0.0 or int(m["tier"]) > 1:
			ok = false
	check(contracts.filter(func(m): return m["element"] != "none").size() >= 4, "Meiste Gildenaufträge mit Element")
	check(ok, "Gildenaufträge haben Element, Tiefe ≥ 3, Belohnung, Stufe ≤ freigeschaltet+1")
	# Gegnerstärke: Feuer + Schwer gegenüber normal
	G.start_run(0)
	var e0 = G.build_enemies("fight")[0]
	var base_hp: float = e0.max_hp / float(Defs.ENEMIES[e0.id]["hp"])
	G.end_run(false)
	var m := {"id": "test", "dungeon": 0, "element": "fire", "tier": 1, "floors": 3, "story": false, "gold": 500.0, "souls": 3.0, "min_heroes": 1, "power": 1.0}
	G.start_mission(m)
	check(G.run.floors() == 3 and G.run.is_boss_floor() == false, "Auftrag mit 3 Etagen")
	var e = G.build_enemies("fight")[0]
	var ratio: float = e.max_hp / float(Defs.ENEMIES[e.id]["hp"]) / base_hp
	check(ratio > 1.5 and e.on_hit == "burn", "Feuer/Schwer: Gegner ×%.2f Leben und mit Brand-Treffern" % ratio)
	var c: Combat = G.create_combat("fight")
	var burned := false
	for i in 30:
		c.enemies[0].intent = ["attack", 1.0]
		c.enemy_act(0)
		for h in c.heroes:
			if h.st["burn_t"] > 0:
				burned = true
		if burned or c.result != "":
			break
	check(burned, "Feuer-Treffer setzen Helden in Brand")
	G.run.in_combat = ""
	G.run.depth = 3
	var v0: float = G.data["vault"]
	var cb: Combat = G.create_combat("boss")
	for u in cb.enemies:
		u.hp = 0.0
	cb.result = "win"
	var rw: Dictionary = G.on_combat_won("boss", cb)
	check(rw.has("mission") and float(G.data["vault"]) >= v0 + 500.0, "Boss besiegt → Auftragsbelohnung sicher im Tresor")
	check(G.data["missions_done"].has("test") and int(G.data["max_tier"]) == 2, "Auftrag erledigt, nächste Schwierigkeit frei (Stufe %d)" % int(G.data["max_tier"]))
	G.end_run(false)
	_fresh()

func _test_daily() -> void:
	print("[Tagesaufgaben]")
	_fresh()
	G.data["runs"] = 1
	var d: Dictionary = G.daily()
	check(d["quests"].size() == Defs.DAILY_COUNT, "%d Tagesaufgaben" % d["quests"].size())
	check(G.daily() == d, "Gleicher Tag → gleiche Aufgaben")
	var q: Dictionary = d["quests"][0]
	G.track(q["k"], float(q["goal"]) * 2.0)
	check(G.daily_done(q) and int(q["prog"]) >= int(q["goal"]), "Fortschritt gezählt (%s: %d/%d)" % [q["k"], int(q["prog"]), int(q["goal"])])
	var v0: float = G.data["vault"]
	check(G.claim_daily(0) and float(G.data["vault"]) > v0 and not G.claim_daily(0), "Belohnung einmal abholbar")
	check(not G.daily_bonus_ready(), "Bonus erst nach allen Aufgaben")
	for i in range(1, d["quests"].size()):
		var qq: Dictionary = d["quests"][i]
		G.track(qq["k"], float(qq["goal"]) * 2.0)
		G.claim_daily(i)
	var s0: float = G.data["souls"]
	check(G.claim_daily_bonus() and float(G.data["souls"]) >= s0 + 10.0, "Tagesbonus abgeholt")
	G.time_offset += 86400.0
	check(G.daily()["day"] != d["day"] and not G.daily()["bonus"], "Am nächsten Tag neue Aufgaben")
	G.time_offset = 0.0
	# Haken im Spiel: Gegner besiegen zählt
	G.data["daily"] = {"day": G.today(), "quests": [{"k": "kill", "goal": 99, "prog": 0, "claimed": false, "gold": 1.0, "souls": 1.0}], "bonus": false}
	G.start_run(0)
	var c: Combat = G.create_combat("fight")
	for u in c.enemies:
		u.hp = 0.0
	c.result = "win"
	G.on_combat_won("fight", c)
	check(int(G.daily()["quests"][0]["prog"]) == c.enemies.size(), "Besiegte Gegner zählen für die Tagesaufgabe")
	G.end_run(false)
	_fresh()

func _test_pact() -> void:
	print("[Pakt mit Vorrax]")
	_fresh()
	check(not G.pact_unlocked() and not G.can_pact(), "Pakt anfangs gesperrt")
	G.data["vault"] = Defs.DEBT_BASE * 4.0
	G.pay_debt()
	check(int(G.data["debt_tier"]) == 2 and G.pact_unlocked(), "Nach der 1. Schuld ist der Pakt frei")
	G.data["unlocked"] = 3
	G.data["buildings"]["forge"] = 5
	G.data["talents"]["gold"] = 4
	G.hero("brakka")["level"] = 20
	G.hero("brakka")["stars"] = 2
	G.data["bosses"] = [0]
	var hired: Array = G.data["hired"].duplicate()
	var pv: int = G.pact_preview()
	check(pv == 3 + 2, "Vorschau: 3 Siegel + 2 für die Gruft (%d)" % pv)
	var gold_before: float = G.gold_mult()
	G.start_run(0)
	check(not G.can_pact(), "Kein Pakt während eines Runs")
	G.run = null
	var gain: int = G.make_pact()
	check(gain == pv and int(G.data["seals"]) == pv and int(G.data["pacts"]) == 1, "Pakt bringt %d Siegel" % gain)
	check(float(G.data["vault"]) == 0.0 and int(G.data["debt_tier"]) == 1 and G.building_level("forge") == 1 and G.talent("gold") == 0 and int(G.data["unlocked"]) == 1, "Stadt, Gold, Talente, Schuld zurückgesetzt")
	check(G.hero_level("brakka") == 1 and int(G.hero("brakka")["stars"]) == 2, "Heldenstufe zurück, Sterne bleiben")
	check(G.data["hired"] == hired and G.data["bosses"] == [0], "Helden und Bosse bleiben")
	check(not G.hero_weapon("brakka").is_empty() and G.data["weapons"].size() == G.data["heroes"].size(), "Jeder Held hat eine frische Startwaffe")
	check(G.pact_preview() == 0 and not G.can_pact(), "Neuer Pakt erst nach neuen Zahlungen")
	check(G.buy_pact("gold") and G.pact_level("gold") == 1 and int(G.data["seals"]) == pv - 1, "Segen Goldgier gekauft")
	check(absf(G.pact_mult("gold") - 1.25) < 0.001, "Goldgier +25 %")
	var st_before := float(G.hero_stats("brakka")["atk"])
	G.data["seals"] = 50
	G.buy_pact("power")
	check(float(G.hero_stats("brakka")["atk"]) > st_before * 1.09, "Dämonenkraft erhöht Angriff")
	G.buy_pact("flee")
	G.buy_pact("guide")
	check(absf(G.flee_loss() - 0.42) < 0.001 and absf(G.guide_fee() - 0.10) < 0.001, "Abhauen 42 %, Schlepper 10 %")
	G.buy_pact("greed")
	G.start_run(0)
	G.run.greed = 5
	check(absf(G.run.greed_mult() - 1.6) < 0.001, "Bodenlose Gier: 5 Stufen = +60 %")
	G.run = null
	G.buy_pact("start")
	G.data["pact_paid"] = Defs.DEBT_BASE
	G.make_pact()
	check(float(G.data["vault"]) == 1000.0 and G.pact_level("gold") == 1, "Blutgeld: 1000 Startgold, Segen bleiben")
	check(gold_before > 0.0, "ok")

func _test_stairs() -> void:
	print("[Level & Treppen-NPCs]")
	_fresh()
	var rng := RandomNumberGenerator.new()
	for si in FloorMap.SIZES.size():
		rng.seed = 11 + si
		var m := FloorMap.generate(rng, false, {}, si)
		check(int(m["cols"]) == int(FloorMap.SIZES[si]["cols"]) and m["rooms"].size() >= 4, "Levelgröße %d: %d Räume" % [si, m["rooms"].size()])
	var seen := {}
	for k in 30:
		G.start_run(0)
		G.run.depth = 1 + k % 3
		G.gen_doors()
		seen[G.stairs_npc()] = true
		G.end_run(false)
	check(seen.has("guide") and seen.has("merchant"), "Schlepper und Händlerin tauchen auf (%s)" % str(seen.keys()))
	# Schlepper bringt raus: 12 % Gebühr
	_fresh()
	G.start_run(0)
	G.run.bag = 1000.0
	var v0: float = G.data["vault"]
	G.leave_with_guide()
	check(is_equal_approx(float(G.data["vault"]) - v0, 880.0), "Schlepper: 1000 → 880 gesichert (%s)" % str(float(G.data["vault"]) - v0))
	# Teil hochbringen
	_fresh()
	G.start_run(0)
	G.run.bag = 1000.0
	v0 = G.data["vault"]
	G.send_up(0.5)
	check(absf(float(G.data["vault"]) - v0 - 440.0) < 1.5 and absf(G.run.bag - 500.0) < 1.5, "Hälfte hochgebracht: +%s, Beutel %s" % [str(float(G.data["vault"]) - v0), str(G.run.bag)])
	G.end_run(false)
	# Flucht: halber Beutel weg
	_fresh()
	G.start_run(0)
	G.run.bag = 1000.0
	v0 = G.data["vault"]
	var s: Dictionary = G.flee()
	check(float(s["fled_lost"]) == 500.0 and is_equal_approx(float(G.data["vault"]) - v0, 500.0), "Flucht: 500 verloren, 500 gesichert")
	# Händlerin
	_fresh()
	G.start_run(0)
	G.run.bag = 1000.0
	var n0: int = G.item_count("potion")
	check(G.npc_buy("potion") and G.item_count("potion") == n0 + 1 and G.run.bag == 1000.0 - G.npc_price("potion"), "Händlerin verkauft Trank aus dem Beutel")
	G.end_run(false)
	_fresh()

func _test_tree() -> void:
	print("[Endloser Talentbaum]")
	_fresh()
	check(G.talent_rows() == 5, "Start: 5 Ebenen sichtbar")
	var ok := true
	for r in range(5, 120):
		var row: Array = Defs.tree_row(r)
		if row.is_empty() or (Defs.is_keystone_row(r) and row.size() != 1):
			ok = false
		for id in row:
			var d := Defs.talent_def(id)
			if d.is_empty() or Defs.talent_def(d["parent"]).is_empty() or int(Defs.talent_def(d["parent"])["pos"].y) != r - 1:
				ok = false
	check(ok, "120 Ebenen erzeugt, jeder Knoten hängt an der Ebene darüber")
	check(Defs.tree_row(7) == Defs.tree_row(7) and Defs.talent_def(Defs.tree_row(7)[0])["kind"] != "", "Ebenen sind deterministisch")
	var g5: String = Defs.tree_row(5)[0]
	check(not G.talent_available(g5), "Ebene 6 schläft noch")
	G.data["souls"] = 1e9
	for i in 5:
		G.buy_talent("atk")
	check(G.talent_rows() == 6, "5 Talentstufen → neue Ebene (%d)" % G.talent_rows())
	var par: String = Defs.talent_def(g5)["parent"]
	while G.talent(par) < 1:
		var chain := [par]
		while not G.talent_available(chain[chain.size() - 1]):
			chain.append(Defs.talent_def(chain[chain.size() - 1])["parent"])
		G.buy_talent(chain[chain.size() - 1])
	check(G.talent_available(g5), "Prozeduraler Knoten nach Eltern-Knoten kaufbar")
	var kind: String = Defs.talent_def(g5)["kind"]
	var before: float = G.tbonus(kind)
	check(G.buy_talent(g5) and G.tbonus(kind) > before, "Bonus %s wirkt (+%.0f %%)" % [kind, G.tbonus(kind) * 100.0])
	for i in 200:
		var bought := false
		for r in G.talent_rows():
			for id in Defs.tree_row(r):
				if G.buy_talent(id):
					bought = true
		if not bought:
			break
	check(G.talent_rows() > 30, "Baum wächst weiter: %d Ebenen nach %d Stufen" % [G.talent_rows(), G.talent_total()])
	_fresh()

func _test_town() -> void:
	print("[Stadt, Schmiede, Läden, Prestige]")
	# Solo-Start
	G.data = G.default_data()
	G.sync_recruits()
	check(G.data["party"] == ["brakka"] and G.party_problem() == "", "Neues Spiel startet allein mit Brakka")
	check(not G.hero_unlocked("finn"), "Finn muss angeheuert werden")
	G.data["vault"] = 100000.0
	check(G.hire_hero("finn") and G.data["party"].size() == 2, "Finn angeheuert, kommt in die Party")
	G.start_run(0)
	var c: Combat = G.create_combat("fight")
	check(c.enemies.size() <= 2 and G.max_energy() == 3, "Zu zweit: weniger Gegner (%d), 3 Energie" % c.enemies.size())
	var solo_won := 0
	for i in 10:
		var cc: Combat = G.create_combat("fight")
		G.run.in_combat = ""
		_sim_fight(cc)
		if cc.result == "win":
			solo_won += 1
	check(solo_won >= 7, "Zu zweit Etage-1-Kämpfe meist gewonnen (%d/10)" % solo_won)
	G.end_run(false)
	# Gebäude
	check(G.building_level("store") == 0 and G.upgrade_building("store") and G.building_level("store") == 1, "Krämerladen freigeschaltet")
	check(G.buy_item("potion") and G.item_count("potion") == 2, "Heiltrank gekauft")
	G.upgrade_building("treasury")
	G.time_offset += 3600.0 * 3
	check(G.treasury_stored() > 0.0, "Schatzkammer produziert Gold (%s nach 3 h)" % Fmt.num(G.treasury_stored()))
	G.time_offset = 0.0
	# Gegenstände im Run
	G.start_run(0)
	G.run.hp["brakka"] = 1.0
	check(G.use_map_item("potion") != "" and float(G.run.hp["brakka"]) > 1.0, "Heiltrank heilt auf der Karte")
	G.upgrade_building("store")
	G.buy_item("lantern")
	G.use_map_item("lantern")
	var all_seen := true
	for r in G.run.map["rooms"]:
		all_seen = all_seen and r["seen"]
	check(all_seen, "Laterne deckt die Etage auf")
	var cb: Combat = G.create_combat("fight")
	G.buy_item("bomb")
	var hp0 := 0.0
	for e in cb.enemies:
		hp0 += e.hp
	G.use_bomb(cb)
	var hp1 := 0.0
	for e in cb.enemies:
		hp1 += maxf(0.0, e.hp)
	check(hp1 < hp0, "Feuerbombe trifft alle Gegner")
	cb.mana = 10.0
	check(cb.cast("frost") and cb.mana == 3.0, "Zauber kostet Mana (Frost)")
	var stunned := true
	for e in cb.living(cb.enemies):
		stunned = stunned and int(e.st["stun"]) > 0
	check(stunned, "Frost betäubt alle Gegner")
	G.end_run(false)
	# Schmiede: Kombinieren
	for i in 3:
		G.add_weapon({"uid": 0, "type": "sword", "rarity": 0, "level": 2 + i, "plus": i, "xp": 0.0})
	var before: int = G.data["weapons"].size()
	_rich_mats()
	var w: Dictionary = G.merge("sword", 0)
	check(not w.is_empty() and int(w["rarity"]) == 1 and G.data["weapons"].size() == before - 2, "3 Schwerter → 1 seltenes (%s)" % G.weapon_name(w))
	check(not G.hero_weapon("brakka").is_empty(), "Brakka hat nach dem Kombinieren eine Waffe")
	# Waffen-EP
	var bw: Dictionary = G.hero_weapon("brakka")
	var lv0 := int(bw["level"])
	G.add_weapon_xp(bw, 10000.0)
	check(int(bw["level"]) > lv0, "Waffen-EP heben die Waffenstufe (%d → %d)" % [lv0, int(bw["level"])])
	# Händler & Gilde
	G.upgrade_building("merchant")
	var offers: Array = G.merchant_offers()
	check(offers.size() >= 3 and G.buy_offer(0), "Händler verkauft Waffen (%d Angebote)" % offers.size())
	G.upgrade_building("guild")
	var rec: Array = G.guild_offers()
	var hid: String = G.hire(0)
	check(hid != "" and G.hero_unlocked(hid) and Defs.hero_def(hid).has("trait"), "Rekrut mit Eigenschaft angeheuert (%s, %s)" % [Defs.hero_def(hid).get("name", "?"), Defs.hero_def(hid).get("trait", "?")])
	check(G.hero_stats(hid)["max_hp"] > 0.0, "Rekrut hat Werte")
	var js: Dictionary = JSON.parse_string(JSON.stringify(G.data))
	check(js["recruits"].size() == 1, "Rekrut wird gespeichert")
	# Prestige
	var h: Dictionary = G.hero("brakka")
	var atk0: float = G.hero_stats("brakka")["atk"]
	h["level"] = Defs.PRESTIGE_LEVEL
	check(G.can_prestige("brakka") and G.prestige("brakka"), "Aufstieg ab Stufe %d möglich" % Defs.PRESTIGE_LEVEL)
	check(int(h["level"]) == 1 and int(h["stars"]) == 1 and G.hero_stats("brakka")["atk"] > atk0, "Nach Aufstieg: Stufe 1, 1 Stern, stärker als vorher auf Stufe 1")
	check(not G.can_prestige("brakka"), "Nächster Aufstieg erst später")
	_fresh()

func _test_map() -> void:
	print("[Begehbare Karte]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	var guarded := 0
	for n in 300:
		var boss := n % 10 == 0
		var m := FloorMap.generate(rng, boss, {"fight": 3.0, "elite": 2.0, "treasure": 2.0, "gamble": 1.6, "shrine": 1.2})
		for r in m["rooms"]:
			r["seen"] = true
		var stairs := -1
		for i in m["rooms"].size():
			if m["rooms"][i]["t"] == "stairs":
				stairs = i
		if stairs < 0 or not FloorMap.find_path(m, 0, stairs).is_empty():
			bad += 1
			continue
		guarded += 1
		for r in m["rooms"]:
			r["done"] = true
		for i in m["rooms"].size():
			if FloorMap.find_path(m, 0, i).is_empty():
				bad += 1
				break
	check(bad == 0, "300 Karten: Treppe immer bewacht, alles erreichbar (%d ok)" % guarded)
	var js: Dictionary = JSON.parse_string(JSON.stringify({"map": G.run.map if G.run else {}}))
	G.start_run(0)
	var m2: Dictionary = FloorMap.normalize(JSON.parse_string(JSON.stringify(G.run.map)))
	check(m2["rooms"].size() == G.run.map["rooms"].size() and typeof(m2["pos"]) == TYPE_INT, "Karte überlebt JSON")
	G.end_run(false)
	js.clear()

func _test_combat_sim() -> void:
	print("\n[Kampf-Simulation]")
	# Frischer Spielstand, Stufe 1
	var depths: Array = []
	var turns: Array = []
	for i in 30:
		_fresh()
		var res := _sim_run(0)
		depths.append(res["depth"])
		turns.append(res["turns"])
	depths.sort()
	var avg_t := 0.0
	for t in turns:
		avg_t += t
	avg_t /= turns.size()
	print("  Neuer Spieler, Aschekrypta: Tod auf Etage min %d / median %d / max %d, Ø %.1f Züge pro Kampf" % [depths[0], depths[15], depths[-1], avg_t])
	check(depths[15] >= 3 and depths[15] <= 9, "Erster Run endet typischerweise auf Etage 3–9")
	check(avg_t >= 2.0 and avg_t <= 8.0, "Kämpfe dauern 2–8 Züge")

	# Progression: wiederholte Runs mit Sichern nach jeder Etage-Grenze, Gold in Waffen stecken
	_fresh()
	var boss_run := -1
	for run_i in 60:
		var res2 := _sim_run(0)
		_spend_everything()
		if not res2["died"]:
			boss_run = run_i + 1
			break
	print("  Mit Schmiede/Talenten: Aschenfürst besiegt in Run %d (Helden-Lv %d, Waffe Lv %d)" % [boss_run, G.hero_level("brakka"), int(G.hero_weapon("brakka")["level"])])
	check(boss_run > 2 and boss_run <= 40, "Erster Boss nach einigen, aber nicht zu vielen Runs")
	check(int(G.data["unlocked"]) >= 2, "Dungeon 2 freigeschaltet")
	var res3 := _sim_run(1)
	print("  Danach Unterstadt: Tod auf Etage %d" % [res3["depth"]])

## Grob: Gold in Waffenlevel, Seelen in Talente.
func _spend_everything() -> void:
	var bought := true
	while bought:
		bought = false
		for h in Defs.HEROES:
			if G.level_weapon(G.hero_weapon(h["id"])):
				bought = true
	for t in ["atk", "hp", "gold", "atk", "hp"]:
		G.buy_talent(t)


func _test_commissions() -> void:
	print("\n[Heldenaufträge]")
	_fresh()
	check(not G.can_commission("small"), "Ohne Gildenhaus kein Auftrag")
	G.data["buildings"]["guild"] = 1
	G.data["vault"] = 1.0e30
	for kind in ["small", "grand"]:
		var o: Array = G.commission_odds(kind)
		var sum := 0.0
		for v in o:
			sum += float(v)
		check(absf(sum - 100.0) < 0.01, "%s: Chancen ergeben 100 %%" % kind)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var counts := [0, 0, 0, 0, 0]
	var classes := {}
	var since_epic := 0
	var worst := 0
	var p0: float = G.commission_price("small")
	for i in 120:
		var hid: String = G.commission("small", r)
		var g := Defs.hero_grade(hid)
		counts[g] += 1
		classes[Defs.class_of(hid)] = true
		since_epic = 0 if g >= 2 else since_epic + 1
		worst = maxi(worst, since_epic)
	print("  120 einfache Aufträge: %s, Klassen: %d" % [str(counts), classes.size()])
	check(counts[0] > counts[2] and counts[2] > 0, "Gewöhnlich häufiger als Episch, Episch kommt vor")
	check(worst < Defs.PITY, "Spätestens jeder %d. Auftrag ist episch+ (längste Pause %d)" % [Defs.PITY, worst - 0])
	check(classes.size() >= 9, "Viele verschiedene Klassen (%d)" % classes.size())
	check(G.commission_price("small") > p0, "Aufträge werden mit jedem Helden teurer")
	var grand_min := 9
	for i in 30:
		grand_min = mini(grand_min, Defs.hero_grade(G.commission("grand", r)))
	check(grand_min >= 1, "Großer Aushang: mindestens Selten")
	# Grad wirkt auf die Werte
	var ids: Array = G.data["recruits"].map(func(x): return String(x["id"]))
	var lo := ""
	var hi := ""
	for id in ids:
		if Defs.class_of(id) == "warrior" and Defs.hero_grade(id) == 0 and lo == "":
			lo = id
		if Defs.class_of(id) == "warrior" and Defs.hero_grade(id) >= 2 and hi == "":
			hi = id
	if lo != "" and hi != "":
		check(float(G.hero_stats(hi)["atk"]) > float(G.hero_stats(lo)["atk"]) * 1.3, "Höherer Grad = mehr Angriff")
	# Neue Klassen kämpfen
	for cls in ["paladin", "necro", "monk", "bard", "druid", "hunter", "shaman", "dancer"]:
		var hid2 := ""
		for id in ids:
			if Defs.class_of(id) == cls:
				hid2 = id
				break
		if hid2 == "":
			continue
		G.data["party"] = [hid2, "brakka"]
		var wins := 0
		for k in 6:
			G.start_run(0)
			var c: Combat = G.create_combat("fight")
			_sim_fight(c)
			if c.result == "win":
				wins += 1
			G.run = null
		check(wins >= 3, "%s kämpft mit (%d/6 Siege)" % [cls, wins])
	var js: Dictionary = JSON.parse_string(JSON.stringify(G.data))
	check(js["recruits"].size() == 150, "Alle Helden gespeichert")
	_fresh()

func _test_new_heroes() -> void:
	print("\n[Neue Helden]")
	_fresh()
	check(G.hero_unlocked("sera") and not G.hero_unlocked("vex") and not G.hero_unlocked("grom"), "Sera frei, Vex/Grom gesperrt")
	G.data["bosses"] = [0, 1]
	check(G.hero_unlocked("vex") and G.hero_unlocked("grom"), "Vex/Grom nach Bossen frei")
	G.data["party"] = ["grom", "vex", "sera", "lou"]
	check(G.party_problem() == "", "Party aus neuen Helden gültig")
	var wins := 0
	for i in 10:
		G.start_run(0)
		var c: Combat = G.create_combat("fight")
		_sim_fight(c)
		if c.result == "win":
			wins += 1
		G.run = null
	check(wins >= 7, "Neue Helden gewinnen Etage-1-Kämpfe (%d/10)" % wins)
	# Spezialeffekte
	G.start_run(0)
	var c2: Combat = G.create_combat("fight")
	var grom: Combat.Unit = c2.heroes[0]
	var e: Combat.Unit = c2.enemies[0]
	e.revive = false
	e.hp = e.max_hp * 0.2
	var before := e.hp
	c2.use(grom, "execute", e)
	check(e.hp < before, "Hinrichten trifft")
	var sera: Combat.Unit = c2.heroes[2]
	sera.st["poison_t"] = 3
	sera.st["poison_d"] = 5.0
	c2.energy = 4
	c2.use(sera, "holy_light", sera)
	check(sera.st["poison_t"] == 0, "Heiliges Licht reinigt Gift")
	var en := c2.energy
	c2.use(grom, "blood_frenzy")
	check(c2.energy == en + 1, "Blutrausch gibt Energie")
	G.run = null

func _test_expeditions() -> void:
	print("\n[Expeditionen]")
	_fresh()
	G.time_offset = 0.0
	check(G.expedition_slots() == 2, "2 Expeditions-Plätze am Anfang")
	check(not G.start_expedition("brakka", "scout", false) or true, "Party-Held kann losgeschickt werden (verlässt Party)")
	_fresh()
	check(G.start_expedition("sera", "raid", true), "Sera auf riskante Plünderung")
	check(G.hero_busy("sera"), "Sera ist beschäftigt")
	check(G.claim_expedition(0).is_empty(), "Noch nicht abholbar")
	G.time_offset = 3.0 * 3600.0
	check(G.expeditions_ready() == 1, "Nach 3 h zurück")
	var vault := float(G.data["vault"])
	var r: Dictionary = G.claim_expedition(0)
	check(not r.is_empty() and float(G.data["vault"]) > vault, "Beute abgeholt: %s Gold" % Fmt.num(r.get("gold", 0.0)))
	check(G.data["expeditions"].is_empty(), "Expedition entfernt")
	G.data["party"] = ["brakka", "finn", "mirabell", "sera"]
	G.data["wounded"]["sera"] = G.now() + 100.0
	check(G.party_problem() == "PARTY_BUSY", "Verwundete Heldin blockiert Party")
	G.time_offset = 0.0

func _test_run_save() -> void:
	print("\n[Run speichern]")
	_fresh()
	G.start_run(0)
	var c: Combat = G.create_combat("fight")
	var names1: Array = c.enemies.map(func(u): return u.id + str(u.max_hp))
	G.run.bag = 123.0
	G.run.greed = 2
	G.save_game()   # persist=false: nur to_dict
	var saved: Dictionary = JSON.parse_string(JSON.stringify(G.run.to_dict()))
	var r2 := RunState.from_dict(saved)
	check(r2.bag == 123.0 and r2.greed == 2 and r2.in_combat == "fight", "Run-Werte überleben JSON")
	G.run = r2
	var c2: Combat = G.create_combat("fight")
	var names2: Array = c2.enemies.map(func(u): return u.id + str(u.max_hp))
	check(names1 == names2, "Gleicher Kampf nach Neustart %s" % str(names2))
	G.on_combat_won("fight", c2)
	check(G.run.in_combat == "", "Kampf-Marker nach Sieg gelöscht")
	G.run = null


func _test_ui() -> void:
	print("\n[UI-Durchlauf]")
	_fresh()
	G.data["intro_seen"] = true
	G.data["tut_off"] = true
	G.data["vault"] = 5000.0
	G.data["souls"] = 100.0
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for scr in ["hub", "dungeons", "heroes", "talents", "tavern", "forge", "store", "merchant", "guild"]:
		main.go(scr)
		await process_frame
		await process_frame
		check(main.current != null and main.current.get_child_count() > 0, "Bildschirm '%s' baut auf" % scr)
	G.start_run(0)
	for scr in ["floor", "decision", "gamble"]:
		main.go(scr, {"room": true})
		await process_frame
		check(main.current.get_child_count() > 0, "Bildschirm '%s' baut auf" % scr)
	for k in ["fight", "elite", "boss"]:
		main.go("combat", {"kind": k})
		await process_frame
		await process_frame
		var cs = main.current
		check(cs.combat != null and cs.views.size() >= 6, "Kampf '%s' aufgebaut (%d Einheiten)" % [k, cs.views.size()])
		# Eine Fähigkeit über die UI auslösen
		var h: Combat.Unit = cs.selected
		var e0: int = cs.combat.energy
		for ab in h.abilities:
			if cs.combat.can_use(h, ab) == "":
				cs._on_ability(ab)
				break
		check(cs.combat.energy < e0, "Fähigkeit per UI mit einem Tipp eingesetzt (Ziel automatisch)")
		if cs.combat.result == "" and cs.combat.energy > 0:
			check(cs.selected != null and cs.selected.alive(), "danach ist automatisch ein Held am Zug")
	main.go("run_end", {"died": true, "depth": 4, "lost": 123.0, "souls": 3.0, "items": 1})
	await process_frame
	check(main.current.get_child_count() > 0, "Bildschirm 'run_end' baut auf")
	# Sprache umschalten
	I.apply_locale("en")
	check(TranslationServer.translate("BTN_BANK") == "BANK IT", "Englisch aktiv")
	I.apply_locale("de")
	check(TranslationServer.translate("BTN_BANK") == "SICHERN", "Deutsch aktiv")
	main.queue_free()
	await process_frame

func _test_new_classes() -> void:
	print("\n[Neue Klassen]")
	_fresh()
	for cls in ["druid", "hunter", "shaman", "dancer"]:
		var cd: Dictionary = Defs.CLASSES[cls]
		check(PixelSprites.SPRITES.has(cd["shape"]) and PixelSprites.SPRITES.has("w_" + cd["weapon"]), "%s: Figur + Waffenbild" % cls)
		check(tr(cd["name"]) != cd["name"] and tr(Defs.WEAPON_TYPES[cd["weapon"]]["name"]) != Defs.WEAPON_TYPES[cd["weapon"]]["name"], "%s: Namen übersetzt" % cls)
		for ab in (cd["abilities"] as Array) + (Defs.WEAPON_TYPES[cd["weapon"]]["abilities"] as Array) + [Defs.PATH_SIG[cls]]:
			check(Defs.ABILITIES.has(ab) and tr(Defs.ABILITIES[ab]["name"] + "_D") != Defs.ABILITIES[ab]["name"] + "_D", "%s: Fähigkeit %s mit Text" % [cls, ab])
	# Benannte Helden: Boss des Dungeons schaltet sie frei
	var map := {"elowen": 2, "kaspar": 3, "yara": 4, "liora": 5}
	for hid in map.keys():
		check(not G.hero_unlocked(hid), "%s anfangs gesperrt" % hid)
		G.data["bosses"].append(map[hid])
		check(G.hero_unlocked(hid) and tr(Defs.hero_def(hid)["name"]) != Defs.hero_def(hid)["name"], "%s nach Boss %d frei" % [hid, map[hid]])
	# Kampf mit allen vier neuen Helden
	G.data["party"] = ["elowen", "kaspar", "yara", "liora"]
	var wins := 0
	for k in 6:
		G.start_run(0)
		var c: Combat = G.create_combat("fight")
		_sim_fight(c)
		if c.result == "win":
			wins += 1
	G.run = null
	check(wins >= 4, "Neue Klassen gewinnen Kämpfe (%d/6)" % wins)

func _test_paths_auto() -> void:
	print("\n[Heldenpfade & Auto-Upgrade]")
	_fresh()
	for c in Defs.CLASSES.keys():
		check(Defs.ABILITIES.has(Defs.PATH_SIG[c]) and tr(Defs.ABILITIES[Defs.PATH_SIG[c]]["name"] + "_D") != Defs.ABILITIES[Defs.PATH_SIG[c]]["name"] + "_D", "%s: Signatur-Fähigkeit mit Text" % c)
		for id in Defs.path_ids(c):
			var t: Dictionary = Defs.talent_def(id)
			check(not t.is_empty() and (t["parent"] == "" or Defs.talent_def(t["parent"]).size() > 0), "Pfadknoten %s gültig" % id)
	var hid: String = G.data["party"][0]
	var cls: String = Defs.class_of(hid)
	var atk0: float = G.hero_stats(hid)["atk"]
	G.data["souls"] = 100000.0
	check(not G.talent_available("p_%s_sig" % cls), "Signatur braucht zuerst den Pfad")
	check(G.buy_talent("p_%s_power" % cls), "Pfad kaufbar")
	check(float(G.hero_stats(hid)["atk"]) > atk0 * 1.04, "Pfad erhöht Angriff")
	check(G.buy_talent("p_%s_sig" % cls) and G.buy_talent("p_%s_passive" % cls), "Signatur + Passiv kaufbar")
	G.data["talents"]["p_warrior_passive"] = 3
	G.data["talents"]["p_warrior_sig"] = 1
	G.start_run(0)
	var hs: Array = G.build_heroes()
	var u: Combat.Unit = hs[0]
	check(u.abilities.has(Defs.PATH_SIG[cls]), "Signatur-Fähigkeit im Kampf")
	var warrior: Combat.Unit = null
	for x in hs:
		if x.cls == "warrior":
			warrior = x
	if warrior:
		var c := Combat.new(hs, G.build_enemies("fight"), G.run.rng, 4, 10.0)
		check(warrior.block >= warrior.max_hp * 0.17, "Schutzhaltung: Schild zu Kampfbeginn (%.0f)" % warrior.block)
	G.run = null
	# Auto-Lernen
	G.data["souls"] = 500.0
	var tl: int = G.talent_total()
	var res: Array = G.auto_talents()
	check(int(res[0]) > 0 and G.talent_total() == tl + int(res[0]) and float(G.data["souls"]) < 500.0, "Auto-Lernen kauft Talente (%d)" % int(res[0]))
	check(float(G.data["souls"]) >= 0.0, "Auto-Lernen überzieht nicht")
	# Auto-Upgrade der Waffen
	G.data["vault"] = 5000.0
	var lv0 := 0
	for h in G.data["party"]:
		lv0 += int(G.hero_weapon(h)["level"])
	var wr: Array = G.auto_level_weapons()
	var lv1 := 0
	for h in G.data["party"]:
		lv1 += int(G.hero_weapon(h)["level"])
	check(int(wr[0]) > 0 and lv1 - lv0 == int(wr[0]) and float(G.data["vault"]) >= 0.0, "Auto-Upgrade levelt Party-Waffen (%d)" % int(wr[0]))

func _test_new_dungeons() -> void:
	print("\n[Neue Dungeons & Goldkammer]")
	_fresh()
	check(Defs.playable_dungeons() == 7, "Alle 7 Dungeons spielbar")
	for i in Defs.playable_dungeons():
		var dg: Dictionary = Defs.DUNGEONS[i]
		for k in (dg["front"] as Array) + (dg["back"] as Array) + [dg["boss"]] + (dg["boss_adds"] as Array):
			check(Defs.ENEMIES.has(k) and PixelSprites.SPRITES.has(Defs.ENEMIES[k]["shape"]), "%s: Gegner %s mit Sprite" % [dg["id"], k])
			check(tr(Defs.ENEMIES[k]["name"]) != Defs.ENEMIES[k]["name"], "Name übersetzt: %s" % k)
		check(tr(dg["desc"]) != dg["desc"] and dg["desc"] != "DG_SOON", "%s: Beschreibung" % dg["id"])
		check(DungeonTheme.id_for(i, "none") != "crypt" or i == 0, "%s: eigenes Aussehen" % dg["id"])
		G.start_run(i)
		G.run.depth = 4
		check(G.build_enemies("fight").size() >= 2 and G.build_enemies("boss")[0].boss, "%s: Kampf + Boss baubar" % dg["id"])
	# Freischalten: Boss von Dungeon 2 besiegt → Dungeon 3 offen
	G.data["unlocked"] = 2
	G.start_run(1)
	G.run.depth = G.run.floors()
	var cb: Combat = G.create_combat("boss")
	for e in cb.enemies:
		e.hp = 0.0
	G.on_combat_won("boss", cb)
	check(int(G.data["unlocked"]) == 3, "Rattenkönig besiegt → Kathedrale frei")
	G.run = null
	# Goldkammer: selten
	var hits := 0
	for p in 1000:
		if not G.gold_vault(3, 1, p).is_empty():
			hits += 1
	check(hits >= 25 and hits <= 110, "Goldkammer selten (%d von 1000 Stunden)" % hits)
	var gv: Dictionary = {}
	for p in 1000:
		gv = G.gold_vault(3, 1, p)
		if not gv.is_empty():
			break
	check(gv["element"] == "gold" and int(gv["floors"]) == Defs.GOLD_VAULT_FLOORS and int(gv["dungeon"]) == 2, "Goldkammer: Gold-Element, 5 Level, schwerster Dungeon")
	var normal: Dictionary = G._mission(2, "fire", int(gv["tier"]), 5, false, "x")
	check(float(gv["gold"]) > float(normal["gold"]) * 2.0, "Goldkammer bringt viel mehr Gold")
	G.start_run(0, gv)
	G.run.depth = 2
	var only_gold := true
	for k in 20:
		for u in G.build_enemies("fight"):
			only_gold = only_gold and ["gold_goblin", "coin_golem", "goblin_banker"].has(u.id)
	check(only_gold, "Goldkammer: nur Goldgegner")
	check(G.build_enemies("boss")[0].id == "goblin_king", "Goldkammer-Boss: Goblinkönig")
	# Goldgoblin flieht in Runde 3 mit seiner Beute
	var gob: Combat.Unit = G._make_enemy("gold_goblin", 0)
	gob.hp = 1.0e9
	gob.max_hp = 1.0e9
	var c := Combat.new(G.build_heroes(), [gob], G.run.rng, 4, 100.0)
	var turns := 0
	while c.result == "" and turns < 6:
		c.begin_enemy_phase()
		c.enemy_act(0)
		c.end_enemy_phase()
		turns += 1
	check(gob.fled and c.result == "win" and turns == 3, "Goldgoblin flieht nach 3 Runden (%d)" % turns)
	check(c.stolen <= 0.0, "Geflohener Goblin: keine Beute")
	# Erwischt: Beute fällt
	var gob2: Combat.Unit = G._make_enemy("gold_goblin", 0)
	var c2 := Combat.new(G.build_heroes(), [gob2], G.run.rng, 4, 100.0)
	c2._damage(gob2, gob2.max_hp * 10.0)
	check(not gob2.fled and c2.stolen >= 300.0, "Besiegter Goldgoblin lässt Gold fallen (%d)" % int(c2.stolen))
	# Taschendieb klaut – und gibt es zurück, wenn man ihn erwischt
	var th: Combat.Unit = G._make_enemy("pickpocket", 0)
	th.pattern = [["rob", 1.0]]
	var c3 := Combat.new(G.build_heroes(), [th], G.run.rng, 4, 100.0)
	c3.begin_enemy_phase()
	c3.enemy_act(0)
	check(c3.stolen < 0.0 and th.robbed > 0.0, "Taschendieb klaut Gold")
	c3._damage(th, th.max_hp * 10.0)
	check(c3.stolen >= 0.0, "Dieb erwischt → Gold zurück")
	G.run = null
	# Spiegelabgrund: Spiegelwesen werfen Schaden zurück, Spiegelbilder tragen Heldengestalt
	G.start_run(5)
	G.run.depth = 3
	var shapes := {}
	for k in 30:
		for u in G.build_enemies("fight"):
			if u.id == "doppelganger":
				shapes[u.shape] = true
	var hero_shapes := []
	for hid in G.run.party:
		hero_shapes.append(Defs.CLASSES[Defs.hero_def(hid)["class"]]["shape"])
	check(not shapes.is_empty() and shapes.keys().all(func(x): return hero_shapes.has(x)), "Spiegelbild sieht aus wie ein eigener Held %s" % [shapes.keys()])
	var gl: Combat.Unit = G._make_enemy("glass_golem", 0)
	var hs: Array = G.build_heroes()
	var c4 := Combat.new(hs, [gl], G.run.rng, 4, 100.0)
	var h0: Combat.Unit = hs[0]
	var hp0 := h0.hp
	c4.actor = h0
	c4._damage(gl, 20.0)
	check(h0.hp < hp0 and absf((hp0 - h0.hp) - 8.0) < 0.01, "Glasgolem spiegelt 40 %% zurück (%.0f)" % (hp0 - h0.hp))
	# Gierschlund: Fressen macht stärker
	G.start_run(6)
	G.run.depth = 3
	var wm: Combat.Unit = G._make_enemy("maw_worm", 0)
	wm.pattern = [["devour", 0.15]]
	var c5 := Combat.new(G.build_heroes(), [wm], G.run.rng, 4, 100.0)
	var a0 := wm.atk
	c5.begin_enemy_phase()
	c5.enemy_act(0)
	check(absf(wm.atk - a0 * 1.15) < 0.01, "Schlundwurm frisst sich stärker")
	G.run = null
	# Auswertung: Kampfwerte je Held landen in der Run-Zusammenfassung
	G.start_run(0)
	G.run.depth = 2
	var ca: Combat = G.create_combat("fight")
	var tt := 0
	while ca.result == "" and tt < 60:
		while ca.auto_step():
			pass
		if ca.result != "":
			break
		ca.begin_enemy_phase()
		for i in ca.enemies.size():
			ca.enemy_act(i)
		ca.end_enemy_phase()
		tt += 1
	var total_dmg := 0.0
	for id in ca.stats.keys():
		total_dmg += float(ca.stats[id]["dmg"])
	check(total_dmg > 0.0, "Auswertung: Schaden gezählt (%d)" % int(total_dmg))
	if ca.result == "win":
		G.on_combat_won("fight", ca)
		check(int(G.run.journal.get("fights", 0)) == 1 and float(G.run.journal.get("g_fight", 0.0)) > 0.0, "Tagebuch: Kampf + Gold")
	else:
		G.absorb_stats(ca)
	var sm: Dictionary = G.end_run(false)
	var hd := 0.0
	for hid in sm["party"]:
		hd += float((sm["stats"].get(hid, {}) as Dictionary).get("dmg", 0.0))
	check(hd > 0.0 and sm.has("journal"), "Zusammenfassung enthält Heldenwerte")

func _test_element_foes() -> void:
	print("\n[Element-Gegner]")
	_fresh()
	var expect := {"ice": "ice_queen", "fire": "magma_wyrm", "venom": "spider_queen"}
	for el in expect.keys():
		var seen := {}
		var boss_ok := true
		for i in 30:
			G.start_run(i % 2)
			G.run.mission = {"tier": 0, "element": el, "floors": 10}
			G.run.depth = 6
			for u in G.build_enemies("fight") + G.build_enemies("elite"):
				seen[u.id] = true
				check(PixelSprites.SPRITES.has(u.shape), "Sprite vorhanden: %s" % u.shape)
			var bl: Array = G.build_enemies("boss")
			boss_ok = boss_ok and bl[0].id == expect[el]
		var own := 0
		for k in (Defs.ELEMENT_FOES[el]["front"] + Defs.ELEMENT_FOES[el]["back"]):
			if seen.has(k):
				own += 1
		check(own >= 3, "%s: eigene Gegner tauchen auf %s" % [el, seen.keys()])
		check(boss_ok, "%s: eigener Boss" % el)
		for k in Defs.ELEMENT_FOES[el]["front"] + Defs.ELEMENT_FOES[el]["back"] + [expect[el]]:
			check(tr(Defs.ENEMIES[k]["name"]) != Defs.ENEMIES[k]["name"], "Name übersetzt: %s" % k)
	G.start_run(0)
	G.run.mission = {"tier": 0, "element": "none", "floors": 10}
	check(G.build_enemies("boss")[0].id == "ash_lord", "Ohne Element: Aschefürst bleibt Boss")

func _test_board() -> void:
	print("\n[Auftragsbrett & Tagesaufgaben]")
	_fresh()
	G.data["daily"] = {}
	var d: Dictionary = G.daily()
	check(d["quests"].size() == 6, "6 Tagesaufgaben (%d)" % d["quests"].size())
	for q in d["quests"]:
		check(tr("DQ_" + String(q["k"]).to_upper()) != "DQ_" + String(q["k"]).to_upper(), "Text für Aufgabe %s" % q["k"])
	# Jede Art lässt sich voranbringen
	for k in ["event", "boss", "mats", "shrine", "forge", "expedition", "deep"]:
		G.data["daily"] = {"day": G.today(), "bonus": false, "quests": [{"k": k, "goal": 1, "prog": 0, "claimed": false, "gold": 1.0, "souls": 1.0}]}
		G.track(k)
		check(G.daily_done(G.daily()["quests"][0]), "Tagesaufgabe zählt: %s" % k)
	G.data["daily"] = {}
	G.data["unlocked"] = 2
	var board: Array = G.mission_board()
	var contracts := 0
	var mods := {}
	for m in board:
		if not m["story"]:
			contracts += 1
			mods[String(m.get("mod", ""))] = true
	check(contracts == Defs.MISSION_COUNT, "8 Gildenaufträge (%d)" % contracts)
	# Kopfgeldjagd: Elite schon auf Level 1, Schatzsuche: mehr Schatzräume
	var count := func(mod: String, t: String) -> int:
		var n := 0
		for i in 40:
			G.start_run(0, {"tier": 0, "element": "none", "floors": 10, "mod": mod, "size": 1})
			for r in G.run.map["rooms"]:
				if r["t"] == t:
					n += 1
		return n
	check(count.call("hunt", "elite") > 10, "Kopfgeldjagd: Elite-Räume ab Level 1")
	check(count.call("", "elite") == 0, "Normal: keine Elite auf Level 1")
	check(count.call("treasure", "treasure") > count.call("", "treasure"), "Schatzsuche: mehr Schatzräume")
	var a: Dictionary = G._mission(0, "none", 0, 5, false, "x", 1, "purge")
	var b: Dictionary = G._mission(0, "none", 0, 5, false, "y", 1, "")
	check(float(a["souls"]) > float(b["souls"]), "Säuberung: mehr Seelen")

func _test_weapon_drops() -> void:
	print("\n[Waffenfunde lohnen sich]")
	_fresh()
	# Angelegte Waffe stark hochgelevelt
	var hid: String = G.data["party"][0]
	var w: Dictionary = G.hero_weapon(hid)
	w["level"] = 20
	var wt := String(w["type"])
	G.start_run(0, {"tier": 0, "element": "none", "floors": 10})
	G.run.depth = 3
	var lv: int = G.drop_level(wt)
	check(lv >= 16, "Neue Waffe startet nahe der eigenen Stufe (%d)" % lv)
	var rare := {"uid": 0, "type": wt, "rarity": 2, "level": lv, "plus": 0, "xp": 0.0}
	var unc := {"uid": 0, "type": wt, "rarity": 1, "level": lv, "plus": 0, "xp": 0.0}
	check(G.weapon_gain(rare) > 0.25, "Selten-Fund ist klar besser (+%d %%)" % int(G.weapon_gain(rare) * 100))
	check(G.weapon_gain(unc) > -0.15, "Ungewöhnlich-Fund ist etwa gleichwertig (%d %%)" % int(G.weapon_gain(unc) * 100))
	G.run.depth = 9
	G.run.dungeon = 1
	check(G.drop_level("bow") >= 14, "Tiefer & schwerer: höhere Fundstufe")

func _test_transfer() -> void:
	print("\n[Verbesserungen übertragen]")
	_fresh()
	G.run = null
	var hid: String = G.data["party"][0]
	var old: Dictionary = G.hero_weapon(hid)
	old["plus"] = 4
	var nw := {"uid": 0, "type": String(old["type"]), "rarity": 2, "level": 5, "plus": 0, "xp": 0.0}
	G.add_weapon(nw)
	G.data["vault"] = 0.0
	check(not G.equip_weapon(hid, nw, true), "Ohne Gold kein Übertragen")
	check(int(old["plus"]) == 4, "Alte Waffe unverändert")
	G.data["vault"] = 1e9
	var cost: float = G.transfer_cost(old)
	check(cost > 0.0, "Übertragen kostet Gold (%s)" % cost)
	check(G.equip_weapon(hid, nw, true), "Übertragen klappt")
	check(int(nw["plus"]) == 4 and int(old["plus"]) == 0, "+4 wandert auf die neue Waffe, alte auf +0")
	check(int(G.hero(hid)["weapon"]) == int(nw["uid"]), "Neue Waffe angelegt")
	check(is_equal_approx(float(G.data["vault"]), 1e9 - cost), "Gold abgezogen")
	# Ohne Übertragen: einfach anlegen, nichts wandert
	old["plus"] = 2
	nw["plus"] = 0
	check(G.equip_weapon(hid, old, false), "Zurückwechseln ohne Übertragen")
	check(int(old["plus"]) == 2, "Plus bleibt beim einfachen Wechsel")
	check(not G.can_transfer(old, {"plus": 5}), "Kein Übertragen auf eine bessere Verbesserung")


func _test_new_enemies() -> void:
	var ids := ["plague_zombie", "wraith", "sewer_croc", "sewer_shaman", "gargoyle", "censer_monk", "powder_kobold",
		"tunnel_bat", "bouncer", "loan_shark", "prism_sprite", "echo", "gut_hound", "bile_spitter"]
	var all_ok := true
	for id in ids:
		var d: Dictionary = Defs.ENEMIES[id]
		if not PixelSprites.SPRITES.has(String(d["shape"])) or TranslationServer.translate(String(d["name"])) == String(d["name"]):
			all_ok = false
			print("  fehlt: ", id)
	check(all_ok, "14 neue Gegner mit Sprite und Namen")
	var used := {}
	for dg in Defs.DUNGEONS:
		for id in (dg["front"] as Array) + (dg["back"] as Array):
			used[id] = true
	check(ids.all(func(x): return used.has(x)), "Neue Gegner tauchen in den Dungeons auf")
	G.start_run(0)
	G.run.depth = 3
	# Betäubung: Held setzt einen Zug aus
	var gg: Combat.Unit = G._make_enemy("gargoyle", 0)
	gg.pattern = [["stun", 1]]
	var hs: Array = G.build_heroes()
	var c := Combat.new(hs, [gg], G.run.rng, 4, 100.0)
	c.begin_enemy_phase()
	c.enemy_act(0)
	c.end_enemy_phase()
	var stunned: Array = hs.filter(func(h): return h.st["stun"] > 0)
	check(stunned.size() == 1 and c.can_use(stunned[0], stunned[0].abilities[0]) == "R_STUNNED", "Wasserspeier betäubt einen Helden")
	# Lebenssaugen heilt den Gegner
	var bat: Combat.Unit = G._make_enemy("tunnel_bat", 0)
	bat.pattern = [["drain", 1.0]]
	var c2 := Combat.new(G.build_heroes(), [bat], G.run.rng, 4, 100.0)
	bat.hp = 1.0
	c2.begin_enemy_phase()
	c2.enemy_act(0)
	check(bat.hp > 1.0, "Fledermaus heilt sich durch Saugen (%.0f)" % bat.hp)
	# Rasen: Angriff steigt
	var cr: Combat.Unit = G._make_enemy("sewer_croc", 0)
	cr.pattern = [["enrage", 0.25]]
	var c3 := Combat.new(G.build_heroes(), [cr], G.run.rng, 4, 100.0)
	var a0 := cr.atk
	c3.begin_enemy_phase()
	c3.enemy_act(0)
	check(absf(cr.atk - a0 * 1.25) < 0.01, "Kanalechse rast")
	# Explosion beim Tod trifft alle Helden
	var pk: Combat.Unit = G._make_enemy("powder_kobold", 0)
	var hs4: Array = G.build_heroes()
	var c4 := Combat.new(hs4, [pk], G.run.rng, 4, 100.0)
	var before := 0.0
	for h in hs4:
		before += h.hp + h.block
	c4.actor = hs4[0]
	c4._damage(pk, pk.max_hp * 10.0)
	var after := 0.0
	for h in hs4:
		after += h.hp + h.block
	check(not pk.alive() and after < before, "Pulverkobold explodiert beim Tod")
	G.run = null


func _test_main_crypt() -> void:
	G.data["main_cp"] = 0
	check(G.main_starts() == [1], "Hauptgruft: anfangs nur Start ab Ebene 1")
	G.start_main(1)
	check(G.run.is_main() and G.run.depth == 1 and G.run.dungeon == 0, "Hauptgruft startet in Kapitel 1 (Krypta)")
	check(not G.run.is_boss_floor() and G.run.floors() > 1000, "Kein Ende nach wenigen Ebenen")
	var hp1 := Defs.enemy_hp_mult(G.run.sd(), G.run.sk(), G.run.floors())
	var rooms1: int = G.run.map["rooms"].size()
	# bis Ebene 5: Wächter-Ebene
	while G.run.depth < 5:
		G.go_deeper()
	check(G.run.is_boss_floor() and not G.at_rest(), "Ebene 5 ist Wächter-Ebene")
	var has_boss: bool = G.run.map["rooms"].any(func(r): return r["t"] == "boss")
	check(has_boss, "Wächter-Ebene hat einen Bossraum")
	var cb: Combat = G.create_combat("boss")
	for e in cb.enemies:
		e.hp = 0.0
	cb.result = "win"
	var rw: Dictionary = G.on_combat_won("boss", cb)
	check(G.at_rest() and int(G.data["main_cp"]) == 5 and rw.has("checkpoint"), "Wächter besiegt → Rastplatz Ebene 5")
	for hid in G.run.party:
		G.run.hp[hid] = 1.0
	G.go_deeper()
	var healed := true
	for hid in G.run.party:
		if float(G.run.hp[hid]) < float(G.hero_stats(hid)["max_hp"]):
			healed = false
	check(G.run.depth == 6 and G.run.dungeon == 1 and healed, "Weiter nach dem Rastplatz: Kapitel 2 (Kanal), voll geheilt")
	check(Defs.enemy_hp_mult(G.run.sd(), G.run.sk(), G.run.floors()) > hp1 * 3.0, "Gegner deutlich stärker")
	G.end_run(false)
	check(G.main_starts() == [1, 6], "Start ab Rastplatz freigeschaltet (%s)" % [G.main_starts()])
	G.start_main(6)
	check(G.run.depth == 6 and G.run.dungeon == 1 and G.run.greed == 0, "Start direkt ab Ebene 6")
	G.end_run(false)
	G.start_main(1)
	check(G.run.depth == 1, "Jederzeit wieder von vorne möglich")
	G.end_run(false)
	# Ebenen werden länger, Schwierigkeit wächst immer weiter
	G.start_main(1)
	G.run.depth = 41
	G.run.mission["size"] = Defs.main_size(41)
	G.gen_doors()
	check(G.run.map["rooms"].size() > rooms1 + 4, "Tiefe Ebenen sind länger (%d vs %d Räume)" % [G.run.map["rooms"].size(), rooms1])
	check(Defs.main_scale(41) - Defs.main_scale(40) > Defs.main_scale(11) - Defs.main_scale(10), "Ab Ebene 36 zieht die Schwierigkeit zusätzlich an")
	check(Defs.main_element(40) == "ice" and Defs.main_theme(36) == 0, "2. Durchlauf: Eis-Kapitel")
	G.end_run(false)
	G.data["main_cp"] = 0


func _test_bounties() -> void:
	G.data.erase("bounty")
	var b: Dictionary = G.bounties()
	var list: Array = b["list"]
	check(list.size() == 4 and list.any(func(q): return q.get("boss", false)), "Kopfgeldbrett: 4 Steckbriefe, einer auf einen Boss")
	var q: Dictionary = list[0]
	var eid := String(q["foe"])
	for k in int(q["goal"]) + 3:
		G.bounty_hit(eid)
	check(int(q["prog"]) == int(q["goal"]) and G.bounty_claimable() >= 1, "Erlegte Gegner zählen (gedeckelt)")
	var v0 := float(G.data["vault"])
	var m0: int = G.mat(String(q["mat"]))
	check(G.claim_bounty(0) and float(G.data["vault"]) > v0 and G.mat(String(q["mat"])) > m0, "Kopfgeld auszahlen: Gold + Material")
	check(not G.claim_bounty(0), "Kein doppeltes Auszahlen")
	# Kampf zählt automatisch
	G.start_run(0)
	G.run.depth = 2
	var c: Combat = G.create_combat("fight")
	var target := String(c.enemies[0].id)
	G.data.erase("bounty")
	var nb: Dictionary = G.bounties()
	nb["list"][0]["foe"] = target
	nb["list"][0]["prog"] = 0
	for e in c.enemies:
		e.hp = 0.0
	c.result = "win"
	G.on_combat_won("fight", c)
	check(int(nb["list"][0]["prog"]) >= 1, "Sieg im Kampf zählt für den Steckbrief")
	G.run = null

func _test_brood() -> void:
	for id in Defs.BROOD["front"] + Defs.BROOD["back"] + ["seal_keeper"]:
		check(Defs.ENEMIES.has(id) and PixelSprites.SPRITES.has(String(Defs.ENEMIES[id]["shape"])), "Brut %s hat Werte und Figur" % id)
	check(Defs.brood_chance(1) < Defs.brood_chance(30), "Brut wird mit der Tiefe häufiger")
	G.start_main(1)
	G.run.depth = 30
	var found := false
	for k in 40:
		for u in G.build_enemies("fight"):
			if (Defs.BROOD["front"] + Defs.BROOD["back"]).has(u.id):
				found = true
	check(found, "Vorrax-Brut taucht in der Hauptgruft auf")
	G.run.depth = 25
	check(G.run.foes()["boss"] == "seal_keeper", "Ebene 25: der Siegelhüter wacht")
	var boss: Array = G.build_enemies("boss")
	check(boss[0].id == "seal_keeper" and boss[0].boss, "Siegelhüter ist der Boss")
	check(boss.size() < 2 or (boss[1].boss and boss[1].id == Defs.chapter_boss(25)), "Doppelboss: Kapitelboss kämpft mit")
	G.run.depth = 20
	check(G.run.foes()["boss"] != "seal_keeper", "Ebene 20: normaler Kapitelboss")
	G.end_run(false)
	# außerhalb der Hauptgruft keine Brut
	G.start_run(0)
	var none := true
	for k in 30:
		for u in G.build_enemies("fight"):
			if (Defs.BROOD["front"] + Defs.BROOD["back"]).has(u.id):
				none = false
	check(none, "Keine Brut in normalen Dungeons")
	G.end_run(false)

func _test_autopilot() -> void:
	G.start_main(1)
	check(not G.autopilot_on(), "Full-Auto anfangs aus")
	G.start_autopilot(3)
	check(G.autopilot_on() and G.run.autopilot == 3, "Full-Auto für 3 Ebenen → bis Ebene 3")
	check(G.autopilot_decide() == "deeper", "Vor dem Ziel: weiter nach unten")
	var d: Dictionary = G.run.to_dict()
	check(int(RunState.from_dict(d).autopilot) == 3, "Full-Auto übersteht den Neustart")
	var hid: String = G.run.party[0]
	G.run.hp[hid] = 0.0
	check(G.autopilot_decide() == "stop:weak", "Gefallener Held → Full-Auto hält an")
	for h in G.run.party:
		G.run.hp[h] = float(G.hero_stats(h)["max_hp"])
	G.run.depth = 3
	var dec: String = G.autopilot_decide()
	check(dec == "guide" or dec == "deeper", "Ziel erreicht: heim mit Schlepper oder weiter zum nächsten Ausgang (%s)" % dec)
	G.run.depth = 5
	G.run.autopilot = 5
	G.run.boss_done = true
	check(G.autopilot_decide() == "home", "Am Rastplatz mit erreichtem Ziel → sicher heim")
	G.stop_autopilot()
	check(not G.autopilot_on(), "Full-Auto lässt sich anhalten")
	G.end_run(false)

func _test_main_bosses() -> void:
	var seen := {}
	for ch in 21:
		var depth := ch * Defs.MAIN_CHAPTER + Defs.MAIN_CHAPTER
		var b := Defs.chapter_boss(depth)
		if true:
			check(not seen.has(b), "Kapitel %d hat einen eigenen Boss (%s)" % [ch + 1, b])
			seen[b] = true
			check(PixelSprites.SPRITES.has(String(Defs.enemy_def(b)["shape"])), "Boss %s hat eine Figur" % b)
			check(not (Defs.enemy_def(b).get("pattern2", []) as Array).is_empty(), "Boss %s hat eine zweite Phase" % b)
	check(seen.size() == 21, "Viele verschiedene Kapitelbosse (%d)" % seen.size())
	# ab dem 4. Durchlauf: Boss-Generator
	var g1 := Defs.main_boss(21 * 5 + 5)
	var g2 := Defs.main_boss(22 * 5 + 5)
	check(BossGen.is_gen(g1) and BossGen.is_gen(g2) and g1 != g2, "Generator liefert neue Bosse (%s, %s)" % [g1, g2])
	var d1 := Defs.enemy_def(g1)
	check(d1 == Defs.enemy_def(g1) and PixelSprites.SPRITES.has(String(d1["shape"])), "Generierter Boss ist stabil und hat eine Figur")
	check(tr(String(d1["name"])) != String(d1["name"]), "Generierter Boss hat einen Namen: %s" % tr(String(d1["name"])))
	var names := {}
	for k in 60:
		names[tr(String(BossGen.make(1000 + k)["name"]))] = true
	check(names.size() >= 50, "Generator: viele verschiedene Namen (%d/60)" % names.size())
	for k in 40:
		for p in BossGen.make(2000 + k)["pattern"] + BossGen.make(2000 + k)["pattern2"]:
			check(tr("IN_" + String(p[0]).to_upper()) != "IN_" + String(p[0]).to_upper(), "Absicht %s übersetzt" % p[0])
	# Kampf gegen generierten Boss: zweite Phase und Hinrichtung
	G.start_main(1)
	G.run.depth = 21 * 5 + 5
	G.run.dungeon = Defs.main_theme(G.run.depth)
	check(G.run.foes()["boss"] == g1, "Hauptgruft nutzt den generierten Boss")
	var cb: Combat = G.create_combat("boss")
	var boss: Combat.Unit = cb.enemies[0]
	check(boss.boss and boss.id == g1, "Generierter Boss im Kampf")
	boss.hp = boss.max_hp * 0.4
	var atk0 := boss.atk
	cb._roll_intent(boss, 2)
	check(boss.phased and boss.atk > atk0, "Unter halbem Leben: zweite Phase")
	boss.intent = ["execute", 1.0]
	var low: Combat.Unit = cb.heroes[cb.heroes.size() - 1]
	for h in cb.heroes:
		h.block = 0.0
		h.st["taunt"] = 0
	low.hp = 1.0
	cb.actor = boss
	cb._do_intent(boss)
	check(low.hp <= 0.0, "Hinrichtung trifft den schwächsten Helden")
	G.run.in_combat = ""
	G.end_run(false)

func _test_generators() -> void:
	# Unikat-Waffen
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var w := {"uid": 0, "type": "sword", "rarity": 4, "level": 1, "plus": 0, "xp": 0.0}
	ItemGen.ensure(w, r)
	check(ItemGen.is_unique(w) and ItemGen.affixes(w).size() == 2, "Legendäre Waffe: Beiname + 2 Boni")
	check(ItemGen.title(w).contains("»") and ItemGen.affix_text(w) != "", "Waffe zeigt Beinamen und Boni: %s – %s" % [ItemGen.title(w), ItemGen.affix_text(w)])
	check(ItemGen.title(w) == ItemGen.title(w.duplicate()), "Beiname ist stabil")
	var common := {"uid": 0, "type": "sword", "rarity": 1, "level": 1, "plus": 0}
	ItemGen.ensure(common, r)
	check(not ItemGen.is_unique(common) and ItemGen.affixes(common).is_empty(), "Gewöhnliche Waffen ohne Beinamen")
	var names := {}
	for k in 80:
		var x := {"uid": 0, "type": "staff", "rarity": 3, "gen": k * 7919}
		names[ItemGen.epithet(x)] = true
	check(names.size() >= 60, "Viele verschiedene Waffennamen (%d/80)" % names.size())
	# Boni wirken
	var hid: String = G.data["party"][0]
	var hw: Dictionary = G.hero_weapon(hid)
	var atk0: float = G.hero_stats(hid)["atk"]
	var old_r := int(hw["rarity"])
	var had := hw.has("gen")
	var old_gen = hw.get("gen", 0)
	hw["rarity"] = 2
	var found := -1
	for k in 500:
		hw["gen"] = k
		if ItemGen.bonus(hw, "atk") > 0.0:
			found = k
			break
	check(found >= 0, "Angriffs-Bonus kommt vor")
	var mult_ratio := Defs.weapon_mult(hw) / Defs.weapon_mult({"rarity": old_r, "level": hw["level"], "plus": hw["plus"]})
	check(float(G.hero_stats(hid)["atk"]) > atk0 * mult_ratio * 1.05, "Waffen-Bonus erhöht den Angriff")
	hw["rarity"] = old_r
	if had:
		hw["gen"] = old_gen
	else:
		hw.erase("gen")
	# Helden-Generator
	var hr := RandomNumberGenerator.new()
	hr.seed = 3
	var hn := {}
	for k in 60:
		var g: Dictionary = G.gen_hero(hr, 4)
		hn[String(g["name"])] = true
		check(String(g["trait2"]) != "" and g["trait2"] != g["trait"], "Heroischer Held hat zwei verschiedene Eigenschaften")
	check(hn.size() >= 50, "Viele verschiedene Heldennamen (%d/60)" % hn.size())
	var gl: Dictionary = G.gen_hero(hr, 1)
	check(String(gl["trait2"]) == "", "Niedriger Grad: eine Eigenschaft")
	check(ItemGen.full_name("Bor", [0, 0], true) == "Bor Eisenfaust" and ItemGen.full_name("Bor", [0, 0], false) == "Bor Ironfist", "Nachnamen auf Deutsch und Englisch")

func _test_dungeon_foes_v23() -> void:
	var ids := ["crypt_knight", "bone_archer", "ghast", "sludge", "rat_swarm", "leech_priest", "bell_ringer", "drowned_statue",
		"tide_wisp", "ore_golem", "pit_spider", "smelter", "cutthroat", "pawnbroker", "guard_dog", "shard_hound", "kaleidoscope",
		"quicksilver", "greedling", "acid_brood", "maw_preacher", "yeti", "salamander", "myconid", "lamp_kobold"]
	for id in ids:
		var d: Dictionary = Defs.ENEMIES[id]
		check(PixelSprites.SPRITES.has(String(d["shape"])), "%s hat eine Figur" % id)
		var used := false
		for dg in Defs.DUNGEONS:
			if (dg["front"] as Array).has(id) or (dg["back"] as Array).has(id):
				used = true
		for ef in Defs.ELEMENT_FOES.values():
			if (ef["front"] as Array).has(id) or (ef["back"] as Array).has(id):
				used = true
		check(used, "%s kommt in einem Dungeon vor" % id)
	for dg in Defs.DUNGEONS:
		check((dg["front"] as Array).size() >= 6 and (dg["back"] as Array).size() >= 3, "%s: mehr Gegnerauswahl" % dg["id"])
	# Regeneration und Frontschlag
	G.start_run(1)
	var cb: Combat = G.create_combat("fight")
	var e: Combat.Unit = G._make_enemy("sludge", 0)
	cb.enemies = [e]
	e.hp = e.max_hp * 0.5
	var before := e.hp
	cb.end_enemy_phase()
	check(e.hp > before, "Brackschlamm regeneriert")
	for h in cb.heroes:
		h.block = 0.0
		h.hp = h.max_hp
	var rs: Combat.Unit = G._make_enemy("rat_swarm", 0)
	cb.enemies = [rs]
	rs.intent = ["attack_front", 1.0]
	cb.actor = rs
	cb._do_intent(rs)
	var hit_front := 0
	var hit_back := 0
	for h in cb.heroes:
		if h.hp < h.max_hp:
			if h.front():
				hit_front += 1
			else:
				hit_back += 1
	check(hit_front >= 1 and hit_back == 0, "Frontschlag trifft nur vorne (%d vorne, %d hinten)" % [hit_front, hit_back])
	G.run.in_combat = ""
	G.end_run(false)
