class_name RunState
extends RefCounted
## Zustand eines laufenden Dungeon-Runs (Beutel, Gierzähler, Helden-HP …).

var dungeon := 0
var depth := 1
var bag := 0.0
var items: Array = []          # gefundene Waffen – erst sicher, wenn gesichert/geteilt
var greed := 0
var hp := {}                   # hero_id -> aktuelle HP
var slots := {}                # hero_id -> Slot (0/1 vorne, 2/3 hinten)
var chest_used := false
var boss_done := false
var doors: Array = []
var resolved := false          # Raum dieser Etage erledigt → Entscheidung
var last_reward := {}
var rng := RandomNumberGenerator.new()

func greed_mult() -> float:
	return 1.0 + 0.10 * greed

func floors() -> int:
	return int(Defs.DUNGEONS[dungeon]["floors"])

func in_abyss() -> bool:
	return depth > floors()

func is_boss_floor() -> bool:
	return depth == floors()
