class_name Staff
extends RefCounted

# The people we've hired, on the host. Staff repeat and players respond: they take orders at a counter or make what's on the
# menu at a prep table, and step aside when one of us comes over.
#
# state.staff is {name: {look, job, post, start, end, worked}}. look is the id their face comes from, job is "needed"
# (Whatever's needed), "counter", "prep", "stocker" or "farmhand", post the build they work at (0 for nowhere yet), start and end whole hours, and worked the hours since they were last
# paid, and works_in the zone they work in (ANYWHERE, or missing, for every zone; see works_in). made and days are what they make us (see StaffWorth), and
# skill is what they've learnt (see Skills). state.applicant is whoever's waiting by the Help Wanted sign: {id, name, sign}, or nothing.

# The most there can be. Each chapter up to this has room for one more: see most.
const MOST := 4
# Works in: a zone id, or Anywhere (every zone).
const ANYWHERE := 0
const WAGE := 6
const LONGEST := 8
# In the Staff tab's order.
const JOBS := ["needed", "counter", "prep", "stocker", "farmhand"]
# What each job is done at. A counter job's post is any serving spot (Dishes.is_serving_spot). A Stocker has no post: they go
# where the stock is. Nor does Whatever's needed: they go where they're needed. Nor a Farmhand: they go where the gardens are.
const POSTS := {"needed": [], "counter": ["counter", "bell"], "prep": ["prep_table"], "stocker": [], "farmhand": []}
const ASKS_EVERY := 25.0
# Two game hours, then they try somewhere else.
const WAITS := 120.0
const APPLIES_EVERY := Vector2(60.0, 150.0)
const APPLIES_FROM := Vector2(7.0, 18.0)
# They make more when the fridge has less than a whole lot of something on the menu, and not after the last meal. A lot takes
# them up to 45 seconds, so they start early enough to have it ready before the last plates go.
const LOW := 1.0
const MAKES_UNTIL := 19.0
const LOOKS_WITHIN := 14.0
# With nothing they'd be any quicker for (Skills.walks).
const WALK := 2.1
# How often a walker looks for something to carry, and how long with nothing to do before a Stocker steps over to the sign.
const PLANS_EVERY := 2.0
# Whatever's needed is at the benches for this long, then in the gardens for as long.
const TURNS := 45.0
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

const NAME_TRIES := 60

const FULL := "There's four working here already."
const FULL_YET := "There's only room for %d on staff till the next chapter."
# With more than that already, the next chapter may not make room either.
const FULL_OVER := "This chapter only has room for %d on staff."
const NOBODY := "Nobody's there now."
const TOO_LONG := "Eight hours a day at most."
const WRONG_POST := "That's not somewhere for that job."
const LEFT_UNPAID := "%s left this morning. Wages came to $%d and there wasn't enough."

# {name, id, at, facing, way, doing, carries, wait, seen, loads, plan_in}: the staff who are here now. carries is the dish of
# a plate in their hands, or "". Fetching one, fridge is the fridge or hotbox they're going to, dish what for and counter the
# counter they set off from; once it's in their hands, from is where it came out of, and plate the plate itself (see Plates). A hot
# one is handed over only while it's hot. counter stays
# until their next fetch, so a plate still finds the counter's fridges after a job change. loads is the goods in their arms,
# and plan_in the seconds until they next look for work to do.
# On a trip they have trip (see Trips); marker is Homestead.plan_marker when they last planned, and since the seconds since.
# hour is how long they've worked since what they got done was last counted, in hours, learning the same but only since some was at their own job
# (Skills.is_own), and did the areas they've got something done in since: {area: true}. still is how many more hours the last of it counts for,
# in the areas in still_in.
# helping is true from when they set off on a help trip until they're back at their post or go home: a counter worker out
# helping still serves their counter (Traffic._queues), so it doesn't ring the bell for us.
var walkers: Array[Dictionary] = []
# Seconds till the wages are next set against the money.
const CHECKS_PAY := 1.0
var _pay_in := 0.0
var trips: Trips
var farm: Farmhands
var bench_hands: BenchHands
var seed_orders: SeedOrders
var worth: StaffWorth
var _until_applicant := 40.0
var _until_ask := 0.0
var _luck := RandomNumberGenerator.new()
var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()
	trips = Trips.new(land)
	farm = Farmhands.new(land)
	bench_hands = BenchHands.new(land)
	seed_orders = SeedOrders.new(land)
	worth = StaffWorth.new(land)


func _home() -> Homestead:
	return _land.get_ref()


# Walkers dropped here outside end_day (tests, the trailer tool) lose whatever they carry. end_day puts it away first.
func clear() -> void:
	walkers.clear()
	trips.clear()
	farm.clear()
	bench_hands.clear()
	_unwanted.clear()
	_reaches.clear()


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


# What today's staff have cost so far, from their shifts since the day began. What's paid at the end of the day goes by
# the hours they were really there, which only the host knows, so this is near it: shifts are what every PC has.
static func cost_so_far(state: Dictionary) -> int:
	var now := fposmod(float(state.hour) - Day.STARTS, 24.0)
	var out := 0
	for one: Dictionary in state.get("staff", {}).values():
		var from := fposmod(float(one.start) - Day.STARTS, 24.0)
		var hours := float(hours_of(one))
		var on := 0.0
		# A shift from before midnight that runs past dawn counts from dawn.
		for began: float in [from, from - 24.0]:
			on += maxf(0.0, minf(now, began + hours) - maxf(0.0, began))
		out += roundi(on * WAGE)
	return out


# Everyone on staff, in the order they're paid: whoever's learnt the most first, as they'd be missed the most. If there isn't all of what one's
# owed, they go, and whoever's next may still be paid.
static func paid_first(state: Dictionary) -> Array:
	var staff: Dictionary = state.get("staff", {})
	var order := staff.keys()
	order.sort_custom(func(a, b):
		var more := Skills.in_all(staff[a]) - Skills.in_all(staff[b])
		return more > 0.0 if more != 0.0 else staff.keys().find(a) < staff.keys().find(b))
	return order


# Who'd leave if the day ended now, with the shared money and what's in the boxes, which is counted before they're paid. Only the host knows how
# long they've really worked, so it's said in state.unpaid for everyone to read.
static func would_leave(state: Dictionary) -> Array:
	var money: int = state.get("money", 0)
	if state.get("staff", {}).values().reduce(func(sum, one): return sum + _owed(one), 0) <= money:
		return []
	for build: Dictionary in state.get("builds", {}).values():
		if Tills.has_money(build):
			money += build.get("coins", 0)
	var out := []
	for name: String in paid_first(state):
		if _owed(state.staff[name]) <= money:
			money -= _owed(state.staff[name])
		else:
			out.append(name)
	return out


static func _owed(one: Dictionary) -> int:
	return roundi(one.get("worked", 0.0) * WAGE)


# What today's staff cost for their hours, paid at the end of the day.
static func day_cost(state: Dictionary) -> int:
	var hours := 0
	for one: Dictionary in state.get("staff", {}).values():
		hours += hours_of(one)
	return hours * WAGE


# The zone they work in: works_in when it's a zone that's still here, else ANYWHERE.
static func works_in(state: Dictionary, one: Dictionary) -> int:
	var zone: Variant = one.get("works_in", ANYWHERE)
	return zone if zone is int and state.zones.has(zone) else ANYWHERE


# The zones they restock and tidy: [] for every zone, else just theirs.
static func zones_for(state: Dictionary, one: Dictionary) -> Array:
	var zone := works_in(state, one)
	return [] if zone == ANYWHERE else [zone]


# Whose job covers this till: a Counter hand whose post is it (the post decides while there is one, whatever Works in
# says), or Whatever's needed when the till's zone is theirs. Never Prep, Stocker or an honesty box.
static func covers(state: Dictionary, one: Dictionary, till: int) -> bool:
	match one.get("job", ""):
		"counter":
			var post: int = one.get("post", 0)
			return post != 0 and state.builds.has(post) and Dishes.spot_for(state, post) == till
		"needed":
			var zone := Zones.zone_of(state, till)
			return zone != 0 and works_in(state, one) in [ANYWHERE, zone]
	return false


# The Counter hand who shares their post: the hand before them at the same till who is on shift now, else "". That hand keeps the till.
static func shares_post(state: Dictionary, name: String) -> String:
	var one: Dictionary = state.get("staff", {}).get(name, {})
	if one.get("job", "") != "counter" or not _has_post(state, one):
		return ""
	var keeper := keeper_of(state, Dishes.spot_for(state, one.post), null)
	return keeper if keeper != name else ""


static func _has_post(state: Dictionary, one: Dictionary) -> bool:
	return one.get("post", 0) != 0 and state.builds.has(one.post)


# Who keeps this till: the first-hired Counter hand whose post it is, on shift and (given the walkers here) here and not
# going home, else the first Whatever's-needed walker who has claimed it, else "". With no walkers given, only shifts count.
static func keeper_of(state: Dictionary, till: int, walkers: Variant) -> String:
	var here: Array = [] if walkers == null else walkers
	for name: String in state.get("staff", {}):
		var one: Dictionary = state.staff[name]
		if one.get("job", "") != "counter" or not _has_post(state, one) or Dishes.spot_for(state, one.post) != till or not is_on(one, state.hour):
			continue
		if walkers != null:
			var at := here.filter(func(w): return w.name == name)
			if at.is_empty() or at[0].doing in ["home", "gone"]:
				continue
		return name
	if walkers != null:
		for w: Dictionary in here:
			if w.get("till", 0) == till and till != 0 and w.doing not in ["home", "gone"]:
				return w.name
	return ""


# The zone a Counter or Prep hand's post is in while they have one (a bell on a counter goes by the counter), else works_in.
static func zone_shown(state: Dictionary, one: Dictionary) -> int:
	var post_zone := _post_zone(state, one)
	return post_zone if post_zone != 0 else works_in(state, one)


static func _post_zone(state: Dictionary, one: Dictionary) -> int:
	var post: int = one.get("post", 0)
	if post == 0 or not state.builds.has(post):
		return 0
	if one.get("job", "") == "counter":
		return Zones.zone_of(state, Dishes.spot_for(state, post))
	if one.get("job", "") == "prep":
		return Zones.zone_of(state, post)
	return 0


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
	_planned = false
	_clock += seconds
	_applicants(seconds)
	for name in state.get("staff", {}):
		var one: Dictionary = state.staff[name]
		var walker := walker_of(name)
		var on := is_on(one, state.hour)
		if on and not walker.is_empty():
			one.worked = one.get("worked", 0.0) + seconds / Day.SECONDS_AN_HOUR
			home.today.staff_minutes = home.today.get("staff_minutes", 0.0) + seconds / Day.SECONDS_AN_HOUR * 60.0
			walker.learning = walker.get("learning", 0.0) + seconds / Day.SECONDS_AN_HOUR
			walker.hour = walker.get("hour", 0.0) + seconds / Day.SECONDS_AN_HOUR
			if walker.hour >= 1.0:
				_learn(walker)
		if on and walker.is_empty() and not _is_coming(name):
			_send_for(name, one)
		elif not on and not walker.is_empty() and walker.doing != "home":
			_go_home(walker)
	trips.step(seconds)
	farm.step(seconds)
	_call_cooks()
	_claim_tills()
	for walker in walkers:
		_work(walker, seconds)
	seed_orders.step(seconds)
	_check_pay(seconds)
	walkers = walkers.filter(func(one): return one.doing != "gone")


# Everyone hears who there isn't the money for, as it changes.
func _check_pay(seconds: float) -> void:
	_pay_in -= seconds
	if _pay_in > 0.0:
		return
	_pay_in = CHECKS_PAY
	var names := would_leave(_home().state)
	if names != _home().state.get("unpaid", []):
		_home().change({"do": "unpaid", "names": names})


# They've just got something done in one of Skills.AREAS. name can be anyone's: only staff learn.
func did(name: String, area: String) -> void:
	var walker := walker_of(name)
	if not walker.is_empty():
		walker.get_or_add("did", {})[area] = true


# What they've worked since the last time goes to the areas they got something done in. Something done at their own job counts for up to
# Skills.WAITS hours, those they waited before it and then those after, so a cook who's only wanted now and then learns too. A day with nothing done
# teaches nothing.
func _learn(walker: Dictionary) -> void:
	var one: Dictionary = _home().state.get("staff", {}).get(walker.name, {})
	var did: Array = walker.get("did", {}).keys()
	var areas := Skills.learns(one, did)
	var hour: float = walker.get("hour", 0.0)
	var long := 0.0
	if did.is_empty():
		areas = walker.get("still_in", [])
		long = minf(hour, walker.get("still", 0.0))
		if long <= 0.0:
			return
		walker.still -= long
	elif Skills.is_own(one, areas):
		long = minf(walker.get("learning", 0.0), Skills.WAITS)
		walker.learning = long
		walker.still = Skills.WAITS - long
		walker.still_in = areas
	else:
		long = minf(hour, 1.0)
	walker.learning = maxf(walker.get("learning", 0.0) - long, 0.0)
	walker.hour = 0.0
	walker.erase("did")
	if not one.is_empty():
		var now := Skills.worked(one.get("skill", {}), areas, long)
		var ups := areas.filter(func(area): return Skills.step_at(now[area]) > Skills.step(one, area))
		if now != one.get("skill", {}):
			_home().change({"do": "staff_skill", "name": walker.name, "skill": now, "ups": ups})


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
	var tills := Tills.in_zone(state, works_in(state, one))
	if works_in(state, one) != ANYWHERE and not tills.is_empty():
		return Plot.middle_of(state.builds[tills[0]]).x
	var sign := _sign()
	return Plot.middle_of(state.builds[sign]).x if sign != 0 else Plot.SIZE.x / 2.0


# Whether this hand's car found nowhere at all to park, so their card can say so. Only changes the state when it differs.
func set_no_park(name: String, is_stuck: bool) -> void:
	var one: Dictionary = _home().state.get("staff", {}).get(name, {})
	if one.is_empty() or one.get("no_park", false) == is_stuck:
		return
	one = one.duplicate()
	if is_stuck:
		one.no_park = true
	else:
		one.erase("no_park")
	_home().change({"do": "staff", "name": name, "by": "", "staff": one})


# Out of the car and off to work.
func arrived(vehicle: Dictionary) -> void:
	set_no_park(vehicle.staff, false)
	walkers.append(_new_walker(vehicle.staff, vehicle.id, Traffic._door_of(vehicle), PI / 2.0, 0.6))


func _new_walker(name: String, id: int, at: Vector2, facing: float, wait: float) -> Dictionary:
	return {"name": name, "id": id, "at": at, "facing": facing, "way": [], "doing": "to_post", "carries": "", "wait": wait, "seen": 0,
		"loads": [], "plan_in": _luck.randf() * PLANS_EVERY}


func _go_home(walker: Dictionary) -> void:
	var home := _home()
	_learn(walker)
	if walker.get("till", 0) != 0:
		_release(walker)
	walker.erase("table")
	walker.erase("bench")
	walker.erase("looking")
	walker.erase("cooking")
	walker.erase("cooked")
	if home.state.get("prepping", {}).has(walker.name):
		home.kitchen.stop(walker.name)
	_plate_back(walker)
	_let_order_go(walker)
	# Whatever they carry is put away before they set off, so nothing goes home with them.
	farm.stop(walker)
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
	# Their order's gone, or someone else is bringing it: they let it go at once, not when they get there.
	if walker.get("order", 0) != 0 and not walker.way.is_empty():
		_check_order(walker)
	if not walker.way.is_empty():
		# Nearly there, whoever's idling where they'll stand is nudged off it, so they don't stop short of them.
		if walker.doing == "to_post" and walker.way.size() <= 2:
			_make_room(walker, Vector2(walker.way[-1]) + Vector2.ONE * 0.5)
		_walk(walker, seconds)
		if walker.has("trip"):
			trips.walked(walker, seconds)
		elif walker.has("farm"):
			farm.walked(walker, seconds)
		return
	if walker.doing == "at_post":
		_make_room(walker, walker.at)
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
	if walker.has("farm") and not one.job in ["farmhand", "needed"]:
		farm.stop(walker)
	if not one.job in ["stocker", "needed"]:
		walker.erase("bench")
	# Off Whatever's needed: the till and table they were using are let go.
	if one.job != "needed":
		if walker.get("till", 0) != 0:
			_release(walker)
		walker.erase("table")
		walker.erase("looking")
		walker.erase("lot")
	if not one.job in ["counter", "needed"] and (walker.carries != "" or walker.doing == "fetching"):
		_plate_back(walker)
		walker.doing = "idle"
	if not one.job in ["counter", "needed"]:
		_let_order_go(walker)
	if one.job != "counter":
		walker.erase("cooking")
		walker.erase("cooked")
	# Whatever their job, a trip's walked to the end before anything else, so nothing else takes over its way.
	if walker.has("trip"):
		trips.work(walker)
		return
	if one.job == "stocker":
		_stock(walker)
		return
	if one.job == "farmhand":
		_farm(walker, one)
		return
	# An order they're telling or carrying is seen through before anything else.
	if walker.get("order", 0) != 0:
		_carry_order(walker)
		return
	if walker.doing == "fetching":
		_take_plate(walker)
		return
	if one.job == "needed":
		_needed(walker, one)
		return
	if walker.has("cooking"):
		_cook(walker, one)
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
	if one.job == "counter" and not works(walker, post_id):
		# Someone else works this till: a plate they hold (the till changed hands mid-fetch) goes back, then they lend a hand.
		if walker.carries != "":
			_plate_back(walker)
			walker.wait = 0.5
			return
		if Dishes.is_behind(state, post, walker.at):
			walker.doing = "aside"
			_go_to(walker, _aside(_spot_at(walker, one, post), post))
			walker.wait = 0.5
			return
		walker.doing = "idle"
		var zone := Zones.zone_of(state, post_id)
		_help(walker, zone if Zones.serves(state, zone) else 0, Plot.middle_of(post))
		walker.wait = 0.5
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
# tidying up, the first that gives a trip they can set off on. With nothing to carry they work at a bench with something queued,
# or else wait, and after a while step over by the Help Wanted sign, out of the way.
func _stock(walker: Dictionary) -> void:
	var state := _home().state
	var one: Dictionary = state.staff.get(walker.name, {})
	if walker.get("plan_in", 0.0) > 0.0:
		if not bench_hands.work(walker, one):
			walker.doing = "idle"
		return
	walker.plan_in = PLANS_EVERY
	if _looks_again(walker):
		var zones := zones_for(state, one)
		var zone := works_in(state, one)
		var runs := _bin_runs(state, walker, zone)
		var plans := [
			runs[0],
			func() -> Dictionary: return Stocking.plan(state, walker.at, trips.held, zones),
			runs[1],
			func() -> Dictionary: return Stocking.tidy(state, walker.at, trips.held, zone),
		]
		for plan: Callable in plans:
			var trip: Dictionary = plan.call()
			if trip.is_empty():
				continue
			trips.start(walker, trip)
			if walker.has("trip"):
				return
	if bench_hands.work(walker, one):
		return
	walker.doing = "idle"
	_step_over(walker)


# The two bin runs for a Stocker or a Whatever's needed hand who works in zone (ANYWHERE: the whole land), as callables: the
# rotten and burnt food off the shops' storage first, then off any storage. A zoned one only takes from their zone's storage,
# and from piles and pallets standing on its tiles (they're always zone 0 in the index, but a plate with nowhere to go is
# put down beside whoever held it when the back store has no room, so in a zone that's where it lands). Rotten food in the
# back store itself is still binned only by Anywhere staff, a helper near it, or a player.
func _bin_runs(state: Dictionary, walker: Dictionary, zone: int) -> Array:
	var shops := Stocking.shop_storage(state)
	var only: Variant = null
	if zone != ANYWHERE:
		var mine := {}
		for id in Zones.storage_in(state, zone):
			mine[id] = true
		for id in Zones.index(state).get(0, {}).get("loose", []):
			if Zones.zone_at(state, Zones.cell_of(state, state.builds[id])) == zone:
				mine[id] = true
		var theirs := {}
		for id in shops:
			if mine.has(id):
				theirs[id] = true
		shops = theirs
		only = mine
	return [
		func() -> Dictionary: return Stocking.bin_run(state, walker.at, trips.held, shops) if not shops.is_empty() else {},
		func() -> Dictionary: return Stocking.bin_run(state, walker.at, trips.held, only),
	]


# A Farmhand waters, picks and plants in their zone's gardens and every field (Farmhands). With nothing to do they look again
# every PLANS_EVERY, and after a while step over by the Help Wanted sign, as a Stocker does.
func _farm(walker: Dictionary, one: Dictionary) -> void:
	# Off shift, they're on their way home.
	if not is_on(one, _home().state.hour):
		return
	if walker.doing == "idle" and walker.get("plan_in", 0.0) > 0.0:
		_step_over(walker)
		return
	if not farm.work(walker, one):
		walker.plan_in = PLANS_EVERY
		_step_over(walker)


# Whether to look for a trip: something on the plot has changed since they last looked, or it's been a while. Counts the
# round when they do.
func _looks_again(walker: Dictionary) -> bool:
	# One plan a step, whatever the crew: anyone else tries again next step.
	if _planned:
		walker.plan_in = 0.0
		return false
	var home := _home()
	if home.plan_marker == walker.get("marker", -1) and walker.get("since", 0.0) < REPLANS_AFTER:
		return false
	walker.marker = home.plan_marker
	walker.since = 0.0
	trips.plans_made += 1
	_planned = true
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
		if not works(walker, post_id):
			return
		if post.get("waiting", 0) <= 0 and post.get("ticket") == null:
			return
	# An order to make there that's never been refused there (cheap: it reads the orders), at any hour. One refused there
	# before is looked at again (the step's slow look) once _order_at lets it, at most every PLANS_EVERY, and only if it
	# could be made now do they go back: else they'd be back and off again with every plate taken from a full fridge. Or,
	# every PLANS_EVERY, a dish wanted.
	elif _home().service.make_next(post_id, _unmade.get(post_id, {})) == "":
		var again := _order_at(post_id) if not _planned else ""
		if again == "" or not _look_to_make(walker, post_id, again):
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


# Players come first, but for whoever's only standing there (see Idlers).
func _is_player_at(one: Dictionary, post: Dictionary) -> bool:
	var home := _home()
	for name in home.state.people:
		if not home.state.people[name].get("here", false) or not home.has_spot(name):
			continue
		var at := home.spot_of(name)
		if one.job == "counter" and Dishes.is_behind(home.state, post, at) and not home.idlers.is_idle(name):
			return true
		if one.job == "prep" and home.state.get("prepping", {}).get(name, {}).get("id", 0) == one.post:
			return true
	return false


# The same for a till or prep table whoever's asking: one of us here behind a serving spot, or prepping at this table.
func _is_player_at_build(id: int, post: Dictionary) -> bool:
	var home := _home()
	var is_serving := Dishes.is_serving_spot(home.state, post)
	for name in home.state.people:
		if not home.state.people[name].get("here", false) or not home.has_spot(name):
			continue
		if is_serving and Dishes.can_serve_from(home.state, post, home.spot_of(name)) and not home.idlers.is_idle(name):
			return true
		if not is_serving and home.state.get("prepping", {}).get(name, {}).get("id", 0) == id:
			return true
	return false


# Whoever's idle where they're about to work, or are working, is nudged a step aside.
func _make_room(walker: Dictionary, spot: Vector2) -> void:
	var home := _home()
	var one: Dictionary = home.state.get("staff", {}).get(walker.name, {})
	for id: int in [walker.get("till", 0), walker.get("table", 0), walker.get("bench", 0), walker.get("cooking", 0), one.get("post", 0)]:
		var post: Dictionary = home.state.builds.get(id, {})
		if not post.is_empty() and Plot.far_from(spot, Plot.area(post)) <= 1.5:
			home.idlers.nudge_from(spot, post, walker)
			return


func _spot_at(walker: Dictionary, one: Dictionary, post: Dictionary) -> Vector2:
	if Dishes.is_serving_spot(_home().state, post):
		return _behind_spot(post)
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
		# An order ticket is only taken, never handed a plate.
		if ticket != null and not ticket.get("order", false) and ticket.get("dish", "") == walker.carries and is_servable(walker):
			home.kitchen.hand_over(walker.name, id, plate_of(walker))
			walker.carries = ""
			walker.erase("plate")
		else:
			_plate_back(walker)
		walker.wait = 0.5
		return
	if ticket == null:
		# Nobody queueing: a hand for the shop the counter serves. At a till that takes orders only, first an order to tell
		# or carry out.
		if counter.get("waiting", 0) == 0:
			var one: Dictionary = home.state.get("staff", {}).get(walker.name, {})
			if one.get("job", "") == "counter" and Tills.takes_orders(home.state, id) and _start_order(walker, one):
				return
			var zone := Zones.zone_of(home.state, id)
			_help(walker, zone if Zones.serves(home.state, zone) else 0, Plot.middle_of(counter))
			if walker.has("trip"):
				return
		walker.wait = 0.5
		return
	# They take a moment to see it.
	if walker.seen != ticket.id:
		walker.seen = ticket.id
		walker.wait = _serves_after(walker)
		return
	# Goods come off the shelf, so there's nothing to fetch.
	if ticket.has("item"):
		home.kitchen.hand_over_goods(walker.name, id)
		walker.wait = 0.5
		return
	# An order's only taken, never fetched for. Out of it there, they say so, and take a fresh moment over what's chosen
	# instead.
	# Taking it works the orders out, as slow as a plan: with this step's look had, next step.
	if ticket.get("order", false):
		if _planned:
			return
		_planned = true
		var was_out: bool = ticket.get("out", false)
		home.service.at_till(walker.name, id)
		walker.wait = _serves_after(walker) if was_out else 0.5
		return
	var fridge := _plates_with(counter, ticket.dish, walker.at)
	# None to give them: if it can be made, someone's called to make it (_call_cooks).
	if fridge.is_empty():
		home.service.plated(id)
		walker.wait = 1.0
		return
	walker.doing = "fetching"
	walker.counter = id
	walker.fridge = fridge.id
	walker.dish = ticket.dish
	walker.way = fridge.way


# A player's made a Good one of this. Any Old hand can from now on.
func showed(player: String, dish: String) -> void:
	var home := _home()
	var state := home.state
	if player in state.get("showed", {}).get(dish, []).map(func(by): return Whose.now(state, by)):
		return
	var able: Array = [] if state.get("showed", {}).has(dish) else state.get("staff", {}).keys().filter(func(name): return Skills.step(state.staff[name], Skills.KITCHEN) == Skills.OLD_HAND)
	home.change({"do": "showed", "dish": dish, "player": player, "to": able})


func _serves_after(walker: Dictionary) -> float:
	return Skills.serves_after(_home().state.get("staff", {}).get(walker.name, {}))


# How fast they walk: quicker with stock or in the garden, the more they've done of it.
func _walks(walker: Dictionary) -> float:
	var area := Skills.STOCK if walker.has("trip") else Skills.GARDEN if walker.has("farm") else ""
	return WALK if area == "" else Skills.walks(_home().state.get("staff", {}).get(walker.name, {}), area)


# The plate in their hands can be handed over: it's not a hot dish, or it's still hot.
static func is_servable(walker: Dictionary) -> bool:
	return not Dishes.is_hot(walker.carries) or Hot.plate_is_hot(plate_of(walker))


# The plate in their hands, as Plates has them. One with nothing said about it was made today, and a hot one's cold.
static func plate_of(walker: Dictionary) -> Dictionary:
	return walker.get("plate", {"dish": walker.carries, "day": Ages.today})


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
	# Who it's for: the order they're carrying out, or whoever's at the front of the counter.
	var who: int = walker.get("order", 0)
	var ticket: Variant = home.state.builds.get(walker.get("counter", 0), {}).get("ticket")
	if who == 0 and ticket is Dictionary:
		who = ticket.id
	var out := Kitchen.plate_out(fridge, walker.dish, home.thanks.first_of.bind(walker.dish, who))
	if not out.is_empty():
		home.set_build(walker.fridge, {"slots": out.slots})
		walker.carries = walker.dish
		walker.from = walker.fridge
		walker.plate = Kitchen.in_hand(out, home.state)
		# For a waiting customer: the plate in hand claims their order, or else the oldest other of the dish they could
		# bring, or it goes back.
		if walker.get("order", 0) != 0:
			if not home.service.claim(walker.name, walker.order):
				walker.order = _other_order(walker)
				if walker.order == 0 or not home.service.claim(walker.name, walker.order):
					_plate_back(walker)
					_let_order_go(walker)
					walker.doing = "idle"
			if walker.get("order", 0) != 0:
				walker.doing = "to_customer"
	walker.wait = 0.6


# The plate in their hands into a fridge, as if it hadn't been taken: as old as it was. Back where it came from, else
# another fridge the counter fetches from, else the nearest fridge on the land, each one finished, set for the dish and with
# room. A hot plate goes back to a hotbox, never hotter than it was, while Hot.can_go_back. Their hands are empty after.
# Gives false when it had nowhere to go: it never makes rotten food itself (see _plate_back and put_plates_back).
func _put_back(walker: Dictionary) -> bool:
	if walker.carries == "":
		return true
	var state := _home().state
	var plate := plate_of(walker)
	var order := plate_order(state, walker)
	walker.carries = ""
	walker.erase("plate")
	for id: int in order:
		if _plate_into(id, plate):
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
# not a finished fridge, isn't set for the dish, someone's carrying it, or it's full. A hot plate goes only in a
# hotbox, drying when it would have (Plates.like), and only while Hot.can_go_back.
static func plate_in(state: Dictionary, id: int, plate: Dictionary) -> Dictionary:
	var dish: String = plate.dish
	var fridge: Dictionary = state.builds.get(id, {})
	if not fridge.get("what", "") in Dishes.plates_in(dish) or fridge.get("left", 0) > 0 or not fridge.has("slots") or not Storing.wants(fridge, dish) \
			or Homestead.carried_by(state, id) != "":
		return {}
	if Dishes.is_hot(dish) and not Hot.can_go_back(plate):
		return {}
	return Kitchen.plate_in(fridge, plate)


# The counter the plate in their hands was fetched for: the one they set off from, or else the one they work at. 0 for none.
static func counter_of(state: Dictionary, walker: Dictionary) -> int:
	if walker.has("counter"):
		return walker.counter
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	return Dishes.spot_for(state, one.post) if one.get("job", "") == "counter" else 0


# A plate into this fridge, or a hot one into this hotbox, if it's a finished one on the land, set for the dish, with room.
# Gives whether it went in.
func _plate_into(id: int, plate: Dictionary) -> bool:
	var into := plate_in(_home().state, id, plate)
	if into.is_empty():
		return false
	_home().set_build(id, into)
	return true


# During the day: the plate back in a fridge (see _put_back), or with nowhere to go, rotten food now, into storage or on a pile
# beside them, and counted as gone rotten.
func _plate_back(walker: Dictionary) -> void:
	var dish: String = walker.carries
	if _put_back(walker):
		return
	var home := _home()
	home.costs.wasted({dish: 1})
	home.put_down_rotten(1, walker.at, true)
	home.today.rotted = home.today.get("rotted", 0) + 1


# At bedtime, before what's made goes rotten, the plates they're carrying go back. One with nowhere to go goes rotten now,
# as it would tonight anyway: into storage, or on a pile beside them. Gives how many went rotten, for end_day to count.
func put_plates_back() -> int:
	var rotted := 0
	for walker in walkers:
		var dish: String = walker.carries
		if not _put_back(walker):
			rotted += 1
			_home().costs.wasted({dish: 1})
			_home().put_down_rotten(1, walker.at, true)
	return rotted


# A save never has plates in anyone's hands: into the copy only, never through change, so the walkers carry on as they
# were. Each into a fridge of the copy's as _put_back would, else it's rotten food. Gives the rotten food as loads for
# Trips.put_back_in to pile: [{item, many, from, cell, like}].
func put_plates_in(copy: Dictionary) -> Array:
	var out := []
	for walker in walkers:
		if walker.get("carries", "") == "":
			continue
		var plate := plate_of(walker)
		var at: Vector2 = walker.at
		var went := false
		for id: int in plate_order(copy, walker):
			var into := plate_in(copy, id, plate)
			if not into.is_empty():
				copy.builds[id].slots = into.slots
				went = true
				break
		if not went:
			out.append({"item": Ages.ROTTEN, "many": 1, "from": 0, "cell": Vector2i(at.floor()), "like": {}})
	return out


# What they've got in their arms that goes in a dish, and any plates: {item: how many}. Every PC's told (in_arms), so nothing comes off a menu
# while it's being carried in.
func in_arms() -> Dictionary:
	var out := {}
	for walker in walkers:
		for load: Dictionary in walker.get("loads", []):
			if _goes_in_dishes(load.item):
				out[load.item] = out.get(load.item, 0) + load.many
		var plate: String = walker.get("carries", "")
		if Dishes.is_dish(plate):
			out[plate] = out.get(plate, 0) + 1
	return out


static var _IN_DISHES := {}


static func _goes_in_dishes(item: String) -> bool:
	if _IN_DISHES.is_empty():
		for dish: String in Dishes.ALL + Dishes.CUT:
			_IN_DISHES[dish] = true
			_IN_DISHES.merge(Dishes.takes(dish))
	return _IN_DISHES.has(item)


# At bedtime, the goods they're carrying are put away too, and what they've done since the last whole hour is counted.
func put_goods_away() -> void:
	for walker in walkers:
		_learn(walker)
		farm.stop(walker)
		trips.put_away_now(walker)


func _prep(walker: Dictionary, id: int, table: Dictionary) -> void:
	var home := _home()
	walker.wait = 1.0
	if home.state.get("prepping", {}).has(walker.name):
		return
	# What's ordered first, at any hour. The look at it is this step's slow look: on it, refused or with someone else's
	# look had already, the step's over, and a refused one is left (_order_at) so what's wanted gets its turn.
	if _order_at(id) != "":
		if _planned:
			walker.wait = 0.0
		else:
			_make_order(walker, id)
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
	if menu.is_empty():
		return ""
	# The storage near the table is looked for once (it's the slow part on a big land), for both the fridges and what's cooked
	# from, and what's in it is only counted for a dish that's low with room for it, and then without copying anything.
	var near := Homestead.storage_for(state, Plot.middle_of(table), true)
	var fridges := Kitchen.fridges(state, table, near)
	var have := {}
	for dish in menu:
		have[dish] = fridges.reduce(func(sum, id): return sum + Bag.count(state.builds[id].slots, dish), 0)
	menu.sort_custom(func(a, b): return have[a] < have[b])
	var cooks_from: Variant = null
	var counted := {}
	for dish in menu:
		# Fried dishes are made at a fryer, not a prep table.
		if not Dishes.RECIPES.has(dish):
			continue
		var recipe: Dictionary = Dishes.RECIPES[dish]
		if have[dish] >= recipe.gives * LOW:
			continue
		if fridges.reduce(func(sum, id): return sum + Bag.room_for(state.builds[id].slots, dish), 0) < recipe.gives:
			continue
		if cooks_from == null:
			cooks_from = Kitchen.cooks_from(state, table, null, near)
		var has_all := true
		for item in recipe.takes:
			if not counted.has(item):
				counted[item] = _count_in(state, name, cooks_from, item)
			if counted[item] < recipe.takes[item]:
				has_all = false
				break
		if has_all:
			return dish
	return ""


# How many of item someone has to cook with: what they carry (staff carry nothing) and what's in ids, as Pockets.count gives.
static func _count_in(state: Dictionary, name: String, ids: Array, item: String) -> int:
	var many := Carry.count(state.people[name], item) if state.people.has(name) else 0
	for id in ids:
		many += Bag.count(state.builds[id].slots, item)
	return many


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
	# Stopped partway onto the spot's own tile, there's still the last step to take.
	walker.way = [goal] if way == null or way.is_empty() else way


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
	walker.at = home.crowd.next_spot(walker, to, _walks(walker), seconds, home.traffic.crowd_others(), home.in_the_way(), home.traffic.vehicles)
	if (walker.at - walker.aside).distance_to(to) <= 0.02:
		walker.way.pop_front()
		Crowd.arrived(walker)


# Applying for work.

# The finished Help Wanted sign, kept while the zones' index stays the same object (a build coming, going, moving or being
# finished makes it again), as Stocking.bins is: _applicants asks every step, and going through every build on a big land
# took about 1 ms a step.
var _sign_is := 0
var _sign_from: Array = []


func _sign() -> int:
	var state := _home().state
	var index := Zones.index(state)
	if not _sign_from.is_empty() and is_same(_sign_from[0], index) and is_same(_sign_from[1], state.builds):
		return _sign_is
	_sign_is = 0
	for id in state.builds:
		if state.builds[id].what == "help_wanted" and state.builds[id].left <= 0:
			_sign_is = id
			break
	_sign_from = [index, state.builds]
	return _sign_is


# How many can work here for now, whatever the size of the crew: one in the first chapter and one more each chapter, so staff
# help out rather than run the place. Everything's open on land with no chapters (Unlocks.is_on). Staff from before the limit
# all stay, but nobody else can be hired till there's room.
static func most(state: Dictionary) -> int:
	return clampi(int(state.get("chapter", 1)), 1, MOST) if Unlocks.is_on(state) else MOST


static func is_full(state: Dictionary) -> bool:
	return state.get("staff", {}).size() >= most(state)


static func full_words(state: Dictionary) -> String:
	var room := most(state)
	if room == MOST:
		return FULL
	return (FULL_OVER if state.get("staff", {}).size() > room else FULL_YET) % room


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
				home.voices.say(app.id, home.voices.one_of(StaffLines.ASKS))
		return
	var sign := _sign()
	if sign == 0 or is_full(state) or state.hour < APPLIES_FROM.x or state.hour >= APPLIES_FROM.y:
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
	else:
		_be_new(car)
	if by != "":
		car.by = by
	return car


# A stranger after work is never called what anyone here is, or anyone we know: a name comes with a number, so they get
# another number till it's a new first name, or after NAME_TRIES (with a lot of people known), at least a new name.
func _be_new(car: Dictionary) -> void:
	var home := _home()
	var state := home.state
	var firsts := {}
	for name: String in _names_taken():
		firsts[Names.first_of(name).to_lower()] = true
	for i in NAME_TRIES:
		var name := RestTalk.name_of(state, car.id)
		if not state.get("known", {}).has(car.id) and not firsts.has(Names.first_of(name).to_lower()):
			return
		car.id = home.traffic.new_id()


# {name: true} for everyone here and everyone we know, but whoever has this number.
func _names_taken(but := 0) -> Dictionary:
	var state := _home().state
	var out := {}
	for name: String in state.people.keys() + state.get("staff", {}).keys() + state.get("prepping", {}).keys():
		out[name] = true
	for id: int in state.get("known", {}):
		if id != but:
			out[RestTalk.name_of(state, id)] = true
	return out


# They're by the sign now.
func waiting(shopper: Dictionary, sign: int) -> void:
	_until_ask = 0.0
	_home().change({"do": "applicant", "applicant": {"id": shopper.id, "name": RestTalk.name_of(_home().state, shopper.id), "sign": sign}})


func interview(id: int) -> Array:
	return [
		{"who": "them", "mood": "happy", "says": _home().voices.one_of(StaffLines.APPLIES)},
		{"who": "them", "mood": "plain", "says": "I can take orders at a counter, make food at a prep table or keep the shops stocked. It'd be $%d an hour, paid at the end of the day." % WAGE},
		{"who": "me", "choices": [
			{"mood": "happy", "says": "You're hired. Can you start now?", "does": "hire", "then": [
				{"who": "them", "mood": "happy", "says": _home().voices.one_of(StaffLines.HIRED)}]},
			{"mood": "plain", "says": "Not right now, sorry.", "then": [
				{"who": "them", "mood": "plain", "says": _home().voices.one_of(StaffLines.NOT_HIRED)}]}]},
	]


func hire(by: String, id: int) -> String:
	var home := _home()
	var state := home.state
	var app: Dictionary = state.get("applicant", {})
	if app.is_empty() or app.id != id:
		return NOBODY
	if is_full(state):
		return full_words(state)
	var shopper := home.traffic.shopper(id)
	if shopper.is_empty():
		return NOBODY
	var name := Names.unused(app.name, id, _names_taken(id))
	var start := floori(state.hour)
	# Whatever they drive to work from now on, they're who they were when they were hired.
	Known.remember(home, id, home.traffic._car_of(shopper).get("kind", "car"))
	Known.call_them(home, id, name)
	home.comers.hired(id)
	home.change({"do": "staff", "name": name, "by": by, "is_new": true, "staff": {"look": id, "job": "needed", "works_in": ANYWHERE, "post": 0, "start": start, "end": (start + LONGEST) % 24, "worked": 0.0, "skill": {}}})
	home.change({"do": "applicant", "applicant": {}})
	# Whoever hired them has their number now.
	if Phone.book_of(state, by).size() < Phone.MOST_CONTACTS:
		home.phone.add_contact(by, id, home.traffic._car_of(shopper).get("kind", "car"), false)
	# They get started straight away, and their car stays where it is.
	home.traffic.take_on(shopper, name)
	walkers.append(_new_walker(name, id, shopper.at, shopper.facing, 0.8))
	return ""


# Before someone's off the list, while it still says where they work: what they've picked goes where they'd have carried it.
func _harvest_in(name: String) -> void:
	var walker := walker_of(name)
	if not walker.is_empty():
		farm.stop(walker)


func let_go(by: String, name: String) -> String:
	var home := _home()
	if not home.state.get("staff", {}).has(name):
		return NOBODY
	_harvest_in(name)
	home.change({"do": "staff", "name": name, "by": by, "staff": {}})
	worth.forget(name)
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
			# What they made at the last one says nothing about this one.
			one.erase("days")
		one.job = fields.job
	one.erase("moved_to")
	if fields.has("works_in"):
		if not fields.works_in is int:
			return Homestead.NONSENSE
		if fields.works_in != ANYWHERE and not state.zones.has(fields.works_in):
			return Zones.GONE
		one.works_in = fields.works_in
		if works_in(state, one) != ANYWHERE and _post_zone(state, one) != one.works_in:
			one.post = 0
	if fields.has("post") and fields.post is int:
		var post: Dictionary = state.builds.get(fields.post, {})
		if post.is_empty() or not is_post_for(state, one.job, post):
			return WRONG_POST
		one.post = fields.post
		var there := _post_zone(state, one)
		if works_in(state, one) != ANYWHERE and there != 0 and there != works_in(state, one):
			one.works_in = there
			one.moved_to = there
	for hour in ["start", "end"]:
		if fields.has(hour):
			if not fields[hour] is int or fields[hour] < 0 or fields[hour] > 23:
				return Homestead.NONSENSE
			one[hour] = fields[hour]
	if posmod(one.end - one.start, 24) > LONGEST or one.end == one.start:
		return TOO_LONG
	var was: String = state.staff[name].job
	# What they've done so far was at the old one.
	if one.job != was and not walker_of(name).is_empty():
		_learn(walker_of(name))
		walker_of(name).merge({"learning": 0.0, "hour": 0.0, "still": 0.0}, true)
		one.skill = state.staff[name].get("skill", {})
	home.change({"do": "staff", "name": name, "by": by, "staff": one})
	# A new job: an order they were on is let go, and its plate put back, at once.
	var walker := walker_of(name)
	if one.job != was and walker.get("order", 0) != 0:
		_plate_back(walker)
		_let_order_go(walker)
		walker.way = []
		walker.doing = "idle"
	return ""


# At the end of the day: what they worked, from the shared wallet, and what they made us that day goes out to every PC.
# Whoever can't be paid goes. {paid, left: [names]}
func pay() -> Dictionary:
	var home := _home()
	var state := home.state
	var paid := 0
	var left := []
	var money: int = state.money
	for name in paid_first(state):
		var owed := _owed(state.staff[name])
		if owed <= money:
			money -= owed
			paid += owed
			var after := StaffWorth.after_day(state.staff[name], owed)
			if after != state.staff[name]:
				home.change({"do": "staff", "name": name, "by": "", "staff": after})
		else:
			left.append(LEFT_UNPAID % [name, owed])
			home.change({"do": "staff", "name": name, "staff": {}})
			worth.forget(name)
	if paid > 0:
		home.change({"do": "money", "money": money})
	return {"paid": paid, "left": left}


func packed() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for one in walkers:
		out.append_array(PackedFloat32Array([one.id, one.at.x, one.at.y, one.facing, Traffic.BOXES_CODE if not one.get("loads", []).is_empty() else Traffic.carry_code(one.carries), -1.0]))
	return out


# Whether this walker is working this till now: a Counter hand who keeps it, or a Whatever's-needed hand who has claimed it.
func works(walker: Dictionary, till: int) -> bool:
	var state := _home().state
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	if one.is_empty() or till == 0 or not state.builds.has(till):
		return false
	var job: String = one.get("job", "")
	if job == "counter":
		if not covers(state, one, till):
			return false
	elif job != "needed" or walker.get("till", 0) != till:
		return false
	return keeper_of(state, till, walkers) == walker.name


# Whether they're free to take something on: on shift, not leaving, hands empty, not off for a plate, not in a lot, not on
# an order.
func is_free(walker: Dictionary) -> bool:
	var state := _home().state
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	if one.is_empty():
		return false
	return is_on(one, state.hour) and walker.doing != "home" and walker.doing != "gone" and walker.carries == "" \
		and walker.doing != "fetching" and not state.get("prepping", {}).has(walker.name) and walker.get("order", 0) == 0


# Whether some free walker works this till (or a Counter hand out on an order: is_returning), or a free Whatever's-needed one with no till of their own could: one it's
# covered by who can walk to it. A till nobody can get to sends goods buyers to the honesty box.
func could_serve(till: int) -> bool:
	var state := _home().state
	for walker in walkers:
		if is_returning(walker) and works(walker, till):
			return true
		if not is_free(walker):
			continue
		if works(walker, till):
			return true
		var one: Dictionary = state.staff[walker.name]
		if one.get("job", "") == "needed" and walker.get("till", 0) == 0 and covers(state, one, till) and _can_reach(walker, till):
			return true
	return false


# Whatever's needed. A hand on this job has no post. Once a step _claim_tills gives each till with someone waiting that
# nobody works the nearest free hand it's covered by. The hand serves there until nobody's waiting; otherwise they restock
# their zone, and with nothing to carry make what's wanted at a prep table. On their walker, host only (never saved or
# sent): till, the till they've claimed, table, the prep table they're using, and lot, true while they make a lot there.

# Whether someone has had this step's slow look already: a plan (Stocking.plan, help or tidy), a Whatever's needed hand's
# wanted_dish (_ask), a make look (_make_order), taking an order or telling. One a step, whatever the crew. A Prep hand's
# wanted_dish (_prep, _call_back) has never counted, as in 1b: it can follow another's look in the same step, at most once
# a second a Prep hand.
var _planned := false
# How many times a Whatever's-needed hand has asked wanted_dish, as trips.plans_made counts plans.
var asks_made := 0
# Tills a hand standing on a tile could walk to, while what's in the way is unchanged: {Vector3i(till, x, y): true}.
var _reaches := {}
var _reaches_for := []
# Prep tables found with nothing wanted: {id: [plan_marker, hour]}. See _look_at_tables.
var _unwanted := {}


# Once a step, before anyone works. Claims that no longer hold go first. Then each till with someone waiting (or a ticket)
# that nobody works and none of us is behind gets the nearest free Whatever's-needed hand it's covered by who can walk to
# it, a tie to the earlier walker. Zones lowest first, tills lowest id first. Claims are only made while a Whatever's-needed
# hand is here.
func _claim_tills() -> void:
	var state := _home().state
	# Anyone's, as someone let go or given a new job may still hold one.
	for walker in walkers:
		if walker.get("till", 0) != 0 and not _still_claims(walker):
			_release(walker)
	var hands := walkers.filter(func(w): return state.get("staff", {}).get(w.name, {}).get("job", "") == "needed")
	if hands.is_empty():
		return
	var zones: Array = Zones.index(state).keys()
	zones.sort()
	for zone: int in zones:
		if zone == 0:
			continue
		var tills: Array = Zones.serving_in(state, zone)
		tills.sort()
		for till: int in tills:
			var build: Dictionary = state.builds[till]
			if build.left > 0 or build.get("waiting", 0) <= 0 and build.get("ticket") == null:
				continue
			if walkers.any(func(w): return works(w, till)) or _is_player_at_build(till, build):
				continue
			# Nothing to hand over yet: they're wanted at the table, not here.
			if _home().service.short.has(till):
				continue
			var middle := Plot.middle_of(build)
			# The nearest who could; one who can't get there is passed over for the next nearest.
			var passed := {}
			while true:
				var best: Dictionary = {}
				for walker in hands:
					if not passed.has(walker.name) and walker.get("till", 0) == 0 and is_free(walker) and covers(state, state.staff[walker.name], till) \
							and (best.is_empty() or walker.at.distance_to(middle) < best.at.distance_to(middle)):
						best = walker
				if best.is_empty():
					break
				if _can_reach(best, till):
					_claim(best, till)
					break
				passed[best.name] = true


# Whether their claim on a till still holds: on shift, not going home, still on Whatever's needed, the till still a finished
# serving spot in their zone that no Counter hand here keeps (Staff.keeper_of), and someone waiting, a ticket, or a plate in
# hand or being fetched. One of us behind it ends the claim, but not before a plate they have is handed over.
func _still_claims(walker: Dictionary) -> bool:
	var state := _home().state
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	var till: int = walker.get("till", 0)
	var build: Dictionary = state.builds.get(till, {})
	if one.get("job", "") != "needed" or not is_on(one, state.hour) or walker.doing in ["home", "gone"]:
		return false
	if build.is_empty() or build.left > 0 or not Dishes.is_serving_spot(state, build) or not covers(state, one, till):
		return false
	if keeper_of(state, till, walkers) != walker.name:
		return false
	if walker.carries != "" or walker.doing == "fetching":
		return true
	if _is_player_at_build(till, build) or _home().service.short.has(till):
		return false
	return build.get("waiting", 0) > 0 or build.get("ticket") != null


# Theirs now. Off on a trip, they turn back for it, putting down what they carry on the way.
func _claim(walker: Dictionary, till: int) -> void:
	walker.till = till
	walker.erase("table")
	walker.erase("bench")
	walker.erase("looking")
	walker.erase("lot")
	# Whatever walk they're on, to a table, the sign or aside, stops here: they turn for the till next.
	if not walker.has("trip"):
		walker.way = []
		return
	var spot := _behind_spot(_home().state.builds[till])
	if walker.trip.get("back", false):
		walker.trip.to = spot
	else:
		trips.go_back(walker, spot)


# The claim's over: a plate in hand goes back, one they were off to fetch is left, and if they're behind the till they step
# aside, out of the way of whoever's there or coming.
func _release(walker: Dictionary) -> void:
	var state := _home().state
	var build: Dictionary = state.builds.get(walker.get("till", 0), {})
	walker.erase("till")
	walker.way = []
	_plate_back(walker)
	_let_order_go(walker)
	if walker.doing == "fetching":
		walker.doing = "idle"
	if not build.is_empty() and Dishes.is_behind(state, build, walker.at):
		walker.doing = "aside"
		_go_to(walker, _aside(_behind_spot(build), build))


# What a Whatever's-needed hand does, after a trip and a plate to fetch: the till they've claimed; the lot they're making;
# every PLANS_EVERY a restock, or else a table with something wanted; the table; a bench with something queued (BenchHands); the
# gardens in their zone (Farmhands), a tile
# at a time, so anything before it is looked at again between tiles; or nothing, and over by the sign.
func _needed(walker: Dictionary, one: Dictionary) -> void:
	var home := _home()
	var state := home.state
	var till: int = walker.get("till", 0)
	if till != 0 and not state.builds.has(till):
		_release(walker)
		till = 0
	# A plate from a job before this one (a Counter hand moved to Whatever's needed mid-fetch) goes back first.
	if till == 0 and walker.carries != "":
		_plate_back(walker)
		walker.doing = "idle"
	if till != 0:
		farm.stop(walker)
		var build: Dictionary = state.builds[till]
		var spot := _behind_spot(build)
		if walker.at.distance_to(spot) > 0.3:
			walker.doing = "to_post"
			_go_to(walker, spot)
			return
		walker.doing = "at_post"
		walker.facing = (Plot.middle_of(build) - walker.at).angle()
		if build.get("ticket") != null or build.get("waiting", 0) > 0 or walker.carries != "":
			_counter(walker, till, build)
		else:
			_release(walker)
		return
	# A lot's finished before anything else. Once it's done they look for a restock before making another.
	if state.get("prepping", {}).has(walker.name):
		walker.lot = true
		walker.wait = 1.0
		return
	if walker.get("lot", false):
		walker.erase("lot")
		walker.erase("table")
		walker.plan_in = 0.0
		# A lot made for an order: a moment for the orders to be worked out again, so its plates are carried out before a
		# restock takes them off somewhere.
		var was_ordered: bool = walker.get("made_order", false)
		walker.erase("made_order")
		if was_ordered and not (state.get("meal_orders", {}).is_empty() and home.service.short.is_empty()):
			walker.wait = Service.RECHECKS_EVERY
			return
	# An order to tell or carry out, before a restock or a table.
	if _start_order(walker, one):
		farm.leave(walker)
		return
	# Then an ordered dish to make, before a restock or today's prep.
	if _make_for_order(walker, one):
		farm.leave(walker)
		return
	# Partway through the tables, one a step.
	if walker.has("looking") and not walker.has("table"):
		_look_at_tables(walker)
	elif not walker.has("table") and walker.get("plan_in", 0.0) <= 0.0:
		# Someone's had this step's slow look already: try again next step.
		if _planned:
			walker.doing = "idle"
			return
		walker.plan_in = PLANS_EVERY
		var tables := _tables_for(walker, one)
		if _looks_again(walker):
			# Rotten food off the zone's shop shelves first, as a Stocker does.
			var trip: Dictionary = _bin_runs(state, walker, works_in(state, one))[0].call()
			if trip.is_empty():
				trip = Stocking.plan(state, walker.at, trips.held, zones_for(state, one))
			if not trip.is_empty():
				farm.leave(walker)
				trips.start(walker, trip)
				if walker.has("trip"):
					return
		# The tables are looked at from next step on if this one's had its plan.
		if not tables.is_empty():
			walker.looking = tables
			_look_at_tables(walker)
	var table: int = walker.get("table", 0)
	if table != 0:
		farm.leave(walker)
		if _is_table_free(walker, table):
			var post: Dictionary = state.builds[table]
			var spot := _spot_at(walker, one, post)
			if walker.at.distance_to(spot) > 0.3:
				walker.doing = "to_post"
				_go_to(walker, spot)
				return
			walker.doing = "at_post"
			walker.facing = (Plot.middle_of(post) - walker.at).angle()
			# What to make is a slow look too: with this step's had, next step.
			if _planned:
				return
			# What's ordered, if there's something to make here, before what's wanted. Refused, it's left (_order_at).
			if _order_at(table) != "":
				if _make_order(walker, table):
					walker.wait = 1.0
					return
				walker.erase("table")
				walker.doing = "idle"
				return
			var dish := _ask(walker, post) if state.hour < MAKES_UNTIL else ""
			if dish != "" and home.kitchen.prep(walker.name, table, dish) == "":
				walker.wait = 1.0
				return
		walker.erase("table")
	# With no table left to look at, what we've queued at a bench and then the gardens, or the other way about, turn and turn about: a long queue
	# mustn't leave the beds dry, and there's nearly always something to do out there.
	var is_benches_turn := fposmod(_clock, TURNS * 2.0) < TURNS
	if not walker.has("looking") and is_benches_turn and bench_hands.work(walker, one):
		return
	# Then the gardens. Nothing to do there either: looked at again in PLANS_EVERY, and a harvest
	# nowhere takes is held till then, as a Farmhand does.
	if not walker.has("looking") and _clock >= walker.get("farm_at", 0.0):
		if farm.work(walker, one):
			walker.erase("bench")
			return
		walker.farm_at = _clock + PLANS_EVERY
		if walker.get("loads", []).is_empty():
			farm.leave(walker)
	if not walker.has("looking") and not is_benches_turn and bench_hands.work(walker, one):
		return
	walker.doing = "idle"
	# _step_over looks through every build for the sign, so only once it's time.
	if walker.get("idle", 0.0) >= IDLE_SECONDS:
		_step_over(walker)


# The prep tables they could make something at, nearest first (a tie to the lower id): in their Works in (any for Anywhere)
# and free for them, before MAKES_UNTIL. Nothing's asked of them yet; _look_at_tables does that.
func _tables_for(walker: Dictionary, one: Dictionary) -> Array:
	var state := _home().state
	if state.hour >= MAKES_UNTIL:
		return []
	var zone := works_in(state, one)
	var tables := []
	for each: int in ([zone] if zone != ANYWHERE else Zones.index(state).keys()):
		for id: int in Zones.prep_tables_in(state, each):
			if (zone == ANYWHERE or Zones.kitchen_zone(state, state.builds[id]) == zone) and _is_table_free(walker, id):
				tables.append(id)
	var at: Vector2 = walker.at
	tables.sort_custom(func(a, b):
		var near := at.distance_to(Plot.middle_of(state.builds[a]))
		var far := at.distance_to(Plot.middle_of(state.builds[b]))
		return near < far if near != far else a < b)
	return tables


# The next of the tables they're looking through (walker.looking), at most one wanted_dish a step across the crew, and
# never in a step someone's planned: wanted_dish looks through the table's storage, as slow as a plan on a big land. Tables
# no longer free, and those found with nothing wanted since the plot last changed (within REPLANS_AFTER), are passed over
# without asking. The first with something wanted is their table.
func _look_at_tables(walker: Dictionary) -> void:
	var home := _home()
	var state := home.state
	var looking: Array = walker.looking
	while not looking.is_empty():
		var id: int = looking[0]
		var was: Array = _unwanted.get(id, [])
		var is_known: bool = not was.is_empty() and was[0] == home.plan_marker and fposmod(state.hour - was[1], 24.0) * Day.SECONDS_AN_HOUR < REPLANS_AFTER
		if state.hour >= MAKES_UNTIL or is_known or not _is_table_free(walker, id):
			looking.pop_front()
			continue
		if _planned:
			return
		looking.pop_front()
		if _ask(walker, state.builds[id]) != "":
			_unwanted.erase(id)
			walker.table = id
			walker.erase("looking")
			return
		_unwanted[id] = [home.plan_marker, state.hour]
		break
	if looking.is_empty():
		walker.erase("looking")


# wanted_dish, counted as this step's slow look.
func _ask(walker: Dictionary, table: Dictionary) -> String:
	_planned = true
	asks_made += 1
	return wanted_dish(_home(), walker.name, table)


# A finished prep table nobody else (staff or us) is making something at, that's not the post of a Prep hand who's here and no
# other walker's table.
func _is_table_free(walker: Dictionary, id: int) -> bool:
	var state := _home().state
	var build: Dictionary = state.builds.get(id, {})
	if build.is_empty() or build.left > 0 or build.what != "prep_table":
		return false
	var prepping: Dictionary = state.get("prepping", {})
	for name: String in prepping:
		if name != walker.name and prepping[name].get("id", 0) == id:
			return false
	return not walkers.any(func(w):
		if w.name == walker.name:
			return false
		var one: Dictionary = state.get("staff", {}).get(w.name, {})
		if one.get("job", "") == "prep" and one.get("post", 0) == id and not w.doing in ["home", "gone"]:
			return true
		return w.get("table", w.get("cooking", 0)) == id)


# Where someone serving at a counter or bell stands: the middle of the tile behind it.
func _behind_spot(build: Dictionary) -> Vector2:
	return Vector2(Vector2i(Dishes.behind(_home().state, build).floor())) + Vector2.ONE * 0.5


# Whether they could walk from where they are to stand behind this till. A way found is remembered until what's in the way
# changes: it's worked out again (anything built, moved or taken down, walls, floors) or a car parks or leaves. Sales and
# queues don't touch it. One that isn't there is cheap to ask about again anyway, since Plot.way remembers where it's looked.
func _can_reach(walker: Dictionary, till: int) -> bool:
	var home := _home()
	var blocked := home.in_the_way()
	if _reaches_for.size() != 2 or not is_same(_reaches_for[0], blocked) or _reaches_for[1] != blocked._cars_changed:
		_reaches.clear()
		_reaches_for = [blocked, blocked._cars_changed]
	var from := Vector2i(walker.at.floor())
	var key := Vector3i(till, from.x, from.y)
	if _reaches.has(key):
		return true
	var goal := Vector2i(_behind_spot(home.state.builds[till]).floor())
	if Plot.way(from, {goal: true}, blocked) == null:
		return false
	_reaches[key] = true
	return true


# Orders: telling a waiting customer their dish is Out of it, and carrying a plate out to them. On their walker, host only
# (never saved or sent): order, the customer they're telling, fetching for or carrying to, and telling, true while it's to
# tell them. Staff never tell for an order whose till is gone: that's left for us.

# How many times _next_order has looked, for tests.
var orders_looked := 0


# An order for them now (see _next_order), set on their walker and started on. Gives whether there was one.
func _start_order(walker: Dictionary, one: Dictionary) -> bool:
	if _home().state.get("meal_orders", {}).is_empty():
		return false
	var id := _next_order(walker, one)
	if id == 0:
		return false
	walker.order = id
	walker.telling = _home().state.meal_orders[id].state == MealOrders.OUT
	walker.erase("table")
	walker.erase("looking")
	walker.erase("helping")
	walker.doing = "idle"
	_carry_order(walker)
	return true


# Whether this order's one for them: a Counter hand's, at a till that takes orders only, its orders; a Whatever's needed
# hand's, an order whose till they cover, or with the till gone, one in the zone they work in (any, Anywhere).
func _is_in_scope(walker: Dictionary, one: Dictionary, order: Dictionary) -> bool:
	var state := _home().state
	match one.get("job", ""):
		"counter":
			var till: int = Dishes.spot_for(state, one.post) if _has_post(state, one) else 0
			return till != 0 and order.till == till and Tills.takes_orders(state, till)
		"needed":
			if state.builds.has(order.till):
				return covers(state, one, order.till)
			var zone := works_in(state, one)
			return zone == ANYWHERE or zone == order.zone
	return false


# {customer id: true} for the orders other walkers are on.
func _others_orders(walker: Dictionary) -> Dictionary:
	var out := {}
	for other in walkers:
		if other != walker and other.get("order", 0) != 0:
			out[other.order] = true
	return out


# The order they'd see to next, in their scope (_is_in_scope): the oldest Out of it one nobody's telling whose till still
# stands, then the oldest Ready one nobody's bringing and no other walker is on. 0 for none. A Whatever's needed hand with
# nothing else to do looks every step while orders wait, so it goes through the orders once, asking whether a till's in
# scope once a till.
func _next_order(walker: Dictionary, one: Dictionary) -> int:
	orders_looked += 1
	var state := _home().state
	var orders: Dictionary = state.get("meal_orders", {})
	if orders.is_empty():
		return 0
	var others := _others_orders(walker)
	var unreachable: Dictionary = walker.get("unreachable", {})
	var scope := {}
	# [id, n] of the oldest of each.
	var out := [0, 0]
	var ready := [0, 0]
	for id: int in orders:
		var order: Dictionary = orders[id]
		var is_out: bool = order.state == MealOrders.OUT
		if not is_out and (order.state != MealOrders.READY or order.by != ""):
			continue
		var has_till: bool = state.builds.has(order.till)
		if (is_out and not has_till) or others.has(id):
			continue
		var best: Array = out if is_out else ready
		if best[0] != 0 and (order.n > best[1] or order.n == best[1] and id > best[0]):
			continue
		if unreachable.has(id) and unreachable[id] == _reach_key(id, order):
			continue
		var is_ours: bool
		if has_till:
			if not scope.has(order.till):
				scope[order.till] = _is_in_scope(walker, one, order)
			is_ours = scope[order.till]
		else:
			is_ours = _is_in_scope(walker, one, order)
		if is_ours:
			best[0] = id
			best[1] = order.n
	return out[0] if out[0] != 0 else ready[0]


# The oldest other order of the dish in their hands nobody's bringing, in their scope, that no other walker is on. 0 for none.
func _other_order(walker: Dictionary) -> int:
	var state := _home().state
	var one: Dictionary = state.get("staff", {}).get(walker.name, {})
	var orders: Dictionary = state.get("meal_orders", {})
	var others := _others_orders(walker)
	for id: int in MealOrders.in_order(orders):
		var order: Dictionary = orders[id]
		if id != walker.get("order", 0) and order.dish == walker.carries and order.by == "" and not others.has(id) \
				and _is_in_scope(walker, one, order):
			return id
	return 0


# Off the order they were on: what it was is forgotten. The plate in their hands, if any, is left to the caller.
func _let_order_go(walker: Dictionary) -> void:
	walker.erase("order")
	walker.erase("telling")


# Whether the order they're on still wants them: it's still waiting, nobody else is bringing it, it's still Out of it if
# they're to tell, the plate in their hands can still be handed over (not a hot one gone cold), and (with nothing in their
# hands yet) nobody's queueing at the till they serve. If not, a plate in hand goes back (_plate_back) and they stop where
# they are. Gives whether it does.
func _check_order(walker: Dictionary) -> bool:
	var order: Dictionary = _home().state.get("meal_orders", {}).get(walker.order, {})
	if not order.is_empty() and order.by in ["", walker.name] and (order.state == MealOrders.OUT or not walker.get("telling", false)) \
			and (walker.carries == "" and not _is_wanted_back(walker) or walker.carries != "" and is_servable(walker)):
		return true
	_plate_back(walker)
	_let_order_go(walker)
	walker.way = []
	walker.doing = "idle"
	return false


# Seeing an order through. Telling: over to where the customer waits, and they're told (Service.tell). Carrying: to the
# store its plate's in, as a counter's fetch goes, the plate taken (which claims the order: _take_plate), then over to the
# customer, within Homestead.REACH, and it's brought (Service.bring). The order gone, someone else bringing it, no plate
# there, the customer gone, out of reach or refusing it, or the till gone before they're told: the plate goes back and the
# order's let go.
func _carry_order(walker: Dictionary) -> void:
	var home := _home()
	var state := home.state
	if not _check_order(walker):
		return
	var id: int = walker.order
	var order: Dictionary = state.meal_orders[id]
	if walker.doing == "fetching":
		_take_plate(walker)
		if walker.carries == "" and walker.get("order", 0) != 0:
			# Nothing there for it when they got there.
			_let_order_go(walker)
			walker.doing = "idle"
		return
	var is_telling: bool = walker.get("telling", false)
	if not is_telling and walker.carries == "":
		if order.state != MealOrders.READY or order.plate == 0 or not state.builds.has(order.plate):
			_let_order_go(walker)
			walker.doing = "idle"
			return
		# Somewhere they can't walk to, the fridge or the customer: left until what's in the way changes.
		var way: Variant = _way_to_store(walker, order.plate)
		var spot: Variant = home.traffic.customer_spot(id)
		if way == null or spot == null or _way_to_customer(walker, spot) == null:
			_cant_reach(walker, id, order)
			return
		# So _plate_back tries the stores of the order's till.
		walker.counter = order.till
		walker.fridge = order.plate
		walker.dish = order.dish
		walker.doing = "fetching"
		walker.way = way
		return
	var spot: Variant = home.traffic.customer_spot(id)
	# Gone, or the till's gone since they set off to tell, and that's left for us.
	if spot == null or (is_telling and not state.builds.has(order.till)):
		_plate_back(walker)
		_let_order_go(walker)
		walker.doing = "idle"
		walker.wait = 0.5
		return
	var way: Variant = _way_to_customer(walker, spot)
	if way == null:
		_cant_reach(walker, id, order)
		return
	if not way.is_empty():
		walker.doing = "to_customer"
		walker.way = way
		return
	var customer := home.traffic.shopper(id)
	if not customer.is_empty():
		walker.facing = (customer.at - walker.at).angle()
	if is_telling:
		# Telling works the orders out, as slow as a plan: with this step's look had, next step.
		if _planned:
			return
		_planned = true
		home.service.tell(walker.name, id)
	else:
		if order.by == "":
			home.service.claim(walker.name, id)
		if home.service.bring(walker.name, id) != "":
			_plate_back(walker)
	_let_order_go(walker)
	walker.doing = "idle"
	walker.wait = 0.5


# The way to beside a store, [] when they're beside it already, or null when they can't get there.
func _way_to_store(walker: Dictionary, store: int) -> Variant:
	var blocked := _home().in_the_way()
	var goals := Plot.beside(_home().state.builds[store], blocked)
	var from := Vector2i(walker.at.floor())
	if goals.has(from):
		return []
	return Plot.way(from, goals, blocked)


# The way to within Homestead.REACH of where the customer waits: [] when they're there already, or null when they can't
# get there.
func _way_to_customer(walker: Dictionary, spot: Vector2) -> Variant:
	if walker.at.distance_to(spot) <= Homestead.REACH:
		return []
	return Plot.way(Vector2i(walker.at.floor()), {Vector2i(spot.floor()): true}, _home().in_the_way())


# What reaching an order depends on: what's in the way, the cars, the store its plate's in and where its customer waits.
# While it's the same, an order they couldn't get to is passed over (_next_order).
func _reach_key(id: int, order: Dictionary) -> Array:
	var blocked := _home().in_the_way()
	return [blocked, blocked._cars_changed, order.plate, _home().traffic.customer_spot(id)]


# They can't walk to the order's fridge or customer: a plate in hand goes back, the order's let go, and it's remembered on
# their walker (unreachable, {customer id: _reach_key}, host only) so they get on with something else until that changes.
func _cant_reach(walker: Dictionary, id: int, order: Dictionary) -> void:
	_plate_back(walker)
	_let_order_go(walker)
	walker.doing = "idle"
	walker.wait = 0.5
	var orders: Dictionary = _home().state.get("meal_orders", {})
	var kept := {}
	for other: int in walker.get("unreachable", {}):
		if orders.has(other):
			kept[other] = walker.unreachable[other]
	kept[id] = _reach_key(id, order)
	walker.unreachable = kept


# A Counter hand on an order: still serving their till, as far as the queue's concerned. They're back the moment someone
# queues while there's no plate in their hands yet (_is_wanted_back), or once it's brought.
func is_returning(walker: Dictionary) -> bool:
	return walker.get("order", 0) != 0 and _home().state.get("staff", {}).get(walker.name, {}).get("job", "") == "counter"


# A Counter hand on an order whose till, the one they keep, has someone queueing or a ticket up.
func _is_wanted_back(walker: Dictionary) -> bool:
	if not is_returning(walker):
		return false
	var state := _home().state
	var till := Dishes.spot_for(state, state.staff[walker.name].get("post", 0))
	var build: Dictionary = state.builds.get(till, {})
	if build.is_empty() or (build.get("waiting", 0) <= 0 and build.get("ticket") == null):
		return false
	return works(walker, till)


# Making what's ordered. Service.make_next names the dish of the oldest Make it order a table could make. A Prep hand looks
# at their own table first, before what's wanted; a Whatever's needed hand after taking and carrying, at the first table in
# their Works in that has one, before a restock and today's prep. Staff never fry: only prep tables are asked, so a fried
# order is left for one of us. Ordered dishes are made at any hour, as someone's waiting for them.

# How many make looks (_make_order) have been had, for tests.
var make_looks := 0
# Seconds stepped, for _unmade.
var _clock := 0.0
# Ordered dishes that couldn't be made at a table (no room in the fridges, nothing to make it from, or the table in use):
# {id: {dish: [_clock then, what the look read (_looked_at), or null when kitchen.prep refused it]}}. Not plan_marker, as
# _unwanted has it: that moves on every slot change, a plate put back included, so on a busy land a refused look would be
# had again every time and what's wanted would never get its turn (Task 7 found the same of unreachable orders).
var _unmade := {}


# The dish to make here for an order (Service.make_next), or "" for none. A dish refused here is passed over, for the next
# order's: for PLANS_EVERY whatever's changed, so the step after a refusal goes on to another order, what's wanted or a
# restock; after that, until something the look read has changed, or REPLANS_AFTER has gone by. One kitchen.prep refused
# (someone at the table) only for PLANS_EVERY.
func _order_at(table: int) -> String:
	var refused: Dictionary = _unmade.get(table, {})
	var skip := {}
	while true:
		var dish := _home().service.make_next(table, skip)
		if dish == "" or not refused.has(dish):
			return dish
		var was: Array = refused[dish]
		var age: float = _clock - was[0]
		if age < PLANS_EVERY or (age < REPLANS_AFTER and was[1] != null and _is_unchanged(was[1])):
			skip[dish] = true
			continue
		refused.erase(dish)
		return dish
	return ""


# The step's one slow look, as _ask is: at a free table in their Works in (for a Prep hand, their post) with something to
# make for an order (_order_at). What the table cooks from and its fridges are found through the station's list
# (MealOrders.near_station), and the lot's made if there's room for it and enough to make it from. A Prep hand, or a
# Whatever's needed hand at the table, starts it there and then. A Whatever's needed hand somewhere else is off to the table
# (walker.table), where it's looked at again and started. Refused, it's remembered (_unmade). Gives whether they're on it.
func _make_order(walker: Dictionary, table: int) -> bool:
	var dish := _order_at(table)
	if dish == "" or _planned or not _look_to_make(walker, table, dish):
		return false
	var home := _home()
	var state := home.state
	var build: Dictionary = state.builds[table]
	var one: Dictionary = state.staff[walker.name]
	if one.job == "needed" and walker.at.distance_to(_spot_at(walker, one, build)) > 0.3:
		walker.table = table
		walker.erase("looking")
		return true
	if home.kitchen.prep(walker.name, table, dish) == "":
		_unmade.get(table, {}).erase(dish)
		if one.job == "needed":
			walker.made_order = true
		return true
	_remember_unmade(table, dish, null)
	return false


# The make look: whether there's room in the table's fridges for a lot of the dish and enough to make it from, the step's
# one slow look. Refused, it's remembered (_unmade) against what it read.
func _look_to_make(walker: Dictionary, table: int, dish: String) -> bool:
	if not Dishes.RECIPES.has(dish):
		return false
	var state := _home().state
	_planned = true
	make_looks += 1
	var build: Dictionary = state.builds[table]
	var near := MealOrders.near_station(state, table)
	var cooks_from := Kitchen.cooks_from(state, build, null, near)
	var fridges := Kitchen.fridges(state, build, near)
	var read := [table] + cooks_from + fridges
	# The station's list keeps storage with no slots yet, which holds nothing (but is read, for when it has them).
	var has_slots := func(id): return state.builds[id].has("slots")
	cooks_from = cooks_from.filter(has_slots)
	fridges = fridges.filter(has_slots)
	var recipe: Dictionary = Dishes.RECIPES[dish]
	var can: bool = fridges.reduce(func(sum, id): return sum + Bag.room_for(state.builds[id].slots, dish), 0) >= recipe.gives
	for item in recipe.takes:
		if not can or _count_in(state, walker.name, cooks_from, item) < recipe.takes[item]:
			can = false
			break
	if not can:
		_remember_unmade(table, dish, _looked_at(read))
	return can


# key: what the look read (_looked_at), or null for a kitchen.prep refused, which is only passed over for PLANS_EVERY.
func _remember_unmade(table: int, dish: String, key: Variant) -> void:
	var state := _home().state
	for id: int in _unmade.keys():
		if not state.builds.has(id):
			_unmade.erase(id)
	_unmade.get_or_add(table, {})[dish] = [_clock, key]


# What a make look read, to tell whether it could come out differently now: the zones' index (anything built, moved or
# taken down, and the zones), what's in the way (walls and floors), and each build it read as it was then.
func _looked_at(ids: Array) -> Array:
	var state := _home().state
	return [Zones.index(state), _home().in_the_way(), ids, ids.map(func(id): return state.builds.get(id))]


func _is_unchanged(was: Array) -> bool:
	var state := _home().state
	if not is_same(was[0], Zones.index(state)) or not is_same(was[1], _home().in_the_way()):
		return false
	var ids: Array = was[2]
	var builds: Array = was[3]
	for i in ids.size():
		if not is_same(state.builds.get(ids[i]), builds[i]):
			return false
	return true


# Someone at a till's front with no plate of their dish left (Service.short) has it made for them. A Prep hand at a table that
# could make it does, of their own accord (_order_at), if they're not in the middle of a lot. Or else the nearest free
# Whatever's needed hand the till's covered by goes to make it, turning back from a trip as for a till. With nobody else, the
# Counter hand keeping the till makes it themselves, then goes back and serves it (_cook). They also make what's ordered at
# a till that only takes orders, while nobody's queueing there and there's no Prep or Whatever's needed hand here to. Looked
# at once a second. Nobody's called for a dish that's being made already, or that couldn't be when last tried (_order_at).
const CALLS_EVERY := 1.0
var _calls_in := 0.0


func _call_cooks() -> void:
	var home := _home()
	var state := home.state
	if _clock < _calls_in:
		return
	_calls_in = _clock + CALLS_EVERY
	# Whether it could be made is this step's slow look (_look_to_make), so whoever's next waits for the next step.
	var short: Dictionary = home.service.short
	for till: int in MealOrders.in_order(short):
		if _planned:
			_calls_in = _clock
			return
		if state.builds.has(till):
			_call_cook(till, short[till])
	var orders: Dictionary = state.get("meal_orders", {})
	if orders.is_empty() or not walkers.any(func(w): return state.staff.get(w.name, {}).get("job", "") == "counter" and is_free(w)):
		return
	for id: int in MealOrders.in_order(orders):
		var order: Dictionary = orders[id]
		var till: Dictionary = state.builds.get(order.till, {})
		if _planned:
			return
		if order.state == MealOrders.MAKE and order.by == "" and not till.is_empty() and till.get("waiting", 0) == 0 and till.get("ticket") == null:
			_call_keeper(order.till, order)


# The tables that could make this order's dish now, nearest its till first.
func _tables_to_make(order: Dictionary) -> Array:
	var tables: Array = order.tables if order.has("tables") else MealOrders.makers_for(_home().state, order, order.dish)
	return tables.filter(func(id): return _home().state.builds.has(id) and _order_at(id) == order.dish)


func _call_cook(till: int, order: Dictionary) -> void:
	var state := _home().state
	var tables := _tables_to_make(order)
	if tables.is_empty() or _is_coming_to_make(tables):
		return
	for table: int in tables:
		for walker in walkers:
			var one: Dictionary = state.staff.get(walker.name, {})
			if one.get("job", "") == "prep" and one.get("post", 0) == table and is_free(walker) and not _is_player_at(one, state.builds[table]):
				return
	var best := {}
	var to := 0
	for table: int in tables:
		var middle := Plot.middle_of(state.builds[table])
		for walker in walkers:
			var one: Dictionary = state.staff.get(walker.name, {})
			if one.get("job", "") != "needed" or walker.get("till", 0) not in [0, till] or not is_free(walker) or not covers(state, one, till) or not _is_table_free(walker, table):
				continue
			# On their way to make something for someone else already.
			if walker.get("table", 0) != 0 and _order_at(walker.table) != "":
				continue
			if best.is_empty() or walker.at.distance_to(middle) < best.at.distance_to(middle):
				best = walker
				to = table
		if not best.is_empty():
			break
	if best.is_empty():
		_call_keeper(till, order)
		return
	# Before they drop what they're doing: refused, it's left till something there changes.
	if not _look_to_make(best, to, order.dish):
		return
	if best.get("till", 0) != 0:
		_release(best)
	farm.stop(best)
	best.table = to
	best.erase("looking")
	best.erase("lot")
	var spot := _spot_at(best, state.staff[best.name], state.builds[to])
	if best.has("trip") and best.trip.get("back", false):
		best.trip.to = spot
	elif best.has("trip"):
		trips.go_back(best, spot)
	else:
		best.way = []


# Whether someone on staff could make this order's dish now, for a line on the sign that says it's to be had: a station that
# has what it takes, with room for a lot where the till fetches from, and someone here who'd make it there. That's its own Prep
# hand; a Whatever's needed hand, who covers the till, or at one that takes orders only, whose Works in has the station; or a
# Counter hand keeping the till, who makes it when nobody else can, but never at one that takes orders only while a Whatever's
# needed hand covers the till: _call_keeper leaves it to them, whether or not their Works in has the station. Busy ones count:
# they'll get to it. Staff never fry.
# Goes by the same rules as _call_cook, _call_keeper and _make_for_order.
func could_make_now(till: int, order: Dictionary) -> bool:
	var home := _home()
	var state := home.state
	if Dishes.made_at(order.dish) != "prep_table":
		return false
	var here := []
	for walker in walkers:
		var one: Dictionary = state.get("staff", {}).get(walker.name, {})
		if not one.is_empty() and is_on(one, state.hour) and not walker.doing in ["home", "gone"]:
			here.append(one)
	if here.is_empty():
		return false
	var takes_orders := Tills.takes_orders(state, till)
	var is_left_to_them: bool = takes_orders and here.any(func(one): return one.get("job", "") == "needed" and covers(state, one, till))
	for station: int in MealOrders.makers_for(state, order, order.dish):
		var zone := Zones.kitchen_zone(state, state.builds[station])
		var would := func(one: Dictionary) -> bool:
			match one.get("job", ""):
				"prep":
					return one.get("post", 0) == station
				"needed":
					return works_in(state, one) in [ANYWHERE, zone] if takes_orders else covers(state, one, till)
				"counter":
					return covers(state, one, till) and not is_left_to_them
			return false
		if here.any(would) and MealOrders.can_make_at(state, station, order.dish) and home.service._lands_near(station, order):
			return true
	return false


# Someone's on their way to one of these tables already. One in the middle of a lot there is making something else.
func _is_coming_to_make(tables: Array) -> bool:
	var prepping: Dictionary = _home().state.get("prepping", {})
	return walkers.any(func(w): return w.get("table", w.get("cooking", 0)) in tables and not prepping.has(w.name))


# The Counter hand keeping this till makes it, if nobody here whose job it is could.
func _call_keeper(till: int, order: Dictionary) -> void:
	var state := _home().state
	var is_ticket: bool = _home().service.short.has(till)
	var tables := _tables_to_make(order)
	if tables.is_empty() or _is_coming_to_make(tables):
		return
	if not is_ticket and walkers.any(func(w):
			var one: Dictionary = state.staff.get(w.name, {})
			return one.get("job", "") == "needed" and covers(state, one, till) or one.get("job", "") == "prep" and one.get("post", 0) in tables):
		return
	for walker in walkers:
		if state.staff.get(walker.name, {}).get("job", "") != "counter" or walker.has("trip") or not is_free(walker) or not works(walker, till):
			continue
		for table: int in tables:
			if _is_table_free(walker, table):
				if _look_to_make(walker, table, order.dish):
					walker.cooking = table
					walker.way = []
				return


# A Counter hand making something for whoever's waiting, at the table they were called to (cooking), one lot, then back to
# their till.
func _cook(walker: Dictionary, one: Dictionary) -> void:
	var state := _home().state
	var table: int = walker.cooking
	if state.get("prepping", {}).has(walker.name):
		walker.cooked = true
		walker.wait = 1.0
		return
	if walker.get("cooked", false) or not _is_table_free(walker, table) or _order_at(table) == "":
		walker.erase("cooked")
		walker.erase("cooking")
		return
	# Called for an order already taken, and someone's come up to their till meanwhile: them first.
	if _home().service.short.is_empty() and state.builds.get(Dishes.spot_for(state, one.post), {}).get("waiting", 0) > 0:
		walker.erase("cooking")
		return
	var spot := _spot_at(walker, one, state.builds[table])
	if walker.at.distance_to(spot) > 0.3:
		walker.doing = "to_post"
		_go_to(walker, spot)
		return
	walker.doing = "at_post"
	walker.facing = (Plot.middle_of(state.builds[table]) - walker.at).angle()
	if _planned:
		return
	if not _make_order(walker, table):
		walker.erase("cooking")


# A Whatever's needed hand's ordered dish to make: the first free table in their Works in, nearest first, with something
# to make for an order (_order_at). Only tables that could be some order's (its station, or in its station's kitchen zone)
# are asked. Gives whether the step's done: the look had (on it or refused), or someone else's look had already this step.
# One already on their way to a table with something to make goes on there.
func _make_for_order(walker: Dictionary, one: Dictionary) -> bool:
	var state := _home().state
	var orders: Dictionary = state.get("meal_orders", {})
	if orders.is_empty():
		return false
	var current: int = walker.get("table", 0)
	if current != 0 and _is_table_free(walker, current) and _order_at(current) != "":
		return false
	var stations := {}
	for order: Dictionary in orders.values():
		if order.state == MealOrders.MAKE and order.by == "" and state.builds.has(order.station):
			stations[order.station] = true
	if stations.is_empty():
		return false
	var works := works_in(state, one)
	var zones := {}
	var tables := []
	for station: int in stations:
		var zone := Zones.kitchen_zone(state, state.builds[station])
		if zone == 0:
			tables.append(station)
		elif not zones.has(zone):
			zones[zone] = true
			tables.append_array(Zones.prep_tables_in(state, zone))
	tables = tables.filter(func(id):
		var build: Dictionary = state.builds[id]
		return build.what == "prep_table" and (works == ANYWHERE or Zones.kitchen_zone(state, build) == works) and _is_table_free(walker, id))
	var at: Vector2 = walker.at
	tables.sort_custom(func(a, b):
		var near := at.distance_to(Plot.middle_of(state.builds[a]))
		var far := at.distance_to(Plot.middle_of(state.builds[b]))
		return near < far if near != far else a < b)
	for table: int in tables:
		if _order_at(table) == "":
			continue
		if not _planned and _make_order(walker, table) and walker.get("table", 0) != table:
			walker.doing = "at_post"
			walker.wait = 1.0
			return true
		walker.doing = "idle"
		return true
	return false
