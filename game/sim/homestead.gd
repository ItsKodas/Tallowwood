class_name Homestead
extends RefCounted

# The only world, on the host's PC. People ask for things with request(), and everything that happens is a change that goes
# through apply(), here and on everyone else's PC, so all the copies stay the same.

# The longest name a place can have.
const PLACE_LETTERS := 24
const REACH := 2.6
# Where people are gets here a moment late.
const REACH_SLACK := 0.9
const BUILD_REACH := 8.0
# How far the starter tank stays from where anyone arrives.
const STARTER_ROOM := 1.5
# Out in the open, storage this close gets used. In a closed-in building it's all of that building's, unless it's enormous.
const USES_STORAGE_WITHIN := 16.0
const USES_INDOORS_WITHIN := 30.0
# How far from a building a stockpile can be and still go with it.
const BESIDE := 6.0
# Someone indoors can still use what's this close, through the walls, like before there were buildings.
const PEOPLE_REACH := 8.0
# Holding F at storage carries on to the rest of the storage this close, as long as no wall's in the way.
const NEAR_STORAGE := 8.0
const SELLS_WITHIN := 10.0
const MOST_KEPT := 999
# The most tills one till_news can name: more than any plot has.
const TILL_NEWS_MOST := 200
const SWING_SECONDS := 0.42
const SORE_SWING_SECONDS := 0.6
# A little early is only the connection.
const SWING_SLACK := 0.14
const CLOCK_SECONDS := 1.0
# Everyone lies there this long before the night goes by.
const NIGHT_SECONDS := 2.2
# With no back to it, people sit facing a fire that's this close.
const FACES_FIRE := 5.0
# With at least half asleep (or before 8 pm, everyone), the clock goes this much faster, so nobody lies there waiting for long.
const HURRY := 6.0
# How much faster the rest of the day goes once everyone here has gone to bed early: 6 am to 8 pm is about half a minute.
const FAST_FORWARD := 30.0
# Places something may come up each night. Trees and rocks only do at the back, so what's cleared by the road stays clear.
# 40 for each 44 by 34 tiles of land, so cleared ground fills in as fast whatever the size.
const GROWS_BACK := 160
const MORE_EACH := 0.4
const TREES_GROW_BEYOND := 12
const GROWS_AWAY_FROM_BUILDS := 2
const SAPLING_GROWS := 0.5

const TOO_FAR := "That's too far away."
const BEHIND_WALL := "There's a wall in the way."
const FROM_FRONT := "You can only use that from the front."
# Until there's storage, one stack of each, so there's always room for the wood a crate takes.
const NO_ROOM := "No room in your hotbar or backpack. Put some things in storage."
const NO_ROOM_YET := "No room in your hotbar or backpack. Build a crate, or put something on the ground."
const NOT_CLEAR := "Something's in the way."
const PICK_IT_UP := "Pick up what's on the ground there first."
const CLEAR_IT := "Clear the land there first."
const SOMEONE_THERE := "Someone's standing there."
const NOT_ENOUGH := "You don't have enough to build that."
const BY_THE_ROAD := "A sign goes right beside the highway."
const ONE_SIGN := "There's already a road sign."
const NOT_EMPTY := "Empty it first."
const FINISH_IT := "Finish building it first."
const DUG := "That's dug for planting. Put it somewhere else."
const PLANNED := "Something's planned there."
const TAKEN := "Someone's already in it."
const SITTING := "Someone's sitting on it."
const NO_SEATS := "There's no room left to sit."
const GONE := "It's not there any more."
const CARRIED := "Someone's carrying that."
const NONSENSE := "That didn't work."
const NOT_STARTED := "The day hasn't started yet."
const NOT_NAMED := "The place needs a name first."
# What can still be done while the day waits at dawn: start it, get up, put down what you hold, and talk.
# The first few are from the morning card: beds that are about to die, what fills a field till its season, and a dish that's nearly out.
const BEFORE_THE_DAY := ["order_water", "field", "nearly_out", "start_day", "get_up", "heading", "said", "chat_over"]
const EVENING_ALREADY := "It's evening already, so there's no time for a nap."
const FULL := "It's full."
const WONT_TAKE := "That doesn't go in here."
const CHOOSE_FIRST := "Choose what goes in it first."
const NOT_BULKY := "Stockpiles only take bulky materials, like wood and stone."
const NOTHING_TO_STORE := "Nothing to put in."
const EMPTY_BOX := "Nothing in it yet."
const NOTHING_ROTTEN := "Nothing rotten, burnt or cold on you."
const NOTHING_ROTTEN_IN := "Nothing rotten in there."
const NO_BIN := "No bin within 4 tiles."
const BIN_FULL := "The bin's full. It's emptied at the end of the day."
const BIN_NOT_EMPTY := "There's something good in the bin. Take it out first."
const NO_PLATES := "You've no plates to throw out."
# How far, in tiles, from the middle of storage to the middle of a finished bin.
const BIN_REACH := 4.0
const KEEP_TOOLS := "Tools stay with you."
const HAVE_ONE := "You've got one of those. Leave that for whoever needs it."
const NOTHING_MATCHES := "You aren't carrying anything that's already in there."
const NO_ROOM_THERE := "There's no room for it there."
const ONLY_FLASHLIGHT := "Only a flashlight goes in your Off hand."
const HANDS_HAVE_PLATES := "Your Off hand's full of plates."
const NOTHING_TO_LIGHT := "Put your flashlight in your Off hand to light it."
const NO_FLASHLIGHT := "You haven't got a flashlight. Make one at a workbench."
const WONT_FIT := "Your things won't fit in a smaller pack."
const AWAY := "You're not at the stop."
const IN_THE_CAB := "You're in the cab."
# What can be done from town or from a cab: the phone, and setting things up, Business (Y) included. Never a hand on anything
# at the stop.
const ANYWHERE: Array[String] = [
	"carry_move", "carry_send", "wear_pack", "shift", "light", "order", "order_water", "cancel_order", "zone", "zone_paint", "not_for_sale",
	"put_in_zone", "private", "stockpile_for", "takes", "paste_takes", "keep", "let_go", "staff_set", "drop_contact", "ring", "offer_work",
	"parking", "no_parking", "chat_over", "till_sells", "till_open", "till_news", "till_orders", "till_name", "open_up", "mine_told",
	"promote", "board_meal", "field", "field_paint", "seed_orders", "seed_list", "nearly_out", "nadines_page", "late_christmas",
]
# And besides those, what can be done in town (the cab home's, and buying in the shops), at the mine (the cab home's, what's
# Digging's, and making things by hand out of a bag), and in a cab. Food can be eaten in either, and there's the water bottle. Ringing Wal's Cabs (ring_taxi) is from the stop only.
const IN_TOWN_TOO: Array[String] = ["taxi_hop_in", "taxi_coming", "taxi_go", "buy", "eat", "drink"]
# What can be done in Business (Y) that lights or dims what's promoted. It's worked out again at once, as nothing else would
# while Y pauses the game for someone here alone.
const RELIGHTS: Array[String] = [
	"till_sells", "till_open", "till_orders", "open_up", "keep", "staff_set", "let_go", "promote", "board_meal",
]
const IN_MINE_TOO: Array[String] = ["taxi_hop_in", "taxi_coming", "taxi_go", "make", "make_sooner", "stop_making", "eat", "drink", "get_up"]
const RIDING_TOO: Array[String] = ["taxi_go", "taxi_hop_out"]
# What else can be done with a friend over your head, or over a friend's.
const LARKING_TOO: Array[String] = ["throw_friend", "put_down_friend", "wriggle", "knocked", "heading", "stop_prep"]
const HANDS_FULL := "You can't do that right now."
const GET_UP_FIRST := "Get up first."
const LISTS := ["bar", "pack"]
# The changes that move plan_marker: builds, walls and floors, zones, what's kept back, staff and who's carrying what.
const PLAN_CHANGES := ["build", "piece", "zone", "zone_name", "zone_cells", "kept_out", "keep", "staff", "carrying", "field", "field_grows", "field_stand_in", "field_cells"]

# Shared with everyone: {number, day, hour, money, wild: {cell: what}, dents: {cell: hits}, builds: {id: build}, next_id,
# people: {name: {look, bar, sore_until, asleep, bed, here}}, report, keeps: {item: how many to hold back from drivers}}.
# floors: {cell: piece} and walls: {edge: piece} are what buildings are made of. A piece is {what, drew, built}, and an edge is
# named as in Edges. plans: {at: {what, by}} are pieces that are only drawn so far.
# work is what's being made, by hand or at a workbench: see Making.
# wanted: {id: {what, cell, turn, by}} are builds that are only planned so far, numbered along with the real ones.
# orders: {id: order} is what's on its way: see Orders. soil: {cell: soil} is what's dug and growing: see Garden.
# fields: {id: field} are what staff dig and plant, and used_up what's gone out lately: see Paddocks and Planting. left_out is RunningLow's, and in_arms Staff's.
# meal_orders: {customer id: order} is what customers waiting for food ordered: see Service.
# promotes: [item] is what the road sign promotes, promoted_by: {item: name} who put each up, and promo_lit what of it's on
# offer now: see Promotion.
# town is the town's lasting facts, Bert's shelves and who found what: see TownTrade. taxi is Wal's cabs: see Taxi.
# A build is {what, cell, turn, left, slots, till, is_private}. left is how many more hits finish it. till is what a till
# sells: see Tills. is_private is only on seats, kept for us. Drivers leave storage in no shop, the back store, alone: see
# Zones.
# See _buildings_in.
# Goes up with every change, so what's worked out from the state can be kept till the next.
static var changes := 0
static var _buildings := []
static var _buildings_of := {}
static var _beside := {}

var state := {}
# The host's only: what today has come to so far.
var today := {}
var traffic: Traffic
# What bought goods cost, for the books.
var costs: StockCosts
# Strangers and staff stepping round each other, and round us.
var crowd := Crowd.new()
var carpentry: Carpentry
var making: Making
var kitchen: Kitchen
# Orders taken at tills that take orders only.
var service: Service
var thanks: Thanks
var comers: Regulars
var learning: Learning
var ingredients: Ingredients
var miners: Miners
var fryers: Fryers
var ovens: Ovens
var scrapping: Scrapping
var furnaces: Furnaces
var anvils: Anvils
var ageing: Ageing
var staff: Staff
var orders: Orders
var gifts: Gifts
var phone: Phone
var taxi: Taxi
var town_trade: TownTrade
var digging: Digging
var farming: Farming
var watering: Watering
var rescue: Rescue
var fading: Fading
var resting: Resting
var finding: Finding
var larks: Larks
var idlers: Idlers
var zoning: Zoning
var fielding: Fielding
var shifts: Shifts
var tutorial: Tutorial
var farmer: Farmer
var passerby: Passerby
var nadine: NadineVisits
var voices: Voices
var progress: Progress
var moments: Moments
# Set while a planned build is being started, so it's put up even if it isn't open: plans made before stay good.
var placing_plan := false
# Whoever's request is being carried out, or "" for what happens by itself.
var asker := ""
# The tills each of us has changed since our last till_news, each with its list as it was before our first change:
# {name: {id: list}}. Only the host keeps it, and it isn't saved.
var _till_edits := {}
# Goes up by one with every change that could alter what staff would carry (see PLAN_CHANGES), so they only plan again when
# something has. Not saved.
var plan_marker := 0

var _changes: Array[Dictionary] = []
var _spots := {}
var _swung := {}
var _time := 0.0
var _until_clock := 0.0
# {name: cook clock} of the last thing each person in state.hands_on got done.
var _last_did := {}
var _asleep_for := 0.0
# Who came after bedtime, and hadn't been here earlier in the day. They never wake up groggy.
var _came_late := {}
var _luck := RandomNumberGenerator.new()
# null when it needs working out again.
var _in_the_way: Obstacles = null


# waits: the first day waits at dawn for someone to press Start day, as every morning does. guide: the first-days guide
# (Tutorial) is on for this land. Only a new land ever gets it.
# locks is for a new game, which earns what it builds (Unlocks). Without it everything's open, as tests expect.
# shack is for the run-down one beside the starter tank (Shack), which the guide shows how to mend.
static func start(number: int, waits := false, guide := false, locks := false, shack := false) -> Homestead:
	# The starter tank always has room where it goes on new land, with a tile all round it, so it's never shut in by the trees
	# and nothing's shut in behind it.
	var wild := Plot.grow(number)
	for cell in Plot.cells(Plot.area({"what": "tank", "cell": Water.STARTER_CELL, "turn": 0}).grow(1)):
		wild.erase(cell)
	Mailbox.make_room(wild)
	var fresh := {
		"number": number, "day": 1, "hour": Day.STARTS, "money": 0, "wild": wild, "sprouted": {}, "dents": {}, "builds": {}, "next_id": 1,
		"people": {}, "report": {}, "keeps": {}, "floors": {}, "walls": {}, "plans": {}, "wanted": {}, "roofs": {}, "work": {}, "orders": {}, "soil": {}, "no_parking": {}, "stop_lines": {}, "strings": {}, "moves": {}, "is_closed": false, "place_name": "",
		"plot_size": Plot.SIZE, "cook_clock": 0.0, "awaits_start": waits, "zones": {}, "kept_out": {}, "next_zone": 1, "has_tills": true, "mixes_ages": true,
		"fields": {}, "next_field": 1, "orders_seeds": false, "seeds_low": {}, "used_up": [], "left_out": {}, "in_arms": {}, "pipes": {},
		"promotes": [], "promoted_by": {}, "board_meals": true, "further": {}, "seasons_from": 1, "christmas": Christmas.fresh(),
	}
	if shack:
		Shack.put_up(fresh)
		fresh.kits = true
	if guide:
		fresh.tutorial = {"step": 1, "done": false, "ticks": [], "controls": true, "shack": shack, "piles": true, "early_pile": true}
		# Dot's seeds are in the crate with the tools.
		if shack:
			fresh.tutorial.seeded = true
	if locks:
		fresh.merge(Unlocks.fresh())
		fresh.discovered = {}
	return Homestead.new(fresh, _blank_day())


func _init(from: Dictionary, so_far: Dictionary) -> void:
	state = from
	# Land from before it was bigger grows first, so everything after sees it where it is now. Session has done this already
	# for a save it opens, and moved everyone too.
	OldLand.grow(state)
	# A save from before zones gets them once its stockpiles are sorted out, below.
	var is_old := not state.has("zones")
	# Older saves don't have them.
	for field in ["keeps", "floors", "walls", "plans", "wanted", "roofs", "work", "orders", "soil", "no_parking", "stop_lines", "strings", "moves", "zones", "kept_out"]:
		state.get_or_add(field, {})
	# Take-down marks went along with build mode's Plan side.
	state.erase("marks")
	# Mends a broken zone, and works out next_zone.
	Zones.drop_bad(state)
	Growing.drop_bad(state)
	# A save from before fryers starts the cook clock at nothing.
	state.cook_clock = float(state.get("cook_clock", 0.0))
	# A save from before seasons keeps the weather it had today, and they start tomorrow.
	if not state.get("seasons_from") is int:
		state.seasons_from = int(state.day) + 1
	state.is_closed = state.get("is_closed", false) is bool and state.get("is_closed", false)
	state.place_name = Looks.tidy(state.get("place_name"), PLACE_LETTERS)
	SignLettering.drop_bad(state)
	# Before plans are checked, so old plans for string lights become plans for posts.
	Strings.convert_old(state)
	Carpentry.drop_bad_plans(state)
	Making.drop_bad_work(state)
	Orders.drop_bad_orders(state)
	for build in state.builds.values():
		if RadioDial.is_radio(str(build.get("what", ""))):
			build.merge(RadioDial.fields(build), true)
		# The REST AREA board went: the sign shows it by itself.
		if build.get("what") == "sign":
			build.erase("rests")
	Tops.drop_bad(state)
	Phone.drop_bad(state)
	Known.drop_bad(state)
	Known.fill_old(state)
	for person: Dictionary in state.people.values():
		Plates.fill_old(person, int(state.day))
	Known.name_staff(state)
	StaffWorth.drop_bad(state)
	Skills.drop_bad(state)
	# Worked out again in a moment (Staff.would_leave).
	state.unpaid = []
	StockCosts.drop_bad(state)
	FamiliarFaces.drop_bad(state)
	Said.drop_bad(state)
	Christmas.drop_bad(state)
	Trades.drop_bad(state)
	Perks.drop_bad(state)
	Ingredients.drop_bad(state)
	Miners.drop_bad(state)
	Known.forget_strangers(state)
	Strings.drop_bad(state)
	Farming.drop_bad_soil(state)
	Paddocks.drop_bad(state)
	SeedOrders.drop_bad(state)
	Parking.drop_bad_marks(state)
	Parking.drop_bad_stop_lines(state)
	Shifts.drop_bad(state)
	Roofs.fill_in(state)
	Tutorial.drop_bad(state)
	Unlocks.drop_bad(state)
	Discovered.drop_bad(state)
	Scrap.drop_bad(state)
	Smelting.drop_bad(state)
	Sharpening.drop_bad(state)
	Forging.drop_bad(state)
	var old_mine: Variant = state.get("mine")
	var lanterns_from_old := MineState.drop_bad(state)
	Mine.use(state.mine.hill, state.mine.layers)
	MineState.show_stops(state.mine)
	# A save from before today's profit was shown counts it from when it's opened: it starts at nothing.
	if not state.has("money_at_dawn"):
		state.money_at_dawn = 0
		state.money_at_dawn = profit_today(state)
	# Visitors don't last past a save, nor do the cars in car spaces.
	state.visitors_on = {}
	state.in_spaces = {}
	# Nor does where anyone was heading to build, or what they were carrying, which is still where it was.
	state.heading = {}
	state.carrying = {}
	state.rest_open = false
	# What the sign promotes lasts, made sound. What's lit is worked out afresh (Traffic.work_out_lit).
	state.promotes = Promotion.tidy(state.get("promotes"))
	state.promoted_by = Promotion.tidy_by(state.get("promoted_by"), state.promotes)
	state.promo_lit = Promotion.NOTHING_LIT.duplicate(true)
	# Nor do Wal's cabs. Nobody's in town or riding either: see below.
	state.taxi = Taxi.none()
	state.erase("finding")
	state.erase("gloom")
	# Nor do customers, whoever was applying for work, or a lot half made, or what the customers ordered.
	state.applicant = {}
	state.prepping = {}
	state.hands_on = {}
	state.meal_orders = {}
	for build in state.builds.values():
		for field in ["ticket", "waiting", "served_by"]:
			build.erase(field)
	# Old wood racks become stick stockpiles where there's room, once everything above is sound and nobody's carrying anything.
	OldRacks.convert(state)
	if lanterns_from_old > 0:
		Lanterns.give_back(state, lanterns_from_old)
	# Stockpiles from before they started out private.
	for build in state.builds.values():
		if Things.BUILDS.has(build.what) and Things.is_stockpile(build.what) and not build.has("is_private"):
			build.is_private = true
	# Stockpiles of what drivers buy all started out private, so they never sold. They go on sale once, and any made private
	# after that stay private.
	if state.get("piles_sell") != true:
		for build in state.builds.values():
			if Things.BUILDS.has(build.what) and Things.is_stockpile(build.what) and Things.sells_from(build.what):
				build.is_private = false
		state.piles_sell = true
	# Food of different ages didn't stack.
	if state.get("mixes_ages") != true:
		Ages.set_clock(state)
		for build in state.builds.values():
			if build.get("slots") is Array:
				Bag.gather(build.slots)
		for person in state.people.values():
			for list in ["bar", "pack"]:
				if person.get(list) is Array:
					Bag.gather(person[list])
		state.mixes_ages = true
	if is_old:
		Zones.from_old(state)
	# Storage isn't private any more: zones say what sells, and the fix-ups above only count for a save from before zones.
	# Seats can still be kept for us.
	for build in state.builds.values():
		if Things.BUILDS.has(build.what) and Things.BUILDS[build.what].has("slots"):
			build.erase("is_private")
	# Everyone from before backpacks gets one, and from before watering cans, no water.
	for person in state.people.values():
		Carry.fill_in(person)
		Watering.fill_in(person)
		# Nobody's ever opened in town, a cab or the mine: everyone's at the stop, and Session puts them there. The mine
		# used to lend a light, and one that was lit stays there.
		person.where = Town.STOP
		if person.get("light_on", false) and not has_flashlight(person):
			person.light_on = false
		person.erase("landed")
		person.erase("lark")
		person.moves = 0
	Energy.fill_in(state)
	# A save from before pipes gets one tank for all it had, joined to everything they watered.
	var old_lines := OldTanks.convert(state)
	var tank := missing_tank(state)
	if not tank.is_empty():
		apply(state, {"do": "build", "id": state.next_id, "build": tank})
	Watering.mend_rain(state)
	var mailbox := Mailbox.missing(state)
	if not mailbox.is_empty():
		apply(state, {"do": "build", "id": state.next_id, "build": mailbox})
	_mend_fridges(state)
	_bells_to_planks(state)
	Paper.fill_in(state)
	# A save from before tills: signs stop selling, so every shop gets what it needs to carry on.
	if state.get("has_tills") != true:
		old_lines.append_array(OldShops.convert(state))
		state.has_tills = true
	elif OldShops.put_owed(state, OldShops.applied(state)):
		old_lines.append(OldShops.down_line(state))
	old_lines.append_array(MineState.opening_news(old_mine, lanterns_from_old))
	# Builds were mended above without changes.
	Zones.builds_changed()
	Pipes.changed()
	_mend_boards()
	today = so_far
	# Days saved before they were counted.
	today.get_or_add("rotted", 0)
	today.get_or_add("thrown_out", 0)
	today.get_or_add("burnt", 0)
	today.get_or_add("fried", [])
	Planting.drop_bad(state, today)
	SeedOrders.drop_bad_today(today)
	RunningLow.drop_bad(state)
	state.in_arms = {}
	Moments.drop_bad(today)
	Books.fill_in(state, today)
	Learning.drop_bad(today)
	if not old_lines.is_empty():
		var news: Array = state.report.get_or_add("news", [])
		news.append_array(old_lines)
		if not state.get("awaits_start", false):
			today.get_or_add("news", []).append_array(old_lines)
	_luck.randomize()
	# A new land, or a save from before the town, gets Bert's shelves filled. One that has a town keeps it.
	TownTrade.fill_in(state, _luck)
	costs = StockCosts.new(self)
	traffic = Traffic.new(self)
	carpentry = Carpentry.new(self)
	making = Making.new(self)
	kitchen = Kitchen.new(self)
	service = Service.new(self)
	thanks = Thanks.new(self)
	comers = Regulars.new(self)
	learning = Learning.new(self)
	ingredients = Ingredients.new(self)
	miners = Miners.new(self)
	fryers = Fryers.new(self)
	ovens = Ovens.new(self)
	scrapping = Scrapping.new(self)
	furnaces = Furnaces.new(self)
	anvils = Anvils.new(self)
	ageing = Ageing.new(self)
	staff = Staff.new(self)
	orders = Orders.new(self)
	gifts = Gifts.new(self)
	phone = Phone.new(self)
	taxi = Taxi.new(self)
	town_trade = TownTrade.new(self)
	digging = Digging.new(self)
	farming = Farming.new(self)
	watering = Watering.new(self)
	rescue = Rescue.new(self)
	fading = Fading.new(self)
	resting = Resting.new(self)
	finding = Finding.new(self)
	larks = Larks.new(self)
	idlers = Idlers.new(self)
	zoning = Zoning.new(self)
	moments = Moments.new(self)
	fielding = Fielding.new(self)
	shifts = Shifts.new(self)
	Tutorial.fill_in(state)
	Farmer.fill_in(state)
	farmer = Farmer.new(self)
	Passerby.fill_in(state)
	passerby = Passerby.new(self)
	Nadine.fill_in(state)
	nadine = NadineVisits.new(self)
	voices = Voices.new(self)
	tutorial = Tutorial.new(self)
	progress = Progress.new(self)


# Bells people were left holding, from when taking one down gave the bell back: each is the planks it cost.
static func _bells_to_planks(in_state: Dictionary) -> void:
	var lists := []
	for person: Dictionary in in_state.people.values():
		lists.append_array([person.get("bar"), person.get("pack")])
	for build: Dictionary in in_state.builds.values():
		lists.append(build.get("slots"))
	for slots: Variant in lists:
		if not slots is Array:
			continue
		for i in slots.size():
			if slots[i] is Dictionary and slots[i].get("item") == "bell":
				slots[i] = {"item": "planks", "count": Things.BUILDS.bell.cost.planks}


# Fridges from before dishes counted their nights: a fridge's yesterdays, {dish: how many}, was how many of its plates were
# made yesterday. That many of each, as far as there are, become a stack from yesterday, and the rest are today's. Older
# fridges had fewer slots. Done once: after it there's no yesterdays, and the slots are all there.
static func _mend_fridges(in_state: Dictionary) -> void:
	var day := int(in_state.get("day", 1))
	for build in in_state.builds.values():
		if build.get("what") != "fridge" or not build.get("slots") is Array:
			continue
		var slots: Array = build.slots
		while slots.size() < Things.BUILDS.fridge.slots:
			slots.append(null)
		if not build.has("yesterdays"):
			continue
		var yesterdays: Variant = build.yesterdays
		build.erase("yesterdays")
		for i in slots.size():
			if slots[i] != null and Ages.by_nights(slots[i].item) and not slots[i].has("day"):
				slots[i].day = day
		if not yesterdays is Dictionary:
			continue
		for dish in yesterdays:
			if not Dishes.is_dish(dish) or not (yesterdays[dish] is int or yesterdays[dish] is float):
				continue
			var old := Bag.take(slots, dish, mini(int(yesterdays[dish]), Bag.count(slots, dish)))
			var left := Bag.put(slots, dish, old, {"day": day - 1})
			# No room for a stack of its own: back onto today's, which goes off tonight with it, so nothing's lost.
			for i in slots.size():
				if left > 0 and slots[i] != null and slots[i].item == dish and slots[i].count < Bag.stack_of(dish):
					var moved := mini(Bag.stack_of(dish) - slots[i].count, left)
					slots[i].count += moved
					slots[i].day = day - 1
					left -= moved


# The stop's tank, full, for land that hasn't one, or {} when it has. New land has room for it at Water.STARTER_CELL. An older save
# with none gets it at the nearest place to there that's clear, not in a building or anything planned, not where anyone arrives, and
# not in the only way through to somewhere. If there's nowhere at all, it's tried again each morning.
static func missing_tank(in_state: Dictionary) -> Dictionary:
	if Water.tank_in(in_state) != 0:
		return {}
	var spot := free_spot_near(in_state, {"what": Water.TANK, "turn": 0}, Water.STARTER_CELL)
	return spot if spot.is_empty() else spot.merged({"left": 0, "size": 0, "water": Water.TANKS[0].holds, "is_gift": true, "by": ""})


# Where this build could go nearest to near, as a copy of it with its cell, or {}: as clear as the starter tank needs. With
# inside, every tile of it has to be one of inside's cells. Nearest first, then by y, then by x, so it's always the same.
static func free_spot_near(in_state: Dictionary, build: Dictionary, near: Vector2i, inside := {}) -> Dictionary:
	var blocked := Plot.blocked(in_state)
	for ring in maxi(Plot.SIZE.x, Plot.SIZE.y):
		var cells: Array[Vector2i] = []
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) == ring:
					cells.append(near + Vector2i(x, y))
		cells.sort_custom(func(one: Vector2i, other: Vector2i) -> bool:
			var close := (one - near).length_squared()
			var far := (other - near).length_squared()
			return close < far if close != far else one.y < other.y if one.y != other.y else one.x < other.x)
		for cell in cells:
			var spot := build.merged({"cell": cell})
			if not inside.is_empty() and not Plot.cells_of(spot).all(func(each: Vector2i) -> bool: return inside.has(each)):
				continue
			if _is_tank_spot(in_state, spot, blocked):
				return spot
	return {}


static func _is_tank_spot(in_state: Dictionary, tank: Dictionary, blocked: Obstacles) -> bool:
	if why_not_there(in_state, tank, []) != "":
		return false
	var cells := Plot.cells_of(tank)
	# Bare soil could be built over, but an old save's dug bed is kept.
	if cells.any(func(cell: Vector2i) -> bool: return in_state.floors.has(cell) or in_state.roofs.has(cell) or in_state.soil.has(cell) or in_state.plans.has(Edges.of_cell(cell))):
		return false
	# Nor a wall that's planned between two of its own tiles.
	for cell in cells:
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if cell + side in cells and in_state.plans.has(Edges.between(cell, cell + side)):
				return false
	if Carpentry.is_wanted_in(in_state, tank):
		return false
	var area := Plot.area(tank)
	if Plot.START_SPOTS.any(func(spot: Vector2) -> bool: return Plot.far_from(spot, area) <= STARTER_ROOM):
		return false
	return Orders.leaves_a_way(tank, blocked)


# spent is what orders cost, and town what went on Wal's fares (and later, the town's shops).
static func _blank_day() -> Dictionary:
	return {"sold": {}, "gathered": {}, "stopped": 0, "no_space": 0, "no_way": 0, "drew": {}, "built": {}, "spent": 0, "care": 0, "rotted": 0, "thrown_out": 0, "burnt": 0, "fried": [], "town": 0}


# Changes the state on every PC. Some changes are only news, such as a hit or a sale, and alter nothing.
static func apply(to: Dictionary, change: Dictionary) -> void:
	changes += 1
	Christmas.note(to, change)
	match change.do:
		"wild":
			to.dents.erase(change.cell)
			if change.what == "":
				to.wild.erase(change.cell)
			else:
				to.wild[change.cell] = change.what
			Growing.came_up(to, change.cell, change.what)
		"dent":
			to.dents[change.cell] = change.hits
		"build":
			# Any change to a road or a car space means the lane map has to be worked out again.
			var was: Variant = to.builds.get(change.id)
			if was is Dictionary and Parking.is_car_park(was.what) or change.build is Dictionary and Parking.is_car_park(change.build.what):
				LaneMap.changed()
			# What's on each tile stays as it was when something's filled, built up or laid with asphalt where it is.
			if not was is Dictionary or not change.build is Dictionary or Plot.cells_of(was) != Plot.cells_of(change.build):
				Parking.builds_changed()
			# Only a town find coming, going or changing changes which builds are from town, so a till's served_by or a crate's
			# slots don't make every seat's score walk every build again.
			if was is Dictionary and TownStock.is_town_build(was.what) or change.build is Dictionary and TownStock.is_town_build(change.build.what):
				Rest.builds_changed()
			if Zones.moves_zones(was, change.build):
				Zones.builds_changed()
			if Pipes.matters(was, change.build):
				Pipes.changed()
			if change.build == null:
				to.builds.erase(change.id)
			else:
				to.builds[change.id] = change.build
				to.next_id = maxi(to.next_id, change.id + 1)
				# It goes on top of any soil there, unless it's up on a table or a ledge.
				if not to.soil.is_empty() and not Tops.rides(change.build):
					for cell in Plot.cells_of(change.build):
						to.soil.erase(cell)
		"string":
			var strings: Dictionary = to.get_or_add("strings", {})
			if change.string == null:
				strings.erase(change.id)
			else:
				strings[change.id] = change.string
				to.next_id = maxi(to.next_id, change.id + 1)
		"piece":
			_buildings_of = {}
			var into: Dictionary = to.floors if Edges.is_cell(change.at) else to.walls
			var place: Vector2i = Edges.cell_of(change.at) if Edges.is_cell(change.at) else change.at
			if change.piece == null:
				into.erase(place)
			else:
				into[place] = change.piece
				to.plans.erase(change.at)
				if Edges.is_cell(change.at):
					to.soil.erase(place)
		"soil":
			if change.soil == null:
				to.soil.erase(change.cell)
			else:
				to.soil[change.cell] = change.soil
		# Pipes laid, or rubbed out.
		"pipes":
			for cell: Vector2i in change.cells:
				if change.is_on:
					to.pipes[cell] = true
				else:
					to.pipes.erase(cell)
			Pipes.changed()
		# Rain that's got to the tank: how much of today's it's had, and what's in it now.
		"rain":
			to.rain = change.rain
			if to.builds.has(change.id):
				to.builds[change.id] = to.builds[change.id].merged({"water": change.water}, true)
		"garden":
			for cell: Vector2i in change.soil:
				if change.soil[cell] == null:
					to.soil.erase(cell)
				else:
					to.soil[cell] = change.soil[cell]
			for id: int in change.tanks:
				if to.builds.has(id):
					to.builds[id] = to.builds[id].merged({"water": change.tanks[id]}, true)
		"order":
			if change.order == null:
				to.orders.erase(change.id)
			else:
				to.orders[change.id] = change.order
				to.next_id = maxi(to.next_id, change.id + 1)
		"plans":
			for at in change.list:
				if change.what == "":
					to.plans.erase(at)
				else:
					to.plans[at] = {"what": change.what, "by": change.by}
					# Only doors have one.
					if change.get("way", 0) != 0:
						to.plans[at].way = change.way
		"roof":
			for cell in change.cells:
				var was: Dictionary = to.roofs.get(cell, {})
				to.roofs[cell] = {"what": change.what, "of": change.of, "turn": change.turn, "by": change.by}
				# Copper that's already there keeps its age in its new shape, and so does a roof that's moved, which says its day.
				if change.of == Roofs.COPPER:
					to.roofs[cell].laid = change.laid if change.has("laid") else Roofs.laid_on(was, to.day)
			Pipes.changed()
		"unroof":
			for cell in change.cells:
				to.roofs.erase(cell)
			Pipes.changed()
		"door":
			if to.walls.has(change.at):
				to.walls[change.at].is_open = change.is_open
		"wanted":
			if change.want == null:
				to.wanted.erase(change.id)
			else:
				to.wanted[change.id] = change.want
				to.next_id = maxi(to.next_id, change.id + 1)
		"work":
			if change.work == null:
				to.work.erase(change.who)
			else:
				to.work[change.who] = change.work
		# How a bench is getting on (see Benchwork).
		"bench":
			if to.work.has(change.id):
				to.work[change.id].merge({"left": change.left, "pace": change.pace, "staff": change.staff}, true)
		"person":
			to.people[change.name] = Watering.spilt(change.person)
			Christmas.town_leaves(to)
		# Someone back under a new name, everywhere they were known by the old one. See People.
		"renamed":
			People.rename(to, change.from, change.to)
		# Every PC's food ages by the clock it's been sent.
		"clock":
			to.hour = change.hour
			to.cook_clock = change.get("cook", to.get("cook_clock", 0.0))
			Ages.set_clock(to)
		"money":
			to.money = change.money
			if change.has("at_dawn"):
				to.money_at_dawn = change.at_dawn
			Books.moved(to, change)
		# Coins in a donation box, which go in the wallet later.
		"donated":
			Books.moved(to, {"got": {Books.DONATIONS: change.many}})
		# What food that's gone off, burnt or been thrown out had cost.
		"wasted":
			Books.wasted(to, change.cents)
		# One of Wal's cabs, {} when it's gone, or when the next cab to town can be rung: see Taxi. "taxi" changes are only news.
		"taxi_cab":
			to.get_or_add("taxi", Taxi.none())[change.cab] = change.taxi
		# Three in the morning, and whoever's still away being found, until the morning: see Finding.
		"finding":
			to.finding = change.scenes
			for scene: Dictionary in change.scenes:
				to.get_or_add("finders", {})[scene.by] = scene.says
		# How much the dark of the mine has got to someone: see Gloom. "passed_out" and "came_to" are only news.
		"gloom":
			if change.level > 0.0:
				to.get_or_add("gloom", {})[change.name] = change.level
			else:
				to.get_or_add("gloom", {}).erase(change.name)
		# How much energy someone has: see Energy. {} for nobody's to have. "eaten", "drank" and "ate_together" are news, apart from the books.
		"energy":
			if change.energy.is_empty():
				to.get_or_add("energy", {}).erase(change.name)
			else:
				to.get_or_add("energy", {})[change.name] = change.energy
		"tiring_on":
			to.tiring = change.on
		# Whether the land has a fire danger sign: see FireDanger.
		"fire_on":
			to.fire = change.on
		"eaten":
			Books.eaten(to, change.get("cents", 0))
		# The town's lasting facts, such as who's been there today.
		"town":
			to.town = change.town
		"visitors_on":
			to.visitors_on = change.on
		# "nudged", for someone staff have moved out of their way, is only news too. See Idlers.
		# Whether friends can pick each other up. "lark" changes, for someone picked up or let go, are only news. See Larks.
		"larks_on":
			to.larks = change.on
		# A car parked in a car space, {id, kind}, or {} when it's gone. Space 0 with {} empties them all.
		"in_space":
			var in_spaces: Dictionary = to.get_or_add("in_spaces", {})
			if not change.car.is_empty():
				in_spaces[change.space] = change.car
			elif change.space == 0:
				in_spaces.clear()
			else:
				in_spaces.erase(change.space)
		# A planned move, or null when it's done or called off. See Shifts. "moved", "move_tap" and "move_off" are only news.
		"move_plan":
			var moves: Dictionary = to.get_or_add("moves", {})
			if change.move == null:
				moves.erase(change.id)
			else:
				moves[change.id] = change.move.duplicate(true)
				to.next_id = maxi(to.next_id, change.id + 1)
		"carrying":
			if change.id == 0:
				to.get_or_add("carrying", {}).erase(change.name)
			else:
				to.get_or_add("carrying", {})[change.name] = change.id
		"heading":
			if change.to.is_empty():
				to.get_or_add("heading", {}).erase(change.name)
			else:
				to.get_or_add("heading", {})[change.name] = change.to
		"rest_open":
			to.rest_open = change.is
		# What the road sign promotes, and who put each up, whole. And what of it's on offer now. See Promotion.
		"promotes":
			to.promotes = change.list
			to.promoted_by = change.by
		"promo_lit":
			to.promo_lit = change.lit
		"day_started":
			to.awaits_start = false
		"staff":
			if change.staff.is_empty():
				to.get_or_add("staff", {}).erase(change.name)
			else:
				to.get_or_add("staff", {})[change.name] = change.staff
		# What they've learnt (Skills). ups is the areas they've got to a new step in, for the news.
		"staff_skill":
			if to.get("staff", {}).has(change.name):
				to.staff[change.name].skill = change.skill
		# Whoever there isn't the money to pay, if the day ended now.
		"unpaid":
			to.unpaid = change.names
		# A player's made a Good one of a dish. to is the Old hands who can now.
		"showed":
			var showed: Dictionary = to.get_or_add("showed", {})
			showed[change.dish] = showed.get(change.dish, []) + [change.player]
		"applicant":
			to.applicant = change.applicant
		# The farmer who drops by once: see Farmer.
		"farmer":
			to.farmer = change.farmer
		# Whoever's nudging the stop along towards metal: see Passerby.
		"passerby":
			to.passerby = change.passerby
		# What's kept of Nadine: see Nadine.
		"nadine":
			to.nadine.merge(change.set, true)
		# Only news, but the first-days guide keeps that something's been picked.
		"tended":
			if to.get("tutorial") is Dictionary and change.does == "pick":
				to.tutorial.picked = true
		"sale":
			# Today's takings so far, for the phone. The host has more in today.
			var takings: Dictionary = to.get("takings", {})
			Books.sold(to, change)
			to.takings = {"day": to.day, "paid": (takings.get("paid", 0) if takings.get("day", -1) == to.day else 0) + change.paid}
			# The first-days guide hears of the first money taken, and the first salad sold, for good.
			if to.get("tutorial") is Dictionary:
				if change.paid > 0:
					to.tutorial.sold = true
				if change.item == Tutorial.SALAD:
					to.tutorial.sold_salad = true
		# Only news, but the first-days guide keeps that a salad's been made, even if it's sold before it's looked for.
		"made_dish":
			if to.get("tutorial") is Dictionary and change.dish == Tutorial.SALAD:
				to.tutorial.made_salad = true
		# The first-days guide: the step it's on, or that it's done (finished, or skipped by anyone), or that Dot's seeds are given.
		# ticks is all of the step's tasks done so far, and a new step starts with none. "passed" is only news, for the line saying
		# a step's done.
		# Today's deeds so far, and in the morning everything before it too. See Unlocks.
		"deeds":
			if change.has("deeds"):
				to.deeds = change.deeds
			to.deeds_today = change.today
		"unlock":
			var open: Dictionary = to.get_or_add("open", {})
			for what: String in change.open:
				open[what] = true
			to.chapter = change.chapter
			Unlocks.apply(to, change)
		# The stop's tree: tiers paid, points put in or given, and who plays.
		"tiers", "chip", "points", "player", "seen", "crew_days":
			Unlocks.apply(to, change)
		"tutorial":
			if to.get("tutorial") is Dictionary:
				if change.has("step"):
					to.tutorial.ticks = []
					# Anything put up from here on is since the step began.
					to.tutorial.from = to.next_id
				for key in ["step", "ticks", "done", "skipped", "seeded"]:
					if change.has(key):
						to.tutorial[key] = change[key]
		"know":
			if change.get("is_again", false):
				to.get_or_add("known", {})[change.id] = change.known
			else:
				to.get_or_add("known", {}).get_or_add(change.id, change.known)
		"face":
			if change.face.is_empty():
				to.get_or_add("faces", {}).erase(change.id)
			else:
				to.get_or_add("faces", {})[change.id] = change.face
		"trade":
			to.get_or_add("trades", {}).get_or_add(change.player, {})[change.trade] = change.learnt
		"further":
			to.get_or_add("further", {})[change.player] = change.trades
			to.get_or_add("trades", {}).get_or_add(change.player, {}).merge(change.learnt, true)
			if change.get("swapped", false):
				to.get_or_add("swapped", {})[change.player] = true
		"perks":
			to.get_or_add("perks", {}).get_or_add(change.player, {})[change.trade] = change.perks
		"sheaves":
			Ingredients.apply(to, change)
		"miner":
			Miners.apply(to, change)
		"last_on":
			to.get_or_add("last_on", {}).merge(change.on, true)
		"missed":
			if change.missed.is_empty():
				to.get_or_add("missed", {}).erase(change.player)
			else:
				to.get_or_add("missed", {})[change.player] = change.missed
		"contact":
			var book: Dictionary = to.get_or_add("contacts", {}).get_or_add(change.by, {})
			if change.contact.is_empty():
				book.erase(change.id)
			else:
				book[change.id] = change.contact
		"phone":
			to.phone = change.phone
		"prepping":
			if change.job.is_empty():
				to.get_or_add("prepping", {}).erase(change.name)
			else:
				to.get_or_add("prepping", {})[change.name] = change.job
		"hands_on":
			if change.on.is_empty():
				to.get_or_add("hands_on", {}).erase(change.name)
			else:
				to.get_or_add("hands_on", {})[change.name] = change.on
		"scrap_left":
			to.scrap_came = {"day": to.day, "bits": change.came, "tin": change.tin, "iron": change.iron}
		"meal_order":
			if change.order.is_empty():
				to.get_or_add("meal_orders", {}).erase(change.id)
			else:
				to.get_or_add("meal_orders", {})[change.id] = change.order
		"meal_orders":
			to.meal_orders = {}
		"chat":
			# They'll be back with more, or they've told us the rest.
			if change.get("is_back", false):
				to.get_or_add("regulars", {}).erase(change.id)
			elif not change.get("regular", {}).is_empty():
				to.get_or_add("regulars", {})[change.id] = change.regular
			# Everyone listening has heard it now, so it doesn't come round again.
			if change.topic != "":
				for one in change.near:
					var heard: Array = to.get_or_add("heard", {}).get_or_add(one, [])
					if not change.topic in heard:
						heard.append(change.topic)
			Said.apply(to, change.get("said", []), change.get("at", 0.0))
		"said":
			Said.apply(to, change.lines, change.at)
		"no_parking":
			for x in Parking.columns(change.from, change.to):
				if change.is_on:
					to.no_parking[x] = change.by
				else:
					to.no_parking.erase(x)
		"stop_lines":
			to.stop_lines = change.columns.duplicate()
		# A whole zone, or null when it's deleted. Its id is never used again.
		"zone":
			var zones: Dictionary = to.get_or_add("zones", {})
			if change.zone == null:
				zones.erase(change.id)
			else:
				# Copied, as its tiles change where it is.
				zones[change.id] = change.zone.duplicate(true)
			to.next_zone = maxi(to.get("next_zone", 1), change.id + 1)
			Zones.changed()
		"field", "field_name", "field_grows", "field_stand_in", "field_cells", "seed_orders":
			Paddocks.apply(to, change)
		"seeds_low":
			to.seeds_low = change.low
		"leave_out":
			RunningLow.leave(to, change.dishes)
		"in_arms":
			to.in_arms = change.items
		"present", "late_christmas":
			Christmas.apply(to, change)
		# Naming a zone keeps it, as painting it does.
		"zone_name":
			var zone: Dictionary = to.get("zones", {}).get(change.id, {})
			if not zone.is_empty():
				zone.name = change.name
				zone.is_painted = true
			Zones.changed()
		# Tiles joining a zone, from any other and from being kept out, or leaving it. Taken out by hand, they're kept out.
		"zone_cells":
			var zones: Dictionary = to.get_or_add("zones", {})
			var kept: Dictionary = to.get_or_add("kept_out", {})
			var zone: Dictionary = zones.get(change.id, {})
			for cell in change.cells if not zone.is_empty() else []:
				if change.is_on:
					for other in zones.values():
						other.cells.erase(cell)
					kept.erase(cell)
					zone.cells[cell] = true
				else:
					zone.cells.erase(cell)
					if change.by_hand:
						kept[cell] = true
			if change.is_on and change.by_hand and not zone.is_empty():
				zone.is_painted = true
			Zones.changed()
		# Tiles kept out of every zone, or not, outside any zone: a shop's own tile when there's no zone for it yet.
		"kept_out":
			var kept: Dictionary = to.get_or_add("kept_out", {})
			for cell in change.cells:
				if change.is_on:
					kept[cell] = true
				else:
					kept.erase(cell)
		# Things nobody here had come across till now: see Discovered.
		"discovered":
			for item in change.items:
				to.get_or_add("discovered", {})[item] = true
		# A pairing someone's made, in the land's log for everyone (see Pastries.PAIRINGS). Older saves have none.
		"found_pastry":
			var found: Array = to.get_or_add("pastries_found", [])
			if not change.item in found:
				found.append(change.item)
		"keep":
			if change.many > 0:
				to.keeps[change.item] = change.many
			else:
				to.keeps.erase(change.item)
		"mine":
			MineState.apply(to, change)
		"shop":
			to.is_closed = change.is_closed
		"called":
			to.place_name = change.name
		"sign_letters":
			to.sign_letters = change.style
		"paper":
			to.paper = change.paper
		"weather":
			if change.forced.is_empty():
				to.erase("forced_weather")
			else:
				to.forced_weather = change.forced
		"morning":
			Books.close(to, change.report)
			Christmas.close(to, change.report)
			to.day = change.report.day + 1
			to.hour = Day.STARTS
			Growing.grew(to)
			Ages.set_clock(to)
			Christmas.town_leaves(to)
			to.report = change.report
			# Staff have put it all away.
			to.in_arms = {}
			Planting.day_over(to, change.report.get("used_up", {}))
			# Today's profit counts from here, with last night's wages paid.
			to.money_at_dawn = to.money
			# Nothing goes on until someone presses Start day.
			to.awaits_start = true
			# What the host set yesterday's weather to is over.
			to.erase("forced_weather")
			to.erase("finding")


func change(what: Dictionary) -> void:
	# The goods have gone by now. Whoever sells some that haven't says what they cost.
	if what.do == "sale" and costs != null and not what.has("cost"):
		var cost := costs.sold(what.item, what.many)
		if cost > 0:
			what = what.merged({"cost": cost})
	# Long grass and flowers under what goes down are flattened first, so everyone hears of it.
	for cell in _trampled_by(what):
		change({"do": "wild", "cell": cell, "what": ""})
	# Something taken from a shelf or a ticket handed out leaves what's in the way as it was, and what's been worked
	# out about it.
	var was: Variant = state.builds.get(what.id) if what.do == "build" else null
	var is_moved: bool = was is Dictionary and what.build is Dictionary and (was.what == Water.TANK or was.what in Pipes.TAKERS) and not same_place(was, what.build)
	var was_joined := is_moved and Pipes.is_joined(state, what.id)
	var moves: bool = what.do == "wild" or what.do == "piece" and Edges.is_edge(what.at) or (
		what.do == "build" and Plot.keeps_out(was) != Plot.keeps_out(what.build))
	apply(state, what)
	if moves:
		_in_the_way = null
	# Cars come and go from spaces all day, so they're parked in what's in the way, or taken out, rather than it all being
	# worked out again.
	elif what.do == "in_space" and _in_the_way != null:
		if not what.car.is_empty():
			_park(what.space)
		elif what.space == 0:
			for space: int in _in_the_way.car_boxes.keys():
				_in_the_way.unpark(space)
		else:
			_in_the_way.unpark(what.space)
	if what.do in PLAN_CHANGES:
		plan_marker += 1
	if what.do == "sale":
		_count_deeds(what)
		if staff != null:
			staff.worth.sold(what)
			Planting.use(today, {what.item: what.many})
	# Copied, so nothing that happens later alters what's waiting to be sent.
	_changes.append(what.duplicate(true))
	# Zones grow or go after the build, so everyone has the build before the zone change it caused.
	if what.do == "build" and zoning != null:
		zoning.after_build(was, what.id)
	# An honesty or donation box taken down, or made something else: what was in it goes into the wallet, not into thin air.
	if what.do == "build" and was is Dictionary and Tills.has_money(was) and was.get("coins", 0) > 0 and not (what.build is Dictionary and Tills.has_money(what.build)):
		change({"do": "money", "money": state.money + was.coins})
	if shifts != null:
		shifts.after_change(what, was)
	if moments != null:
		moments.note(what)
	# Pipes follow the tank, and whatever was joined to it.
	if is_moved and was.what == Water.TANK:
		watering.after_tank_moved(was)
	elif was_joined:
		watering.after_moved(what.id)
	var discovered := Discovered.new_in(state, what)
	if not discovered.is_empty():
		change({"do": "discovered", "items": discovered})


# The cells of long grass and flowers a change puts something down on.
func _trampled_by(what: Dictionary) -> Array:
	var cells := []
	if what.do == "build" and what.build is Dictionary and not Tops.rides(what.build):
		cells = Plot.cells_of(what.build)
	elif what.do == "piece" and what.piece != null and Edges.is_cell(what.at):
		cells = [Edges.cell_of(what.at)]
	return cells.filter(func(cell): return state.wild.get(cell, "") in Things.TRAMPLED)


# What nobody can walk through now.
func in_the_way() -> Obstacles:
	if _in_the_way == null:
		_in_the_way = Plot.blocked(state)
		for space: int in state.get("in_spaces", {}):
			_park(space)
	return _in_the_way


# The car in this space is in everyone's way, where Highway.show_parked draws it. Not if its space has gone.
func _park(space: int) -> void:
	var box := car_in(state, space)
	if box != null:
		_in_the_way.park(space, box)


# The room the car parked in this space takes up, or null.
static func car_in(in_state: Dictionary, space: int) -> Box:
	var build: Dictionary = in_state.builds.get(space, {})
	var car: Dictionary = in_state.get("in_spaces", {}).get(space, {})
	if build.get("what", "") != Parking.SPACE or car.is_empty():
		return null
	return Box.of(Plot.middle_of(build), Vector2(Traffic.LENGTHS.get(car.get("kind", ""), 3.0), 2.0 * Traffic.HALF_WIDE), Vector2(-Plot.side_way("front", build.turn)).angle())


func take_changes() -> Array[Dictionary]:
	var out := _changes
	_changes = []
	return out


# People.

func arrive(name: String, look: Dictionary) -> void:
	# They may be back before it was known that they'd gone, while they were out cold.
	rescue.forget(name)
	# On new land the first person's tools are in the crate by the shack. Everyone after them comes with their own.
	var finds_tools: bool = state.people.is_empty() and state.builds.values().any(Shack.has_tools)
	var person: Dictionary = state.people.get(name, {"bar": Bag.empty(Things.BAR) if finds_tools else Bag.starting_bar(), "sore_until": 0.0}).duplicate(true)
	Carry.fill_in(person)
	if finds_tools:
		person.has_kit = true
	elif state.get("kits", false):
		_give_kit(person)
	if Energy.is_on(state):
		give_bottle(person)
	Watering.fill_in(person)
	# Whoever comes is at the stop, wherever they were when they went.
	person.merge({"look": look, "asleep": false, "bed": 0, "seat": {}, "out": {}, "lark": {}, "here": true, "where": Town.STOP}, true)
	person.erase("landed")
	person.get_or_add("moves", 0)
	if not person.has("paper"):
		person.paper = Paper.for_new(state)
	var was_here: bool = state.people.get(name, {}).get("here", false)
	# With the first-days guide, the first to arrive finds the seeds Dot left. They always fit: it's only ever on new land, where
	# the first to arrive has six empty slots in their hotbar and the seeds are three stacks. (Nobody's standing anywhere yet,
	# so nothing could go by their feet.)
	var gift := Tutorial.gift(state)
	for item in gift:
		Carry.put(person, item, gift[item])
	change({"do": "person", "name": name, "person": person})
	if not gift.is_empty():
		change({"do": "tutorial", "seeded": true})
	if state.hour >= Day.CAN_SLEEP_FROM and not name in today.get_or_add("been_here", []):
		_came_late[name] = true
	if not name in today.get_or_add("been_here", []):
		today.been_here.append(name)
	resting.arrive(name)
	if not was_here:
		change({"do": "came", "name": name})
	# If a friend's borrowed their pickaxe, they've got it back.
	digging.look_at_hook()


# A hoe and a watering can, once for everyone who comes, as making either takes an anvil. Someone from before that gets what they
# haven't got on them. With no room for it all, the rest waits for next time. state.kits is on land that gives them.
static func _give_kit(person: Dictionary) -> void:
	if person.get("has_kit", false):
		return
	var missing := [Things.HOE, Things.WATERING_CAN].filter(func(item): return not Carry.has_tool(person, item))
	person.has_kit = missing.all(func(item): return Carry.put(person, item, 1) == 0)


# A full water bottle, once for everyone, on older saves too. In the backpack, as it's drunk from there and their hotbar's for tools.
# With no room for it, it waits for next time.
static func give_bottle(person: Dictionary) -> void:
	if person.get("has_bottle", false):
		return
	person.has_bottle = Water.has_bottle(person) or Carry.put_in(person, "pack", Things.BOTTLE, 1) == 0 or Carry.put(person, Things.BOTTLE, 1) == 0
	if person.has_bottle:
		person.sips = Water.BOTTLE_HOLDS


# Away, from wherever they were, and back at the stop next time, with no fare home.
func go_away(name: String) -> void:
	_let_go(name)
	taxi.forget(name)
	town_trade.forget(name)
	digging.forget(name)
	fading.forget(name)
	if state.people.has(name) and state.people[name].here:
		set_person(name, {"here": false, "where": Town.STOP})
		change({"do": "went", "name": name})
	_spots.erase(name)
	_till_edits.erase(name)


# Lets go of everything someone has hold of at the stop, as they leave it or go away: what they carry goes back, they head
# nowhere, what they're making by hand goes in their bag, nobody's coming for them, they're off their seat or bed, and any chat
# is over. Where they stand and their Business edits stay, because Y works from town and the cab.
func _let_go(name: String) -> void:
	larks.forget(name)
	drop_everything(name)
	put_out_of_hand(name)
	if state.people.has(name) and state.people[name].here:
		making.put_away(name)
		rescue.forget(name)
		set_person(name, {"asleep": false, "bed": 0, "seat": {}, "out": {}})
	for shopper in traffic.shoppers:
		if shopper.get("chatting", "") == name:
			traffic.chat_over(name, shopper.id)


# Someone off somewhere: one of Places, landing at spot (the host's, so in town it's Town.to_sim of the town's own). Leaving the
# stop or the mine lets go of it first. moves goes up by one each time, so a place sent from where they were before is known as
# old, and dropped.
func send_to(name: String, place_to: String, spot: Vector2) -> void:
	if where_of(state, name) == Town.STOP and place_to != Town.STOP:
		_let_go(name)
	if where_of(state, name) == Mine.IN_MINE and place_to != Mine.IN_MINE:
		digging.let_go(name)
		fading.let_go(name)
	if place_to == Town.STOP:
		digging.came_home(name)
	var person: Dictionary = state.people[name]
	set_person(name, {"where": place_to, "landed": spot, "moves": person.get("moves", 0) + 1})
	_spots[name] = spot


# Where someone is, one of Places. Nobody's anywhere but the stop until they go somewhere, and nor is anyone in a place that
# isn't known here.
static func where_of(in_state: Dictionary, name: String) -> String:
	var where_now: Variant = in_state.get("people", {}).get(name, {}).get("where", "")
	return where_now if Places.knows(where_now) else Town.STOP


# Whether someone has a flashlight in their Off hand.
static func has_flashlight(person: Dictionary) -> bool:
	var off: Variant = person.get("off_hand")
	return off is Dictionary and off.get("item", "") == "flashlight"


# Why someone's got no light to turn on: theirs isn't in their Off hand, or they haven't got one.
static func why_no_light(person: Dictionary) -> String:
	return "" if has_flashlight(person) else NOTHING_TO_LIGHT if Carry.count(person, "flashlight") > 0 else NO_FLASHLIGHT


# For someone away, as they come back under a new name: everywhere they're known by the old one, on every PC, and in what only
# the host keeps. Nothing happens if the old name's nobody's or the new one's somebody's.
func rename_person(from: String, to: String) -> void:
	if not state.people.has(from) or state.people.has(to):
		return
	change({"do": "renamed", "from": from, "to": to})
	service.rename(from, to)
	for list in ["been_here", "has_paid", "rode_home"]:
		if today.get(list) is Array:
			today[list] = People.swapped(today[list], from, to)
	for one: Dictionary in today.get("found", []):
		one.who = People.swapped(one.who, from, to)
	# Today's credits are tonight's report.
	for list in People.KEYED_IN_REPORT:
		People.rekey(today.get(list), from, to)
	moments.rename(from, to)
	for list in [_spots, _swung, _came_late]:
		People.rekey(list, from, to)
	rescue.rename(from, to)
	resting.rename(from, to)
	idlers.rename(from, to)
	crowd.rename(from, to, traffic.shoppers + staff.walkers)
	traffic.rename(from, to)
	digging.rename(from, to)


func stand(name: String, spot: Vector2) -> void:
	_spots[name] = spot


func spot_of(name: String) -> Vector2:
	return _spots[name]


func has_spot(name: String) -> bool:
	return _spots.has(name)


func spots_here() -> Array:
	return people_here().filter(func(one): return _spots.has(one)).map(func(one): return _spots[one])


# Everyone standing on the land: us, staff, and drivers out of their cars.
func standing() -> Array:
	var out := spots_here()
	for one in traffic.shoppers + staff.walkers:
		if one.get("doing", "") != "gone" and one.get("at") is Vector2:
			out.append(one.at)
	return out


# Everyone here and at the stop: what being at the stop counts, such as how many hands there are.
func people_here() -> Array:
	return state.people.keys().filter(func(name): return state.people[name].here and where_of(state, name) == Town.STOP)


# Everyone here, wherever they are: what the clock and the night go by.
func connected() -> Array:
	return state.people.keys().filter(func(name): return state.people[name].here)


func set_person(name: String, fields: Dictionary) -> void:
	change({"do": "person", "name": name, "person": state.people[name].merged(fields, true)})
	# Asleep or out cold, they put down what they carry and aren't heading anywhere, so friends can have it.
	if fields.get("asleep", false) or not fields.get("out", {}).is_empty():
		_put_back(name)
		if not state.get("heading", {}).get(name, {}).is_empty():
			change({"do": "heading", "name": name, "to": {}})
	# A plate put down or gone cold, or nobody here to carry it, and the order it was for is free for someone else.
	if service != null and ["plates", "here", "asleep", "out"].any(func(field): return fields.has(field)):
		service.drop_claims(name)


# What someone carries, from a working copy made by Carry.copy.
func set_carried(name: String, carried: Dictionary) -> void:
	set_person(name, {"bar": carried.bar, "pack": carried.pack})


func carried(name: String) -> Dictionary:
	return Carry.copy(state.people[name])


# Before anyone's built storage, there's nowhere to put things down.
func no_room() -> String:
	return NO_ROOM if has_storage(state) else NO_ROOM_YET


# How long a swing takes someone now. Groggy or worn out they're slow, and too long in the dark of the mine gets them there bit by bit. It's only
# ever the worst of those.
static func swing_seconds(in_state: Dictionary, name: String) -> float:
	return lerpf(SWING_SECONDS, SORE_SWING_SECONDS, maxf(Energy.slowness(in_state, name), Gloom.drags(Gloom.of(in_state, name))))


# What people ask for. Each gives "" if it's done, or why not.

func request(name: String, action: String, args: Dictionary) -> String:
	# Put back as it was after, as starting a planned build asks again, to place it, part way through.
	var before := asker
	asker = name
	idlers.did_something(name)
	var said := _request(name, action, args)
	asker = before
	if said == "" and action in RELIGHTS:
		traffic.work_out_lit()
	return said


func _request(name: String, action: String, args: Dictionary) -> String:
	if not state.people.has(name) or not _spots.has(name):
		return NONSENSE
	# Anyone can end the first-days guide, for everyone, wherever they are and asleep or not.
	if action == "guide_skip":
		return tutorial.skip(name)
	# They've been through the controls, or don't need to be.
	if action == "controls_done":
		if not state.people[name].get("knows_controls", false):
			set_person(name, {"knows_controls": true})
		return ""
	# Letting go of what they were working at is never refused, or a late answer could leave them with hold of it.
	if action == "hands_off":
		put_out_of_hand(name)
		return ""
	# The stop's tree, from wherever they are, asleep or not.
	if action in ["chip", "unchip"]:
		if not _are(args, {"node": TYPE_STRING, "many": TYPE_INT}):
			return NONSENSE
		return progress.chip(name, args.node, args.many) if action == "chip" else progress.unchip(name, args.node, args.many)
	# What they've got better at is theirs to pick from the same way.
	if action == "perk":
		return learning.pick(name, args.trade, args.perk) if _are(args, {"trade": TYPE_STRING, "perk": TYPE_STRING}) else NONSENSE
	if action in ["further", "first_trade"]:
		if not _are(args, {"trade": TYPE_STRING}):
			return NONSENSE
		return learning.further(name, args.trade) if action == "further" else learning.first(name, args.trade)
	if action == "metal_mark":
		return miners.put_mark(name, args.what) if _are(args, {"what": TYPE_STRING}) else NONSENSE
	if action == "signature":
		return learning.sign(name, args.trade, args.dish) if _are(args, {"trade": TYPE_STRING, "dish": TYPE_STRING}) else NONSENSE
	# While someone's being found, that's all there is.
	if action == "skip_finding":
		return finding.skip(name)
	if Finding.is_on(state):
		return NONSENSE
	# Passed out in the dark of the mine, they can ask to be walked out.
	if action == "walk_me_out":
		return fading.walk_me_out(name)
	if state.people[name].asleep and action != "get_up" or Rescue.is_out(state.people[name]):
		return NONSENSE
	# Away from the stop, only what isn't a hand on anything there.
	var not_there := Places.why_not(where_of(state, name), action)
	if not_there != "":
		return not_there
	if Larks.is_busy(state, name) and not (action in ANYWHERE or action in LARKING_TOO or action == "carry" and args.get("id") == 0):
		return HANDS_FULL
	# Nothing gets a head start behind the morning card.
	if state.get("awaits_start", false) and not action in BEFORE_THE_DAY and not (action == "carry" and args.get("id") == 0):
		return NOT_STARTED
	if action in Digging.ACTIONS:
		return digging.request(name, action, args)
	match action:
		"swing":
			return _swing(name, args.slot, args.cells) if _are(args, {"slot": TYPE_INT, "cells": TYPE_ARRAY}) else NONSENSE
		"tend":
			return farming.tend(name, args.cell, args.slot, str(args.get("does", ""))) if _are(args, {"cell": TYPE_VECTOR2I, "slot": TYPE_INT}) else NONSENSE
		"armful":
			return farming.armful(name, args.cell) if _are(args, {"cell": TYPE_VECTOR2I}) else NONSENSE
		"tend_row":
			return farming.row(name, args.slot, args.cells) if _are(args, {"slot": TYPE_INT, "cells": TYPE_ARRAY}) else NONSENSE
		"clear_soil":
			return farming.clear(name, args.cell, str(args.get("what", Farming.ANYTHING))) if _are(args, {"cell": TYPE_VECTOR2I}) else NONSENSE
		"eat":
			return resting.eat(name, args.slot, args.item) if _are(args, {"slot": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"drink":
			return resting.drink(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"fill_bottle":
			return watering.fill_bottle(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"fill":
			return watering.fill(name, args.id, args.slot) if _are(args, {"id": TYPE_INT, "slot": TYPE_INT}) else NONSENSE
		"pour":
			return watering.pour(name, args.id, args.slot) if _are(args, {"id": TYPE_INT, "slot": TYPE_INT}) else NONSENSE
		"pipe":
			return watering.pipe(name, args.cells, args.is_on) if _are(args, {"cells": TYPE_ARRAY, "is_on": TYPE_BOOL}) else NONSENSE
		# Whatever's named, by the shortest way. With no ids, everything there is, roofs too.
		"join_up":
			return watering.join_up(name, args.ids) if _are(args, {"ids": TYPE_ARRAY}) else NONSENSE
		"water_row":
			return watering.water_row(name, args.slot, args.cells) if _are(args, {"slot": TYPE_INT, "cells": TYPE_ARRAY}) else NONSENSE
		"order":
			return orders.order(name, args.from, args.goods, args.way) if _are(args, {"from": TYPE_STRING, "goods": TYPE_DICTIONARY, "way": TYPE_STRING}) else NONSENSE
		"order_water":
			return orders.order_water(name, args.many) if _are(args, {"many": TYPE_INT}) else NONSENSE
		"nearly_out":
			return _nearly_out(name, args.dishes, args.do, args.goods) if _are(args, {"dishes": TYPE_ARRAY, "do": TYPE_STRING, "goods": TYPE_DICTIONARY}) else NONSENSE
		"mince":
			return ovens.mince(name, args.id, args.dough) if _are(args, {"id": TYPE_INT, "dough": TYPE_STRING}) else NONSENSE
		"wrap":
			return gifts.wrap(name, args.at, args.slot, args.item, args.to) if _are(args, {"at": TYPE_INT, "slot": TYPE_INT, "item": TYPE_STRING, "to": TYPE_STRING}) else NONSENSE
		"open_present":
			return gifts.open(name, args.at, args.id) if _are(args, {"at": TYPE_INT, "id": TYPE_INT}) else NONSENSE
		"late_christmas":
			return gifts.call_late(name, args.day) if _are(args, {"day": TYPE_INT}) else NONSENSE
		"bigger_tank":
			return watering.bigger_tank(name)
		"cancel_order":
			return orders.cancel(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"hammer":
			return _hammer(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"place":
			return _place(name, Dishes.faced(state, where(args.what, args))) if _are(args, {"what": TYPE_STRING, "cell": TYPE_VECTOR2I, "turn": TYPE_INT}) else NONSENSE
		"set_down":
			return _set_down(name, args.slot, args) if _are(args, {"slot": TYPE_INT, "cell": TYPE_VECTOR2I, "turn": TYPE_INT}) else NONSENSE
		"tune":
			return _tune(name, args.id, args.is_on, args.station, args.volume, args.get("track")) if _are(args, {"id": TYPE_INT, "is_on": TYPE_BOOL, "station": TYPE_STRING, "volume": TYPE_INT}) else NONSENSE
		"move":
			return _move(name, args.id, args) if _are(args, {"id": TYPE_INT, "cell": TYPE_VECTOR2I, "turn": TYPE_INT}) else NONSENSE
		"take_down":
			if not _are(args, {"id": TYPE_INT}):
				return NONSENSE
			# Asphalt keeps its id as it turns back to gravel, so asking twice, or two of us at once, mustn't take the gravel up too.
			if str(args.get("what", "")) == Parking.ASPHALT and state.builds.get(args.id, {}).get("what", "") != Parking.ASPHALT:
				return GONE
			return _take_down(name, args.id)
		"plan_move":
			return shifts.plan(name, args)
		"work_move":
			return shifts.work(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"call_off_move":
			return shifts.call_off(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"place_these":
			if args.has("plan") and not args.plan is bool:
				return NONSENSE
			return place_these(name, args.what, args.cells, args.get("plan", false)) if _are(args, {"what": TYPE_STRING, "cells": TYPE_ARRAY}) else NONSENSE
		"hang":
			return _hang(name, args.what, args.get("from"), args.get("to")) if _are(args, {"what": TYPE_STRING}) else NONSENSE
		"unhang":
			return _unhang(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"shift":
			return _shift(name, args.from, args.to) if _are(args, {"from": TYPE_INT, "to": TYPE_INT}) else NONSENSE
		"light":
			return _light(name)
		"carry_move":
			if not _are(args, {"from_list": TYPE_STRING, "from": TYPE_INT, "to_list": TYPE_STRING, "to": TYPE_INT, "item": TYPE_STRING}):
				return NONSENSE
			if args.from_list == "off" or args.to_list == "off":
				return _off_hand_move(name, args.from_list, args.from, args.to_list, args.to, args.item)
			return _carry_move(name, args.from_list, args.from, args.to_list, args.to, args.item)
		"carry_send":
			return _carry_send(name, args.list, args.slot, args.item) if _are(args, {"list": TYPE_STRING, "slot": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"wear_pack":
			return _wear_pack(name, args.list, args.slot, args.item) if _are(args, {"list": TYPE_STRING, "slot": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"store":
			return _store(name, args.id, args.slot, args.many, str(args.get("list", "bar")), str(args.get("item", ""))) if _are(args, {"id": TYPE_INT, "slot": TYPE_INT, "many": TYPE_INT}) else NONSENSE
		"fetch":
			return _fetch(name, args.id, args.slot, args.many, args) if _are(args, {"id": TYPE_INT, "slot": TYPE_INT, "many": TYPE_INT}) else NONSENSE
		"drop":
			return _drop(name, args.cell, args.slot, args.many) if _are(args, {"cell": TYPE_VECTOR2I, "slot": TYPE_INT, "many": TYPE_INT}) else NONSENSE
		"store_all":
			return _store_all(name, args.id, false) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"store_matching":
			return _store_all(name, args.id, true) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"store_matching_near":
			return _store_all(name, args.id, true, true) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"read_paper":
			return _read_paper(name)
		"heard_missed":
			return comers.heard_missed(name)
		"empty_box":
			return _empty_box(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"bin":
			return throw_in_bin(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"bin_put":
			return _bin_put(name, args.id, args.slot, args.many, args.list, args.item) if _are(args, {"id": TYPE_INT, "slot": TYPE_INT, "many": TYPE_INT, "list": TYPE_STRING, "item": TYPE_STRING}) else NONSENSE
		"bin_take":
			return _bin_take(name, args.id, args.slot, args.many, args.item, args) if _are(args, {"id": TYPE_INT, "slot": TYPE_INT, "many": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"bin_plates":
			return _bin_plates(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"throw_out":
			return throw_out(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"till_sells":
			return _till_sells(name, args.id, args.what, args.is_on) if _are(args, {"id": TYPE_INT, "what": TYPE_STRING, "is_on": TYPE_BOOL}) else NONSENSE
		"till_name":
			return _till_name(name, args.id, args.called) if _are(args, {"id": TYPE_INT, "called": TYPE_STRING}) else NONSENSE
		"till_orders":
			return _till_orders(name, args.id, args.takes_orders) if _are(args, {"id": TYPE_INT, "takes_orders": TYPE_BOOL}) else NONSENSE
		"promote":
			return _promote(name, args.what, args.is_on) if _are(args, {"what": TYPE_STRING, "is_on": TYPE_BOOL}) else NONSENSE
		"sign_letters":
			return _sign_letters(args.style) if _are(args, {"style": TYPE_STRING}) else NONSENSE
		"board_meal":
			return _board_meal(args.id, args.meal) if _are(args, {"id": TYPE_INT, "meal": TYPE_STRING}) else NONSENSE
		"till_open":
			return _till_open(name, args.id, args.is_open) if _are(args, {"id": TYPE_INT, "is_open": TYPE_BOOL}) else NONSENSE
		"till_news":
			return _till_news(name, args.ids) if _are(args, {"ids": TYPE_ARRAY}) else NONSENSE
		"nadines_page":
			return nadine.ask_page(name)
		"chat":
			return traffic.chat(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"prep":
			return kitchen.prep(name, args.id, args.dish) if _are(args, {"id": TYPE_INT, "dish": TYPE_STRING}) else NONSENSE
		"hire":
			return staff.hire(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"take_produce":
			return farmer.give(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"swap_numbers":
			return phone.swap(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"drop_contact":
			return phone.drop(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"ring":
			return phone.ring(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"offer_work":
			return phone.offer_work(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"ring_taxi":
			return taxi.ring(name, args.get("to", Town.IN_TOWN)) if _may_be(args, {"to": TYPE_STRING}) else NONSENSE
		"taxi_hop_in":
			return taxi.hop_in(name)
		"taxi_hop_out":
			return taxi.hop_out(name)
		"taxi_coming":
			return taxi.coming(name)
		"taxi_go":
			return taxi.go(name)
		"mine_told":
			# Wal's told them about the mine, or they've heard enough.
			if not state.people[name].get("knows_mine", false):
				set_person(name, {"knows_mine": true})
			# Once anyone has, the stop can research Copper.
			if not state.mine.heard:
				change({"do": "mine", "field": "heard", "value": true})
			return ""
		"buy":
			if not _are(args, {"display": TYPE_INT, "deliver": TYPE_BOOL}) or not _may_be(args, {"many": TYPE_INT, "ask": TYPE_INT}):
				return NONSENSE
			return town_trade.buy(name, args.display, args.deliver, args.get("many", 1), args.get("ask", -1))
		"let_go":
			return staff.let_go(name, args.name) if _are(args, {"name": TYPE_STRING}) else NONSENSE
		"staff_set":
			return staff.set_up(name, args.name, args.fields) if _are(args, {"name": TYPE_STRING, "fields": TYPE_DICTIONARY}) else NONSENSE
		"stop_prep":
			return kitchen.stop(name)
		"prep_done":
			if not _are(args, {"id": TYPE_INT, "dish": TYPE_STRING, "again": TYPE_BOOL}) or not _may_be(args, {"care": TYPE_FLOAT}) or not is_finite(args.get("care", 0.0)):
				return NONSENSE
			return kitchen.prep_done(name, args.id, args.dish, args.again, clampf(args.care, 0.0, 1.0) if args.has("care") else -1.0)
		"bake":
			return ovens.bake(name, args.id, args.does, args.slot, args.seen, args.now) if _are(args, {"id": TYPE_INT, "does": TYPE_STRING, "slot": TYPE_INT, "seen": TYPE_INT, "now": TYPE_FLOAT}) else NONSENSE
		"mill":
			return ovens.mill(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"scrap_start":
			return scrapping.start(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"scrap_on":
			return scrapping.keep_on(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"scrap_done":
			return scrapping.done(name, args.id, args.n) if _are(args, {"id": TYPE_INT, "n": TYPE_INT}) else NONSENSE
		"furnace_start":
			return furnaces.start(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"furnace_load":
			return furnaces.load_up(name, args.id, args.bars, args.item) if _are(args, {"id": TYPE_INT, "bars": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"furnace_mould":
			return furnaces.load_mould(name, args.id, args.mould) if _are(args, {"id": TYPE_INT, "mould": TYPE_STRING}) else NONSENSE
		"furnace_melt":
			return furnaces.melt(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"furnace_pour":
			return furnaces.pour(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"furnace_take":
			return furnaces.take(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"furnace_break":
			return furnaces.take_cast(name, args.id, args.sure) if _are(args, {"id": TYPE_INT, "sure": TYPE_BOOL}) else NONSENSE
		"anvil_start":
			return anvils.start(name, args.id, args.item) if _are(args, {"id": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"anvil_heat":
			return anvils.heat(name, args.id, args.item) if _are(args, {"id": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"anvil_tap":
			return anvils.tap(name, args.id, args.item, args.taps) if _are(args, {"id": TYPE_INT, "item": TYPE_STRING, "taps": TYPE_INT}) else NONSENSE
		"dough":
			return ovens.dough(name, args.id, args.kind) if _are(args, {"id": TYPE_INT, "kind": TYPE_STRING}) else NONSENSE
		"shape":
			return ovens.shape(name, args.id, args.shape, args.fillings, args.dough) if _are(args, {"id": TYPE_INT, "shape": TYPE_STRING, "fillings": TYPE_ARRAY, "dough": TYPE_STRING}) else NONSENSE
		"same_again":
			return ovens.shape(name, args.id, args.shape, args.fillings, args.dough, true) if _are(args, {"id": TYPE_INT, "shape": TYPE_STRING, "fillings": TYPE_ARRAY, "dough": TYPE_STRING}) else NONSENSE
		"fry":
			return fryers.fry(name, args.id, args.does, args.all, args.slot, args.seen, args.now) if _are(args, {"id": TYPE_INT, "does": TYPE_STRING, "all": TYPE_BOOL, "slot": TYPE_INT, "seen": TYPE_INT, "now": TYPE_FLOAT}) else NONSENSE
		"take_plate":
			return kitchen.take_plate(name, args.id, args.dish) if _are(args, {"id": TYPE_INT, "dish": TYPE_STRING}) else NONSENSE
		"put_plates":
			return kitchen.put_plates(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"serve":
			return kitchen.serve(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"bring":
			return service.bring(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"tell":
			return service.tell(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"parking":
			return set_parking(name, args.id, args.parks) if _are(args, {"id": TYPE_INT, "parks": TYPE_STRING}) else NONSENSE
		"no_parking":
			return set_no_parking(name, args.from, args.to, args.is_on) if _are(args, {"from": TYPE_INT, "to": TYPE_INT, "is_on": TYPE_BOOL}) else NONSENSE
		"stop_line":
			return set_stop_line(name, args.at, args.is_on) if _are(args, {"at": TYPE_INT, "is_on": TYPE_BOOL}) else NONSENSE
		"chat_over":
			if _are(args, {"id": TYPE_INT}):
				traffic.chat_over(name, args.id)
			return ""
		"said":
			# A line of a chat, for friends nearby to see.
			if not _are(args, {"id": TYPE_INT, "words": TYPE_STRING, "is_me": TYPE_BOOL}):
				return NONSENSE
			if traffic.shopper(args.id).get("chatting", "") != name:
				return ""
			change({"do": "chat_line", "by": name, "id": args.id, "words": args.words.left(200), "is_me": args.is_me})
			if args.id == Nadine.ID and not args.is_me:
				nadine.said(name, args.words.left(200))
			return ""
		# Anyone, from anywhere, as storage's setup is.
		"zone":
			return zoning.ask_zone(name, args)
		"zone_paint":
			return zoning.paint(name, args.id, args.from, args.to, args.is_on) if _are(args, {"id": TYPE_INT, "from": TYPE_VECTOR2I, "to": TYPE_VECTOR2I, "is_on": TYPE_BOOL}) else NONSENSE
		"field":
			return fielding.ask_field(name, args)
		"field_paint":
			return fielding.paint(name, args.id, args.from, args.to, args.is_on) if _are(args, {"id": TYPE_INT, "from": TYPE_VECTOR2I, "to": TYPE_VECTOR2I, "is_on": TYPE_BOOL}) else NONSENSE
		"seed_list":
			return staff.seed_orders.order_list(name, args.goods, args.way) if _are(args, {"goods": TYPE_DICTIONARY, "way": TYPE_STRING}) else NONSENSE
		"seed_orders":
			return fielding.order_seeds(name, args.is_on) if _are(args, {"is_on": TYPE_BOOL}) else NONSENSE
		"not_for_sale":
			return zoning.not_for_sale(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"put_in_zone":
			return zoning.put_in_zone(name, args.id, args.zone) if _are(args, {"id": TYPE_INT, "zone": TYPE_INT}) else NONSENSE
		"private":
			return _make_private(name, args.id, args.is_private) if _are(args, {"id": TYPE_INT, "is_private": TYPE_BOOL}) else NONSENSE
		"stockpile_for":
			return _stockpile_for(args.id, args.item) if _are(args, {"id": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"takes", "paste_takes":
			# Anyone, from anywhere: it's what storage takes, not a hand on it.
			if not _are(args, {"ids": TYPE_ARRAY}) or args.ids.size() > Storing.MOST_AT_ONCE or not args.ids.all(func(id): return id is int):
				return NONSENSE
			if action == "takes":
				if not _are(args, {"tag": TYPE_STRING, "item": TYPE_STRING, "is_on": TYPE_BOOL}):
					return NONSENSE
				return _set_takes(name, args.ids, args.tag, args.item, args.is_on)
			if not args.has("takes") or not (args.takes == null or args.takes is Dictionary):
				return NONSENSE
			return _paste_takes(name, args.ids, args.takes)
		"open_up":
			return _open_up(name, args.is_closed) if _are(args, {"is_closed": TYPE_BOOL}) else NONSENSE
		"keep":
			return _keep(args.item, args.many) if _are(args, {"item": TYPE_STRING, "many": TYPE_INT}) else NONSENSE
		"make":
			return making.make(name, args.id, args.item, args.many) if _are(args, {"id": TYPE_INT, "item": TYPE_STRING, "many": TYPE_INT}) else NONSENSE
		"stop_making":
			return making.stop(name, args.id, args.at, args.item) if _are(args, {"id": TYPE_INT, "at": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"make_sooner":
			return making.sooner(name, args.id, args.at, args.item) if _are(args, {"id": TYPE_INT, "at": TYPE_INT, "item": TYPE_STRING}) else NONSENSE
		"collect":
			return making.collect(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"bench_start":
			return making.benches.start(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"bench_work":
			return making.benches.strokes(name, args.id, args.go, args.strokes) if _are(args, {"id": TYPE_INT, "go": TYPE_INT, "strokes": TYPE_INT}) else NONSENSE
		"plan":
			return carpentry.plan(name, args.what, args.from, args.to, args.is_area) if _are(args, {"what": TYPE_STRING, "from": TYPE_VECTOR2I, "to": TYPE_VECTOR2I, "is_area": TYPE_BOOL}) else NONSENSE
		"plan_these":
			return carpentry.plan_these(name, args.what, args.places, args.get("way", 0)) if _are(args, {"what": TYPE_STRING, "places": TYPE_ARRAY}) else NONSENSE
		"roof":
			return carpentry.roof(name, args.at, args.what, args.of, args.turn) if _are(args, {"at": TYPE_VECTOR2I, "what": TYPE_STRING, "of": TYPE_STRING, "turn": TYPE_INT}) else NONSENSE
		"unroof":
			return carpentry.unroof(name, args.at) if _are(args, {"at": TYPE_VECTOR2I}) else NONSENSE
		"door":
			return carpentry.hold_door(name, args.at, args.is_open) if _are(args, {"at": TYPE_VECTOR2I, "is_open": TYPE_BOOL}) else NONSENSE
		"unplan":
			if not _are(args, {"from": TYPE_VECTOR2I, "to": TYPE_VECTOR2I}) or not args.get("mine_only", false) is bool or not args.get("wants", false) is bool:
				return NONSENSE
			return carpentry.unplan(name, args.from, args.to, args.get("mine_only", false), args.get("wants", false))
		"clear_plans":
			return carpentry.clear_plans(name, args.everyone) if _are(args, {"everyone": TYPE_BOOL}) else NONSENSE
		"build_piece":
			return carpentry.build(name, args.at) if _are(args, {"at": TYPE_VECTOR2I}) else NONSENSE
		"take_piece":
			return carpentry.take_down(name, args.at) if _are(args, {"at": TYPE_VECTOR2I}) else NONSENSE
		"want":
			return carpentry.want(name, where(args.what, args)) if _are(args, {"what": TYPE_STRING, "cell": TYPE_VECTOR2I, "turn": TYPE_INT}) else NONSENSE
		"start":
			return carpentry.start(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"unwant":
			return carpentry.unwant(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"heading":
			return _head(name, args)
		"carry":
			return _carry(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"lie_down":
			return _lie_down(name, args.bed, args.get("wake", 0.0)) if _are(args, {"bed": TYPE_INT}) and _may_be(args, {"wake": TYPE_FLOAT}) else NONSENSE
		"get_up":
			set_person(name, {"asleep": false, "bed": 0, "seat": {}})
			return ""
		# Anyone can start the day, for everyone.
		"start_day":
			# Two pressing at once is fine: the first starts it.
			if not state.get("awaits_start", false):
				return ""
			# The host names the place on arriving, so a friend can't start it under that.
			if state.place_name == "":
				return NOT_NAMED
			change({"do": "day_started", "by": name})
			# Room may have been made since the old signs came down.
			if OldShops.put_owed(state, func(id: int, build: Dictionary) -> void: change({"do": "build", "id": id, "build": build})):
				today.get_or_add("news", []).append(OldShops.down_line(state))
			return ""
		"knocked":
			return rescue.knock_down(name, args.id) if _are(args, {"id": TYPE_INT}) else NONSENSE
		"pick_up_friend":
			return larks.pick_up(name, args.who) if _are(args, {"who": TYPE_STRING}) else NONSENSE
		"throw_friend":
			return larks.throw(name, args.way) if _are(args, {"way": TYPE_FLOAT}) else NONSENSE
		"put_down_friend":
			return larks.put_down(name)
		"wriggle":
			return larks.wriggle(name)
		"sit":
			return _sit(name, args.id, args.place) if _are(args, {"id": TYPE_INT, "place": TYPE_INT}) else NONSENSE
	return NONSENSE


# Picks a build up to carry it somewhere out of reach, from build mode. It stays where it was on the land, and moving it is
# setting it down. id 0 puts back whatever I'm carrying.
func _carry(name: String, id: int) -> String:
	if id == 0:
		_put_back(name)
		return ""
	if not state.builds.has(id):
		return GONE
	var build: Dictionary = state.builds[id]
	if build.get("left", 0) > 0:
		return NONSENSE
	if Plot.far_from(_spots[name], Plot.area(build)) > BUILD_REACH + REACH_SLACK:
		return TOO_FAR
	if carried_by(state, id) not in ["", name]:
		return CARRIED
	if _is_in_use(build, id):
		return Parking.PARKED_THERE
	var why := why_not_lift(state, id)
	if why == "":
		why = Benches.why_not_lift(state, id, name)
	if why == "":
		why = why_not_touch_seat(state, id)
	if why != "":
		return why
	if state.get("carrying", {}).get(name, 0) != id:
		change({"do": "carrying", "name": name, "id": id})
	return ""


# What they're moving goes back where it was, and they're heading nowhere.
func drop_everything(name: String) -> void:
	_put_back(name)
	if state.get("heading", {}).has(name):
		change({"do": "heading", "name": name, "to": {}})


func _put_back(name: String) -> void:
	if state.get("carrying", {}).has(name):
		change({"do": "carrying", "name": name, "id": 0})


# Who's carrying this build, or "".
static func carried_by(in_state: Dictionary, id: int) -> String:
	var carrying: Dictionary = in_state.get("carrying", {})
	for name in carrying:
		if carrying[name] == id:
			return name
	return ""


# state.hands_on is who's working at what by hand, on their own PC: {name: {"id": the build's, "piece": which piece of scrap, or
# -1 at a furnace or an anvil}}, with "item" too at an anvil, the rough tool on it. Making something at a bench it's Benches.PIECE, with
# "go", which time they took hold, and there can be two at one. It keeps anyone else off the same one, and is never saved. It ends when they stop, go out of reach, sit
# down, go to town, sleep or leave, or do nothing for Dishes.HAND_LONGEST (at a bench, Benches.KEEPS_PLACE), and what they were working at stays as it was.
func take_in_hand(name: String, id: int, piece := -1, item := "", go := 0) -> void:
	var on := {"id": id, "piece": piece}
	if item != "":
		on.item = item
	if go != 0:
		on.go = go
	if piece != Benches.PIECE:
		making.benches.let_go(name)
	if state.get("hands_on", {}).get(name) != on:
		change({"do": "hands_on", "name": name, "on": on})
	still_at_it(name)


# They've just got something done where they're working.
func still_at_it(name: String) -> void:
	_last_did[name] = state.get("cook_clock", 0.0)


func is_seated(name: String) -> bool:
	return not state.people[name].get("seat", {}).is_empty()


func put_out_of_hand(name: String) -> void:
	_last_did.erase(name)
	if making != null:
		making.benches.let_go(name)
	if state.get("hands_on", {}).has(name):
		change({"do": "hands_on", "name": name, "on": {}})


# Who's working at this piece of a build, or at the build with -1, or "".
static func hands_on_by(in_state: Dictionary, id: int, piece := -1) -> String:
	var hands_on: Dictionary = in_state.get("hands_on", {})
	for name in hands_on:
		if hands_on[name].id == id and hands_on[name].piece == piece:
			return name
	return ""


# Whoever's walked off from what they were working at, or dropped off beside it, isn't at it any more. Nor is whoever's left a
# strip open and gone to make a cup of tea.
func _check_hands() -> void:
	for name in state.get("hands_on", {}).keys():
		var id: int = state.hands_on[name].id
		var person: Dictionary = state.people.get(name, {})
		if not state.builds.has(id) or not _spots.has(name) or not person.get("here", false) or person.asleep or Rescue.is_out(person) \
				or not person.get("seat", {}).is_empty() or where_of(state, name) != Town.STOP \
				or Plot.far_from(_spots[name], Plot.area(state.builds[id])) > Dishes.STAYS_WITHIN \
				or state.cook_clock - _last_did.get(name, -INF) > (Benches.KEEPS_PLACE if state.hands_on[name].piece == Benches.PIECE else Dishes.HAND_LONGEST):
			put_out_of_hand(name)


# Why something can't be lifted, to move it or take it down, for what's on it or in it, or "".
static func why_not_lift(in_state: Dictionary, id: int) -> String:
	if not Scrap.on(in_state.builds[id]).is_empty():
		return Scrap.FIRST
	var in_it := Smelting.why_not_lift(in_state.builds[id])
	if in_it != "":
		return in_it
	return Parking.why_not_lift(in_state, id)


# Where my character is walking to build or take down, for friends to see: a plan or piece's place, a planned or built
# thing's id, a cell of soil, or nothing.
func _head(name: String, to: Dictionary) -> String:
	if to.is_empty():
		if state.get("heading", {}).has(name):
			change({"do": "heading", "name": name, "to": {}})
		return ""
	if to.size() != 1:
		return NONSENSE
	var is_there := false
	if _are(to, {"at": TYPE_VECTOR2I}):
		is_there = state.plans.has(to.at) or not Carpentry.piece_at(state, to.at).is_empty()
	elif _are(to, {"id": TYPE_INT}):
		is_there = state.wanted.has(to.id) or state.builds.has(to.id)
	elif _are(to, {"cell": TYPE_VECTOR2I}):
		is_there = state.soil.has(to.cell)
	else:
		return NONSENSE
	if not is_there:
		return GONE
	if state.get("heading", {}).get(name) != to:
		change({"do": "heading", "name": name, "to": to})
	return ""


static func _are(args: Dictionary, types: Dictionary) -> bool:
	return types.keys().all(func(field): return typeof(args.get(field)) == types[field])


# Fields that can be left out, but are of their type when they're there.
static func _may_be(args: Dictionary, types: Dictionary) -> bool:
	return types.keys().all(func(field): return not args.has(field) or typeof(args[field]) == types[field])


func is_too_soon(name: String) -> bool:
	if _time - _swung.get(name, -1.0) < swing_seconds(state, name) - SWING_SLACK:
		return true
	_swung[name] = _time
	return false


func _swing(name: String, slot: int, cells: Array) -> String:
	var bar: Array = state.people[name].bar
	if slot < 0 or slot >= bar.size() or bar[slot] == null or not Things.is_a_tool(bar[slot].item):
		return NONSENSE
	var tool: String = bar[slot].item
	if cells.is_empty() or cells.size() > Things.sweep_of(tool).many or not cells.all(func(cell): return cell is Vector2i):
		return NONSENSE
	if is_too_soon(name):
		return ""
	var why := ""
	var is_first := true
	var has_hit := false
	for cell: Vector2i in cells:
		if not state.wild.has(cell) or not Things.kind_of(tool) in Things.WILD[state.wild[cell]].tools:
			continue
		if Plot.far_from(_spots[name], Rect2i(cell, Vector2i.ONE)) > REACH + REACH_SLACK:
			why = TOO_FAR
			continue
		if not is_clear_to(_spots[name], Rect2i(cell, Vector2i.ONE), in_the_way()):
			why = BEHIND_WALL
			continue
		var said := _hit(name, cell, tool, is_first)
		is_first = false
		has_hit = has_hit or said == ""
		why = said if said != "" else why
	# However much one sweep gets, it's one swing. A scythe's no work.
	if has_hit and Things.kind_of(tool) in [Things.AXE, Things.PICKAXE]:
		resting.worked(name, Energy.HEAVY)
	return why


func _hit(name: String, cell: Vector2i, tool: String, is_first: bool) -> String:
	var what: String = state.wild[cell]
	var kind: Dictionary = Things.WILD[what]
	var hits: int = state.dents.get(cell, 0) + 1
	if hits < Things.swings(what, tool):
		change({"do": "dent", "cell": cell, "hits": hits})
		change({"do": "hit", "by": name, "cell": cell, "what": what, "is_last": false, "is_first": is_first, "gives": {}})
		return ""
	var bar := carried(name)
	# What doesn't fit goes on the ground by my feet. Only if none of what it's for fits, or there's nowhere to put it down,
	# does it stay.
	var main: String = kind.gives.keys()[0]
	var trial := Carry.copy(bar)
	var spills := {}
	for item in kind.gives:
		var left := Carry.put(trial, item, kind.gives[item])
		if left > 0:
			spills[item] = left
	if spills.get(main, 0) == kind.gives[main]:
		return no_room()
	var spots := _spill_spots(name, spills)
	if spots.size() < spills.size():
		return no_room()
	for item in kind.gives:
		Carry.put(bar, item, kind.gives[item] - spills.get(item, 0))
		today.gathered[item] = today.gathered.get(item, 0) + kind.gives[item]
	var spilled := _spill(name, spills, spots)
	change({"do": "wild", "cell": cell, "what": kind.get("leaves", "")})
	set_carried(name, bar)
	change({"do": "hit", "by": name, "cell": cell, "what": what, "is_last": true, "is_first": is_first, "gives": kind.gives, "spilled": spilled})
	return ""


# Where each of what's spilled would go: {item: a pile of it by my feet with room, or a clear cell there for a pile of its own}.
# Nearest first, starting with the cell I'm on, but bare ground before flattening long grass or flowers. Anything there's
# nowhere for is left out. What's spilled is fresh, so food only goes on a pile of today's.
func _spill_spots(name: String, goods: Dictionary) -> Dictionary:
	var spot: Vector2 = _spots[name]
	var cells := Plot.cells(Rect2i(Vector2i(spot.floor()), Vector2i.ONE).grow(1))
	var off := func(cell: Vector2i) -> float: return spot.distance_squared_to(Vector2(cell) + Vector2.ONE * 0.5) + (100.0 if state.wild.has(cell) else 0.0)
	cells.sort_custom(func(a, b): return off.call(a) < off.call(b))
	var piles := {}
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if Things.is_pile(build.what) and build.has("cell") and carried_by(state, id) == "":
			piles[build.cell] = id
	var out := {}
	var used := {}
	# Not where a planned move's landing, or on a floor that's moving.
	var held := Shifts.holds(state)
	for item in goods:
		for one in cells:
			var pile := {"what": "pile", "cell": one, "turn": 0}
			if used.has(one) or why_not_touch(name, pile) != "" or Shifts.is_held_cell(held, one):
				continue
			if piles.has(one):
				var stack: Variant = state.builds[piles[one]].slots[0]
				if Bag.same_stack(stack, item, {}) and stack.count + goods[item] <= Bag.stack_of(item):
					out[item] = piles[one]
					used[one] = true
					break
			elif why_not_here(state, "pile", one, 0, []) == "" and not Carpentry.is_wanted_in(state, pile):
				out[item] = one
				used[one] = true
				break
	return out


# Puts what it can by my feet, as when what's gathered doesn't fit, and says how much went on which pile. What there's
# nowhere for is left out.
func spill(name: String, goods: Dictionary) -> Array:
	var spots := _spill_spots(name, goods)
	var going := {}
	for item in spots:
		going[item] = goods[item]
	return _spill(name, going, spots)


# Puts it down where _spill_spots said, and says how much went on which pile: [{item, many, cell}].
func _spill(name: String, goods: Dictionary, spots: Dictionary) -> Array:
	var out := []
	for item in goods:
		var where: Variant = spots[item]
		var id: int = where if where is int else state.next_id
		var slots: Array = state.builds[id].slots.duplicate(true) if where is int else Bag.empty(1)
		Bag.put(slots, item, goods[item])
		if where is int:
			set_build(id, {"slots": slots})
		else:
			change({"do": "build", "id": id, "build": {"what": "pile", "cell": where, "turn": 0, "left": 0, "slots": slots}})
		change({"do": "placed", "by": name, "id": id})
		out.append({"item": item, "many": goods[item], "cell": state.builds[id].cell})
	return out


func _hammer(name: String, id: int) -> String:
	if not state.builds.has(id):
		return GONE
	var build: Dictionary = state.builds[id]
	if build.left <= 0:
		return ""
	var off := why_not_touch(name, build)
	if off != "":
		return off
	if is_too_soon(name):
		return ""
	set_build(id, {"left": build.left - 1})
	resting.worked(name, Energy.MEDIUM)
	change({"do": "tap", "by": name, "id": id, "is_last": build.left == 1})
	return ""


# Why this can't go here, or "". For the host, and for showing it before anyone asks. moving is which build it is, if it's up
# already.
static func why_not_here(in_state: Dictionary, what: String, cell: Vector2i, turn: int, spots: Array, moving := 0) -> String:
	return why_not_there(in_state, {"what": what, "cell": cell, "turn": turn}, spots, moving)


# The same, for a build that might not be lined up with the tiles. known is only for speed, when checking many tiles at once:
# "on" from Parking.by_cell, and "strip" from Parking.strip_of. The answers are the same without it.
static func why_not_there(in_state: Dictionary, build: Dictionary, spots: Array, moving := 0, known := {}) -> String:
	if Tops.is_up(build):
		return why_not_on(in_state, build, moving)
	if Hung.is_hung(build.what):
		return Hung.why_not(in_state, build, moving)
	var what: String = build.what
	if what == "sign" and _is_another_sign(in_state, build, moving):
		return ONE_SIGN
	var is_anywhere := build.has("at")
	if is_anywhere and not Plot.box_of(build).corners().all(func(corner): return Plot.is_land(Vector2i(corner.floor()))):
		return NOT_CLEAR
	var cells := Plot.cells_of(build)
	# Parking is the one thing that goes on the roadside strip rather than the land.
	if Things.BUILDS[what].in == "Parking":
		var why := Parking.why_not_put(in_state, build, moving, known.get("strip", {}), known.get("on", {}))
		if why != "":
			return why
	elif not cells.all(Plot.is_land):
		return NOT_CLEAR
	if Things.BUILDS[what].get("by_road", false) and Plot.area(build).position.y >= Plot.BY_ROAD:
		return BY_THE_ROAD if what == "sign" else Mailbox.BY_THE_ROAD
	# Plain loops from here on: this is checked for every tile of a drag.
	var wild: Dictionary = in_state.wild
	for one in cells:
		if wild.has(one) and not wild[one] in Things.TRAMPLED:
			return CLEAR_IT
	# Bare soil can be built over, but nothing's put down on it, or planting would be a mess.
	for one in cells:
		if in_state.soil.has(one) and (Things.is_loose(what) or Garden.is_planted(in_state.soil[one])):
			return Farming.GROWING if Garden.is_planted(in_state.soil[one]) else DUG
	# Anything can go on a path, and asphalt on a gravel road. What's on a table or a ledge is never in the way.
	var is_over_gravel := what == Parking.ASPHALT and moving == 0
	var ids: Array = in_state.builds.keys()
	if known.has("on"):
		var near := {}
		for one in cells:
			for id: int in known.on.get(one, []):
				near[id] = true
		ids = near.keys()
	var in_the_way: Array = []
	for id in ids:
		var other: Dictionary = in_state.builds[id]
		if id != moving and not Tops.rides(other) and Plot.is_clash(build, other) and not (is_over_gravel and other.what == Parking.DRIVEWAY):
			in_the_way.append(other)
	var is_only_piles := not Things.is_loose(what)
	for other: Dictionary in in_the_way:
		if not Things.is_loose(other.what):
			is_only_piles = false
	if not in_the_way.is_empty() and not is_only_piles:
		if what == Parking.DRIVEWAY and in_the_way.any(func(other: Dictionary) -> bool: return other.what == Parking.ASPHALT):
			return Parking.IS_ASPHALT
		return NOT_CLEAR
	var floors: Dictionary = in_state.floors
	for one in cells:
		if floors.has(one):
			if what == "campfire":
				return Carpentry.NO_FIRES
			if Things.BUILDS[what].in in ["Ground", "Parking"]:
				return Carpentry.ON_A_FLOOR
			break
	if is_anywhere:
		if _is_through_wall(in_state, Plot.box_of(build), cells):
			return NOT_CLEAR
	elif cells.size() > 1:
		var walls: Dictionary = in_state.walls
		for one in cells:
			for side in Plot.SIDES:
				if cells.has(one + side) and walls.has(Edges.between(one, one + side)):
					return NOT_CLEAR
	# Last of all, because it can wait while it's only planned.
	if not in_the_way.is_empty():
		return PICK_IT_UP
	if Things.is_solid_build(what) and spots.any(func(spot): return Plot.box_of(build).far_from(spot) < Walking.ELBOW):
		return SOMEONE_THERE
	return ""


# One road sign per plot: another one built, half-built or planned, other than the one being moved, or the plan this is.
static func _is_another_sign(in_state: Dictionary, build: Dictionary, moving: int) -> bool:
	for id: int in in_state.builds:
		if id != moving and in_state.builds[id].what == "sign":
			return true
	for plan: Dictionary in in_state.wanted.values():
		if plan.what == "sign" and not same_place(plan, build):
			return true
	return false


# The same, using what's on each tile as kept on this PC: for what's asked every frame while placing.
static func why_not_kept(in_state: Dictionary, build: Dictionary, spots: Array) -> String:
	return why_not_there(in_state, build, spots, 0, {"on": Parking.index_of(in_state)})


# The same, for something on a table or a window ledge.
static func why_not_on(in_state: Dictionary, build: Dictionary, moving := 0) -> String:
	if build.has("on"):
		if not in_state.builds.has(build.on):
			return GONE
		var table: Dictionary = in_state.builds[build.on]
		if not Tops.TOPS.has(table.what):
			return NONSENSE
		if table.left > 0:
			return FINISH_IT
		var top := Tops.top_box(table)
		var box := Plot.box_of(build)
		if box.corners().any(func(corner): return top.far_from(corner) > Box.SLACK):
			return Tops.OVER_EDGE
		if Tops.riders_on(in_state, build.on).any(func(id): return id != moving and Plot.box_of(in_state.builds[id]).overlaps(box)):
			return NOT_CLEAR
		return ""
	var piece: Dictionary = in_state.walls.get(build.ledge, {})
	if not Tops.LEDGES.has(piece.get("what", "")):
		return Tops.NO_LEDGE
	return NOT_CLEAR if Tops.riders_at(in_state, build.ledge).any(func(id): return id != moving) else ""


static func _is_through_wall(in_state: Dictionary, box: Box, cells: Array[Vector2i]) -> bool:
	return cells.any(func(cell): return Edges.around(cell).any(func(edge):
		return in_state.walls.has(edge) and box.overlaps(Box.of_rect(Edges.rect(edge)))))


# Where a drag of this would go: {"fits", "waits" (could be planned), "why" (the first other reason)}. Each tile is judged with
# the ones before it down, in tile order, so a rectangle across the strip stops at 8 wide. The same for the marks while
# dragging and for the host.
static func lay_out(in_state: Dictionary, what: String, cells: Array, spots: Array) -> Dictionary:
	var bounds := Rect2i()
	for cell: Vector2i in cells:
		bounds = Rect2i(cell, Vector2i.ONE) if bounds.size == Vector2i.ZERO else bounds.expand(cell).expand(cell + Vector2i.ONE)
	var known := {"on": Parking.by_cell(in_state, bounds), "strip": Parking.strip_of(in_state)}
	var with := Parking.with_builds(in_state, [])
	var sorted := cells.duplicate()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or a.y == b.y and a.x < b.x)
	var fits: Array[Vector2i] = []
	var waits: Array[Vector2i] = []
	var why := ""
	var next := -1
	for cell: Vector2i in sorted:
		var build := {"what": what, "cell": cell, "turn": 0}
		var reason := why_not_there(with, build, spots, 0, known)
		if reason == "":
			fits.append(cell)
			with.builds[next] = build.merged({"left": 0})
			known.on[cell] = known.on.get(cell, []) + [next]
			next -= 1
		elif reason in Carpentry.CAN_WAIT:
			waits.append(cell)
		elif why == "":
			why = reason
			continue
		else:
			continue
		# A planned road counts on the strip too.
		if Parking.STRIP.has_point(cell):
			known.strip.columns[cell.x] = true
	return {"fits": fits, "waits": waits, "why": why}


# Lays a drag of road: what's in reach and paid for goes up, and the rest that could go there is planned. From build mode
# (only_plan) all of it's planned.
func place_these(name: String, what: String, cells: Array, only_plan := false) -> String:
	if not Parking.is_road(what) or cells.is_empty() or cells.size() > Carpentry.MOST_AT_ONCE or not cells.all(func(one): return one is Vector2i):
		return NONSENSE
	if not Unlocks.is_open(state, what):
		return Unlocks.LOCKED
	var shown := lay_out(state, what, cells, spots_here())
	var on := Parking.by_cell(state) if what == Parking.ASPHALT else {}
	var placed := 0
	var planned := 0
	var held := ""
	for cell: Vector2i in shown.fits + shown.waits:
		var build := {"what": what, "cell": cell, "turn": 0}
		# Not where a planned move is landing.
		var why := Shifts.why_not_put(state, build)
		if why != "":
			held = why
			continue
		var is_near := Plot.far_from(_spots[name], Plot.area(build)) <= BUILD_REACH + REACH_SLACK
		if not only_plan and cell in shown.fits and is_near and can_afford(state, name, _spots[name], what):
			_pay(name, Things.BUILDS[what].cost)
			if what == Parking.ASPHALT:
				placed = _lay_asphalt(cell, on.get(cell, []))
			else:
				placed = state.next_id
				change({"do": "build", "id": placed, "build": build.merged({"left": 0, "by": name})})
			for plan in state.wanted.keys():
				if Plot.is_clash(build, state.wanted[plan]):
					change({"do": "wanted", "id": plan, "want": null})
		elif carpentry.want(name, build) == "":
			planned += 1
	if placed != 0:
		change({"do": "placed", "by": name, "id": placed})
	if placed != 0 or planned > 0:
		return ""
	return shown.why if shown.why != "" else held if held != "" else NOT_CLEAR


# Turns the gravel road here into asphalt where it is, so whatever's on it stays, and says which it is. ids are the builds to
# look for it in.
func _lay_asphalt(cell: Vector2i, ids: Array) -> int:
	var id: int = Parking.roads_under(state, ids, cell)[0]
	change({"do": "build", "id": id, "build": state.builds[id].merged({"what": Parking.ASPHALT}, true)})
	return id


# Where someone wants something, as a build, or {} if it makes no sense. at and angle are only for what can go anywhere. on (a
# table's id) or ledge (a wall edge) as well are for a radio or bell up on one. A bell on a ledge is faced out after
# (Dishes.faced), since which way is out depends on the land.
static func where(what: String, args: Dictionary) -> Dictionary:
	if not Things.BUILDS.has(what) or args.turn < 0 or args.turn > 3:
		return {}
	var is_on := args.has("on")
	var is_ledge := args.has("ledge")
	if (is_on or is_ledge) and (is_on and is_ledge or not what in Tops.RIDERS or not args.has("at")):
		return {}
	if not args.has("at"):
		return {"what": what, "cell": args.cell, "turn": args.turn}
	if not args.at is Vector2 or not args.at.is_finite() or not args.get("angle") is int or args.angle < 0 or args.angle >= 360 or not Things.can_go_anywhere(what):
		return {}
	if not Plot.is_land(Vector2i(args.at.clamp(-Vector2.ONE, Vector2(Plot.SIZE)).floor())):
		return {}
	if is_on:
		return Tops.riding(what, {"on": args.on, "at": args.at}, args.angle) if args.on is int else {}
	if is_ledge:
		return Tops.riding(what, {"ledge": args.ledge}, args.angle) if args.ledge is Vector2i and Edges.is_edge(args.ledge) else {}
	return Plot.anywhere(what, args.at, args.angle)


# Who made a build, or hung a string, or "".
static func by_of(in_state: Dictionary, id: int) -> String:
	var one: Variant = in_state.builds.get(id, in_state.get("strings", {}).get(id))
	return one.get("by", "") if one is Dictionary and one.get("by") is String else ""


static func has_storage(in_state: Dictionary) -> bool:
	return in_state.builds.values().any(func(build): return build.has("slots") and build.left <= 0 and not Things.is_loose(build.what))


# The finished storage this close to a spot, nearest first (the lower id on a tie), and any piles. among, when given, is
# every id worth looking at, in the order the builds are in, so a caller asking often needn't go through every build.
static func storage_near(in_state: Dictionary, spot: Vector2, within: float, among: Variant = null) -> Array:
	return _nearest_of(_far_from_each(in_state, spot, within, among))


# {id: how far} for storage_near.
static func _far_from_each(in_state: Dictionary, spot: Vector2, within: float, among: Variant) -> Dictionary:
	var far := {}
	for id in in_state.builds if among == null else among:
		var build: Dictionary = in_state.builds[id]
		if build.has("slots") and build.left <= 0:
			var distance := Plot.far_from(spot, Plot.area(build))
			if distance <= within:
				far[id] = distance
	return far


# Nearest first, the lower id on a tie.
static func _nearest_of(far: Dictionary) -> Array:
	var pairs := []
	for id in far:
		pairs.append([far[id], id])
	pairs.sort()
	var out := []
	for pair in pairs:
		out.append(pair[1])
	return out


# The storage that gets used from a spot, best first. Out in the open it's whatever's near, but for stockpiles shut in a
# building. Indoors it's the stockpiles that go with the building, then the rest of what's in it, then stockpiles nearby that
# aren't shut in another building. Someone who isn't a bench can use whatever's close through the walls as well, so closing in
# a house doesn't cut them off.
static func storage_for(in_state: Dictionary, spot: Vector2, is_bench := false, among: Variant = null) -> Array:
	var cell := Vector2i(spot.floor())
	var around := _buildings_in(in_state).filter(func(building): return building.has(cell))
	var mine: Dictionary = {} if around.is_empty() else around[0]
	var kinds := [[], [], [], []]
	# storage_near, keeping how far each is.
	var how_far := _far_from_each(in_state, spot, USES_STORAGE_WITHIN if mine.is_empty() else USES_INDOORS_WITHIN, among)
	for id in _nearest_of(how_far):
		var build: Dictionary = in_state.builds[id]
		var far: float = how_far[id]
		var shut_in := _building_of(in_state, build)
		var is_pile := Things.is_stockpile(build.what)
		if mine.is_empty():
			if is_pile and shut_in.is_empty():
				kinds[0].append(id)
			elif not is_pile:
				kinds[1].append(id)
			elif not is_bench and far <= PEOPLE_REACH:
				kinds[3].append(id)
		elif is_pile and buildings_beside(in_state, Plot.area(build)).any(func(one): return is_same(one, mine)):
			kinds[0].append(id)
		elif is_same(shut_in, mine):
			kinds[1].append(id)
		elif is_pile and shut_in.is_empty() and far <= USES_STORAGE_WITHIN:
			kinds[2].append(id)
		elif not is_bench and far <= PEOPLE_REACH:
			kinds[3].append(id)
	return kinds[0] + kinds[1] + kinds[2] + kinds[3]


# The closed-in building something's in, or {}.
static func _building_of(in_state: Dictionary, build: Dictionary) -> Dictionary:
	var buildings := _buildings_in(in_state)
	if buildings.is_empty():
		return {}
	var cells := Plot.cells_of(build)
	for building: Dictionary in buildings:
		if cells.any(func(one): return building.has(one)):
			return building
	return {}


# The buildings a stockpile here goes with: the one it's in, or else whichever it's touching or closest to, or all of them that are
# as close. [] if there aren't any.
static func buildings_beside(in_state: Dictionary, area: Rect2i) -> Array:
	var all := _buildings_in(in_state)
	if not _beside.has(area):
		var closest := []
		var nearest := BESIDE
		for building: Dictionary in all:
			var far: float = building.keys().reduce(func(least, one): return minf(least, Plot.apart(area, Rect2i(one, Vector2i.ONE))), INF)
			if far < nearest - 0.001:
				nearest = far
				closest = [building]
			elif absf(far - nearest) <= 0.001:
				closest.append(building)
		_beside[area] = closest
	return _beside[area]


# Roofs.buildings, kept until a floor or wall changes, because the menus ask for every item they show.
static func _buildings_in(in_state: Dictionary) -> Array:
	if not is_same(_buildings_of, in_state.floors):
		_buildings_of = in_state.floors
		_buildings = Roofs.buildings(in_state)
		_beside = {}
	return _buildings


# How many someone has to build with: their hotbar's, and what's in the storage they can use.
static func has_of(in_state: Dictionary, name: String, spot: Vector2, item: String, is_bench := false) -> int:
	return storage_for(in_state, spot, is_bench).reduce(
		func(sum, id): return sum + Bag.count(in_state.builds[id].slots, item), Carry.count(in_state.people[name], item))


# Today's profit or loss so far: the money made since dawn, and what's in the honesty and donation boxes (swept up every
# night, so it's all today's), less what today's staff will be paid tonight for their hours so far. At the end of the day
# it's near the profit on the morning card. The wages are worked out from the shifts, so changing one moves it, as hiring and letting
# someone go do.
static func profit_today(in_state: Dictionary) -> int:
	var in_boxes := 0
	for build: Dictionary in in_state.get("builds", {}).values():
		if Tills.has_money(build):
			in_boxes += int(build.get("coins", 0))
	return int(in_state.money) + in_boxes - int(in_state.get("money_at_dawn", in_state.money)) - Staff.cost_so_far(in_state)


static func can_afford(in_state: Dictionary, name: String, spot: Vector2, what: String) -> bool:
	var cost: Dictionary = Things.BUILDS[what].cost
	return cost.keys().all(func(item): return has_of(in_state, name, spot, item) >= cost[item])


func _place(name: String, build: Dictionary) -> String:
	# Town things and Hillcrest's are only ever set down from someone's hands.
	if build.is_empty() or Things.is_loose(build.what) or Strings.is_kind(build.what) or TownStock.is_town_build(build.what) or Things.is_set_down(build.what):
		return NONSENSE
	var what: String = build.what
	if not placing_plan and not Unlocks.is_open(state, what):
		return Unlocks.LOCKED
	if Plot.far_from(_spots[name], Plot.area(build)) > BUILD_REACH + REACH_SLACK:
		return TOO_FAR
	if _is_on_a_way(build):
		return Parking.PARKED_THERE
	var why := why_not_there(state, build, spots_here())
	if why == "":
		why = Shifts.why_not_put(state, build)
	if why != "":
		return why
	if not can_afford(state, name, _spots[name], what):
		return NOT_ENOUGH
	_pay(name, Things.BUILDS[what].cost)
	build.left = Things.BUILDS[what].hits
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	if Tills.has_money(build):
		build.merge({"coins": 0, "notes": []})
	if RadioDial.is_radio(what):
		build.merge(RadioDial.fields({}))
	build.by = name
	_put_up(name, build)
	return ""


func _put_up(name: String, build: Dictionary) -> void:
	var is_asphalt: bool = build.what == Parking.ASPHALT
	var id: int = _lay_asphalt(build.cell, state.builds.keys()) if is_asphalt else state.next_id
	# A new till sells nothing till someone says what: see SellPanel.
	if build.what in Tills.KINDS:
		build.till = Tills.only([])
	if not is_asphalt:
		change({"do": "build", "id": id, "build": build})
	# Something up on a table or a ledge is in no plan's way.
	for planned in ([] if Tops.is_up(build) else state.wanted.keys()):
		if Plot.is_clash(build, state.wanted[planned]):
			change({"do": "wanted", "id": planned, "want": null})
	# is_new: put up now, not moved.
	change({"do": "placed", "by": name, "id": id, "is_new": true})


# Sets down something carried that is a build in itself, finished, without paying for it.
func _set_down(name: String, slot: int, args: Dictionary) -> String:
	var bar: Array = state.people[name].bar.duplicate(true)
	if slot < 0 or slot >= bar.size() or bar[slot] == null:
		return NONSENSE
	var item: String = bar[slot].item
	var made := Things.BUILDS.keys().filter(func(one: String) -> bool: return Things.BUILDS[one].get("item", "") == item)
	if made.is_empty():
		return NONSENSE
	var build := Dishes.faced(state, where(made[0], args))
	if build.is_empty() or Things.is_loose(build.what):
		return NONSENSE
	if Plot.far_from(_spots[name], Plot.area(build)) > BUILD_REACH + REACH_SLACK:
		return TOO_FAR
	var why := why_not_there(state, build, spots_here())
	if why == "":
		why = Shifts.why_not_put(state, build)
	if why != "":
		return why
	Bag.take_from(bar, slot, 1)
	set_person(name, {"bar": bar})
	build.left = 0
	if Things.BUILDS[build.what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[build.what].slots)
	if RadioDial.is_radio(build.what):
		build.merge(RadioDial.fields({}))
	# Whoever sets down something from town didn't make it, so drivers never praise them for it.
	build.by = "" if TownStock.is_town_build(build.what) else name
	_put_up(name, build)
	return ""


# track, if given, is the song picked on Game music, or "" to play in step with the music behind. Without it the radio
# keeps the song it has. Tuning away from Game music lets go of the song.
func _tune(name: String, id: int, is_on: bool, station: String, volume: int, track: Variant = null) -> String:
	if not state.builds.has(id) or not RadioDial.is_radio(state.builds[id].what) or state.builds[id].left > 0:
		return GONE
	if not station in RadioDial.KEYS or volume < 0 or volume > RadioDial.MOST_VOLUME:
		return NONSENSE
	if track != null and not (track is String and (track == "" or RadioDial.is_song(track))):
		return NONSENSE
	var why := why_not_reach(name, state.builds[id])
	if why != "":
		return why
	var song: String = track if track != null else RadioDial.fields(state.builds[id]).track
	if station != "game":
		song = ""
	set_build(id, {"is_on": is_on, "station": station, "volume": volume, "track": song, "tuned_by": name})
	return ""


func _pay(name: String, cost: Dictionary) -> void:
	var pockets := Pockets.new(self, name)
	pockets.take(cost)
	pockets.keep()


# Only where it is changes, so it keeps what's in it, what it sells and what's being made on it.
func _move(name: String, id: int, args: Dictionary) -> String:
	if not state.builds.has(id):
		return GONE
	var build: Dictionary = state.builds[id]
	var to := Dishes.faced(state, where(build.what, args))
	if to.is_empty():
		return NONSENSE
	var carrier := carried_by(state, id)
	if carrier != "" and carrier != name:
		return CARRIED
	# Carrying it, only where it's going has to be in reach.
	var ends := [to] if carrier == name else [build, to]
	if ends.any(func(one): return Plot.far_from(_spots[name], Plot.area(one)) > BUILD_REACH + REACH_SLACK):
		return TOO_FAR
	if _is_in_use(build, id) or _is_on_a_way(to):
		return Parking.PARKED_THERE
	if Shifts.is_moving(state, id):
		return Shifting.ALREADY
	var why := why_not_move(state, id, to, spots_here())
	if why == "":
		why = Benches.why_not_lift(state, id, name)
	if why == "":
		why = Shifts.why_not_put(state, to)
	if why != "":
		return why
	if same_place(build, to):
		return ""
	var moved := build.duplicate()
	for field in ["at", "angle", "on", "ledge"]:
		moved.erase(field)
	moved.merge(to, true)
	change({"do": "build", "id": id, "build": moved})
	if Parking.is_road(build.what):
		_drop_asphalt_plan(build.cell)
	# Whatever's on a table goes with it.
	if Tops.TOPS.has(build.what):
		for rider in Tops.riders_on(state, id):
			change({"do": "build", "id": rider, "build": state.builds[rider].merged(Tops.carried(state.builds[rider], build, moved), true)})
	traffic.has_moved(id)
	staff.has_moved(id)
	if carrier == name:
		_put_back(name)
	change({"do": "placed", "by": name, "id": id})
	return ""


# Whether a vehicle's using it, so it can't be moved or taken up: a bay someone's parked in, a car space a car has, or
# road under a car on its way into a space or out of one.
func _is_in_use(build: Dictionary, id: int) -> bool:
	if Parking.is_bay(build.what):
		return traffic.is_parked_in(id)
	if build.what == Parking.SPACE:
		return traffic.is_space_in_use(id)
	return Parking.is_road(build.what) and traffic.cells_in_use().has(Vector2i(build.cell))


# Whether this would be a car space put down where a car on its way into a space or out of one will drive.
func _is_on_a_way(build: Dictionary) -> bool:
	if build.get("what", "") != Parking.SPACE:
		return false
	var in_use := traffic.cells_in_use()
	return Plot.cells_of(build).any(func(cell: Vector2i) -> bool: return in_use.has(cell))


static func same_place(one: Dictionary, other: Dictionary) -> bool:
	return ["cell", "turn", "at", "angle", "on", "ledge"].all(func(field): return one.get(field) == other.get(field))


# Whoever's in bed or sitting there, if anyone is.
static func why_not_touch_seat(in_state: Dictionary, id: int) -> String:
	if in_state.people.values().any(func(person): return person.bed == id):
		return TAKEN
	if in_state.get("visitors_on", {}).has(id):
		return SITTING
	return SITTING if in_state.people.values().any(func(person): return person.get("seat", {}).get("id", 0) == id) else ""


# Why something can't be taken down yet for what's in it or who's on it, or "".
static func why_not_empty(in_state: Dictionary, id: int) -> String:
	var build: Dictionary = in_state.builds[id]
	if build.has("slots") and not Bag.is_empty(build.slots):
		return NOT_EMPTY
	if Bin.has_good(build):
		return BIN_NOT_EMPTY
	if build.what == "fryer" and (not build.get("basket", {}).is_empty() or build.get("hanging", {}).get("count", 0) > 0):
		return NOT_EMPTY
	if build.what == "oven" and not build.get("tray", {}).is_empty():
		return NOT_EMPTY
	return why_not_touch_seat(in_state, id)


# to is where, from where().
static func why_not_move(in_state: Dictionary, id: int, to: Dictionary, spots: Array) -> String:
	var build: Dictionary = in_state.builds[id]
	if build.left > 0:
		return FINISH_IT
	var used := why_not_touch_seat(in_state, id)
	if used != "":
		return used
	var lifted := why_not_lift(in_state, id)
	if lifted != "":
		return lifted
	var why := why_not_there(in_state, to, spots, id)
	if why == "" and not Tops.is_up(to) and Carpentry.is_wanted_in(in_state, to):
		return PLANNED
	if why == "" and build.what == Strings.POST:
		return why_not_strings_follow(in_state, id, Plot.middle_of(to))
	return why


# Everything it cost comes back (or the one thing it is, for a radio), and whatever was being made on it. Anything
# riding on a table comes first.
func _take_down(name: String, id: int) -> String:
	if not state.builds.has(id):
		return GONE
	if Shifts.is_moving(state, id):
		return Shifting.CALL_OFF_FIRST
	var build: Dictionary = state.builds[id]
	if Things.stays(build.what):
		return Things.why_it_stays(build.what)
	if carried_by(state, id) not in ["", name]:
		return CARRIED
	if Plot.far_from(_spots[name], Plot.area(build)) > BUILD_REACH + REACH_SLACK:
		return TOO_FAR
	if build.what == Parking.ASPHALT:
		return _take_up_asphalt(name, id)
	if _is_in_use(build, id):
		return Parking.PARKED_THERE
	var lifted := why_not_lift(state, id)
	if lifted == "":
		lifted = Benches.why_not_lift(state, id, name)
	if lifted != "":
		return lifted
	if Things.is_pile(build.what):
		return _fetch(name, id, 0, Things.STACK)
	var used := why_not_empty(state, id)
	if used != "":
		return used
	var riders: Array[int] = []
	if Tops.TOPS.has(build.what):
		riders = Tops.riders_on(state, id)
	var cost := Tops.given_back(state, riders)
	var own := Things.given_back(build.what)
	for item in own:
		cost[item] = cost.get(item, 0) + own[item]
	var inside := making.inside(id)
	for item in inside:
		cost[item] = cost.get(item, 0) + inside[item]
	# A post's strings come down with it.
	var strings := Strings.on_hook(state, id) if build.what == Strings.POST else ([] as Array[int])
	_add_strings_cost(cost, strings)
	var pockets := Pockets.new(self, name, id)
	if not pockets.give(cost):
		return no_room()
	making.forget(id)
	for rider in riders:
		change({"do": "build", "id": rider, "build": null})
	for string in strings:
		change({"do": "string", "id": string, "string": null})
	change({"do": "build", "id": id, "build": null})
	if Parking.is_road(build.what):
		_drop_asphalt_plan(build.cell)
	pockets.keep()
	var gone := {"do": "removed", "by": name, "cell": build.cell, "what": build.what, "turn": build.turn, "gives": cost}
	if build.has("at"):
		gone.merge({"at": build.at, "angle": build.angle})
	change(gone)
	resting.worked(name, Energy.MEDIUM)
	return ""


# Asphalt that's planned over a gravel road goes with the road.
func _drop_asphalt_plan(cell: Vector2i) -> void:
	for plan in Parking.asphalt_plans(state, cell):
		change({"do": "wanted", "id": plan, "want": null})


# Only the asphalt comes up. The gravel road's still there with everything on it, so it doesn't matter who's parked.
func _take_up_asphalt(name: String, id: int) -> String:
	var build: Dictionary = state.builds[id]
	var cost: Dictionary = Things.given_back(build.what)
	var pockets := Pockets.new(self, name, id)
	if not pockets.give(cost):
		return no_room()
	change({"do": "build", "id": id, "build": build.merged({"what": Parking.DRIVEWAY}, true)})
	pockets.keep()
	change({"do": "removed", "by": name, "cell": build.cell, "what": build.what, "turn": build.turn, "gives": cost})
	return ""


# Adds what each string cost.
func _add_strings_cost(cost: Dictionary, strings: Array[int]) -> void:
	for string in strings:
		var own: Dictionary = Things.BUILDS[state.strings[string].what].cost
		for item in own:
			cost[item] = cost.get(item, 0) + own[item]


# What's wrong with a post's strings if it stood at spot instead, or "".
static func why_not_strings_follow(in_state: Dictionary, post: int, spot: Vector2) -> String:
	for id in Strings.on_hook(in_state, post):
		var string: Dictionary = in_state.strings[id]
		var other: Variant = string.to if Strings.is_same(string.from, post) else string.from
		var walls := [other] if typeof(other) == TYPE_VECTOR2I else []
		var why := Strings.why_not_span(in_state, spot, Strings.flat_of(in_state, other, spot), walls)
		if why != "":
			return why
	return ""


# A string of lights from one hook to another. See Strings.
func _hang(name: String, what: String, from: Variant, to: Variant) -> String:
	# Nothing new hangs from what's moving.
	if Shifts.is_moving(state, from) or Shifts.is_moving(state, to):
		return Shifting.MOVE_HERE
	if not Unlocks.is_open(state, what):
		return Unlocks.LOCKED
	var why := Strings.why_not(state, what, from, to)
	if why != "":
		return why
	var ends := Strings.flat_ends(state, {"from": from, "to": to})
	if _spots[name].distance_to(ends[1]) > BUILD_REACH + REACH_SLACK:
		return TOO_FAR
	if not can_afford(state, name, _spots[name], what):
		return NOT_ENOUGH
	_pay(name, Things.BUILDS[what].cost)
	var id: int = state.next_id
	change({"do": "string", "id": id, "string": {"what": what, "from": from, "to": to, "by": name}})
	change({"do": "hung", "by": name, "id": id})
	return ""


# Takes a string down on its own. What it cost comes back.
func _unhang(name: String, id: int) -> String:
	if not state.strings.has(id):
		return GONE
	var string: Dictionary = state.strings[id]
	if Shifts.is_moving(state, string.from) and Shifts.is_moving(state, string.to):
		return Shifting.CALL_OFF_FIRST
	if Strings.far_from(state, string, _spots[name]) > BUILD_REACH + REACH_SLACK:
		return TOO_FAR
	var cost: Dictionary = Things.BUILDS[string.what].cost.duplicate()
	var pockets := Pockets.new(self, name)
	if not pockets.give(cost):
		return no_room()
	change({"do": "string", "id": id, "string": null})
	pockets.keep()
	var middle: Vector2 = Strings.middle(state, string) if Strings.is_hook(state, string.from) and Strings.is_hook(state, string.to) else _spots[name]
	change({"do": "removed", "by": name, "cell": Vector2i(middle.floor()), "what": string.what, "turn": 0, "gives": cost})
	return ""


func _shift(name: String, from: int, to: int) -> String:
	var bar: Array = state.people[name].bar.duplicate(true)
	if from < 0 or to < 0 or from >= bar.size() or to >= bar.size():
		return NONSENSE
	Bag.shift(bar, from, to)
	set_person(name, {"bar": bar})
	return ""


# The stack in a slot of what someone carries, if it's what they saw there. Counts aren't checked, because gathering keeps
# topping stacks up.
static func _is_there(carry: Dictionary, list: String, slot: int, item: String) -> bool:
	return list in LISTS and slot >= 0 and slot < carry[list].size() and carry[list][slot] != null and carry[list][slot].item == item


# Swaps two slots, in the hotbar or backpack, or tops up the second if they'd stack.
func _carry_move(name: String, from_list: String, from: int, to_list: String, to: int, item: String) -> String:
	var carry := carried(name)
	if not _is_there(carry, from_list, from, item) or not to_list in LISTS or to < 0 or to >= carry[to_list].size():
		return NONSENSE
	var ends := {"bar": carry.bar.size(), "pack": Carry.room_in(carry)}
	var a: Array = carry[from_list]
	var b: Array = carry[to_list]
	if from_list == to_list and from == to:
		return ""
	var other: Variant = b[to]
	var like := Bag.stamp_of(a[from])
	var is_top_up := Bag.same_stack(other, item, like)
	# Slots past the backpack can only be emptied.
	if to >= ends[to_list] or from >= ends[from_list] and other != null and not is_top_up:
		return NONSENSE
	if is_top_up:
		var moved := mini(Bag.stack_of(item) - other.count, a[from].count)
		# Onto a full stack: nothing to do, so it goes back.
		if moved <= 0:
			return NONSENSE
		b[to] = Bag.with_more(other, moved, like)
		Bag.take_from(a, from, moved)
	else:
		b[to] = a[from]
		a[from] = other
	set_carried(name, carry)
	return ""


# Into the Off hand from the hotbar or backpack, or out again. Only a flashlight goes in, never over plates. Out, it's off.
func _off_hand_move(name: String, from_list: String, from: int, to_list: String, to: int, item: String) -> String:
	var person: Dictionary = state.people[name]
	var off: Variant = person.get("off_hand")
	var carry := carried(name)
	var ends := {"bar": carry.bar.size(), "pack": Carry.room_in(carry)}
	if from_list == "off" and to_list == "off":
		return ""
	if to_list == "off":
		if to != 0 or not _is_there(carry, from_list, from, item):
			return NONSENSE
		if not item in Things.OFF_HAND:
			return ONLY_FLASHLIGHT
		if not person.get("plates", []).is_empty():
			return HANDS_HAVE_PLATES
		var taken: Dictionary = carry[from_list][from]
		carry[from_list][from] = off
		set_carried(name, carry)
		set_person(name, {"off_hand": taken, "light_on": false})
		return ""
	if from != 0 or off == null or off.item != item or not to_list in LISTS or to < 0 or to >= ends[to_list]:
		return NONSENSE
	var other: Variant = carry[to_list][to]
	if other != null and not other.item in Things.OFF_HAND:
		return NO_ROOM_THERE
	carry[to_list][to] = off
	set_carried(name, carry)
	set_person(name, {"off_hand": other, "light_on": false})
	return ""


# H: the flashlight in my Off hand on or off.
func _light(name: String) -> String:
	var why := why_no_light(state.people[name])
	if why != "":
		return why
	set_person(name, {"light_on": not state.people[name].get("light_on", false)})
	return ""


# From the hotbar to the backpack, or back: onto stacks of the same thing, then empty slots. What doesn't
# fit stays.
func _carry_send(name: String, list: String, slot: int, item: String) -> String:
	var carry := carried(name)
	if not _is_there(carry, list, slot, item):
		return NONSENSE
	var many: int = carry[list][slot].count
	var moved := many - Carry.put_in(carry, "pack" if list == "bar" else "bar", item, many, Bag.stamp_of(carry[list][slot]))
	if moved == 0:
		return NO_ROOM_THERE
	Bag.take_from(carry[list], slot, moved)
	set_carried(name, carry)
	return ""


# Puts on a backpack from a slot, and the old one goes where it came from. What's inside stays, packed into the first
# slots if the new one's smaller.
func _wear_pack(name: String, list: String, slot: int, item: String) -> String:
	var carry := carried(name)
	if not item in Things.PACKS or not _is_there(carry, list, slot, item) or carry[list][slot].count != 1:
		return NONSENSE
	carry[list][slot] = {"item": carry.back, "count": 1}
	var size := Carry.slots_of(item)
	var pack: Array = carry.pack
	var filled := range(pack.size()).filter(func(i): return pack[i] != null)
	if filled.size() > size:
		return WONT_FIT
	if filled.is_empty() or filled.max() < size:
		pack = pack.slice(0, maxi(size, 0))
	else:
		pack = filled.map(func(i): return pack[i])
	while pack.size() < size:
		pack.append(null)
	set_person(name, {"bar": carry.bar, "pack": pack, "back": item})
	return ""


func _why_not_storage(name: String, id: int) -> String:
	if not state.builds.has(id) or not state.builds[id].has("slots") or state.builds[id].left > 0:
		return GONE
	return why_not_reach(name, state.builds[id])


# Whether this kind of storage is for this.
static func takes(what: String, item: String) -> bool:
	return Storing.holds(what).has(item)


# item is what was dragged, or "": a slot that's changed since says so, rather than moving something else.
func _store(name: String, id: int, slot: int, many: int, list := "bar", item := "") -> String:
	var why := _why_not_storage(name, id)
	if why != "":
		return why
	if not list in ["bar", "pack"]:
		return NONSENSE
	var carry := carried(name)
	var bar: Array = carry[list]
	if slot < 0 or slot >= bar.size() or bar[slot] == null or many < 1:
		return NONSENSE
	if item != "" and bar[slot].item != item:
		return GONE
	# The first bulky thing put in a stockpile nobody's chosen anything for makes it a stockpile for that.
	if state.builds[id].what == Things.BLANK_PILE:
		if not bar[slot].item in Things.BULKY:
			return NOT_BULKY
		set_build(id, {"what": Things.pile_for(bar[slot].item)})
	var build: Dictionary = state.builds[id]
	if not Storing.wants(build, bar[slot].item):
		return WONT_TAKE
	var slots: Array = build.slots.duplicate(true)
	if Bag.pour_like(bar, slot, slots, many) == 0:
		return FULL
	set_build(id, {"slots": slots})
	set_carried(name, carry)
	return ""


# drop is where a dragged stack was let go, and what it was: {to_list, to, item}. It goes in that slot if it's empty, and otherwise
# wherever there's room, as a click does.
func _fetch(name: String, id: int, slot: int, many: int, drop := {}) -> String:
	var why := _why_not_storage(name, id)
	if why != "":
		return why
	var there: Array = state.builds[id].slots
	# The first tools can't be put back or handed on, so nobody ends up with a friend's as well as their own. Nor with their hoe or
	# can, while the rest of theirs are still in there.
	var item: String = there[slot].item if slot >= 0 and slot < there.size() and there[slot] != null else ""
	if (item in Things.TOOLS or Things.is_a_tool(item) and Shack.has_tools(state.builds[id])) and Carry.has_tool(state.people[name], Things.kind_of(item)):
		return HAVE_ONE
	if drop.has("item") and (not drop.item is String or slot < 0 or slot >= there.size() or there[slot] == null or there[slot].item != drop.item):
		return GONE
	# Food comes out a plate at a time, into your hands.
	if state.builds[id].what in Kitchen.PLATES_FROM:
		var slots_now: Array = state.builds[id].slots
		if slot < 0 or slot >= slots_now.size() or slots_now[slot] == null:
			return GONE
		# Only dishes come out a plate at a time; anything else (rotten food, say) goes the ordinary way.
		if Dishes.is_dish(slots_now[slot].item):
			return kitchen.take_plate(name, id, slots_now[slot].item)
	var slots: Array = state.builds[id].slots.duplicate(true)
	# Two people taking from a stockpile at once shouldn't both ask for the same stack.
	if Things.is_stockpile(state.builds[id].what) and slot >= 0 and slot < slots.size() and slots[slot] == null:
		slot = slots.find_custom(func(one): return one != null)
	if slot < 0 or slot >= slots.size() or slots[slot] == null or many < 1:
		return GONE
	var bar := carried(name)
	if not _into_bag(slots, slot, bar, many, drop):
		return no_room()
	if Things.is_loose(state.builds[id].what):
		change({"do": "placed", "by": name, "id": id})
	set_build(id, {"slots": slots})
	set_carried(name, bar)
	return ""


# Out of a row and into what someone's carrying, both working copies: into the slot drop says if it's empty, and otherwise
# wherever there's room. Whether any went.
static func _into_bag(slots: Array, slot: int, bar: Dictionary, many: int, drop: Dictionary) -> bool:
	# A client can send anything, and comparing a number with a word is an error.
	var list: String = drop.to_list if drop.get("to_list") is String else ""
	var into: Array = bar[list] if list in ["bar", "pack"] else []
	var ends := Carry.room_in(bar) if list == "pack" else into.size()
	var to: int = drop.to if drop.get("to") is int else -1
	if to >= 0 and to < mini(ends, into.size()) and into[to] == null:
		var one := Bag.empty(1)
		Bag.pour(slots, slot, one, many)
		into[to] = one[0]
		return true
	return Carry.pour_like_in(slots, slot, bar, many) > 0


# Puts some of a stack down on the ground, as a pile of its own.
func _drop(name: String, cell: Vector2i, slot: int, many: int) -> String:
	var bar: Array = state.people[name].bar.duplicate(true)
	if slot < 0 or slot >= bar.size() or bar[slot] == null or many < 1:
		return NONSENSE
	if not takes("pile", bar[slot].item):
		return KEEP_TOOLS
	var why := why_not_here(state, "pile", cell, 0, [])
	if why == "":
		why = Shifts.why_not_put(state, {"what": "pile", "cell": cell, "turn": 0})
	if why == "":
		why = why_not_reach(name, {"what": "pile", "cell": cell, "turn": 0})
	if why != "":
		return why
	var slots := Bag.empty(1)
	Bag.pour(bar, slot, slots, many)
	var id: int = state.next_id
	change({"do": "build", "id": id, "build": {"what": "pile", "cell": cell, "turn": 0, "left": 0, "slots": slots}})
	set_person(name, {"bar": bar})
	change({"do": "placed", "by": name, "id": id})
	return ""


# Everything that goes in, or only the kinds that are in there already.
func _store_all(name: String, id: int, only_matching: bool, from_near := false) -> String:
	var why := _why_not_near_storage(name, id) if from_near else _why_not_storage(name, id)
	if why != "":
		return why
	var build: Dictionary = state.builds[id]
	if build.what == Things.BLANK_PILE:
		return CHOOSE_FIRST
	var carry := carried(name)
	var no_home := with_no_home(state, _spots[name], in_the_way(), carry, [id]) if only_matching and _spots.has(name) else {}
	var slots: Array = build.slots.duplicate(true)
	var found := false
	var refused := false
	var moved := 0
	for bar in [carry.bar, carry.pack]:
		var goes_in := range(bar.size()).filter(func(i): return bar[i] != null and puts_in(build, bar[i].item, only_matching, no_home))
		found = found or not goes_in.is_empty()
		refused = refused or range(bar.size()).any(func(i): return bar[i] != null and not stays_on_you(bar[i].item) and takes(build.what, bar[i].item) and not Storing.wants(build, bar[i].item))
		for i in goes_in:
			moved += Bag.pour(bar, i, slots, bar[i].count)
	if not found:
		if refused:
			return WONT_TAKE
		return NOTHING_MATCHES if only_matching and not Things.is_stockpile(build.what) else NOTHING_TO_STORE
	if moved == 0:
		return FULL
	set_build(id, {"slots": slots})
	set_carried(name, carry)
	return ""


# Whether this goes in, putting everything in or only what matches. What matches is what it already has, all of its own kind
# for a stockpile, and for something with no home (with_no_home), anything it's set up to take (Storing.is_set_for).
static func puts_in(build: Dictionary, item: String, only_matching: bool, no_home := {}) -> bool:
	return not stays_on_you(item) and Storing.wants(build, item) and (not only_matching or Things.is_stockpile(build.what) or Bag.count(build.slots, item) > 0
		or no_home.has(item) and Storing.is_set_for(build, item))


# What I'm carrying that no storage near spot already holds with room for more, nor a stockpile of its kind with room:
# {item: true}. Holding F puts it where it's set up to go instead. Storage in skip isn't counted as a home: holding F has
# just filled it, or it's the one being put into.
static func with_no_home(in_state: Dictionary, spot: Vector2, around: Obstacles, carry: Dictionary, skip := []) -> Dictionary:
	var out := {}
	for bar in [carry.bar, carry.pack]:
		for one in bar:
			if one != null:
				out[one.item] = true
	for id in in_state.builds:
		if out.is_empty():
			break
		var build: Dictionary = in_state.builds[id]
		if id in skip or not is_near_storage(spot, build, around):
			continue
		for item in out.keys():
			if (Bag.count(build.slots, item) > 0 or Things.is_stockpile(build.what) and Storing.wants(build, item)) and Bag.room_for(build.slots, item) > 0:
				out.erase(item)
	return out


# What putting in what matches would leave someone carrying, or {} if none of it would go in. no_home is with_no_home's.
static func after_putting_in(carry: Dictionary, build: Dictionary, no_home := {}) -> Dictionary:
	var out := Carry.copy(carry)
	var slots: Array = build.slots.duplicate(true)
	var moved := 0
	for bar in [out.bar, out.pack]:
		for i in bar.size():
			if bar[i] != null and puts_in(build, bar[i].item, true, no_home):
				moved += Bag.pour(bar, i, slots, bar[i].count)
	return out if moved > 0 else {}


# Storage that holding F can carry on to from here: finished, not a pallet or a pile, close, and not through a wall.
static func is_near_storage(spot: Vector2, build: Dictionary, around: Obstacles, slack := 0.0) -> bool:
	return build.has("slots") and build.get("left", 0) <= 0 and not Things.is_loose(build.what) and Plot.far_from(spot, Plot.area(build)) <= NEAR_STORAGE + slack and is_clear_to_build(spot, build, around)


func _why_not_near_storage(name: String, id: int) -> String:
	if not state.builds.has(id) or not state.builds[id].has("slots") or state.builds[id].left > 0:
		return GONE
	return "" if is_near_storage(_spots[name], state.builds[id], in_the_way(), REACH_SLACK) else TOO_FAR


# What "Put everything in" and the overnight tidy-up leave with someone: what they're working with, their water bottle, and backpacks.
static func stays_on_you(item: String) -> bool:
	return Things.is_a_tool(item) or item == Things.BOTTLE or item in Things.PACKS


# What the morning card offers for what's nearly out: more from Kerr's, or nothing more said of those dishes this season. Worked out again here, so
# two of us pressing it only order the once: it's for whichever of those dishes are still short, and only for the goods the card showed.
func _nearly_out(name: String, dishes: Array, does: String, goods: Dictionary) -> String:
	if not does in [RunningLow.ORDER, RunningLow.LEAVE] or dishes.is_empty():
		return NONSENSE
	var low := RunningLow.find(state, dishes)
	if low.is_empty():
		return RunningLow.SORTED
	if does == RunningLow.ORDER:
		if low.goods.is_empty() or low.goods != goods:
			return RunningLow.CHANGED
		return orders.order(name, RunningLow.FROM, low.goods, Pages.STANDARD)
	change({"do": "leave_out", "dishes": low.dishes})
	return ""


# What a till sells. Anyone, from anywhere.
func _till_sells(name: String, id: int, what: String, is_on: bool) -> String:
	if not state.builds.has(id) or state.builds[id].left > 0 or not Tills.is_till(state, state.builds[id]):
		return GONE
	if not Tills.can_list(state.builds[id].what, what):
		return Tills.NOT_SOLD_THERE
	if is_on and Things.ITEMS.has(what) and not Discovered.knows(state, what):
		return Discovered.NOT_YET
	_note_till_edit(name, id)
	set_build(id, {"till": Tills.set_on(Tills.list_of(state, id), what, is_on)})
	return ""


func _till_open(name: String, id: int, is_open: bool) -> String:
	if not state.builds.has(id) or state.builds[id].left > 0 or not Tills.is_till(state, state.builds[id]):
		return GONE
	if Tills.is_box(state.builds[id]):
		return NONSENSE
	_note_till_edit(name, id)
	set_build(id, {"till": Tills.list_of(state, id).merged({"is_open": is_open}, true)})
	return ""


# Whether a counter or bell takes orders only. Anyone, from anywhere.
func _till_orders(name: String, id: int, takes_orders: bool) -> String:
	if not state.builds.has(id) or state.builds[id].left > 0 or not Tills.is_till(state, state.builds[id]):
		return GONE
	if Tills.is_box(state.builds[id]):
		return NONSENSE
	_note_till_edit(name, id)
	set_build(id, {"till": Tills.list_of(state, id).merged({"takes_orders": takes_orders}, true)})
	return ""


# What a till's called. Nothing typed, or its own number, takes its name off. Anyone, from anywhere.
func _till_name(name: String, id: int, typed: String) -> String:
	if not state.builds.has(id) or state.builds[id].left > 0 or not Tills.is_till(state, state.builds[id]):
		return GONE
	var called := Looks.tidy(typed, Tills.NAME_LETTERS)
	if called == Tills.numbered(state, id):
		called = ""
	if called == Tills.given_name(state.builds[id]):
		return ""
	var was := Tills.name_of(state, id)
	set_build(id, {"called": called})
	change({"do": "till_named", "by": name, "id": id, "from": was, "to": Tills.name_of(state, id)})
	return ""


# Before someone's first change to a till since their last till_news: its list as it was.
func _note_till_edit(name: String, id: int) -> void:
	var edits: Dictionary = _till_edits.get_or_add(name, {})
	if not edits.has(id):
		edits[id] = Tills.list_of(state, id).duplicate(true)


# The lines everyone else sees once someone's closed Y: one per finished till in a zone that they really changed there,
# as the host saw it, and whose list isn't back as it was. Ids for tills they never touched are ignored. Their record
# starts again.
func _till_news(name: String, ids: Array) -> String:
	if ids.size() > TILL_NEWS_MOST or not ids.all(func(id): return id is int):
		return NONSENSE
	var edits: Dictionary = _till_edits.get(name, {})
	_till_edits.erase(name)
	var told := {}
	for id: int in ids:
		var build: Dictionary = state.builds.get(id, {})
		var zone := Zones.zone_of(state, id)
		if told.has(id) or not edits.has(id) or build.is_empty() or not Zones.is_shop(state, build) or zone == 0:
			continue
		if Tills.list_of(state, id) == edits[id]:
			continue
		told[id] = true
		change({"do": "till_changed", "by": name, "id": id, "zone": zone, "name": state.zones[zone].name, "what": build.what, "called": Tills.given_name(build)})
	return ""


func _empty_box(name: String, id: int) -> String:
	if not state.builds.has(id) or not Tills.has_money(state.builds[id]) or state.builds[id].left > 0:
		return GONE
	var off := why_not_reach(name, state.builds[id])
	if off != "":
		return off
	var build: Dictionary = state.builds[id]
	var coins: int = build.get("coins", 0)
	if coins <= 0 and build.get("notes", []).is_empty():
		return EMPTY_BOX
	change({"do": "emptied", "by": name, "id": id, "what": build.what, "money": coins, "notes": build.get("notes", [])})
	set_build(id, {"coins": 0, "notes": []})
	if coins > 0:
		change({"do": "money", "money": state.money + coins})
	return ""


func _why_not_bin(name: String, id: int) -> String:
	if not state.builds.has(id) or state.builds[id].left > 0:
		return GONE
	if state.builds[id].what != Bin.WHAT:
		return NONSENSE
	return why_not_reach(name, state.builds[id])


# Whether someone has anything rotten or burnt on them, or a hot plate gone cold in their hands, for the bin.
static func has_waste(person: Dictionary) -> bool:
	return Ages.rotten_in(Carry.everything(person)) > 0 or not _cold_plates_gone(person).is_empty()


# Everything rotten or burnt they carry, and hot plates gone cold in their hands, into a wheelie bin they can reach.
func throw_in_bin(name: String, id: int) -> String:
	var off := _why_not_bin(name, id)
	if off != "":
		return off
	var carry := Carry.copy(state.people[name])
	var waste := {}
	for item: String in [Ages.ROTTEN, Ages.BURNT]:
		waste[item] = Carry.take(carry, item, Carry.count(carry, item))
	var has_some: bool = waste.values().max() > 0
	var hands := _cold_plates_gone(state.people[name])
	if not has_some and hands.is_empty():
		return NOTHING_ROTTEN
	if has_some:
		set_carried(name, carry)
	if not hands.is_empty():
		var gone := {}
		for dish: String in Plates.dishes(state.people[name]):
			gone[dish] = gone.get(dish, 0) + 1
		for dish: String in Plates.dishes(hands):
			gone[dish] -= 1
		waste[Ages.ROTTEN] += gone.values().reduce(func(sum, many): return sum + many, 0)
		set_person(name, hands)
		costs.wasted(gone)
	throw_away(id, waste)
	return ""


# Anything in someone's hotbar or backpack into a bin, till it's full. Asking first about what's dear is up to the one
# throwing it: it's all there to take out again till the end of the day. item is what they meant, so a slot that's changed
# since loses nothing.
func _bin_put(name: String, id: int, slot: int, many: int, list: String, item: String) -> String:
	var off := _why_not_bin(name, id)
	if off != "":
		return off
	var carry := carried(name)
	if not list in ["bar", "pack"] or many < 1:
		return NONSENSE
	if not _is_there(carry, list, slot, item):
		return GONE
	if Ages.is_waste(item):
		var gone := mini(many, carry[list][slot].count)
		Bag.take_from(carry[list], slot, gone)
		set_carried(name, carry)
		throw_away(id, {item: gone})
		return ""
	var rubbish := Bin.rubbish(state.builds[id])
	if Bag.pour_like(carry[list], slot, rubbish, many) == 0:
		return BIN_FULL
	set_build(id, {"rubbish": rubbish})
	set_carried(name, carry)
	return ""


# Something back out of a bin. drop is as in _fetch.
func _bin_take(name: String, id: int, slot: int, many: int, item: String, drop: Dictionary) -> String:
	var off := _why_not_bin(name, id)
	if off != "":
		return off
	var rubbish := Bin.rubbish(state.builds[id])
	if many < 1 or slot < 0 or slot >= rubbish.size() or rubbish[slot] == null or rubbish[slot].item != item:
		return GONE
	var had := Bag.count(rubbish, item)
	var carry := carried(name)
	if not _into_bag(rubbish, slot, carry, many, drop):
		return no_room()
	# So throwing the same rotten food out over and over only counts once.
	if Ages.is_waste(item):
		today.thrown_out = maxi(today.thrown_out - (had - Bag.count(rubbish, item)), 0)
	set_build(id, {"rubbish": rubbish})
	set_carried(name, carry)
	return ""


# The plates in someone's hands into a bin. A cold dish comes out again as it would from a crate, and a hot one's rotten food.
func _bin_plates(name: String, id: int) -> String:
	var off := _why_not_bin(name, id)
	if off != "":
		return off
	var person: Dictionary = state.people[name]
	var plates: Array = person.get("plates", [])
	if plates.is_empty():
		return NO_PLATES
	var rubbish := Bin.rubbish(state.builds[id])
	var hot := 0
	var gone := {}
	for plate: Dictionary in plates:
		if Dishes.is_hot(plate.dish):
			hot += 1
			gone[plate.dish] = gone.get(plate.dish, 0) + 1
			continue
		if Bag.put(rubbish, plate.dish, 1, Plates.like(plate)) > 0:
			return BIN_FULL
	set_build(id, {"rubbish": rubbish})
	set_person(name, {"plates": []})
	if hot > 0:
		costs.wasted(gone)
		throw_away(id, {Ages.ROTTEN: hot})
	return ""


# Every bin, at the end of the day.
func _empty_bins() -> void:
	var without := Bin.without_tools(state.people)
	var gone := {}
	for id: int in state.builds.keys():
		var build: Dictionary = state.builds[id]
		if build.what == Bin.WHAT and not build.get("rubbish", []).is_empty():
			for slot: Variant in build.rubbish:
				if slot != null and Books.is_food(slot.item):
					gone[slot.item] = gone.get(slot.item, 0) + slot.count
			set_build(id, {"rubbish": Bin.after_emptying(build, without)})
	# Till now, good food could be taken out again.
	costs.wasted(gone)


# Someone's hands with every hot plate gone cold taken away: {plates} for set_person, or {} when there's none.
static func _cold_plates_gone(person: Dictionary) -> Dictionary:
	var plates: Array = person.get("plates", [])
	var kept := plates.filter(func(plate): return not Dishes.is_hot(plate.dish) or Hot.plate_is_hot(plate))
	return {} if kept.size() == plates.size() else {"plates": kept}


# Whether a finished wheelie bin is close enough to this storage to throw its rotten food into. "" if so. The client asks
# this too, to show the button, and the host checks it again.
static func why_no_bin(on: Dictionary, build: Dictionary) -> String:
	return "" if bin_near(on, build) != 0 else NO_BIN


# The closest finished wheelie bin to some storage, near enough to throw its rotten food into, or 0.
static func bin_near(on: Dictionary, build: Dictionary) -> int:
	var from := Plot.middle_of(build)
	var best := 0
	var least := BIN_REACH
	for id: int in on.builds:
		var other: Dictionary = on.builds[id]
		if other.what != Bin.WHAT or other.left > 0:
			continue
		var far := from.distance_to(Plot.middle_of(other))
		if far <= least and (best == 0 or far < least):
			best = id
			least = far
	return best


# All the rotten and burnt food in some storage, and a hotbox's dried-out food, to a bin near it.
func throw_out(name: String, id: int) -> String:
	if not state.builds.has(id) or state.builds[id].left > 0:
		return GONE
	if not state.builds[id].has("slots") or Things.is_loose(state.builds[id].what):
		return NONSENSE
	var off := why_not_reach(name, state.builds[id])
	if off != "":
		return off
	off = why_no_bin(state, state.builds[id])
	if off != "":
		return off
	var slots: Array = state.builds[id].slots.duplicate(true)
	var waste := {}
	var dried := {}
	for item: String in [Ages.ROTTEN, Ages.BURNT]:
		waste[item] = Bag.take(slots, item, Bag.count(slots, item))
	if Hot.dried_in(state.builds[id]) > 0:
		for i in slots.size():
			if slots[i] != null and Dishes.is_hot(slots[i].item) and not Hot.slot_is_hot(slots[i]):
				waste[Ages.ROTTEN] += slots[i].count
				dried[slots[i].item] = dried.get(slots[i].item, 0) + slots[i].count
				slots[i] = null
	if waste.values().max() <= 0:
		return NOTHING_ROTTEN_IN
	set_build(id, {"slots": slots})
	costs.wasted(dried)
	throw_away(bin_near(state, state.builds[id]), waste)
	return ""


# Rotten or burnt food, {item: many}, gone in a bin, by hand or by staff: counted for the morning. A full bin still takes it,
# and what there's no room to show is gone.
func throw_away(bin: int, waste: Dictionary) -> void:
	var rubbish := Bin.rubbish(state.builds[bin])
	for item: String in waste:
		Bag.put(rubbish, item, waste[item])
		today.thrown_out += waste[item]
	set_build(bin, {"rubbish": rubbish})


# Only a seat: storage sells or not by its zone.
func _make_private(name: String, id: int, is_private: bool) -> String:
	if not state.builds.has(id) or state.builds[id].left > 0:
		return GONE
	if not Things.BUILDS[state.builds[id].what].has("seats"):
		return NONSENSE
	var off := why_not_reach(name, state.builds[id])
	if off != "":
		return off
	if is_private and traffic.shoppers.any(func(one): return one.get("chatting", "") != "" and one.get("seat", {}).get("id", 0) == id):
		return RestTalk.TALKING
	set_build(id, {"is_private": is_private})
	return ""


# The whole place, from anywhere. Drivers who are already walking over still get what they came for.
func _open_up(name: String, is_closed: bool) -> String:
	if is_closed != state.is_closed:
		change({"do": "shop", "by": name, "is_closed": is_closed})
	return ""


# Something for sale up on the road sign, or off it. Anyone, from anywhere. Up already, it stays, and so does the name of
# whoever put it up.
func _promote(name: String, what: String, is_on: bool) -> String:
	if not Promotion.can_promote(what):
		return NONSENSE
	var list: Array = state.promotes.duplicate()
	var by: Dictionary = state.promoted_by.duplicate()
	if list.has(what) == is_on:
		return ""
	if is_on:
		if not what in Promotion.promotable(state):
			return Promotion.NOT_SOLD
		if list.size() >= Promotion.MOST:
			return Promotion.ROOM_FOR_THREE
		list.append(what)
		by[what] = name
	else:
		list.erase(what)
		by.erase(what)
	change({"do": "promotes", "list": list, "by": by})
	return ""


# How the road sign's name is painted (SignLettering). Anyone, from anywhere.
func _sign_letters(style: String) -> String:
	if not SignLettering.is_one(style):
		return NONSENSE
	if SignLettering.of(state) != style:
		change({"do": "sign_letters", "style": style})
	return ""


# What a menu board shows, "" for nothing: one of the meals its till sells. Anyone, from anywhere.
func _board_meal(id: int, meal: String) -> String:
	if state.builds.get(id, {}).get("what", "") != "menu_board" or state.builds[id].left > 0:
		return GONE
	if meal != "":
		if not Promotion.can_show(meal):
			return NONSENSE
		var till := Promotion.till_of(state, id)
		if till == 0:
			return Promotion.NO_TILL
		if not meal in Promotion.meals_at(state, till):
			return Promotion.NOT_ON_LIST
	set_build(id, {"meal": meal})
	return ""


# Menu boards when a save's opened: anything that's no meal is taken off. The first time, each board from when they did nothing
# (or set a counter's menu, before that) starts on the first thing its till sells. Boards put up since start blank.
func _mend_boards() -> void:
	for build in state.builds.values():
		if build.get("what") == "menu_board" and build.has("meal") and not (build.meal is String and (build.meal == "" or Promotion.can_show(build.meal))):
			build.erase("meal")
	if state.get("board_meals") == true:
		return
	for board: Dictionary in Promotion.boards(state):
		var meals := Promotion.meals_at(state, board.till)
		state.builds[board.id].meal = "" if meals.is_empty() else meals[0]
	for build in state.builds.values():
		if build.get("what") == "menu_board":
			build.erase("menu")
			build.erase("is_open")
	state.board_meals = true


# How many of a good drivers leave for us, the same in every zone. From anywhere.
func _keep(item: String, many: int) -> String:
	if not Things.IS_GOOD.has(item) or many < 0 or many > MOST_KEPT:
		return NONSENSE
	change({"do": "keep", "item": item, "many": many})
	return ""


func why_not_reach(name: String, build: Dictionary) -> String:
	var why := why_not_touch(name, build)
	return FROM_FRONT if why == "" and not Plot.is_at_side(_spots[name], build, REACH_SLACK) else why


# Someone at the mailbox opens the paper, so its "!" goes for them and nobody else.
func _read_paper(name: String) -> String:
	var id := Mailbox.id_in(state)
	if id == 0:
		return NONSENSE
	var why := why_not_reach(name, state.builds[id])
	if why == "" and not state.paper.page.is_empty():
		set_person(name, {"paper": Paper.read(state, state.people[name].get("paper", {}))})
	return why


# The same for building it, which any side will do for.
func why_not_touch(name: String, build: Dictionary) -> String:
	if Plot.far_from(_spots[name], Plot.area(build)) > REACH + REACH_SLACK:
		return TOO_FAR
	return "" if is_clear_to_build(_spots[name], build, in_the_way()) else BEHIND_WALL


# A radio on a window ledge sits in the wall, so it's reached from either side of it.
static func is_clear_to_build(spot: Vector2, build: Dictionary, around: Obstacles) -> bool:
	if build.has("ledge"):
		return Edges.is_clear(spot, build.at, around.edges)
	return is_clear_to(spot, Plot.area(build), around)


# Whether someone can get their hands on this without going through a wall: the nearest part of it, or its middle.
static func is_clear_to(spot: Vector2, rect: Rect2i, around: Obstacles) -> bool:
	var inside := Rect2(rect).grow(-0.2)
	return [spot.clamp(inside.position, inside.end), Plot.middle(rect)].any(func(to): return Edges.is_clear(spot, to, around.edges))


# Who may park in a bay. Anyone who's here can change it, from the bay's panel.
func set_parking(name: String, id: int, parks: String) -> String:
	if not state.builds.has(id) or not Parking.is_bay(state.builds[id].what) or not parks in Parking.SETTINGS:
		return NONSENSE
	if parks == "big_rigs" and state.builds[id].what != "long_bay":
		return Parking.LONG_ONLY
	set_build(id, {"parks": parks})
	change({"do": "parking", "by": name, "id": id})
	return ""


# Marks a stretch of the roadside No parking, or clears it. Anyone who's here can, from the phone.
func set_no_parking(name: String, from: int, to: int, is_on: bool) -> String:
	if from < 0 or to < 0 or from >= Plot.SIZE.x or to >= Plot.SIZE.x:
		return NONSENSE
	change({"do": "no_parking", "by": name, "from": mini(from, to), "to": maxi(from, to), "is_on": is_on})
	return ""


# Makes the line where a road meets the highway a Stop, or a Give way again. at is any column of that way in.
func set_stop_line(name: String, at: int, is_on: bool) -> String:
	var map := LaneMap.of(state)
	var opening := map.opening_at(at)
	if opening.is_empty() or not map.joins(opening):
		return GONE
	if Plot.far_from(spot_of(name), LaneMap.mouth_at(opening)) > REACH + REACH_SLACK:
		return TOO_FAR
	if map.is_stop(opening, state.stop_lines) != is_on:
		change({"do": "stop_lines", "columns": map.with_stop(opening, is_on, state.stop_lines)})
	return ""


# One tag or item switched on or off for each of these that can be set up. A bad tag or item changes nothing.
func _set_takes(name: String, ids: Array, tag: String, item: String, is_on: bool) -> String:
	if (tag == "") == (item == "") or (tag != "" and not tag in Storing.TAGS) or (item != "" and not Things.ITEMS.has(item)):
		return NONSENSE
	for id in ids:
		if state.builds.has(id) and Storing.can_set(state.builds[id].what):
			_write_takes(name, id, Storing.toggled(state.builds[id], tag, item, is_on))
	return ""


# A setup copied from somewhere else, or null to open them to Anything. Each keeps to what it can take, and any that can
# take none of it is left as it is.
func _paste_takes(name: String, ids: Array, takes: Variant) -> String:
	if not Storing.is_sound(takes):
		return NONSENSE
	for id in ids:
		if state.builds.has(id) and Storing.can_set(state.builds[id].what):
			var kept: Variant = Storing.cleaned(takes, state.builds[id].what)
			if takes == null or kept != null:
				_write_takes(name, id, kept)
	return ""


# What goes in a stockpile, built, half built or only planned: one of Things.BULKY, or "" for nothing chosen. Anyone, from
# anywhere, and the last to choose has it. Only while it's empty, so what's in it never has to go anywhere.
func _stockpile_for(id: int, item: String) -> String:
	if item != "" and not item in Things.BULKY:
		return NONSENSE
	var is_plan: bool = state.wanted.has(id)
	if not is_plan and not state.builds.has(id):
		return GONE
	var build: Dictionary = state.wanted[id] if is_plan else state.builds[id]
	if not Things.is_stockpile(build.what):
		return NONSENSE
	var what := Things.pile_for(item)
	if what == build.what:
		return ""
	if item != "" and not Discovered.knows(state, item):
		return Discovered.NOT_YET
	if is_plan:
		change({"do": "wanted", "id": id, "want": build.merged({"what": what}, true)})
		return ""
	var why := why_not_choose(build)
	if why == "":
		set_build(id, {"what": what})
	return why


# Why what goes in a stockpile can't be changed, or "".
static func why_not_choose(build: Dictionary) -> String:
	var many := Bag.count(build.get("slots", []), Things.piled_in(build.what))
	return "" if many == 0 else "It has %s in it. Empty it to change what goes in it." % Things.some(Things.piled_in(build.what), many)


# Sets the setup, with whoever set it, if it's different from what's there.
func _write_takes(name: String, id: int, takes: Variant) -> void:
	var build: Dictionary = state.builds[id]
	var now: Variant = build.get("takes")
	if now != null:
		now = {"tags": now.tags, "items": now.items}
	if takes == now:
		return
	if takes == null:
		# set_build merges, so it can't erase the key.
		var rest := build.duplicate(true)
		rest.erase("takes")
		change({"do": "build", "id": id, "build": rest})
	else:
		set_build(id, {"takes": {"tags": takes.tags, "items": takes.items, "by": name}})


func set_build(id: int, fields: Dictionary) -> void:
	var build: Dictionary = state.builds[id].merged(fields, true)
	var is_gone := Things.is_loose(build.what) and Bag.is_empty(build.slots)
	change({"do": "build", "id": id, "build": null if is_gone else build})


# What's for sale: {item: [shop storage holding it]}, over every zone. Only goods an open till there sells, and only while
# the zone's shop storage has more than what's kept and what drivers are already carrying to a till there (carried:
# {zone: {item: many}}). Each zone's storage comes nearest its first till first, zones lowest first. Nothing while we're
# closed.
static func on_offer(in_state: Dictionary, carried := {}) -> Dictionary:
	if in_state.get("is_closed", false):
		return {}
	var out := {}
	var zones: Array = Zones.index(in_state).keys()
	zones.sort()
	for zone: int in zones:
		var tills := Tills.in_zone(in_state, zone)
		# {item: true}, in the order the tills list them.
		var items := {}
		for id in tills.filter(func(till): return Tills.is_open(in_state, till)):
			for item in Tills.sells(in_state, id):
				if Things.IS_GOOD.has(item):
					items[item] = true
		if items.is_empty():
			continue
		var shelves := Tills.shop_storage(in_state, zone, Plot.middle_of(in_state.builds[tills[0]]))
		var gone: Dictionary = carried.get(zone, {})
		var held := Tills.stock(in_state, zone)
		for item in items:
			if held.get(item, 0) - in_state.keeps.get(item, 0) - gone.get(item, 0) > 0:
				out.get_or_add(item, []).append_array(shelves.filter(func(id): return Bag.count(in_state.builds[id].slots, item) > 0))
	return out


# How many of this can go out of this storage and still leave what's kept and what drivers are already carrying in its
# zone (carried: {zone: {item: many}}). None from storage that isn't shop storage, or is in the back store.
static func can_spare(in_state: Dictionary, item: String, id: int, carried := {}) -> int:
	if not in_state.builds.has(id):
		return 0
	var build: Dictionary = in_state.builds[id]
	var zone := Zones.zone_of(in_state, id)
	if zone == 0 or not Tills.is_shop_storage(build):
		return 0
	var here := Bag.count(build.slots, item)
	return clampi(mini(here, Tills.stock_in(in_state, zone, item) - in_state.keeps.get(item, 0) - carried.get(zone, {}).get(item, 0)), 0, here)


# Someone off the road takes up to this many and pays. Gives how many they got. Only from shop storage in a zone with an
# open till selling it, which may have changed while they walked over: the back store and stockpiles never sell.
func sell(item: String, many: int, id: int, at: Vector2) -> int:
	if not state.builds.has(id) or not Tills.is_shop_storage(state.builds[id]) or not Zones.sells(state, Zones.zone_of(state, id), item):
		return 0
	var slots: Array = state.builds[id].slots.duplicate(true)
	var took := []
	var got := Bag.take(slots, item, mini(many, can_spare(state, item, id)), took)
	if got == 0:
		return 0
	var paid: int = got * Things.ITEMS[item].price + Ages.home_count(took) * Ages.HOME_TIP
	set_build(id, {"slots": slots})
	change({"do": "money", "money": state.money + paid})
	change({"do": "sale", "item": item, "many": got, "paid": paid, "at": at})
	_count_sale(item, got, paid)
	return got


# Served goods at a counter or bell: up to this many, from the till's zone's shop storage nearest it, paid in full into
# the wallet. Gives how many.
# is_extra is for more in the same customer's basket, so they're counted once (Unlocks). who is the customer, for Thanks.
func sell_goods(item: String, many: int, till: int, by: String, is_extra := false, who := 0) -> int:
	if not state.builds.has(till):
		return 0
	var at := Plot.middle_of(state.builds[till])
	var took := []
	var got := _take_goods(item, many, Zones.zone_of(state, till), at, took, who)
	if got == 0:
		return 0
	var tip := learning.tip_for(who, item, took)
	var paid: int = got * Things.ITEMS[item].price + Ages.home_count(took) * Ages.HOME_TIP + tip
	change({"do": "money", "money": state.money + paid})
	change({"do": "sale", "item": item, "many": got, "paid": paid, "at": at, "by": by}.merged({"extra": true} if is_extra else {}).merged({"tip": tip} if tip > 0 else {}))
	_count_sale(item, got, paid)
	thanks.sold(who, item, took, [by])
	return got


# Someone pays at an honesty box for up to this many, with share of the price (rounded down). The goods leave the zone's
# shop storage nearest the box now, and the cash goes into the box, not the wallet: the wallet gets it when the box is
# emptied. Today's takings count it now. Gives how many. is_extra and who are as for sell_goods.
func box_sale(item: String, many: int, box: int, share: float, is_extra := false, who := 0) -> int:
	if not state.builds.has(box) or not Tills.is_box(state.builds[box]):
		return 0
	var at := Plot.middle_of(state.builds[box])
	var took := []
	var got := _take_goods(item, many, Zones.zone_of(state, box), at, took, who)
	if got == 0:
		return 0
	# A tip for what's made here goes in the box too, as honestly as the rest.
	var paid := floori((got * Things.ITEMS[item].price + Ages.home_count(took) * Ages.HOME_TIP + learning.tip_for(who, item, took)) * share)
	set_build(box, {"coins": state.builds[box].get("coins", 0) + paid})
	change({"do": "sale", "item": item, "many": got, "paid": paid, "at": at, "in_box": true}.merged({"extra": true} if is_extra else {}))
	_count_sale(item, got, paid)
	thanks.sold(who, item, took, [])
	return got


# Takes up to many from the zone's shop storage, nearest first, leaving what's kept. Gives how many.
# records gets a Bag.take record for each lot taken. Of what's as fresh, friends' goods take turns, or go by who it's for
# (Thanks.first_of).
func _take_goods(item: String, many: int, zone: int, near: Vector2, records := [], who := 0) -> int:
	var got := 0
	for id in Tills.shop_storage(state, zone, near):
		if got >= many:
			break
		var slots: Array = state.builds[id].slots.duplicate(true)
		var took := Bag.take_fairly(slots, item, mini(many - got, can_spare(state, item, id)), records, thanks.first_of.bind(item, who))
		if took > 0:
			set_build(id, {"slots": slots})
			got += took
	return got


# Today's tallies for the deeds that a sale shows: every sale is a customer served.
func _count_deeds(sale: Dictionary) -> void:
	var paid: int = sale.get("paid", 0)
	if not sale.get("extra", false):
		today.served = today.get("served", 0) + 1
	if sale.get("in_box", false):
		today.took_box = today.get("took_box", 0) + paid
	if not sale.has("by"):
		today.took_self = today.get("took_self", 0) + paid
	if Rest.is_night(state.hour):
		today.dusk = 1


func _count_sale(item: String, many: int, paid: int) -> void:
	var line: Dictionary = today.sold.get_or_add(item, {"many": 0, "paid": 0})
	line.many += many
	line.paid += paid


# Paying the town, for Wal's fares and the town's shops: from the shared money, never below nothing, and counted in today's
# town, not in what orders cost.
# kind is what it was for, in Books.
func pay_town(amount: int, kind := Books.FARES) -> void:
	amount = clampi(amount, 0, state.money)
	today.town = today.get("town", 0) + amount
	change({"do": "money", "money": state.money - amount, "spent": {kind: amount}})


# What's in the honesty and donation boxes goes into the wallet at the end of the day; the notes stay. Gives how much.
func _sweep_boxes() -> int:
	var swept := 0
	for id in state.builds.keys():
		var coins: int = state.builds[id].get("coins", 0)
		if Tills.has_money(state.builds[id]) and coins > 0:
			set_build(id, {"coins": 0})
			swept += coins
	if swept > 0:
		change({"do": "money", "money": state.money + swept})
	return swept


# Time.

func tick(seconds: float) -> void:
	_time += seconds
	# The day hasn't started yet: the clock, traffic and everything else wait at dawn.
	if connected().is_empty() or state.get("awaits_start", false):
		return
	# Nor does it go on while someone's being found, apart from the cars and cabs on the road.
	if Finding.is_on(state):
		traffic.step(seconds)
		taxi.step(seconds)
		if finding.step(seconds):
			end_day()
		return
	var later: float = state.hour + seconds / Day.SECONDS_AN_HOUR * (FAST_FORWARD if is_fast_forward(state) else HURRY if is_hurrying(state) else 1.0)
	later = minf(later, maxf(Day.PASS_OUT, state.hour))
	# Never past when someone wants waking.
	for name in connected():
		var wake := wake_of(state.people[name])
		if wake > 0.0:
			later = minf(later, maxf(wake, state.hour))
	resting.step(seconds, later)
	state.hour = later
	_wake_up()
	# Real seconds, whatever the night is doing: oil doesn't hurry.
	state.cook_clock = state.get("cook_clock", 0.0) + seconds
	# The host reads it straight off the state, so it never runs a counter of its own.
	Ages.cook_now = state.cook_clock
	_until_clock -= seconds
	if _until_clock <= 0.0:
		_until_clock = CLOCK_SECONDS
		change({"do": "clock", "hour": state.hour, "cook": state.cook_clock})
	orders.step(seconds)
	var players := {}
	for name in people_here():
		if _spots.has(name):
			players[name] = _spots[name]
	crowd.players_at(players)
	watering.step()
	traffic.step(seconds)
	kitchen.step(seconds)
	_check_hands()
	ageing.step(seconds)
	idlers.step(seconds)
	staff.step(seconds)
	var in_arms := staff.in_arms()
	if in_arms != state.get("in_arms", {}):
		change({"do": "in_arms", "items": in_arms})
	farmer.step(seconds)
	passerby.step(seconds)
	nadine.step(seconds)
	voices.step(seconds)
	service.step(seconds)
	phone.step(seconds)
	taxi.step(seconds)
	digging.step(seconds)
	fading.step(seconds)
	rescue.step(seconds)
	larks.step(seconds)
	making.step(seconds)
	tutorial.step(seconds)
	progress.step(seconds)
	# An early night still has the rest of the day to get through, going by fast, so days can't be skipped for free.
	var is_night: bool = state.hour >= Day.CAN_SLEEP_FROM
	_asleep_for = _asleep_for + seconds if is_night and connected().all(func(name): return state.people[name].asleep) else 0.0
	if state.hour >= Day.PASS_OUT and finding.starts():
		return
	if state.hour >= Day.PASS_OUT or _asleep_for >= NIGHT_SECONDS:
		end_day()


# When someone who's asleep wants to wake up today, or 0 for in the morning, or if they're up.
static func wake_of(person: Dictionary) -> float:
	return person.get("wake", 0.0) if person.asleep else 0.0


# Whoever wanted to be up by now gets up, and everyone's clock is right as they do.
func _wake_up() -> void:
	for name in connected():
		var wake := wake_of(state.people[name])
		if wake > 0.0 and state.hour >= wake:
			set_person(name, {"asleep": false, "bed": 0, "seat": {}, "wake": 0.0})
			change({"do": "woke", "name": name, "hour": state.hour})
			_until_clock = 0.0


# Whether everyone here went to bed before the evening, so the rest of the day is going by fast.
static func is_fast_forward(in_state: Dictionary) -> bool:
	var here: Array = in_state.people.values().filter(func(person): return person.here)
	return in_state.hour < Day.CAN_SLEEP_FROM and not here.is_empty() and here.all(func(person): return person.asleep)


# Everyone up and away from the stop, wherever they are.
static func still_out(in_state: Dictionary) -> Array:
	return in_state.people.keys().filter(func(name): return in_state.people[name].here and not in_state.people[name].asleep and where_of(in_state, name) != Town.STOP)


# Whether the night's going by faster, because at least half of everyone here is asleep. Before the evening it takes all of
# them, so one early night doesn't cut short anyone else's day. Never while anyone's up and out in town, at the mine or in a cab:
# they come home when they like.
static func is_hurrying(in_state: Dictionary) -> bool:
	if not still_out(in_state).is_empty():
		return false
	# Nobody misses the fireworks for a friend who's turned in.
	if Christmas.fireworks(in_state) >= 0.0 and in_state.people.values().any(func(person): return person.here and not person.asleep):
		return false
	var here: Array = in_state.people.values().filter(func(person): return person.here)
	var asleep := here.filter(func(person): return person.asleep).size()
	if in_state.hour < Day.CAN_SLEEP_FROM:
		return asleep > 0 and asleep == here.size()
	return asleep > 0 and asleep * 2 >= here.size()


# wake is when they want to get up again today, up to when the evening starts, or 0 for in the morning. If it's gone by
# while they walked to bed, they still have a short nap, but never one into the evening: that would be the whole night.
func _lie_down(name: String, bed: int, wake := 0.0) -> String:
	if not is_finite(wake) or wake < 0.0 or wake > Day.CAN_SLEEP_FROM:
		return NONSENSE
	if wake > 0.0 and state.hour >= Day.CAN_SLEEP_FROM:
		return EVENING_ALREADY
	if bed != 0:
		if not state.builds.has(bed) or not Things.BUILDS[state.builds[bed].what].get("is_bed", false) or state.builds[bed].left > 0:
			return GONE
		var off := why_not_reach(name, state.builds[bed])
		if off != "":
			return off
		if state.people.values().any(func(person): return person.bed == bed):
			return TAKEN
	if wake > 0.0:
		wake = minf(maxf(wake, state.hour + Day.SHORTEST_NAP), Day.CAN_SLEEP_FROM)
	set_person(name, {"asleep": true, "bed": bed, "seat": {}, "wake": wake})
	return ""


# seat is {id, place, is_turned}: what they're on, which part of it, and whether they face the back of it.
func _sit(name: String, id: int, place: int) -> String:
	if not state.builds.has(id) or not Things.BUILDS[state.builds[id].what].has("seats") or state.builds[id].left > 0:
		return GONE
	var build: Dictionary = state.builds[id]
	var off := why_not_reach(name, build)
	if off != "":
		return off
	var kind: Dictionary = Things.BUILDS[build.what]
	var taken: Array = state.people.keys().filter(func(one): return one != name and state.people[one].get("seat", {}).get("id", 0) == id).map(func(one): return state.people[one].seat.place)
	taken += state.get("visitors_on", {}).get(id, [])
	var free := range(kind.seats.size()).filter(func(one): return not one in taken)
	if free.is_empty():
		return NO_SEATS
	if not place in free:
		place = free[0]
	set_person(name, {"seat": {"id": id, "place": place, "is_turned": not kind.get("has_back", false) and _is_behind(build, _spots[name])}})
	return ""


# Whether the closest fire is behind this. Without one, whether whoever's about to sit there is.
func _is_behind(build: Dictionary, spot: Vector2) -> bool:
	var fire: Variant = nearest_fire(state, build)
	return is_behind_of(build, fire if fire != null else spot)


# Whether this is behind a seat, so whoever sits there turns round to face it.
static func is_behind_of(build: Dictionary, spot: Vector2) -> bool:
	return (spot - Plot.middle_of(build)).dot(Vector2.UP.rotated(Plot.angle_of(build))) < 0.0


# Where the closest finished fire is that a seat without a back would face, or null.
static func nearest_fire(in_state: Dictionary, build: Dictionary) -> Variant:
	var middle := Plot.middle_of(build)
	var fires: Array = in_state.builds.values().filter(func(one): return one.what == "campfire" and one.left <= 0).map(func(one): return Plot.middle_of(one)).filter(
		func(at): return at.distance_to(middle) < FACES_FIRE)
	return fires.reduce(func(best, at): return at if at.distance_to(middle) < best.distance_to(middle) else best) if not fires.is_empty() else null


# For the host, from the console: the rest of today's weather is what, one of Weather.FORCED, or the day's own with "".
func force_weather(what: String) -> void:
	# What's fallen so far today still did.
	watering.catch_rain(state.hour)
	change({"do": "weather", "forced": {} if what == "" else {"day": state.day, "what": what, "from": float(state.hour)}})


func end_day() -> void:
	# As it was when it struck, while everyone's still where they are.
	var is_rushed: bool = is_hurrying(state) and today.get("found", []).is_empty()
	var rode_home: Array = today.get("rode_home", []) + taxi.riders()
	taxi.bring_everyone_home()
	digging.end_of_day()
	# The cars in car spaces go with the rest of the traffic.
	if not state.get("in_spaces", {}).is_empty():
		change({"do": "in_space", "space": 0, "car": {}})
	# Food's aged by today's clock, plates staff carry going back as old as they were. Any with nowhere to go go rotten.
	Ages.set_clock(state)
	today.rotted += staff.put_plates_back()
	staff.put_goods_away()
	traffic.clear()
	nadine.gone()
	service.end_of_day()
	staff.clear()
	fading.clear()
	rescue.clear()
	larks.clear()
	orders.call_back()
	_asleep_for = 0.0
	making.finish_all()
	# Food's aged up to bedtime before the dishes' nights are counted, while it's still today.
	Ages.set_clock(state)
	# What's still in a fryer has cooked all night, or gone off where it hangs.
	var fried := fryers.end_of_day()
	today.burnt += fried.burnt
	today.rotted += fried.rotted
	ovens.end_of_day()
	furnaces.end_of_day()
	anvils.end_of_day()
	for name in state.get("hands_on", {}).keys():
		put_out_of_hand(name)
	ageing.run()
	today.rotted += kitchen.spoil()
	_empty_bins()
	# Before wages, so a shop nobody emptied still pays them.
	_sweep_boxes()
	var wages := staff.pay()
	var passed_out := []
	for name in people_here():
		var person: Dictionary = state.people[name]
		var is_out: bool = not person.asleep and not _came_late.has(name) and not name in rode_home
		if person.asleep and state.builds.has(person.bed):
			today.slept = 1
		if is_out:
			passed_out.append(name)
		var how := "out" if is_out else resting.slept(name) if person.asleep else "fresh"
		# Nor does anyone who was rushed, because the others went to bed.
		if _came_late.has(name) or is_out and is_rushed or name in rode_home:
			how = "fresh"
		set_person(name, {"asleep": false, "bed": 0}.merged(resting.wake(name, how)))
	_came_late.clear()
	thanks.new_day()
	ingredients.new_day()
	miners.new_day()
	comers.note_on(comers.connected())
	moments.note_nodded(passed_out)
	var stored_for := _look_after_the_absent()
	watering.morning(state.hour, today.get("been_here", []))
	_grow_overnight()
	# Land with nowhere for the mailbox gets it the first morning there's somewhere.
	var mailbox := Mailbox.missing(state)
	if not mailbox.is_empty():
		change({"do": "build", "id": state.next_id, "build": mailbox})
	var tank := missing_tank(state)
	if not tank.is_empty():
		change({"do": "build", "id": state.next_id, "build": tank})
	# And through the night to the morning, so what went off while everyone slept is rotten when they wake, and on the card.
	Ages.set_clock({"day": state.day + 1, "hour": Day.STARTS, "cook_clock": state.get("cook_clock", 0.0)})
	ageing.run()
	staff.worth.overnight()
	costs.overnight()
	var was_told: bool = state.town.told
	var at_berts := town_trade.morning()
	if not was_told:
		var told: Dictionary = state.town.duplicate(true)
		told.told = true
		change({"do": "town", "town": told})
	var earned: int = today.sold.values().reduce(func(sum, line): return sum + line.paid, 0) + today.get("donated", 0)
	var report := today.merged({"day": state.day, "profit": earned - today.get("spent", 0) - today.get("care", 0) - today.get("town", 0) - today.get("lease", 0) - today.get("tank", 0) - wages.paid, "wages": wages.paid, "staff_left": wages.left, "ripe": Garden.ripe(state, state.day + 1), "passed_out": passed_out, "stored_for": stored_for, "is_closed": state.is_closed})
	report.erase("been_here")
	report.erase("rode_home")
	report.erase("finds_noticed")
	report.erase("no_seed_orders")
	report.erase("seeds_left")
	report.erase("moments")
	report.erase("made_here")
	report.erase("first_faces")
	report.erase("learnt")
	if not at_berts.is_empty():
		report.at_berts = at_berts
	var unjoined := Pipes.left_out(state).map(func(id: int) -> String: return state.builds[id].what)
	if not unjoined.is_empty():
		report.not_joined = unjoined
	if not was_told:
		report.town_news = true
	var dying := Watering.dying(state, int(state.day) + 1)
	if not dying.is_empty():
		report.dying = dying
		if not Watering.dying(state, int(state.day) + 1, 1).is_empty():
			report.dies_next = true
	progress.fold()
	# After the day's deeds, which can bring a new chapter.
	moments.morning(earned)
	today = _blank_day()
	today.been_here = people_here()
	change({"do": "morning", "report": report})
	staff.seed_orders.morning()


# Anyone away when the day ends has rested, and what they were carrying goes into storage where there's room, so it's there
# for everyone. Gives whose did.
func _look_after_the_absent() -> Array:
	var out := []
	for name in state.people:
		var person: Dictionary = state.people[name]
		if person.here:
			continue
		resting.forget(name)
		var carry := carried(name)
		_store_anywhere([carry.bar, carry.pack])
		var were_making := making.store_for(name)
		var has_changed: bool = carry.bar != person.bar or carry.pack != person.pack
		if has_changed or were_making:
			out.append(name)
		if has_changed or person.sore_until > 0.0:
			set_person(name, {"bar": carry.bar, "pack": carry.pack, "sore_until": 0.0})
	return out


# Pours what's in these rows into finished storage anywhere on the land that takes it and has room, the storage that wants
# it most first, never a fridge for anything but a dish (an overnight lettuce must not fill a kitchen's fridge and stop prep).
# What stays on you stays. The rows are changed in place.
func _store_anywhere(rows: Array) -> void:
	var ids := []
	var copies := {}
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if not build.has("slots") or build.left > 0 or Things.is_loose(build.what):
			continue
		ids.append(id)
		copies[id] = build.slots.duplicate(true)
	for bar in rows:
		for i in bar.size():
			if bar[i] == null or stays_on_you(bar[i].item):
				continue
			var is_dish := Ages.by_nights(bar[i].item)
			for id in Storing.wanting_first(state, ids, bar[i].item):
				if state.builds[id].what == "fridge" and not is_dish:
					continue
				if takes(state.builds[id].what, bar[i].item):
					Bag.pour(bar, i, copies[id], bar[i].count)
					if bar[i] == null:
						break
	for id in ids:
		if copies[id] != state.builds[id].slots:
			set_build(id, {"slots": copies[id]})


# Rotten food with nowhere else to go, such as plates nobody could put back at bedtime: into storage anywhere on the land
# with room, as what those away leave behind is, then on piles on the ground nearest near, when there's a near. Gives how
# many there was nowhere for. With back_store_only, as for what staff had in their hands, never into a shop's storage: only
# back-store storage that takes it (not a fridge), nearest near first.
func put_down_rotten(many: int, near: Variant, back_store_only := false) -> int:
	var left := many
	if back_store_only:
		left = _store_rotten_out_back(many, near)
	else:
		var row := [{"item": Ages.ROTTEN, "count": many}]
		_store_anywhere([row])
		left = 0 if row[0] == null else row[0].count
	if left > 0 and near is Vector2:
		for spot in Trips.spill_plan(state, Vector2i(near.floor()), Ages.ROTTEN, left, {}):
			Trips.lay(self, spot, Ages.ROTTEN, {})
			left -= spot.many
	return left


# Rotten food into finished back-store storage that takes it, with room, not a fridge and not being carried, nearest near
# first (a tie to the lower id; by id alone with no near). Gives how many didn't fit.
func _store_rotten_out_back(many: int, near: Variant) -> int:
	var item := Ages.ROTTEN
	var far := {}
	for id: int in Zones.storage_in(state, 0):
		var build: Dictionary = state.builds[id]
		if build.what == "fridge" or Things.is_loose(build.what) or build.get("left", 0) > 0 or not build.has("slots") \
				or not Storing.wants(build, item) or carried_by(state, id) != "" or Bag.room_for(build.slots, item) <= 0:
			continue
		far[id] = near.distance_to(Plot.middle_of(build)) if near is Vector2 else 0.0
	var ids := far.keys()
	ids.sort_custom(func(a, b): return far[a] < far[b] if far[a] != far[b] else a < b)
	for id: int in ids:
		var slots: Array = state.builds[id].slots.duplicate(true)
		var put: int = many - Bag.put(slots, item, many)
		if put > 0:
			set_build(id, {"slots": slots})
			many -= put
		if many <= 0:
			break
	return many


func _grow_overnight() -> void:
	var taken := in_the_way().cells.duplicate()
	taken.merge(in_the_way().grown)
	for floor in state.floors:
		for cell in Plot.cells(Rect2i(floor, Vector2i.ONE).grow(1)):
			taken[cell] = true
	for build in state.builds.values():
		# Up on a table or a ledge, it's what it's on that keeps the land clear.
		if Tops.rides(build):
			continue
		for mine in Plot.cells_of(build):
			for cell in Plot.cells(Rect2i(mine, Vector2i.ONE).grow(0 if Things.is_loose(build.what) else GROWS_AWAY_FROM_BUILDS)):
				taken[cell] = true
	for cell in state.soil:
		taken[cell] = true
	# Where a planned move is landing stays clear for it.
	taken.merge(Shifting.landing(state).cells)
	for spot in _spots.values():
		for cell in Plot.cells(Rect2i(Vector2i(spot.floor()), Vector2i.ONE).grow(1)):
			taken[cell] = true
	for cell in state.wild.keys():
		if state.wild[cell] == "sapling" and not taken.has(cell) and _luck.randf() < SAPLING_GROWS:
			change({"do": "wild", "cell": cell, "what": "gum" if _luck.randf() < 0.6 else "wattle"})
	for i in roundi(GROWS_BACK * more_hands()):
		var cell := Vector2i(_luck.randi_range(0, Plot.SIZE.x - 1), _luck.randi_range(0, Plot.SIZE.y - 1))
		if not taken.has(cell) and not state.wild.has(cell):
			change({"do": "wild", "cell": cell, "what": _what_comes_up(cell, _luck.randf())})


# How much more comes up and is bought with more friends here, so there's enough for all of them.
func more_hands() -> float:
	return 1.0 + MORE_EACH * maxi(people_here().size() - 1, 0)


static func _what_comes_up(cell: Vector2i, roll: float) -> String:
	if cell.y >= TREES_GROW_BEYOND and roll < 0.7:
		return "sapling" if roll < 0.6 else "rock" if roll < 0.67 else "boulder"
	var small := fmod(roll * 7.0, 1.0)
	return "grass" if small < 0.55 else "weeds" if small < 0.8 else "flowers"


# Everything a save needs. Vehicles and whoever's shopping just drive on. What staff are carrying, plates too, is put back
# in the copy, and they carry on with it here.
func saved() -> Dictionary:
	resting.tell_all()
	var copy := state.duplicate(true)
	var loads := staff.put_plates_in(copy)
	var rotted := loads.size()
	loads.append_array(staff.trips.carried())
	Trips.put_back_in(copy, state, loads)
	staff.farm.water_back_in(copy)
	copy.erase("hands_on")
	for work: Dictionary in copy.work.values():
		work.erase("pace")
		work.erase("staff")
	copy.erase("finding")
	copy.erase("gloom")
	copy.erase("in_arms")
	copy.mine.on.clear()
	copy.mine.ride.clear()
	copy.mine.hits.clear()
	copy.mine.hill = Hill.pack(copy.mine.hill)
	copy.mine.layers = Hill.pack(copy.mine.layers)
	var kept := today.duplicate(true)
	if rotted > 0:
		kept.rotted = kept.get("rotted", 0) + rotted
	return {"state": copy, "today": kept}
