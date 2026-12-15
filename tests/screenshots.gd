extends SceneTree
## Erzeugt Screenshots aller Bildschirme:
##   xvfb-run godot --path . --rendering-driver opengl3 -s tests/screenshots.gd -- <ausgabeordner> [de|en]

var out := "user://shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var lang := args[1] if args.size() > 1 else "de"
	DirAccess.make_dir_recursive_absolute(out)
	await _frames(2)   # Autoloads fertig laden lassen
	var G = root.get_node("Game")
	G.persist = false
	G.data = G.default_data()
	G.data["intro_seen"] = true
	G.data["vault"] = 4321.0
	G.data["souls"] = 37.0
	G.data["debt_paid"] = 12000.0
	G.data["favor"] = 1
	G.data["unlocked"] = 2
	G.data["hired"] = ["finn", "mirabell", "lou", "sera"]
	G.data["party"] = Defs.CLASSIC_PARTY.duplicate()
	G.data["buildings"] = {"tavern": 5, "forge": 5, "temple": 1, "store": 3, "merchant": 1, "guild": 2, "treasury": 0}
	G.data["consumables"] = {"potion": 2, "bomb": 1, "lantern": 1}
	G.data["mats"] = {"bone": 46, "scrap": 12, "silver": 3, "ember": 5, "frost": 1, "gem": 2}
	G.data["auto_explore"] = false
	G.data["tut_off"] = true
	for i in 3:
		G.add_weapon({"uid": 0, "type": "sword", "rarity": 0, "level": 2, "plus": 0, "xp": 0.0})
	G.sync_recruits()
	root.get_node("I18n").apply_locale(lang)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	await _shot(main, "01_hub", "hub")
	await _shot(main, "01b_town_forge", "hub", {"open": "treasury"})
	# Handy mit Kamera-Loch oben und Gestenleiste unten, laufender Run
	UIKit.fake_insets = Vector4(0, 64, 0, 28)
	G.start_run(1)
	G.run.depth = 14
	await _shot(main, "01e_hub_cutout", "hub")
	await _shot(main, "01f_forge_cutout", "forge")
	G.run = null
	UIKit.fake_insets = Vector4(-1, -1, -1, -1)
	await _shot(main, "22_settings", "settings")
	load("res://scripts/ui/chrome.gd").show_mats(main)
	await _frames(24)
	_save("24_mats")
	for c in main.dialog_layer.get_children():
		c.queue_free()
	# Evolutionsstufen: Helden (Rekrut → Legende) und Waffen (Seltenheit, +5)
	var gal := ColorRect.new()
	gal.color = Color("1a1c2c")
	gal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.dialog_layer.add_child(gal)
	var gv := VBoxContainer.new()
	gv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gal.add_child(gv)
	var HA = load("res://scripts/ui/hero_art.gd")
	var CH = load("res://scripts/ui/chrome.gd")
	for hcls in [["warrior", Color(0.75, 0.2, 0.2)], ["mage", Color(0.4, 0.5, 0.95)], ["rogue", Color(0.55, 0.8, 0.35)]]:
		var hr := HBoxContainer.new()
		hr.alignment = BoxContainer.ALIGNMENT_CENTER
		gv.add_child(hr)
		for e in 5:
			var cell := VBoxContainer.new()
			hr.add_child(cell)
			var f = HA.make(hcls[0], hcls[1], 128)
			f.evo = e
			f.evo_col = HA.EVO_COLS[e]
			cell.add_child(f)
			var lb := Label.new()
			lb.text = TranslationServer.translate("EVO_%d" % e)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(lb)
	for wt in ["sword", "staff", "daggers"]:
		var wr := HBoxContainer.new()
		wr.alignment = BoxContainer.ALIGNMENT_CENTER
		wr.add_theme_constant_override("separation", 30)
		gv.add_child(wr)
		for r in 5:
			wr.add_child(CH.weapon_icon({"type": wt, "rarity": mini(r, 4), "plus": 5 if r == 4 else 0}, 96))
	await _frames(30)
	_save("25_evolution")
	gal.queue_free()
	await _frames(2)
	# Pakt mit Vorrax: Schuld 1 getilgt, schon Segen gekauft
	var bk := {"tier": G.data["debt_tier"], "paid": G.data["pact_paid"], "seals": G.data["seals"], "pact": G.data["pact"].duplicate()}
	G.data["debt_tier"] = 2
	G.data["pact_paid"] = Defs.DEBT_BASE * 4.0
	G.data["seals"] = 7
	G.data["pact"] = {"gold": 3, "power": 1, "guide": 1}
	await _shot(main, "01c_town_pact", "hub")
	await _shot(main, "23_pact", "pact")
	await _shot(main, "23b_pact_done", "pact", {"done": 6})
	G.data["debt_tier"] = bk["tier"]
	G.data["pact_paid"] = bk["paid"]
	G.data["seals"] = bk["seals"]
	G.data["pact"] = bk["pact"]
	if not G.data["bosses"].has(0):
		G.data["bosses"].append(0)
	# Eine Stunde wählen, in der eine Kopfgeldjagd am Brett hängt (für den Screenshot)
	var t_old: float = G.time_offset
	for hh in 48:
		if G.mission_board().any(func(mm): return String(mm.get("mod", "")) == "hunt"):
			break
		G.time_offset += 3600.0
	await _shot(main, "02_dungeons", "dungeons", {"tab": "contracts"})
	var msel := 4
	var mb: Array = G.mission_board()
	for mi in mb.size():
		if String(mb[mi].get("mod", "")) != "":
			msel = mi + 3
			break
	await _shot(main, "02b_contract", "dungeons", {"sel": msel})
	G.data["main_cp"] = 15
	G.data["best"]["main"] = 17
	await _shot(main, "02m_main", "dungeons", {"sel": 1})
	var bl: Array = G.bounties()["list"]
	bl[0]["prog"] = bl[0]["goal"]
	bl[1]["prog"] = int(bl[1]["goal"]) / 2
	await _shot(main, "02k_bounty", "dungeons", {"sel": 2})
	# Rastplatz nach dem Wächter von Ebene 10
	G.start_main(11)
	G.run.depth = 15
	G.run.dungeon = Defs.main_theme(15)
	G.run.boss_done = true
	G.run.bag = 4200.0
	G.run.last_reward = {"gold": 310.0, "checkpoint": 15}
	await _shot(main, "02r_rest", "decision")
	# Full-Auto: Auswahl und Ansage an der Treppe
	G.run.boss_done = false
	G.run.depth = 12
	G.run.dungeon = Defs.main_theme(12)
	G.gen_doors()
	main.go("floor")
	await _frames(6)
	main.current._autopilot_picker()
	await _frames(20)
	_save("02a_autopilot")
	G.start_autopilot(5)
	G.run.last_reward = {}
	await _shot(main, "02c_autopilot_stairs", "decision")
	G.stop_autopilot()
	# Siegelhüter auf Ebene 25 mit Vorrax-Brut
	G.run.depth = 25
	G.run.dungeon = Defs.main_theme(25)
	await _shot(main, "02s_seal_keeper", "combat", {"kind": "boss"})
	G.run.depth = 30
	G.run.dungeon = Defs.main_theme(30)
	await _shot(main, "02t_brood", "combat", {"kind": "elite"})
	G.run.in_combat = ""
	G.run.depth = 10
	G.run.dungeon = Defs.main_theme(10)
	await _shot(main, "02u_boss_chapter", "combat", {"kind": "boss"})
	G.run.in_combat = ""
	G.run.depth = 115
	G.run.dungeon = Defs.main_theme(115)
	await _shot(main, "02v_boss_generated", "combat", {"kind": "boss"})
	G.run.in_combat = ""
	main.go("hub")
	await _frames(2)
	G.run = null
	G.data["main_cp"] = 0
	# Goldkammer: eine Stunde suchen, in der sie am Brett hängt
	G.data["unlocked"] = 5
	for hh in 2000:
		if G.mission_board().any(func(mm): return mm.get("rare", false)):
			break
		G.time_offset += 3600.0
	var gb: Array = G.mission_board()
	var gsel := 0
	for mi in gb.size():
		if gb[mi].get("rare", false):
			gsel = mi + 3
	await _shot(main, "02g_gold_vault", "dungeons", {"sel": gsel})
	G.data["unlocked"] = 2
	G.time_offset = t_old
	var dq: Dictionary = G.daily()
	G.track(dq["quests"][0]["k"], 9999)
	dq["quests"][1]["prog"] = int(dq["quests"][1]["goal"]) / 2
	await _shot(main, "02c_daily", "dungeons", {"sel": 0})
	await _shot(main, "03_heroes", "heroes")
	for k in 6:
		G.add_weapon({"type": "daggers", "rarity": 0, "level": 3 + k, "plus": 0, "xp": 0.0})
	for k in 3:
		G.add_weapon({"type": "staff", "rarity": 1, "level": 5, "plus": 1, "xp": 0.0})
	var hw: Dictionary = G.hero_weapon("brakka")
	if not hw.is_empty():
		hw["rarity"] = 3
		hw["level"] = 23
		hw["plus"] = 1
		hw["xp"] = 383.0
	await _shot(main, "12_forge", "forge")
	await _shot(main, "12b_forge_info", "forge", {"info": "Verbessert auf +2!"})
	G.add_weapon({"type": "daggers", "rarity": 2, "level": 12, "plus": 0, "xp": 0.0})
	await _shot(main, "12c_forge_store", "forge", {"tab": "store"})
	var bw: Dictionary = G.hero_weapon("finn")
	if not bw.is_empty():
		bw["plus"] = 3
	var rw: Array = G.data["weapons"].filter(func(x): return String(x["type"]) == String(bw.get("type", "daggers")) and int(x["rarity"]) == 2)
	if not rw.is_empty():
		main.current._equip_dialog(rw[0])
		await _frames(24)
		_save("12d_forge_transfer")
		for ch in main.dialog_layer.get_children():
			ch.queue_free()
		await _frames(2)
	await _shot(main, "13_store", "store")
	await _shot(main, "14_merchant", "merchant")
	# Heldenaufträge: ein paar angeworbene Helden, dann eine heroische Enthüllung
	var keep_v: float = G.data["vault"]
	var keep_party: Array = G.data["party"].duplicate()
	var cr := RandomNumberGenerator.new()
	cr.seed = 5
	G.data["vault"] = 1.0e9
	for i in 7:
		G.commission("small", cr)
	G.data["recruits"][2]["tier"] = 3
	G.data["recruits"][4]["tier"] = 2
	G.sync_recruits()
	G.data["vault"] = keep_v
	G.data["party"] = keep_party
	await _shot(main, "15_guild", "guild")
	G.data["vault"] = 1.0e9
	var nh: String = G.commission("grand", cr)
	for rr in G.data["recruits"]:
		if rr["id"] == nh:
			rr["tier"] = 4
			rr["class"] = "paladin"
	G.sync_recruits()
	G.data["vault"] = keep_v
	G.data["party"] = keep_party
	main.go("guild", {"reveal": nh, "kind": "grand"})
	await _frames(200)
	_save("15b_guild_reveal")
	for c in main.dialog_layer.get_children():
		c.queue_free()
	await _shot(main, "16_tavern", "tavern")
	G.data["talents"]["atk"] = 3
	G.data["talents"]["gold"] = 1
	await _shot(main, "18_talents", "talents")
	# Tiefer im endlosen Baum
	for id in ["hp", "gold", "xp", "energy", "loot", "mana", "spell", "dice", "pouch", "vaultx"]:
		G.data["talents"][id] = 2 if id != "energy" else 1
	for r in range(5, 10):
		for id in Defs.tree_row(r):
			if G.talent_rows() > r:
				G.data["talents"][id] = 1 + r % 3
	await _shot(main, "19_talents_deep", "talents", {"sel": Defs.tree_row(9)[0], "scroll": 420})
	G.data["talents"]["p_warrior_power"] = 4
	G.data["talents"]["p_warrior_passive"] = 2
	G.data["talents"]["p_warrior_sig"] = 1
	await _shot(main, "18b_paths", "talents", {"mode": "paths", "cls": "warrior", "sel": "p_warrior_sig"})
	G.data["talents"].erase("p_warrior_power")
	G.data["talents"].erase("p_warrior_passive")
	G.data["talents"].erase("p_warrior_sig")
	G.start_run(0)
	G.run.depth = 4
	G.run.greed = 3
	G.run.bag = 812.0
	G.gen_doors()
	G.run.map["npc"] = "guide"
	for rm in G.run.map["rooms"]:
		rm["seen"] = true
	G.run.doors = ["fight", "elite", "gamble"]
	await _shot(main, "04_floor", "floor")
	_move_to_room(G, ["fight", "elite"], "")
	main.go("floor")
	await _frames(4)
	main.current._auto_battle("fight")
	await _frames(70)
	_save("17_auto_battle")
	G.run.in_combat = ""
	var evr: Dictionary = G.current_room()
	var old_t := String(evr["t"])
	evr["t"] = "event"
	evr["ev"] = "idol"
	evr["done"] = false
	await _shot(main, "04e_event", "floor")
	evr["t"] = old_t
	evr.erase("ev")
	evr["done"] = true
	for el in ["ice", "fire", "venom"]:
		G.run.mission["element"] = el
		await _shot(main, "04t_floor_" + el, "floor")
		main.go("combat", {"kind": "fight"})
		await _frames(10)
		_save("05t_combat_" + el)
		G.run.in_combat = ""
		main.go("combat", {"kind": "boss"})
		await _frames(10)
		_save("05u_boss_" + el)
		G.run.in_combat = ""
	G.run.mission["element"] = "gold"
	await _shot(main, "04t_floor_gold", "floor")
	main.go("combat", {"kind": "fight"})
	await _frames(10)
	_save("05t_combat_gold")
	G.run.in_combat = ""
	main.go("combat", {"kind": "boss"})
	await _frames(10)
	_save("05u_boss_gold")
	G.run.in_combat = ""
	G.run.mission["element"] = "none"
	G.run.dungeon = 1
	await _shot(main, "04t_floor_sewer", "floor")
	for di in [2, 3, 4, 5, 6]:
		G.run.dungeon = di
		var did := String(Defs.DUNGEONS[di]["id"])
		await _shot(main, "04t_floor_" + did, "floor")
		main.go("combat", {"kind": "fight"})
		await _frames(10)
		_save("05t_combat_" + did)
		G.run.in_combat = ""
		main.go("combat", {"kind": "boss"})
		await _frames(10)
		_save("05u_boss_" + did)
		G.run.in_combat = ""
	G.run.dungeon = 0
	main.go("hub")
	await _frames(2)
	main.go("combat", {"kind": "fight"})
	await _frames(6)
	var cs = main.current
	var h = cs.selected
	cs._on_unit_tapped(cs.combat.enemies[0])
	await _frames(4)
	_save("05_combat_target")
	cs._on_ability(h.abilities[0])
	await _frames(8)
	_save("06_combat_hit")
	G.run.depth = 10
	main.go("combat", {"kind": "boss"})
	await _frames(40)
	_save("07_boss")
	G.run.in_combat = ""
	G.run.depth = G.run.floors()
	G.gen_doors()
	for rm in G.run.map["rooms"]:
		rm["seen"] = true
	_move_to_room(G, ["boss"], "")
	main.go("floor")
	await _frames(4)
	main.current._auto_battle("boss")
	await _frames(80)
	_save("17b_boss_map")
	G.run.in_combat = ""
	main.go("hub")
	await _frames(2)
	G.run.depth = 4
	G.run.last_reward = {"gold": 96.0, "levels": ["finn"], "weapon": {"type": "daggers", "rarity": 2, "level": 3, "plus": 0}}
	G.run.items = [G.run.last_reward["weapon"]]
	G.run.map["npc"] = "guide"
	await _shot(main, "08_decision", "decision")
	G.run.last_reward = {}
	G.run.map["npc"] = "merchant"
	await _shot(main, "08b_decision_merchant", "decision")
	G.run.map["npc"] = ""
	await _shot(main, "08c_decision_empty", "decision")
	await _shot(main, "09_gamble", "gamble", {"exit": true, "stake": 100})
	main.current._play_dice()
	await _frames(30)
	_save("09b_dice_shake")
	await _frames(150)
	_save("09c_dice_done")
	G.run.bag = 812.0
	await _shot(main, "09d_goblin_den", "gamble", {"room": true})
	await _shot(main, "09e_tavern_dice", "gamble", {"town": true})
	main.current._play_chests()
	await _frames(4)
	var btns: Array = []
	for b in main.current.area.get_child(1).get_children():
		btns.append(b)
	main.current._open_chest(0, [0.0, 3.0, 1.5], 812.0, btns)
	await _frames(6)
	_save("10_chests")
	main.go("run_end", {"died": true, "depth": 7, "lost": 1234.0, "souls": 4.0, "items": 2})
	await _frames(4)
	_save("11_run_end")
	var ps: Array = G.data["party"]
	var fst := {"_fx": {"dmg": 1450.0, "heal": 300.0}}
	var dm := [5400.0, 3100.0, 1900.0, 800.0]
	for pi in ps.size():
		fst[ps[pi]] = {"dmg": dm[pi % 4], "kills": float(9 - pi * 2), "heal": 1200.0 if pi == 3 else 0.0, "taken": 900.0 + pi * 300.0, "block": 600.0 - pi * 100.0}
	main.go("run_end", {"died": false, "depth": 9, "gold": 48210.0, "souls": 12.0, "items": 3, "rooms": 31, "kills": 54,
		"mats": {"bone": 14, "scrap": 6, "ember": 3, "gem": 1}, "stats": fst, "party": ps,
		"journal": {"g_fight": 21000.0, "g_chest": 19500.0, "g_event": 7710.0, "fights": 17, "elites": 4, "bosses": 1, "chests": 6, "events": 3},
		"weapons": [{"type": "sword", "rarity": 3, "plus": 0}, {"type": "bow", "rarity": 1, "plus": 0}, {"type": "staff", "rarity": 0, "plus": 0}]})
	await _frames(6)
	_save("11b_run_report")
	main.current.scroller.scroll_vertical = 2000
	await _frames(4)
	_save("11c_run_report2")
	# Neue Klassen im Kampf + in der Heldenübersicht
	var pb: Array = G.data["party"].duplicate()
	var bb: Array = G.data["bosses"].duplicate()
	for bi in [2, 3, 4, 5]:
		if not G.data["bosses"].has(bi):
			G.data["bosses"].append(bi)
	G.data["party"] = ["elowen", "kaspar", "yara", "liora"]
	G.data["talents"]["p_dancer_sig"] = 1
	G.data["talents"]["p_dancer_power"] = 1
	G.start_run(0)
	G.run.depth = 3
	main.go("combat", {"kind": "fight"})
	await _frames(10)
	var cs2 = main.current
	for hu in cs2.combat.heroes:
		if hu.cls == "dancer":
			cs2.selected = hu
	cs2.refresh()
	await _frames(4)
	_save("05n_new_classes")
	G.run.in_combat = ""
	await _shot(main, "03b_heroes_new", "heroes")
	G.data["talents"].erase("p_dancer_sig")
	G.data["talents"].erase("p_dancer_power")
	G.data["party"] = pb
	G.data["bosses"] = bb
	# Tutorial
	G.run = null
	G.data["tut"] = {}
	G.data["tut_off"] = false
	main.go("hub")
	await _frames(8)
	_save("20_tutorial")
	for c in main.current.get_children():
		if c.has_method("_skip_all"):
			c._next()
	await _frames(8)
	_save("21_tutorial_spot")
	G.data["tut_off"] = true
	G.data["intro_seen"] = false
	main.queue_free()
	await _frames(2)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(6)
	_save("00_intro")
	quit()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(main, name: String, scr: String, p := {}) -> void:
	main.go(scr, p)
	await _frames(24)
	_save(name)

func _save(name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out + "/" + name + ".png")
	print("saved ", name)


## Für Kampf-Screenshots: Party in einen Kampfraum stellen (optional als Bossraum).
func _move_to_room(G, types: Array, as_type: String) -> void:
	var rooms: Array = G.run.map["rooms"]
	for k in range(rooms.size() - 1, 0, -1):
		if types.has(String(rooms[k]["t"])):
			if as_type != "":
				rooms[k]["t"] = as_type
			rooms[k]["seen"] = true
			G.run.map["pos"] = k
			return
