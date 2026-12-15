class_name RewardBox
extends RefCounted
## Ergebnis eines Raums (Beute, Waffe, Level-Ups, neue Helden) als Zeilen in einer vbox.

static func fill(rv: VBoxContainer, rw: Dictionary, empty_key := "ROOM_DONE", fs := 24) -> void:
	var t := func(k: String) -> String: return TranslationServer.translate(k)
	if rw.has("ev_text"):
		var el := UIKit.label(t.call(String(rw["ev_text"])), fs - 2, Color("c9a0ef"))
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(el)
		if rw.has("gold"):
			rv.add_child(UIKit.label(t.call("LOOT_GOLD") % [Fmt.num(float(rw["gold"]))], fs + 2, UIKit.GOLD))
		if rw.has("souls"):
			rv.add_child(UIKit.label(t.call("LOOT_SOULS") % [Fmt.num(float(rw["souls"]))], fs, UIKit.BLUE))
	elif rw.get("shrine", false):
		rv.add_child(UIKit.label(t.call("SHRINE_DONE"), fs, UIKit.BLUE))
	elif rw.has("gold"):
		rv.add_child(UIKit.label(t.call("LOOT_GOLD") % [Fmt.num(float(rw["gold"]))], fs + 2, UIKit.GOLD))
	else:
		rv.add_child(UIKit.label(t.call(empty_key), fs, UIKit.GREY))
	var gm: Dictionary = rw.get("mats", {})
	if not gm.is_empty():
		rv.add_child(Chrome.mat_gain(gm, fs - 6))
	var w: Dictionary = rw.get("weapon", {})
	if not w.is_empty():
		rv.add_child(UIKit.label(t.call("LOOT_WEAPON") % [Game.weapon_name(w)], fs - 2, Defs.RARITY_COLORS[int(w["rarity"])]))
		var gain := Game.weapon_gain(w)
		if gain > 0.005:
			rv.add_child(UIKit.label(t.call("W_BETTER_SHORT") % int(round(gain * 100.0)), fs - 4, UIKit.GREEN))
	for hid in rw.get("levels", []):
		rv.add_child(UIKit.label(t.call("LEVEL_UP") % [t.call(Defs.hero_def(hid)["name"])], fs - 2, UIKit.GREEN))
	for hid in rw.get("wlevels", []):
		rv.add_child(UIKit.label(t.call("WEAPON_LEVEL_UP") % [t.call(Defs.hero_def(hid)["name"])], fs - 4, UIKit.BLUE))
	if rw.has("hero"):
		rv.add_child(UIKit.label(t.call("NEW_HERO") % [t.call(Defs.hero_def(rw["hero"])["name"])], fs, UIKit.GOLD))
	if rw.has("mission"):
		var ms: Dictionary = rw["mission"]
		rv.add_child(UIKit.label(t.call("MS_DONE") % [Fmt.num(float(ms["gold"])), Fmt.num(float(ms["souls"]))], fs, UIKit.GOLD))
	if rw.has("tier_up"):
		rv.add_child(UIKit.label(t.call("MS_TIER_UP") % [t.call(Defs.tier(int(rw["tier_up"]))["name"])], fs - 2, UIKit.RED))
	if rw.has("checkpoint"):
		rv.add_child(UIKit.label(t.call("REWARD_CHECKPOINT") % [int(rw["checkpoint"]) + 1], fs, UIKit.ORANGE))
	if rw.get("unlocked", false):
		rv.add_child(UIKit.label(t.call("DUNGEON_UNLOCKED"), fs, UIKit.RED))
