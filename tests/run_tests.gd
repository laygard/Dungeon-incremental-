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
	_test_combat_sim()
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

func _sim_run(dungeon: int, take_doors := "fight") -> Dictionary:
	G.start_run(dungeon)
	var turns_total := 0
	var fights := 0
	while true:
		var door: String = G.run.doors[0]
		if G.run.doors.has(take_doors):
			door = take_doors
		if door in ["fight", "elite", "boss"]:
			var c: Combat = G.create_combat(door)
			turns_total += _sim_fight(c)
			fights += 1
			if c.result != "win":
				var depth: int = G.run.depth
				G.end_run(true)
				return {"depth": depth, "died": true, "turns": float(turns_total) / fights}
			G.on_combat_won(door, c)
		elif door == "treasure":
			G.open_treasure()
		elif door == "shrine":
			G.use_shrine()
		else:
			G.run.resolved = true
		if G.run.boss_done or G.run.depth >= 40:
			var d2: int = G.run.depth
			G.end_run(false)
			return {"depth": d2, "died": false, "turns": float(turns_total) / maxi(1, fights)}
		G.go_deeper()
	return {}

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


func _test_ui() -> void:
	print("\n[UI-Durchlauf]")
	G.data = G.default_data()
	G.data["intro_seen"] = true
	G.data["vault"] = 5000.0
	G.data["souls"] = 100.0
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for scr in ["hub", "dungeons", "heroes", "talents"]:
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
