extends Screen
## Zusammenfassung am Ende eines Runs.

func build() -> void:
	var died: bool = params.get("died", false)
	root.add_child(UIKit.spacer(60))
	root.add_child(UIKit.title(tr("END_DIED_T") if died else tr("END_SAFE_T"), UIKit.RED if died else UIKit.GOLD, 60))
	root.add_child(UIKit.label(tr("END_DIED") if died else tr("END_SAFE"), 24, UIKit.GREY))
	# Auftrag erfüllt: deutlich zeigen, dass er abgeschlossen ist (Belohnung ist schon sicher)
	if params.has("mission"):
		var ms: Dictionary = params["mission"]
		var mp := UIKit.panel(UIKit.GREEN, Color(0.08, 0.2, 0.1, 0.95))
		root.add_child(mp)
		var mv := UIKit.vbox(4)
		mp.add_child(mv)
		mv.add_child(UIKit.title(tr("END_MISSION_T"), UIKit.GREEN, 36))
		mv.add_child(UIKit.label(tr("MS_REWARD_V") % [Fmt.num(float(ms["gold"])), Fmt.num(float(ms["souls"]))], 22, UIKit.GOLD))
		if not bool(ms.get("story", false)):
			mv.add_child(UIKit.label(tr("END_MISSION_NEW"), 18, UIKit.BONE))
	var p := UIKit.panel(UIKit.RED if died else UIKit.GOLD)
	root.add_child(p)
	var v := UIKit.vbox(10)
	p.add_child(v)
	v.add_child(UIKit.label(tr("END_DEPTH") % [int(params.get("depth", 1))], 26))
	v.add_child(UIKit.label(tr("END_STATS") % [int(params.get("rooms", 0)), int(params.get("kills", 0))], 22, UIKit.BONE))
	if died:
		v.add_child(UIKit.label(tr("END_LOST") % [Fmt.num(float(params.get("lost", 0.0))), int(params.get("items", 0))], 26, UIKit.RED))
	else:
		v.add_child(UIKit.label(tr("END_GOLD") % [Fmt.num(float(params.get("gold", 0.0)))], 26, UIKit.GOLD))
		if float(params.get("fled_lost", 0.0)) > 0.0:
			v.add_child(UIKit.label(tr("END_FLED") % [Fmt.num(float(params["fled_lost"]))], 22, UIKit.RED))
		if int(params.get("items", 0)) > 0:
			v.add_child(UIKit.label(tr("END_ITEMS") % [int(params.get("items", 0))], 24, UIKit.GOLD))
	v.add_child(UIKit.label(tr("END_SOULS") % [Fmt.num(float(params.get("souls", 0.0)))], 26, UIKit.BLUE))
	var gm: Dictionary = params.get("mats", {})
	if not gm.is_empty():
		v.add_child(UIKit.label(tr("END_MATS"), 20, UIKit.BONE))
		v.add_child(Chrome.mat_gain(gm, 20))
	var lm: Dictionary = params.get("mats_lost", {})
	if not lm.is_empty():
		v.add_child(UIKit.label(tr("END_MATS_LOST"), 20, UIKit.RED))
		v.add_child(Chrome.mat_gain(lm, 18))
	root.add_child(UIKit.spacer(30))
	var row := UIKit.split(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(row)
	var again := UIKit.accent_button(tr("BTN_NEXT_MISSION"), func(): go("dungeons"), UIKit.GOLD, 28, 90)
	again.custom_minimum_size.x = 420 if not UIKit.portrait() else 0
	row.add_child(again)
	var home := UIKit.accent_button(tr("BTN_TO_CAMP"), func(): go("hub"), UIKit.RED, 28, 90)
	home.custom_minimum_size.x = 420 if not UIKit.portrait() else 0
	row.add_child(home)
