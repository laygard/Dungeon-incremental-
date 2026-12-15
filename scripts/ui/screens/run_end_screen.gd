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
	_report()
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


## Auswertung: Beute nach Quelle, gefundene Waffen und je Held Schaden, Kills, Heilung, erlittener Schaden.
func _report() -> void:
	var st: Dictionary = params.get("stats", {})
	var jr: Dictionary = params.get("journal", {})
	var party: Array = params.get("party", [])
	if st.is_empty() and jr.is_empty():
		return
	root.add_child(UIKit.title(tr("REP_T"), UIKit.GOLD, 34))
	var sp := UIKit.split(14)
	root.add_child(sp)
	# --- Beute ---
	var lp := UIKit.panel(UIKit.GOLD)
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.add_child(lp)
	var lv := UIKit.vbox(6)
	lp.add_child(lv)
	lv.add_child(UIKit.label(tr("REP_LOOT"), 22, UIKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var src := [["g_fight", "REP_G_FIGHT", "w_sword"], ["g_chest", "REP_G_CHEST", "chest"], ["g_event", "REP_G_EVENT", "event"]]
	var gmax := 1.0
	for e in src:
		gmax = maxf(gmax, float(jr.get(e[0], 0.0)))
	for e in src:
		var g := float(jr.get(e[0], 0.0))
		var r := UIKit.hbox(8)
		r.add_child(Chrome.icon(e[2], 28, UIKit.GOLD))
		var nl := UIKit.label(tr(e[1]), 16, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
		nl.custom_minimum_size.x = 110
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.add_child(nl)
		var b := UIKit.bar(g, gmax, UIKit.GOLD, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(b)
		var gl := UIKit.label(Fmt.num(g), 16, UIKit.GOLD)
		gl.custom_minimum_size.x = 70
		gl.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.add_child(gl)
		lv.add_child(r)
	var cnt := tr("REP_COUNTS") % [int(jr.get("fights", 0)), int(jr.get("elites", 0)), int(jr.get("bosses", 0)), int(jr.get("chests", 0)), int(jr.get("events", 0))]
	lv.add_child(UIKit.label(cnt, 15, UIKit.GREY))
	var ws: Array = params.get("weapons", [])
	if not ws.is_empty():
		lv.add_child(UIKit.label(tr("REP_WEAPONS") % ws.size(), 16, UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT))
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 6)
		ws.sort_custom(func(a, b): return int(a["rarity"]) > int(b["rarity"]))
		for i in mini(ws.size(), 10):
			fl.add_child(Chrome.weapon_icon(ws[i], 44))
		lv.add_child(fl)
		var better := 0
		for w in ws:
			if Game.weapon_gain(w) > 0.005:
				better += 1
		if better > 0:
			lv.add_child(UIKit.label(tr("REP_BETTER") % better, 15, UIKit.GREEN, HORIZONTAL_ALIGNMENT_LEFT))
	# --- Helden ---
	var hp := UIKit.panel(UIKit.BLUE)
	hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.add_child(hp)
	var hv := UIKit.vbox(8)
	hp.add_child(hv)
	hv.add_child(UIKit.label(tr("REP_HEROES"), 22, UIKit.BLUE, HORIZONTAL_ALIGNMENT_LEFT))
	var dmax := 1.0
	var mvp := ""
	for hid in party:
		var d := float((st.get(hid, {}) as Dictionary).get("dmg", 0.0))
		if d > dmax:
			dmax = d
			mvp = hid
	for hid in party:
		var hs: Dictionary = st.get(hid, {})
		var r := UIKit.hbox(10)
		var fig := HeroArt.hero(hid, 56)
		fig.custom_minimum_size = Vector2(56, 56)
		fig.animate = false
		r.add_child(fig)
		var col := UIKit.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(col)
		var nm := tr(Defs.hero_def(hid)["name"]) + ("   ★ " + tr("REP_MVP") if hid == mvp else "")
		var nl := UIKit.label(nm, 17, UIKit.GOLD if hid == mvp else UIKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(nl)
		var b := UIKit.bar(float(hs.get("dmg", 0.0)), dmax, UIKit.RED, 12)
		col.add_child(b)
		var line := tr("REP_LINE") % [Fmt.num(float(hs.get("dmg", 0.0))), int(hs.get("kills", 0.0)), Fmt.num(float(hs.get("heal", 0.0))), Fmt.num(float(hs.get("taken", 0.0))), Fmt.num(float(hs.get("block", 0.0)))]
		var ll := UIKit.label(line, 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT)
		col.add_child(ll)
		hv.add_child(r)
	var fx: Dictionary = st.get("_fx", {})
	if float(fx.get("dmg", 0.0)) > 0.0 or float(fx.get("heal", 0.0)) > 0.0:
		hv.add_child(UIKit.label(tr("REP_FX") % [Fmt.num(float(fx.get("dmg", 0.0))), Fmt.num(float(fx.get("heal", 0.0)))], 14, UIKit.GREY, HORIZONTAL_ALIGNMENT_LEFT))
