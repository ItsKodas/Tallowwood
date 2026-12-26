class_name Traffic
extends RefCounted

# The highway: who drives past, who pulls over for what's on the sign, and what they buy. The host's only. Everyone else
# gets packed(), a few times a second.

const KINDS := ["car", "car", "car", "ute", "ute", "caravan", "semi"]
# How many of each in 28 at some times of year, instead: more caravans heading north for the winter, and more cars on their holidays in summer.
# The same number of vehicles, and as many semis.
const IN_SEASON := {
	Seasons.WINTER: {"car": 12, "ute": 6, "caravan": 6, "semi": 4},
	Seasons.SUMMER: {"car": 14, "ute": 6, "caravan": 4, "semi": 4},
}
# In cells, as Highway draws them. A truck only comes with something that's been ordered.
const LENGTHS := {"car": 3.0, "ute": 3.2, "caravan": 6.4, "semi": 8.0, "truck": 4.8, "ambulance": 4.0, "tanker": 4.8}
# Vehicles come and go well past the edge of what anyone can see.
const BEYOND := 34.0
# The nearest spot to the road's end that spots_for gives, and so how far a car can look.
const LAST_SPOT := 4.0
const CRUISE := 8.5
const BRAKES := 3.2
const PICKS_UP := 2.6
# How far off a sign can be read.
const READS_FROM := 32.0
const GAP := 2.5
const SPOTS := [0.0, 8.0, -8.0, 4.0, -4.0, 2.0, -2.0, 6.0, -6.0, 12.0, -12.0, 10.0, -10.0, 14.0, -14.0, 16.0, -16.0, 20.0, -20.0]
# How far each takes to change lanes on the way in and out, and how far it rolls on straight before it stops. Long ones need
# longer.
const TURNS_IN := {"car": 6.5, "ute": 6.5, "caravan": 10.0, "semi": 12.0, "truck": 8.5, "ambulance": 7.0, "tanker": 8.5}
const ROLLS_ON := {"car": 1.5, "ute": 1.5, "caravan": 3.0, "semi": 4.0, "truck": 2.2, "ambulance": 1.6, "tanker": 2.2}
const TURNS_OUT := {"car": 6.0, "ute": 6.0, "caravan": 9.5, "semi": 12.0, "truck": 8.0, "ambulance": 6.5, "tanker": 8.0}
const STRAIGHT_OUT := 0.5
# Tiles a driver takes to get over to the land side of the near lane before a turn off the road, and back to its middle
# after coming out. A car on the road keeps left by its spot; NO_SPOT is one that isn't turning anywhere.
const KEEPS_LEFT := 10.0
const NO_SPOT := 1e9
# eases for a car just out of a spot or a car park, back on the road. Only across's DRIVING case reads it; pulling in,
# a car's eases are always set afresh by _eases.
const CAME_OUT := Vector2(-2.0, 0.0)
# Into and out of a parking bay it's slower and tighter than anywhere along the road, so a car fits beside the next bay's.
# The sharpest it turns stays under 35 degrees. See test_parking.gd.
const BAY_ROLLS_ON := 0.8
const BAY_TURNS_IN := 4.8
const BAY_TURNS_OUT := 5.3
# With bays they could use, drivers make up their mind about stopping this far before the land starts, so they can reach a
# bay at the far end.
const DECIDES_BEFORE := 14.0
# Nobody pulls out with someone this close behind, or this close in front, from bumper to bumper.
const LOOKS_BACK := 18.5
const LOOKS_AHEAD := 6.5
# An ambulance goes as soon as there's half that, and everyone lets it in.
const PUSHES_IN := 0.5
# A car leaving a car park that's waited this long at the road's edge goes with half that too. At dusk the near lane is
# rarely clear for the whole of it, and everyone behind on the one way out waits with it.
const EDGES_OUT_AFTER := 10.0
# At a stop line everyone pulls up fully first, for this long, even with nothing coming.
const STOPS_FOR := 0.7
# The longest one stopped by the road waits for Wal's cab in front of it: a little more than one cab ever stands, so one cab
# after another can't keep it there.
const WAITS_FOR_CAB := 110.0
# This far through changing lanes, it's clear of whoever's parked.
const CLEAR_AFTER := 0.62
const IN_A_HURRY := 0.6
const HALF_WIDE := 0.75
const ROOM_TO_STAND := 0.4
const ONTO_THE_GRASS := 0.6
# How many things they might stop for, out of what's gathered and again out of what's grown. Each only buys one of them, so selling
# both means more of them stop, not that they spend more.
const WANTS := 2
# How many crops there were before the seasons. See _crop_wants.
const USUAL_CROPS := 7
# About one driver in three also might stop for something from the pantry, bread most and wheat sheaves seldom. A pastry
# is one we have for sale, any of them.
const WANTS_PANTRY := 0.33
const PASTRY := "pastry"
# And about one in four would have a thunder egg, if there's one for sale.
const WANTS_EGG := 0.25
const PANTRY_ODDS := {"loaves": 6, "flour": 3, "wheat": 1, PASTRY: 5}
# How long a truck stands there before and after its pallet's down, and how far off it picks where to stop.
const UNLOADS := Vector2(1.6, 1.4)
const PICKS_FROM := 26.0
const WALK := 2.1
const SHOP_SECONDS := 1.4
const DOOR := -0.5
# How far the driver's door is in front of the middle.
const DOORS := {"car": 0.0, "ute": 0.2, "caravan": 1.8, "semi": 2.4, "truck": 1.2, "ambulance": 1.0, "tanker": 1.2}

# Nobody gets out of these to buy anything.
const AT_WORK := ["truck", "tanker", "ambulance"]
# What brings orders: goods on a pallet, and water for the tank.
const DELIVERS := ["truck", "tanker"]
# How likely someone driving past is to want a rest, by day, in the busiest time, and late. Late is when there's a fire going
# and little else to do.
const RESTS := {"day": 0.12, "busy": 0.08, "late": 0.5}
const BUSY := Vector2(17.0, 20.0)
const LATE := Vector2(20.0, 5.0)
# How many can be parked just to rest at once, in the busy time and otherwise.
const RESTING := {"busy": 1, "other": 2}
# How long a visitor sits, how far they'll walk to a seat, and how often they say something as they go.
const SITS_FOR := Vector2(30.0, 90.0)
const WALKS_TO_SIT := 22.0
const SPEAKS := 0.25
# Waiting for food, a seat at a good spot is taken over the nearest only if it's no more than this further from the till.
const GOOD_SPOT_NEARER := 3.0
# How likely someone getting up beside a find is to say something about it too, as well as whatever else they say, never
# instead of it. Each find is noticed at most once a day (today.finds_noticed), so it stays something people notice, never a
# line every visitor says.
const NOTICES_FIND := 0.35
# Someone who's just shopped may sit a while, and someone who came to rest may buy something.
const SITS_AFTER := 0.2
const SHOPS_AFTER := 0.3
# A donation box this close to the seat gets coins, from someone who liked it. One box only.
const DONATES_WITHIN := 12.0
const DONATES := Vector2i(1, 5)
const NOTE_CHANCE := 0.15
const CHECKS_EVERY := 1.0
# Honesty box payers: below BOX_FULL of the roll pay in full, then below BOX_HALF pay half, and the rest pay nothing.
const BOX_FULL := 0.80
const BOX_HALF := 0.95
# What whoever's serving is told when there's none left. What the customer says is one of CustomerLines.OUT.
const OUT := "Oh, you're out"
# Goods buyers who pay at a counter: how near someone has to be to count as able to serve, how likely they add one more of
# something else, and what they say when every line's too long.
const SERVES_WITHIN := 6.0
const ANYTHING_ELSE := 0.25
# Someone stopping for a rest with a free barbecue within easy walking distance may cook on it first, more likely at meal
# times. They bring their own food, so nothing's paid for or taken from storage. GRILLS_FOR is how long they stand there,
# and WAITS_FOR_GRILL how long they'll wait nearby for one that's in use before they go and sit. STANDS_OFF is how far
# out from its front they stand.
const GRILLS_AT_MEALS := 0.5
const GRILLS_BETWEEN := 0.2
const WALKS_TO_GRILL := 12.0
const GRILLS_FOR := 30.0
const WAITS_FOR_GRILL := 10.0
const STANDS_OFF := 0.45
# Nobody cooks in the night, from GRILLS_TO until GRILLS_FROM, or while it's raining.
const GRILLS_FROM := 7.0
const GRILLS_TO := 21.0
# Where a cook tries to stand, in quarter turns from its front: the front, then the back. Never an end: the hotplate's worked
# from a long side. If they can't stand at the front, they walk up from a tile beside where they'd stand, this near it.
const GRILL_SIDES := [0, 2]
const STEPS_UP := 1.1
# What they carry away from it, as Highway draws it: a plate of snags and bread.
const GRILLED := "grilled"
# Who's at a barbecue, holding it for themselves: on the way to it, or cooking.
const AT_GRILL := ["to_grill", "grilling"]
const GRILL_DOINGS := ["to_grill", "grilling", "to_grill_wait", "grill_wait"]

const DRIVING := 0
const PULLING_IN := 1
const PARKED := 2
const LEAVING := 3
# In a car park: driving along its way in to a space, parked in it, and backing out and driving back to the road. A car
# that's booked a space is still DRIVING on the road until it gets to where its way in starts.
const TURNING_IN := 4
const IN_SPACE := 5
const BACKING_OUT := 6
# Tiles a second in a car park, and reversing.
const IN_CAR_PARK := 3.0
const BACKS := 1.2
# How much further a space may be to walk from than the best place on the roadside, and still be taken first.
const FURTHER_OK := 6.0
# Seconds a car waits in its space for a way out before it quietly leaves the land.
const WAITS_TO_LEAVE := 30.0
# Who may park in a car space: cars and utes, but not staff, anyone after work, or the delivery truck.
const USES_SPACES := ["car", "ute"]
# A car in a car park books its way at least this far past where it could stop. A booked car on the road starts booking
# its turn off the road this far before it.
const CLAIM_MARGIN := 1.0
const CLAIMS_FROM := 12.0
# A car in a car park looks this far past where it could stop for anyone in its way. Stopped for someone this long, it
# toots and creeps up to them this fast. Nobody in its way for this long, and it's back to normal.
const SEES_AHEAD := 1.0
const CREEPS_AFTER := 3.0
const CREEP := 0.5
const CLEAR_FOR := 0.5
# It passes anyone beside its way at least this far off.
const SIDE_ROOM := 0.1
# Stuck this long, a car drives through whatever's in its way, and goes this far through at most. Moving this far since it
# began counting starts its count again.
const BACKSTOP := 10.0
const PUSHES_MOST := 12.0
const STUCK_RESET := 0.5
# Waiting on the road at its turn this long, a booked car gives up on its space and drives on.
const WAITS_AT_TURN := 90.0
const _ROUTABLE_SPACES := "routable_spaces"

# {id, kind, x, y, way, speed, cruise, doing, spot, wants, many}. A car that's booked a car space has lot, the space's id,
# and its way in as route, facings and along, with door where its driver gets out. From TURNING_IN on, at is how far
# along its route it's got, in tiles, and facing the way its nose points.
var _until_remark := RestTalk.REMARKS_EVERY * 0.3
var _until_hungry := 20.0
# Hungry drivers an hour at mealtimes, and in between while it's light.
const HUNGRY_AT_MEALS := 3.0
const HUNGRY_BETWEEN := 0.8
const MEALS := [Vector2(7.0, 9.0), Vector2(12.0, 14.0), Vector2(17.0, 19.0)]
var vehicles: Array[Dictionary] = []
# {id, at, facing, way, doing, item, many, from, wait, carries}, with the same id as their vehicle. doing is "in",
# "shopping", "to_box", "at_box", "to_queue", "queued", "back" or "gone", among others. A goods buyer also has zone (where
# from is), others (their other wants), and from picking up, till (the honesty box they pay at) or counter (the counter or
# bell they queue at), and unpaid (holding a look-alike not paid for yet: the goods leave the shelf when they pay). In a
# queue, hungry or not, they have joined, patience and patience_of (what they started with, grown for each one ahead when
# they got there), reached once they're in the line, and ticketed once they're at the front with a ticket out. Goods
# buyers there may have adds, their "Anything else?" roll, and rerouted, once they've found a line too long on reaching
# it. is_stuck means there's no way back, so they go straight through. Someone cooking has grill, the barbecue's id, and
# grill_side, where they stand at it, while they're one of GRILL_DOINGS. A hungry one has orders_only from deciding at the
# sign: whether that till took orders only then, kept whatever it's changed to since. Once their order's taken they have
# awaits, and patience and patience_of again for the food. At a seat they go "to_seat" and then "sitting", as resters do;
# standing, they have stand, the spot they're standing on, and faces, doing "to_wait" and then "awaiting". Nobody else has
# awaits, stand or faces. Someone a line on the road sign brought in has for_sign, what they came for, until they've paid for
# something or been let down, and anyone who's paid has bought. passed is {menu board: true}, the boards that have had their
# chance with them, and put_off is on anyone who gave up or found nothing left. tempted is on someone a board got a meal into
# the head of, until they go: they're never tempted twice. has_added is on someone who added shelf food at the till, so no
# board asks them again either: it's counted as they buy it, not when they next pay. paid_for is what someone it turned back
# for shelf food had in their hands already, bought. had is whose work they've paid for, and thanked is on anyone who's named
# somebody: see Thanks.
var shoppers: Array[Dictionary] = []

var _land: WeakRef
var _next_id := 1
var _until_next := [1.0, 2.5]
var _luck := RandomNumberGenerator.new()
var _until_check := 0.0
# For tests: the chance anyone cooks, whatever the hour. Less than 0 goes by the hour.
var grill_odds := -1.0
# At 0 or more, what every honesty box payer rolls, in place of luck. For tests.
var box_roll := -1.0
# At 0 or more, what every goods buyer at a counter rolls for "Anything else?", in place of luck. For tests.
var else_roll := -1.0
# At 0 or more, what every driver rolls for each lit good on the sign, and every hungry one for whether a lit dish brought
# them, in place of luck. For tests.
var sign_roll := -1.0
var came_for_roll := -1.0
# At 0 or more, what every hungry driver rolls for which dish, every goods buyer at a till with a lit menu board for adding its
# meal, and everyone walking by one for stopping, in place of luck. For tests.
var dish_roll := -1.0
var meal_roll := -1.0
var walk_roll := -1.0
# The promoted goods on offer now, as work_out_lit last had them.
var _lit_goods := []
# Where the sign's middle was then, or null (Promotion.sign_at).
var _sign_x: Variant = null
# The kinds of vehicle with a bay or car spaces they could use, as work_out_lit last had them. They read the sign before the
# land starts, as _can_decide has it, or those up the road from it would be behind them.
var _reads_early := []
# Off in tests that count the seconds things take: everyone walks at WALK, and nobody wanders, stops for a look or stretches.
var lively := true
# Seconds of walking about, for how each stranger's speed wanders.
var walked := 0.0
# Car parks. {tile: {id: how many of its points hold it}}: the tiles each car on its way in or out has booked.
var _claims := {}
# {tile: [tier, n, id]}: the waiting car with the earliest ticket that wants each tile. The tier is 0 for a car on the
# road, 1 for one on its way and 2 for one in its space, and n counts up.
var _wanted := {}
# {id: {tile: true}}: each waiting car's tiles in _wanted.
var _wanting := {}
var _tickets := 0
# Bumped whenever a tile stops being claimed, wanted or under a strip vehicle, or the lane map changes: when a car that
# was refused might not be. A car that was refused only tries again once it has been.
var _version := 0
# Counts up whenever a car's wants go, so a waiting car marks its own again: some may be free to it now.
var _dropped := 0
# {tile: id}: strip tiles under a vehicle on the strip, or that one pulling in can't stop short of now. Kept while any car
# has a route.
var _strip := {}
# Every strip vehicle's id, x, y and speed pulling in, as last step: unchanged, so is _strip.
var _strip_key := []
# {id: [[x, y, speed], tiles]}: each strip vehicle's tiles, as last worked out.
var _strip_of := {}
var _map: LaneMap
# cells_in_use(), worked out when it's first asked for in a step, or null.
var _in_use: Variant = null
# How many cars pushed through after waiting too long.
var pushed_through := 0
# Everyone the host knows of, by the square of PEOPLE_SQUARES tiles a side they stand in, as {square: [key, at, key, at,
# ...]}, worked out when a car in a car park first looks for them in a step, or null. The key is a player's name, a stranger's
# or staff's id, or "crew".
var _people: Variant = null
const PEOPLE_SQUARES := 4.0
# Where _people covers: as far as any car on its route could look this step. Nobody outside it is in it.
var _people_in := Rect2()
# {id: vehicle}, worked out when it's first asked for in a step, or null.
var _by_id: Variant = null
# {id: shopper}, for shoppers as it was when worked out, and the size it was then: worked out again when it changes, and
# each step.
var _shopper_by_id := {}
var _shoppers_seen: Array = []
var _shoppers_many := -1
# Whether cars in car parks look out for people. Only tests turn it off, to time what looking costs.
var sees_people := true
# Who doesn't step out of a car's way: anyone sitting, queueing, waiting for food, gone, or at a barbecue.
const STAYS_PUT := ["sitting", "to_queue", "queued", "awaiting", "gone", "to_grill", "grilling", "to_grill_wait", "grill_wait"]


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()
	# Numbered from somewhere new each time, so nobody new turns up with a face from last time. Under the ambulance crew's.
	_next_id = 1 + _luck.randi() % 1500000


func clear() -> void:
	vehicles.clear()
	_people = null
	_by_id = null
	_shoppers_many = -1
	_claims.clear()
	_wanted.clear()
	_wanting.clear()
	_strip.clear()
	_strip_key.clear()
	_strip_of.clear()
	_bump()
	_home().staff.clear()
	shoppers.clear()
	_seats_changed()


func step(seconds: float) -> void:
	walked += seconds
	crowd_frame(seconds)
	for side in 2:
		_until_next[side] -= seconds
		if _until_next[side] <= 0.0:
			_until_next[side] = _luck.randf_range(0.5, 1.5) * Day.SECONDS_AN_HOUR / Day.traffic(_home().state.hour)
			var car := add(side == 0)
			if side == 0:
				_maybe_somebody_back(car)
	_in_use = null
	_people = null
	_by_id = null
	_shoppers_many = -1
	_watch_strip()
	for vehicle in vehicles:
		_drive(vehicle, seconds)
	var stays := func(one): return one.x > -BEYOND - 1.0 and one.x < Plot.SIZE.x + BEYOND + 1.0 and not one.has("gone")
	for vehicle in vehicles:
		if not stays.call(vehicle):
			_let_go(vehicle)
	vehicles = vehicles.filter(stays)
	for shopper in shoppers:
		_shop(shopper, seconds)
	shoppers = shoppers.filter(func(one): return one.doing != "gone")
	for shopper in shoppers:
		# Whoever was talking to them went home, was knocked down, fell asleep or left the stop.
		if shopper.get("chatting", "") != "" and not _can_talk(shopper.chatting):
			chat_over(shopper.chatting, shopper.id)
	_remark_to_neighbours(seconds)
	_send_hungry(seconds)
	_queues(seconds)
	_until_check -= seconds
	if _until_check <= 0.0:
		_until_check = CHECKS_EVERY
		_to_boxes_when_nobody_could_serve()
		# The REST AREA under the road sign is a promise of a free seat somewhere nice, open or closed.
		var is_open := _has_sign() and not _free_good_seats().is_empty()
		if _home().state.get("rest_open", false) != is_open:
			_home().change({"do": "rest_open", "is": is_open})
		work_out_lit()
		_tempt_walkers()


# Staff and people after work.

func _think_about_work(vehicle: Dictionary) -> void:
	var at: Variant = _home().staff.parks_by(vehicle)
	if at == null:
		vehicle.passes = true
		return
	# A hand with nothing free near their place keeps looking by the road as they drive on.
	if vehicle.get("looks_further", false):
		_park_anywhere(vehicle, at)
		return
	# A hand looks as they arrive too, so a free spot further along the road, behind them by the time they read the road by
	# their place, is still to be had.
	if vehicle.has("staff") and not vehicle.get("looked", false) and vehicle.x < Plot.SIZE.x + DECIDES_BEFORE:
		vehicle.looked = true
		if places_for(vehicle, Vector2(at, 0.0), at).is_empty():
			vehicle.looks_further = true
			_park_anywhere(vehicle, at)
			return
	if not _can_decide(vehicle, at):
		return
	var places := places_for(vehicle, Vector2(at, 0.0), at)
	if places.is_empty() and vehicle.has("staff"):
		vehicle.looks_further = true
		_park_anywhere(vehicle, at)
		return
	if places.is_empty():
		vehicle.passes = true
		# Whoever rang them about the job hears why they never came.
		_drove_by(vehicle, "park")
		return
	_pull_in(vehicle, places[0])


# A hand never takes a car park space, but any free spot by the road will do, and they walk from there. Until there's none
# left that this car could still reach, when the card says so.
func _park_anywhere(vehicle: Dictionary, near: float) -> void:
	var places := _roadside_anywhere(vehicle, near)
	if not places.is_empty():
		_pull_in(vehicle, places[0])
		return
	if vehicle.x - LAST_SPOT > 12.0 + 0.5:
		return
	vehicle.passes = true
	_home().staff.set_no_park(vehicle.staff, true)
	_drove_by(vehicle, "park")


# Every free spot by the road on the whole plot, nearest to this column first.
func _roadside_anywhere(vehicle: Dictionary, near: float) -> Array:
	var state := _home().state
	var spots := []
	var at := 4.0
	while at < Plot.SIZE.x:
		for spot: float in spots_for(vehicle, at):
			if not spot in spots and Parking.is_clear_behind(state, spot, vehicle.kind):
				spots.append(spot)
		at += 16.0
	spots.sort_custom(func(a: float, b: float) -> bool: return absf(a - near) < absf(b - near))
	return spots.map(func(spot: float) -> Dictionary: return {"spot": spot, "bay": 0})


func _to_apply(shopper: Dictionary, sign: int) -> void:
	var state := _home().state
	shopper.sign = sign
	var blocked := _home().in_the_way()
	if shopper.get("farmer", false) or shopper.has("passerby"):
		# With no way to any of them, they wait where they got out.
		shopper.merge({"way": [], "doing": "to_apply"}, true)
		for id: int in _home().farmer.stands():
			var there: Variant = Plot.way(Vector2i(shopper.at.floor()), Staff.round_about(state.builds[id], blocked), blocked)
			if there != null:
				shopper.merge({"way": there, "sign": id}, true)
				return
		return
	if not state.builds.has(sign):
		_head_back(shopper)
		return
	var way: Variant = Plot.way(Vector2i(shopper.at.floor()), Staff.round_about(state.builds[sign], blocked), blocked)
	if way == null:
		_head_back(shopper)
		return
	shopper.merge({"way": way, "doing": "to_apply"}, true)


func shopper(id: int) -> Dictionary:
	for one in shoppers:
		if one.id == id:
			return one
	return {}


func head_back(one: Dictionary) -> void:
	_head_back(one)


# Hired, so they're staff now, and their car stays parked for the day.
func take_on(one: Dictionary, name: String) -> void:
	one.doing = "gone"
	for car in vehicles:
		if car.id == one.id:
			car.staff = name
			car.erase("applying")
			car.passes = true
	shoppers = shoppers.filter(func(other): return other.doing != "gone")


# The kitchen's customers.

static func is_meal_time(hour: float) -> bool:
	return MEALS.any(func(meal): return hour >= meal.x and hour < meal.y)


static func hungry_an_hour(hour: float) -> float:
	if is_meal_time(hour):
		return HUNGRY_AT_MEALS
	return HUNGRY_BETWEEN if hour >= 6.0 and hour < 21.0 else 0.0


func _send_hungry(seconds: float) -> void:
	_until_hungry -= seconds
	if _until_hungry > 0.0:
		return
	var home := _home()
	# A dish lit on the sign brings a few more.
	var lit := Promotion.lit_dishes(home.state)
	var many := hungry_an_hour(home.state.hour) * home.more_hands() * Promotion.hungry_more(lit.size())
	_until_hungry = Day.SECONDS_AN_HOUR / maxf(many, 0.5) * _luck.randf_range(0.6, 1.4)
	# Nobody comes for a feed with nothing to read it on, or nothing to have, or once we've closed.
	if many <= 0.0 or home.state.is_closed or not _has_sign():
		return
	var pastries := _pastries_sold()
	if not pastries.is_empty() or not _open_counters().is_empty():
		var car := add_hungry()
		# Those few came for one of the lit dishes, so it's what they want first.
		var on_menus := func() -> Array:
			var menus := _open_counters().values()
			return car.hungry.filter(func(dish: String) -> bool: return menus.any(func(menu: Array) -> bool: return dish in menu))
		if not lit.is_empty() and (came_for_roll if came_for_roll >= 0.0 else _luck.randf()) < Promotion.came_for_share(lit.size()):
			var dish: String = lit[_luck.randi() % lit.size()]
			car.hungry.erase(dish)
			car.hungry.push_front(dish)
			car.for_sign = dish
			home.nadine.take(car, on_menus)
		elif _fancies_pastry(car, pastries):
			_goes_for_pastry(car)
			if not home.nadine.take(car, func() -> Array: return car.wants):
				home.comers.take_place(car, "goods", func() -> Array: return car.wants)
		elif not home.nadine.take(car, on_menus):
			home.comers.take_place(car, "meal", on_menus)


# Someone hungry may be happy with a pastry, off the shelf. or_pastry is the ones they'd have. Whether that's what they're after: with a
# dish they'd like on a menu as well, it's mostly the dish, and a pastry's for if they can't get it (_think_about_eating).
func _fancies_pastry(car: Dictionary, sold: Array) -> bool:
	var likes := Wanting.pastries(sold, _luck)
	if likes.is_empty():
		return false
	car.or_pastry = likes
	var menus := _open_counters().values()
	return not car.hungry.any(func(dish): return menus.any(func(menu): return dish in menu)) or _luck.randf() < Wanting.EITHER


# They pay for it as a shopper does. lunch is what says they came as the hungry do, more of them with more of us here.
func _goes_for_pastry(car: Dictionary) -> void:
	car.merge({"hungry": [], "wants": car.or_pastry, "many": 1, "lunch": true}, true)
	car.erase("or_pastry")
	car.erase("for_sign")


# There's no dish for them, or it's too busy for one. They'll have a pastry if they'd be happy with one and there's any left, and this is
# whether.
func _settles_for_pastry(vehicle: Dictionary, is_busy := false) -> bool:
	if not vehicle.has("or_pastry") or is_busy and not vehicle.or_pastry.any(func(item: String) -> bool: return item in _pastries_sold()):
		return false
	_goes_for_pastry(vehicle)
	_think_about_stopping(vehicle)
	return true


# A shopper, or someone after a rest, may be one who comes back (Regulars.take_place). Not a traveller with more to tell us.
func _maybe_somebody_back(car: Dictionary) -> void:
	var state := _home().state
	if car.rests and not state.get("regulars", {}).has(car.id):
		_home().comers.take_place(car, "rest")
	elif not car.wants.is_empty():
		var on_sale := func() -> Array: return car.wants.filter(_sold_here(Homestead.on_offer(state, carried_goods())))
		if not _home().nadine.take(car, on_sale):
			_home().comers.take_place(car, "goods", on_sale)


func add_hungry(wants := []) -> Dictionary:
	var vehicle := add(true, "car")
	var drawn: Array = wants if not wants.is_empty() else Wanting.draw(Dishes.ALL, _home().state.hour, _luck, Seasons.now(_home().state))
	vehicle.merge({"wants": [], "rests": false, "hungry": drawn}, true)
	return vehicle


# {counter: menu} for open counters and bells with a dish on their list. A hot dish is ordered only when there's a hot plate
# of it to hand over: in a hotbox in reach, or in someone's hands. An empty hotbox keeps it on the menu, so the kitchen makes
# for it, but nobody orders what isn't there. At a till that takes orders only it can be made while they wait, so it's
# ordered with no hot plate yet.
func _open_counters() -> Dictionary:
	var state := _home().state
	var in_hands := _hot_in_hands()
	# Worked out once: the hot dishes held hot in some hotbox on the land, so a counter only looks for the ones that are.
	var in_hotboxes := {}
	for build: Dictionary in state.builds.values():
		if build.what == "hotbox" and build.has("slots"):
			for dish in Dishes.HOT:
				if Kitchen.holds_plate(build, dish):
					in_hotboxes[dish] = true
	var out := {}
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if Dishes.is_serving_spot(state, build):
			# A hot dish listed by name with no hotbox in the zone can't be fetched, so nobody orders it.
			var kept := Tills.dishes_kept(state, Zones.zone_of(state, id))
			var takes_orders := Tills.takes_orders(state, id)
			var menu := Tills.menu(state, id).filter(func(dish):
				if not Dishes.is_hot(dish):
					return true
				if not dish in kept:
					return false
				if takes_orders or in_hands.has(dish):
					return true
				return in_hotboxes.has(dish) and Kitchen.plates_for_counter(state, build, dish).any(func(store):
					return Kitchen.holds_plate(state.builds[store], dish)))
			if not menu.is_empty():
				out[id] = menu
	return out


# {dish: true} for each hot dish someone has in their hands that's still hot: a player's, or staff's.
func _hot_in_hands() -> Dictionary:
	var home := _home()
	var out := {}
	for person: Dictionary in home.state.people.values():
		for plate: Dictionary in person.get("plates", []):
			if Dishes.is_hot(plate.dish) and Hot.plate_is_hot(plate):
				out[plate.dish] = true
	for walker in home.staff.walkers:
		if Dishes.is_hot(walker.carries) and Staff.is_servable(walker):
			out[walker.carries] = true
	return out


# Whoever got to the line first is first, and then whoever's still on the way, in the order they got out.
func _in_queue(counter: int) -> Array:
	var out := shoppers.filter(func(one): return one.get("counter", 0) == counter and one.doing in ["to_queue", "queued"])
	out.sort_custom(func(a, b):
		if a.has("reached") != b.has("reached"):
			return a.has("reached")
		return a.reached < b.reached if a.has("reached") else a.joined < b.joined)
	return out


# Whether to pull in for something to eat: only with a road sign ahead, and something they want on an open counter's list,
# room in its queue, and not too many already. They decide at the sign, or further up the road at a counter with their dish
# if they'd come to that first, so the roadside by it is still in reach. They pick the counter with the shortest queue, and
# what they'll have, there. One the sign brought for a dish only looks at counters that have it to hand, and has that. With
# none, they decide as anyone does: they never stopped, so nobody's let down. A dish on that counter's menu board is likelier.
func _think_about_eating(vehicle: Dictionary) -> void:
	var home := _home()
	var state := home.state
	if state.is_closed:
		vehicle.hungry = []
		return
	var sign: Variant = _sign_ahead(vehicle, false)
	if sign == null:
		# No sign anywhere: nothing to read, so they've made up their mind.
		if not _has_sign():
			vehicle.hungry = []
		return
	var counters := _open_counters()
	var ids := counters.keys().filter(func(id): return vehicle.hungry.any(func(dish): return dish in counters[id]))
	ids.sort()
	var at: float = sign
	for id: int in ids:
		var x: float = Plot.middle_of(state.builds[id]).x
		if x < vehicle.x:
			at = maxf(at, x)
	if not _can_decide(vehicle, at):
		return
	if vehicle.has("for_sign"):
		var has_it := ids.filter(func(id): return vehicle.for_sign in counters[id] and can_feed(id, vehicle.for_sign))
		if has_it.is_empty():
			vehicle.erase("for_sign")
		else:
			ids = has_it
	var best := _shortest(ids)
	if best == 0:
		# Nothing for them, and they've made up their mind.
		if not _settles_for_pastry(vehicle):
			vehicle.hungry = []
		return
	if not has_hungry_room() or _in_queue(best).size() >= Dishes.QUEUE:
		if _settles_for_pastry(vehicle, true):
			return
		vehicle.hungry = []
		home.today.drove_on = home.today.get("drove_on", 0) + 1
		return
	var near := Plot.middle_of(state.builds[best])
	var places := places_for(vehicle, near, near.x)
	if places.is_empty():
		_no_place()
		vehicle.hungry = []
		return
	var wanted: Array = vehicle.hungry.filter(func(dish): return dish in counters[best])
	if vehicle.has("for_sign"):
		vehicle.ordered = vehicle.for_sign
	elif vehicle.get("usual", "") in wanted:
		vehicle.ordered = vehicle.usual
	else:
		vehicle.ordered = Promotion.pick_dish(wanted, Promotion.lit_meals_at(state, best), dish_roll if dish_roll >= 0.0 else _luck.randf())
	vehicle.hungry_for = best
	vehicle.orders_only = Tills.takes_orders(state, best)
	_pull_in(vehicle, places[0])


# Cars here, or on their way into a car park, with someone after a meal (hungry_for) or a pastry instead (lunch).
func _hungry_parked(after := "hungry_for") -> int:
	return vehicles.filter(func(one): return one.has(after) and (one.doing != DRIVING or one.has("lot"))).size()


# Whether there's room for one more, so everyone else who stops still finds some. A pastry's quick, so those waiting on a meal don't count
# against it.
func has_hungry_room(after := "hungry_for") -> bool:
	return _hungry_parked(after) < roundi(Dishes.MOST_PARKED * _home().more_hands())


var _joined := 0
# How many have got to a line, so it goes by who got there first.
var _reached := 0


func _join_queue(shopper: Dictionary, vehicle: Dictionary) -> void:
	var counter: int = vehicle.hungry_for
	if not _home().state.builds.has(counter):
		_head_back(shopper)
		return
	shopper.merge({"hungry": vehicle.hungry, "ordered": vehicle.get("ordered", ""), "orders_only": vehicle.get("orders_only", false)}, true)
	_queue_at(shopper, counter)


# Off to the back of a counter or bell's line, hungry or buying goods. Those further back get more patience, once they're
# there and know where they are in it.
func _queue_at(shopper: Dictionary, till: int) -> void:
	_joined += 1
	var seat_too := 0.0 if _free_good_seats().is_empty() else Dishes.PATIENCE_SEAT
	for field in ["reached", "ticketed"]:
		shopper.erase(field)
	shopper.merge({"counter": till, "joined": _joined, "doing": "to_queue", "patience": Dishes.PATIENCE + seat_too, "patience_of": Dishes.PATIENCE + seat_too,
		"goal": Vector2i(-99, -99), "moved": 0.0}, true)


# Everyone in each queue moves up, and the one at the front orders.
func _queues(seconds: float) -> void:
	var home := _home()
	var state := home.state
	var done := {}
	for id in state.builds:
		if state.builds[id].get("waiting", 0) > 0 and _in_queue(id).is_empty():
			home.set_build(id, {"waiting": 0})
	for shopper in shoppers:
		if not shopper.doing in ["to_queue", "queued"] or done.has(shopper.counter):
			continue
		var counter: int = shopper.counter
		done[counter] = true
		# Gone, or a bell that's been put on a counter, which serves by itself. Goods buyers put theirs down and go, not
		# giving up.
		if not state.builds.has(counter) or not Dishes.is_serving_spot(state, state.builds[counter]):
			for one in _in_queue(counter):
				if one.get("item", "") != "":
					# Their ticket goes with them, as for anyone giving up.
					if state.builds.has(counter) and state.builds[counter].get("ticket") != null and state.builds[counter].ticket.id == one.id:
						home.set_build(counter, {"ticket": null, "served_by": ""})
					one.erase("counter")
					_head_back(one)
				else:
					_give_up(one, "")
			continue
		var line := _in_queue(counter)
		var spots := Dishes.queue_spots(state, state.builds[counter])
		for i in line.size():
			var one: Dictionary = line[i]
			# On the way, it's only the time today's walk would take: walking slowly, stretching or being held up costs
			# nothing more. In the line, it's every second.
			if one.has("reached"):
				one.patience -= seconds
			elif one.wait <= 0.0:
				one.patience -= minf(seconds, one.get("moved", 0.0) / WALK)
			one.moved = 0.0
			if one.patience <= 0.0:
				_give_up(one, _home().voices.one_of(CustomerLines.GIVES_UP, _home().voices.facts_of(one)))
				continue
			var goal := Vector2i(spots[mini(i, spots.size() - 1)].floor())
			if one.goal != goal:
				one.goal = goal
				var here := Vector2i(one.at.floor())
				# Moving up the line is a step along, unless something's in the way.
				var way: Variant = [goal] if one.has("reached") and here.distance_squared_to(goal) <= 2 and home.in_the_way().is_open_any(here, goal) \
					else Plot.way(here, {goal: true}, home.in_the_way())
				one.way = [goal] if way == null else way
				one.doing = "to_queue"
			elif one.way.is_empty():
				var ahead := line.filter(func(other): return other != one and other.has("reached")).size()
				# A goods buyer who gets there to find the line full by then tries once more for somewhere to pay.
				if not one.has("reached") and ahead >= Dishes.QUEUE and one.get("item", "") != "":
					_full_on_reaching(one)
					continue
				one.doing = "queued"
				one.facing = (Plot.middle_of(state.builds[counter]) - one.at).angle()
				if not one.has("reached"):
					_reached += 1
					one.reached = _reached
					one.patience += ahead * Dishes.PATIENCE_BACK
					one.patience_of = one.get("patience_of", Dishes.PATIENCE) + ahead * Dishes.PATIENCE_BACK
		line = _in_queue(counter)
		if state.builds[counter].get("waiting", 0) != line.size():
			home.set_build(counter, {"waiting": line.size()})
		if line.is_empty():
			continue
		var front: Dictionary = line[0]
		var build: Dictionary = state.builds[counter]
		# What they chose at the sign, or picked up at the shelf, even if the list has changed since.
		if front.doing == "queued" and build.get("ticket") == null and not front.get("ticketed", false):
			# They came for the dish on the sign, and there's none to be had by now.
			if front.get("for_sign", "") != "" and front.for_sign == front.get("ordered", "") and not can_feed(counter, front.for_sign):
				_let_down(front, front.for_sign)
				continue
			var ticket := {}
			if front.get("ordered", "") != "" and front.get("orders_only", false):
				ticket = {"id": front.id, "dish": front.ordered, "order": true}
			elif front.get("ordered", "") != "":
				ticket = {"id": front.id, "dish": front.ordered}
			elif front.get("item", "") != "":
				ticket = {"id": front.id, "item": front.item, "many": front.many}
			else:
				_give_up(front, home.voices.one_of(CustomerLines.NOTHING_FOR_ME))
				continue
			front.ticketed = true
			home.set_build(counter, {"ticket": ticket, "served_by": ""})
			var asks := home.comers.ordering_words(front.id, ticket.get("dish", ticket.get("item", "")))
			if asks != "":
				_home().voices.say(front.id, asks)
			if ticket.get("order", false):
				home.service.ticketed(counter)
			elif ticket.has("dish"):
				home.service.plated(counter)
			# Goods need no fetching: they're handed over from the shelf. Nor does an order: it's only taken.
			var is_served: bool = state.people.keys().any(func(one): return state.people[one].here and home.has_spot(one) and not home.idlers.is_idle(one) and Dishes.can_serve_from(state, build, home.spot_of(one))) \
				or (home.staff.walkers.any(func(one): return _serves_at(one, counter) and (Dishes.is_behind(state, build, one.at) or one.get("helping", false) or one.get("till", 0) == counter \
					or home.staff.is_returning(one))) \
					and (ticket.has("item") or ticket.get("order", false) or _has_nearby(build, ticket.dish)))
			if not is_served:
				home.change({"do": "bell", "id": counter, "at": Plot.middle_of(build)})


# Whether this staff walker works this counter: someone whose job is the counter, and it's their own post. A Stocker
# standing behind it doesn't serve anyone. With _queues, they serve it from behind it, while out helping (Staff's walker
# helping): they've been called back already, or while out on an order (Staff.is_returning): they're back soon.
func _serves_at(walker: Dictionary, counter: int) -> bool:
	return _home().staff.works(walker, counter)


# Whether staff could fetch this for the counter. If not, the bell rings for one of us. A hotbox counts only with a hot one.
func _has_nearby(counter: Dictionary, dish: String) -> bool:
	var state := _home().state
	if _home().staff.walkers.any(func(one): return one.carries == dish and Staff.is_servable(one)):
		return true
	return Kitchen.plates_for_counter(state, counter, dish).any(func(id): return Kitchen.holds_plate(state.builds[id], dish))


func _give_up(shopper: Dictionary, words: String) -> void:
	var home := _home()
	_off_the_line(shopper)
	shopper.put_off = true
	if words != "":
		_home().voices.say(shopper.id, words)
	home.today.gave_up = home.today.get("gave_up", 0) + 1
	_head_back(shopper)


# Out of the line: their ticket at the front, if it's still theirs, is cleared.
func _off_the_line(shopper: Dictionary) -> void:
	var home := _home()
	if home.state.builds.has(shopper.get("counter", 0)):
		var ticket: Variant = home.state.builds[shopper.counter].get("ticket")
		if ticket != null and ticket.id == shopper.id:
			home.set_build(shopper.counter, {"ticket": null, "served_by": ""})
	shopper.erase("counter")


# Told what they ordered is out, at the till or where they wait: the first of the dishes they were hungry for, in the order
# they drew them, that the till sells and isn't in out (every dish Out of it for them there now). With the till gone there's
# no list to choose from. What they were told is out comes off their list for good, so they never go back to it. It's what they've ordered now, and their wait goes on as it was, ring and all. With none, they
# go without a fuss (_leave_politely), and it gives "".
func choose_again(id: int, till: int, out: Array) -> String:
	var one := shopper(id)
	if one.is_empty():
		return ""
	var state := _home().state
	var menu := []
	if state.builds.has(till):
		# What it sells, shut or not: whoever's already at it is still served. A hot dish only where it's kept, as for
		# anyone deciding to stop (_open_counters).
		var kept := Tills.dishes_kept(state, Zones.zone_of(state, till))
		menu = Tills.sells(state, till).filter(func(item): return Dishes.is_dish(item) and (not Dishes.is_hot(item) or item in kept))
	var told: String = one.get("ordered", "")
	one.hungry = one.get("hungry", []).filter(func(dish): return dish != told)
	for dish: String in one.hungry:
		if dish in menu and not dish in out:
			one.ordered = dish
			return dish
	_leave_politely(one, _home().voices.one_of(CustomerLines.NO_WORRIES))
	return ""


# Off home with a friendly word, the way they came: their ticket or their order goes with them. Not giving up: nothing's
# counted.
func _leave_politely(shopper: Dictionary, words: String) -> void:
	_off_the_line(shopper)
	_home().voices.say(shopper.id, words)
	_head_back(shopper)


# Served, so off to eat it somewhere nice, or by the car. A goods buyer has paid for what they hold, and may sit a while.
# Someone waiting for food is brought it where they wait instead (fed): with awaits still on, they'd walk off to another seat
# from here and, sitting there, never get up (the "sitting" branch waits while awaits).
func served(id: int) -> void:
	for shopper in shoppers:
		if shopper.id == id:
			shopper.erase("counter")
			_paid(shopper)
			_say_thanks(shopper)
			if shopper.get("item", "") != "":
				shopper.unpaid = false
				shopper.carries = shopper.item
				_sit_or_go(shopper)
				return
			shopper.carries = shopper.get("ordered", "")
			if not _find_any_seat(shopper):
				_eat_by_car(shopper)
			return


# They've just paid, so maybe a word for whoever made, grew or served it, by name. Not when they've just said they'll have
# something else as well, or nobody would see that.
func _say_thanks(shopper: Dictionary) -> void:
	if shopper.get("has_added", false) or shopper.has("nadine"):
		return
	var words := _home().thanks.words(shopper.id)
	if words != "":
		_home().voices.say(shopper.id, words)


# Where to stand to hand someone waiting for food their order: their seat's front, on their way to it or sat at it, or
# where they stand to wait. null once they're no longer waiting, or gone.
func customer_spot(id: int) -> Variant:
	var one := shopper(id)
	if one.is_empty() or not one.has("awaits"):
		return null
	var seat: Dictionary = one.get("seat", {})
	if not seat.is_empty():
		return seat.front
	return one.get("stand", one.at)


# Their order's brought to where they wait, so they wait no longer, and eat it there: at a seat, sitting as long as eating
# takes, then up and away as any eater; standing, where they stand.
# A meal handed to a truck driver, for the deeds.
func count_fed(id: int) -> void:
	for car in vehicles:
		if car.id == id and car.get("kind", "") == "semi":
			_home().today.fed_trucks = _home().today.get("fed_trucks", 0) + 1
			return


func fed(id: int) -> void:
	count_fed(id)
	var one := shopper(id)
	if one.is_empty():
		return
	_paid(one)
	_say_thanks(one)
	for field in ["awaits", "stand", "faces", "counter"]:
		one.erase(field)
	one.carries = one.get("ordered", "")
	if not one.get("seat", {}).is_empty():
		one.eats = true
		# On the way still, they sit down to eat (_sit_down).
		if one.doing == "sitting":
			one.wait = _luck.randf_range(Dishes.EATS_FOR.x, Dishes.EATS_FOR.y)
		return
	one.way = []
	one.doing = "eating"
	one.wait = _luck.randf_range(Dishes.EATS_FOR.x, Dishes.EATS_FOR.y)


# Their order's been taken at this till, so they go and wait for it: at a seat (_wait_somewhere), or standing near the
# till. With the till gone, round where its queue started, as their order keeps it. Their patience starts again, longer at
# a good spot, and runs down every second from now, walking too. Gives where they'll be, for the list: {where, seated}.
func wait_for_food(id: int, till: int) -> Dictionary:
	var state := _home().state
	var build: Dictionary = state.builds.get(till, {})
	var order: Dictionary = state.get("meal_orders", {}).get(id, {})
	var kind: String = order.get("kind", "counter") if build.is_empty() else build.what
	var one := shopper(id)
	if one.is_empty():
		return {"where": MealOrders.where_words(state, {}, kind), "seated": false}
	for field in ["counter", "ticketed", "goal"]:
		one.erase(field)
	one.awaits = true
	var out := _wait_somewhere(one, build, kind)
	var patience := MealOrders.WAITS
	if one.seat.get("is_good", false):
		patience += Dishes.PATIENCE_SEAT
	one.merge({"patience": patience, "patience_of": patience}, true)
	return out


# Where someone waiting for food goes, looked for only when their order's taken or they've lost their seat. Ordered inside
# a building (the till's first queue spot is on its floor), the free seat in that building nearest the till. Otherwise, or
# with none there, the free seat outdoors nearest the till, within WALKS_TO_SIT: the closest seating area, though one at a
# good spot no more than GOOD_SPOT_NEARER further off is taken over it. With none they can walk to, standing near the till
# (_stand_spot). Never a seat on the server's side of the till in its zone or its building. With the till gone (till is
# {}), their order's queue_at and at stand in for it. The seat has is_good, for their patience. Gives {where, seated}.
func _wait_somewhere(shopper: Dictionary, till: Dictionary, kind: String) -> Dictionary:
	var home := _home()
	var state := home.state
	var order: Dictionary = state.get("meal_orders", {}).get(shopper.id, {})
	var first: Vector2 = order.get("queue_at", order.get("at", shopper.at))
	var middle: Vector2 = order.get("at", first)
	var zone: int = order.get("zone", 0) if state.get("zones", {}).has(order.get("zone", 0)) else 0
	if not till.is_empty():
		first = Dishes.queue_spots(state, till)[0]
		middle = Plot.middle_of(till)
		zone = Zones.zone_at(state, Zones.cell_of(state, till))
	_leave_seat(shopper)
	shopper.wait = 0.0
	for field in ["stand", "faces"]:
		shopper.erase(field)
	var found := _seat_for(shopper, first, middle, zone)
	if not found.is_empty():
		# Rest keeps its seats, so theirs is a copy.
		var seat: Dictionary = found[0].merged({"is_good": found[2] >= Rest.GOOD})
		shopper.merge({"seat": seat, "way": found[1], "doing": "to_seat"}, true)
		return {"where": MealOrders.where_words(state, seat, kind), "seated": true}
	var taken := {}
	for other in shoppers:
		if other != shopper and other.has("stand"):
			taken[Vector2i(other.stand.floor())] = true
	var stand := _stand_spot(till, taken, {"queue_at": first, "at": middle} if till.is_empty() else {})
	var goal := Vector2i(stand.floor())
	var way: Variant = Plot.way(Vector2i(shopper.at.floor()), {goal: true}, home.in_the_way())
	shopper.merge({"stand": stand, "faces": middle, "doing": "to_wait", "way": [goal] if way == null else way}, true)
	return {"where": MealOrders.where_words(state, {}, kind), "seated": false}


# The seat someone waiting for food goes to, the way there and how good a spot it is (Rest.score, for the whole seat), as
# [seat, way, score], or []. See _wait_somewhere. Seats and what counts round them come from Rest's kept lists, and only
# seats near the nearest are scored, each once. One way is looked for: to the seat picked, and only if that can't be got
# to, one more, to whichever of the others is fewest steps away.
func _seat_for(shopper: Dictionary, first: Vector2, middle: Vector2, zone: int) -> Array:
	var from := Vector2i(shopper.at.floor())
	var blocked := _home().in_the_way()
	for pair: Array in _seat_lists(first, middle, zone):
		var list: Array = pair[0]
		var inside: Dictionary = pair[1]
		if list.is_empty():
			continue
		var scores := {}
		var pick := _pick_seat(list, inside, middle, scores)
		var way: Variant = Plot.way(from, {Vector2i(pick.front.floor()): true}, blocked)
		if way == null:
			# Whichever of the rest is fewest steps away.
			var goals := {}
			for seat: Dictionary in list:
				if seat != pick:
					goals.get_or_add(Vector2i(seat.front.floor()), seat)
			way = Plot.way(from, goals, blocked)
			if way == null:
				continue
			pick = goals[from if way.is_empty() else way[-1]]
		return [pick, way, _seat_score(pick, inside, scores)]
	return []


# The free seats someone waiting for food could go to, nearest the till first, then the lower id and place, as [[seats,
# building]]: those inside the building the till's queue starts in, with its tiles, then those outdoors within
# WALKS_TO_SIT, with {}. None on the server's side of the till in its zone or its building.
func _seat_lists(first: Vector2, middle: Vector2, zone: int) -> Array:
	var state := _home().state
	var taken := _taken_seats()
	var out := first - middle
	var building := Roofs.building(state, Vector2i(first.floor()))
	# Free seats, nearest the till first, then the lower id and place: those inside the building, then those outdoors.
	var lists := []
	for indoors in [true, false] if not building.is_empty() else [false]:
		var ranked := []
		for seat: Dictionary in Rest.kept_seats(state, indoors):
			var far := (seat.at as Vector2).distance_to(middle)
			if (building.has(state.builds[seat.id].cell) if indoors else far <= WALKS_TO_SIT) and not taken.has([seat.id, seat.place]):
				var front := Vector2i(seat.front.floor())
				var is_ours := building.has(front) or (zone != 0 and Zones.zone_at(state, front) == zone)
				if not is_ours or (seat.front - middle).dot(out) >= 0.0:
					ranked.append([snappedf(far, 0.001), seat.id, seat.place, seat])
		ranked.sort()
		lists.append([ranked.map(func(one): return one[3]), building if indoors else {}])
	return lists


# From one of _seat_lists' lists (not empty), the nearest, or outdoors a good spot no more than GOOD_SPOT_NEARER further
# off, nearest first. Scores are kept in scores.
func _pick_seat(list: Array, inside: Dictionary, middle: Vector2, scores: Dictionary) -> Dictionary:
	var pick: Dictionary = list[0]
	if inside.is_empty():
		var within: float = list[0].at.distance_to(middle) + GOOD_SPOT_NEARER
		for seat: Dictionary in list:
			if seat.at.distance_to(middle) > within:
				break
			if _seat_score(seat, inside, scores) >= Rest.GOOD:
				return seat
	return pick


# How good a spot a seat is, for the whole seat, kept in scores by its id. Inside a building, only what's in it counts.
func _seat_score(seat: Dictionary, building: Dictionary, scores: Dictionary) -> float:
	if not scores.has(seat.id):
		var state := _home().state
		var at := Plot.middle_of(state.builds[seat.id])
		scores[seat.id] = Rest.score(state, at, state.hour, Rest.comforts_near(state, at), building)
	return scores[seat.id]


# Off the seat they're on, or on their way to, so someone else can have it.
func _leave_seat(shopper: Dictionary) -> void:
	var seat: Dictionary = shopper.get("seat", {})
	if seat.is_empty():
		return
	var was_sitting: bool = shopper.doing == "sitting"
	shopper.seat = {}
	if was_sitting:
		shopper.at = seat.front
		shopper.doing = "up"
		_seats_changed()


# Someone waiting for food has lost their seat: somewhere else to wait, and the list hears where.
func _wait_again(shopper: Dictionary) -> void:
	var state := _home().state
	var order: Dictionary = state.get("meal_orders", {}).get(shopper.id, {})
	var till: Dictionary = state.builds.get(order.get("till", 0), {})
	var where := _wait_somewhere(shopper, till, order.get("kind", "counter") if till.is_empty() else till.what)
	_home().service.seated(shopper.id, where.where, where.seated)


# Where someone waiting for food stands: the middle of the tile fewest steps from the till's first queue spot (then the
# nearest), walking round what's in the way, so within 3 steps if there's one there, then 5, then 7, and no further. Never on the server's side of the till (behind
# it, or in the kitchen), so they're never in the way of whoever serves, nor on a queue spot or where whoever serves stands
# at any till in its zone, a car-park lane, or a tile taken ({tile: true}). With every such tile taken, the nearest is
# shared; with none at all, the first spot's own tile. With the till gone (till is {}), the order stands in for it: round
# where its queue started (queue_at), with the server's side away from where the till stood (at). Looked for only when
# someone's order is taken, or they have to move.
func _stand_spot(till: Dictionary, taken: Dictionary, order := {}) -> Vector2:
	var state := _home().state
	var first: Vector2 = order.get("queue_at", Vector2.ZERO)
	var middle: Vector2 = order.get("at", first)
	var kept_clear := {}
	if not till.is_empty():
		first = Dishes.queue_spots(state, till)[0]
		middle = Plot.middle_of(till)
		var tills := [till]
		var zone := Zones.zone_at(state, Zones.cell_of(state, till))
		for id: int in [] if zone == 0 else Tills.in_zone(state, zone):
			if Dishes.is_serving_spot(state, state.builds[id]):
				tills.append(state.builds[id])
		for one: Dictionary in tills:
			for spot: Vector2 in Dishes.queue_spots(state, one):
				kept_clear[Vector2i(spot.floor())] = true
			kept_clear[Vector2i(Dishes.behind(state, one).floor())] = true
	# Out from the till, towards its customers.
	var out := first - middle
	var blocked := _home().in_the_way()
	var lanes: Dictionary = LaneMap.of(state).lanes
	var start := Vector2i(first.floor())
	var steps := {start: 0}
	var edge := [start]
	# [steps, distance, middle] of the best free tile, and of the best taken one.
	var best := []
	var shared := []
	while not edge.is_empty():
		var next := []
		for tile: Vector2i in edge:
			var spot := Vector2(tile) + Vector2.ONE * 0.5
			var is_spot: bool = not kept_clear.has(tile) and not lanes.has(tile) and Walking.is_free(spot, blocked)
			if is_spot:
				var rank := [steps[tile], spot.distance_to(first), spot]
				if not taken.has(tile):
					if best.is_empty() or _is_before(rank, best):
						best = rank
				elif shared.is_empty() or _is_before(rank, shared):
					shared = rank
			if steps[tile] >= 7:
				continue
			for side in Plot.SIDES:
				var to: Vector2i = tile + side
				var at := Vector2(to) + Vector2.ONE * 0.5
				if steps.has(to) or not Plot.can_walk_on(to) or (at - middle).dot(out) < 0.0 or not blocked.is_open(tile, to):
					continue
				steps[to] = steps[tile] + 1
				next.append(to)
		# Nothing further is fewer steps.
		if not best.is_empty():
			break
		edge = next
	if not best.is_empty():
		return best[2]
	if not shared.is_empty():
		return shared[2]
	return Vector2(start) + Vector2.ONE * 0.5


static func _is_before(rank: Array, other: Array) -> bool:
	return rank[0] < other[0] or rank[0] == other[0] and rank[1] < other[1] - 0.001


# Nowhere to sit, so they eat it standing by the car.
func _eat_by_car(shopper: Dictionary) -> void:
	shopper.doing = "to_eat"
	_way_to_door(shopper)


# The best free seat, anywhere they can walk to, indoors too, since they've come for the food.
func _find_any_seat(shopper: Dictionary) -> bool:
	var state := _home().state
	var taken := _taken_seats()
	var seats := Rest.seats(state, true).filter(func(seat): return not taken.has([seat.id, seat.place]) and seat.at.distance_to(shopper.at) <= WALKS_TO_SIT)
	var scores := {}
	for seat in seats:
		scores[seat] = Rest.score(state, seat.at, state.hour)
	seats.sort_custom(func(a, b): return scores[a] > scores[b])
	for seat in seats:
		var way: Variant = Plot.way(Vector2i(shopper.at.floor()), {Vector2i(seat.front.floor()): true}, _home().in_the_way())
		if way != null:
			shopper.merge({"way": way, "seat": seat, "doing": "to_seat", "eats": true}, true)
			return true
	return false


# Someone wants a chat with a visitor who's sitting down. Gives why not, or "".
func chat(name: String, id: int) -> String:
	var home := _home()
	var found := shoppers.filter(func(one): return one.id == id)
	if found.is_empty() or not found[0].doing in ["sitting", "applying"] and not found[0].has("nadine"):
		return RestTalk.NOT_SITTING
	var shopper: Dictionary = found[0]
	if shopper.get("chatting", "") != "":
		return RestTalk.TALKING
	if home._spots.get(name, Vector2.INF).distance_to(shopper.at) > RestTalk.CHATS_WITHIN:
		return Homestead.TOO_FAR
	if shopper.has("nadine"):
		var why := home.nadine.why_not(shopper)
		if why != "":
			return why
		shopper.chatting = name
		shopper.wait = maxf(shopper.wait, NadineVisits.LONGEST_CHAT)
		var place: String = home.state.get("place_name", "")
		var lines := RestTalk.fill(home.nadine.talk(name, shopper), {"{me}": name, "{place}": place if place != "" else "this place"}, Nadine.NAME)
		home.nadine.telling(lines)
		home.change({"do": "chat", "by": name, "id": id, "lines": lines, "topic": "", "near": [], "is_back": false, "regular": {}})
		return ""
	if shopper.doing == "applying":
		shopper.chatting = name
		shopper.wait = maxf(shopper.wait, RestTalk.LONGEST_CHAT)
		home.change({"do": "chat", "by": name, "id": id, "lines": RestTalk.fill(home.farmer.lines() if shopper.get("farmer", false) else home.passerby.talk(shopper) if shopper.has("passerby") else home.staff.interview(id), {"{me}": name, "{name}": Names.first_of(RestTalk.name_of(home.state, id))}, RestTalk.name_of(home.state, id)), "topic": "", "near": [], "is_back": false, "regular": {}})
		return ""
	var near := _listeners(shopper.at)
	var heard := []
	for one in near:
		heard.append_array(home.state.get_or_add("heard", {}).get(one, []))
	var tells_story: bool = shopper.get("story", false) and home.today.get("stories", 0) < RestTalk.STORIES_A_DAY
	var kind: String = _car_of(shopper).kind
	var regular: Dictionary = home.state.get("regulars", {}).get(id, {})
	# Only to whoever heard the first part.
	var is_new: bool = regular.is_empty() or not RestTalk.is_ready(regular, home.state.day) or not name in regular.get("heard_by", [name])
	var facts := home.voices.talk_facts(shopper)
	var said := {} if is_new else RestTalk.again(home.state, facts, id, name, regular.topic, _luck)
	var is_back := not said.is_empty()
	if not is_back:
		said = RestTalk.chat(home.state, facts, id, name, heard, tells_story, _luck)
	if said.is_story:
		home.today.stories = home.today.get("stories", 0) + 1
	shopper.chatting = name
	if not is_back and RestTalk.goes_on(said.topic):
		Known.remember(home, id, kind)
	# They don't leave while someone's talking to them, for a good while anyway.
	shopper.wait = maxf(shopper.wait, RestTalk.LONGEST_CHAT)
	home.change({"do": "chat", "by": name, "id": id, "lines": home.phone.with_swap(name, id, said.lines), "topic": said.topic, "near": near, "is_back": is_back, "said": said.said, "at": Said.now(home.state),
		"regular": {"topic": said.topic, "day": home.state.day, "kind": kind, "heard_by": near} if not is_back and RestTalk.goes_on(said.topic) else {}})
	return ""


# Done talking, so they finish their tea and go.
func chat_over(name: String, id: int) -> void:
	for shopper in shoppers:
		if shopper.id == id and shopper.get("chatting", "") == name:
			shopper.chatting = ""
			# The farmer's still got it all if I was called away, so they wait for one of us to come back.
			if Farmer.waiting_id(_home().state) == id:
				shopper.wait = Farmer.WAITS
				continue
			if shopper.has("nadine"):
				shopper.wait = _home().nadine.talk_over()
				continue
			shopper.wait = minf(shopper.wait, _luck.randf_range(8.0, 20.0))


func _can_talk(name: String) -> bool:
	var state := _home().state
	var person: Dictionary = state.people.get(name, {})
	return person.get("here", false) and not person.get("asleep", false) and not Rescue.is_out(person) and Homestead.where_of(state, name) == Town.STOP


# Who's near enough to hear.
func _listeners(at: Vector2) -> Array:
	var home := _home()
	return home.state.people.keys().filter(func(one): return home.state.people[one].here and home._spots.get(one, Vector2.INF).distance_to(at) <= RestTalk.HEARS_WITHIN)


# Now and then a visitor says something to one of us sitting nearby.
func _remark_to_neighbours(seconds: float) -> void:
	_until_remark -= seconds
	if _until_remark > 0.0:
		return
	var home := _home()
	for shopper in shoppers:
		if shopper.doing != "sitting" or shopper.get("chatting", "") != "" or shopper.has("nadine") or not home.voices.may_speak(shopper.id):
			continue
		for one in home.state.people:
			var person: Dictionary = home.state.people[one]
			if person.here and not person.get("seat", {}).is_empty() and home._spots.get(one, Vector2.INF).distance_to(shopper.at) <= RestTalk.REMARKS_WITHIN:
				var words := home.voices.one_of(TalkLines.REMARKS, home.voices.facts_of(shopper))
				if words != "":
					_until_remark = RestTalk.REMARKS_EVERY
					_home().voices.say(shopper.id, words)
					return


func _home() -> Homestead:
	return _land.get_ref()


# near is this side of the road, the only one that can pull over.
func add(near: bool, kind := "", wants := []) -> Dictionary:
	var wanted := wants.duplicate()
	if wants.is_empty() and near and _luck.randf() > IN_A_HURRY:
		wanted = _pick_wants()
	var rests := near and kind == "" and wanted.is_empty() and _luck.randf() < _rest_chance(_home().state.hour)
	_skip_known()
	var vehicle := {
		"rests": rests, "id": _next_id, "kind": kind if kind != "" else _passing_kind(), "x": Plot.SIZE.x + BEYOND if near else -BEYOND,
		"y": Plot.NEAR_LANE if near else Plot.FAR_LANE, "way": -1 if near else 1, "speed": CRUISE, "cruise": CRUISE * _luck.randf_range(0.85, 1.1),
		"doing": DRIVING, "spot": NO_SPOT, "bay": 0, "wants": wanted, "many": roundi(_luck.randi_range(2, 6) * _home().more_hands()),
	}
	# Ordinary traffic going by with nothing to stop for: a lit line on the sign may still bring them in (_sign_pull).
	if near and kind == "" and wanted.is_empty() and not rests:
		vehicle.hurried = true
	_next_id += 1
	if rests and _luck.randf() < RestTalk.COMES_BACK:
		_bring_back(vehicle)
	vehicles.append(vehicle)
	return vehicle


# A number nobody's had, for a car that wants another.
func new_id() -> int:
	_skip_known()
	_next_id += 1
	return _next_id - 1


# The next number isn't one somebody already goes by: who comes back, works here or is in a phone (Known).
func _skip_known() -> void:
	while _home().state.get("known", {}).has(_next_id):
		_next_id += 1


# A few of what's gathered and what's grown, in no order.
func _pick_wants() -> Array:
	var wanted := []
	var gathered: Array = Things.GATHERED.duplicate()
	for i in WANTS:
		wanted.insert(_luck.randi() % (wanted.size() + 1), gathered.pop_at(_luck.randi() % gathered.size()))
	for crop: String in _crop_wants(WANTS):
		wanted.insert(_luck.randi() % (wanted.size() + 1), crop)
	var pantry := _pantry_want()
	if pantry != "":
		wanted.insert(_luck.randi() % (wanted.size() + 1), pantry)
	var egg := _egg_want()
	if egg != "":
		wanted.insert(_luck.randi() % (wanted.size() + 1), egg)
	return wanted


# This many different crops someone would like: what's in season, and whatever's for sale. With more than USUAL_CROPS to choose from they lean
# towards what's for sale, just enough that each of those is wanted as often as when there were that many in all.
func _crop_wants(many: int) -> Array:
	var state := _home().state
	var on_sale := Homestead.on_offer(state, carried_goods())
	var crops: Array = Things.PRODUCE.filter(func(crop: String) -> bool: return on_sale.has(crop) or Seasons.can_plant_now(state, crop))
	var sold := crops.filter(func(crop: String) -> bool: return on_sale.has(crop)).size()
	var lean := maxf(1.0, float(crops.size() - sold) / maxi(USUAL_CROPS - sold, 1))
	var out := []
	while out.size() < many and not crops.is_empty():
		var odds := crops.map(func(crop: String) -> float: return lean if on_sale.has(crop) else 1.0)
		var roll: float = _luck.randf() * odds.reduce(func(sum, one): return sum + one, 0.0)
		var i := 0
		while i < crops.size() - 1 and roll >= odds[i]:
			roll -= odds[i]
			i += 1
		out.append(crops.pop_at(i))
	return out


# Something from the pantry, about one time in three, or "".
func _pantry_want() -> String:
	if _luck.randf() >= WANTS_PANTRY:
		return ""
	# A pastry only counts while one is on sale, so bread, flour and wheat keep their odds without any.
	var pastry := _pastry_want()
	var odds: Dictionary = PANTRY_ODDS.duplicate()
	if pastry == "":
		odds.erase(PASTRY)
	var total: int = odds.values().reduce(func(sum, one): return sum + one, 0)
	var roll := _luck.randi() % total
	for item in odds:
		roll -= odds[item]
		if roll < 0:
			return item if item != PASTRY else pastry
	return ""


# Any pastry for sale now, or "" when there's none.
func _pastry_want() -> String:
	var sold := _pastries_sold()
	return "" if sold.is_empty() else sold[_luck.randi() % sold.size()]


# Every kind of pastry for sale now.
func _pastries_sold() -> Array:
	return Homestead.on_offer(_home().state, carried_goods()).keys().filter(Pastries.is_a_bake)


# Any thunder egg for sale now, now and then, or "".
func _egg_want() -> String:
	var sold: Array = Homestead.on_offer(_home().state, carried_goods()).keys().filter(func(item: String) -> bool: return not ThunderEggs.about(item).is_empty())
	return "" if sold.is_empty() or _luck.randf() >= WANTS_EGG else sold[_luck.randi() % sold.size()]


# Someone we rang, in what they drive. They're not in a hurry: they shop, then sit down if there's somewhere good.
# by is whoever rang them.
func call_in(id: int, kind: String, by := "") -> Dictionary:
	var vehicle := add(true, kind, _pick_wants())
	vehicle.merge({"id": id, "rung": true, "by": by}, true)
	return vehicle


# Someone we talked to on another day, back in the same car.
func _bring_back(vehicle: Dictionary) -> void:
	var home := _home()
	var regulars: Dictionary = home.state.get("regulars", {})
	var ready := regulars.keys().filter(func(id): return RestTalk.is_ready(regulars[id], home.state.day) and not vehicles.any(func(one): return one.id == id))
	if ready.is_empty():
		return
	var id: int = ready.pick_random()
	vehicle.id = id
	vehicle.kind = regulars[id].kind


# With something that was ordered.
func send_truck(order: int, is_water := false) -> void:
	add(true, "tanker" if is_water else "truck").merge({"wants": [], "order": order}, true)


# It stops at the mailbox, or with none by the sign, or where everyone first came in, if there's room for it there and for a pallet
# beside it.
func _think_about_unloading(vehicle: Dictionary) -> void:
	var by := _unloads_by(vehicle)
	if not Parking.usable(_home().state, vehicle.kind).is_empty():
		_think_about_a_bay(vehicle, by)
		return
	if vehicle.x - by > PICKS_FROM:
		return
	var orders := _home().orders
	var spots := spots_for(vehicle, by)
	_nearest_mailbox_first(vehicle, spots, by, func(spot: float) -> float: return spot)
	var room := {} if orders.is_water(vehicle.order) else orders.room()
	for spot in spots:
		if orders.can_unload(vehicle.order, spot, room):
			vehicle.merge({"doing": PULLING_IN, "spot": spot, "wait": UNLOADS.x, "eases": _eases(vehicle, spot, false)}, true)
			return
	orders.put_off(vehicle.order, _why_no_room(vehicle, by, spots.is_empty()))
	vehicle.erase("order")


# Where the delivery truck would like to stop, so its pallet goes down right beside the mailbox. With water, it's level with the tank.
func _unloads_by(vehicle: Dictionary) -> float:
	var tank := Water.tank_in(_home().state) if _home().orders.is_water(vehicle.order) else 0
	if tank != 0:
		return Plot.middle_of(_home().state.builds[tank]).x
	var sign: Variant = _sign_ahead(vehicle, false)
	var box := Mailbox.along(_home().state, INF)
	return box - Orders.BEHIND if box != INF else Plot.START.x if sign == null else sign


# Puts places it could stop in order, the nearest to by first, and anywhere someone's standing last, as in spots_for. Only with a
# mailbox to be near. where gives a place's x.
func _nearest_mailbox_first(vehicle: Dictionary, places: Array, by: float, where: Callable) -> void:
	if Mailbox.id_in(_home().state) == 0:
		return
	var far := {}
	for place in places:
		var x: float = where.call(place)
		far[place] = absf(x - by) + (1000.0 if _has_someone_in_it(vehicle.kind, x) else 0.0)
	places.sort_custom(func(a, b): return far[a] < far[b])


# Why the delivery truck couldn't drop its pallet: nowhere to stop, or nowhere to put it. The No parking marks, and then the
# paths kept clear, get the blame only when it would have stopped without them.
func _why_no_room(vehicle: Dictionary, by: float, is_nowhere_to_stop: bool) -> String:
	if not is_nowhere_to_stop:
		return Orders.NO_ROOM_FOR_IT
	var state := _home().state
	if not state.no_parking.is_empty() and _could_stop(vehicle, by, Parking.kept_clear(state, false)):
		return Orders.NO_PARKING_MARKED
	# Driveway crossings are ways in, like paths.
	if not (Parking.path_ends(state).is_empty() and Parking.driveway_ends(state).is_empty()) and _could_stop(vehicle, by, Parking.kept_clear(state, true, false)):
		return Orders.NO_PARKING_PATHS
	return Orders.NO_PARKING


# Whether it would find somewhere on the strip if only these columns were kept clear. With bays it could use, the strip is
# only overflow, so nothing may be built behind.
func _could_stop(vehicle: Dictionary, by: float, clear: Dictionary) -> bool:
	var state := _home().state
	var is_overflow := not Parking.usable(state, vehicle.kind).is_empty()
	return spots_for(vehicle, by, clear).any(func(spot: float) -> bool: return not is_overflow or Parking.is_clear_behind(state, spot, vehicle.kind))


# With bays it could use, a delivery bay first, then any bay it fits, then the strip, wherever there's room for the pallet. With no
# delivery bay, it's whichever of the rest is nearest the mailbox.
func _think_about_a_bay(vehicle: Dictionary, by: float) -> void:
	if not _can_decide(vehicle, by):
		return
	var orders := _home().orders
	var room := {} if orders.is_water(vehicle.order) else orders.room()
	var places := places_for(vehicle, Vector2(by, 0.0), by)
	if not Parking.usable(_home().state, vehicle.kind).any(func(id: int) -> bool: return Parking.setting(_home().state.builds[id]) == "deliveries"):
		_nearest_mailbox_first(vehicle, places, by, func(place: Dictionary) -> float: return place.spot)
	var bay_had_no_room := false
	for place: Dictionary in places:
		if orders.can_unload(vehicle.order, place.spot, room):
			_pull_in(vehicle, place, {"wait": UNLOADS.x})
			return
		bay_had_no_room = bay_had_no_room or place.bay != 0 and Parking.setting(_home().state.builds[place.bay]) == "deliveries"
	var why := Orders.NO_ROOM_BY_BAY if bay_had_no_room else _why_no_room(vehicle, by, places.is_empty())
	orders.put_off(vehicle.order, why)
	vehicle.erase("order")


func _unload(vehicle: Dictionary, seconds: float) -> void:
	vehicle.wait = vehicle.get("wait", 0.0) - seconds
	if vehicle.wait > 0.0:
		return
	if vehicle.has("order"):
		_home().orders.unload(vehicle.order, vehicle.spot)
		vehicle.erase("order")
		vehicle.wait = UNLOADS.y
	else:
		vehicle.doing = LEAVING


func _drive(vehicle: Dictionary, seconds: float) -> void:
	# Not an ambulance: someone's waiting for it, and Rescue puts it on its spot if it's held up.
	if vehicle.doing == PULLING_IN and vehicle.has("waits_for") and vehicle.kind != "ambulance" and _would_shut_in(vehicle, _by(vehicle.waits_for)):
		_give_up_its_spot(vehicle)
	match vehicle.doing:
		DRIVING:
			# Booked into a space, so it's made up its mind: it only drives on to its turn.
			if vehicle.has("lot"):
				_drive_to_turn(vehicle, seconds)
				return
			if vehicle.has("order"):
				_think_about_unloading(vehicle)
			if vehicle.get("rests", false):
				_think_about_resting(vehicle)
			elif not vehicle.wants.is_empty():
				_think_about_stopping(vehicle)
			elif (vehicle.has("staff") or vehicle.has("applying")) and not vehicle.has("passes"):
				_think_about_work(vehicle)
			elif not vehicle.get("hungry", []).is_empty() and not vehicle.has("hungry_for"):
				_think_about_eating(vehicle)
			elif _may_read_sign(vehicle):
				_think_about_stopping(vehicle)
			vehicle.speed = move_toward(vehicle.speed, minf(vehicle.cruise, _room_ahead(vehicle)), BRAKES * 2.0 * seconds)
		PULLING_IN:
			var left: float = vehicle.x - vehicle.spot
			var most := minf(minf(sqrt(2.0 * BRAKES * maxf(left, 0.0)) + 0.25, vehicle.cruise), _room_ahead(vehicle))
			vehicle.speed = move_toward(vehicle.speed, most, (PICKS_UP if most > vehicle.speed else BRAKES * 2.0) * seconds)
			if left <= 0.05:
				vehicle.doing = PARKED
				vehicle.speed = 0.0
				if not vehicle.kind in AT_WORK:
					_send_in(vehicle)
				return
		PARKED:
			if vehicle.kind in DELIVERS:
				_unload(vehicle, seconds)
			return
		LEAVING:
			if vehicle.speed == 0.0 and _goes_over_the_cab(vehicle):
				vehicle.for_cab = vehicle.get("for_cab", 0.0) + seconds
			if vehicle.speed == 0.0 and not _can_pull_out(vehicle):
				return
			vehicle.speed = move_toward(vehicle.speed, minf(vehicle.cruise, _room_ahead(vehicle)), PICKS_UP * seconds)
			if vehicle.spot - vehicle.x > STRAIGHT_OUT + turns_out(vehicle.kind, vehicle.bay != 0):
				vehicle.doing = DRIVING
				# Out on the land side of the lane, and back to its middle from here.
				vehicle.spot = vehicle.x
				vehicle.eases = CAME_OUT
				# Out of the bay, so it's free for the next one.
				vehicle.bay = 0
		TURNING_IN, BACKING_OUT:
			_follow(vehicle, seconds)
			return
		IN_SPACE:
			if vehicle.has("wants_out") and not _start_out(vehicle) and vehicle.get("no_way", false):
				_wait_to_leave(vehicle, seconds)
			return
	vehicle.x += vehicle.way * vehicle.speed * seconds
	vehicle.y = across(vehicle.kind, vehicle.way, vehicle.doing, vehicle.spot, vehicle.x, vehicle.bay != 0, vehicle.get("eases", Vector2(-1.0, 0.0)))


# How far across the road something is, from how far along it's got. The same sum on every PC, so it's smooth however often
# there's news.
# in_bay is for one going into, or out of, a parking bay.
# eases is, for a car pulling in, how far before its spot it starts easing over and where across the lane it was then (see
# _eases); x below 0 is one that was in the lane's middle with all the room it wanted.
static func across(kind: String, way: float, doing: int, spot: float, x: float, in_bay := false, eases := Vector2(-1.0, 0.0)) -> float:
	if way > 0.0:
		return Plot.FAR_LANE
	match doing:
		PULLING_IN:
			var rolls := rolls_on(kind, in_bay)
			var turned := rolls + turns_in(kind, in_bay)
			var from := turned + KEEPS_LEFT if eases.x < 0.0 else eases.x
			var was := Plot.NEAR_LANE if eases.x < 0.0 else eases.y
			# Over to the land side of the lane in the last KEEPS_LEFT before the turn, or for one that chose late, while it turns.
			var over := maxf(rolls, from - KEEPS_LEFT)
			var turning := lerpf(Plot.LAYBY, Plot.TURNS_FROM, smoothstep(rolls, turned, x - spot))
			return turning + (was - Plot.TURNS_FROM) * (1.0 - _ease((from - (x - spot)) / maxf(from - over, 0.01)))
		PARKED:
			return Plot.LAYBY
		LEAVING:
			return lerpf(Plot.LAYBY, Plot.TURNS_FROM, smoothstep(STRAIGHT_OUT, STRAIGHT_OUT + turns_out(kind, in_bay), spot - x))
	# On the road it keeps left near its spot: on its way to a car park's turn, or just out of a spot or a car park. One
	# just out goes by the one side only, so drawn a little behind it never swings out and back.
	return keeping_left(maxf(spot - x, 0.0) if eases == CAME_OUT else absf(x - spot))


# A car choosing its spot eases over from where it is across the lane: from KEEPS_LEFT before its turn, or from here if
# it's chosen later than that. It never jumps only because spots and spaces are chosen at least their turn ahead (see
# spots_for and _space_for); one chosen closer would.
static func _eases(vehicle: Dictionary, spot: float, in_bay: bool) -> Vector2:
	return Vector2(minf(vehicle.x - spot, rolls_on(vehicle.kind, in_bay) + turns_in(vehicle.kind, in_bay) + KEEPS_LEFT), vehicle.y)


# Across the near lane, this far from where a driver's over on its land side for a turn.
# The ease is one that starts and ends without any turn of the wheel, so it runs into a turn off the road, or out of one,
# without a jolt.
static func keeping_left(from: float) -> float:
	return lerpf(Plot.TURNS_FROM, Plot.NEAR_LANE, _ease(from / KEEPS_LEFT))


static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func rolls_on(kind: String, in_bay: bool) -> float:
	return BAY_ROLLS_ON if in_bay else ROLLS_ON[kind]


static func turns_in(kind: String, in_bay: bool) -> float:
	return BAY_TURNS_IN if in_bay else TURNS_IN[kind]


static func turns_out(kind: String, in_bay: bool) -> float:
	return BAY_TURNS_OUT if in_bay else TURNS_OUT[kind]


# As fast as it can go without running into whoever's in front. Spots are only
# picked where there's room to get in and out round anyone parked, so those don't count.
# One pulling in or out on the strip also stops for a car park car holding strip it's still to go over, and while that's
# what it's stopped for, it says so in waits_for.
func _room_ahead(vehicle: Dictionary) -> float:
	var room := 99.0
	var crossing := {}
	if vehicle.doing in [PULLING_IN, LEAVING] and not _claims.is_empty():
		crossing = _holding_strip(vehicle)
	var waits_for := 0
	for other in vehicles:
		var is_let_in: bool = other.kind == "ambulance" and other.doing == LEAVING and other.speed > 0.0 and vehicle.way < 0
		var is_in_lane: bool = absf(other.y - vehicle.y) < 1.2 or is_let_in
		# One in a car park is only in the way while some of it's still in the near lane, or it's going out onto it.
		var is_other_in: bool = is_in_car_park(other)
		if is_other_in:
			is_in_lane = vehicle.way < 0 and (other.y < Plot.ROAD_EDGE + LENGTHS[other.kind] / 2.0 or other.doing == BACKING_OUT and other.get("goes", false))
		# And one turning off the road goes across the strip, not along it, so nobody on the strip is in its way, once
		# they're out of the lane.
		elif is_in_car_park(vehicle) and is_on_strip(other) and other.y > Plot.ROAD_EDGE:
			is_in_lane = false
		var is_crossing: bool = is_other_in and not crossing.is_empty() and crossing.has(other.id)
		if other.id != vehicle.id and (is_in_lane or is_crossing) and not (vehicle.doing in [PULLING_IN, LEAVING] and _is_waiting(other) and other.doing != DRIVING):
			var ahead: float = (other.x - vehicle.x) * vehicle.way
			var gap: float = ahead - (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0
			# One on its way out may come out onto the road nearer than it is now.
			if is_crossing and other.doing == BACKING_OUT and not other.get("goes", false):
				gap = minf(gap, vehicle.x - LENGTHS[vehicle.kind] / 2.0 - _on_the_road(other).y)
			if ahead > 0.0 and gap < room:
				room = gap
				waits_for = other.id if is_crossing else 0
	if waits_for != 0:
		vehicle.waits_for = waits_for
	elif vehicle.has("waits_for"):
		vehicle.erase("waits_for")
	return maxf(room - GAP, 0.0) * 1.2


# {id: true} for every car park car holding strip this one, pulling in or out, is still to go over.
func _holding_strip(vehicle: Dictionary) -> Dictionary:
	var out := {}
	var reach := _strip_reach(vehicle)
	if reach.x <= reach.y:
		for x in range(floori(reach.x + CarParkRoute.NUDGE), floori(reach.y - CarParkRoute.NUDGE) + 1):
			for y in [-2, -1]:
				for id: int in _claims.get(Vector2i(x, y), {}):
					out[id] = true
	return out


# Whether one stopping for this car on its way out of a car park can't stop until it's across the car's way onto the road.
# The car would wait for it to go and it'd wait for the car, for good, or till it settles for half the gap. It's the other side
# of what _road_clear_at lets go.
static func _would_shut_in(vehicle: Dictionary, leaver: Dictionary) -> bool:
	if leaver.get("doing", DRIVING) != BACKING_OUT or leaver.get("goes", false) or leaver.x >= vehicle.x:
		return false
	var stops: float = vehicle.x - vehicle.speed * vehicle.speed / (4.0 * BRAKES) - LENGTHS[vehicle.kind] / 2.0
	return stops < _on_the_road(leaver).y + GAP


# The cars on their way out of a car park that this one's too close to stop clear of, so it can't pull in past them.
func _too_near_to_stop_for(vehicle: Dictionary) -> Array:
	if _claims.is_empty():
		return []
	return vehicles.filter(func(other: Dictionary) -> bool: return _would_shut_in(vehicle, other))


# Whether pulling in here would take it over strip that one of these cars holds.
func _goes_over(vehicle: Dictionary, spot: float, in_bay: bool, leavers: Array) -> bool:
	if leavers.is_empty():
		return false
	var held := _holding_strip({"kind": vehicle.kind, "way": vehicle.way, "x": vehicle.x, "doing": PULLING_IN, "spot": spot, "bay": int(in_bay), "eases": _eases(vehicle, spot, in_bay)})
	return leavers.any(func(leaver: Dictionary) -> bool: return held.has(leaver.id))


# A driver who'd shut a car in drives on instead. Still in the lane, it eases back to the middle of it from where it is, and
# already turning off, it pulls out again. One of our own looks for anywhere further along, and anyone else has missed their
# stop.
func _give_up_its_spot(vehicle: Dictionary) -> void:
	if vehicle.y <= Plot.TURNS_FROM:
		var far := _undo(_ease, inverse_lerp(Plot.TURNS_FROM, Plot.NEAR_LANE, vehicle.y)) * KEEPS_LEFT
		vehicle.merge({"doing": DRIVING, "spot": vehicle.x + far, "eases": CAME_OUT}, true)
	else:
		var far := _undo(func(t: float) -> float: return smoothstep(0.0, 1.0, t), inverse_lerp(Plot.LAYBY, Plot.TURNS_FROM, vehicle.y)) * turns_out(vehicle.kind, false)
		vehicle.merge({"doing": LEAVING, "spot": vehicle.x + STRAIGHT_OUT + far}, true)
	vehicle.bay = 0
	vehicle.erase("waits_for")
	if vehicle.has("staff"):
		vehicle.looks_further = true
		return
	if vehicle.has("order"):
		_home().orders.put_off(vehicle.order, Orders.NO_PARKING)
		vehicle.erase("order")
		return
	for key in ["hungry_for", "is_resting"]:
		vehicle.erase(key)
	vehicle.merge({"wants": [], "hungry": [], "rests": false, "passes": true}, true)
	if vehicle.get("rung", false) or vehicle.has("applying"):
		_drove_by(vehicle, "park")
	if not vehicle.has("applying"):
		_no_place()
		_home().change({"do": "drove_on", "id": vehicle.id})


# How far along a curve, that climbs from 0 at 0 to 1 at 1, it gets to this.
static func _undo(curve: Callable, to: float) -> float:
	var low := 0.0
	var high := 1.0
	for i in 16:
		var middle := (low + high) / 2.0
		if curve.call(middle) < to:
			low = middle
		else:
			high = middle
	return high


# The x the strip (rows -2 and -1) runs from and to under where a vehicle pulling in or out is still to go, as Vector2(from,
# to), or from past to if none.
static func _strip_reach(vehicle: Dictionary) -> Vector2:
	var in_bay: bool = vehicle.bay != 0
	var from: float = vehicle.x
	var to: float = vehicle.x
	if vehicle.doing == PULLING_IN:
		from = vehicle.spot
		to = minf(vehicle.x, vehicle.spot + rolls_on(vehicle.kind, in_bay) + turns_in(vehicle.kind, in_bay))
	elif vehicle.doing == LEAVING:
		from = vehicle.spot - STRAIGHT_OUT - turns_out(vehicle.kind, in_bay)
		to = minf(vehicle.x, vehicle.spot)
	var out := Vector2(INF, -INF)
	if to < from:
		return out
	var half: float = LENGTHS[vehicle.kind] / 2.0
	var at := from
	while true:
		if across(vehicle.kind, vehicle.way, vehicle.doing, vehicle.spot, at, in_bay, vehicle.get("eases", Vector2(-1.0, 0.0))) + HALF_WIDE > -2.0 + CarParkRoute.NUDGE:
			out = Vector2(minf(out.x, at - half), maxf(out.y, at + half))
		if at >= to:
			return out
		at = minf(at + 0.25, to)
	return out


static func _is_waiting(vehicle: Dictionary) -> bool:
	return vehicle.doing == PARKED or vehicle.doing == LEAVING and vehicle.speed == 0.0


# Pulling in to the roadside, parked there, or pulling out.
static func is_on_strip(vehicle: Dictionary) -> bool:
	return vehicle.doing in [PULLING_IN, PARKED, LEAVING]


static func is_in_car_park(vehicle: Dictionary) -> bool:
	return vehicle.doing in [TURNING_IN, IN_SPACE, BACKING_OUT]


# {cell: true}, every tile on the strip or land a car on its way into a space or out of one is still to drive over, so
# nobody takes up driveway from under it: its way from where it holds on, or the whole way in for a booked car still on
# the road. Worked out when it's first asked for in a step.
func cells_in_use() -> Dictionary:
	if _in_use == null:
		var out := {}
		for one in vehicles:
			if not one.has("cells") or one.doing == IN_SPACE:
				continue
			var cells: Array = one.cells
			for i in range(one.held_from, cells.size()):
				for tile: Vector2i in cells[i]:
					out[tile] = true
		_in_use = out
	return _in_use


# Whether a car has this car space: booked, turning in, parked in it or backing out, or in it as far as everyone's heard.
func is_space_in_use(space: int) -> bool:
	return _home().state.get("in_spaces", {}).has(space) or vehicles.any(func(one: Dictionary) -> bool: return one.get("lot", 0) == space)


# A car in a car park that's on the road, or about to be: turning in and not off it yet, or backing out once it's going.
# One waiting at the road's edge lets the first one go, as one waiting on the strip does, or two waiting at two crossings
# can wait for each other, round through a booked car stopped at its turn, for good.
static func _is_on_the_road(vehicle: Dictionary) -> bool:
	match vehicle.doing:
		TURNING_IN:
			return vehicle.y < Plot.ROAD_EDGE
		BACKING_OUT:
			return vehicle.get("goes", false)
	return false


# Anyone else who's waiting to pull out lets the first one go. Cars in a car park are only traffic on the road.
func _can_pull_out(vehicle: Dictionary) -> bool:
	return _road_clear_at(vehicle, vehicle.x) and not _goes_over_the_cab(vehicle)


# Whether Wal's cab is stopped too close in front for this one to be out in the lane, tail and all, before it gets there. Few
# stop that close while a cab's about, but one that was there already can be, most often with the cab at Taxi.STAND because the
# rest of the front's full. It waits till the cab's gone, or for WAITS_FOR_CAB, unless it's already on its way out.
func _goes_over_the_cab(vehicle: Dictionary) -> bool:
	var state := _home().state
	if vehicle.spot - vehicle.x > STRAIGHT_OUT or vehicle.get("for_cab", 0.0) >= WAITS_FOR_CAB or not Taxi.is_about(state):
		return false
	var ahead: float = vehicle.x - Taxi.stand_of(state).x
	return ahead > 0.0 and ahead < STRAIGHT_OUT + turns_out(vehicle.kind, vehicle.bay != 0) + LENGTHS[vehicle.kind]


# Whether it can come out onto the near lane at x, as for pulling out: nobody coming close behind it, or just in front.
# One backing out of a car park doesn't wait for anyone stopped GAP clear behind where it goes on the road, nor for one on
# the strip waiting for it that's as clear in front. One that's waited EDGES_OUT_AFTER at the road's edge needs only half the
# gap, as an ambulance does. So does one with a car stopped for it that can't turn in till it's out of the way: each would
# wait for the other for good, with everyone behind.
func _road_clear_at(vehicle: Dictionary, x: float) -> bool:
	var is_leaver: bool = vehicle.doing == BACKING_OUT
	var share := PUSHES_IN if vehicle.kind == "ambulance" or is_leaver and vehicle.get("at_edge", 0.0) >= EDGES_OUT_AFTER else 1.0
	var road := Vector2(INF, -INF)
	for other in vehicles:
		if other.id == vehicle.id or is_in_car_park(other) and not _is_on_the_road(other):
			continue
		var halves: float = (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0
		if other.way == 1 or _is_waiting(other) or other.x < x - LOOKS_AHEAD * share - halves or other.x > x + LOOKS_BACK * share + halves:
			continue
		# Stopped part way out, it goes on again without waiting for whoever's stopped behind it in the lane: they're waiting for it.
		if vehicle.doing == LEAVING and other.speed < 0.1 and other.x > x and absf(other.y - vehicle.y) < 1.2:
			continue
		var is_for_it: bool = other.get("waits_for", 0) == vehicle.id
		if is_leaver and (is_for_it or other.speed < 0.1):
			if road.x > road.y:
				road = _on_the_road(vehicle)
			var half: float = LENGTHS[other.kind] / 2.0
			var clear := GAP * (PUSHES_IN if _waits_to_turn_in(other, vehicle) else share)
			if other.x - half - road.y >= clear or is_for_it and road.x - other.x - half >= GAP:
				continue
		return false
	return true


# Whether this one's still on the road, stopped by its turn into the car park for tiles that car has.
static func _waits_to_turn_in(vehicle: Dictionary, holder: Dictionary) -> bool:
	return vehicle.doing == DRIVING and vehicle.get("held_to", 0) < 0 and vehicle.get("blocked_by", 0) == holder.id


# The x its way out runs from and to on the road, as Vector2(from, to).
static func _on_the_road(vehicle: Dictionary) -> Vector2:
	var out := Vector2(INF, -INF)
	for at: Vector2 in vehicle.route:
		if at.y < -2.0:
			out = Vector2(minf(out.x, at.x), maxf(out.y, at.x))
	return out


# Where the driver gets out and comes back to. A car in a space has its own, in the lane behind it.
static func _door_of(vehicle: Dictionary) -> Vector2:
	if vehicle.has("door"):
		return vehicle.door
	return Vector2(vehicle.spot - DOORS[vehicle.kind], DOOR)


func _think_about_stopping(vehicle: Dictionary) -> void:
	var sign: Variant = _sign_ahead(vehicle)
	if sign == null:
		return
	var state := _home().state
	var offer := Homestead.on_offer(state, carried_goods())
	var is_sold := _sold_here(offer)
	var wanted: Array = _sign_pull(vehicle, vehicle.wants.filter(is_sold), is_sold)
	# They've made up their mind, one way or the other.
	vehicle.wants = []
	if vehicle.has("lunch") and not wanted.is_empty() and not has_hungry_room("lunch"):
		_home().today.drove_on = _home().today.get("drove_on", 0) + 1
		return
	# Someone we rang said they'd come, so they do, even with nothing on the sign for them, if there's a seat for them.
	if wanted.is_empty() and not (vehicle.get("rung", false) and _rung_may_sit()):
		if vehicle.get("rung", false):
			_drove_by(vehicle)
		return
	var places := places_for(vehicle, _target(wanted, sign), sign)
	if not places.is_empty():
		_pull_in(vehicle, places[0], {"wants": wanted})
		return
	_no_place()
	_home().change({"do": "drove_on", "id": vehicle.id})
	if vehicle.get("rung", false):
		_drove_by(vehicle, "park")
	_make_room()


# Whether an item on offer (Homestead.on_offer) is one a till could take their money for: a box, or a counter or bell with room in its
# line.
func _sold_here(offer: Dictionary) -> Callable:
	var state := _home().state
	return func(item: String) -> bool: return offer.has(item) and offer[item].any(func(id): return has_till_for(Zones.zone_of(state, id), item))


# It wanted to stop near here and found nowhere, so it drives on. That's counted for the morning as nowhere left to park.
func _no_place() -> void:
	_home().today.no_space += 1


# Whether it's time to make up its mind about stopping for something at this x: it's still ahead, and close enough to read,
# or, if there are bays it could use, it's about to reach the land.
func _can_decide(vehicle: Dictionary, at: float) -> bool:
	if vehicle.x <= at:
		return false
	if vehicle.x - at < READS_FROM:
		return true
	if vehicle.x >= Plot.SIZE.x + DECIDES_BEFORE:
		return false
	return not Parking.usable(_home().state, vehicle.kind).is_empty() or _may_use_spaces(vehicle) and routable_spaces(LaneMap.of(_home().state)) > 0


# Where it could stop, best first, as {spot, bay}, with bay 0 for the strip. near is what it came for, and the strip is tried
# round by, as it always has been. With bays it could use, the free ones come first, smallest and then nearest what it came
# for, and then only places on the strip with nothing built behind. Nobody but a delivery truck takes a bay that would leave a
# free delivery bay too tight for the truck. A free car space it may use is {space}: first unless it's much further to walk.
func places_for(vehicle: Dictionary, near: Vector2, by: float) -> Array:
	var out := _places_by_road(vehicle, near, by)
	var space := _space_for(vehicle, near)
	if space.is_empty():
		return out
	# A space goes first unless it's much further to walk from than the best place by the road.
	var is_near: bool = out.is_empty() or space.far <= Vector2(out[0].spot, Plot.LAYBY).distance_to(near) + FURTHER_OK
	space.erase("far")
	return [space] + out if is_near else out + [space]


# Places for it on the roadside: on the strip, or in a bay.
func _places_by_road(vehicle: Dictionary, near: Vector2, by: float) -> Array:
	var state := _home().state
	var bays := Parking.usable(state, vehicle.kind)
	if bays.is_empty():
		return spots_for(vehicle, by).map(func(spot: float) -> Dictionary: return {"spot": spot, "bay": 0})
	var free := []
	var cab := Taxi.keeps_clear(state)
	var leavers := _too_near_to_stop_for(vehicle)
	for id in bays:
		var bay: Dictionary = state.builds[id]
		var spot := Parking.spot_of(bay)
		if is_parked_in(id) or vehicle.x - spot <= maxf(12.0, BAY_ROLLS_ON + BAY_TURNS_IN) or Parking.covers(cab, spot, vehicle.kind) or _goes_over(vehicle, spot, true, leavers):
			continue
		if vehicles.all(func(other: Dictionary) -> bool: return _leaves_room(other, vehicle, spot, true)) and not Parking.shuts_out_deliveries(state, vehicle.kind, spot, vehicles):
			free.append([Parking._order(bay, vehicle.kind) + [Vector2(spot, Plot.LAYBY).distance_to(near)], {"spot": spot, "bay": id}])
	free.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out := free.map(func(one: Array) -> Dictionary: return one[1])
	for spot: float in spots_for(vehicle, by):
		if Parking.is_clear_behind(state, spot, vehicle.kind):
			out.append({"spot": spot, "bay": 0})
	return out


# The free space nearest what it came for, as {space, far}, with far how far that is, or {}.
func _space_for(vehicle: Dictionary, near: Vector2) -> Dictionary:
	if not _may_use_spaces(vehicle):
		return {}
	var state := _home().state
	var map := LaneMap.of(state)
	if routable_spaces(map) == 0:
		return {}
	var taken: Dictionary = state.get("in_spaces", {}).duplicate()
	for one in vehicles:
		if one.has("lot"):
			taken[one.lot] = true
	var best := {}
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what != Parking.SPACE or taken.has(id):
			continue
		var cell := Vector2i(build.cell)
		if not CarParkRoute.is_routable(map, cell):
			continue
		var far: float = CarParkRoute.parked_at(map, cell).position.distance_to(near)
		if not (best.is_empty() or far < best.far or far == best.far and id < best.space):
			continue
		# With room to brake for the turn, as for a bay.
		if vehicle.x - CarParkRoute.way_in(map, cell).starts > maxf(12.0, BAY_ROLLS_ON + BAY_TURNS_IN):
			best = {"space": id, "far": far}
	return best


# Whether it's someone who may park in a car space: a car or ute on this side of the road, in for goods, a rest or a feed,
# or rung.
static func _may_use_spaces(vehicle: Dictionary) -> bool:
	return vehicle.way < 0 and vehicle.kind in USES_SPACES and not (vehicle.has("staff") or vehicle.has("applying") or vehicle.has("order"))


# How many car spaces cars can drive into and back out of. Asked by every car every step while it makes up its mind, so
# it's kept on the map, which is made again whenever the car parks change.
static func routable_spaces(map: LaneMap) -> int:
	if not map.has_meta(_ROUTABLE_SPACES):
		map.set_meta(_ROUTABLE_SPACES, map.spaces.keys().filter(func(cell: Vector2i) -> bool: return CarParkRoute.is_routable(map, cell)).size())
	return map.get_meta(_ROUTABLE_SPACES)


func _pull_in(vehicle: Dictionary, place: Dictionary, extra := {}) -> void:
	if place.has("space"):
		_book(vehicle, place.space)
		vehicle.merge(extra, true)
		return
	vehicle.merge({"doing": PULLING_IN, "spot": place.spot, "bay": place.bay, "eases": _eases(vehicle, place.spot, place.bay != 0)}, true)
	vehicle.merge(extra, true)


# It's taken this space, so it keeps its way in. It stays a car on the road, slowing down for its turn, and its bay says
# the space is taken on every PC from now.
func _book(vehicle: Dictionary, id: int) -> void:
	var map := LaneMap.of(_home().state)
	var cell := Vector2i(_home().state.builds[id].cell)
	var way_in := CarParkRoute.way_in(map, cell)
	var parked := CarParkRoute.parked_at(map, cell)
	# The space's open end, which its nose is away from. The driver gets out at its mouth, just into the lane, on its left,
	# clear of cars passing in the lane.
	var front := -Vector2.from_angle(parked.facing)
	var depth: float = Things.BUILDS[Parking.SPACE].size.y
	var door: Vector2 = parked.position + front * (depth / 2.0 + 0.3) + Vector2(LaneMap.keep_left(Vector2i(front.round()))) * 0.4
	vehicle.erase("eases")
	vehicle.merge({"lot": id, "route": way_in.points, "facings": way_in.facings, "along": way_in.along, "door": door, "spot": way_in.starts, "bay": id}, true)
	vehicle.merge({"cells": way_in.cells, "moves": way_in.moves, "held_from": 0, "held_to": -1}, true)
	_in_use = null


# A booked car on the road, slowing so it's down to car park speed where its way in starts, and then turning in. Until it's
# booked its turn off the road, it's ready to stop at it, and waits there on the road, holding up the road behind.
func _drive_to_turn(vehicle: Dictionary, seconds: float) -> void:
	_hold(vehicle, seconds)
	var left: float = maxf(vehicle.x - vehicle.spot, 0.0)
	var slows := sqrt(IN_CAR_PARK * IN_CAR_PARK + 2.0 * BRAKES * left)
	if vehicle.held_to < 0:
		slows = minf(slows, sqrt(2.0 * BRAKES * left))
	vehicle.speed = move_toward(vehicle.speed, minf(minf(vehicle.cruise, _room_ahead(vehicle)), slows), BRAKES * 2.0 * seconds)
	vehicle.x = maxf(vehicle.x + vehicle.way * vehicle.speed * seconds, vehicle.spot)
	vehicle.y = across(vehicle.kind, vehicle.way, DRIVING, vehicle.spot, vehicle.x)
	_count_stuck(vehicle, seconds)
	if vehicle.x <= vehicle.spot and vehicle.held_to >= 0:
		vehicle.erase("at_turn")
		vehicle.merge({"doing": TURNING_IN, "at": 0.0, "facing": PI}, true)
		return
	# Waiting at its turn, it counts, and in the end gives up. That undoes any knot of cars waiting on each other that the
	# backstop can't see as a jam.
	if vehicle.held_to < 0 and vehicle.x - vehicle.spot < 0.5:
		vehicle.at_turn = vehicle.get("at_turn", 0.0) + seconds
		if vehicle.at_turn > WAITS_AT_TURN:
			_give_up_its_space(vehicle)
	else:
		vehicle.erase("at_turn")


# It gives up on its space: it lets go of all it holds and wants, forgets its booking, and drives on as a car on the road,
# counted for the morning as nowhere left to park. Whoever was waiting on it looks again.
func _give_up_its_space(vehicle: Dictionary) -> void:
	_let_go(vehicle)
	_unstick(vehicle)
	for key in ["lot", "route", "facings", "along", "door", "at_turn", "hungry_for", "is_resting", "waits_for"]:
		vehicle.erase(key)
	vehicle.merge({"bay": 0, "wants": [], "hungry": [], "rests": false, "passes": true}, true)
	for other in vehicles:
		if other.get("waits_for", 0) == vehicle.id:
			other.erase("waits_for")
		if other.get("blocked_by", 0) == vehicle.id:
			for key in ["tried", "blocked_at"]:
				other.erase(key)
	_bump()
	_no_place()
	_home().change({"do": "drove_on", "id": vehicle.id})
	if vehicle.get("rung", false):
		_drove_by(vehicle, "park")


# Along its route, at car park speed: in to the space, or out of it and back to the road. It never goes past what it's
# booked, and slows so it could stop there, or short of anyone in its way.
func _follow(vehicle: Dictionary, seconds: float) -> void:
	# Stopped for someone last step, it's stopped for whatever else held it up, until it looks again.
	if vehicle.get("stopped_for", "") == "person":
		vehicle.stopped_for = vehicle.get("else_for", "")
	_hold(vehicle, seconds)
	var along: PackedFloat32Array = vehicle.along
	var last := along.size() - 1
	var at: float = vehicle.at
	var most := IN_CAR_PARK
	if vehicle.doing == TURNING_IN:
		if vehicle.y < Plot.ROAD_EDGE:
			most = minf(most, _room_ahead(vehicle))
		most = minf(most, sqrt(2.0 * BRAKES * maxf(along[last] - at, 0.0)))
	else:
		var holds: float = along[vehicle.holds]
		var cusp: float = along[vehicle.backs]
		# It looks a tile before it would have to stop, since it needs most of that to stop in, and then, if it had to
		# stop, every step until there's a gap. Where it comes out is joins, not where it's level with now.
		if not vehicle.get("goes", false) and at >= holds - 1.0 and not _has_yet_to_stop(vehicle) and _road_clear_at(vehicle, vehicle.joins):
			vehicle.goes = true
		if at < cusp:
			# Backing, and slowing to a stop where it changes to forwards.
			most = minf(BACKS, sqrt(2.0 * BRAKES * (cusp - at)))
		elif at >= holds and vehicle.get("goes", false):
			most = minf(vehicle.cruise, _room_ahead(vehicle))
		if not vehicle.get("goes", false):
			most = minf(most, sqrt(2.0 * BRAKES * maxf(holds - at, 0.0)))
			if at >= holds - 0.3 and vehicle.stopped_for == "":
				vehicle.stopped_for = "road"
			if at >= holds - 0.3 and vehicle.speed < 0.05:
				vehicle.at_edge = vehicle.get("at_edge", 0.0) + seconds
	var held: float = along[vehicle.held_to]
	if vehicle.held_to < last:
		most = minf(most, sqrt(2.0 * BRAKES * maxf(held - at, 0.0)))
	# Pushing through a car, it still stops for anyone in its way: its push ends there.
	if vehicle.get("pushes", false) and vehicle.get("push_for", "") != "person" and is_in_car_park(vehicle):
		if _people_ahead(vehicle, at + vehicle.speed * vehicle.speed / (2.0 * BRAKES) + SEES_AHEAD)[0] >= 0:
			_stop_pushing(vehicle)
	# Where it stops short of anyone in its way. Creeping, it goes on slowly until it's an elbow from them.
	var stops := INF
	var is_creeping: bool = vehicle.get("creeps", false)
	if not vehicle.get("pushes", false):
		var ahead := _people_ahead(vehicle, at + vehicle.speed * vehicle.speed / (2.0 * BRAKES) + SEES_AHEAD)
		vehicle.in_way = ahead[1]
		if ahead[0] >= 0:
			stops = at if ahead[0] == ahead[2] else maxf(along[ahead[0] - 1], at)
		if is_creeping:
			most = minf(most, CREEP)
		var room := CREEP if is_creeping else sqrt(2.0 * BRAKES * maxf(stops - at, 0.0))
		# Creeping, it's still stopped for them when something else has it going slower, such as where it changes from
		# backing to forwards.
		if stops < INF and (room <= most or is_creeping):
			most = minf(most, room)
			vehicle.else_for = vehicle.stopped_for
			vehicle.stopped_for = "person"
	vehicle.speed = move_toward(vehicle.speed, most, (PICKS_UP if most > vehicle.speed else BRAKES * 2.0) * seconds)
	var to := minf(minf(at + vehicle.speed * seconds, along[last]), held)
	if stops < INF and not is_creeping:
		to = minf(to, maxf(stops, at))
		if stops <= at:
			vehicle.speed = 0.0
	elif stops < INF and to > at and _comes_near(vehicle, to):
		to = at
		vehicle.speed = 0.0
	vehicle.at = to
	_put_on_route(vehicle)
	if not vehicle.get("pushes", false):
		_wait_for_people(vehicle, stops < INF, seconds)
	_count_stuck(vehicle, seconds)
	if vehicle.at < along[last]:
		return
	if vehicle.doing == TURNING_IN:
		_park(vehicle)
	else:
		_rejoin(vehicle)


# Whether there's a stop line where it's going out, and it hasn't pulled up at it yet.
func _has_yet_to_stop(vehicle: Dictionary) -> bool:
	if vehicle.get("at_edge", 0.0) >= STOPS_FOR:
		return false
	var state := _home().state
	var map := LaneMap.of(state)
	var opening := map.opening_at(floori(vehicle.route[vehicle.holds].x))
	return not opening.is_empty() and map.is_stop(opening, state.get("stop_lines", {}))


# Where it is and which way it's facing, from how far along its route it's got.
static func _put_on_route(vehicle: Dictionary) -> void:
	var pose := _pose_at(vehicle, vehicle.at)
	vehicle.x = pose[0].x
	vehicle.y = pose[0].y
	vehicle.facing = pose[1]


# Where it'd be and which way it'd face this far along its route: [place, facing].
static func _pose_at(vehicle: Dictionary, far: float) -> Array:
	var along: PackedFloat32Array = vehicle.along
	var points: PackedVector2Array = vehicle.route
	var facings: PackedFloat32Array = vehicle.facings
	var last := along.size() - 1
	var i := clampi(along.bsearch(far, false) - 1, 0, maxi(last - 1, 0))
	var j := mini(i + 1, last)
	var t := clampf(inverse_lerp(along[i], along[j], far), 0.0, 1.0) if along[j] > along[i] else 1.0
	return [points[i].lerp(points[j], t), lerp_angle(facings[i], facings[j], t)]


# At the end of its way in, nose first in its space. Everyone hears the space is taken, and the driver gets out.
func _park(vehicle: Dictionary) -> void:
	_let_go(vehicle)
	var points: PackedVector2Array = vehicle.route
	var facings: PackedFloat32Array = vehicle.facings
	vehicle.merge({"doing": IN_SPACE, "speed": 0.0, "x": points[-1].x, "y": points[-1].y, "facing": facings[-1]}, true)
	_home().change({"do": "in_space", "space": vehicle.lot, "car": {"id": vehicle.id, "kind": vehicle.kind}})
	_send_in(vehicle)


# The driver's back in, and they're off: out from the roadside, or backing out of their space. One in a space may have
# to wait its turn.
func _leave(vehicle: Dictionary) -> void:
	vehicle.passes = true
	if not vehicle.has("lot"):
		vehicle.doing = LEAVING
	# A car park car only goes from its space: one already on its way in or out carries on.
	elif vehicle.doing == IN_SPACE and not _start_out(vehicle):
		vehicle.wants_out = true


# Backs out of its space, if there's a way out and it can book the first move of it, backing out and swinging round.
# Everyone hears the space is empty. Whether it went. Waiting in its space, it holds nothing, and only tries again once
# something's changed.
func _start_out(vehicle: Dictionary) -> bool:
	if vehicle.get("tried", -1) == _version:
		return false
	var out := _way_out(vehicle)
	vehicle.no_way = out.is_empty()
	if out.is_empty():
		vehicle.tried = _version
		return false
	vehicle.merge({"cells": out.cells, "moves": out.moves, "held_from": 0, "held_to": -1}, true)
	if not _claim(vehicle, 0, 2):
		for key in ["cells", "moves", "held_from", "held_to"]:
			vehicle.erase(key)
		return false
	vehicle.merge({"doing": BACKING_OUT, "speed": 0.0, "at": 0.0, "route": out.points, "facings": out.facings, "along": out.along, "backs": out.backs, "holds": out.holds, "joins": out.joins}, true)
	for key in ["wants_out", "waited", "goes", "no_way"]:
		vehicle.erase(key)
	_home().change({"do": "in_space", "space": vehicle.lot, "car": {}})
	return true


# Its way out of its space, or {} with its space or the way out gone.
func _way_out(vehicle: Dictionary) -> Dictionary:
	var build: Dictionary = _home().state.builds.get(vehicle.lot, {})
	if build.get("what", "") != Parking.SPACE:
		return {}
	return CarParkRoute.way_out(LaneMap.of(_home().state), Vector2i(build.cell), vehicle.kind)


# Waiting in its space to leave with no way out. It gives up after a while, and drives off unseen.
func _wait_to_leave(vehicle: Dictionary, seconds: float) -> void:
	vehicle.waited = vehicle.get("waited", 0.0) + seconds
	if vehicle.waited >= WAITS_TO_LEAVE:
		_home().change({"do": "in_space", "space": vehicle.lot, "car": {}})
		vehicle.gone = true


# Out of the car park and onto the near lane, at the speed it's doing, a car on the road again.
func _rejoin(vehicle: Dictionary) -> void:
	_let_go(vehicle)
	vehicle.merge({"doing": DRIVING, "y": Plot.TURNS_FROM, "spot": vehicle.x, "eases": CAME_OUT, "way": -1, "bay": 0, "passes": true}, true)
	for key in ["lot", "route", "facings", "along", "at", "backs", "holds", "goes", "at_edge", "joins", "facing", "door"]:
		vehicle.erase(key)


# Booking the way ahead. A car with a route holds every tile of cells[i] for held_from <= i <= held_to. A car holding nothing
# yet waits its turn after cars with earlier tickets for tiles they want. Cars holding tiles never wait for wants, only
# claims, so they can't wait on each other in a ring.


func claims() -> Dictionary:
	return _claims


func wanted() -> Dictionary:
	return _wanted


func _bump() -> void:
	_version += 1
	_in_use = null


# The tiles under vehicles on the strip while any car has a route, and the lane map. A strip tile coming free, or a new
# lane map, is a change.
func _watch_strip() -> void:
	var map := LaneMap.of(_home().state)
	if map != _map:
		_map = map
		# A way out worked out again may not go over where it was blocked.
		for one in vehicles:
			one.erase("blocked_at")
		_bump()
	# Where every strip vehicle is, and how fast one pulling in goes: the same as last step, the same tiles.
	var key := []
	if vehicles.any(func(one: Dictionary) -> bool: return one.has("lot") and (one.doing != IN_SPACE or one.has("wants_out"))):
		for one in vehicles:
			if is_on_strip(one):
				key.append_array([one.id, one.x, one.y, one.speed if one.doing == PULLING_IN else 0.0])
	if key == _strip_key:
		return
	_strip_key = key
	var strip := {}
	var kept := {}
	for one in vehicles:
		if not key.is_empty() and is_on_strip(one):
			# Most of them haven't moved since last step.
			var at := [one.x, one.y, one.speed if one.doing == PULLING_IN else 0.0]
			var was: Array = _strip_of.get(one.id, [])
			var tiles: Array = was[1] if not was.is_empty() and was[0] == at else _on_strip(one)
			kept[one.id] = [at, tiles]
			for tile: Vector2i in tiles:
				strip[tile] = one.id
	_strip_of = kept
	var is_freed := false
	for tile: Vector2i in _strip:
		if not strip.has(tile):
			is_freed = true
			break
	_strip = strip
	if is_freed:
		_bump()


# The strip tiles (rows -2 and -1) under a vehicle on the strip, side on. One pulling in has those it's still to go over
# too, once it couldn't stop GAP short of them.
static func _on_strip(vehicle: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for tile in CarParkRoute.body_cells(Vector2(vehicle.x, vehicle.y), 0.0, vehicle.kind, 0.0):
		if tile.y >= -2 and tile.y <= -1:
			out.append(tile)
	if vehicle.doing != PULLING_IN:
		return out
	var reach := _strip_reach(vehicle)
	var stops: float = vehicle.x - vehicle.speed * vehicle.speed / (4.0 * BRAKES) - LENGTHS[vehicle.kind] / 2.0
	if reach.x <= reach.y:
		for x in range(floori(reach.x + CarParkRoute.NUDGE), floori(reach.y - CarParkRoute.NUDGE) + 1):
			if stops < x + 1.0 + GAP:
				out.append_array([Vector2i(x, -2), Vector2i(x, -1)])
	return out


# Lets go of what it's left behind, and books what's ahead that it could need to stop in. Once a step for each car with
# a route, before it moves. A booked car on the road books its turn off the road once it's near it. Stopped in the queue short
# of its turn, it lets that go till it's moving again: whoever it's stuck behind may be waiting for a car that needs those tiles
# to come out.
func _hold(vehicle: Dictionary, _seconds: float) -> void:
	var is_refused := false
	if not is_in_car_park(vehicle):
		if vehicle.speed < 0.05 and vehicle.x - vehicle.spot >= 0.5 and not vehicle.get("pushes", false):
			if vehicle.held_to >= 0 or vehicle.has("ticket"):
				var way := {"cells": vehicle.cells, "moves": vehicle.moves, "held_from": 0, "held_to": -1}
				_let_go(vehicle)
				vehicle.merge(way)
			vehicle.stopped_for = ""
			vehicle.blocked_by = 0
			return
		if vehicle.held_to < 0 and vehicle.x - vehicle.spot <= CLAIMS_FROM:
			is_refused = not _claim(vehicle, 0, 0)
	else:
		var along: PackedFloat32Array = vehicle.along
		var last := along.size() - 1
		var from := clampi(along.bsearch(vehicle.at, false) - 1, 0, vehicle.held_to)
		if from > vehicle.held_from:
			var is_freed := false
			for i in range(vehicle.held_from, from):
				is_freed = _hold_point(vehicle, i, -1) or is_freed
			vehicle.held_from = from
			_in_use = null
			if is_freed:
				_bump()
		var reach: float = vehicle.at + vehicle.speed * vehicle.speed / (2.0 * BRAKES) + CLAIM_MARGIN
		while vehicle.held_to < last and along[vehicle.held_to] < reach:
			if not _claim(vehicle, vehicle.held_to + 1, 1):
				is_refused = true
				break
	if not is_refused:
		vehicle.stopped_for = ""
		vehicle.blocked_by = 0


# Adds 1 to, or takes 1 from, its hold on each tile of point i. Whether this car let go of a tile. Neighbouring points
# share most of their tiles, so mostly it doesn't.
func _hold_point(vehicle: Dictionary, i: int, by: int) -> bool:
	var id: int = vehicle.id
	var is_freed := false
	for tile: Vector2i in vehicle.cells[i]:
		var holders: Variant = _claims.get(tile)
		if holders == null:
			holders = {}
			_claims[tile] = holders
		var many: int = holders.get(id, 0) + by
		if many > 0:
			holders[id] = many
		else:
			holders.erase(id)
			is_freed = true
			if holders.is_empty():
				_claims.erase(tile)
	return is_freed


# Books point i of its route, or the whole move that starts there. Refused when a tile's held by another car or under a
# vehicle on the strip, or, for a car holding nothing yet, wanted by one with an earlier ticket. Refused a move, it takes
# a ticket, of this tier, and wants its tiles. Once refused, it's only tried again when something's changed, or straight
# after it took its ticket. A car pushing through books it whatever the cars it's driving through hold or want. Whether
# it booked it.
func _claim(vehicle: Dictionary, i: int, tier: int) -> bool:
	var is_pushing: bool = vehicle.get("pushes", false)
	if vehicle.get("tried", -1) == _version and not is_pushing:
		return false
	# Still blocked on the tile it was last refused for, with no wants dropped since it marked its own: refused again,
	# without going over the whole move.
	var last: Variant = vehicle.get("blocked_at")
	if last != null and last[0] == i and vehicle.get("marked", -1) == _dropped and not is_pushing:
		var at: Vector2i = last[1]
		var on_it: Variant = _claims.get(at)
		var by := 0
		if on_it != null and (on_it.size() > 1 or not on_it.has(vehicle.id)):
			for other: int in on_it:
				if other != vehicle.id:
					by = other
					break
			vehicle.stopped_for = "claim"
		elif _strip.has(at):
			by = _strip[at]
			vehicle.stopped_for = "strip"
		if by != 0:
			vehicle.blocked_by = by
			vehicle.tried = _version
			return false
	var moves: PackedInt32Array = vehicle.moves
	var to := i
	var is_move := false
	for p in range(0, moves.size(), 2):
		if moves[p] > i:
			break
		if moves[p] == i:
			to = moves[p + 1]
			is_move = true
			break
	var id: int = vehicle.id
	var cells: Array = vehicle.cells
	var holds_nothing: bool = vehicle.held_to < 0
	var ticket: Variant = vehicle.get("ticket")
	var seen := {}
	var holder := 0
	var wanter := 0
	var why := "claim"
	var blocked_at := Vector2i.ZERO
	var past: Dictionary = vehicle.get("push_past", {})
	for j in range(i, to + 1):
		for tile: Vector2i in cells[j]:
			# A point's own tiles are each there once; a move's points share most of theirs.
			if to > i:
				if seen.has(tile):
					continue
				seen[tile] = true
			var holders: Variant = _claims.get(tile)
			if holders != null and (holders.size() > 1 or not holders.has(id)):
				for other: int in holders:
					if other != id and not past.has(other):
						holder = other
						break
				if holder != 0:
					blocked_at = tile
					break
			if _strip.has(tile) and not past.has(_strip[tile]):
				holder = _strip[tile]
				why = "strip"
				blocked_at = tile
				break
			if holds_nothing and wanter == 0:
				var wants: Variant = _wanted.get(tile)
				if wants != null and wants[2] != id and _is_earlier(wants, ticket) and not past.has(wants[2]):
					wanter = wants[2]
		if holder != 0:
			break
	if holder == 0 and wanter == 0:
		for j in range(i, to + 1):
			_hold_point(vehicle, j, 1)
		vehicle.held_to = to
		for key in ["tried", "blocked_at", "marked"]:
			vehicle.erase(key)
		if is_move:
			_drop_wants(vehicle)
		# More claimed can't let a refused car through, so it isn't a change for them.
		_in_use = null
		return true
	vehicle.stopped_for = why
	vehicle.blocked_by = holder if holder != 0 else wanter
	if holder != 0:
		vehicle.blocked_at = [i, blocked_at]
	else:
		vehicle.erase("blocked_at")
	vehicle.marked = _dropped
	if is_move and ticket == null:
		# With a ticket now, it may come before the car that refused it, so it tries again next step.
		_want(vehicle, tier, i, to)
		return false
	if is_move:
		_want(vehicle, tier, i, to)
	vehicle.tried = _version
	return false


# Whether a ticket, [tier, n, ...], comes before another, or before none.
static func _is_earlier(ticket: Array, other: Variant) -> bool:
	return other == null or ticket[0] < other[0] or ticket[0] == other[0] and ticket[1] < other[1]


# Takes a ticket of this tier, if it has none, and wants the tiles of points i to to, where no earlier ticket does.
func _want(vehicle: Dictionary, tier: int, i: int, to: int) -> void:
	if not vehicle.has("ticket"):
		_tickets += 1
		vehicle.ticket = [tier, _tickets]
	var ticket: Array = vehicle.ticket
	var id: int = vehicle.id
	var mine: Dictionary = _wanting.get_or_add(id, {})
	for j in range(i, to + 1):
		for tile: Vector2i in vehicle.cells[j]:
			if mine.has(tile):
				continue
			var was: Variant = _wanted.get(tile)
			if was == null or _is_earlier(ticket, was):
				if was != null:
					_wanting.get(was[2], {}).erase(tile)
				_wanted[tile] = [ticket[0], ticket[1], id]
				mine[tile] = true


# Its ticket and wants go: it got its move, or it's letting go.
func _drop_wants(vehicle: Dictionary) -> void:
	vehicle.erase("ticket")
	var id: int = vehicle.id
	var mine: Dictionary = _wanting.get(id, {})
	_wanting.erase(id)
	if mine.is_empty():
		return
	for tile: Vector2i in mine:
		if _wanted.get(tile, [0, 0, 0])[2] == id:
			_wanted.erase(tile)
	_dropped += 1
	_bump()


# Lets go of every tile it holds and wants, and forgets its booking.
func _let_go(vehicle: Dictionary) -> void:
	if vehicle.has("cells") and vehicle.held_to >= vehicle.held_from:
		var is_freed := false
		for i in range(vehicle.held_from, vehicle.held_to + 1):
			is_freed = _hold_point(vehicle, i, -1) or is_freed
		if is_freed:
			_bump()
	_drop_wants(vehicle)
	for key in ["cells", "moves", "held_from", "held_to", "ticket", "tried", "stopped_for", "blocked_by", "blocked_at", "marked", "else_for", "in_way"]:
		vehicle.erase(key)
	_stop_pushing(vehicle)
	_in_use = null


# People in the way, and the backstop. A car in a car park stops short of anyone standing in its way, toots after a while,
# and creeps up to them so they step aside. A car stuck too long drives through whatever's in its way, so a jam always
# clears. Only the host's cars look: the road's own rules keep cars apart from people on the road.


# Everyone the host knows of within as far as any car on its route could look this step, by the square they stand in: us,
# strangers, staff walking about and the ambulance crew. Once a step, and only when a car in a car park looks; again if
# one looks further than that.
func _people_by_square(around: Rect2) -> Dictionary:
	if _people != null and _people_in.encloses(around):
		return _people
	var area := around if _people == null else around.merge(_people_in)
	for one: Dictionary in vehicles:
		if one.has("along"):
			area = area.merge(Rect2(one.x, one.y, 0.0, 0.0).grow(_looks_up_to(one)))
	# Anyone just on its edge too.
	area = area.grow(0.01)
	var out := {}
	var home := _home()
	for name: String in home.people_here():
		if home.has_spot(name):
			_add_person(out, area, name, home.spot_of(name))
	# Shoppers are most of them, so they're added here rather than one by one.
	for one: Dictionary in shoppers:
		var at: Vector2 = one.at
		if one.doing == "gone" or not area.has_point(at):
			continue
		var square := Vector2i(floori(at.x / PEOPLE_SQUARES), floori(at.y / PEOPLE_SQUARES))
		var here: Variant = out.get(square)
		if here == null:
			out[square] = [one.id, at]
		else:
			here.append(one.id)
			here.append(at)
	for one in home.staff.walkers:
		_add_person(out, area, one.id, one.at)
	for call in home.rescue.calls:
		for one: Dictionary in call.crew:
			_add_person(out, area, "crew", one.at)
	_people = out
	_people_in = area
	return out


# As far from where it is as anyone in its way could be, this step: as far as it could look, and the length of its body
# and an elbow, with a tile to spare for how far it goes this step.
static func _looks_up_to(vehicle: Dictionary) -> float:
	var reach: float = vehicle.speed * vehicle.speed / (2.0 * BRAKES) + SEES_AHEAD
	return reach + Vector2(LENGTHS[vehicle.kind] / 2.0 + Walking.ELBOW, HALF_WIDE + SIDE_ROOM).length() + 1.0


static func _add_person(out: Dictionary, area: Rect2, key: Variant, at: Vector2) -> void:
	if not area.has_point(at):
		return
	var square := Vector2i(floori(at.x / PEOPLE_SQUARES), floori(at.y / PEOPLE_SQUARES))
	var here: Variant = out.get(square)
	if here == null:
		out[square] = [key, at]
	else:
		here.append(key)
		here.append(at)


# Who's in its way as it goes on from where it is to reach along its route: inside its body at a point of its route, or
# within an elbow of the end it's going towards. Only those in the squares round the way it'll go are looked at, and never
# its own driver. [the first point anyone's in its way at, or -1 for nobody, [[key, at], ...] for everyone in its way, and the
# point it's at now], where at its own point it's where it is now.
func _people_ahead(vehicle: Dictionary, reach: float, longer := Walking.ELBOW) -> Array:
	var along: PackedFloat32Array = vehicle.along
	var last := along.size() - 1
	var from := clampi(along.bsearch(vehicle.at, false) - 1, 0, last)
	if not sees_people:
		return [-1, [], from]
	var to := from
	while to < last and along[to + 1] <= reach:
		to += 1
	# Anyone in its way at any of those points is within this of where it is now.
	var half: float = LENGTHS[vehicle.kind] / 2.0
	var far := maxf(along[to] - vehicle.at, 0.0) + Vector2(half + longer, HALF_WIDE + SIDE_ROOM).length()
	var middle := Vector2(vehicle.x, vehicle.y)
	var people := _people_by_square(Rect2(middle, Vector2.ZERO).grow(far))
	if people.is_empty():
		return [-1, [], from]
	var lo := Vector2i(((middle - Vector2.ONE * far) / PEOPLE_SQUARES).floor())
	var hi := Vector2i(((middle + Vector2.ONE * far) / PEOPLE_SQUARES).floor())
	var id: int = vehicle.id
	var near := []
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var here: Variant = people.get(Vector2i(x, y))
			if here == null:
				continue
			for k in range(0, here.size(), 2):
				var key: Variant = here[k]
				if middle.distance_squared_to(here[k + 1]) <= far * far and not (key is int and key == id):
					near.append([key, here[k + 1]])
	if near.is_empty():
		return [-1, [], from]
	var points: PackedVector2Array = vehicle.route
	var facings: PackedFloat32Array = vehicle.facings
	var first := -1
	var in_way := []
	var is_in := []
	is_in.resize(near.size())
	is_in.fill(false)
	var wide := HALF_WIDE + SIDE_ROOM
	for i in range(from, to + 1):
		var at := Vector2(vehicle.x, vehicle.y) if i == from else points[i]
		var forward := Vector2.from_angle(vehicle.facing if i == from else facings[i])
		var side := forward.orthogonal()
		var is_backwards: bool = vehicle.doing == BACKING_OUT and i < vehicle.backs
		var back := -half - (longer if is_backwards else 0.0)
		var front := half + (0.0 if is_backwards else longer)
		# In its way: inside its body at that point, facing that way, lengthened by longer at the end it's going towards,
		# and SIDE_ROOM wider each side.
		for j in near.size():
			if is_in[j]:
				continue
			var off: Vector2 = near[j][1] - at
			if absf(off.dot(side)) > wide:
				continue
			var ahead := off.dot(forward)
			if ahead >= back and ahead <= front:
				is_in[j] = true
				in_way.append(near[j])
				if first < 0:
					first = i
	return [first, in_way, from]


# Whether its body would come within an elbow of anyone in its way, this far along its route.
func _comes_near(vehicle: Dictionary, far: float) -> bool:
	var pose := _pose_at(vehicle, far)
	var body := Box.of(pose[0], Vector2(LENGTHS[vehicle.kind], HALF_WIDE * 2.0), pose[1])
	for one: Array in vehicle.get("in_way", []):
		if body.far_from(one[1]) < Walking.ELBOW:
			return true
	return false


# Stopped for someone CREEPS_AFTER, it toots, once, and creeps, and anyone standing in its way steps aside. Nobody in its
# way for CLEAR_FOR, and it's back to normal.
func _wait_for_people(vehicle: Dictionary, is_anyone: bool, seconds: float) -> void:
	var is_creeping: bool = vehicle.get("creeps", false)
	if is_anyone:
		vehicle.clear = 0.0
		if vehicle.stopped_for == "person" and (vehicle.speed < 0.05 or is_creeping):
			# Anyone walking it's stopped dead can't go on until it does, so they step aside straight away. Asked once, they
			# aren't asked again until they or it have moved.
			for one: Array in vehicle.get("in_way", []):
				if one[0] is int:
					var them := _shopper_of(one[0])
					if them.get("pinned", false) and them.get("asked", []) != [vehicle.id, Vector2(vehicle.x, vehicle.y), them.at]:
						_step_aside(vehicle, true)
						break
			vehicle.waits = vehicle.get("waits", 0.0) + seconds
			if vehicle.waits >= CREEPS_AFTER and not is_creeping:
				vehicle.creeps = true
				_home().change({"do": "toot", "id": vehicle.id, "at": Vector2(vehicle.x, vehicle.y), "kind": vehicle.kind})
				_step_aside(vehicle)
	elif vehicle.has("waits") or is_creeping:
		vehicle.clear = vehicle.get("clear", 0.0) + seconds
		if vehicle.clear >= CLEAR_FOR:
			for key in ["waits", "creeps", "clear"]:
				vehicle.erase(key)


# Strangers standing in its way go to the nearest tile beside them that's off its way: the 8 round them, then the ring
# beyond. Tiles off the lanes first, then the nearest. Its way is from where it is to the end of the move it's on, or 4
# tiles on if that's further. Players step aside on their own PCs; staff stay at their posts. Someone walking that a car
# has stopped dead steps aside too, and then goes on where they were going: only them, if only_pinned.
func _step_aside(vehicle: Dictionary, only_pinned := false) -> void:
	var along: PackedFloat32Array = vehicle.along
	var last := along.size() - 1
	var from := clampi(along.bsearch(vehicle.at, false) - 1, 0, last)
	var to := maxi(_end_of_move(vehicle, from), from)
	while to < last and along[to] < vehicle.at + 4.0:
		to += 1
	var its_way := {}
	for i in range(from, to + 1):
		for tile: Vector2i in vehicle.cells[i]:
			its_way[tile] = true
	var blocked := _home().in_the_way()
	var lanes := LaneMap.of(_home().state)
	for one: Array in vehicle.get("in_way", []):
		if not one[0] is int:
			continue
		var them := _shopper_of(one[0])
		var is_pinned: bool = not them.is_empty() and them.get("pinned", false)
		if them.is_empty() or not them.way.is_empty() and not is_pinned or only_pinned and not is_pinned or them.doing in STAYS_PUT:
			continue
		if only_pinned:
			if them.get("asked", []) == [vehicle.id, Vector2(vehicle.x, vehicle.y), them.at]:
				continue
			them.asked = [vehicle.id, Vector2(vehicle.x, vehicle.y), them.at]
		var here := Vector2i(them.at.floor())
		var best := []
		for ring in [1, 2]:
			for tile in _ring(here, ring):
				var middle := Vector2(tile) + Vector2.ONE * 0.5
				if its_way.has(tile) or tile.y < -2 or not Plot.can_walk_on(tile) or not Walking.is_free(middle, blocked):
					continue
				var way := [tile]
				if ring == 2:
					var by := Vector2i(signi(tile.x - here.x), signi(tile.y - here.y))
					way = [here + by, tile]
					if not blocked.is_open_any(here, here + by) or not blocked.is_open_any(here + by, tile):
						continue
				elif not blocked.is_open_any(here, tile):
					continue
				var on_lane := 1 if lanes.lanes.has(tile) else 0
				var far: float = them.at.distance_to(middle)
				if best.is_empty() or on_lane < best[0] or on_lane == best[0] and far < best[1] - 0.001:
					best = [on_lane, far, way]
			if not best.is_empty():
				break
		if best.is_empty():
			continue
		var way: Array = best[2]
		if not them.way.is_empty():
			var on: Variant = Plot.way(way[-1], {them.way[-1]: true}, blocked)
			if on == null:
				continue
			way.append_array(on)
		them.way = way
		them.erase("pinned")
		them.steps_aside = true


# The tiles this far round a tile, side by side in Plot.SIDES order.
static func _ring(here: Vector2i, far: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for side in Plot.SIDES:
		var along := Vector2i(side.y, side.x)
		for t in range(-far, far + 1):
			var tile := here + side * far + along * t
			if not tile in out:
				out.append(tile)
	return out


# The last point of the move a car's on at point i, or i if it isn't on one.
static func _end_of_move(vehicle: Dictionary, i: int) -> int:
	var moves: PackedInt32Array = vehicle.moves
	for p in range(0, moves.size(), 2):
		if moves[p] <= i and moves[p + 1] > i:
			return moves[p + 1]
	return i


# The shopper with this id, or {}, as shopper() has it, without going through them all each time.
func _shopper_of(id: int) -> Dictionary:
	if not is_same(_shoppers_seen, shoppers) or _shoppers_many != shoppers.size():
		_shopper_by_id = {}
		for one in shoppers:
			if not _shopper_by_id.has(one.id):
				_shopper_by_id[one.id] = one
		_shoppers_seen = shoppers
		_shoppers_many = shoppers.size()
	return _shopper_by_id.get(id, {})


func _by(id: int) -> Dictionary:
	if _by_id == null:
		var out := {}
		for one in vehicles:
			out[one.id] = one
		_by_id = out
	return _by_id.get(id, {})


# A car with a route counts the seconds it's been stuck: stopped for someone (creeping up to them too), or for a vehicle on
# the strip that isn't an ambulance, or in a real jam, where the cars it waits on come round to it. Never waiting for the
# road, nor in a space. Moving STUCK_RESET, unless it's creeping up to someone, or not stuck for CLEAR_FOR, it starts again.
# Stuck BACKSTOP, it pushes through.
func _count_stuck(vehicle: Dictionary, seconds: float) -> void:
	if vehicle.get("pushes", false):
		_push_on(vehicle, seconds)
		return
	var is_stuck := false
	match vehicle.get("stopped_for", ""):
		"person":
			is_stuck = vehicle.speed <= CREEP + 0.001
		"strip":
			is_stuck = vehicle.speed < 0.05 and _by(vehicle.get("blocked_by", 0)).get("kind", "") != "ambulance"
		"claim":
			is_stuck = vehicle.speed < 0.05 and _is_jammed(vehicle)
	var here := Vector2(vehicle.x, vehicle.y)
	if vehicle.has("stuck") and here.distance_to(vehicle.stuck_at) >= STUCK_RESET and not vehicle.get("creeps", false):
		_unstick(vehicle)
	if is_stuck:
		if not vehicle.has("stuck"):
			vehicle.merge({"stuck": 0.0, "stuck_at": here}, true)
		vehicle.stuck += seconds
		vehicle.stuck_off = 0.0
		if vehicle.stuck >= BACKSTOP:
			_push(vehicle)
	elif vehicle.has("stuck"):
		vehicle.stuck_off = vehicle.get("stuck_off", 0.0) + seconds
		if vehicle.stuck_off >= CLEAR_FOR:
			_unstick(vehicle)


static func _unstick(vehicle: Dictionary) -> void:
	for key in ["stuck", "stuck_at", "stuck_off"]:
		vehicle.erase(key)


# Whether following who it's waiting on, car to car, comes back round to it, each of them stopped for a tile: a real jam.
func _is_jammed(vehicle: Dictionary) -> bool:
	var seen := {}
	var one := vehicle
	while true:
		var by: int = one.get("blocked_by", 0)
		if by == vehicle.id:
			return true
		if by == 0 or seen.has(by):
			return false
		seen[by] = true
		one = _by(by)
		if one.is_empty() or one.get("stopped_for", "") != "claim" or one.speed >= 0.05:
			return false
	return false


# It drives through whatever it's stuck on: anyone in its way, the vehicle on the strip, or the cars in the jam, whose
# tiles it books too. Anyone waiting on it, and everyone in the jam, starts counting again, so only one of them pushes.
func _push(vehicle: Dictionary) -> void:
	pushed_through += 1
	var past := {}
	var by: int = vehicle.get("blocked_by", 0)
	var why: String = vehicle.get("stopped_for", "")
	match why:
		"strip":
			past[by] = true
		"claim":
			var one := vehicle
			while by != 0 and by != vehicle.id and not past.has(by):
				past[by] = true
				one = _by(by)
				by = one.get("blocked_by", 0)
	_unstick(vehicle)
	for key in ["tried", "blocked_at", "waits", "creeps", "clear"]:
		vehicle.erase(key)
	vehicle.merge({"pushes": true, "pushed": 0.0, "push_past": past, "push_for": why}, true)
	for other in vehicles:
		if other.get("blocked_by", 0) == vehicle.id or why == "claim" and past.has(other.id):
			_unstick(other)


# Pushing on until nothing it holds is held by anyone else and its body's clear, or, pushing past someone, until nobody's
# in its way. Once it's gone PUSHES_MOST, it stops as soon as its body's clear, and otherwise at the end of the move it's
# on.
func _push_on(vehicle: Dictionary, seconds: float) -> void:
	vehicle.pushed += vehicle.speed * seconds
	var is_in := is_in_car_park(vehicle)
	if vehicle.pushed < PUSHES_MOST:
		if _is_shared(vehicle, vehicle.held_from, vehicle.held_to):
			return
		if vehicle.get("push_for", "") == "person":
			if is_in and (_people_ahead(vehicle, vehicle.at + SEES_AHEAD)[0] >= 0 or _is_against_anyone(vehicle)):
				return
		elif is_in and not _is_body_clear(vehicle):
			return
	elif is_in and not _is_body_clear(vehicle):
		var along: PackedFloat32Array = vehicle.along
		# The end of the move it's on, or, between moves, the next point.
		if not vehicle.has("push_until"):
			var i := clampi(along.bsearch(vehicle.at, false) - 1, 0, along.size() - 1)
			vehicle.push_until = along[mini(maxi(_end_of_move(vehicle, i), i + 1), along.size() - 1)]
		if vehicle.at < vehicle.push_until:
			return
	_stop_pushing(vehicle)


# Whether any tile of points from to to of its route is held by another car too, or under a vehicle on the strip.
func _is_shared(vehicle: Dictionary, from: int, to: int) -> bool:
	if not vehicle.has("cells"):
		return false
	for i in range(from, to + 1):
		for tile: Vector2i in vehicle.cells[i]:
			if _claims.get(tile, {}).size() > 1 or _strip.has(tile):
				return true
	return false


# Whether anyone's within SIDE_ROOM of its body, all round, but its own driver.
func _is_against_anyone(vehicle: Dictionary) -> bool:
	var middle := Vector2(vehicle.x, vehicle.y)
	var body := Box.of(middle, Vector2(LENGTHS[vehicle.kind], HALF_WIDE * 2.0), vehicle.facing)
	var far := Vector2(LENGTHS[vehicle.kind] / 2.0, HALF_WIDE).length() + SIDE_ROOM
	var people := _people_by_square(Rect2(middle, Vector2.ZERO).grow(far))
	var lo := Vector2i(((middle - Vector2.ONE * far) / PEOPLE_SQUARES).floor())
	var hi := Vector2i(((middle + Vector2.ONE * far) / PEOPLE_SQUARES).floor())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var here: Variant = people.get(Vector2i(x, y))
			if here == null:
				continue
			for k in range(0, here.size(), 2):
				if not (here[k] is int and here[k] == vehicle.id) and body.far_from(here[k + 1]) < SIDE_ROOM:
					return true
	return false


# Nobody else holds the tiles under it, and nobody's inside it.
func _is_body_clear(vehicle: Dictionary) -> bool:
	var along: PackedFloat32Array = vehicle.along
	var from := clampi(along.bsearch(vehicle.at, false) - 1, 0, along.size() - 1)
	return not _is_shared(vehicle, from, from) and _people_ahead(vehicle, vehicle.at, 0.0)[0] < 0


static func _stop_pushing(vehicle: Dictionary) -> void:
	_unstick(vehicle)
	for key in ["pushes", "pushed", "push_until", "push_past", "push_for", "waits", "creeps", "clear"]:
		vehicle.erase(key)


# What someone who wants these came for: the storage nearest the sign that has the first of them, or else the sign.
func _target(wanted: Array, sign: float) -> Vector2:
	var state := _home().state
	var offer := Homestead.on_offer(state, carried_goods())
	for item in wanted:
		var out: Variant = null
		for id: int in offer.get(item, []):
			var at := Plot.middle_of(state.builds[id])
			if out == null or absf(at.x - sign) < absf((out as Vector2).x - sign):
				out = at
		if out != null:
			return out
	return Vector2(sign, 0.0)


# Where it could pull over near here, best first. Anywhere that someone's standing comes last, and they get nudged along.
# Given the columns kept clear, it's where it could have stopped with only those.
func spots_for(vehicle: Dictionary, by: float, kept_clear: Variant = null) -> Array:
	var out := []
	var last := []
	var clear: Dictionary = Parking.kept_clear(_home().state) if kept_clear == null else kept_clear
	var leavers := _too_near_to_stop_for(vehicle)
	for aside in SPOTS:
		var spot := clampf(by + aside, 4.0, Plot.SIZE.x - 4.0)
		# Nobody stops over a bay, even one that isn't theirs, across a path to the road, or where it's marked No parking. An
		# emergency stops anywhere.
		if vehicle.kind != "ambulance" and (Parking.is_over_a_bay(_home().state, spot, vehicle.kind) or Parking.covers(clear, spot, vehicle.kind)):
			continue
		if not (spot in out or spot in last) and vehicle.x - spot > maxf(12.0, ROLLS_ON[vehicle.kind] + TURNS_IN[vehicle.kind]) and vehicles.all(func(other): return _leaves_room(other, vehicle, spot)) and not _goes_over(vehicle, spot, false, leavers):
			(last if _has_someone_in_it(vehicle.kind, spot) else out).append(spot)
	return out + last


# Whether a vehicle is heading for this bay, parked in it, or pulling out of it. A car in a car park has its space's id as
# its bay, which is never a bay's.
func is_parked_in(bay: int) -> bool:
	return vehicles.any(func(one: Dictionary) -> bool: return one.get("bay", 0) == bay)


# Anywhere that it would nudge them from, which reaches a little onto the grass.
func _has_someone_in_it(kind: String, spot: float) -> bool:
	var half: float = LENGTHS[kind] / 2.0 + ROOM_TO_STAND
	return _home().spots_here().any(func(at): return at.y < Plot.LAYBY + HALF_WIDE + ROOM_TO_STAND + ONTO_THE_GRASS and at.x > spot - half and at.x < spot + half + ROLLS_ON[kind])


# in_bay is whether this one would be going into a bay there. Whoever's already parked is in one if they have a bay.
static func _leaves_room(other: Dictionary, vehicle: Dictionary, spot: float, in_bay := false) -> bool:
	# On the road, or in a car park, so not on the strip.
	if not is_on_strip(other):
		return true
	var between: float = absf(other.spot - spot) - (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0
	var other_in_bay: bool = other.get("bay", 0) != 0
	# Traffic goes towards 0 on this side. Whoever's further back has to get out round the one in front.
	var needs: float = STRAIGHT_OUT + (turns_out(vehicle.kind, in_bay) if spot > other.spot else turns_out(other.kind, other_in_bay)) * CLEAR_AFTER
	if spot < other.spot:
		# And I have to get in past them.
		needs = maxf(needs, rolls_on(vehicle.kind, in_bay) + turns_in(vehicle.kind, in_bay) * CLEAR_AFTER)
	# A hair under, so two bays end to end aren't lost to rounding.
	return between >= needs - 0.001


# Whichever of these counters has the fewest waiting, or 0 for none of them.
func _shortest(ids: Array) -> int:
	var best := 0
	for id: int in ids:
		if best == 0 or _in_queue(id).size() < _in_queue(best).size():
			best = id
	return best


# Whether there'd be somewhere to pull over for these goods or dishes if this were one of that kind. The hungry park by the counter they'd pick.
func has_room_for(vehicle: Dictionary, kind: String, items: Array) -> bool:
	var sign: Variant = _sign_ahead(vehicle, false)
	if sign == null:
		return false
	var as_one := vehicle.merged({"kind": kind}, true)
	if vehicle.get("hungry", []).is_empty():
		return not places_for(as_one, _target(items, sign), sign).is_empty()
	var counters := _open_counters()
	var ids := counters.keys().filter(func(id): return items.any(func(dish): return dish in counters[id]))
	ids.sort()
	if vehicle.has("for_sign"):
		var has_it := ids.filter(func(id): return vehicle.for_sign in counters[id] and can_feed(id, vehicle.for_sign))
		if not has_it.is_empty():
			ids = has_it
	var best := _shortest(ids)
	if best == 0 or _in_queue(best).size() >= Dishes.QUEUE:
		return false
	var near := Plot.middle_of(_home().state.builds[best])
	return not places_for(as_one, near, near.x).is_empty()


# The middle of the nearest finished sign that's ahead and close enough to read, or any finished sign at all, or null.
func _sign_ahead(vehicle: Dictionary, is_read := true) -> Variant:
	var out: Variant = null
	for build in _home().state.builds.values():
		if build.what == "sign" and build.left <= 0:
			var at := Plot.middle(Plot.area(build)).x
			if vehicle.x > at and (not is_read or _can_decide(vehicle, at)) and (out == null or at > out):
				out = at
	return out


# Whether the road sign's up and finished. Without it nobody stops for a feed or a rest.
func _has_sign() -> bool:
	return _home().state.builds.values().any(func(build): return build.what == "sign" and build.left <= 0)


func _send_in(vehicle: Dictionary) -> void:
	if vehicle.has("staff"):
		_home().staff.arrived(vehicle)
		return
	_home().today.stopped += 1
	# Big rigs, for the deeds.
	if vehicle.kind == "semi":
		_home().today.trucks = _home().today.get("trucks", 0) + 1
	var shopper := {
		"id": vehicle.id, "at": _door_of(vehicle), "facing": PI / 2.0, "way": [], "doing": "in", "item": "", "many": vehicle.many,
		"from": 0, "wait": 0.6, "carries": "", "rests": vehicle.get("is_resting", false), "seat": {}, "sat": 0.0, "rung": vehicle.get("rung", false),
		"speed": Moving.speed_of(vehicle.id, Known.kind_of(_home().state, vehicle.id, vehicle.kind)) if lively else WALK,
	}
	# After a long drive, a stretch before anything else.
	if lively and Moving.stretches(vehicle.id, Known.kind_of(_home().state, vehicle.id, vehicle.kind)):
		shopper.wait += Moving.STRETCH_SECONDS
	# Someone we rang who came only to sit stays in the car if there's no seat they can get to now.
	if shopper.rung and vehicle.wants.is_empty() and not vehicle.has("applying") and not _find_seat(shopper):
		_home().today.stopped -= 1
		_leave(vehicle)
		_drove_by(vehicle)
		return
	if vehicle.has("for_sign"):
		shopper.for_sign = vehicle.for_sign
	if vehicle.has("lunch"):
		shopper.lunch = true
	if vehicle.has("nadine"):
		shopper.nadine = true
	shoppers.append(shopper)
	if vehicle.has("applying"):
		if vehicle.has("farmer"):
			shopper.farmer = true
		if vehicle.has("passerby"):
			shopper.passerby = vehicle.passerby
		_to_apply(shopper, vehicle.applying)
	elif vehicle.has("hungry_for"):
		_join_queue(shopper, vehicle)
	elif shopper.rung and vehicle.wants.is_empty():
		pass
	elif shopper.rests:
		if not _think_about_grilling(shopper) and not _find_seat(shopper):
			_head_back(shopper)
	else:
		_find_goods(shopper, vehicle.wants)
	# Once is enough, so they don't stop again further along.
	vehicle.wants = []


# What an honesty box payer puts in, of the full price, for a roll from 0 to 1.
static func box_share(roll: float) -> float:
	return 1.0 if roll < BOX_FULL else 0.5 if roll < BOX_HALF else 0.0


# Goods picked up that nobody's paid for yet, as {zone: {item: many}}, leaving out shopper except. They count as gone, so
# the last stack isn't sold twice.
func carried_goods(except := -1) -> Dictionary:
	var out := {}
	for one in shoppers:
		if one.get("unpaid", false) and one.id != except:
			var zone: Dictionary = out.get_or_add(one.zone, {})
			zone[one.item] = zone.get(one.item, 0) + one.many
	return out


# Off to the nearest storage with something they want that they can walk to. Someone who came for what's on the sign, and finds
# it gone already, looks for nothing else. If we closed while they parked, they go as anyone does: the sign's not to blame.
# in_zone keeps them to that zone's storage.
func _find_goods(shopper: Dictionary, wants: Array, in_zone := 0) -> void:
	var state := _home().state
	var offer := Homestead.on_offer(state, carried_goods(shopper.id))
	var came_for: String = shopper.get("for_sign", "")
	if came_for != "" and not offer.has(came_for) and not state.is_closed:
		_let_down(shopper, came_for)
		return
	if in_zone != 0:
		for item in offer:
			offer[item] = offer[item].filter(func(id): return Zones.zone_of(state, id) == in_zone)
	var blocked := _home().in_the_way()
	for item in wants:
		for id in offer.get(item, []):
			var way: Variant = Plot.way(Vector2i(shopper.at.floor()), Plot.beside(state.builds[id], blocked), blocked)
			if way != null:
				var others := wants.filter(func(want): return want != item)
				shopper.merge({"way": way, "item": item, "from": id, "zone": Zones.zone_of(state, id), "others": others}, true)
				if item == came_for and Pastries.is_a_bake(item) and not shopper.has("lunch"):
					var drawn: int = Promotion.PASTRIES_FOR_SIGN[_luck.randi() % Promotion.PASTRIES_FOR_SIGN.size()]
					shopper.many = Promotion.pastries_for_sign(drawn, _home().more_hands())
				return
	if wants.any(func(item): return not offer.get(item, []).is_empty()):
		_home().today.no_way += 1
		_home().change({"do": "no_way", "at": shopper.at})
	shopper.doing = "back"


func _shop(shopper: Dictionary, seconds: float) -> void:
	_check_seat(shopper)
	_check_grill(shopper)
	_check_box(shopper)
	if shopper.doing == "sitting":
		shopper.sat += seconds
	# Waiting for food, patience runs down every second, walking too.
	if shopper.has("awaits"):
		shopper.patience -= seconds
		if shopper.patience <= 0.0:
			_give_up(shopper, _home().voices.one_of(CustomerLines.GIVES_UP, _home().voices.facts_of(shopper)))
			return
	# Stepping out of a car's way, they go now, whatever they're waiting for.
	var is_stepping_aside: bool = shopper.has("steps_aside") and not shopper.way.is_empty()
	if not is_stepping_aside:
		shopper.erase("steps_aside")
	if shopper.wait > 0.0:
		shopper.wait -= seconds
		if not is_stepping_aside:
			return
	if not shopper.way.is_empty():
		_walk(shopper, seconds)
		return
	match shopper.doing:
		"in":
			shopper.doing = "shopping"
			shopper.wait = SHOP_SECONDS
			var builds: Dictionary = _home().state.builds
			if builds.has(shopper.from):
				shopper.facing = (Plot.middle(Plot.area(builds[shopper.from])) - shopper.at).angle()
		"shopping":
			_pick_up(shopper)
		"to_box":
			shopper.doing = "at_box"
			shopper.wait = SHOP_SECONDS
			shopper.facing = (Plot.middle_of(_home().state.builds[shopper.till]) - shopper.at).angle()
		"at_box":
			_pay_at_box(shopper)
		"to_seat":
			_sit_down(shopper)
		"to_grill":
			_step_up_to_grill(shopper, seconds)
		"grilling":
			_done_grilling(shopper)
		"to_grill_wait":
			shopper.doing = "grill_wait"
		"grill_wait":
			_wait_for_grill(shopper, seconds)
		"to_apply":
			shopper.doing = "applying"
			shopper.wait = Staff.WAITS
			if shopper.has("nadine"):
				shopper.stood = true
				shopper.wait = _home().nadine.stands()
				shopper.facing = PI / 2.0
				# She's been fed, so she isn't in the way of anyone else who's hungry.
				for field in ["hungry_for", "lunch"]:
					_car_of(shopper).erase(field)
				return
			if _home().state.builds.has(shopper.sign):
				shopper.facing = (Plot.middle_of(_home().state.builds[shopper.sign]) - shopper.at).angle()
			if shopper.get("farmer", false):
				shopper.wait = Farmer.WAITS
				_home().farmer.waiting(shopper)
			elif shopper.has("passerby"):
				shopper.wait = Passerby.WAITS
				_home().passerby.waiting(shopper)
			else:
				_home().staff.waiting(shopper, shopper.sign)
		"applying":
			_head_back(shopper)
		"to_wait":
			shopper.doing = "awaiting"
			shopper.facing = (shopper.get("faces", shopper.at) - shopper.at).angle()
		"to_eat":
			shopper.doing = "eating"
			shopper.wait = _luck.randf_range(Dishes.EATS_FOR.x, Dishes.EATS_FOR.y)
		"eating":
			shopper.carries = ""
			_head_back(shopper)
		"sitting":
			# Waiting for food, they sit until it comes or they give up.
			if not shopper.has("awaits"):
				_get_up(shopper)
		"back":
			shopper.doing = "gone"
			_home().comers.left(shopper, _car_of(shopper).get("kind", "car"))
			if not shopper.has("nadine"):
				_home().scrapping.leave(shopper.id, _car_of(shopper).get("kind", "car"))
			# Once is enough, so they don't pull in again further along.
			_leave(_car_of(shopper))


# At the shelf: they pick up what the zone can spare, leaving what others are carrying to pay for. Nothing leaves the
# shelf until they pay, at a till.
func _pick_up(shopper: Dictionary) -> void:
	var state := _home().state
	var item: String = shopper.item
	var many := 0
	if state.builds.has(shopper.from) and Zones.sells(state, Zones.zone_of(state, shopper.from), item):
		# However many of them there are, one thunder egg's enough.
		var wants: int = 1 if not ThunderEggs.about(item).is_empty() else maxi(shopper.many / Things.ITEMS[item].get("bulk", 1), 1)
		many = mini(wants, Homestead.can_spare(state, item, shopper.from, carried_goods(shopper.id)))
	if many <= 0:
		_none_left(shopper)
		return
	shopper.many = many
	shopper.zone = Zones.zone_of(state, shopper.from)
	_route_to_pay(shopper)


# Off to pay, carrying a look-alike: at the till till_for picks, or, with none, "Busy, eh".
func _route_to_pay(shopper: Dictionary) -> void:
	var state := _home().state
	var till := till_for(shopper.zone, shopper.item, shopper.at)
	if till == 0:
		_queue_full(shopper)
		return
	shopper.merge({"carries": shopper.item, "unpaid": true}, true)
	if not Tills.is_box(state.builds[till]):
		_queue_at(shopper, till)
		return
	if _send_to_box(shopper):
		return
	# A box they can't get to: a counter or bell with room in its line, anyway, or else they put it back.
	var counter := _nearest_with_room(shopper.zone, shopper.item, shopper.at)
	if counter != 0:
		_queue_at(shopper, counter)
		return
	_home().today.no_way += 1
	_home().change({"do": "no_way", "at": shopper.at})
	_head_back(shopper)


# Where a goods buyer pays: a counter or bell someone could serve at, with room in its line, nearest first; else an
# honesty box, nearest first; else any counter or bell with room. 0 for none. Equal distances go to the lower id.
func till_for(zone: int, item: String, from: Vector2) -> int:
	var state := _home().state
	var counters := []
	var boxes := []
	for id in Tills.in_zone(state, zone):
		if not item in Tills.sells(state, id) or not Tills.is_open(state, id):
			continue
		(boxes if Tills.is_box(state.builds[id]) else counters).append(id)
	var by_near := func(ids: Array) -> Array:
		ids.sort_custom(func(a, b):
			var near := Plot.middle_of(state.builds[a]).distance_to(from)
			var far := Plot.middle_of(state.builds[b]).distance_to(from)
			return near < far if near != far else a < b)
		return ids
	var has_room := func(id): return _in_queue(id).size() < Dishes.QUEUE
	for id in by_near.call(counters.filter(func(id): return could_serve(id) and has_room.call(id))):
		return id
	for id in by_near.call(boxes):
		return id
	for id in by_near.call(counters.filter(has_room)):
		return id
	return 0


# The nearest open counter or bell in the zone that sells this, with room in its line (the lower id on a tie), or 0.
func _nearest_with_room(zone: int, item: String, from: Vector2) -> int:
	var state := _home().state
	var best := 0
	var least := INF
	for id in Tills.in_zone(state, zone):
		if Tills.is_box(state.builds[id]) or not Tills.is_open(state, id) or not item in Tills.sells(state, id) or _in_queue(id).size() >= Dishes.QUEUE:
			continue
		var far := Plot.middle_of(state.builds[id]).distance_to(from)
		if far < least or far == least and id < best:
			best = id
			least = far
	return best


# Whether a driver could pay for this in the zone: an honesty box there sells it, or an open counter or bell does with
# room in its line.
func has_till_for(zone: int, item: String) -> bool:
	var state := _home().state
	for id in Tills.in_zone(state, zone):
		if Tills.is_open(state, id) and item in Tills.sells(state, id) and (Tills.is_box(state.builds[id]) or _in_queue(id).size() < Dishes.QUEUE):
			return true
	return false


# Whether someone could come and serve at this counter or bell now: one of us, awake, up and about, within SERVES_WITHIN of
# its middle, or else staff who could (Staff.could_serve).
func could_serve(till: int) -> bool:
	var home := _home()
	var state := home.state
	if not state.builds.has(till):
		return false
	var middle := Plot.middle_of(state.builds[till])
	for name in state.people:
		var person: Dictionary = state.people[name]
		if person.get("here", false) and not person.get("asleep", false) and not Rescue.is_out(person) and home.has_spot(name) \
				and home.spot_of(name).distance_to(middle) <= SERVES_WITHIN:
			return true
	return home.staff.could_serve(till)


static func adds_one(roll: float) -> bool:
	return roll < ANYTHING_ELSE


# What a goods buyer in a line pays for at the counter, as {item: many}: what they picked up, and, one time in four
# ("Anything else?"), one of the first of their other wants the counter sells and the zone can spare. Rolled once, and kept.
func basket_for(id: int) -> Dictionary:
	var one := shopper(id)
	if one.get("item", "") == "" or not one.has("counter"):
		return {}
	var out := {one.item: one.many}
	# Lunch is one thing.
	if one.has("lunch"):
		return out
	if not one.has("adds"):
		one.adds = adds_one(else_roll if else_roll >= 0.0 else _luck.randf())
	if not one.adds:
		return out
	var state := _home().state
	var sold := Tills.sells(state, one.counter)
	var gone: Dictionary = carried_goods(id).get(one.zone, {})
	for other in one.get("others", []):
		if other != one.item and other in sold and Things.IS_GOOD.has(other) \
				and Tills.stock_in(state, one.zone, other) - state.keeps.get(other, 0) - gone.get(other, 0) > 0:
			out[other] = 1
			break
	return out


# Every line too long: they put it back, say so, and go. Counted with the cars that found no room.
func _queue_full(shopper: Dictionary) -> void:
	shopper.put_off = true
	_home().voices.say(shopper.id, _home().voices.one_of(CustomerLines.QUEUE_FULL))
	_home().today.no_space += 1
	_head_back(shopper)


# A goods buyer who reached a line that's full by now: somewhere else to pay, once, and then "Busy, eh".
func _full_on_reaching(shopper: Dictionary) -> void:
	shopper.erase("counter")
	if shopper.get("rerouted", false):
		_queue_full(shopper)
		return
	shopper.rerouted = true
	_route_to_pay(shopper)


# The counter had none left to hand over: they put the look-alike down and go, not giving up.
func sold_out(id: int) -> void:
	var one := shopper(id)
	if one.is_empty():
		return
	one.erase("counter")
	one.unpaid = false
	_put_down(one)
	_none_left(one)


# Off to the nearest honesty box in their zone that sells what they hold and that they can walk to, out of any line.
# Whether there was one.
func _send_to_box(shopper: Dictionary) -> bool:
	var state := _home().state
	var boxes: Array = Tills.in_zone(state, shopper.zone).filter(func(id):
		return Tills.is_box(state.builds[id]) and Tills.is_open(state, id) and shopper.item in Tills.sells(state, id))
	var at: Vector2 = shopper.at
	boxes.sort_custom(func(a, b):
		var near_a := Plot.middle_of(state.builds[a]).distance_to(at)
		var near_b := Plot.middle_of(state.builds[b]).distance_to(at)
		return near_a < near_b if near_a != near_b else a < b)
	var blocked := _home().in_the_way()
	for id in boxes:
		var way: Variant = Plot.way(Vector2i(at.floor()), Trips.beside(state.builds[id], blocked), blocked)
		if way != null:
			for field in ["counter", "reached", "ticketed"]:
				shopper.erase(field)
			shopper.merge({"way": way, "till": id, "doing": "to_box", "carries": shopper.item, "unpaid": true}, true)
			return true
	return false


# Once a second: goods buyers in a line at a counter or bell nobody could serve walk to a box in the zone that sells what
# they hold, if there is one, the one at the front with the counter's ticket too: they put it down first, since nobody is
# serving it. A diner with a meal ticket keeps their place.
func _to_boxes_when_nobody_could_serve() -> void:
	var state := _home().state
	var nobody := {}
	for one in shoppers:
		if not one.doing in ["to_queue", "queued"] or one.get("item", "") == "":
			continue
		var till: int = one.counter
		if not nobody.has(till):
			nobody[till] = state.builds.has(till) and not could_serve(till)
		if nobody[till]:
			var ticket: Variant = state.builds[till].get("ticket")
			var holds_it: bool = ticket != null and ticket.id == one.id
			if _send_to_box(one) and holds_it:
				_home().set_build(till, {"ticket": null, "served_by": ""})


# The cash goes in (or some of it, or none), the goods leave the shelf, and maybe a note. If a friend took the last
# while they walked over, they're out.
func _pay_at_box(shopper: Dictionary) -> void:
	var roll := box_roll if box_roll >= 0.0 else _luck.randf()
	var got := _home().box_sale(shopper.item, shopper.many, shopper.till, box_share(roll), has_bought(shopper.id), shopper.id)
	shopper.unpaid = false
	if got == 0:
		_put_down(shopper)
		_none_left(shopper)
		return
	_paid(shopper)
	_say_thanks(shopper)
	var notes: Array = _home().state.builds[shopper.till].get("notes", []).duplicate()
	if _luck.randf() < NOTE_CHANCE and notes.size() < 5:
		notes.append(_home().voices.one_of(CustomerLines.BOX_NOTES_SHORT if box_share(roll) < 1.0 else CustomerLines.BOX_NOTES))
		_home().set_build(shopper.till, {"notes": notes})
	_sit_or_go(shopper)


# Some sit a while after buying; the rest head back.
func _sit_or_go(shopper: Dictionary) -> void:
	if shopper.rests or shopper.has("nadine") or (not shopper.get("rung", false) and _luck.randf() >= SITS_AFTER) or not _find_seat(shopper):
		_head_back(shopper)


# The box they're paying at was taken down, or is something else now: they put the goods back and go, not giving up.
func _check_box(shopper: Dictionary) -> void:
	if not shopper.doing in ["to_box", "at_box"]:
		return
	var build: Dictionary = _home().state.builds.get(shopper.till, {})
	if build.is_empty() or not Tills.is_box(build) or build.left > 0:
		shopper.wait = 0.0
		_head_back(shopper)


# Someone who's sitting, or on the way to a seat, whose seat has gone or been taken by one of us.
func _check_seat(shopper: Dictionary) -> void:
	if not shopper.doing in ["to_seat", "sitting"]:
		return
	var seat: Dictionary = shopper.seat
	var state := _home().state
	var is_gone: bool = not state.builds.has(seat.id) or state.builds[seat.id].get("is_private", false)
	var is_ours: bool = state.people.values().any(func(person): return person.get("seat", {}).get("id", 0) == seat.id and person.seat.place == seat.place)
	if not is_gone and not is_ours:
		return
	var was_sitting: bool = shopper.doing == "sitting"
	_chat_gone(shopper)
	shopper.seat = {}
	shopper.doing = "up"
	if was_sitting:
		shopper.at = seat.front
		_seats_changed()
	if was_sitting and not shopper.get("eats", false) and not shopper.has("awaits"):
		_head_back(shopper)
	else:
		_seat_again(shopper)


# Somewhere else to sit. Anyone eating has their food by the car if there's nowhere, and anyone waiting for food waits
# somewhere else.
func _seat_again(shopper: Dictionary) -> void:
	if shopper.has("awaits"):
		_wait_again(shopper)
	elif shopper.get("eats", false):
		if not _find_any_seat(shopper):
			_eat_by_car(shopper)
	elif not _find_seat(shopper):
		_head_back(shopper)


# What the next one along is.
func _passing_kind() -> String:
	var state := _home().state
	var mix: Dictionary = IN_SEASON.get(Seasons.of(int(state.day)), {}) if int(state.day) >= Seasons.began(state) else {}
	if mix.is_empty():
		return KINDS[_luck.randi() % KINDS.size()]
	var roll := _luck.randi() % 28
	for kind: String in mix:
		roll -= mix[kind]
		if roll < 0:
			return kind
	return KINDS[0]


func _rest_chance(hour: float) -> float:
	if hour >= LATE.x or hour < LATE.y:
		return RESTS.late
	return RESTS.busy if hour >= BUSY.x and hour < BUSY.y else RESTS.day


# Whether to pull in for a rest. Only with room left for a semi, and not too many at once.
func _think_about_resting(vehicle: Dictionary) -> void:
	var sign: Variant = _sign_ahead(vehicle)
	if sign == null:
		return
	vehicle.rests = false
	if not _home().state.get("rest_open", false):
		return
	var hour: float = _home().state.hour
	var most: int = RESTING.busy if hour >= BUSY.x and hour < BUSY.y else RESTING.other
	if vehicles.filter(func(one): return one.get("is_resting", false) and (one.doing != DRIVING or one.has("lot"))).size() >= most:
		return
	var seats := _free_good_seats()
	# The good seat nearest the sign is what they'll head for.
	seats.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.at.x - sign) < absf(b.at.x - sign))
	var places := places_for(vehicle, Vector2(sign, 0.0) if seats.is_empty() else seats[0].at, sign)
	if places.is_empty():
		return
	# Only with room left for someone else by the road, where a semi could stop. A car space left over is no room for one.
	var by_road := places.filter(func(place: Dictionary) -> bool: return not place.has("space")).size()
	if by_road - (0 if places[0].has("space") else 1) < 1:
		return
	_pull_in(vehicle, places[0], {"is_resting": true})


# Every seat place that's someone's, ours or a visitor's: {[id, place]: true}.
func _taken_seats() -> Dictionary:
	var out := {}
	for person in _home().state.people.values():
		var seat: Dictionary = person.get("seat", {})
		if not seat.is_empty():
			out[[seat.id, seat.place]] = true
	for one in shoppers:
		if not one.get("seat", {}).is_empty():
			out[[one.seat.id, one.seat.place]] = true
	return out


func _free_good_seats() -> Array:
	var state := _home().state
	var taken := _taken_seats()
	return Rest.seats(state).filter(func(seat): return not taken.has([seat.id, seat.place]) and Rest.score(state, seat.at, state.hour) >= Rest.GOOD)


# Whoever rang them hears they came by and couldn't stop. Once. why is "park" when there was nowhere to park, and otherwise
# there was nowhere to sit and nothing they wanted.
func _drove_by(vehicle: Dictionary, why := "") -> void:
	if vehicle.get("told", false):
		return
	vehicle.told = true
	if vehicle.get("by", "") != "":
		var news := {"do": "drove_by", "by": vehicle.by, "id": vehicle.id}
		if why != "":
			news.why = why
		_home().change(news)


# Whether someone we rang may sit down. They leave the last good seat for a traveller, who might stay for a chat. One of us
# sitting doesn't count, so they'll still sit by whoever rang them.
func _rung_may_sit() -> bool:
	var free := _free_good_seats().size()
	var ours: int = _home().state.people.values().filter(func(person): return person.get("seat", {}).get("id", 0) != 0).size()
	return free > 0 and free + ours >= 2


# Off to the best free seat at a good spot that they can walk to. Whether there was one.
func _find_seat(shopper: Dictionary) -> bool:
	var state := _home().state
	var blocked := _home().in_the_way()
	if shopper.get("rung", false) and not _rung_may_sit():
		return false
	var seats := _free_good_seats().filter(func(seat): return seat.at.distance_to(shopper.at) <= WALKS_TO_SIT)
	var scores := {}
	for seat in seats:
		scores[seat] = Rest.score(state, seat.at, state.hour)
	seats.sort_custom(func(a, b): return scores[a] > scores[b])
	for seat in seats:
		var front := Vector2i(seat.front.floor())
		var way: Variant = Plot.way(Vector2i(shopper.at.floor()), {front: true}, blocked)
		if way != null:
			shopper.merge({"way": way, "seat": seat, "doing": "to_seat"}, true)
			return true
	return false


# What they came in.
func car_kind(shopper: Dictionary) -> String:
	return _car_of(shopper).get("kind", "car")


# What kind of person a shopper is: who they were when we met them, or else from what they came in.
func kind_of(shopper: Dictionary) -> String:
	return Known.kind_of(_home().state, shopper.id, _car_of(shopper).get("kind", "car"))


# Rest visitors sit about as long as their kind does. Anyone eating takes as long as eating takes, whoever they are.
func _sit_down(shopper: Dictionary) -> void:
	var eats: bool = shopper.get("eats", false)
	var sits_for := Dishes.EATS_FOR if eats else SITS_FOR
	# Waiting for food, they sit until it comes.
	var wait := 0.0 if shopper.has("awaits") else _luck.randf_range(sits_for.x, sits_for.y)
	if not eats and lively and not shopper.has("awaits"):
		wait *= Kinds.ALL.get(kind_of(shopper), Kinds.ALL[Kinds.ANYONE]).sits
	shopper.merge({"doing": "sitting", "at": shopper.seat.at, "facing": shopper.seat.facing, "wait": wait, "sat": 0.0}, true)
	_home().today.sat = _home().today.get("sat", 0) + 1
	shopper.story = _luck.randf() < RestTalk.STORY_CHANCE
	_seats_changed()


# Time to go: maybe a word about the place and a few coins in the box, then maybe a look at what's for sale.
func _get_up(shopper: Dictionary) -> void:
	var seat: Dictionary = shopper.seat
	var state := _home().state
	shopper.seat = {}
	shopper.doing = "up"
	_chat_gone(shopper)
	# They've eaten it.
	var has_eaten: bool = shopper.get("eats", false)
	if has_eaten:
		shopper.carries = ""
	shopper.at = seat.front
	_seats_changed()
	# She's got enough to say already.
	if shopper.has("nadine"):
		_head_back(shopper)
		return
	var is_good := Rest.score(state, seat.at, state.hour) >= Rest.GOOD
	# Whoever's named in what they say, for if they're away.
	var named := []
	var builder := "" if TownStock.is_town_build(state.builds.get(seat.get("id", 0), {}).get("what", "")) else Homestead.by_of(state, seat.get("id", 0))
	var built_by := Whose.now(state, Whose.id_of(state, builder))
	var known := FamiliarFaces.knows(FamiliarFaces.of(state, shopper.id), built_by)
	var is_theirs: bool = known.built > 0 and known.n + 1 >= FamiliarFaces.NAMES_AT
	if built_by != "" and not Whose.is_staff(built_by):
		shopper.sat_by = built_by
	var turn := func(by: String) -> bool:
		if shopper.get("thanked", false) or not _home().thanks.builder_turn(by, is_theirs and by == builder):
			return false
		shopper.thanked = true
		named.append(by)
		return true
	# Whoever's eaten at a seat one of us built may thank them for it, before anything else there is to say. So may anyone who keeps
	# coming back to that friend's seats.
	var words := Rest.seat_remark(state, seat.get("id", 0), turn, _home().thanks.pick, Whose.LINES.my_seat if is_theirs else []) if has_eaten or is_theirs else ""
	var sat_on := Homestead.by_of(state, seat.get("id", 0)) if words != "" else ""
	if _luck.randf() < SPEAKS:
		if words == "":
			words = Rest.remark(state, seat.at, state.hour, _luck, turn, _home().voices.one_of, _home().voices.how_busy() + (["eating"] if has_eaten else []))
		# A good spot's remark is praise, if it's about the spot.
		if is_good and words != "" and not Rest.is_small_talk(words):
			# Whoever built the seat, if that's who they thanked.
			var by := sat_on
			if by == "":
				var best := Rest.praised(state, Rest.around(state, seat.at, state.hour))
				by = Homestead.by_of(state, best.id) if not best.is_empty() else ""
			if by != "":
				_home().today.get_or_add("praised", {})[by] = _home().today.get_or_add("praised", {}).get(by, 0) + 1
	for by: String in named:
		_home().comers.note_missed(Whose.now(state, Whose.id_of(state, by)), 0, shopper.id, words)
	# A word about a find nearby, after whatever else they say, in the same bubble. It praises nobody.
	var find := Rest.nearest_find(state, seat.at)
	var noticed: Array = _home().today.get_or_add("finds_noticed", [])
	if find != "" and not find in noticed and _luck.randf() < NOTICES_FIND:
		noticed.append(find)
		words = (words + " " + Rest.about_find(state, find, _home().voices.one_of)).strip_edges()
	if words != "":
		_home().voices.say(shopper.id, words)
	if is_good:
		_donate(shopper, seat.at)
	# Someone a menu board stopped has had what they stayed for.
	if shopper.rests and not shopper.get("tempted", false) and _luck.randf() < SHOPS_AFTER:
		var wanted := [Things.GATHERED.pick_random()] + _crop_wants(1)
		var pantry := _pantry_want()
		if pantry != "":
			wanted.append(pantry)
		var egg := _egg_want()
		if egg != "":
			wanted.append(egg)
		shopper.doing = "in"
		_find_goods(shopper, wanted)
		if shopper.doing == "in":
			return
	_head_back(shopper)


func _donate(shopper: Dictionary, at: Vector2) -> void:
	var state := _home().state
	var nearest := DONATES_WITHIN
	var box := -1
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "donation_box" and build.left <= 0 and Plot.far_from(at, Plot.area(build)) <= nearest:
			nearest = Plot.far_from(at, Plot.area(build))
			box = id
	if box < 0:
		return
	var notes: Array = state.builds[box].get("notes", []).duplicate()
	if _luck.randf() < NOTE_CHANCE and notes.size() < 5:
		notes.append(_home().voices.one_of(CustomerLines.NOTES, _home().voices.facts_of(shopper)))
	var coins := _luck.randi_range(DONATES.x, DONATES.y)
	_home().today.tips = _home().today.get("tips", 0) + coins
	_home().today.donated = _home().today.get("donated", 0) + coins
	_home().set_build(box, {"coins": state.builds[box].get("coins", 0) + coins, "notes": notes})
	_home().change({"do": "donated", "many": coins})


# Someone's about to drive on for want of parking, so whoever's been resting longest gets up. Not someone who's having a meal, or
# waiting for one, after a menu board stopped them.
func _make_room() -> void:
	var longest: Dictionary = {}
	for one in shoppers:
		if one.rests and one.doing == "sitting" and one.get("chatting", "") == "" and not one.get("eats", false) and not one.has("awaits") and (longest.is_empty() or one.sat > longest.sat):
			longest = one
	if not longest.is_empty():
		longest.wait = 0.0
	_home().nadine.make_room()


# Whether a visitor's sitting on it.
func is_sat_on(id: int) -> bool:
	return shoppers.any(func(one): return one.doing == "sitting" and one.seat.id == id)


# Everyone knows where visitors are sitting, so nobody takes their seat or moves it from under them.
func _seats_changed() -> void:
	var on := {}
	for one in shoppers:
		if one.doing == "sitting":
			on.get_or_add(one.seat.id, []).append(one.seat.place)
	if _home().state.get("visitors_on", {}) != on:
		_home().change({"do": "visitors_on", "on": on})


func _car_of(shopper: Dictionary) -> Dictionary:
	return vehicles.filter(func(one): return one.id == shopper.id)[0]


# Whatever's been built in the way since, they get back to their car.
func _head_back(shopper: Dictionary) -> void:
	_chat_gone(shopper)
	# Waiting for food no longer, and their order goes with them. A seat they were waiting at is free again.
	if shopper.has("awaits"):
		_leave_seat(shopper)
	for field in ["awaits", "stand", "faces"]:
		shopper.erase(field)
	_home().service.drop(shopper.id)
	# Goods not paid for go back on the shelf: it's only a look-alike they put down.
	if shopper.get("unpaid", false):
		shopper.unpaid = false
		_put_down(shopper)
	shopper.doing = "back"
	shopper.is_stuck = _way_to_door(shopper) == null
	# Nadine stands by her truck a while first, for whoever wants a word (NadineVisits).
	if shopper.has("nadine") and shopper.get("bought", false) and not shopper.has("stood"):
		shopper.doing = "to_apply"
		return
	# Some stop for a look about first, if nobody's about to want the space.
	if lively and has_room_to_spare():
		shopper.wait = maxf(shopper.wait, Moving.pause_of(shopper.id, kind_of(shopper)))


# The look-alike of goods they haven't paid for, put down: they've still got whatever they'd paid for before it.
func _put_down(shopper: Dictionary) -> void:
	shopper.carries = shopper.get("paid_for", "")


# The way to their car's door: to its tile, and then from the middle of it to the door itself (ends_at), so someone by
# their car in a car park stands out of the way of cars passing in the lane. The way to the tile, or null if there's none.
func _way_to_door(shopper: Dictionary) -> Variant:
	var door := _door_of(_car_of(shopper))
	var cell := Vector2i(door.floor())
	var way: Variant = Plot.way(Vector2i(shopper.at.floor()), {cell: true}, _home().in_the_way())
	shopper.way = ([cell] if way == null else way) + [cell]
	shopper.ends_at = door
	return way


# Whether nobody's about to want a space: nothing pulling in, nothing on its way that might stop, and room for the hungry.
func has_room_to_spare() -> bool:
	var hungry := 0
	var lunches := 0
	for vehicle in vehicles:
		if vehicle.doing == PULLING_IN:
			return false
		var might_stop: bool = not vehicle.get("wants", []).is_empty() or not vehicle.get("hungry", []).is_empty()
		if vehicle.doing == DRIVING and might_stop and vehicle.x > -READS_FROM and vehicle.x < Plot.SIZE.x + READS_FROM:
			return false
		if vehicle.has("hungry_for") and vehicle.doing != DRIVING:
			hungry += 1
		elif vehicle.has("lunch") and vehicle.doing != DRIVING:
			lunches += 1
	return maxi(hungry, lunches) < roundi(Dishes.MOST_PARKED * _home().more_hands()) - 1


# Off they go, so whoever was chatting with them knows.
func _chat_gone(shopper: Dictionary) -> void:
	if shopper.get("chatting", "") != "":
		_home().change({"do": "chat_gone", "by": shopper.chatting, "id": shopper.id})
		shopper.chatting = ""


# Storage has gone somewhere else, so whoever's on the way to it goes there instead.
func has_moved(id: int) -> void:
	for shopper in shoppers:
		# The barbecue they were cooking on, or going to, isn't where it was.
		if shopper.get("grill", 0) == id and shopper.doing in GRILL_DOINGS:
			_leave_grill(shopper)
		elif shopper.doing == "in" and shopper.from == id or shopper.doing in ["to_box", "at_box"] and shopper.till == id:
			# Standing at it already: they walk over to where it is now.
			if shopper.doing == "at_box":
				shopper.doing = "to_box"
				shopper.wait = 0.0
			_look_again(shopper)
		# On the way to a seat that's moved: somewhere else, or home.
		elif shopper.doing == "to_seat" and shopper.seat.get("id", 0) == id:
			shopper.seat = {}
			_seat_again(shopper)


# Something's been built across the way. Round it, if they can still get there.
func _look_again(shopper: Dictionary) -> void:
	var builds: Dictionary = _home().state.builds
	var blocked := _home().in_the_way()
	# Somewhere to cook that they can't get to any more, so they go and sit instead.
	if shopper.doing in GRILL_DOINGS:
		_leave_grill(shopper)
		return
	# Going in for goods, or to an honesty box: round to it, wherever it is now.
	var to: int = shopper.from if shopper.doing == "in" else shopper.get("till", 0) if shopper.doing == "to_box" else 0
	if to != 0:
		if builds.has(to):
			var way: Variant = Plot.way(Vector2i(shopper.at.floor()), Trips.beside(builds[to], blocked), blocked)
			if way != null:
				shopper.way = way
				return
			_home().today.no_way += 1
			_home().change({"do": "no_way", "at": shopper.at})
	# Anywhere else, like a car parking across their way, round it to the same place, and only home if there's no way.
	elif not shopper.way.is_empty():
		var goal: Vector2i = shopper.way[-1]
		var way: Variant = Plot.way(Vector2i(shopper.at.floor()), {goal: true}, blocked)
		if way != null:
			shopper.way = way if not way.is_empty() else [goal]
			return
	_head_back(shopper)


# Everyone who stands somewhere at the stop, for stepping round, as it was at the start of this frame.
var _others: Array = []


# Someone back under a new name: whoever's chatting with them, and whoever they rang, knows it.
func rename(from: String, to: String) -> void:
	for shopper in shoppers:
		if shopper.get("chatting", "") == from:
			shopper.chatting = to
	for vehicle in vehicles:
		if vehicle.get("by", "") == from:
			vehicle.by = to


# Everyone who stands somewhere at the stop, as stepping round needs them.
func crowd_others() -> Array:
	if _others.is_empty():
		_others = shoppers + _home().staff.walkers
	return _others


# A new frame for stepping round each other: who's about, and one new way round for whoever's waited longest for one.
func crowd_frame(seconds := 1.0 / 60.0) -> void:
	var home := _home()
	home.crowd.new_frame(seconds)
	_others = shoppers + home.staff.walkers
	var id: Variant = home.crowd.reroute_next()
	if id == null:
		return
	for one in _others:
		if one.id == id and not one.way.is_empty():
			reroute(one, home.in_the_way())
			return


# Another way to where they're going, round whoever's held them up, if there's a short one.
static func reroute(one: Dictionary, blocked: Obstacles) -> void:
	var from := Vector2i((one.at - one.get("aside", Vector2.ZERO)).floor())
	var avoid := Vector2i(Vector2(one.get("held_at", Vector2(-99, -99))).floor())
	var way: Variant = Plot.way_near(from, {one.way[-1]: true}, blocked, avoid)
	if way != null and not way.is_empty():
		one.way = way


func _walk(shopper: Dictionary, seconds: float) -> void:
	var home := _home()
	# The way's followed from where they'd be if they hadn't stepped aside.
	var on_way: Vector2 = shopper.at - shopper.get("aside", Vector2.ZERO)
	var here := Vector2i(on_way.floor())
	if not shopper.get("is_stuck", false) and here != shopper.way[0] and not home.in_the_way().is_open_any(here, shopper.way[0]):
		_look_again(shopper)
		if shopper.way.is_empty():
			return
	var to: Vector2 = Vector2(shopper.way[0]) + Vector2.ONE * 0.5
	# The last step, from the middle of their car's door tile to the door.
	if shopper.way.size() == 1 and here == shopper.way[0] and shopper.has("ends_at") and Vector2i(shopper.ends_at.floor()) == here:
		to = shopper.ends_at
	if on_way.distance_to(to) > 0.02:
		shopper.facing = (to - on_way).angle()
	var speed: float = shopper.get("speed", WALK) * Moving.drift(shopper.id, walked) if lively else WALK
	var was: Vector2 = shopper.at
	shopper.at = home.crowd.next_spot(shopper, to, speed, seconds, crowd_others(), home.in_the_way(), vehicles)
	if shopper.has("moved"):
		shopper.moved += was.distance_to(shopper.at)
	if (shopper.at - shopper.aside).distance_to(to) <= 0.02:
		shopper.way.pop_front()
		Crowd.arrived(shopper)


# What someone's carrying, as a number: goods as they're listed, then dishes from DISHES_FROM, or -1 for nothing. Past every
# good, pastries too.
const DISHES_FROM := 1000
# How many tiles ahead someone's way is looked along for a door.
const DOORS_AHEAD := 2
const DOOR_FIELDS := 3


# A plate off the barbecue, just under the dishes.
const GRILLED_CODE := DISHES_FROM - 1


# Boxes in the arms of someone carrying goods about, whatever the goods are.
const BOXES_CODE := DISHES_FROM - 2


static func carry_code(item: String) -> int:
	if item == GRILLED:
		return GRILLED_CODE
	return DISHES_FROM + Dishes.ALL.find(item) if Dishes.is_dish(item) else Things.GOODS.find(item)


static func carried(code: int) -> String:
	if code == GRILLED_CODE:
		return GRILLED
	if code == BOXES_CODE:
		return "boxes"
	return "" if code < 0 else Dishes.ALL[code - DISHES_FROM] if code >= DISHES_FROM else Things.GOODS[code]


# Whether it's one plate in the hands, not an armful.
static func is_plate(code: int) -> bool:
	return code >= DISHES_FROM or code == GRILLED_CODE


const VEHICLE_FIELDS := 12
const SHOPPER_FIELDS := 6
const GRILL_FIELDS := 2
# rings is [id, goods, patience, patience_of] for each one waiting in a queue, or for the food they ordered.
const RING_FIELDS := 4


# Small, because it's sent so often: vehicles as [id, kind, x, y, speed, way, doing, spot, bay, facing, eases.x, eases.y] and people as [id,
# x, y, facing, goods, high], with high how high they're sitting, or -1 when they're standing. grills is [id, barbecue] for
# whoever's cooking.
# A car in a car park has its space as bay, and facing the way its nose points, which is 0 by the road. Its speed's
# negative while it's reversing. A car parked in a space isn't sent: state.in_spaces has it.
func packed() -> Dictionary:
	var cars := PackedFloat32Array()
	for one in vehicles:
		if one.doing == IN_SPACE:
			continue
		var is_in := is_in_car_park(one)
		var speed: float = -one.speed if one.doing == BACKING_OUT and one.at < one.along[one.backs] else one.speed
		cars.append_array(PackedFloat32Array([one.id, LENGTHS.keys().find(one.kind), one.x, one.y, speed, one.way, one.doing, one.spot, one.bay, one.facing if is_in else 0.0, one.get("eases", Vector2(-1.0, 0.0)).x, one.get("eases", Vector2(-1.0, 0.0)).y]))
	var people := PackedFloat32Array()
	for one in shoppers:
		people.append_array(PackedFloat32Array([one.id, one.at.x, one.at.y, one.facing, carry_code(one.carries), one.seat.high if one.doing == "sitting" else -1.0]))
	people.append_array(_home().rescue.packed())
	people.append_array(_home().staff.packed())
	var grills := PackedFloat32Array()
	for one in shoppers:
		if one.doing == "grilling":
			grills.append_array(PackedFloat32Array([one.id, one.grill]))
	var rings := PackedFloat32Array()
	for one in shoppers:
		if one.doing in ["to_queue", "queued"] or one.has("awaits"):
			var ordered: String = one.get("ordered", "")
			var wants: String = ordered if ordered != "" else one.get("item", "")
			rings.append_array(PackedFloat32Array([one.id, carry_code(wants), one.get("patience", 0.0), one.get("patience_of", Dishes.PATIENCE)]))
	return {"vehicles": cars, "people": people, "grills": grills, "rings": rings, "doors": _doors_ahead()}


# The doors visitors and staff are about to go through, by the way each of them is going: their id, then the door's edge. A
# door opens for them, and not for anyone who's only walking by it.
func _doors_ahead() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var home := _home()
	var walls: Dictionary = home.state.walls
	for one: Dictionary in shoppers + home.staff.walkers:
		var from := Vector2i((one.at - one.get("aside", Vector2.ZERO)).floor())
		for next: Vector2i in one.way.slice(0, DOORS_AHEAD):
			for edge in _edges_crossed(from, next):
				if walls.get(edge, {}).get("what", "") == "door":
					out.append_array(PackedFloat32Array([one.id, edge.x, edge.y]))
			from = next
	return out


# The edges a step from one tile to the next goes over: across a corner, all four that meet there, as Obstacles.is_open_any has it.
static func _edges_crossed(from: Vector2i, next: Vector2i) -> Array[Vector2i]:
	var by := (next - from).abs()
	if by.x + by.y == 1:
		return [Edges.between(from, next)]
	if by != Vector2i.ONE:
		return []
	var one := Vector2i(next.x, from.y)
	var other := Vector2i(from.x, next.y)
	return [Edges.between(from, one), Edges.between(one, next), Edges.between(from, other), Edges.between(other, next)]


# What the road sign promotes (Promotion).

# What's lit now and why the rest isn't, told to everyone only when it changes. Once a second, and as soon as anyone does
# something in Homestead.RELIGHTS.
func work_out_lit() -> void:
	var home := _home()
	var now := Promotion.lit(home.state, carried_goods(), home.staff.could_make_now)
	if now != home.state.promo_lit:
		home.change({"do": "promo_lit", "lit": now})
	_lit_goods = Promotion.lit_goods(home.state)
	_sign_x = Promotion.sign_at(home.state)
	_reads_early.clear()
	if _lit_goods.is_empty():
		return
	var has_spaces := routable_spaces(LaneMap.of(home.state)) > 0
	for kind: String in KINDS:
		if not kind in _reads_early and (has_spaces and kind in USES_SPACES or Parking.has_usable(home.state, kind)):
			_reads_early.append(kind)


# Whether a car that wasn't stopping is near enough to make up its mind about the sign, with a good lit on it: where _can_decide
# has everyone else do it. Every car going by asks this every step, so it's only the cheapest checks, against what work_out_lit
# last had: nothing here may go through the builds. If the sign's gone or moved since, _think_about_stopping finds out.
func _may_read_sign(vehicle: Dictionary) -> bool:
	if not vehicle.has("hurried") or _lit_goods.is_empty():
		return false
	if _sign_x == null or vehicle.x <= _sign_x:
		return false
	return vehicle.x - _sign_x < READS_FROM or vehicle.x < Plot.SIZE.x + DECIDES_BEFORE and vehicle.kind in _reads_early


# What someone deciding at the sign stops for, given what they wanted that's for sale (wanted). With nothing there, each lit good
# that's for sale may bring them in, rolled once a car: a hurried one's mark goes here, and anyone else's wants go as they
# decide. One brought in wants that first, and one who was in a hurry then has the usual other wants, for "Anything else?".
# Anyone already stopping, or that we rang, is left as they are.
func _sign_pull(vehicle: Dictionary, wanted: Array, is_sold: Callable) -> Array:
	if not wanted.is_empty() or vehicle.get("rung", false):
		return wanted
	var was_hurried: bool = vehicle.erase("hurried")
	var pulled := _lit_goods.filter(func(item): return is_sold.call(item) and (sign_roll if sign_roll >= 0.0 else _luck.randf()) < Promotion.SIGN_PULL)
	if pulled.is_empty():
		return []
	vehicle.for_sign = pulled[0]
	if was_hurried:
		pulled.append_array(_pick_wants().filter(func(item): return not item in pulled and is_sold.call(item)))
	return pulled


# Someone's paid. One the sign brought in counts for the morning card, once, and so does a meal a menu board sold them.
func _paid(shopper: Dictionary) -> void:
	if shopper.erase("for_sign"):
		_home().today.sign_brought = _home().today.get("sign_brought", 0) + 1
	if shopper.get("tempted", false):
		var ordered: String = shopper.get("ordered", "")
		_board_sold(ordered if ordered != "" else shopper.item)
	shopper.bought = true
	if shopper.has("nadine"):
		_home().nadine.paid(shopper)


# Whether they've paid for something already, so what they buy next is the same customer's.
func has_bought(id: int) -> bool:
	return shopper(id).get("bought", false)


func _board_sold(meal: String) -> void:
	var sold: Dictionary = _home().today.get_or_add("boards_sold", {})
	sold[meal] = sold.get(meal, 0) + 1


# None left of the good they came to the shelf or the till for.
func _none_left(shopper: Dictionary) -> void:
	shopper.put_off = true
	if shopper.get("for_sign", "") == shopper.item:
		_let_down(shopper, shopper.item)
		return
	_home().voices.say(shopper.id, _home().voices.one_of(CustomerLines.OUT))
	_head_back(shopper)


# They came for what the sign said and it's gone: they say so and leave. Counted for the morning card, but not as giving up.
func _let_down(shopper: Dictionary, item: String) -> void:
	var home := _home()
	_off_the_line(shopper)
	shopper.erase("for_sign")
	_home().voices.say(shopper.id, _home().voices.one_of(CustomerLines.SIGN_SAID) % Promotion.said_words(item))
	var counts: Dictionary = home.today.get_or_add("let_down", {})
	counts[item] = counts.get(item, 0) + 1
	_head_back(shopper)


# Whether someone here for this dish could still be served it at a till: there's a plate, it could be made, it's in the fryer,
# or one's on its way in someone's hands. Open or shut makes no difference, so closing lets down nobody who's queueing.
func can_feed(till: int, dish: String) -> bool:
	var state := _home().state
	var found := Promotion.to_hand(state, till, dish)
	return found.state != MealOrders.OUT or _plate_near(till, dish) \
		or Dishes.made_at(dish) == "fryer" and MealOrders.makers_for(state, found.order, dish).any(func(id): return Frying.has_coming(state.builds[id], dish, Ages.cook_now))


# A plate of it in hand that could come to this till, ours or one staff are bringing, that's for nobody's order. As near as the
# order rules count one (MealOrders.HELD_WITHIN), so nobody leaves while a friend's walking over with it.
func _plate_near(till: int, dish: String) -> bool:
	var home := _home()
	var state := home.state
	var middle := Plot.middle_of(state.builds[till])
	for name in state.people:
		if not Service._can_bring(state.people[name]) or not home.has_spot(name) or home.spot_of(name).distance_to(middle) > MealOrders.HELD_WITHIN:
			continue
		var bringing: int = state.get("meal_orders", {}).values().filter(func(order): return order.by == name and order.dish == dish).size()
		if Service.in_hand(state.people[name], dish) > bringing:
			return true
	return home.staff.walkers.any(func(one): return one.carries == dish and one.get("order", 0) == 0 and Staff.is_servable(one) \
		and one.at.distance_to(middle) <= MealOrders.HELD_WITHIN)


# Menu boards. Someone paying for goods at a till with a lit board may add its meal, and someone walking by a lit board may stop
# for it.

# Whether the place and this till are open and it has the meal on its list. What's lit can be up to a second old.
func _sells_now(till: int, meal: String) -> bool:
	var state := _home().state
	return not state.is_closed and Tills.is_open(state, till) and meal in Tills.sells(state, till)


# A goods buyer has just paid at a till (Kitchen.hand_over_goods) for what's in their basket. One of the lit meals there that
# aren't in it may go in too, each as likely. Shelf food's sold with the rest. For a dish they stay where they are, at the front
# with a ticket for it: true, and they aren't served yet. by is whoever's serving.
func adds_meal(id: int, till: int, by: String, basket: Dictionary) -> bool:
	var home := _home()
	var state := home.state
	var one := shopper(id)
	if one.is_empty() or one.get("tempted", false) or one.get("has_added", false) or one.has("nadine"):
		return false
	# Asked here, they aren't asked again by the same boards on their way out.
	_pass_boards(one, Promotion.boards_of(state, till))
	var meals := Promotion.lit_meals_at(state, till).filter(func(item): return not basket.has(item))
	var meal := Promotion.pick_meal(meals, meal_roll if meal_roll >= 0.0 else _luck.randf(), Promotion.ADD_ON)
	if meal == "" or not _sells_now(till, meal):
		return false
	var says := func() -> void: home.voices.say(id, home.voices.one_of(CustomerLines.ADDS_ON) % Promotion.one_words(meal))
	if not Dishes.is_dish(meal):
		# Not one somebody else is on their way to pay for.
		if Tills.spare_in(state, Zones.zone_of(state, till), meal, carried_goods(id)) > 0 and home.sell_goods(meal, 1, till, by, true, id) > 0:
			says.call()
			one.has_added = true
			_board_sold(meal)
		return false
	if not can_feed(till, meal) or not has_hungry_room():
		return false
	# With none made, not if they'd give up at the front before it was. At Take orders only they go and wait instead, with new
	# patience for it.
	if not Tills.takes_orders(state, till) and one.patience < Dishes.STAFF_MAKE_IN and Promotion.to_hand(state, till, meal).state == MealOrders.MAKE:
		return false
	_to_meal(one, till, meal)
	says.call()
	var ticket := {"id": id, "dish": meal}
	if one.orders_only:
		ticket.order = true
	home.set_build(till, {"ticket": ticket, "served_by": ""})
	if one.orders_only:
		home.service.ticketed(till)
	else:
		home.service.plated(till)
	return true


# They're after a dish now, whatever they came for. Goods they were buying are paid for, and theirs. Their car counts as a hungry
# one from here.
func _to_meal(shopper: Dictionary, till: int, meal: String) -> void:
	if shopper.get("unpaid", false):
		shopper.unpaid = false
		_paid(shopper)
	shopper.merge({"item": "", "hungry": [meal], "ordered": meal, "orders_only": Tills.takes_orders(_home().state, till), "tempted": true}, true)
	var car := _car_of(shopper)
	car.hungry_for = till
	car.erase("lunch")


# Every board of a till has had its chance with them, so a lot of boards round one till tempt nobody more than one does.
static func _pass_boards(one: Dictionary, boards: Array) -> void:
	var passed: Dictionary = one.get_or_add("passed", {})
	for board: int in boards:
		passed[board] = true


# Once a second: anyone resting or paid up who walks past a lit board may stop for a meal, rolled once for all of its till's
# boards, and it's one of the meals on those near them. Each walker only looks at the boards in the square they're in, each board
# being in every square it can be read from.
func _tempt_walkers() -> void:
	var state := _home().state
	var on: Dictionary = state.promo_lit.boards
	var squares := {}
	var wide := Promotion.WALK_BY_WITHIN * 2.0
	var reach := Vector2.ONE * Promotion.WALK_BY_WITHIN
	var ids := on.keys().filter(func(id): return on[id].lit and state.builds.has(id))
	ids.sort()
	for id: int in ids:
		var at := Plot.middle_of(state.builds[id])
		var from := Vector2i(((at - reach) / wide).floor())
		var to := Vector2i(((at + reach) / wide).floor())
		for x in range(from.x, to.x + 1):
			for y in range(from.y, to.y + 1):
				squares.get_or_add(Vector2i(x, y), []).append([id, at])
	if squares.is_empty():
		return
	# {till: its boards}, looked up once however many walk by.
	var tills := {}
	for one in shoppers:
		if not one.doing in ["back", "to_seat"] or not _may_be_tempted(one):
			continue
		var here: Array = squares.get(Vector2i((one.at / wide).floor()), [])
		for board: Array in here:
			var id: int = board[0]
			var passed: Dictionary = one.get_or_add("passed", {})
			if passed.has(id) or one.at.distance_to(board[1]) > Promotion.WALK_BY_WITHIN:
				continue
			var till: int = on[id].till
			if not tills.has(till):
				tills[till] = Promotion.boards_of(state, till)
			_pass_boards(one, tills[till])
			# Only what they can read from where they are.
			var meals := []
			for other: Array in here:
				if on[other[0]].till == till and one.at.distance_to(other[1]) <= Promotion.WALK_BY_WITHIN and not on[other[0]].meal in meals:
					meals.append(on[other[0]].meal)
			var meal := Promotion.pick_meal(meals, walk_roll if walk_roll >= 0.0 else _luck.randf(), Promotion.WALK_BY)
			if meal != "" and _stops_for(one, till, meal):
				break


# Someone walking, with nothing on their mind: they're resting, or they've paid, and they aren't eating, buying, waiting,
# chatting, or getting out of a car's way. Never anyone who gave up or found nothing left, or who a board's stopped before.
func _may_be_tempted(one: Dictionary) -> bool:
	if one.way.is_empty() or not (one.rests or one.get("bought", false)):
		return false
	for field in ["is_stuck", "eats", "tempted", "has_added", "put_off", "unpaid"]:
		if one.get(field, false):
			return false
	for field in ["counter", "awaits", "steps_aside", "nadine"]:
		if one.has(field):
			return false
	return one.get("ordered", "") == "" and one.get("chatting", "") == "" and one.carries != GRILLED and not Dishes.is_dish(one.carries)


# Off to have what the board shows, if there's some for them. Whether they went.
func _stops_for(shopper: Dictionary, till: int, meal: String) -> bool:
	var home := _home()
	if not _sells_now(till, meal):
		return false
	var says := func() -> void: home.voices.say(shopper.id, home.voices.one_of(CustomerLines.WALKS_IN) % Promotion.one_words(meal))
	if Dishes.is_dish(meal):
		if not can_feed(till, meal) or not has_hungry_room() or _in_queue(till).size() >= Dishes.QUEUE:
			return false
		_turn_back(shopper)
		_to_meal(shopper, till, meal)
		_queue_at(shopper, till)
		says.call()
		return true
	var zone := Zones.zone_of(home.state, till)
	# Nobody leaves their seat for something they'd find nowhere to pay for.
	if not has_till_for(zone, meal):
		return false
	_turn_back(shopper)
	shopper.merge({"tempted": true, "many": 1, "adds": false, "doing": "in", "paid_for": shopper.carries}, true)
	_find_goods(shopper, [meal], zone)
	if shopper.doing != "in":
		# No way to it.
		_head_back(shopper)
	else:
		says.call()
	return true


# Not on their way to a seat or their car any more.
func _turn_back(shopper: Dictionary) -> void:
	_leave_seat(shopper)
	shopper.wait = 0.0
	for field in ["ends_at", "rerouted"]:
		shopper.erase(field)


# The barbecue.

# How likely someone in for a rest is to cook first, at this hour: none in the night.
static func grill_chance(hour: float) -> float:
	var hour_of_day := fposmod(hour, 24.0)
	if hour_of_day < GRILLS_FROM or hour_of_day >= GRILLS_TO:
		return 0.0
	return GRILLS_AT_MEALS if is_meal_time(hour_of_day) else GRILLS_BETWEEN


# Where a cook stands: out from one of its sides, in quarter turns from the front, facing it.
static func grill_spot(build: Dictionary, side := 0) -> Vector2:
	var out := Vector2.UP.rotated(Plot.angle_of(build) + side * PI / 2.0)
	var foot: Vector2 = Things.BUILDS[build.what].foot
	var deep := foot.y if side % 2 == 0 else foot.x
	return Plot.middle_of(build) + out * (deep / 2.0 + STANDS_OFF)


# Whoever's holding this barbecue, or {}.
func _cook_at(id: int) -> Dictionary:
	for one in shoppers:
		if one.get("grill", 0) == id and one.doing in AT_GRILL:
			return one
	return {}


# Finished barbecues near enough to walk to, nearest first.
func _grills_near(at: Vector2) -> Array:
	var state := _home().state
	var out: Array = state.builds.keys().filter(func(id): return state.builds[id].what == "bbq" and state.builds[id].left <= 0 and Plot.middle_of(state.builds[id]).distance_to(at) <= WALKS_TO_GRILL)
	out.sort_custom(func(a, b): return Plot.middle_of(state.builds[a]).distance_to(at) < Plot.middle_of(state.builds[b]).distance_to(at))
	return out


# The way to stand at it, its front first, then its back: {way, side}, or {} if there's no way to either.
func _way_to_grill(shopper: Dictionary, id: int) -> Dictionary:
	for side in GRILL_SIDES:
		var goals := _grill_goals(id, side)
		var way: Variant = Plot.way(Vector2i(shopper.at.floor()), goals, _home().in_the_way()) if not goals.is_empty() else null
		if way != null:
			return {"way": way, "side": side}
	return {}


# The tiles to walk to, to stand at a side of it: the one where they'd stand, or if the barbecue's over that, the open ones
# out in front of it near enough to step up from, with no wall in the way. None if something else is where they'd stand,
# or a wall's between them and it.
func _grill_goals(id: int, side: int) -> Dictionary:
	var build: Dictionary = _home().state.builds[id]
	var blocked := _home().in_the_way()
	var spot := grill_spot(build, side)
	var cell := Vector2i(spot.floor())
	if not Plot.can_walk_on(cell) or not Walking.is_free(spot, blocked) or _is_walled_off(blocked, Vector2i(Plot.middle_of(build).floor()), cell):
		return {}
	if not blocked.is_taken(cell):
		return {cell: true}
	var out_way := Vector2.UP.rotated(Plot.angle_of(build) + side * PI / 2.0)
	var clear: float = Things.BUILDS[build.what].foot.y / 2.0 + Walking.ELBOW
	var out := {}
	for beside in Plot.SIDES + Plot.CORNERS:
		var one: Vector2i = cell + beside
		var middle := Vector2(one) + Vector2.ONE * 0.5
		if Plot.can_walk_on(one) and not blocked.is_taken(one) and middle.distance_to(spot) <= STEPS_UP and (middle - Plot.middle_of(build)).dot(out_way) >= clear \
				and not _is_walled_off(blocked, one, cell):
			out[one] = true
	return out


# Whether a wall or fence stands between two tiles next to each other, or on either way round the corner between two
# that are across a corner from each other. The same tile has none.
static func _is_walled_off(blocked: Obstacles, from: Vector2i, to: Vector2i) -> bool:
	if from == to:
		return false
	if from.x == to.x or from.y == to.y:
		return blocked.edges.has(Edges.between(from, to))
	var corners := [Vector2i(to.x, from.y), Vector2i(from.x, to.y)]
	return corners.any(func(corner): return blocked.edges.has(Edges.between(from, corner)) or blocked.edges.has(Edges.between(corner, to)))


# Whether it's a time anyone would cook: in the day, and not in the rain.
func _is_grilling_weather() -> bool:
	var state := _home().state
	return grill_chance(state.hour) > 0.0 and Weather.now(state, state.hour).strength <= 0.0


# Someone just in for a rest may cook first: on a free barbecue they can get to, or waiting by one in use. Whether they're off
# to one.
func _think_about_grilling(shopper: Dictionary) -> bool:
	var near := _grills_near(shopper.at)
	if near.is_empty() or not _is_grilling_weather():
		return false
	if _luck.randf() >= (grill_odds if grill_odds >= 0.0 else grill_chance(_home().state.hour)):
		return false
	for id in near:
		if _cook_at(id).is_empty() and _go_to_grill(shopper, id):
			return true
	# All in use, so they wait by the nearest they can get to, a step short of where they'd stand.
	for id in near:
		var to := _way_to_grill(shopper, id)
		if not to.is_empty():
			to.way.pop_back()
			shopper.merge({"way": to.way, "doing": "to_grill_wait", "grill": id, "patience": WAITS_FOR_GRILL}, true)
			return true
	return false


func _go_to_grill(shopper: Dictionary, id: int) -> bool:
	var to := _way_to_grill(shopper, id)
	if to.is_empty():
		return false
	shopper.merge({"way": to.way, "doing": "to_grill", "grill": id, "grill_side": to.side}, true)
	return true


# Nearly there: the last step up to where they stand, then they start cooking, facing it.
func _step_up_to_grill(shopper: Dictionary, seconds: float) -> void:
	var build: Dictionary = _home().state.builds[shopper.grill]
	var spot := grill_spot(build, shopper.get("grill_side", 0))
	if shopper.at.distance_to(spot) > 0.02:
		shopper.facing = (spot - shopper.at).angle()
		shopper.at = shopper.at.move_toward(spot, WALK * seconds)
		if shopper.at.distance_to(spot) > 0.02:
			return
	shopper.at = spot
	shopper.facing = (Plot.middle_of(build) - shopper.at).angle()
	shopper.doing = "grilling"
	shopper.wait = GRILLS_FOR


# Cooked, so off to sit with it: a good seat outside first, then the best free seat anywhere, or else by the car.
func _done_grilling(shopper: Dictionary) -> void:
	_forget_grill(shopper)
	shopper.carries = GRILLED
	shopper.eats = true
	if not _find_seat(shopper) and not _find_any_seat(shopper):
		_eat_by_car(shopper)


# Waiting nearby for whoever's cooking, for a while.
func _wait_for_grill(shopper: Dictionary, seconds: float) -> void:
	if _cook_at(shopper.grill).is_empty() and _go_to_grill(shopper, shopper.grill):
		shopper.erase("patience")
		return
	shopper.patience -= seconds
	if shopper.patience <= 0.0:
		_leave_grill(shopper)


# Their barbecue's gone or not finished: off to sit, with nothing to eat.
func _check_grill(shopper: Dictionary) -> void:
	if not shopper.doing in GRILL_DOINGS:
		return
	var build: Dictionary = _home().state.builds.get(shopper.get("grill", 0), {})
	if build.get("what", "") != "bbq" or build.left > 0:
		_leave_grill(shopper)


func _forget_grill(shopper: Dictionary) -> void:
	for field in ["grill", "grill_side", "patience"]:
		shopper.erase(field)


# Off to sit instead, with nothing to eat, or back to the car if there's nowhere.
func _leave_grill(shopper: Dictionary) -> void:
	_forget_grill(shopper)
	shopper.wait = 0.0
	shopper.doing = "up"
	if not _find_seat(shopper):
		_head_back(shopper)
