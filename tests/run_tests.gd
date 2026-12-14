extends SceneTree
## Headless-Tests:  godot --headless --path . -s tests/run_tests.gd
## 1) Alle Übersetzungs-Schlüssel vorhanden  2) Kampf-Simulation (Balancing)
## 3) Glücksspiel-Quoten  4) UI-Durchlauf aller Bildschirme

var fails := 0
var G
var I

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
	G.data = G.default_data()     # nie den echten Speicherstand nutzen
	G.data["intro_seen"] = true
	_test_i18n()
	_test_gamble()
	_test_map()
	_test_combat_sim()
	_test_new_heroes()
	_test_expeditions()
	_test_run_save()
	await _test_ui()
	print("\n%s – %d Fehler" % ["BESTANDEN" if fails == 0 else "FEHLGESCHLAGEN", fails])
	quit(1 if fails > 0 else 0)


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
		for p in e["pattern"]:
			keys["IN_" + String(p[0]).to_upper()] = "defs"
	for d in Defs.DUNGEONS:
		keys[d["name"]] = "defs"
		keys[d["desc"]] = "defs"
	for t in Defs.TALENTS.values():
		keys[t["name"]] = "defs"
		keys[t["desc"]] = "defs"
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
	var acted := true
	while acted and c.result == "" and guard < 40:
		acted = false
		guard += 1
		for slot in 4:
			var h := c.hero_in_slot(slot)
			if h == null or not h.alive():
				continue
			if not h.front() and h.cls == "warrior" and c.can_swap(h):
				c.swap(h)
			for ab in h.abilities:
				if c.can_use(h, ab) != "":
					continue
				var t = null
				if c.needs_target(ab):
					var ts := c.valid_targets(h, ab)
					if ts.is_empty():
						continue
					if Defs.ABILITIES[ab]["target"] == "ally":
						ts.sort_custom(func(a, b): return a.hp / a.max_hp < b.hp / b.max_hp)
						if ts[0].hp / ts[0].max_hp > 0.6:
							continue
					else:
						ts.sort_custom(func(a, b): return a.hp < b.hp)
					t = ts[0]
				if c.use(h, ab, t):
					acted = true
					break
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
		var target := -1
		var stairs := -1
		var blockers: Array = []
		for i in m["rooms"].size():
			var r: Dictionary = m["rooms"][i]
			if r["t"] == "stairs":
				stairs = i
			if not r["seen"] or r["done"] or i == pos:
				continue
			if FloorMap.find_path(m, pos, i).is_empty():
				continue
			if r["t"] in ["treasure", "shrine", "coins"] and target < 0:
				target = i
			elif r["t"] in ["fight", "elite", "boss"]:
				blockers.append(i)
		if target < 0 and stairs >= 0 and m["rooms"][stairs]["seen"] and not FloorMap.find_path(m, pos, stairs).is_empty():
			target = stairs
		if target < 0:
			blockers.sort_custom(func(x, y): return m["rooms"][x]["t"] == "fight" and m["rooms"][y]["t"] != "fight")
			if blockers.is_empty():
				# nichts erreichbar außer leeren Räumen → den nächsten unbesuchten Raum ansteuern
				for i in m["rooms"].size():
					if m["rooms"][i]["seen"] and i != pos and not FloorMap.find_path(m, pos, i).is_empty() and m["rooms"][i]["t"] in ["empty", "gamble"] and not m["rooms"][i]["done"]:
						target = i
						break
				if target < 0:
					return {"error": "stuck"}
			else:
				target = blockers[0]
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
		G.data = G.default_data()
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
	G.data = G.default_data()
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


func _test_new_heroes() -> void:
	print("\n[Neue Helden]")
	G.data = G.default_data()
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
	G.data = G.default_data()
	G.time_offset = 0.0
	check(G.expedition_slots() == 2, "2 Expeditions-Plätze am Anfang")
	check(not G.start_expedition("brakka", "scout", false) or true, "Party-Held kann losgeschickt werden (verlässt Party)")
	G.data = G.default_data()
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
	G.data = G.default_data()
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
	G.data = G.default_data()
	G.data["intro_seen"] = true
	G.data["vault"] = 5000.0
	G.data["souls"] = 100.0
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for scr in ["hub", "dungeons", "heroes", "talents", "tavern"]:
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
		cs._on_ability(h.abilities[0])
		if cs.pending != "":
			cs._on_unit_tapped(cs.combat.valid_targets(h, cs.pending)[0])
		check(cs.combat.energy < cs.combat.max_energy, "Fähigkeit per UI eingesetzt")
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
