class_name Combat
extends RefCounted
## Reine Kampflogik (ohne UI) – rundenbasiert, 4 Helden vs. bis zu 4 Gegner.
## Slots 0/1 = vordere Reihe, 2/3 = hintere Reihe (für beide Seiten).
## Die UI liest nach jeder Aktion `events` aus und spielt sie ab.

class Unit:
	extends RefCounted
	var id := ""
	var name_key := ""
	var is_hero := false
	var shape := ""
	var accent := Color.WHITE
	var cls := ""
	var row := "front"
	var max_hp := 1.0
	var hp := 1.0
	var atk := 1.0
	var block := 0.0
	var slot := 0
	var abilities: Array = []
	var cooldowns := {}
	var pattern: Array = []
	var pattern_idx := 0
	var pattern2: Array = []    # Bosse: zweite Phase ab halbem Leben
	var phased := false
	var intent: Array = []
	var revive := false
	var boss := false
	var elite := false
	var on_hit := ""          # Element-Nebenwirkung bei Treffern: burn / weak / poison
	var loot := 0.0           # Gold beim Besiegen (× Kampfgold-Basis), z. B. Goldgoblins
	var flee_at := 0          # flieht in dieser Runde mit seiner Beute (0 = nie)
	var robbed := 0.0         # von Dieben geklautes Gold (zurück, wenn man sie besiegt)
	var fled := false
	var explode := 0.0        # explodiert beim Tod: Schaden (× Angriff) an allen Helden
	var regen := 0.0          # heilt sich jede Runde um diesen Anteil der max. LP
	var reflect := 0.0        # Anteil des erlittenen Schadens, der auf den Angreifer zurückfällt
	var start_block := 0.0    # Heldenpfad: Schild zu Kampfbeginn (Anteil der max. LP)
	var lifesteal := 0.0      # Heldenpfad: heilt sich um diesen Anteil des Schadens
	var crit_bonus := 0.0     # Heldenpfad: zusätzliche Krit-Chance
	var ab_boost := {}        # Fähigkeit → Wirkungsfaktor (Signatur-Verstärkung)
	var st := {}

	func _init() -> void:
		clear_status()

	func clear_status() -> void:
		st = {"burn_t": 0, "burn_d": 0.0, "poison_t": 0, "poison_d": 0.0,
			"stun": 0, "vuln": 0, "weak": 0, "taunt": 0}

	func alive() -> bool:
		return hp > 0.0

	func front() -> bool:
		return slot < 2


var heroes: Array = []
var enemies: Array = []
var energy := 4
var max_energy := 4
var turn := 1
var rng: RandomNumberGenerator
var events: Array = []
var stolen := 0.0
var steal_base := 0.0
var result := ""
var mana := 2.0                 # Spieler-Mana für Spezial-Zauber (Auto-Kampf)
var spell_mult := 1.0           # Zauberkraft (Tempel-Talent)
var actor: Unit = null          # wer gerade handelt (für die Auswertung)
var stats := {}                 # Held-ID (oder "_fx" für Zauber/Effekte) → dmg, kills, heal, taken, block

func _stat(id: String, k: String, v: float) -> void:
	if not stats.has(id):
		stats[id] = {"dmg": 0.0, "kills": 0.0, "heal": 0.0, "taken": 0.0, "block": 0.0}
	stats[id][k] = float(stats[id][k]) + v


func _init(hero_units: Array, enemy_units: Array, r: RandomNumberGenerator, max_e: int, steal_gold_base: float) -> void:
	heroes = hero_units
	enemies = enemy_units
	rng = r
	max_energy = max_e
	steal_base = steal_gold_base
	for e in enemies:
		e.pattern_idx = rng.randi_range(0, maxi(0, e.pattern.size() - 1))
		_roll_intent(e, 1)
	_start_player_turn()
	for h in heroes:
		if h.alive() and h.start_block > 0.0:
			var sb := ceilf(h.max_hp * h.start_block)
			h.block += sb
			_ev("block", h, sb)


# --- Helfer ----------------------------------------------------------------------
func living(arr: Array) -> Array:
	return arr.filter(func(u): return u.alive())

func hero_in_slot(slot: int) -> Unit:
	for h in heroes:
		if h.slot == slot:
			return h
	return null

func _ev(kind: String, unit: Unit, amount := 0.0, text := "", extra := {}) -> void:
	var e := {"kind": kind, "unit": unit, "amount": amount, "text": text}
	e.merge(extra)
	events.append(e)

func take_events() -> Array:
	var e := events
	events = []
	return e

func _check_end() -> void:
	if result != "":
		return
	if living(enemies).is_empty():
		result = "win"
	elif living(heroes).is_empty():
		result = "lose"


# --- Spielerzug --------------------------------------------------------------------
func _start_player_turn() -> void:
	energy = max_energy
	for h in heroes:
		if not h.alive():
			continue
		h.block = 0.0
		for k in h.cooldowns.keys():
			if h.cooldowns[k] > 0:
				h.cooldowns[k] -= 1
		if h.st["taunt"] > 0:
			h.st["taunt"] -= 1
		_tick_dots(h)
	_check_end()

## Gibt "" zurück, wenn nutzbar, sonst einen Übersetzungs-Schlüssel mit dem Grund.
func can_use(h: Unit, ab_id: String) -> String:
	if result != "":
		return "R_OVER"
	if not h.alive():
		return "R_DEAD"
	if h.st["stun"] > 0:
		return "R_STUNNED"
	var ab: Dictionary = Defs.ABILITIES[ab_id]
	if int(ab["cost"]) > energy:
		return "R_ENERGY"
	if int(h.cooldowns.get(ab_id, 0)) > 0:
		return "R_COOLDOWN"
	if ab["range"] == "melee" and not h.front():
		return "R_BACKROW"
	return ""

func needs_target(ab_id: String) -> bool:
	var t: String = Defs.ABILITIES[ab_id]["target"]
	return t == "enemy" or t == "ally"

func _melee_reach() -> Array:
	var alive_e := living(enemies)
	var fr := alive_e.filter(func(u): return u.front())
	return fr if not fr.is_empty() else alive_e

func valid_targets(_h: Unit, ab_id: String) -> Array:
	var ab: Dictionary = Defs.ABILITIES[ab_id]
	match ab["target"]:
		"enemy":
			return _melee_reach() if ab["range"] == "melee" else living(enemies)
		"ally":
			return living(heroes)
	return []

func use(h: Unit, ab_id: String, target: Unit = null) -> bool:
	if can_use(h, ab_id) != "":
		return false
	var ab: Dictionary = Defs.ABILITIES[ab_id]
	var targets: Array = []
	match ab["target"]:
		"enemy", "ally":
			if target == null or not valid_targets(h, ab_id).has(target):
				return false
			targets = [target]
		"self":
			targets = [h]
		"all_enemies":
			targets = living(enemies)
		"front_enemies":
			targets = _melee_reach()
		"all_allies":
			targets = living(heroes)
	energy -= int(ab["cost"])
	actor = h
	var cd: int = int(ab["cd"])
	if cd > 0:
		h.cooldowns[ab_id] = cd + 1
	_ev("ability", h, 0.0, ab["name"])
	var boost := float(h.ab_boost.get(ab_id, 1.0))
	var base_atk := h.atk
	h.atk *= boost
	for fx in ab["fx"]:
		_apply_fx(h, fx, targets)
	h.atk = base_atk
	actor = null
	_check_end()
	return true

func can_swap(h: Unit) -> bool:
	return result == "" and h.alive() and h.st["stun"] == 0 and energy >= 1

## Tauscht den Helden mit dem Platz direkt vor/hinter ihm.
func swap(h: Unit) -> bool:
	if not can_swap(h):
		return false
	var other_slot := (h.slot + 2) % 4
	var other := hero_in_slot(other_slot)
	if other != null:
		other.slot = h.slot
	h.slot = other_slot
	energy -= 1
	_ev("swap", h)
	return true

func _apply_fx(src: Unit, fx: Dictionary, targets: Array) -> void:
	var weak_mult := 0.7 if src.st["weak"] > 0 else 1.0
	match fx["t"]:
		"dmg":
			var mult := float(fx["m"]) * weak_mult
			if fx.get("coin", false):
				if rng.randf() < 0.5:
					mult *= 2.0
					_ev("text", src, 0.0, "TXT_HEADS")
				else:
					mult *= 0.5
					_ev("text", src, 0.0, "TXT_TAILS")
			if fx.has("rage"):
				# Berserker: mehr Schaden, je weniger LP
				mult *= 1.0 + float(fx["rage"]) * (1.0 - src.hp / src.max_hp)
			for t in targets:
				if not t.alive():
					continue
				var crit := rng.randf() < float(fx.get("crit", 0.0)) + src.crit_bonus
				var m2 := mult * (2.0 if crit else 1.0)
				if fx.has("marked") and t.st["vuln"] > 0:
					m2 *= 1.0 + float(fx["marked"])
				if fx.has("execute") and t.hp / t.max_hp < 0.3:
					m2 *= float(fx["execute"])
					crit = true
				_damage(t, src.atk * m2, crit)
		"dice_dmg":
			var roll := rng.randi_range(1, 6)
			_ev("text", src, float(roll), "TXT_DICE")
			for t in targets:
				if not t.alive():
					continue
				_damage(t, src.atk * float(fx["m"]) * roll * weak_mult, roll == 6)
				if roll == 6 and t.alive():
					t.st["stun"] = maxi(t.st["stun"], 1)
					_ev("status", t, 0.0, "ST_STUN")
		"block":
			for t in targets:
				var b := src.atk * float(fx["m"])
				t.block += b
				_ev("block", t, b)
		"self_block":
			var b2 := src.atk * float(fx["m"])
			src.block += b2
			_ev("block", src, b2)
		"self_taunt":
			src.st["taunt"] = maxi(src.st["taunt"], int(fx["n"]))
			_ev("status", src, 0.0, "ST_TAUNT")
		"status":
			for t in targets:
				if t.alive():
					t.st[fx["s"]] = maxi(t.st[fx["s"]], int(fx["n"]))
					_ev("status", t, 0.0, "ST_" + String(fx["s"]).to_upper())
		"burn":
			for t in targets:
				if t.alive():
					t.st["burn_t"] = maxi(t.st["burn_t"], int(fx["n"]))
					t.st["burn_d"] = maxf(t.st["burn_d"], src.atk * float(fx["m"]))
					_ev("status", t, 0.0, "ST_BURN")
		"poison":
			for t in targets:
				if t.alive():
					t.st["poison_d"] += src.atk * float(fx["m"])
					t.st["poison_t"] = maxi(t.st["poison_t"], 3)
					_ev("status", t, 0.0, "ST_POISON")
		"heal":
			for t in targets:
				var amt := src.atk * float(fx["m"])
				if fx.get("rand", false):
					amt *= rng.randf_range(0.5, 1.6)
				_heal(t, amt)
		"heal_lowest":
			var allies := living(heroes)
			if not allies.is_empty():
				allies.sort_custom(func(a, b): return a.hp / a.max_hp < b.hp / b.max_hp)
				_heal(allies[0], src.atk * float(fx["m"]))
		"cleanse":
			for t in targets:
				if t.alive():
					for k in ["burn_t", "poison_t", "stun", "weak", "vuln"]:
						t.st[k] = 0
					t.st["burn_d"] = 0.0
					t.st["poison_d"] = 0.0
					_ev("status", t, 0.0, "TXT_CLEANSED")
		"blood_energy":
			var cost_hp := src.max_hp * float(fx["m"])
			src.hp = maxf(1.0, src.hp - cost_hp)
			_ev("dmg", src, cost_hp)
			energy += 1
			_ev("text", src, 1.0, "TXT_FRENZY")
		"steal":
			var g := steal_base * float(fx["m"]) * rng.randf_range(0.8, 1.2)
			stolen += g
			_ev("gold", src, g)
		"energy_gamble":
			if rng.randf() < 0.5:
				energy += 2
				_ev("text", src, 2.0, "TXT_ENERGY_WIN")
			else:
				var loss := src.max_hp * 0.15
				src.hp = maxf(1.0, src.hp - loss)
				_ev("dmg", src, loss)
				_ev("text", src, 0.0, "TXT_ENERGY_LOSE")

## Auto-Kampf: genau eine sinnvolle Helden-Aktion ausführen. false = nichts mehr möglich.
func auto_step() -> bool:
	if result != "":
		return false
	for slot in 4:
		var h := hero_in_slot(slot)
		if h == null or not h.alive():
			continue
		if not h.front() and h.cls == "warrior" and can_swap(h):
			swap(h)
			return true
		for ab in h.abilities:
			if can_use(h, ab) != "":
				continue
			var t = null
			if needs_target(ab):
				var ts := valid_targets(h, ab)
				if ts.is_empty():
					continue
				if Defs.ABILITIES[ab]["target"] == "ally":
					ts.sort_custom(func(a, b): return a.hp / a.max_hp < b.hp / b.max_hp)
					if ts[0].hp / ts[0].max_hp > 0.6:
						continue
				else:
					ts.sort_custom(func(a, b): return a.hp < b.hp)
				t = ts[0]
			if use(h, ab, t):
				return true
	return false

func gain_mana(n: float) -> void:
	mana = minf(Defs.MANA_MAX, mana + n)

## Spezial-Zauber des Spielers. Stärke richtet sich nach der Party.
func cast(spell: String) -> bool:
	var cost := float(Defs.SPELLS[spell]["cost"])
	if result != "" or mana < cost:
		return false
	mana -= cost
	var alive_h := living(heroes)
	var atk := 0.0
	var mhp := 0.0
	for h in alive_h:
		atk += h.atk
		mhp += h.max_hp
	if alive_h.size() > 0:
		atk /= alive_h.size()
		mhp /= alive_h.size()
	match spell:
		"meteor":
			for e in living(enemies):
				_damage(e, atk * 1.6 * spell_mult, false)
		"heal_wave":
			for h in alive_h:
				_heal(h, h.max_hp * 0.35 * spell_mult)
		"ward":
			for h in alive_h:
				var bv := ceilf(mhp * 0.30 * spell_mult)
				h.block += bv
				_ev("block", h, bv)
		"frost":
			for e in living(enemies):
				e.st["stun"] = maxi(int(e.st["stun"]), 1)
				_ev("status", e, 0.0, "ST_STUN")
	_check_end()
	return true

## Feuerbombe (Verbrauchsgut): trifft alle Gegner, kostet keine Energie.
func bomb(amount: float) -> void:
	for e in living(enemies):
		_damage(e, amount)
		if e.alive():
			e.st["burn_t"] = maxi(int(e.st["burn_t"]), 2)
			e.st["burn_d"] = maxf(float(e.st["burn_d"]), amount * 0.15)
	_check_end()

func _damage(t: Unit, amount: float, crit := false) -> void:
	if t.st["vuln"] > 0:
		amount *= 1.5
	amount = ceilf(amount)
	var absorbed := minf(t.block, amount)
	t.block -= absorbed
	amount -= absorbed
	if t.is_hero:
		_stat(t.id, "block", absorbed)
		_stat(t.id, "taken", minf(maxf(0.0, amount), t.hp))
	else:
		_stat(actor.id if actor != null and actor.is_hero else "_fx", "dmg", minf(maxf(0.0, amount), t.hp))
	if absorbed > 0.0 and amount <= 0.0:
		_ev("blocked", t, absorbed)
		return
	t.hp -= amount
	_ev("dmg", t, amount, "", {"crit": crit})
	# Spiegelwesen: ein Teil des Schadens trifft den angreifenden Helden
	if t.reflect > 0.0 and amount > 0.0 and actor != null and actor.is_hero != t.is_hero and actor.alive():
		var rf := ceilf(amount * t.reflect)
		var src := actor
		actor = t
		_ev("text", src, rf, "TXT_REFLECT")
		_damage(src, rf)
		actor = src
	# Heldenpfad: Lebensraub
	if not t.is_hero and actor != null and actor.is_hero and actor.lifesteal > 0.0 and amount > 0.0 and actor.alive():
		_heal(actor, amount * actor.lifesteal)
	if not t.is_hero and t.loot >= 2.0 and t.hp > 0.0:
		# Goldgoblins verlieren bei jedem Treffer ein paar Münzen
		var sp := steal_base * t.loot * 0.06
		stolen += sp
		_ev("gold", t, sp)
	_check_death(t)

func _heal(t: Unit, amount: float) -> void:
	if not t.alive():
		return
	amount = ceilf(amount)
	if t.is_hero:
		_stat(actor.id if actor != null and actor.is_hero else "_fx", "heal", minf(amount, t.max_hp - t.hp))
	t.hp = minf(t.max_hp, t.hp + amount)
	_ev("heal", t, amount)

func _check_death(t: Unit) -> void:
	if t.hp > 0.0:
		return
	t.hp = 0.0
	if t.revive:
		t.revive = false
		t.hp = ceilf(t.max_hp * 0.5)
		t.clear_status()
		_ev("text", t, 0.0, "TXT_REVIVE")
		return
	t.clear_status()
	t.block = 0.0
	_ev("death", t)
	if not t.is_hero and t.explode > 0.0:
		var boom := t.atk * t.explode
		t.explode = 0.0
		_ev("text", t, 0.0, "TXT_EXPLODE")
		var was := actor
		actor = t
		for h in living(heroes):
			_damage(h, boom)
		actor = was
	if not t.is_hero:
		_stat(actor.id if actor != null and actor.is_hero else "_fx", "kills", 1.0)
		var g := steal_base * t.loot + t.robbed
		if g > 0.0:
			stolen += g
			_ev("gold", t, g)

func _dot_stat(u: Unit, d: float) -> void:
	if u.is_hero:
		_stat(u.id, "taken", minf(d, u.hp))
	else:
		_stat("_fx", "dmg", minf(d, u.hp))

func _tick_dots(u: Unit) -> void:
	if u.st["burn_t"] > 0:
		var d := ceilf(u.st["burn_d"])
		u.st["burn_t"] -= 1
		if u.st["burn_t"] == 0:
			u.st["burn_d"] = 0.0
		_dot_stat(u, d)
		u.hp -= d
		_ev("dot", u, d, "ST_BURN")
		_check_death(u)
	if u.alive() and u.st["poison_t"] > 0:
		var p := ceilf(u.st["poison_d"])
		u.st["poison_t"] -= 1
		if u.st["poison_t"] == 0:
			u.st["poison_d"] = 0.0
		_dot_stat(u, p)
		u.hp -= p
		_ev("dot", u, p, "ST_POISON")
		_check_death(u)


# --- Gegnerzug ------------------------------------------------------------------------
func begin_enemy_phase() -> void:
	for h in heroes:
		if h.alive():
			_end_of_turn_decay(h)
			if h.st["stun"] > 0:
				h.st["stun"] -= 1
	for e in enemies:
		if e.alive():
			e.block = 0.0
			_tick_dots(e)
	_check_end()

func _end_of_turn_decay(u: Unit) -> void:
	if u.st["vuln"] > 0:
		u.st["vuln"] -= 1
	if u.st["weak"] > 0:
		u.st["weak"] -= 1

func enemy_act(i: int) -> void:
	if result != "" or i >= enemies.size():
		return
	var e: Unit = enemies[i]
	if not e.alive():
		return
	if e.st["stun"] > 0:
		e.st["stun"] -= 1
		_ev("text", e, 0.0, "TXT_STUNNED")
	else:
		actor = e
		_do_intent(e)
		actor = null
	_end_of_turn_decay(e)
	_check_end()

func end_enemy_phase() -> void:
	if result != "":
		return
	for e in enemies:
		if e.alive() and e.regen > 0.0 and e.hp < e.max_hp:
			_heal(e, e.max_hp * e.regen)
	for e in enemies:
		if e.alive():
			_roll_intent(e, turn + 1)
	turn += 1
	_start_player_turn()

## Element-Effekt eines Gegnertreffers (Feuer: Brand, Eis: Schwäche, Gift: Gift).
func _on_hit(e: Unit, t: Unit) -> void:
	if e.on_hit == "" or not t.alive() or rng.randf() > 0.5:
		return
	match e.on_hit:
		"burn":
			t.st["burn_t"] = maxi(t.st["burn_t"], 2)
			t.st["burn_d"] = maxf(t.st["burn_d"], e.atk * 0.25)
			_ev("status", t, 0.0, "ST_BURN")
		"weak":
			t.st["weak"] = maxi(t.st["weak"], 1)
			_ev("status", t, 0.0, "ST_WEAK")
		"poison":
			t.st["poison_d"] += e.atk * 0.15
			t.st["poison_t"] = maxi(t.st["poison_t"], 3)
			_ev("status", t, 0.0, "ST_POISON")

func _roll_intent(e: Unit, for_turn: int) -> void:
	if e.flee_at > 0 and for_turn >= e.flee_at:
		e.intent = ["flee", 0]
		return
	if e.pattern.is_empty():
		e.intent = ["attack", 1.0]
		return
	# Zweite Phase: der Boss wird wütend, schirmt sich ab und kämpft anders
	if not e.phased and not e.pattern2.is_empty() and e.alive() and e.hp <= e.max_hp * 0.5:
		e.phased = true
		e.pattern = e.pattern2
		e.pattern_idx = 0
		e.atk *= 1.15
		e.block += ceilf(e.max_hp * 0.08)
		_ev("text", e, 0.0, "TXT_PHASE2")
		_ev("block", e, ceilf(e.max_hp * 0.08))
	e.intent = e.pattern[e.pattern_idx % e.pattern.size()]
	e.pattern_idx += 1

func _pick_hero_target(e: Unit) -> Unit:
	var alive_h := living(heroes)
	if alive_h.is_empty():
		return null
	var taunters := alive_h.filter(func(h): return h.st["taunt"] > 0)
	if not taunters.is_empty():
		return taunters[rng.randi_range(0, taunters.size() - 1)]
	var pool := alive_h
	if e.row == "front":
		var fr := alive_h.filter(func(h): return h.front())
		if not fr.is_empty():
			pool = fr
	return pool[rng.randi_range(0, pool.size() - 1)]

func _do_intent(e: Unit) -> void:
	var kind: String = e.intent[0]
	var v: float = float(e.intent[1])
	var weak_mult := 0.7 if e.st["weak"] > 0 else 1.0
	_ev("enemy_act", e, 0.0, "IN_" + kind.to_upper())
	match kind:
		"attack":
			var t := _pick_hero_target(e)
			if t:
				_damage(t, e.atk * v * weak_mult)
				_on_hit(e, t)
		"attack_front":
			# Frontschlag: trifft beide vorderen Helden (sonst alle, die übrig sind)
			var hs := living(heroes)
			var fr := hs.filter(func(h): return h.front())
			for t in (fr if not fr.is_empty() else hs):
				_damage(t, e.atk * v * weak_mult)
				_on_hit(e, t)
		"execute":
			# Hinrichtung: trifft den Helden mit dem wenigsten Leben (Spott zieht trotzdem)
			var al := living(heroes)
			var tx: Unit = null
			var taunt := al.filter(func(h): return h.st["taunt"] > 0)
			if not taunt.is_empty():
				tx = taunt[0]
			else:
				for h in al:
					if tx == null or h.hp / h.max_hp < tx.hp / tx.max_hp:
						tx = h
			if tx:
				_damage(tx, e.atk * v * weak_mult)
				_on_hit(e, tx)
		"attack_all":
			for t in living(heroes):
				_damage(t, e.atk * v * weak_mult)
				_on_hit(e, t)
		"block":
			e.block += e.atk * v
			_ev("block", e, e.atk * v)
		"guard_all":
			for o in living(enemies):
				o.block += e.atk * v
				_ev("block", o, e.atk * v)
		"weak":
			var t2 := _pick_hero_target(e)
			if t2:
				t2.st["weak"] = maxi(t2.st["weak"], int(v))
				_ev("status", t2, 0.0, "ST_WEAK")
		"burn", "burn_all":
			var tl: Array = living(heroes) if kind == "burn_all" else [_pick_hero_target(e)]
			for t3 in tl:
				if t3:
					t3.st["burn_t"] = maxi(t3.st["burn_t"], 2)
					t3.st["burn_d"] = maxf(t3.st["burn_d"], e.atk * v)
					_ev("status", t3, 0.0, "ST_BURN")
		"poison", "poison_all":
			var pl: Array = living(heroes) if kind == "poison_all" else [_pick_hero_target(e)]
			for t4 in pl:
				if t4:
					t4.st["poison_d"] += e.atk * v
					t4.st["poison_t"] = maxi(t4.st["poison_t"], 3)
					_ev("status", t4, 0.0, "ST_POISON")
		"heal_allies":
			for o2 in living(enemies):
				if o2.hp < o2.max_hp:
					_heal(o2, e.atk * v)
		"devour":
			# frisst sich satt: stärker und etwas geheilt
			e.atk *= 1.0 + v
			_ev("text", e, 0.0, "TXT_DEVOUR")
			_heal(e, e.max_hp * 0.08)
		"stun":
			var t6 := _pick_hero_target(e)
			if t6:
				t6.st["stun"] = maxi(t6.st["stun"], 1)
				_ev("status", t6, 0.0, "ST_STUN")
		"drain":
			# saugt Leben: trifft und heilt sich um den angerichteten Schaden
			var t7 := _pick_hero_target(e)
			if t7:
				var before := t7.hp + t7.block
				_damage(t7, e.atk * v * weak_mult)
				_on_hit(e, t7)
				var got := maxf(0.0, before - (t7.hp + t7.block))
				if got > 0.0:
					_heal(e, got)
		"enrage":
			e.atk *= 1.0 + v
			_ev("text", e, 0.0, "TXT_ENRAGE")
		"vuln":
			var t5 := _pick_hero_target(e)
			if t5:
				t5.st["vuln"] = maxi(t5.st["vuln"], int(v) + 1)
				_ev("status", t5, 0.0, "ST_VULN")
		"rob", "rob_all":
			# klaut Gold aus der Beute dieses Kampfes – wer den Dieb erwischt, holt es zurück
			var g := ceilf(steal_base * v * (living(heroes).size() if kind == "rob_all" else 1))
			stolen -= g
			e.robbed += g
			_ev("gold", e, -g, "TXT_ROBBED")
		"flee":
			e.hp = 0.0
			e.fled = true
			e.clear_status()
			e.block = 0.0
			_ev("text", e, 0.0, "TXT_FLED")
			_ev("death", e, 0.0, "", {"fled": true})

## Text + Zahl für die Absichts-Anzeige über dem Gegner.
func intent_value(e: Unit) -> float:
	var kind: String = e.intent[0]
	var v: float = float(e.intent[1])
	var weak_mult := 0.7 if e.st["weak"] > 0 else 1.0
	match kind:
		"attack", "attack_all", "attack_front", "drain", "execute":
			return ceilf(e.atk * v * weak_mult)
		"block", "guard_all", "heal_allies", "burn", "burn_all", "poison", "poison_all":
			return ceilf(e.atk * v)
		"rob", "rob_all":
			return ceilf(steal_base * v * (living(heroes).size() if kind == "rob_all" else 1))
	return v
