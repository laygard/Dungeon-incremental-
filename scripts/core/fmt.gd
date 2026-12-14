class_name Fmt
extends RefCounted
## Zahlenformatierung für Incremental-Werte (1,5K, 2,3M, …, danach wissenschaftlich).

const SUFFIXES := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]

static func num(v: float) -> String:
	if is_nan(v) or is_inf(v):
		return "∞"
	var neg := v < 0.0
	v = absf(v)
	var s := ""
	if v < 1000.0:
		s = str(int(floor(v)))
	else:
		var tier := int(floor(log(v) / log(1000.0)))
		var scaled := v / pow(1000.0, tier)
		if scaled >= 999.995:
			tier += 1
			scaled /= 1000.0
		if tier < SUFFIXES.size():
			var places := 2 if scaled < 10.0 else (1 if scaled < 100.0 else 0)
			s = _dec(scaled, places) + SUFFIXES[tier]
		else:
			var e := int(floor(log(v) / log(10.0)))
			s = _dec(v / pow(10.0, e), 2) + "e" + str(e)
	return ("-" if neg else "") + s

static func _dec(x: float, places: int) -> String:
	var s := String.num(x, places)
	if TranslationServer.get_locale().begins_with("de"):
		s = s.replace(".", ",")
	return s

static func pct(x: float) -> String:
	return str(roundi(x * 100.0)) + " %"
