extends Screen
## Zusammenfassung am Ende eines Runs.

func build() -> void:
	var died: bool = params.get("died", false)
	root.add_child(UIKit.spacer(60))
	root.add_child(UIKit.title(tr("END_DIED_T") if died else tr("END_SAFE_T"), UIKit.RED if died else UIKit.GOLD, 60))
	root.add_child(UIKit.label(tr("END_DIED") if died else tr("END_SAFE"), 24, UIKit.GREY))
	var p := UIKit.panel(UIKit.RED if died else UIKit.GOLD)
	root.add_child(p)
	var v := UIKit.vbox(10)
	p.add_child(v)
	v.add_child(UIKit.label(tr("END_DEPTH") % [int(params.get("depth", 1))], 26))
	if died:
		v.add_child(UIKit.label(tr("END_LOST") % [Fmt.num(float(params.get("lost", 0.0))), int(params.get("items", 0))], 26, UIKit.RED))
	else:
		v.add_child(UIKit.label(tr("END_GOLD") % [Fmt.num(float(params.get("gold", 0.0)))], 26, UIKit.GOLD))
		if float(params.get("fled_lost", 0.0)) > 0.0:
			v.add_child(UIKit.label(tr("END_FLED") % [Fmt.num(float(params["fled_lost"]))], 22, UIKit.RED))
		if int(params.get("items", 0)) > 0:
			v.add_child(UIKit.label(tr("END_ITEMS") % [int(params.get("items", 0))], 24, UIKit.GOLD))
	v.add_child(UIKit.label(tr("END_SOULS") % [Fmt.num(float(params.get("souls", 0.0)))], 26, UIKit.BLUE))
	root.add_child(UIKit.spacer(30))
	root.add_child(UIKit.accent_button(tr("BTN_TO_CAMP"), func(): go("hub"), UIKit.RED, 30, 96))
