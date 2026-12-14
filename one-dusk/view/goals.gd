class_name Goals
extends RefCounted

# One thing worth doing right now, for the screen: {who, text, ask, args, station}.
# It looks at my hands, then my own job, then the pass, then everyone else's jobs. who says whose job it is.
# ask and args are a request that would start it, so a test can check it's really possible. ask is "" if it's only talk.
# station is where to do it, or "" if it could be anywhere. It never says which choice is the best one.

const JOBS := {
	"grower": "Grower", "cook": "Cook", "fire": "Fire", "builder": "Builder", "yard_boss": "Yard Boss",
}
const HELPING := {
	"grower": "Helping the Grower", "cook": "Helping the Cook", "fire": "Helping with the fires",
	"builder": "Helping the Builder", "yard_boss": "Helping the Yard Boss",
}
const EVERYONE := "Everyone"
const IN_HAND := "In your hands"
const FIRES_IN_HAND := 2
const ENOUGH_BENCHES := 3
# While timed work is going on.
const BUSY := {
	"chop": "Stay at the board till they're chopped.", "plate": "Stay at the pass till it's plated.",
	"build": "Stay there till it's built.", "patch": "Stay there till the board's fixed.",
}
const READY := "Nothing left to set up. Press Enter when you're ready for dusk."
# Where each request is made. The rest depends on what it's about.
const PLACES := {
	"set_board": "pass", "plate": "pass", "take_plate": "pass", "leave_plate": "pass", "set_sign": "sign", "put": "shelves",
	"open_crock": "shelves", "chop": "chopping_board", "lay_fire": "wood", "build": Stations.BUILD_AREA, "answer_radio": "radio",
}


# mine is what only this PC knows. See Hands.mine().
static func goal(view: Dictionary, me: String, mine := {}) -> Dictionary:
	if not view.players.has(me):
		return {}
	var out := _choose(view, me, mine)
	out.station = _where(out, view)
	return out


static func _choose(view: Dictionary, me: String, mine: Dictionary) -> Dictionary:
	if view.over:
		return _goal(EVERYONE, "That's practice done." if view.phase == "practice" else "That's the evening done. Have a yarn about how it went.")
	if mine.get("busy", "") != "":
		return _goal(IN_HAND, BUSY[mine.busy])
	var jobs := Array(view.players[me].badge.split("+")).filter(func(job): return JOBS.has(job))
	if view.phase == "pause":
		return _plan(view, me, jobs)
	var ticket: Variant = YardWords.find(view.yard.diners, mine.get("ticket", 0))
	if view.players[me].holding != null:
		return _hands(view, me, ticket)
	if ticket != null:
		var for_them := _ticket(view, ticket)
		if not for_them.is_empty():
			return for_them
	for job in jobs:
		var todo := _job(job, view)
		if not todo.is_empty():
			return todo.merged({"who": JOBS[job]})
	var plates := _plates(view, mine.get("taken", []))
	if not plates.is_empty():
		return plates
	var helping := _others(jobs).map(func(job): return _job(job, view).merged({"who": HELPING[job]})).filter(func(todo): return todo.has("ask"))
	for todo in helping.filter(func(one): return not one.is_for_later) + helping:
		return todo
	if not ReadyNote.deed(view, me).is_empty():
		return _goal(EVERYONE, READY, "ready", {"phase": view.phase})
	if not CratesPage.crates_at(view, "shelf").is_empty():
		return _goal(HELPING.cook, "Taste what's on the shelves, and tell the others what you think.", "", {}, "shelves")
	return _goal(EVERYONE, "Ask who could use a hand.")


static func _goal(who: String, text: String, ask := "", args := {}, station := "") -> Dictionary:
	return {"who": who, "text": text, "ask": ask, "args": args, "station": station}


static func _where(goal: Dictionary, view: Dictionary) -> String:
	if goal.get("station", "") != "":
		return goal.station
	match goal.ask:
		"pick":
			return goal.args.bed
		"load_pot", "pull_pot", "stir":
			return goal.args.pot + "_pot"
		"light", "feed":
			return goal.args.pot + "_fire"
		"park", "patch":
			return Stations.VEHICLE + str(goal.args.vehicle)
		"take_order", "serve":
			return Stations.VEHICLE + str(YardWords.find(view.yard.diners, goal.args.diner).vehicle)
		"take":
			var where: String = view.crates[goal.args.crate].where
			return {"shelf": "shelves", "road": "drop"}.get(where, Stations.CRATE + str(goal.args.crate))
	return PLACES.get(goal.ask, "")


# is_for_later is for what only helps later on. Helpers do everything else first.
static func _todo(text: String, ask: String, args := {}, is_for_later := false) -> Dictionary:
	return {"text": text, "ask": ask, "args": args, "is_for_later": is_for_later}


# Starting after my own, so people with nothing to do spread out.
static func _others(jobs: Array) -> Array:
	var all := JOBS.keys()
	var after: int = 0 if jobs.is_empty() else all.find(jobs[0]) + 1
	return (all.slice(after) + all.slice(0, after)).filter(func(job): return not jobs.has(job))


static func _plan(view: Dictionary, me: String, jobs: Array) -> Dictionary:
	if view.players[me].ready:
		return _goal(EVERYONE, "You're ready. Talk over the plan while the others finish.")
	if jobs.has("cook"):
		return _goal(JOBS.cook, "Choose tonight's two dishes at the pass, then press Enter when you're ready.", "set_board", {"dishes": view.board})
	if jobs.has("yard_boss") and view.yard.sign.line == "":
		return _goal(JOBS.yard_boss, "Choose what the Sign says tonight, then press Enter when you're ready.", "set_sign", {"line": Yard.SIGN_LINES.keys()[0]})
	return _goal(EVERYONE, "Talk over the plan, then press Enter when you're ready.", "ready", {"phase": view.phase})


static func _job(job: String, view: Dictionary) -> Dictionary:
	match job:
		"grower":
			return _grower(view)
		"cook":
			return _cook(view)
		"fire":
			return _fire(view)
		"builder":
			return _builder(view)
	return _yard_boss(view)


# What to do with what I'm carrying.

# ticket is the diner whose order I'm doing, or null.
static func _hands(view: Dictionary, me: String, ticket: Variant) -> Dictionary:
	var crate: Variant = FoodWords.held_crate(view, me)
	if crate == null:
		if ticket != null:
			return _goal(IN_HAND, "Take that plate to %s." % YardWords.who(ticket, view), "serve", {"diner": ticket.id})
		if Allowed.now("serve", view) and not view.yard.orders.is_empty():
			return _goal(IN_HAND, "Take that plate to someone who's ordered.", "serve", {"diner": view.yard.orders[0]})
		return _goal(IN_HAND, "Leave that plate on the pass.", "leave_plate")
	var pot: String = Kitchen.POT_FOR.get(crate.kind, "")
	if pot == "" or crate.cooked or not _goes_in_a_pot(view, crate):
		return _goal(IN_HAND, "Put the %s on the shelves." % FoodWords.name_of(crate), "put", {"spot": "shelf"})
	if ChopPage.can_chop(view, me):
		return _goal(IN_HAND, "Take those tomatoes to the chopping board.", "chop", {"style": Food.CUTS[0]})
	if view.pots[pot].crate == null:
		return _goal(IN_HAND, "Put the %s in the %s pot." % [FoodWords.name_of(crate), pot], "load_pot", {"pot": pot})
	return _goal(IN_HAND, "Put the %s on the shelves, ready for when the pot's free." % FoodWords.name_of(crate), "put", {"spot": "shelf"})


# {} if there's nothing to make it from yet.
static func _ticket(view: Dictionary, ticket: Dictionary) -> Dictionary:
	var who := YardWords.who(ticket, view)
	var on_the_pass := _on_the_pass(view)
	if not on_the_pass.is_empty():
		return _goal(IN_HAND, "Take a plate from the pass, or make one, for %s." % who, "take_plate", {"plate": on_the_pass[0].id})
	var plate := _something_to_make(view)
	return {} if plate.is_empty() else _goal(IN_HAND, "Make a plate for %s at the pass." % who, "plate", plate)


# The pass, which is everyone's once the orders come in.
# taken is the orders that others are on already.
static func _plates(view: Dictionary, taken: Array) -> Dictionary:
	if not Allowed.now("serve", view) or view.yard.orders.is_empty():
		return {}
	var on_the_pass := _on_the_pass(view)
	if not on_the_pass.is_empty():
		return _goal(EVERYONE, "Take a plate from the pass to someone who's ordered.", "take_plate", {"plate": on_the_pass[0].id})
	if view.plates.size() >= view.yard.orders.size() or view.yard.orders.all(func(id): return taken.has(id)):
		return {}
	var plate := _something_to_make(view)
	return {} if plate.is_empty() else _goal(EVERYONE, "Someone's hungry. Pick up a ticket at the pass.", "plate", plate)


static func _on_the_pass(view: Dictionary) -> Array:
	return view.plates.values().filter(func(plate): return plate.where == "pass")


# What to ask for to make the first dish there's food for, or {}.
static func _something_to_make(view: Dictionary) -> Dictionary:
	for dish in view.board:
		var crates := PlatePage.first_crates(view, dish)
		if not crates.is_empty():
			return {"dish": dish, "crates": crates}
	return {}


# Each job, most pressing first. {} if there's nothing to do for it.

static func _grower(view: Dictionary) -> Dictionary:
	for dish in view.board:
		if _has_tomatoes_for(view, dish):
			continue
		for bed in (["creek"] if dish == "salad" else ["hill", "creek"]):
			if view.beds[bed].crates > 0:
				return _todo("Pick %stomatoes for tonight's %s." % ["creek " if dish == "salad" else "", dish], "pick", {"bed": bed})
	if view.day >= Tuning.PICKLE_CROCK_DAY and view.crock.crates > 0:
		return _todo("Open the pickle crock at the shelves.", "open_crock")
	for crate in _for_the_pot(view, "tomato"):
		if crate.cut == "" and crate.where == "shelf":
			return _todo("Chop the tomatoes that are on the shelves.", "take", {"crate": crate.id})
	return {}


static func _cook(view: Dictionary) -> Dictionary:
	var pot: Dictionary = view.pots.sauce
	if pot.says == Lines.CATCHING:
		return _todo("The sauce is catching. Give it a stir.", "stir", {"pot": "sauce"})
	if pot.says == Lines.BOILED_DOWN and pot.fire.heat != "" and not pot.lid:
		return _todo("The sauce has boiled right down. Take it out, or put the lid on.", "pull_pot", {"pot": "sauce"})
	if pot.crate != null:
		return {}
	var tomatoes := _for_the_pot(view, "tomato")
	tomatoes.sort_custom(func(a, b): return a.cut != "" and b.cut == "")
	return {} if tomatoes.is_empty() else _todo("Get some tomatoes into the sauce pot.", "take", {"crate": tomatoes[0].id})


static func _fire(view: Dictionary) -> Dictionary:
	for name in ["meat", "sauce"]:
		var pot: Dictionary = view.pots[name]
		if pot.crate != null and pot.fire.heat == "":
			if not view.rack.is_empty():
				return _todo("Light a fire under the %s pot." % name, "light", {"pot": name, "fire": view.rack[0].id})
			for log in Kitchen.LOG_HEAT:
				if view.wood[log] > 0:
					return _todo("Light a fire under the %s pot." % name, "feed", {"pot": name, "log": log})
	var meat: Dictionary = view.pots.meat
	if meat.says == Lines.SMOKY_ENOUGH and meat.fire.heat == "smoke" and not meat.lid:
		return _todo("The beef's smoky enough. Take it out, or put the lid on.", "pull_pot", {"pot": "meat"})
	if meat.crate == null:
		for crate in _for_the_pot(view, "beef"):
			return _todo("Get the beef into the meat pot.", "take", {"crate": crate.id})
	for name in ["meat", "sauce"]:
		var pot: Dictionary = view.pots[name]
		if pot.crate != null and FireWords.is_nearly_out(pot.fire):
			for log in Kitchen.LOG_HEAT:
				if view.wood[log] > 0:
					return _todo("The %s fire's nearly out. Put a log on." % name, "feed", {"pot": name, "log": log})
	if view.rack.size() < FIRES_IN_HAND:
		for heat in Tuning.LAID_FIRE_WOOD:
			if FireWords.has_wood(view, heat):
				return _todo("Lay a fire at the wood pile, ready for later.", "lay_fire", {"logs": FireWords.logs_for(heat), "label": ""}, true)
	return {}


static func _builder(view: Dictionary) -> Dictionary:
	for vehicle in view.yard.vehicles:
		if vehicle.loose and vehicle.square > 0:
			# E sees to them first.
			for diner in YardWords.together(vehicle.id, view):
				if StationWords.is_waiting(diner) and not StationWords.is_in(diner, view):
					return _todo("Take their order, then fix the loose board on the %s." % vehicle.kind, "take_order", {"diner": diner.id})
			return _todo("Fix the loose tray board on the %s." % vehicle.kind, "patch", {"vehicle": vehicle.id})
	for where in ["road", "ground"]:
		for crate in CratesPage.crates_at(view, where):
			var from := "by the road" if where == "road" else "on the ground"
			return _todo("Carry the food %s to the shelves." % from, "take", {"crate": crate.id})
	if view.wood.planks >= Tuning.BENCH_PLANKS and Building.benches(view) < ENOUGH_BENCHES:
		return _todo("Build a bench out the front, so people can sit.", "build", {"what": "bench", "cell": _bench_spot(view)}, true)
	return {}


static func _yard_boss(view: Dictionary) -> Dictionary:
	if view.phase == "prep" and view.forecast.heard_by == "":
		return _todo("Answer the radio. There's news about tonight.", "answer_radio")
	for vehicle in view.yard.vehicles:
		var square := PlaceSpots.first_gap(vehicle, view.yard)
		if vehicle.square == 0 and square > 0:
			return _todo("There's a %s on the road. Find it a park." % vehicle.kind, "park", {"vehicle": vehicle.id, "square": square})
	for diner in view.yard.diners:
		if StationWords.is_waiting(diner) and not StationWords.is_in(diner, view):
			return _todo("Someone hasn't ordered yet. Go and ask them.", "take_order", {"diner": diner.id})
	return {}


# Tomatoes.

# Two crates of sauce if both dishes could use it.
static func _has_tomatoes_for(view: Dictionary, dish: String) -> bool:
	if dish == "salad":
		return view.crates.values().any(_suits_a_salad)
	var sauces: int = view.crates.values().filter(func(crate): return crate.kind == "tomato" and _goes_in_a_pot(view, crate)).size()
	return sauces > view.board.filter(func(other): return other != "salad").find(dish)


static func _suits_a_salad(crate: Dictionary) -> bool:
	return Food.plate_matches("salad", [crate, {"kind": "pickle"}, {"kind": "bread"}], null)


# Does tonight use it cooked? The only crate that would do for a salad is left alone.
static func _goes_in_a_pot(view: Dictionary, crate: Dictionary) -> bool:
	if crate.kind == "beef":
		return view.board.has("roll")
	if view.board.has("salad") and _suits_a_salad(crate):
		return view.crates.values().any(func(other): return other.id < crate.id and _suits_a_salad(other))
	return true


# Raw crates anyone could pick up and take to a pot.
static func _for_the_pot(view: Dictionary, kind: String) -> Array:
	var loose := CratesPage.crates_at(view, "shelf") + CratesPage.crates_at(view, "ground") + CratesPage.crates_at(view, "road")
	return loose.filter(func(crate): return crate.kind == kind and not crate.cooked and _goes_in_a_pot(view, crate))


# The yard.

static func _bench_spot(view: Dictionary) -> Vector2i:
	var area := Layout.BENCH_AREA
	for x in range(area.position.x, area.end.x):
		if not view.builds.any(func(build): return build.cell == Vector2i(x, area.position.y)):
			return Vector2i(x, area.position.y)
	return area.position
