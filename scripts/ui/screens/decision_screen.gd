extends Screen
## Das Herzstück: Sichern / Teilen / Alles setzen / Tiefer.

var share_slider: HSlider
var share_lbl: Label

func build() -> void:
	var r := Game.run
	accent = Defs.DUNGEONS[r.dungeon]["accent"]
	root.add_child(RunHeader.new())

	# Ergebnis des Raums
	var rw: Dictionary = r.last_reward
	var res := UIKit.panel(UIKit.GOLD)
	root.add_child(res)
	var rv := UIKit.vbox(4)
	res.add_child(rv)
	RewardBox.fill(rv, rw, "STAIRS_DONE")

	# Lage
	var pv := Game.next_floor_preview()
	var info := UIKit.panel(UIKit.DIM)
	root.add_child(info)
	var iv := UIKit.vbox(4)
	info.add_child(iv)
	iv.add_child(UIKit.label(tr("SAFE_VAULT") % [Fmt.num(float(Game.data["vault"]))], 22, UIKit.BONE))
	iv.add_child(UIKit.label(tr("AT_RISK") % [Fmt.num(r.bag), r.items.size()], 24, UIKit.GOLD))
	iv.add_child(UIKit.label(tr("NEXT_PREVIEW") % [Fmt.num(pv["gold"]), Fmt._dec(pv["threat"], 2)], 20, UIKit.GREY))
	var alive := 0
	for hid in r.party:
		if float(r.hp[hid]) > 0.0:
			alive += 1
	iv.add_child(UIKit.label(tr("PARTY_ALIVE") % [alive], 20, UIKit.GREEN if alive >= 3 else UIKit.RED))

	root.add_child(UIKit.spacer(4))
	var has_loot := r.bag > 0.0 or not r.items.is_empty()
	# Sichern
	var bank := UIKit.accent_button(tr("BTN_BANK") + "\n" + tr("BTN_BANK_D"), _bank, UIKit.GOLD, 26, 96)
	root.add_child(bank)
	# Teilen
	var sp := UIKit.panel(UIKit.BONE)
	root.add_child(sp)
	var sv := UIKit.vbox(6)
	sp.add_child(sv)
	share_lbl = UIKit.label("", 22)
	sv.add_child(share_lbl)
	share_slider = HSlider.new()
	share_slider.min_value = 10
	share_slider.max_value = 90
	share_slider.step = 10
	share_slider.value = 50
	share_slider.custom_minimum_size = Vector2(0, 40)
	share_slider.value_changed.connect(func(_v): _update_share())
	sv.add_child(share_slider)
	var share_btn := UIKit.button(tr("BTN_SHARE"), _share, 24, 66)
	share_btn.disabled = not has_loot
	sv.add_child(share_btn)
	_update_share()
	# Alles setzen
	var gamble := UIKit.accent_button(tr("BTN_ALLIN") + "\n" + tr("BTN_ALLIN_D"), func(): go("gamble", {"exit": true, "back": "decision", "stake": 100}), UIKit.GREEN, 26, 96)
	gamble.disabled = r.bag <= 0.0
	root.add_child(gamble)
	# Tiefer
	var deeper_txt := tr("BTN_DEEPER")
	if r.boss_done and r.depth >= r.floors():
		deeper_txt = tr("BTN_ABYSS")
	var deeper := UIKit.accent_button(deeper_txt + "\n" + tr("BTN_DEEPER_D") % [r.greed + (2 if r.depth >= r.floors() else 1)], _deeper, UIKit.RED, 26, 96)
	deeper.disabled = not Game.party_alive()
	root.add_child(deeper)
	Tutorial.offer(self, [{"id": "decide", "target": info}, {"id": "bank", "target": bank}, {"id": "share", "target": sp},
		{"id": "allin", "target": gamble}, {"id": "deeper", "target": deeper}])

func _update_share() -> void:
	var p := share_slider.value / 100.0
	share_lbl.text = tr("SHARE_LINE") % [int(share_slider.value), Fmt.num(Game.run.bag * p), Fmt.num(Game.run.bag * (1.0 - p))]

## Sichern = Gruft verlassen: Am Ausgang wartet Mortis mit einem letzten Spiel.
func _bank() -> void:
	if Game.run.bag <= 0.0:
		var s := Game.end_run(false)
		go("run_end", s)
		return
	go("gamble", {"exit": true, "back": "decision", "stake": 50})

func _share() -> void:
	Game.share(share_slider.value / 100.0)
	Game.run.last_reward = {}
	go("decision")

func _deeper() -> void:
	Game.go_deeper()
	go("floor")
