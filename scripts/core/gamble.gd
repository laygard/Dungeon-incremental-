class_name Gamble
extends RefCounted
## Glücksspiel-Minispiele (thematisch als Dungeon-Rituale, kein Casino-Look).

const DICE_PAYOUT := 2.0
const CHEST_VALUES := [3.0, 1.5, 0.0]

## Würfelwert mit gezinkten Würfeln: Ergebnisse unter min_face zählen als min_face.
static func roll_die(rng: RandomNumberGenerator, min_face := 1) -> int:
	return maxi(rng.randi_range(1, 6), min_face)

## Exakte Gewinnchance beim Goblin-Würfeln (2W6 gegen 2W6, Goblin gewinnt Gleichstand).
static func dice_win_chance(min_face := 1) -> float:
	var wins := 0
	for a in range(1, 7):
		for b in range(1, 7):
			var p := maxi(a, min_face) + maxi(b, min_face)
			for c in range(1, 7):
				for d in range(1, 7):
					if p > c + d:
						wins += 1
	return float(wins) / 1296.0

static func chest_layout(rng: RandomNumberGenerator) -> Array:
	var arr: Array = CHEST_VALUES.duplicate()
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
	return arr
