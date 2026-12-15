class_name RunState
extends RefCounted
## Zustand eines laufenden Dungeon-Runs (Beutel, Gierzähler, Helden-HP …).
## Wird bei jeder Änderung mitgespeichert, damit ein Run einen App-Neustart überlebt.

var dungeon := 0
var depth := 1
var bag := 0.0
var items: Array = []          # gefundene Waffen – erst sicher, wenn gesichert/geteilt
var mats := {}                 # gefundene Materialien – wie der Beutel erst sicher beim Verlassen
var greed := 0
var party: Array = []          # Helden-IDs dieses Runs
var hp := {}                   # hero_id -> aktuelle HP
var slots := {}                # hero_id -> Slot (0/1 vorne, 2/3 hinten)
var chest_used := false
var boss_done := false
var doors: Array = []
var map := {}                  # begehbare Etage (siehe FloorMap)
var resolved := false          # Treppe erreicht → Entscheidung (Sichern/Teilen/Tiefer)
var last_reward := {}
var rooms_done := 0              # Statistik für die Run-Zusammenfassung
var kills := 0
var stats := {}                  # Auswertung je Held: dmg, kills, heal, taken, block
var journal := {}                # Beute-Tagebuch: Gold je Quelle, Kämpfe, Truhen …
var mission := {}                # Auftrag vom Gildenbrett (Element, Schwierigkeit, Etagen …)
var autopilot := 0             # Full-Auto: läuft bis zu dieser Ebene (0 = aus)
var in_combat := ""            # Art des laufenden Kampfes ("" = keiner)
var room_rng_state := ""       # RNG-Zustand bei Kampfbeginn → gleicher Kampf nach Neustart
var rng := RandomNumberGenerator.new()

func greed_mult() -> float:
	var step := 0.10
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var g = (ml as SceneTree).root.get_node_or_null("Game")
		if g:
			step = g.greed_step()
	return 1.0 + step * greed

func floors() -> int:
	if is_main():
		return 100000
	return int(mission.get("floors", Defs.DUNGEONS[dungeon]["floors"]))

## Läuft gerade die Hauptgruft (lange Story-Gruft mit Rastplätzen)?
func is_main() -> bool:
	return bool(mission.get("main", false))

## Rechen-Dungeon und -Tiefe für Gegnerstärke, Gold, EP: in der Hauptgruft stetig nach Ebene.
func scale_at(d: int) -> Vector2:
	if is_main():
		return Vector2(Defs.main_scale(d), 1)
	return Vector2(dungeon, d)

func sd() -> float:
	return scale_at(depth).x

func sk() -> int:
	return int(scale_at(depth).y)

## Gegner dieses Laufs (in der Hauptgruft mit Siegelhüter alle 25 Ebenen).
func foes() -> Dictionary:
	var fo: Dictionary = Defs.foes(dungeon, element())
	if is_main() and is_boss_floor():
		fo = fo.duplicate()
		fo["boss"] = Defs.main_boss(depth)
		if fo["boss"] == "seal_keeper":
			fo["boss_adds"] = [Defs.chapter_boss(depth), "chain_ghoul", "herald"]
	return fo

func element() -> String:
	return String(mission.get("element", "none"))

func tier() -> int:
	return int(mission.get("tier", 0))

## Gegner-Multiplikatoren aus Schwierigkeit und Element.
func hp_mult() -> float:
	return float(Defs.tier(tier())["mult"]) * float(Defs.element(element())["hp"])

func atk_mult() -> float:
	return float(Defs.tier(tier())["mult"]) * float(Defs.element(element())["atk"])

## Gold-Multiplikator des Auftrags.
func reward_mult() -> float:
	return float(Defs.tier(tier())["reward"]) * float(Defs.element(element())["gold"])

func in_abyss() -> bool:
	return depth > floors()

func is_boss_floor() -> bool:
	if is_main():
		return depth % Defs.MAIN_CHAPTER == 0
	return depth == floors()

func to_dict() -> Dictionary:
	return {
		"dungeon": dungeon, "depth": depth, "bag": bag, "items": items, "greed": greed, "mats": mats,
		"party": party, "hp": hp, "slots": slots, "chest_used": chest_used, "boss_done": boss_done,
		"doors": doors, "map": map, "resolved": resolved, "last_reward": last_reward,
		"autopilot": autopilot, "in_combat": in_combat, "room_rng_state": room_rng_state, "mission": mission, "rooms_done": rooms_done, "kills": kills, "stats": stats, "journal": journal,
		"rng_state": str(rng.state),
	}

static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.new()
	r.dungeon = int(d.get("dungeon", 0))
	r.depth = int(d.get("depth", 1))
	r.bag = float(d.get("bag", 0.0))
	r.items = d.get("items", [])
	var md: Dictionary = d.get("mats", {})
	for k in md.keys():
		r.mats[k] = int(md[k])
	for w in r.items:
		for k in ["rarity", "level", "plus", "uid"]:
			w[k] = int(w.get(k, 0))
	r.greed = int(d.get("greed", 0))
	r.party = d.get("party", [])
	r.hp = {}
	var hpd: Dictionary = d.get("hp", {})
	for k in hpd.keys():
		r.hp[k] = float(hpd[k])
	r.slots = {}
	var sd: Dictionary = d.get("slots", {})
	for k in sd.keys():
		r.slots[k] = int(sd[k])
	r.chest_used = bool(d.get("chest_used", false))
	r.boss_done = bool(d.get("boss_done", false))
	r.doors = d.get("doors", [])
	r.map = FloorMap.normalize(d.get("map", {}))
	r.resolved = bool(d.get("resolved", false))
	r.last_reward = d.get("last_reward", {})
	r.mission = d.get("mission", {})
	for k in ["tier", "floors", "dungeon"]:
		if r.mission.has(k):
			r.mission[k] = int(r.mission[k])
	r.rooms_done = int(d.get("rooms_done", 0))
	r.kills = int(d.get("kills", 0))
	r.stats = d.get("stats", {})
	r.journal = d.get("journal", {})
	r.autopilot = int(d.get("autopilot", 0))
	r.in_combat = String(d.get("in_combat", ""))
	r.room_rng_state = String(d.get("room_rng_state", ""))
	var st := String(d.get("rng_state", ""))
	if st != "":
		r.rng.state = st.to_int()
	else:
		r.rng.randomize()
	return r
