class_name PlatePage
extends RefCounted

# Making a plate. Choosing a dish makes it at once from the first crates that fit, hot ones first. "Parts" is for
# choosing the crates and a splash. It never says which would taste best.

# How a crate would have to be for this dish, whatever else it is.
const FITS_A_PLATE := {"cooked": {"cooked": true, "cut": "", "kg": 2.0}, "raw": {"cooked": false, "cut": "", "kg": 8.0}}
const PART_NAMES := {"tomato": "cooked tomato", "beef": "cooked beef", "chicken": "chicken", "cheese": "cheese", "bread": "bread", "pickle": "pickle"}
const SALAD_TOMATO := "whole raw creek tomato"


# On the pass, for someone with free hands.
static func dish_row(view: Dictionary, dish: String) -> Dictionary:
	var missing := _missing(view, dish)
	var buttons := []
	if missing.is_empty():
		buttons.append({"text": "Parts", "icon": "parts", "do": {"open": make.bind(dish)}})
		buttons.push_front({"text": "Make it", "icon": dish, "do": _plate_up(dish, first_crates(view, dish))})
	return {
		"key": dish, "name": dish.capitalize(), "label": ("Make a %s" if missing.is_empty() else "Can't make %s yet") % dish, "group": "dishes", "makes": true,
		"detail": Kitchen.DISH_TAKES[dish] if missing.is_empty() else _none_of(missing), "buttons": buttons,
	}


# picks is {which part: the crate I chose for it}. splash is a pickle crate, or 0 for none.
static func make(view: Dictionary, me: String, dish: String, picks := {}, splash := 0) -> Dictionary:
	if not Allowed.now("plate", view) or not view.board.has(dish):
		return {}
	var rows := []
	var crates := []
	var missing := _missing(view, dish)
	for i in _slots(dish).size():
		var choices := _choices(view, dish, i)
		if choices.is_empty():
			continue
		var chosen: Dictionary = choices[maxi(choices.find_custom(func(crate): return crate.id == picks.get(i, 0)), 0)]
		crates.append(chosen.id)
		rows.append(_part_row(i, chosen, choices, view, func(next): return make.bind(dish, picks.merged({i: next}, true), splash)))
	var pickle := _pickle(view, crates)
	var has_splash := splash != 0 and pickle != 0
	if missing.is_empty() and view.players[me].holding == null:
		rows.push_front({"key": "plate", "name": "Make it", "label": "Make the " + dish, "icon": dish, "makes": true, "detail": "It takes a moment, so stay at the pass.", "buttons": [{"text": "Make it", "icon": dish, "do": _plate_up(dish, crates, pickle if has_splash else 0)}]})
		rows.append(_splash_row(pickle, has_splash, make.bind(dish, picks, 0 if has_splash else pickle)))
	return {"title": "Make a " + dish, "lines": [] if missing.is_empty() else [_none_of(missing)], "rows": rows}


static func _plate_up(dish: String, crates: Array, splash := 0) -> Dictionary:
	var args := {"dish": dish, "crates": crates}
	if splash != 0:
		# args.splash would make the key a StringName, which can't be sent.
		args["splash"] = splash
	return {"ask": "plate", "args": args, "still": can_make.bind(args)}


static func can_make(view: Dictionary, me: String, args: Dictionary) -> bool:
	if not Allowed.now("plate", view) or view.players[me].holding != null or not view.board.has(args.dish):
		return false
	var ids: Array = args.crates + ([args.splash] if args.has("splash") else [])
	return ids.all(func(id): return view.crates.has(id) and view.crates[id].where == "shelf" and view.crates[id].portions >= ids.count(id))


# The crates it would start with, or [] if something's missing.
static func first_crates(view: Dictionary, dish: String) -> Array:
	if not _missing(view, dish).is_empty():
		return []
	return range(_slots(dish).size()).map(func(i): return _choices(view, dish, i)[0].id)


# The kinds that can go in each place: [["beef"], ["bread"], ["tomato", "pickle"]].
static func _slots(dish: String) -> Array:
	var out := []
	for kinds in Food.DISH_PARTS[dish]:
		for i in kinds.size():
			if out.size() <= i:
				out.append([])
			if not out[i].has(kinds[i]):
				out[i].append(kinds[i])
	return out


# One of each that anyone could tell apart, hot ones first.
static func _choices(view: Dictionary, dish: String, slot: int) -> Array:
	var slots := _slots(dish)
	var fits := func(crate: Dictionary) -> bool:
		if not slots[slot].has(crate.kind):
			return false
		var parts := slots.map(func(kinds): return {"kind": kinds[0]}.merged(FITS_A_PLATE.raw if dish == "salad" else FITS_A_PLATE.cooked))
		parts[slot] = crate
		return Food.plate_matches(dish, parts, null)
	var found := []
	var seen := []
	for crate in CratesPage.crates_at(view, "shelf").filter(fits):
		var same := [FoodWords.looks(crate, view.now), FoodWords.taste(crate)]
		if not seen.has(same):
			seen.append(same)
			found.append(crate)
	return found.filter(func(crate): return Carry.is_hot(crate, view.now)) + found.filter(func(crate): return not Carry.is_hot(crate, view.now))


static func _none_of(missing: Array) -> String:
	return "No %s on the shelves." % " or ".join(missing)


static func _missing(view: Dictionary, dish: String) -> Array:
	var out := []
	var slots := _slots(dish)
	for i in slots.size():
		if _choices(view, dish, i).is_empty():
			out.append_array(slots[i].map(func(kind): return SALAD_TOMATO if dish == "salad" and kind == "tomato" else PART_NAMES[kind]))
	return out


# A crate with a portion to spare for a splash, or 0.
static func _pickle(view: Dictionary, on_the_plate: Array) -> int:
	for crate in CratesPage.crates_at(view, "shelf"):
		if crate.kind == "pickle" and crate.portions > on_the_plate.count(crate.id):
			return crate.id
	return 0


static func _part_row(slot: int, crate: Dictionary, choices: Array, view: Dictionary, with: Callable) -> Dictionary:
	var buttons := [{"text": "Taste", "icon": "taste", "do": {"note": FoodWords.taste(crate)}}]
	var detail := FoodWords.how_much(crate)
	if choices.size() > 1:
		var next: Dictionary = choices[(choices.find(crate) + 1) % choices.size()]
		buttons.push_front({"text": "Swap", "icon": "swap", "do": {"open": with.call(next.id)}})
		detail += " Or there's %s." % FoodWords.looks(next, view.now)
	return {"key": "part:%d" % slot, "name": FoodWords.sentence(FoodWords.looks(crate, view.now)).trim_suffix("."), "detail": detail, "buttons": buttons}


static func _splash_row(pickle: int, has_splash: bool, other_way: Callable) -> Dictionary:
	var out := {"key": "splash", "name": "With a splash of pickle" if has_splash else "No pickle", "detail": "A splash sharpens up any plate.", "buttons": []}
	out.label = "Leave the pickle off" if has_splash else "Add some pickle"
	out.is_on = has_splash
	if pickle == 0:
		out.merge({"detail": "None on the shelves.", "label": "No pickle left"}, true)
	else:
		out.buttons = [{"text": "Leave it off" if has_splash else "Add a splash", "icon": "pickle", "do": {"open": other_way}}]
	return out
