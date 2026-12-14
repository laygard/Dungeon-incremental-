extends Screen
## Einstellungen: eigener Tab in der unteren Leiste.

var _reset_armed := false

func _init() -> void:
	nav_tab = "settings"
	nav_title = TranslationServer.translate("NAV_SETTINGS")

func build() -> void:
	var de := TranslationServer.get_locale().begins_with("de")
	_section(tr("SET_GAME"))
	_choice(tr("SET_LANG"), [["Deutsch", de], ["English", not de]], func(k: int):
		var nl := "de" if k == 0 else "en"
		Game.data["locale"] = nl
		I18n.apply_locale(nl)
		Game.save_game()
		go("settings"))
	_section(tr("SET_DUNGEON"))
	var mode := Game.explore_mode()
	_choice(tr("SET_EXPLORE"), [[tr("EXPLORE_MANUAL"), mode == "manual"], [tr("EXPLORE_ALL"), mode == "all"], [tr("EXPLORE_STAIRS"), mode == "stairs"]], func(k: int):
		Game.data["auto_explore"] = k > 0
		Game.data["explore_all"] = k != 2
		_save())
	var auto := bool(Game.data.get("auto_battle", true))
	_choice(tr("SET_BATTLE"), [[tr("SET_AUTO"), auto], [tr("SET_SELF"), not auto]], func(k: int):
		Game.data["auto_battle"] = k == 0
		_save())
	var spd := int(Game.data.get("battle_speed", 1))
	_choice(tr("SET_SPEED"), [["×1", spd == 1], ["×2", spd == 2], ["×3", spd == 3]], func(k: int):
		Game.data["battle_speed"] = k + 1
		_save())
	_section(tr("SET_LOOK"))
	var fx := bool(Game.data.get("fx", true))
	_choice(tr("SET_FX"), [[tr("SET_ON"), fx], [tr("SET_OFF"), not fx]], func(k: int):
		Game.data["fx"] = k == 0
		_save()
		main.refresh_backdrop())
	var tut := not bool(Game.data.get("tut_off", false))
	_choice(tr("SET_TUT"), [[tr("SET_ON"), tut], [tr("SET_OFF"), not tut]], func(k: int):
		Game.data["tut_off"] = k == 1
		_save())
	var row := UIKit.hbox(12)
	root.add_child(row)
	row.add_child(UIKit.button(tr("BTN_TUT_RESET"), func():
		Game.data["tut"] = {}
		Game.data["tut_off"] = false
		Game.save_game()
		go("hub"), 18, 56))
	_section(tr("SET_SAVE"))
	var reset := UIKit.button(tr("BTN_RESET"), _reset, 18, 56)
	UIKit.paint_button(reset, Color("5a2a35"))
	root.add_child(reset)
	root.add_child(UIKit.label(tr("HUB_RUNS") % [int(Game.data["runs"])] + "  ·  v" + str(ProjectSettings.get_setting("application/config/version", "")), 16, UIKit.DIM))

func _save() -> void:
	Game.save_game()
	go("settings", {})

func _section(t: String) -> void:
	root.add_child(UIKit.spacer(6))
	root.add_child(UIKit.label(t, 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))

## Zeile: Beschriftung links, Auswahl-Buttons rechts (aktiver hervorgehoben).
func _choice(title: String, opts: Array, cb: Callable) -> void:
	var p := UIKit.panel(UIKit.BONE, UIKit.PANEL, 10)
	root.add_child(p)
	var pt := UIKit.portrait()
	var outer: BoxContainer = UIKit.vbox(6) if pt else UIKit.hbox(10)
	p.add_child(outer)
	var l := UIKit.label(title, 19, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(l)
	var h := UIKit.hbox(8)
	outer.add_child(h)
	for k in opts.size():
		var idx: int = k
		var on: bool = opts[k][1]
		var b := UIKit.button(String(opts[k][0]), func(): cb.call(idx), 17, 54)
		b.custom_minimum_size.x = 190
		if pt:
			b.custom_minimum_size.x = 0
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIKit.paint_button(b, Color("8a6d2a") if on else UIKit.FACE)
		h.add_child(b)

func _reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		main.message(tr("RESET_T"), tr("RESET_CONFIRM"))
		return
	Game.reset_game()
	go("hub")
