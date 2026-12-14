extends Screen
## Etage betreten: Türen wählen.

const DOOR_COLORS := {
	"fight": UIKit.BONE, "elite": UIKit.RED, "boss": UIKit.RED,
	"treasure": UIKit.GOLD, "gamble": UIKit.GREEN, "shrine": UIKit.BLUE,
}

func build() -> void:
	var r := Game.run
	root.add_child(RunHeader.new())
	root.add_child(_party_strip())
	root.add_child(UIKit.spacer(10))
	var t := tr("DOORS_T")
	if r.is_boss_floor():
		t = tr("BOSS_DOOR_T")
	root.add_child(UIKit.title(t, UIKit.BONE, 40))
	root.add_child(UIKit.label(tr("DOORS_SUB"), 22, UIKit.GREY))
	var list := UIKit.vbox(16)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(list)
	for d in r.doors:
		var door: String = d
		var col: Color = DOOR_COLORS.get(door, UIKit.BONE)
		var b := UIKit.accent_button(tr("DOOR_" + door.to_upper()) + "\n" + tr("DOOR_" + door.to_upper() + "_D"), func(): _choose(door), col, 26, 130)
		list.add_child(b)
	root.add_child(UIKit.button(tr("BTN_FLEE"), _flee, 22, 60))

func _party_strip() -> Control:
	var h := UIKit.hbox(6)
	for hid in Game.run.party:
		var hd := Defs.hero_def(hid)
		var mx: float = Game.hero_stats(hid)["max_hp"]
		var cur := float(Game.run.hp[hid])
		var v := UIKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var f := HeroArt.make(Defs.CLASSES[hd["class"]]["shape"], hd["accent"], 70)
		f.set_dead(cur <= 0.0)
		v.add_child(f)
		v.add_child(UIKit.bar(cur, mx, UIKit.GREEN, 10))
		v.add_child(UIKit.label(Fmt.num(ceilf(cur)) + "/" + Fmt.num(mx), 15, UIKit.GREY))
		h.add_child(v)
	return h

func _choose(door: String) -> void:
	match door:
		"fight", "elite", "boss":
			go("combat", {"kind": door})
		"treasure":
			Game.open_treasure()
			go("decision")
		"shrine":
			Game.use_shrine()
			go("decision")
		"gamble":
			Game.run.resolved = true
			Game.run.last_reward = {}
			go("gamble", {"room": true})

## Fliehen = Run mit Beutel beenden (wie Sichern, aber vor dem Raum).
func _flee() -> void:
	var s := Game.end_run(false)
	go("run_end", s)
