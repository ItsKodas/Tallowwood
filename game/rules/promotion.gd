class_name Promotion
extends RefCounted

# What the road sign promotes: up to three things for sale, goods or dishes, each a line under the place's name that's lit only
# while it's on offer. state.promotes is the list, in the order they went up, and state.promoted_by who put each up. The host
# works out state.promo_lit once a second (Traffic.work_out_lit) and everyone draws from it: things (what's lit), dim ({item:
# why not}) and boards ({id: {meal, till, lit, why}} for each menu board that isn't blank, why being "" while it's lit, and by the
# name on it, if somebody's put theirs to that dish: see Perks.signer).
#
# A lit good may bring in someone who was driving past, and a lit dish brings a few more hungry drivers. Bread and pastries are
# picked off a shelf and paid for, so they count as goods.
#
# A menu board shows one meal its till sells, a dish or bread or a pastry (its build's meal, "" for none). Its till is the
# nearest counter or bell. While it's lit, more hungry drivers order the meal, some goods buyers add it, and now and then
# someone walking by stops for it (Traffic).

const MOST := 3
# The chance each lit good brings in a driver who wasn't stopping, and how many more hungry drivers come for each lit dish.
const SIGN_PULL := 1.0 / 12.0
const DISH_MORE := 0.1
# Menu boards: how many times likelier a hungry driver is to order the board's meal, the chance a goods buyer adds it, and the
# chance someone walking by, within so many tiles, stops for it. And how near its till a board stands.
const BOARD_PULL := 2.0
const ADD_ON := 0.1
const WALK_BY := 0.05
const WALK_BY_WITHIN := 3.0
const BOARD_WITHIN := 4.0
# How many of a promoted pastry a driver the sign brought in for it buys with one of us here, any of these. They're dear, so at
# the usual two to six they'd be the only thing worth promoting. See pastries_for_sign.
const PASTRIES_FOR_SIGN := [1, 2]
# Only ever kept as a duplicate(true).
const NOTHING_LIT := {"things": [], "dim": {}, "boards": {}}

const SIGN_SAID := "Sign said %s, mate"
const NOT_SOLD := "No counter, bell or box sells that."
const ROOM_FOR_THREE := "The sign has room for three."
const UP_BY := "Up by %s"
# Why something's dim, on the tag over a sign or a board. Y says it after DIM.
const DIM_WORDS := {"out": "out of that", "unmade": "none made yet", "off": "its till is closed", "unsold": "no till sells it now",
	"closed": "we're closed"}
const DIM := "Dim: %s"
const NOT_ON_LIST := "That isn't on the list there."
const NO_TILL := "Stand it by a counter or bell first."
# What someone says who adds the board's meal, and who stops for it on their way past.
const ADDS_ON := "Throw in the %s too"
const WALKS_IN := "That %s looks the go"
# The most fillings a pastry's name has on the sign.
const FILLINGS_SAID := 2

# See sign_at.
static var _sign_index: Variant = null
static var _sign_at: Variant = null
static var _sign_id := 0
# See boards.
static var _boards_index: Variant = null
static var _boards := []


# What drivers come for, and is a real thing: a broken save may name one that isn't. Never tools, planks, raw pastries, cut chips or anything from town, which a till may sell.
static func can_promote(item: String) -> bool:
	return Things.ITEMS.has(item) and (Things.IS_GOOD.has(item) or Dishes.is_dish(item))


# What everyone waiting for food leaves (MealOrders.work_out_waiting), worked out once for each seen, as Tills.sells_once does.
# The functions here with a seen use both: hand the same one to each when asking about many things at one moment.
static func _waiting(state: Dictionary, seen: Dictionary) -> Dictionary:
	if not seen.has("waiting"):
		seen.waiting = MealOrders.work_out_waiting(state, state.get("meal_orders", {}))
	return seen.waiting


# Whether a till has this on its list, in stock or not. Tills.sells only gives what's in stock under Everything here and Every
# pastry, so a pie that's sold out would look like one nobody sells.
static func lists(state: Dictionary, till: int, item: String, seen := {}) -> bool:
	var build: Dictionary = state.builds.get(till, {})
	var zone := Zones.zone_of(state, till)
	if build.is_empty() or zone == 0:
		return false
	var list := Tills.list_of(state, till)
	if Things.IS_GOOD.has(item) and Tills.everything_applies(state, build, zone, list):
		return true
	if Pastries.is_baked(item) and Tills.every_pastry_applies(state, build, list):
		return true
	return item in Tills.sells_once(state, till, seen)


# Every finished till in a zone, zones lowest first.
static func _tills(state: Dictionary) -> Array:
	var zones: Array = Zones.index(state).keys()
	zones.sort()
	var out := []
	for zone: int in zones:
		if zone != 0:
			out.append_array(Tills.in_zone(state, zone))
	return out


# What there is to pick from: everything the tills sell now, open or shut, that can go up, each once. Dishes first, as the menu
# has them, then goods as the tills list them.
static func promotable(state: Dictionary) -> Array:
	var sold := {}
	for till: int in _tills(state):
		for item: String in Tills.sells(state, till):
			if can_promote(item):
				sold[item] = true
	return Dishes.ALL.filter(func(dish): return sold.has(dish)) + sold.keys().filter(func(item): return not Dishes.is_dish(item))


# A save's list, made sound: what can go up, each once, the first three.
static func tidy(list: Variant) -> Array:
	var out := []
	if not list is Array:
		return out
	for item: Variant in list:
		if out.size() < MOST and item is String and can_promote(item) and not item in out:
			out.append(item)
	return out


# A save's names, made sound: only for what's on this tidied list.
static func tidy_by(by: Variant, list: Array) -> Dictionary:
	var out := {}
	if not by is Dictionary:
		return out
	for item: String in list:
		if by.get(item) is String and by[item] != "":
			out[item] = by[item]
	return out


# What the sign says for it. A pastry's shortened, or its letters would be too small to read.
static func sign_words(item: String) -> String:
	if Pastries.is_baked(item):
		return _pastry_words(item, "words").to_upper()
	var about: Dictionary = Things.ITEMS[item]
	return about.get("on_sign", about.name).to_upper()


# The same, as someone says it, and on the morning card.
static func said_words(item: String) -> String:
	return sign_words(item).to_lower()


# The same, as it starts a line on a tag or a button: "Chicken & pumpkin pies".
static func short_name(item: String) -> String:
	var words := said_words(item)
	return words.left(1).to_upper() + words.substr(1)


# What a menu board says it's showing: "Jo's garden salads" with somebody's name on it.
static func board_words(item: String, by := "") -> String:
	return "%s's %s" % [by, said_words(item)] if by != "" else short_name(item)


# The name a crop has on the road sign, or "". No menu board shows a crop, so that's where a grower's name goes (Perks.signer).
static func sign_by(state: Dictionary, item: String) -> String:
	return Whose.name_of(state, Perks.signer(state, item)) if Trades.of_item(item) == Trades.GROWER else ""


# Whether a lit menu board has this name to a dish, or the road sign to a crop.
static func is_signed(state: Dictionary, item: String, name: String) -> bool:
	if Trades.of_item(item) == Trades.GROWER:
		return name != "" and item in state.get("promo_lit", NOTHING_LIT).things and sign_by(state, item) == name
	return state.get("promo_lit", NOTHING_LIT).boards.values().any(func(board): return board.lit and board.meal == item and board.get("by", "") == name)


# The name on a menu board's meal, or "".
static func board_by(state: Dictionary, board: int) -> String:
	return state.get("promo_lit", NOTHING_LIT).boards.get(board, {}).get("by", "")


# One of it: "chicken & pumpkin pie", "garden salad", "loaf of bread".
static func one_words(item: String) -> String:
	if Pastries.is_baked(item):
		return _pastry_words(item, "word")
	return Things.ITEMS[item].get("one", said_words(item))


# So many of each, as the morning card says it: ["3 chicken & pumpkin pies", "1 garden salad"]. sold is {item: many}. Pastries
# that are called the same are added together.
static func counted(sold: Dictionary) -> Array:
	var out := []
	var pastries := {}
	for item: String in sold:
		if Pastries.is_baked(item):
			var words := said_words(item)
			if not pastries.has(words):
				pastries[words] = [item, 0, out.size()]
				out.append("")
			pastries[words][1] += sold[item]
		else:
			out.append(Things.some(item, sold[item]))
	for words: String in pastries:
		var one: Array = pastries[words]
		out[one[2]] = "%d %s" % [one[1], one_words(one[0]) if one[1] == 1 else words]
	return out


# A pastry with its first two different fillings, no matter its dough or how many of each: "chicken & pumpkin pies". many is
# "words", or "word" for one of them.
static func _pastry_words(item: String, many: String) -> String:
	var parts := Pastries.parts_of(item)
	var fillings: Array = Pastries.FILLINGS.keys().filter(func(filling): return filling in parts.fillings)
	var said := fillings.slice(0, FILLINGS_SAID).map(func(filling): return Pastries.FILLINGS[filling].word)
	return "%s %s" % [" & ".join(said), Pastries.SHAPES[parts.shape][many]]


# What there is of a dish for one more customer at a till, after everyone already waiting for food: {state, plate, station,
# order}, with state READY, MAKE or OUT as MealOrders has them. order is the pretend one it was worked out with. Open or shut
# makes no difference.
static func to_hand(state: Dictionary, till: int, dish: String, seen := {}) -> Dictionary:
	var build: Dictionary = state.builds[till]
	var waiting := _waiting(state, seen)
	var order := MealOrders.entry(dish, till, build.what, Plot.middle_of(build), Zones.zone_of(state, till), waiting.next)
	return MealOrders.one_more(state, order, waiting).merged({"order": order})


# Whether a till has this dish to offer now: on its menu, and there's a plate of it, or someone on staff could make it.
# can_make is Staff.could_make_now, called with (till, order) only when it would have to be made. Where only we could make it,
# seen.unmade has [till, dish], for _why_dim.
static func on_offer_at(state: Dictionary, till: int, dish: String, can_make: Callable, seen := {}) -> bool:
	if state.get("is_closed", false) or not Tills.is_open_once(state, till, seen) \
			or not dish in Tills.sells_once(state, till, seen):
		return false
	var found := to_hand(state, till, dish, seen)
	if found.state != MealOrders.MAKE:
		return found.state == MealOrders.READY
	if can_make.call(till, found.order):
		return true
	seen.get_or_add("unmade", {})[[till, dish]] = true
	return false


# What's lit, and why the rest isn't: the whole of state.promo_lit. carried is Traffic.carried_goods, and can_make as for
# on_offer_at. A board that's out, or whose till is shut, or any while we're closed, keeps its meal and isn't lit.
static func lit(state: Dictionary, carried: Dictionary, can_make: Callable) -> Dictionary:
	var out := NOTHING_LIT.duplicate(true)
	var promotes: Array = state.get("promotes", [])
	var seen := {}
	for board: Dictionary in boards(state):
		var meal := board_meal(state, board.id, seen)
		if meal != "":
			out.boards[board.id] = {"meal": meal, "till": board.till, "lit": false, "why": ""}
			var by := Whose.name_of(state, Perks.signer(state, meal))
			if by != "":
				out.boards[board.id]["by"] = by
	if promotes.is_empty() and out.boards.is_empty():
		return out
	if state.get("is_closed", false):
		for item: String in promotes:
			out.dim[item] = "closed"
		for board: Dictionary in out.boards.values():
			board.why = "closed"
		return out
	var tills := _tills(state)
	for item: String in promotes:
		var is_lit := false
		if Dishes.is_dish(item):
			is_lit = tills.any(func(till): return on_offer_at(state, till, item, can_make, seen))
		else:
			is_lit = tills.any(func(till): return lists(state, till, item, seen) and _has_spare(state, till, item, carried, seen))
		if is_lit:
			out.things.append(item)
		else:
			out.dim[item] = _why_dim(state, item, tills, seen)
	for board: Dictionary in out.boards.values():
		if Dishes.is_dish(board.meal):
			board.lit = on_offer_at(state, board.till, board.meal, can_make, seen)
		else:
			board.lit = _has_spare(state, board.till, board.meal, carried, seen)
		if not board.lit:
			board.why = _why_dim(state, board.meal, [board.till], seen)
	return out


# Whether a till that lists this good is open, with one in its shop for the next customer. It's what Homestead.on_offer says for
# one good at one till: that goes through every shop's shelves for every good, too slow to ask each second for a few.
static func _has_spare(state: Dictionary, till: int, item: String, carried: Dictionary, seen: Dictionary) -> bool:
	return Tills.is_open_once(state, till, seen) and Tills.spare_in(state, Zones.zone_of(state, till), item, carried) > 0


# Why something that isn't on offer at these tills is dim while we're open: none lists it, every one that does is shut, it could
# be made but nobody on staff would, or it's out. Asked with the seen that on_offer_at has just had.
static func _why_dim(state: Dictionary, item: String, tills: Array, seen: Dictionary) -> String:
	var why := "unsold"
	for till: int in tills:
		if not lists(state, till, item, seen):
			continue
		if not Tills.is_open_once(state, till, seen):
			why = "off" if why == "unsold" else why
		elif seen.get("unmade", {}).has([till, item]):
			return "unmade"
		else:
			why = "out"
	return why


static func lit_goods(state: Dictionary) -> Array:
	return state.get("promo_lit", NOTHING_LIT).things.filter(func(item): return not Dishes.is_dish(item))


static func lit_dishes(state: Dictionary) -> Array:
	return state.get("promo_lit", NOTHING_LIT).things.filter(func(item): return Dishes.is_dish(item))


# Why a line's dim, or "" for one that's lit or not up.
static func dim_words(state: Dictionary, item: String) -> String:
	return DIM_WORDS.get(state.get("promo_lit", NOTHING_LIT).dim.get(item, ""), "")


# Why a menu board's dim, as dim_words is for the sign.
static func board_dim_words(state: Dictionary, board: int) -> String:
	return DIM_WORDS.get(state.get("promo_lit", NOTHING_LIT).boards.get(board, {}).get("why", ""), "")


# The x of the finished road sign's middle, or null. There's only ever one (Homestead.ONE_SIGN). Every car going by asks, so
# it's kept until a build's put up, moved, finished or taken down, which makes a new Zones index.
static func sign_at(state: Dictionary) -> Variant:
	var index := Zones.index(state)
	if not is_same(_sign_index, index):
		_sign_index = index
		_sign_at = null
		_sign_id = 0
		for id: int in state.builds:
			var build: Dictionary = state.builds[id]
			if build.what == "sign" and build.left <= 0:
				_sign_at = Plot.middle(Plot.area(build)).x
				_sign_id = id
				break
	return _sign_at


# The finished road sign, or 0.
static func sign_id(state: Dictionary) -> int:
	return _sign_id if sign_at(state) != null else 0


# What a menu board can show: a dish, bread or a pastry, and a real one, as is_baked only looks at how the name starts. Raw food,
# flour and wood aren't meals.
static func can_show(item: String) -> bool:
	return Things.ITEMS.has(item) and (Dishes.is_dish(item) or item == "loaves" or Pastries.is_baked(item))


# The till a menu board is for: the finished counter or bell, never an honesty box, whose front is nearest it, close enough by,
# the lower id on a tie. 0 for none.
static func till_by(state: Dictionary, board: Dictionary) -> int:
	var middle := Plot.middle_of(board)
	var best := 0
	var least := BOARD_WITHIN
	for zone: Dictionary in Zones.index(state).values():
		for id: int in zone.shops:
			var build: Dictionary = state.builds[id]
			if build.left > 0 or not Dishes.is_serving_spot(state, build):
				continue
			var far: float = Dishes.queue_spots(state, build)[0].distance_to(middle)
			if far < least or far == least and (best == 0 or id < best):
				best = id
				least = far
	return best


# Each finished menu board and its till, as {id, till}, lowest id first. Kept as sign_at's is.
static func boards(state: Dictionary) -> Array:
	var index := Zones.index(state)
	if not is_same(_boards_index, index):
		_boards_index = index
		var ids := []
		for zone: Dictionary in index.values():
			ids.append_array(zone.boards.filter(func(id): return state.builds[id].left <= 0))
		ids.sort()
		_boards = ids.map(func(id): return {"id": id, "till": till_by(state, state.builds[id])})
	return _boards


# A board's till, or 0 with none near it, or for what isn't a finished board.
static func till_of(state: Dictionary, board: int) -> int:
	for one: Dictionary in boards(state):
		if one.id == board:
			return one.till
	return 0


# Why a board's meal can't be picked, or "": it has no till, or one in no shop, which has no card in Y and sells nothing.
static func why_no_pick(state: Dictionary, board: int) -> String:
	var till := till_of(state, board)
	return NO_TILL if till == 0 else Zones.not_in_a_shop(state, state.builds[till])


# The boards that are for a till, lowest id first.
static func boards_of(state: Dictionary, till: int) -> Array:
	return boards(state).filter(func(one): return one.till == till).map(func(one): return one.id)


# What a board by this till can be set to: the meals it sells now, dishes first.
static func meals_at(state: Dictionary, till: int) -> Array:
	var sold := Tills.sells(state, till).filter(can_show)
	return sold.filter(func(item): return Dishes.is_dish(item)) + sold.filter(func(item): return not Dishes.is_dish(item))


# What a board shows: its meal while that's on its till's list, or "" for blank. In stock or not makes no difference, so a pie
# that's sold out stays up, dim.
static func board_meal(state: Dictionary, board: int, seen := {}) -> String:
	var meal: String = state.builds.get(board, {}).get("meal", "")
	if meal == "":
		return ""
	var till := till_of(state, board)
	return meal if till != 0 and lists(state, till, meal, seen) else ""


# The meals of a till's lit boards, the lowest board's first, each once.
static func lit_meals_at(state: Dictionary, till: int) -> Array:
	var on: Dictionary = state.get("promo_lit", NOTHING_LIT).boards
	var ids := on.keys().filter(func(id): return on[id].lit and on[id].till == till)
	ids.sort()
	var out := []
	for id: int in ids:
		if not on[id].meal in out:
			out.append(on[id].meal)
	return out


# Which of these meals on a till's boards someone's tempted by, each as likely as the next, or "" for none: they are for a roll
# under chance, however many there are.
static func pick_meal(meals: Array, roll: float, chance: float) -> String:
	return "" if meals.is_empty() or roll >= chance else meals[mini(int(roll / chance * meals.size()), meals.size() - 1)]


# Which of the dishes they'd have there (wanted, not empty) a hungry driver orders, for a roll from 0 to 1. One on a lit board
# (shown) is BOARD_PULL times as likely as each of the rest.
static func pick_dish(wanted: Array, shown: Array, roll: float) -> String:
	var weights := wanted.map(func(dish): return BOARD_PULL if dish in shown else 1.0)
	var left: float = roll * weights.reduce(func(sum, one): return sum + one, 0.0)
	for i in wanted.size():
		left -= weights[i]
		if left < 0.0:
			return wanted[i]
	return wanted[-1]


# How many of a promoted pastry someone the sign brought in for it buys, given which of PASTRIES_FOR_SIGN they drew. Everything
# else sells more_hands times as many. Pastries grow by its square root, so they stay worth baking with a full crew and still
# don't leave the rest behind.
static func pastries_for_sign(drawn: int, more_hands: float) -> int:
	return roundi(drawn * sqrt(more_hands))


# How many times as many hungry drivers come with this many dishes lit.
static func hungry_more(dishes: int) -> float:
	return 1.0 + DISH_MORE * dishes


# The share of all the hungry drivers who are the extra ones, come for a lit dish.
static func came_for_share(dishes: int) -> float:
	return DISH_MORE * dishes / hungry_more(dishes)
