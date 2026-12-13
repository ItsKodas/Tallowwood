class_name Food
extends RefCounted

const DISH_PARTS := {
	"parmy": [["cheese", "chicken", "tomato"]],
	"roll": [["beef", "bread", "tomato"], ["beef", "bread", "pickle"]],
	"salad": [["bread", "pickle", "tomato"]],
}
const DISH_PLEASES := {"parmy": ["mild"], "roll": ["smoky", "hearty"], "salad": ["light"]}
const CUTS := ["fine", "chunky"]
const COLD_KIND := {"parmy": "tomato", "roll": "beef"}


static func make(kind: String, bed := "", ripeness := 1) -> Dictionary:
	var points: Array
	var kg: float
	if kind == "tomato":
		var r := clampi(ripeness, Tuning.RIPENESS_MIN, Tuning.RIPENESS_MAX) - 1
		kg = Tuning.TOMATO_KG[bed]
		points = [Tuning.TOMATO_SWEET[r], Tuning.TOMATO_SHARP[r], Tuning.TOMATO_SAVOURY, 0.0, 0.0]
	else:
		kg = Tuning.STOCK_KG[kind]
		points = Tuning.STOCK_POINTS[kind]
	var by: Array[String] = []
	var crate := {
		"id": 0, "kind": kind, "bed": bed, "cut": "", "kg": kg, "portions": Tuning.CRATE_PORTIONS,
		"smoke_bitter": 0.0, "cooked": false, "hot_until": 0.0, "good_until_day": 0, "by": by,
	}
	for i in Tuning.TASTES.size():
		crate[Tuning.TASTES[i]] = points[i]
	return crate


static func cook(crate: Dictionary, fire: String, seconds: float, lidded := false, stirred := true) -> Dictionary:
	var out := crate.duplicate(true)
	out.cooked = true
	if lidded:
		return out
	if out.cut == "fine":
		seconds *= Tuning.FINE_COOKS_TIMES
	var boiled := minf(seconds / Tuning.FIRE_SECONDS_PER_KG[fire], maxf(out.kg - Tuning.MIN_KG, 0.0))
	out.kg -= boiled
	out.sharp = maxf(out.sharp - boiled * Tuning.SHARP_LOST_PER_KG, 0.0)
	if fire == "flame" and not stirred:
		var burnt := minf(seconds / Tuning.BURN_SECONDS, out.sweet)
		out.sweet -= burnt
		out.bitter += burnt
	elif fire == "smoke" and out.kind != "tomato":  # Tomatoes are too wet to take it (R47).
		var smoked := seconds / Tuning.SMOKE_BITTER_SECONDS
		out.bitter += smoked
		out.smoke_bitter += smoked
	return out


static func stays_hot_for(crate: Dictionary) -> float:
	return Tuning.CHUNKY_HOT_SECONDS if crate.cut == "chunky" else Tuning.HOT_SECONDS


static func strength(crate: Dictionary) -> Dictionary:
	var out := {}
	for taste in Tuning.TASTES:
		out[taste] = crate[taste] / crate.kg
	out["smoke_bitter"] = crate.smoke_bitter / crate.kg
	out["burnt"] = out.bitter - out.smoke_bitter
	return out


static func judge(dish: String, parts: Array, splash: Variant, want: String, now: float) -> Dictionary:
	if not plate_matches(dish, parts, splash):
		return _verdict("refused")
	var taste := plate_strength(parts, splash)
	if _want_refuses(want, taste):
		return _verdict("refused")
	var flaw := _flaw(dish, parts, taste, now)
	if flaw != "":
		return _verdict("flawed", flaw)
	return _verdict("hit" if _pleases(dish, want, taste) else "miss")


static func words(crate: Dictionary) -> String:
	return strength_words(strength(crate))


static func strength_words(s: Dictionary) -> String:
	var said: Array[String] = []
	var order := Tuning.TASTES.duplicate()
	order.sort_custom(func(a, b): return s[a] > s[b] or (s[a] == s[b] and Tuning.TASTES.find(a) < Tuning.TASTES.find(b)))
	for taste in order:
		var level := _level_word(s[taste])
		if level != "":
			said.append("%s %s" % [level, taste])
		elif taste == "bitter" and _reaches(s.bitter, Tuning.BITTER_PRESENT):
			said.append("a hint of bitter")
	return ", ".join(said)


# Smoky enough to please a smoky diner.
static func is_smoky(crate: Dictionary) -> bool:
	return _reaches(strength(crate).smoke_bitter, Tuning.SMOKY_BITTER)


static func _reaches(value: float, threshold: float) -> bool:
	return value >= threshold - Tuning.TOLERANCE


static func _exceeds(value: float, threshold: float) -> bool:
	return value > threshold + Tuning.TOLERANCE


static func _level_word(value: float) -> String:
	if _reaches(value, Tuning.WORD_VERY):
		return "very"
	if _reaches(value, Tuning.WORD_QUITE):
		return "quite"
	if _reaches(value, Tuning.WORD_A_BIT):
		return "a bit"
	return ""


static func _verdict(result: String, flaw := "") -> Dictionary:
	var pay: int = {"hit": Tuning.PAY_HIT, "refused": Tuning.PAY_REFUSED}.get(result, Tuning.PAY_MISS)
	return {"result": result, "flaw": flaw, "pay": pay}


static func plate_matches(dish: String, parts: Array, splash: Variant) -> bool:
	if splash != null and splash.kind != "pickle":
		return false
	var kinds := parts.map(func(p): return p.kind)
	kinds.sort()
	if not DISH_PARTS.get(dish, []).has(kinds):
		return false
	return parts.all(func(p): return _part_fits(dish, p))


static func _part_fits(dish: String, part: Dictionary) -> bool:
	if part.kind == "beef":
		return part.cooked
	if part.kind != "tomato":
		return true
	if dish == "salad":
		return not part.cooked and part.cut == "" and _reaches(part.kg, Tuning.LIGHT_JUICY_KG)
	return part.cooked


static func plate_strength(parts: Array, splash: Variant) -> Dictionary:
	var best := {}
	var crates := parts.duplicate()
	if splash != null:
		crates.append(splash)
	for crate in crates:
		var s := strength(crate)
		for key in s:
			best[key] = maxf(best.get(key, 0.0), s[key])
	return best


static func _want_refuses(want: String, taste: Dictionary) -> bool:
	var bitter: bool = _reaches(taste.bitter, Tuning.BITTER_PRESENT)
	if want == "mild":
		return bitter
	if want == "light":
		return bitter or _reaches(taste.rich, Tuning.LIGHT_REFUSES_RICH)
	return false


static func _flaw(dish: String, parts: Array, taste: Dictionary, now: float) -> String:
	if COLD_KIND.has(dish):
		for part in parts:
			if part.kind == COLD_KIND[dish] and now > part.hot_until:
				return "cold"
	if _reaches(taste.rich, Tuning.HEAVY_RICH) and not _reaches(taste.sharp, taste.rich * Tuning.HEAVY_SHARP_FRACTION):
		return "heavy"
	if _reaches(taste.bitter, Tuning.HARSH_BITTER) and not _reaches(taste.sweet, taste.bitter * Tuning.HARSH_SWEET_FACTOR):
		return "harsh"
	var strongest := 0.0
	for name in Tuning.TASTES:
		strongest = maxf(strongest, taste[name])
	if not _reaches(strongest, Tuning.WATERY_BELOW):
		return "watery"
	return ""


static func _pleases(dish: String, want: String, taste: Dictionary) -> bool:
	if not DISH_PLEASES[dish].has(want):
		return false
	var bitter: bool = _reaches(taste.bitter, Tuning.BITTER_PRESENT)
	match want:
		"smoky":
			return _reaches(taste.smoke_bitter, Tuning.SMOKY_BITTER)
		"hearty":
			return not bitter and _reaches(taste.savoury, Tuning.HEARTY_SAVOURY) and _reaches(taste.rich, Tuning.HEARTY_RICH)
		"mild":
			return _reaches(taste.sweet, Tuning.MILD_SWEET) and _reaches(taste.rich, Tuning.MILD_RICH) and not _reaches(taste.savoury, Tuning.MILD_SAVOURY_UNDER)
		"light":
			var most := 0.0
			for name in Tuning.TASTES:
				most = maxf(most, taste[name])
			return _reaches(taste.sharp, Tuning.LIGHT_SHARP) and not _exceeds(most, Tuning.LIGHT_MAX_TASTE)
	return false
