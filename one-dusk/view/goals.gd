class_name Goals
extends RefCounted

# One thing worth doing right now, for the screen: {who, text, ask, args, station}.
# It looks at my hands, then my own job, then the pass, then what anyone can help with. who says whose job it is, and so
# do the words if it isn't mine. Helpers only get work with no choice in it, and only once it's been waiting a while. What
# to pick, chop, cook, warm up, burn or build is for whoever has that job, unless nobody here does.
# ask and args are a request that would start it, so a test can check it's really possible. ask is "" if it's only talk.
# station is where to do it, or "" if it could be anywhere. It never says which choice is the best one.

const JOBS := {
	"grower": "Grower", "cook": "Cook", "fire": "Fire", "builder": "Builder", "yard_boss": "Yard Boss",
}
const HELPING := {
	"grower": "Helping the Grower", "cook": "Helping the Cook", "fire": "Helping with the fires",
	"builder": "Helping the Builder", "yard_boss": "Helping the Yard Boss",
}
# When nobody here has that job.
const FILLING_IN := {
	"grower": "Filling in for the Grower", "cook": "Filling in for the Cook", "fire": "Filling in on the fires",
	"builder": "Filling in for the Builder", "yard_boss": "Filling in for the Yard Boss",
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
const READY_MYSELF := "Nothing else for you to set up. Press Enter if you're happy to start."
const STILL_COOKING := "The %s still cooking. Press Enter if you're happy to start."
# Cooked food with less heat left than this wants warming up, and anything in a pot with more is hot enough to take out.
const GOING_COLD_SECONDS := 20.0
# This many orders at once, and it's time to mention the bell.
const MANY_ORDERS := 3
const DISH_FOR := {"tomato": "parmy", "beef": "roll"}
# Where each request is made. The rest depends on what it's about.
const PLACES := {
	"set_board": "pass", "plate": "pass", "take_plate": "pass", "leave_plate": "pass", "set_sign": "sign", "put": "shelves",
	"open_crock": "shelves", "chop": "chopping_board", "lay_fire": "wood", "build": Stations.BUILD_AREA, "answer_radio": "radio", "bell": "pass",
}


# mine is what only this PC knows. See Hands.mine() and GoalMemory.
static func goal(view: Dictionary, me: String, mine := {}) -> Dictionary:
	if not view.players.has(me):
		return {}
	var out := _choose(view, me, mine)
	out.station = _where(out, view)
	return out


# What tells one piece of work from another, such as fixing the board on one truck.
static func key(todo: Dictionary) -> String:
	return "%s %s" % [todo.ask, todo.args]


# The keys of everything that wants doing.
static func waiting(view: Dictionary, mine := {}) -> Array:
	var out := []
	for job in JOBS:
		out.append_array(_job(job, view, mine).map(key))
	return out


static func _choose(view: Dictionary, me: String, mine: Dictionary) -> Dictionary:
	if view.over:
		return _goal(EVERYONE, _thats_it(view, mine))
	if mine.get("busy", "") != "":
		return _goal(IN_HAND, BUSY[mine.busy])
	var jobs := Array(view.players[me].badge.split("+")).filter(func(job): return JOBS.has(job))
	if view.phase == "pause":
		return _plan(view, me, jobs)
	var ticket: Variant = YardWords.find(view.yard.diners, mine.get("ticket", 0))
	if view.players[me].holding != null:
		return _hands(view, me, mine, ticket)
	if ticket != null:
		var for_them := _ticket(view, ticket)
		if not for_them.is_empty():
			return for_them
	for job in jobs:
		for todo in _job(job, view, mine):
			return todo.merged({"who": JOBS[job]})
	var plates := _plates(view, me, mine)
	if not plates.is_empty():
		return plates
	var helping := _helping(view, jobs, mine)
	for todo in helping.filter(func(one): return not one.is_for_later) + helping:
		return todo
	if jobs.has("cook") and _is_waiting_on_the_grower(view):
		return _goal(JOBS.cook, "There's no sauce on yet.")
	if not ReadyNote.deed(view, me).is_empty():
		return _goal(EVERYONE, _ready(view, mine), "ready", {"phase": view.phase})
	if not CratesPage.crates_at(view, "shelf").is_empty():
		return _goal(EVERYONE, "Taste what's on the shelves.", "", {}, "shelves").merged({"icon": "taste"})
	return _goal(EVERYONE, "Nothing needs doing just now.")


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


static func _todo(text: String, ask: String, args := {}) -> Dictionary:
	return {"text": text, "ask": ask, "args": args, "is_shared": false, "is_for_later": false}


# There's no choice in it, so anyone can help.
static func _shared(text: String, ask: String, args := {}) -> Dictionary:
	return _todo(text, ask, args).merged({"is_shared": true}, true)


# It only helps later on, so anything else comes first for someone filling in.
static func _for_later(text: String, ask: String, args := {}) -> Dictionary:
	return _todo(text, ask, args).merged({"is_for_later": true}, true)


# What I can do for the other jobs. Whoever has the job goes first, but if nobody here does, there's nobody to leave it to.
static func _helping(view: Dictionary, jobs: Array, mine: Dictionary) -> Array:
	var out := []
	for job in _others(jobs):
		var is_theirs := _someone_has(view, job)
		for todo in _job(job, view, mine):
			if not is_theirs:
				out.append(_said(todo, FILLING_IN[job]))
			elif todo.is_shared and _has_waited(todo, mine):
				out.append(_said(todo, HELPING[job]))
	return out


static func _said(todo: Dictionary, who: String) -> Dictionary:
	return todo.merged({"who": who, "text": "%s: %s" % [who, todo.text.left(1).to_lower() + todo.text.substr(1)]}, true)


static func _someone_has(view: Dictionary, job: String) -> bool:
	return view.players.values().any(func(player): return player.connected and player.badge.split("+").has(job))


static func _has_waited(todo: Dictionary, mine: Dictionary) -> bool:
	return not mine.has("waited") or mine.waited.has(key(todo))


# Starting after my own, so people with nothing to do spread out.
static func _others(jobs: Array) -> Array:
	var all := JOBS.keys()
	var after: int = 0 if jobs.is_empty() else all.find(jobs[0]) + 1
	return (all.slice(after) + all.slice(0, after)).filter(func(job): return not jobs.has(job))


static func _plan(view: Dictionary, me: String, jobs: Array) -> Dictionary:
	if view.players[me].ready:
		return _goal(EVERYONE, "You're ready. Waiting for the others.")
	if jobs.has("cook"):
		return _goal(JOBS.cook, "Choose tonight's two dishes at the pass, then press Enter when you're ready.", "set_board", {"dishes": view.board})
	if jobs.has("yard_boss") and view.yard.sign.line == "":
		return _goal(JOBS.yard_boss, "Choose what the Sign says tonight, then press Enter when you're ready.", "set_sign", {"line": Yard.SIGN_LINES.keys()[0]})
	return _goal(EVERYONE, "Press Enter when you're ready.", "ready", {"phase": view.phase})


# A host who finishes early leaves no last day, and then there's no vote either.
static func _thats_it(view: Dictionary, mine: Dictionary) -> String:
	if view.phase == "practice":
		return "That's practice done."
	if view.evening == 1 and view.last_day == Tuning.LAST_DAY and mine.get("due", "") != PrivateAnswers.QUESTIONS:
		return "That's day %d done." % view.last_day
	return "That's the evening done. A few questions next."


# True whatever the others are still doing.
static func _ready(view: Dictionary, mine: Dictionary) -> String:
	var cooking := ["sauce", "meat"].filter(func(pot): return view.pots[pot].crate != null and not _is_done(view, pot) and not view.pots[pot].lid)
	if cooking.is_empty():
		return READY_MYSELF if JOBS.keys().any(func(job): return _job(job, view, mine).any(func(todo): return not todo.is_for_later)) else READY
	return STILL_COOKING % ("sauce and the beef are" if cooking.size() > 1 else "sauce is" if cooking[0] == "sauce" else "beef is")


# Everything that wants doing for a job, most pressing first.
static func _job(job: String, view: Dictionary, mine: Dictionary) -> Array:
	match job:
		"grower":
			return _grower(view)
		"cook":
			return _cook(view, mine)
		"fire":
			return _fire(view)
		"builder":
			return _builder(view, mine)
	return _yard_boss(view)


# What to do with what I'm carrying.

# ticket is the diner whose order I'm doing, or null.
static func _hands(view: Dictionary, me: String, mine: Dictionary, ticket: Variant) -> Dictionary:
	var crate: Variant = FoodWords.held_crate(view, me)
	if crate == null:
		if ticket != null:
			return _goal(IN_HAND, "Take that plate to %s." % YardWords.who(ticket, view), "serve", {"diner": ticket.id})
		for diner in _free_orders(view, me, mine):
			return _goal(IN_HAND, "Take that plate to someone who's ordered.", "serve", {"diner": diner})
		return _goal(IN_HAND, "Leave that plate on the pass.", "leave_plate")
	var pot: String = Kitchen.POT_FOR.get(crate.kind, "")
	if ChopPage.can_chop(view, me) and _goes_in_a_pot(view, crate) and _does(view, me, "grower"):
		return _goal(IN_HAND, "Take those tomatoes to the chopping board.", "chop", {"style": Food.CUTS[0]})
	if pot != "" and _does(view, me, "cook" if pot == "sauce" else "fire"):
		if crate.cooked and view.pots[pot].crate == null and _wants_warming(view, crate):
			return _goal(IN_HAND, "Put the %s back in the %s pot to warm up." % [FoodWords.name_of(crate), pot], "load_pot", {"pot": pot})
		if not crate.cooked and _goes_in_a_pot(view, crate):
			if view.pots[pot].crate == null:
				return _goal(IN_HAND, "Put the %s in the %s pot." % [FoodWords.name_of(crate), pot], "load_pot", {"pot": pot})
			return _goal(IN_HAND, "Put the %s on the shelves, ready for when the pot's free." % FoodWords.name_of(crate), "put", {"spot": "shelf"})
	return _goal(IN_HAND, "Put the %s on the shelves." % FoodWords.name_of(crate), "put", {"spot": "shelf"})


# It's my job, or nobody else's.
static func _does(view: Dictionary, me: String, job: String) -> bool:
	return view.players[me].badge.split("+").has(job) or not _someone_has(view, job)


# {} if there's nothing to make it from yet.
static func _ticket(view: Dictionary, ticket: Dictionary) -> Dictionary:
	var who := YardWords.who(ticket, view)
	var on_the_pass := _on_the_pass(view)
	if not on_the_pass.is_empty():
		return _goal(IN_HAND, "Take a plate from the pass, or make one, for %s." % who, "take_plate", {"plate": on_the_pass[0].id})
	var plate := _something_to_make(view)
	return {} if plate.is_empty() else _goal(IN_HAND, "Make a plate for %s at the pass." % who, "plate", plate)


# The pass, which is everyone's once the orders come in.
static func _plates(view: Dictionary, me: String, mine: Dictionary) -> Dictionary:
	if _free_orders(view, me, mine).is_empty():
		return {}
	var on_the_pass := _on_the_pass(view)
	if not on_the_pass.is_empty():
		return _goal(EVERYONE, "Take a plate from the pass to someone who's ordered.", "take_plate", {"plate": on_the_pass[0].id})
	var plate := _something_to_make(view)
	return {} if plate.is_empty() else _goal(EVERYONE, "Someone's hungry. Pick up a ticket at the pass.", "plate", plate)


# The orders nobody else is on. Someone with a plate and no ticket is on one too, so that's one fewer.
static func _free_orders(view: Dictionary, me: String, mine: Dictionary) -> Array:
	if not Allowed.now("serve", view):
		return []
	var others: Dictionary = mine.get("others", {})
	var free: Array = view.yard.orders.filter(func(id): return not others.values().any(func(other): return other.ticket == id))
	var no_ticket: Array = view.players.keys().filter(func(player):
		var other: Dictionary = others.get(player, {"ticket": 0, "busy": ""})
		return player != me and other.ticket == 0 and (other.busy == "plate" or StationWords.is_carrying_a_plate(view, player)))
	return free.slice(no_ticket.size())


static func _on_the_pass(view: Dictionary) -> Array:
	return view.plates.values().filter(func(plate): return plate.where == "pass")


# What to ask for to make the first dish there's food for, or {}.
static func _something_to_make(view: Dictionary) -> Dictionary:
	for dish in view.board:
		var crates := PlatePage.first_crates(view, dish)
		if not crates.is_empty():
			return {"dish": dish, "crates": crates}
	return {}


# Each job. [] if there's nothing to do for it.

static func _grower(view: Dictionary) -> Array:
	var out := []
	for dish in view.board:
		if _has_tomatoes_for(view, dish):
			continue
		for bed in (["creek"] if dish == "salad" else ["hill", "creek"]):
			if view.beds[bed].crates > 0:
				out.append(_todo("Pick %stomatoes for tonight's %s." % ["creek " if dish == "salad" else "", dish], "pick", {"bed": bed}))
				break
	if view.day >= Tuning.PICKLE_CROCK_DAY and view.crock.crates > 0:
		out.append(_todo("Open the pickle crock at the shelves.", "open_crock"))
	for crate in _whole_tomatoes(view):
		out.append(_todo("Chop the tomatoes that are on the shelves.", "take", {"crate": crate.id}))
	return out


static func _cook(view: Dictionary, mine: Dictionary) -> Array:
	var pot: Dictionary = view.pots.sauce
	var out := []
	if pot.says == Lines.CATCHING:
		out.append(_shared("The sauce is catching. Give it a stir.", "stir", {"pot": "sauce"}))
	if _is_done(view, "sauce") and not pot.lid:
		out.append(_todo("The sauce has boiled right down. Take it out, or put the lid on.", "pull_pot", {"pot": "sauce"}))
	if pot.crate == null:
		for crate in _going_cold(view, "tomato"):
			out.append(_todo("The sauce is going cold. Warm it up.", "take", {"crate": crate.id}))
		# The whole ones are the Grower's to chop first.
		var left_whole := _whole_tomatoes(view).filter(func(crate): return _someone_has(view, "grower") and not _has_waited({"ask": "take", "args": {"crate": crate.id}}, mine))
		var tomatoes := _for_the_pot(view, "tomato").filter(func(crate): return not left_whole.has(crate))
		tomatoes.sort_custom(func(a, b): return a.cut != "" and b.cut == "")
		for crate in tomatoes:
			out.append(_todo("Get some tomatoes into the sauce pot.", "take", {"crate": crate.id}))
	if _could_ring(view) and not mine.get("knows_the_bell", false):
		out.append(_todo("%d orders are waiting. The bell at the pass holds any new ones for a minute." % view.yard.orders.size(), "bell"))
	return out


static func _fire(view: Dictionary) -> Array:
	var out := []
	for name in ["meat", "sauce"]:
		var pot: Dictionary = view.pots[name]
		if _wants_a_fire(view, name) and pot.fire.heat == "":
			if not view.rack.is_empty():
				out.append(_todo("Light a fire under the %s pot." % name, "light", {"pot": name, "fire": view.rack[0].id}))
			else:
				out.append_array(_logs(view, name).map(func(args): return _todo("Light a fire under the %s pot." % name, "feed", args)))
	var meat: Dictionary = view.pots.meat
	if _is_done(view, "meat") and not meat.lid:
		out.append(_todo("The beef's %s. Take it out, or put the lid on." % ("smoky enough" if meat.says == Lines.SMOKY_ENOUGH else "ready"), "pull_pot", {"pot": "meat"}))
	if meat.crate == null:
		for crate in _going_cold(view, "beef"):
			out.append(_todo("The beef's going cold. Warm it up.", "take", {"crate": crate.id}))
		for crate in _for_the_pot(view, "beef"):
			out.append(_todo("Get the beef into the meat pot.", "take", {"crate": crate.id}))
	for name in ["meat", "sauce"]:
		if _wants_a_fire(view, name) and FireWords.is_nearly_out(view.pots[name].fire):
			out.append_array(_logs(view, name).map(func(args): return _shared("The %s fire's nearly out. Put a log on." % name, "feed", args)))
	if view.rack.size() < FIRES_IN_HAND:
		for heat in Tuning.LAID_FIRE_WOOD:
			if FireWords.has_wood(view, heat):
				out.append(_for_later("Lay a fire at the wood pile, ready for later.", "lay_fire", {"logs": FireWords.logs_for(heat), "label": ""}))
				break
	return out


static func _builder(view: Dictionary, mine: Dictionary) -> Array:
	var others: Array = mine.get("others", {}).values()
	var out := []
	for vehicle in view.yard.vehicles:
		if not vehicle.loose or vehicle.square == 0 or others.any(func(other): return other.busy == "patch" and other.at == Stations.VEHICLE + str(vehicle.id)):
			continue
		# E sees to them first.
		var asking := _yet_to_order(view).filter(func(diner): return diner.vehicle == vehicle.id)
		if asking.is_empty():
			out.append(_shared("Fix the loose tray board on the %s." % vehicle.kind, "patch", {"vehicle": vehicle.id}))
		else:
			out.append(_shared("Take their order, then fix the loose board on the %s." % vehicle.kind, "take_order", {"diner": asking[0].id}))
	for where in ["road", "ground"]:
		var crates := CratesPage.crates_at(view, where)
		var from := "by the road" if where == "road" else "on the ground"
		# Whoever cooks it may well be coming for what goes in a pot.
		for crate in crates.filter(func(crate): return not Kitchen.POT_FOR.has(crate.kind)) + crates.filter(func(crate): return Kitchen.POT_FOR.has(crate.kind)):
			out.append(_shared("Carry the food %s to the shelves." % from, "take", {"crate": crate.id}))
	if view.wood.planks >= Tuning.BENCH_PLANKS and Building.benches(view) < ENOUGH_BENCHES and not others.any(func(other): return other.busy == "build"):
		out.append(_for_later("Build a bench out the front, so people can sit.", "build", {"what": "bench", "cell": _bench_spot(view)}))
	return out


static func _yard_boss(view: Dictionary) -> Array:
	var out := []
	if view.phase == "prep" and view.forecast.heard_by == "":
		out.append(_todo("Answer the radio. There's news about tonight.", "answer_radio"))
	for vehicle in view.yard.vehicles:
		var square := PlaceSpots.first_gap(vehicle, view.yard)
		if vehicle.square == 0 and square > 0:
			out.append(_shared("There's a %s on the road. Find it a park." % vehicle.kind, "park", {"vehicle": vehicle.id, "square": square}))
	for diner in _yet_to_order(view):
		out.append(_shared("Someone hasn't ordered yet. Go and ask them.", "take_order", {"diner": diner.id}))
	return out


static func _yet_to_order(view: Dictionary) -> Array:
	return view.yard.diners.filter(func(diner): return StationWords.is_waiting(diner) and not StationWords.is_in(diner, view))


# The pots.

# Cooked as far as it goes, and hot. Beef that's smoky enough is done too.
static func _is_done(view: Dictionary, pot: String) -> bool:
	if view.pots[pot].crate == null:
		return false
	var crate: Dictionary = view.crates[view.pots[pot].crate]
	var is_cooked: bool = crate.kg <= Tuning.MIN_KG + Tuning.TOLERANCE or view.pots[pot].says == Lines.SMOKY_ENOUGH
	return is_cooked and not _wants_warming(view, crate)


static func _wants_warming(view: Dictionary, crate: Dictionary) -> bool:
	return crate.hot_until - view.now < GOING_COLD_SECONDS


# There's something in it that's better with a fire under it. A lid is on to keep it hot.
static func _wants_a_fire(view: Dictionary, pot: String) -> bool:
	return view.pots[pot].crate != null and (view.pots[pot].lid or not _is_done(view, pot))


# What to ask for to put the first log there is on.
static func _logs(view: Dictionary, pot: String) -> Array:
	return Kitchen.LOG_HEAT.keys().filter(func(log): return view.wood[log] > 0).slice(0, 1).map(func(log): return {"pot": pot, "log": log})


static func _could_heat(view: Dictionary, pot: String) -> bool:
	return view.pots[pot].fire.heat != "" or not view.rack.is_empty() or not _logs(view, pot).is_empty()


# The fullest crate of it on the shelves, if none of them will stay hot, there's someone left to feed, and
# there's something to heat it with.
static func _going_cold(view: Dictionary, kind: String) -> Array:
	if not Allowed.now("serve", view) or not view.board.has(DISH_FOR[kind]) or not _has_more_to_feed(view) or not _could_heat(view, Kitchen.POT_FOR[kind]):
		return []
	var cooked: Array = view.crates.values().filter(func(crate): return crate.kind == kind and crate.cooked)
	if cooked.any(func(crate): return crate.where.begins_with("held:") or not _wants_warming(view, crate)):
		return []
	cooked.sort_custom(func(a, b): return a.portions > b.portions)
	return cooked.slice(0, 1)


static func _has_more_to_feed(view: Dictionary) -> bool:
	return view.clock < Tuning.ARRIVAL_SECONDS or view.yard.diners.any(StationWords.is_waiting)


static func _could_ring(view: Dictionary) -> bool:
	var bell: Dictionary = view.yard.bell
	return (Allowed.now("bell", view) and view.yard.orders.size() >= MANY_ORDERS and bell.hold_left <= 0.0 and bell.wait_left <= 0.0
		and (view.clock < Tuning.ARRIVAL_SECONDS or not _yet_to_order(view).is_empty()))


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


# Nobody's started the sauce, and there are still tomatoes to come for it.
static func _is_waiting_on_the_grower(view: Dictionary) -> bool:
	if not view.board.has(DISH_FOR.tomato) or view.pots.sauce.crate != null or view.crates.values().any(func(crate): return crate.kind == "tomato" and crate.cooked):
		return false
	return _someone_has(view, "grower") and (view.beds.hill.crates + view.beds.creek.crates > 0 or view.crates.values().any(func(crate): return crate.kind == "tomato"))


static func _whole_tomatoes(view: Dictionary) -> Array:
	return _for_the_pot(view, "tomato").filter(func(crate): return crate.cut == "" and crate.where == "shelf")


# The yard.

static func _bench_spot(view: Dictionary) -> Vector2i:
	var area := Layout.BENCH_AREA
	for x in range(area.position.x, area.end.x):
		if not view.builds.any(func(build): return build.cell == Vector2i(x, area.position.y)):
			return Vector2i(x, area.position.y)
	return area.position
