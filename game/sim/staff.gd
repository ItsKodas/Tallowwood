class_name Staff
extends RefCounted

# The people we've hired, on the host. Staff repeat and players respond: they take orders at a counter or make what's on the
# menu at a prep table, and step aside when one of us comes over.
#
# state.staff is {name: {look, job, post, start, end, worked}}. look is the id their face comes from, job is "counter",
# "prep" or "stocker", post the build they work at (0 for nowhere yet), start and end whole hours, and worked the hours since they were last
# paid. state.applicant is whoever's waiting by the Help Wanted sign: {id, name, sign}, or nothing.

const MOST := 2
const WAGE := 6
const LONGEST := 8
const JOBS := ["counter", "prep", "stocker"]
# What each job is done at. A counter job's post is any serving spot (Dishes.is_serving_spot). A Stocker has no post: they go
# where the stock is.
const POSTS := {"counter": ["counter", "bell"], "prep": ["prep_table"], "stocker": []}
const ASKS := "Any work going?"
const ASKS_EVERY := 25.0
# Two game hours, then they try somewhere else.
const WAITS := 120.0
const APPLIES_EVERY := Vector2(60.0, 150.0)
const APPLIES_FROM := Vector2(7.0, 18.0)
# A little slower than any of us at the counter.
const SERVES_AFTER := 2.5
# They make more when the fridge has less than a whole lot of something on the menu, and not after the last meal. A lot takes
# them 45 seconds, so they start early enough to have it ready before the last plates go.
const LOW := 1.0
const MAKES_UNTIL := 19.0
const LOOKS_WITHIN := 14.0
const WALK := 2.1
# How often a walker looks for something to carry, and how long with nothing to do before a Stocker steps over to the sign.
const PLANS_EVERY := 2.0
const IDLE_SECONDS := 10.0
# With nothing changed on the plot, they plan again after this long anyway.
const REPLANS_AFTER := 30.0
# Someone this near storage is using it, and staff carrying wait a moment for them, at most this long.
const AT_STORAGE := 1.5
const WAITS_FOR_US := 3.0
# The longest a walk to one stop of a trip takes before they give up on it.
const LEG_SECONDS := 60.0
# A helper called back to their post puts what they carry somewhere at most this much further than the straight way back.
const DETOUR := 4.0

const FULL := "There's two working here already."
const NOBODY := "Nobody's there now."
const TOO_LONG := "Eight hours a day at most."
const WRONG_POST := "That's not somewhere for that job."
const LEFT_UNPAID := "%s left this morning. Wages came to $%d and there wasn't enough."

# {name, id, at, facing, way, doing, carries, wait, seen, loads, plan_in}: the staff who are here now. carries is the dish of
# a plate in their hands, or "". Fetching one, fridge is the fridge or hotbox they're going to, dish what for and counter the
# counter they set off from; once it's in their hands, from is where it came out of, and it is_old when it was made before
# today. A hot plate has warm, {cold_at, dries} (Hot.out_of_hotbox), and is handed over only while it's hot. counter stays
# until their next fetch, so a plate still finds the counter's fridges after a job change. loads is the goods in their arms,
# and plan_in the seconds until they next look for work to do.
# On a trip they have trip (see Trips); marker is Homestead.plan_marker when they last planned, and since the seconds since.
# helping is true from when they set off on a help trip until they're back at their post or go home: a counter worker out
# helping still serves their counter (Traffic._queues), so it doesn't ring the bell for us.
var walkers: Array[Dictionary] = []
var trips: Trips
var _until_applicant := 40.0
var _until_ask := 0.0
var _luck := RandomNumberGenerator.new()
var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()
	trips = Trips.new(land)


func _home() -> Homestead:
	return _land.get_ref()


# Walkers dropped here outside end_day (tests, the trailer tool) lose whatever they carry. end_day puts it away first.
func clear() -> void:
	walkers.clear()
	trips.clear()


# A build's been moved: anyone carrying to it or from it looks for it again.
func has_moved(id: int) -> void:
	trips.has_moved(id)


# Whether someone with this job can work there: a prep table, or anywhere to serve from.
static func is_post_for(state: Dictionary, job: String, post: Dictionary) -> bool:
	return Dishes.is_serving_spot(state, post) if job == "counter" else post.what in POSTS[job]


static func is_on(one: Dictionary, hour: float) -> bool:
	return fposmod(hour - one.start, 24.0) < hours_of(one)


static func hours_of(one: Dictionary) -> int:
	var long := posmod(int(one.end) - int(one.start), 24)
	return LONGEST if long == 0 else long


# What today's staff cost for their hours, paid at the end of the day.
static func day_cost(state: Dictionary) -> int:
	var hours := 0
	for one: Dictionary in state.get("staff", {}).values():
		hours += hours_of(one)
	return hours * WAGE


func walker_of(name: String) -> Dictionary:
	for walker in walkers:
		if walker.name == name:
			return walker
	return {}


# Where a staff member is, or null when they're not here.
func spot_of(name: String) -> Variant:
	var walker := walker_of(name)
	return null if walker.is_empty() else walker.at


func step(seconds: float) -> void:
	var home := _home()
	var state := home.state
	_applicants(seconds)
	for name in state.get("staff", {}):
		var one: Dictionary = state.staff[name]
		var walker := walker_of(name)
		var on := is_on(one, state.hour)
		if on and not walker.is_empty():
			one.worked = one.get("worked", 0.0) + seconds / Day.SECONDS_AN_HOUR
		if on and walker.is_empty() and not _is_coming(name):
			_send_for(name, one)
		elif not on and not walker.is_empty() and walker.doing != "home":
			_go_home(walker)
	trips.step(seconds)
	for walker in walkers:
		_work(walker, seconds)
	walkers = walkers.filter(func(one): return one.doing != "gone")


# Their car, on its way.
func _is_coming(name: String) -> bool:
	return _home().traffic.vehicles.any(func(one): return one.get("staff", "") == name)


func _send_for(name: String, one: Dictionary) -> void:
	var car := _home().traffic.add(true, "car")
	car.merge({"id": one.look, "staff": name, "rests": false, "wants": []}, true)


# Near where they'll park: their post, the sign, or the middle.
func parks_by(vehicle: Dictionary) -> Variant:
	var state := _home().state
	if vehicle.has("applying"):
		return Plot.middle_of(state.builds[vehicle.applying]).x if state.builds.has(vehicle.applying) else null
	var one: Dictionary = state.get("staff", {}).get(vehicle.staff, {})
	if one.is_empty():
		return null
	if state.builds.has(one.post):
		return Plot.middle_of(state.builds[one.post]).x
	var sign := _sign()
	return Plot.middle_of(state.builds[sign]).x if sign != 0 else Plot.SIZE.x / 2.0


# Out of the car and off to work.
func arrived(vehicle: Dictionary) -> void:
	walkers.append(_new_walker(vehicle.staff, vehicle.id, Traffic._door_of(vehicle), PI / 2.0, 0.6))


func _new_walker(name: String, id: int, at: Vector2, facing: float, wait: float) -> Dictionary:
	return {"name": name, "id": id, "at": at, "facing": facing, "way": [], "doing": "to_post", "carries": "", "wait": wait, "seen": 0,
		"loads": [], "plan_in": _luck.randf() * PLANS_EVERY}


func _go_home(walker: Dictionary) -> void:
	var home := _home()
	if home.state.get("prepping", {}).has(walker.name):
		home.kitchen.stop(walker.name)
	_plate_back(walker)
	# Whatever they carry is put away before they set off, so nothing goes home with them.
	trips.put_away_now(walker)
	walker.erase("helping")
	walker.doing = "home"
	var cars := home.traffic.vehicles.filter(func(one): return one.get("staff", "") == walker.name and one.doing == Traffic.PARKED)
	for car in cars:
		car.passes = true
	if cars.is_empty():
		walker.doing = "gone"
		return
	_go_to(walker, Traffic._door_of(cars[0]))


func _work(walker: Dictionary, seconds: float) -> void:
	walker.plan_in = walker.get("plan_in", 0.0) - seconds
	walker.since = walker.get("since", 0.0) + seconds
	walker.idle = walker.get("idle", 0.0) + seconds if walker.doing == "idle" else 0.0
	if walker.wait > 0.0:
		walker.wait -= seconds
		return
	# Checked while they walk, so they turn back the moment they're wanted.
	if walker.has("trip"):
		_call_back(walker)
	if not walker.way.is_empty():
		_walk(walker, seconds)
		if walker.has("trip"):
			trips.walked(walker, seconds)
		return
	var state := _home().state
	if walker.doing == "home":
		for car in _home().traffic.vehicles:
			if car.get("staff", "") == walker.name and car.doing == Traffic.PARKED:
				car.doing = Traffic.LEAVING
				car.erase("staff")
		walker.doing = "gone"
		return
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	if one.is_empty():
		_go_home(walker)
		return
	# A new job: what the old one had them carrying is put away at once.
	if walker.has("trip") and walker.trip.job != one.job:
		trips.put_away_now(walker)
	if one.job != "counter" and (walker.carries != "" or walker.doing == "fetching"):
		_plate_back(walker)
		walker.doing = "idle"
	# Whatever their job, a trip's walked to the end before anything else, so nothing else takes over its way.
	if walker.has("trip"):
		trips.work(walker)
		return
	if one.job == "stocker":
		_stock(walker)
		return
	if walker.doing == "fetching":
		_take_plate(walker)
		return
	# A bell that's been put on a counter means the counter.
	var post_id: int = Dishes.spot_for(state, one.post) if one.job == "counter" else one.post
	var post: Dictionary = state.builds.get(post_id, {})
	if post.is_empty() or post.left > 0 or not is_post_for(_home().state, one.job, post):
		# Their counter's gone: the plate they fetched for it goes back, a hot one to its hotbox.
		if walker.carries != "":
			_plate_back(walker)
		walker.doing = "idle"
		walker.wait = 2.0
		return
	var spot := _spot_at(walker, one, post)
	if _is_player_at(one, post):
		if state.get("prepping", {}).has(walker.name):
			_home().kitchen.stop(walker.name)
		if walker.doing != "aside":
			walker.doing = "aside"
			_go_to(walker, _aside(spot, post))
		walker.wait = 1.0
		return
	if walker.at.distance_to(spot) > 0.3:
		walker.doing = "to_post"
		_go_to(walker, spot)
		return
	walker.doing = "at_post"
	walker.erase("helping")
	walker.facing = (Plot.middle_of(post) - walker.at).angle()
	if one.job == "counter":
		_counter(walker, post_id, post)
	else:
		_prep(walker, one.post, post)


# A Stocker has no post. Every PLANS_EVERY they look for a trip, when something on the plot has changed since they last
# looked, or it's been a while: rotten food off a shop's shelves, what a shop needs, rotten food anywhere else, or else
# tidying up, the first that gives a trip they can set off on. With nothing to carry they wait, and after a while step over
# by the Help Wanted sign, out of the way.
func _stock(walker: Dictionary) -> void:
	walker.doing = "idle"
	if walker.get("plan_in", 0.0) > 0.0:
		return
	walker.plan_in = PLANS_EVERY
	if _looks_again(walker):
		var state := _home().state
		var shops := Stocking.shop_storage(state)
		var plans := [
			func() -> Dictionary: return Stocking.bin_run(state, walker.at, trips.held, shops) if not shops.is_empty() else {},
			func() -> Dictionary: return Stocking.plan(state, walker.at, trips.held),
			func() -> Dictionary: return Stocking.bin_run(state, walker.at, trips.held),
			func() -> Dictionary: return Stocking.tidy(state, walker.at, trips.held),
		]
		for plan: Callable in plans:
			var trip: Dictionary = plan.call()
			if trip.is_empty():
				continue
			trips.start(walker, trip)
			if walker.has("trip"):
				return
	_step_over(walker)


# Whether to look for a trip: something on the plot has changed since they last looked, or it's been a while. Counts the
# round when they do.
func _looks_again(walker: Dictionary) -> bool:
	var home := _home()
	if home.plan_marker == walker.get("marker", -1) and walker.get("since", 0.0) < REPLANS_AFTER:
		return false
	walker.marker = home.plan_marker
	walker.since = 0.0
	trips.plans_made += 1
	return true


# A counter or prep worker with nothing to do at their post carries a stack in for their own shop, on the same rule a
# Stocker looks for trips by, or else takes a stack of rotten food within HELPS_WITHIN of their post to a bin within it.
# Zone 0: no stack carried in, but rotten food still goes to the bin.
func _help(walker: Dictionary, zone: int, post: Vector2) -> void:
	if walker.get("plan_in", 0.0) > 0.0:
		return
	walker.plan_in = PLANS_EVERY
	if not _looks_again(walker):
		return
	var state := _home().state
	var plans := [
		func() -> Dictionary: return Stocking.help(state, zone, post, walker.at, trips.held) if zone != 0 else {},
		func() -> Dictionary: return Stocking.bin_run(state, walker.at, trips.held, null, [Stocking.HELPER_STACKS, 1, 1], post,
			Stocking.HELPS_WITHIN),
	]
	for plan: Callable in plans:
		var trip: Dictionary = plan.call()
		if trip.is_empty():
			continue
		trips.start(walker, trip, true)
		if walker.has("trip"):
			walker.trip.post = post
			walker.helping = true
			return


# A helper goes back to their post the moment someone queues at their counter or there's something for their table to make,
# once a trip: a counter is checked every time, a table every PLANS_EVERY.
func _call_back(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	if not trip.get("help", false) or trip.get("back", false):
		return
	var home := _home()
	var state := home.state
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	if one.get("job", "") != trip.job:
		return
	var post_id: int = Dishes.spot_for(state, one.post) if one.job == "counter" else one.post
	var post: Dictionary = state.builds.get(post_id, {})
	if post.is_empty():
		return
	if one.job == "counter":
		if post.get("waiting", 0) <= 0 and post.get("ticket") == null:
			return
	else:
		if walker.get("plan_in", 0.0) > 0.0:
			return
		walker.plan_in = PLANS_EVERY
		if state.hour >= MAKES_UNTIL or wanted_dish(home, walker.name, post) == "":
			return
	trips.go_back(walker, _spot_at(walker, one, post))


# Over by the Help Wanted sign, once they've been idle a while. Somewhere beside it they can walk to, or they stay put.
func _step_over(walker: Dictionary) -> void:
	var sign := _sign()
	if walker.get("idle", 0.0) < IDLE_SECONDS or sign == 0:
		return
	var blocked := _home().in_the_way()
	var cells := round_about(_home().state.builds[sign], blocked)
	var cell := Vector2i(walker.at.floor())
	if cells.is_empty() or cells.has(cell):
		return
	var way: Variant = Plot.way(cell, cells, blocked)
	if way != null:
		walker.way = way


# Players come first.
func _is_player_at(one: Dictionary, post: Dictionary) -> bool:
	var home := _home()
	for name in home.state.people:
		if not home.state.people[name].get("here", false):
			continue
		var at := home.spot_of(name)
		if one.job == "counter" and Dishes.is_behind(home.state, post, at):
			return true
		if one.job == "prep" and home.state.get("prepping", {}).get(name, {}).get("id", 0) == one.post:
			return true
	return false


func _spot_at(walker: Dictionary, one: Dictionary, post: Dictionary) -> Vector2:
	if one.job == "counter":
		return Vector2(Vector2i(Dishes.behind(_home().state, post).floor())) + Vector2.ONE * 0.5
	var cells := round_about(post, _home().in_the_way()).keys()
	if cells.is_empty():
		return walker.at
	cells.sort_custom(func(a, b): return walker.at.distance_to(Vector2(a)) < walker.at.distance_to(Vector2(b)))
	return Vector2(cells[0]) + Vector2.ONE * 0.5


# The cells beside a build anyone can stand on: {cell: true}.
static func round_about(build: Dictionary, blocked: Obstacles) -> Dictionary:
	var out := {}
	var rect := Plot.area(build)
	for cell in Plot.cells(rect.grow(1)):
		var inside := Vector2i(clampi(cell.x, rect.position.x, rect.end.x - 1), clampi(cell.y, rect.position.y, rect.end.y - 1))
		if not rect.has_point(cell) and (cell - inside).length_squared() == 1 and Plot.can_walk_on(cell) and not blocked.is_taken(cell):
			out[cell] = true
	return out


# Somewhere just off to the side, out of the way.
func _aside(spot: Vector2, post: Dictionary) -> Vector2:
	var blocked := _home().in_the_way()
	var cell := Vector2i(spot.floor())
	for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var next: Vector2i = cell + off * 2
		var middle := Vector2(next) + Vector2.ONE * 0.5
		if Plot.can_walk_on(next) and not blocked.is_taken(next) and Plot.far_from(middle, Plot.area(post)) > 1.0:
			return middle
	return spot


func _counter(walker: Dictionary, id: int, counter: Dictionary) -> void:
	var home := _home()
	var ticket: Variant = counter.get("ticket")
	if walker.carries != "":
		if ticket != null and ticket.get("dish", "") == walker.carries and is_servable(walker):
			home.kitchen.hand_over(walker.name, id, walker.carries)
			walker.carries = ""
			walker.erase("warm")
		else:
			_plate_back(walker)
		walker.wait = 0.5
		return
	if ticket == null:
		# Nobody queueing: a hand for the shop the counter serves.
		if counter.get("waiting", 0) == 0:
			var zone := Zones.zone_of(home.state, id)
			_help(walker, zone if Zones.serves(home.state, zone) else 0, Plot.middle_of(counter))
			if walker.has("trip"):
				return
		walker.wait = 0.5
		return
	# They take a moment to see it.
	if walker.seen != ticket.id:
		walker.seen = ticket.id
		walker.wait = SERVES_AFTER
		return
	# Goods come off the shelf, so there's nothing to fetch.
	if ticket.has("item"):
		home.kitchen.hand_over_goods(walker.name, id)
		walker.wait = 0.5
		return
	var fridge := _plates_with(counter, ticket.dish, walker.at)
	if fridge.is_empty():
		walker.wait = 2.0
		return
	walker.doing = "fetching"
	walker.counter = id
	walker.fridge = fridge.id
	walker.dish = ticket.dish
	walker.way = fridge.way


# The plate in their hands can be handed over: it's not a hot dish, or it's still hot.
static func is_servable(walker: Dictionary) -> bool:
	return not Dishes.is_hot(walker.carries) or Hot.plate_is_hot(walker.get("warm", {}))


# The nearest fridge or hotbox the counter fetches this from with one in it, that they can walk to: {id, way}. From a hotbox,
# only a hot one.
func _plates_with(counter: Dictionary, dish: String, from: Vector2) -> Dictionary:
	var state := _home().state
	var blocked := _home().in_the_way()
	var ids: Array = Kitchen.plates_for_counter(state, counter, dish).filter(func(id): return Kitchen.holds_plate(state.builds[id], dish))
	ids.sort_custom(func(a, b): return Plot.middle_of(state.builds[a]).distance_to(from) < Plot.middle_of(state.builds[b]).distance_to(from))
	for id in ids:
		var goals := Plot.beside(state.builds[id], blocked)
		if goals.has(Vector2i(from.floor())):
			return {"id": id, "way": []}
		var way: Variant = Plot.way(Vector2i(from.floor()), goals, blocked)
		if way != null:
			return {"id": id, "way": way}
	return {}


func _take_plate(walker: Dictionary) -> void:
	var home := _home()
	walker.doing = "to_post"
	var fridge: Dictionary = home.state.builds.get(walker.fridge, {})
	if fridge.is_empty():
		return
	walker.facing = (Plot.middle_of(fridge) - walker.at).angle()
	var out := Kitchen.plate_out(fridge, walker.dish)
	if not out.is_empty():
		home.set_build(walker.fridge, {"slots": out.slots})
		walker.carries = walker.dish
		walker.from = walker.fridge
		walker.is_old = out.is_old
		if out.has("hot"):
			walker.warm = Hot.out_of_hotbox(out.hot, home.state.get("cook_clock", 0.0))
	walker.wait = 0.6


# The plate in their hands into a fridge, as if it hadn't been taken: as old as it was. Back where it came from, else
# another fridge the counter fetches from, else the nearest fridge on the land, each one finished, set for the dish and with
# room. A hot plate goes back to a hotbox, never hotter than it was, while Hot.can_go_back. Their hands are empty after.
# Gives false when it had nowhere to go: it never makes rotten food itself (see _plate_back and put_plates_back).
func _put_back(walker: Dictionary) -> bool:
	if walker.carries == "":
		return true
	var state := _home().state
	var dish: String = walker.carries
	var is_old: bool = walker.get("is_old", false)
	var warm: Dictionary = walker.get("warm", {})
	var order := plate_order(state, walker)
	walker.carries = ""
	walker.erase("warm")
	for id: int in order:
		if _plate_into(id, dish, is_old, warm):
			return true
	return false


# Where a plate in their hands tries, in order: the fridge it came from, the counter's other fridges, then every other fridge on
# the land, nearest first (a tie to the lower id). A hot plate tries its own hotbox, then the counter's other hotboxes, and
# nowhere else. Not whether each would take it: see plate_in.
static func plate_order(state: Dictionary, walker: Dictionary) -> Array:
	var dish: String = walker.get("carries", "")
	var from: int = walker.get("from", 0)
	var out := [from]
	var counter: Dictionary = state.builds.get(counter_of(state, walker), {})
	if not counter.is_empty():
		for id: int in Kitchen.stores_for_counter(state, counter, Dishes.plates_in(dish)):
			if not id in out:
				out.append(id)
	if Dishes.is_hot(dish):
		return out
	var at: Vector2 = walker.at
	var far := {}
	for id: int in state.builds:
		if not id in out and state.builds[id].what == "fridge":
			far[id] = at.distance_to(Plot.middle_of(state.builds[id]))
	var rest := far.keys()
	rest.sort_custom(func(a, b): return far[a] < far[b] if far[a] != far[b] else a < b)
	out.append_array(rest)
	return out


# What a plate into this fridge of the state's makes of its slots ({slots, ...} as Kitchen.plate_in), or {} when it won't go: it's
# not a finished fridge, isn't set for the dish, someone's carrying it, or it's full. A hot plate, with its warm, goes only in a
# hotbox, drying when it would have (Kitchen.hot_in), and only while Hot.can_go_back.
static func plate_in(state: Dictionary, id: int, dish: String, is_old: bool, warm := {}) -> Dictionary:
	var fridge: Dictionary = state.builds.get(id, {})
	if not fridge.get("what", "") in Dishes.plates_in(dish) or fridge.get("left", 0) > 0 or not fridge.has("slots") or not Storing.wants(fridge, dish) \
			or Homestead.carried_by(state, id) != "":
		return {}
	if Dishes.is_hot(dish):
		return Kitchen.hot_in(fridge, dish, warm) if Hot.can_go_back(warm) else {}
	return Kitchen.plate_in(fridge, dish, is_old)


# The counter the plate in their hands was fetched for: the one they set off from, or else the one they work at. 0 for none.
static func counter_of(state: Dictionary, walker: Dictionary) -> int:
	if walker.has("counter"):
		return walker.counter
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	return Dishes.spot_for(state, one.post) if one.get("job", "") == "counter" else 0


# A plate into this fridge, or a hot one into this hotbox, if it's a finished one on the land, set for the dish, with room.
# Gives whether it went in.
func _plate_into(id: int, dish: String, is_old: bool, warm := {}) -> bool:
	var into := plate_in(_home().state, id, dish, is_old, warm)
	if into.is_empty():
		return false
	_home().set_build(id, into)
	return true


# During the day: the plate back in a fridge (see _put_back), or with nowhere to go, rotten food now, into storage or on a pile
# beside them, and counted as gone rotten.
func _plate_back(walker: Dictionary) -> void:
	if _put_back(walker):
		return
	var home := _home()
	home.put_down_rotten(1, walker.at, true)
	home.today.rotted = home.today.get("rotted", 0) + 1


# At bedtime, before what's made goes rotten, the plates they're carrying go back. One with nowhere to go goes rotten now,
# as it would tonight anyway: into storage, or on a pile beside them. Gives how many went rotten, for end_day to count.
func put_plates_back() -> int:
	var rotted := 0
	for walker in walkers:
		if not _put_back(walker):
			rotted += 1
			_home().put_down_rotten(1, walker.at, true)
	return rotted


# A save never has plates in anyone's hands: into the copy only, never through change, so the walkers carry on as they
# were. Each into a fridge of the copy's as _put_back would, else it's rotten food. Gives the rotten food as loads for
# Trips.put_back_in to pile: [{item, many, from, cell, like}].
func put_plates_in(copy: Dictionary) -> Array:
	var out := []
	for walker in walkers:
		var dish: String = walker.get("carries", "")
		if dish == "":
			continue
		var is_old: bool = walker.get("is_old", false)
		var warm: Dictionary = walker.get("warm", {})
		var at: Vector2 = walker.at
		var went := false
		for id: int in plate_order(copy, walker):
			var into := plate_in(copy, id, dish, is_old, warm)
			if not into.is_empty():
				copy.builds[id].slots = into.slots
				went = true
				break
		if not went:
			out.append({"item": Ages.ROTTEN, "many": 1, "from": 0, "cell": Vector2i(at.floor()), "like": {}})
	return out


# At bedtime, the goods they're carrying are put away too.
func put_goods_away() -> void:
	for walker in walkers:
		trips.put_away_now(walker)


func _prep(walker: Dictionary, id: int, table: Dictionary) -> void:
	var home := _home()
	walker.wait = 1.0
	if home.state.get("prepping", {}).has(walker.name):
		return
	var dish := wanted_dish(home, walker.name, table) if home.state.hour < MAKES_UNTIL else ""
	if dish != "":
		home.kitchen.prep(walker.name, id, dish)
		return
	# Nothing to make: a hand for the shop the table works for.
	_help(walker, Zones.kitchen_zone(home.state, table), Plot.middle_of(table))
	if walker.has("trip"):
		walker.wait = 0.0


# What's on a menu and running low in this table's fridges, that there's enough to make. The lowest first. A table in a
# zone with a counter or bell only makes for the zone's menus. Cut chips too, ranked with the dishes, while hot chips are on
# a menu and a finished fryer is within LOOKS_WITHIN of the table.
static func wanted_dish(home: Homestead, name: String, table: Dictionary) -> String:
	var state := home.state
	var zone := Zones.kitchen_zone(state, table)
	var menu := []
	var spots: Array = Zones.serving_in(state, zone) if zone != 0 else state.builds.keys().filter(func(id): return Dishes.is_serving_spot(state, state.builds[id]))
	for id in spots:
		for dish in Tills.menu(state, id):
			if not dish in menu:
				menu.append(dish)
	for dish in menu.duplicate():
		var from := Dishes.fried_from(dish)
		if Dishes.RECIPES.has(from) and not from in menu and _has_fryer_near(state, table):
			menu.append(from)
	var fridges := Kitchen.fridges(state, table)
	var have := {}
	for dish in menu:
		have[dish] = fridges.reduce(func(sum, id): return sum + Bag.count(state.builds[id].slots, dish), 0)
	menu.sort_custom(func(a, b): return have[a] < have[b])
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(table), Kitchen.cooks_from(state, table))
	for dish in menu:
		# Fried dishes are made at a fryer, not a prep table.
		if not Dishes.RECIPES.has(dish):
			continue
		var recipe: Dictionary = Dishes.RECIPES[dish]
		if have[dish] < recipe.gives * LOW and Kitchen.fridge_room(state, table, dish) >= recipe.gives and recipe.takes.keys().all(func(item): return pockets.count(item) >= recipe.takes[item]):
			return dish
	return ""


# A finished fryer within LOOKS_WITHIN of the table, middle to middle.
static func _has_fryer_near(state: Dictionary, table: Dictionary) -> bool:
	var middle := Plot.middle_of(table)
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "fryer" and build.get("left", 0) <= 0 and Plot.middle_of(build).distance_to(middle) < LOOKS_WITHIN:
			return true
	return false


func _go_to(walker: Dictionary, spot: Vector2) -> void:
	var goal := Vector2i(spot.floor())
	var way: Variant = Plot.way(Vector2i(walker.at.floor()), {goal: true}, _home().in_the_way())
	walker.way = [goal] if way == null else way


func _walk(walker: Dictionary, seconds: float) -> void:
	var home := _home()
	var on_way: Vector2 = walker.at - walker.get("aside", Vector2.ZERO)
	var here := Vector2i(on_way.floor())
	# Something's come across their way since, like a car parking: round it to the same place. With no way round, they
	# go straight there, as ever, and only look again once they're beside it.
	var next: Vector2i = walker.way[0]
	var apart := (next - here).abs()
	if here != next and apart.x <= 1 and apart.y <= 1 and not home.in_the_way().is_open_any(here, next):
		var goal: Vector2i = walker.way[-1]
		var way: Variant = Plot.way(here, {goal: true}, home.in_the_way())
		walker.way = [goal] if way == null or way.is_empty() else way
	var to: Vector2 = Vector2(walker.way[0]) + Vector2.ONE * 0.5
	if on_way.distance_to(to) > 0.02:
		walker.facing = (to - on_way).angle()
	walker.at = home.crowd.next_spot(walker, to, WALK, seconds, home.traffic.crowd_others(), home.in_the_way(), home.traffic.vehicles)
	if (walker.at - walker.aside).distance_to(to) <= 0.02:
		walker.way.pop_front()
		Crowd.arrived(walker)


# Applying for work.

func _sign() -> int:
	var state := _home().state
	for id in state.builds:
		if state.builds[id].what == "help_wanted" and state.builds[id].left <= 0:
			return id
	return 0


func _applicants(seconds: float) -> void:
	var home := _home()
	var state := home.state
	var app: Dictionary = state.get("applicant", {})
	if not app.is_empty():
		var shopper := home.traffic.shopper(app.id)
		if shopper.is_empty() or shopper.doing != "applying" or not state.builds.has(app.sign):
			if not shopper.is_empty() and shopper.doing == "applying":
				home.traffic.head_back(shopper)
			home.change({"do": "applicant", "applicant": {}})
		elif shopper.get("chatting", "") == "":
			_until_ask -= seconds
			if _until_ask <= 0.0:
				_until_ask = ASKS_EVERY
				home.change({"do": "says", "id": app.id, "words": ASKS})
		return
	var sign := _sign()
	if sign == 0 or state.get("staff", {}).size() >= MOST or state.hour < APPLIES_FROM.x or state.hour >= APPLIES_FROM.y:
		return
	if home.traffic.vehicles.any(func(one): return one.has("applying")):
		return
	_until_applicant -= seconds
	if _until_applicant > 0.0:
		return
	_until_applicant = _luck.randf_range(APPLIES_EVERY.x, APPLIES_EVERY.y)
	send_applicant(sign)


# Someone coming to ask for work: a stranger who saw the sign, or a local we rang. by is whoever rang them.
func send_applicant(sign: int, id := 0, kind := "car", by := "") -> Dictionary:
	var car := _home().traffic.add(true, kind)
	car.merge({"applying": sign, "rests": false, "wants": []}, true)
	if id != 0:
		car.id = id
	if by != "":
		car.by = by
	return car


# They're by the sign now.
func waiting(shopper: Dictionary, sign: int) -> void:
	_until_ask = 0.0
	_home().change({"do": "applicant", "applicant": {"id": shopper.id, "name": RestTalk.name_of(shopper.id), "sign": sign}})


func interview(id: int) -> Array:
	return [
		{"who": "them", "mood": "happy", "says": "G'day. Saw your sign. I'm {name}."},
		{"who": "them", "mood": "plain", "says": "I can take orders at a counter, make food at a prep table or keep the shops stocked. It'd be $%d an hour, paid at the end of the day." % WAGE},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You're hired. Can you start now?", "does": "hire", "then": [
				{"who": "them", "mood": "happy", "says": "Too right. Show me where."}]},
			{"mood": "plain", "says": "Not right now, sorry.", "then": [
				{"who": "them", "mood": "plain", "says": "No worries. Good luck with the place."}]}]},
	]


func hire(by: String, id: int) -> String:
	var home := _home()
	var state := home.state
	var app: Dictionary = state.get("applicant", {})
	if app.is_empty() or app.id != id:
		return NOBODY
	if state.get("staff", {}).size() >= MOST:
		return FULL
	var shopper := home.traffic.shopper(id)
	if shopper.is_empty():
		return NOBODY
	var name := _name_for(app.name)
	var counters: Array = Dishes.serving_spots(state)
	var tables: Array = state.builds.keys().filter(func(one): return state.builds[one].what == "prep_table" and state.builds[one].left <= 0)
	var at_counters: Array = state.get("staff", {}).values().filter(func(one): return one.job == "counter").map(func(one): return one.post)
	var free: Array = counters.filter(func(one): return not one in at_counters)
	var job := "counter" if not free.is_empty() or tables.is_empty() else "prep"
	var posts: Array = (free if not free.is_empty() else counters) if job == "counter" else tables
	var start := floori(state.hour)
	# Whatever they drive to work from now on, they're who they were when they were hired.
	Known.remember(home, id, home.traffic._car_of(shopper).get("kind", "car"))
	home.change({"do": "staff", "name": name, "by": by, "is_new": true, "staff": {"look": id, "job": job, "post": posts[0] if not posts.is_empty() else 0, "start": start, "end": (start + LONGEST) % 24, "worked": 0.0}})
	home.change({"do": "applicant", "applicant": {}})
	# Whoever hired them has their number now.
	if Phone.book_of(state, by).size() < Phone.MOST_CONTACTS:
		home.phone.add_contact(by, id, home.traffic._car_of(shopper).get("kind", "car"), false)
	# They get started straight away, and their car stays where it is.
	home.traffic.take_on(shopper, name)
	walkers.append(_new_walker(name, id, shopper.at, shopper.facing, 0.8))
	return ""


# A name nobody here has already.
func _name_for(wanted: String) -> String:
	var state := _home().state
	var name := wanted
	var i := 2
	while state.people.has(name) or state.get("staff", {}).has(name) or state.get("prepping", {}).has(name):
		name = "%s %d" % [wanted, i]
		i += 1
	return name


func let_go(by: String, name: String) -> String:
	var home := _home()
	if not home.state.get("staff", {}).has(name):
		return NOBODY
	home.change({"do": "staff", "name": name, "by": by, "staff": {}})
	if home.state.get("prepping", {}).has(name):
		home.kitchen.stop(name)
	return ""


# Changing someone's job, where they work or their hours.
func set_up(by: String, name: String, fields: Dictionary) -> String:
	var home := _home()
	var state := home.state
	if not state.get("staff", {}).has(name):
		return NOBODY
	var one: Dictionary = state.staff[name].duplicate()
	if fields.has("job"):
		if not fields.job in JOBS:
			return Homestead.NONSENSE
		if fields.job != one.job:
			one.post = 0
		one.job = fields.job
	if fields.has("post") and fields.post is int:
		var post: Dictionary = state.builds.get(fields.post, {})
		if post.is_empty() or not is_post_for(state, one.job, post):
			return WRONG_POST
		one.post = fields.post
	for hour in ["start", "end"]:
		if fields.has(hour):
			if not fields[hour] is int or fields[hour] < 0 or fields[hour] > 23:
				return Homestead.NONSENSE
			one[hour] = fields[hour]
	if posmod(one.end - one.start, 24) > LONGEST or one.end == one.start:
		return TOO_LONG
	home.change({"do": "staff", "name": name, "by": by, "staff": one})
	return ""


# At the end of the day: what they worked, from the shared wallet. Whoever can't be paid goes. {paid, left: [names]}
func pay() -> Dictionary:
	var home := _home()
	var state := home.state
	var paid := 0
	var left := []
	var money: int = state.money
	for name in state.get("staff", {}).keys():
		var owed := roundi(state.staff[name].get("worked", 0.0) * WAGE)
		if owed <= money:
			money -= owed
			paid += owed
			state.staff[name].worked = 0.0
		else:
			left.append(LEFT_UNPAID % [name, owed])
			home.change({"do": "staff", "name": name, "staff": {}})
	if paid > 0:
		home.change({"do": "money", "money": money})
	return {"paid": paid, "left": left}


func packed() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for one in walkers:
		out.append_array(PackedFloat32Array([one.id, one.at.x, one.at.y, one.facing, Traffic.BOXES_CODE if not one.get("loads", []).is_empty() else Traffic.carry_code(one.carries), -1.0]))
	return out
