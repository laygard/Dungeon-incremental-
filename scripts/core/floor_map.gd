class_name FloorMap
extends RefCounted
## Begehbare Etage (Draufsicht): Räume auf einem Raster, verbunden durch Gänge.
## Hauptweg Start → … → Wächter (Kampf/Boss) → Treppe. Seitenräume hängen am Hauptweg.
## Ein nicht besiegter Kampfraum blockiert den Durchgang – die Treppe ist immer bewacht.
## Alles als Dictionary, damit es direkt im Run-Speicherstand landet.

const COLS := 6
const ROWS := 3
const BLOCKING := ["fight", "elite", "boss"]
## Levelgrößen: Raster, Länge des Hauptwegs, Zahl der Seitenräume → ca. 8 / 11 / 14 Räume
const SIZES := [
	{"cols": 6, "rows": 3, "path": [5, 6], "side": [2, 3]},
	{"cols": 7, "rows": 3, "path": [6, 7], "side": [3, 4]},
	{"cols": 8, "rows": 4, "path": [7, 8], "side": [4, 6]},
	{"cols": 9, "rows": 5, "path": [9, 11], "side": [6, 8]},
]

## Ungefähre Raumzahl je Level einer Größe (für das Auftragsbrett).
## Raum-Stile: 0 Gruft, 1 Moos, 2 Teppich, 3 Gebeine, 4 Pfützen, 5 Bibliothek, 6 Ritual
const LOOKS := 7

static func rooms_for(size_i: int) -> int:
	var sz: Dictionary = SIZES[clampi(size_i, 0, SIZES.size() - 1)]
	return int(round((sz["path"][0] + sz["path"][1] + sz["side"][0] + sz["side"][1]) / 2.0))

## m = {"rooms": [{x, y, t, done, seen}], "links": [[a, b], ...], "pos": int, "cols", "rows"}
static func generate(rng: RandomNumberGenerator, boss: bool, weights: Dictionary, size_i := 0) -> Dictionary:
	var sz: Dictionary = SIZES[clampi(size_i, 0, SIZES.size() - 1)]
	var cols: int = sz["cols"]
	var rows: int = sz["rows"]
	# 1) Hauptweg als Zufallslauf von links nach rechts
	var path: Array = []
	var cur := Vector2i(0, rng.randi_range(0, rows - 1))
	path.append(cur)
	var target_len := 5 if boss else rng.randi_range(int(sz["path"][0]), int(sz["path"][1]))
	while path.size() < target_len and cur.x < cols - 1:
		var opts: Array = [Vector2i(1, 0), Vector2i(1, 0)]
		for dv in [Vector2i(0, -1), Vector2i(0, 1)]:
			var n: Vector2i = cur + dv
			if n.y >= 0 and n.y < rows and not path.has(n) and path.size() > 1:
				opts.append(dv)
		var step: Vector2i = opts[rng.randi() % opts.size()]
		cur = cur + step
		path.append(cur)
	var rooms: Array = []
	var links: Array = []
	var idx := {}
	for i in path.size():
		var c: Vector2i = path[i]
		var t := "empty"
		if i == 0:
			t = "start"
		elif i == path.size() - 1:
			t = "stairs"
		elif i == path.size() - 2:
			t = "boss" if boss else "fight"
		# Inhalt bleibt verborgen, bis man den Raum betritt – nur Treppe und Wächter sieht man von weitem
		rooms.append({"x": c.x, "y": c.y, "t": t, "done": i == 0, "seen": i <= 1,
			"known": i == 0 or i >= path.size() - 2, "look": 0 if i == 0 else rng.randi() % LOOKS})
		idx[c] = i
		if i > 0:
			links.append([i - 1, i])
	# 2) Seitenräume an freien Nachbarfeldern des Hauptwegs (nicht an Wächter/Treppe)
	var side_n := 1 if boss else rng.randi_range(int(sz["side"][0]), int(sz["side"][1]))
	var types := _pick_types(rng, weights, side_n, boss)
	var tries := 0
	while types.size() > 0 and tries < 60:
		tries += 1
		var host := rng.randi_range(0, path.size() - 3)
		var hc: Vector2i = path[host]
		var dirs: Array = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
		var dv: Vector2i = dirs[rng.randi() % 4]
		var nc: Vector2i = hc + dv
		if nc.x < 0 or nc.x >= cols or nc.y < 0 or nc.y >= rows or idx.has(nc):
			continue
		var t: String = types.pop_back()
		rooms.append({"x": nc.x, "y": nc.y, "t": t, "done": false, "seen": host == 0, "known": false, "look": rng.randi() % LOOKS})
		idx[nc] = rooms.size() - 1
		links.append([host, rooms.size() - 1])
	# Leere Gangräume auf dem Hauptweg: ab und zu ein Häufchen Münzen
	for i in range(1, path.size() - 2):
		if rooms[i]["t"] == "empty" and rng.randf() < 0.35:
			rooms[i]["t"] = "coins"
	return {"rooms": rooms, "links": links, "pos": 0, "cols": cols, "rows": rows, "npc": ""}

static func _pick_types(rng: RandomNumberGenerator, weights: Dictionary, n: int, boss: bool) -> Array:
	if boss:
		return ["shrine"]
	var out: Array = []
	while out.size() < n:
		var total := 0.0
		var uniq := out.size() < weights.size()     # erst jede Art einmal, dann Wiederholungen
		for k in weights.keys():
			if not uniq or not out.has(k):
				total += float(weights[k])
		if total <= 0.0:
			break
		var r := rng.randf() * total
		for k in weights.keys():
			if uniq and out.has(k):
				continue
			r -= float(weights[k])
			if r <= 0.0:
				out.append(k)
				break
	return out

## JSON lädt Zahlen als float zurück → wieder in ints wandeln.
static func normalize(m: Dictionary) -> Dictionary:
	if m.is_empty():
		return m
	for r in m["rooms"]:
		r["x"] = int(r["x"])
		r["y"] = int(r["y"])
		r["done"] = bool(r["done"])
		r["seen"] = bool(r["seen"])
		r["known"] = bool(r.get("known", true))
		r["look"] = int(r.get("look", (int(r["x"]) * 7 + int(r["y"]) * 3) % LOOKS))
	var links: Array = []
	for l in m["links"]:
		links.append([int(l[0]), int(l[1])])
	m["links"] = links
	m["pos"] = int(m["pos"])
	m["cols"] = int(m.get("cols", COLS))
	m["rows"] = int(m.get("rows", ROWS))
	m["npc"] = String(m.get("npc", ""))
	return m

static func neighbors(m: Dictionary, i: int) -> Array:
	var out: Array = []
	for l in m["links"]:
		if l[0] == i:
			out.append(l[1])
		elif l[1] == i:
			out.append(l[0])
	return out

static func blocks(room: Dictionary) -> bool:
	return BLOCKING.has(room["t"]) and not room["done"]

## Kürzester Weg (Raumindizes, inkl. Start und Ziel) – durch unbesiegte Kampfräume
## darf man nicht hindurch, nur hinein. Leeres Array = kein Weg.
static func find_path(m: Dictionary, from: int, to: int) -> Array:
	if from == to:
		return [from]
	var prev := {from: -1}
	var queue: Array = [from]
	while queue.size() > 0:
		var c: int = queue.pop_front()
		if c != from and blocks(m["rooms"][c]):
			continue
		for n in neighbors(m, c):
			if prev.has(n) or not m["rooms"][n]["seen"]:
				continue
			prev[n] = c
			if n == to:
				var p: Array = [to]
				var k: int = c
				while k != -1:
					p.push_front(k)
					k = prev[k]
				return p
			queue.append(n)
	return []

## Raum betreten: sichtbar machen, Nachbarn aufdecken.
static func enter(m: Dictionary, i: int) -> void:
	m["pos"] = i
	m["rooms"][i]["seen"] = true
	m["rooms"][i]["known"] = true
	for n in neighbors(m, i):
		m["rooms"][n]["seen"] = true

static func cell_of(m: Dictionary, i: int) -> Vector2i:
	return Vector2i(m["rooms"][i]["x"], m["rooms"][i]["y"])

static func room_at(m: Dictionary, c: Vector2i) -> int:
	for i in m["rooms"].size():
		if m["rooms"][i]["x"] == c.x and m["rooms"][i]["y"] == c.y:
			return i
	return -1
