class_name Pages
extends RefCounted

# Who brings deliveries: who sells what, and how long they take to bring it. Everything costs more than drivers pay for it, so it
# only pays to buy what can be grown or built with. The fee's the same however much is ordered, up to a pallet.

# Only ever written here, because it may need another name one day.
const TITLE := "Delivery"
const STACKS := 8
const MOST_ORDERS := 6
# Trucks come between these.
const OPENS := 7.0
const SHUTS := 21.0

# Businesses left off the phone, whose pages work all the same for whoever reaches them. None since the fryer can fry; tests
# still hide some.
static var HIDDEN: Array = []
# Some things only come in packs: the price is for a pack, and an order is a whole number of them.
# What's only sold in one season.
const ONLY_IN := {"fruit_mince": Seasons.SUMMER}
const PACKS := {"wings": 4, "asphalt": 20}

# The water carter. What they bring goes straight in the tank, by the BY, so it's asked for on its own (Orders.order_water).
const WATER := "water"
const BY := 100

const STANDARD := "standard"
const EXPRESS := "express"
# days is how many mornings off, at that hour. hours is from when it's ordered, or first thing tomorrow if that's too late.
const BUSINESSES := {
	"seeds": {"name": "Dot's Seeds & Sprouts", "short": "Dot's", "about": "If it grows, Dot's got it. If it doesn't, Dot wants to hear about it.", "phone": "5550 0142", "righto": "Lovely. They'll be on the truck.", "icon": "tomatoes",
		"sells": {"radish_seeds": 1, "lettuce_seeds": 2, "tomato_seeds": 4, "strawberry_runners": 6, "pumpkin_seeds": 3, "pineapple_tops": 4, "seed_potatoes": 2, "wheat_seeds": 1, "beetroot_seeds": 1, "corn_seeds": 2, "sweet_potato_slips": 3, "watermelon_seeds": 3},
		"standard": {"days": 1, "hour": 8.0, "fee": 8}, "express": {"hours": 3.0, "fee": 20}},
	"garden": {"name": "Marlene's Garden Supplies", "short": "Marlene's", "about": "Flowers by the armful, grass by the bundle, and advice you didn't ask for.", "phone": "5550 0167", "righto": "Righto. I'll pick you out some nice ones.", "icon": "flowers",
		"sells": {"flowers": 5, "grass": 2},
		"standard": {"days": 1, "hour": 9.0, "fee": 10}, "express": {"hours": 3.0, "fee": 25}},
	"timber": {"name": "Gully Road Timber", "short": "Gully Road", "about": "Straight boards since 1961. Mostly straight.", "phone": "5550 0119", "righto": "Done. Straightest we've got.", "icon": "planks",
		"sells": {"wood": 6, "planks": 4},
		"standard": {"days": 2, "hour": 10.0, "fee": 15}, "express": {"days": 1, "hour": 7.0, "fee": 35}},
	"glass": {"name": "Bev's Glass & Glazing", "short": "Bev's", "about": "Panes for every pain. We deliver slowly, over bumps.", "phone": "5550 0126", "righto": "Righto. We'll pack it in plenty of straw.", "icon": "glass",
		"sells": {"glass": 8},
		"standard": {"days": 1, "hour": 10.0, "fee": 15}, "express": {"hours": 3.0, "fee": 35}},
	"radio": {"name": "Ray's Radio & Repairs", "short": "Ray's", "about": "Ray's fixed every set in the district. Mostly by turning them off and on.", "phone": "5550 0174", "righto": "Righto. It'll come tuned and ready to go.", "icon": "wireless",
		"sells": {"wireless": 40},
		"standard": {"days": 1, "hour": 10.0, "fee": 15}, "express": {"hours": 3.0, "fee": 35}},
	"camping": {"name": "Col's Camping & Disposals", "short": "Col's", "about": "Packs, swags and billies. Col's tested every one on a long walk to nowhere.", "phone": "5550 0138", "righto": "Good on ya. It'll be on the truck.", "icon": "day_pack",
		"sells": {"day_pack": 40, "hiking_pack": 100},
		"standard": {"days": 1, "hour": 10.0, "fee": 15}, "express": {"hours": 3.0, "fee": 35}},
	"veg": {"name": "Kerr's Fruit & Veg", "short": "Kerr's", "about": "Fresh every morning. Well, most mornings.", "phone": "5550 0151", "righto": "No worries. Fresh as we can get it.", "icon": "lettuces",
		"sells": {"radishes": 10, "lettuces": 20, "tomatoes": 10, "strawberries": 8, "pumpkins": 30, "pineapples": 40, "loaves": 4, "wraps": 4, "potatoes": 6, "beetroot": 10, "sweet_corn": 8, "sweet_potatoes": 8, "watermelons": 36, "flour": 8, "fruit_mince": 6},
		"standard": {"days": 1, "hour": 8.0, "fee": 10}, "express": {"hours": 3.0, "fee": 25}},
	"butcher": {"name": "Hollis Butchery & Deli", "short": "Hollis's", "about": "Good meat, cut to order. Ask about the snags.", "phone": "5550 0157", "righto": "Righto. Wrapped and on the truck.", "icon": "wings",
		"sells": {"wings": 26, "butter": 3},
		"standard": {"days": 1, "hour": 8.0, "fee": 10}, "express": {"hours": 3.0, "fee": 25}},
	"catering": {"name": "Hillcrest Catering", "short": "Hillcrest", "about": "Plates, cups and tea towels. Makes any kitchen look like it knows what it's doing.", "phone": "5550 0195", "righto": "Good choice. We'll pack it so nothing chips.", "icon": "crockery",
		"sells": {"crockery": 12, "tea_towels": 8},
		"standard": {"days": 2, "hour": 10.0, "fee": 15}, "express": {"days": 1, "hour": 7.0, "fee": 35}},
	"quarry": {"name": "Hollow Hill Quarry", "short": "Hollow Hill", "about": "Rocks, smaller rocks, and rocks with corners.", "phone": "5550 0183", "righto": "Rocks are on the way.", "icon": "stone",
		"sells": {"stone": 8, "gravel": 5, "bricks": 4, "asphalt": 90},
		"standard": {"days": 2, "hour": 11.0, "fee": 20}, "express": {"days": 1, "hour": 7.5, "fee": 45}},
	WATER: {"name": "Merv's Water Cartage", "short": "Merv's", "about": "Dry spell? Merv fills the truck and drives it out. He's never been thanked by a cloud.", "phone": "5550 0108", "righto": "No worries. Merv's filling the truck.", "icon": "water_truck",
		"sells": {}, "each": 1,
		"standard": {"hours": 3.0, "fee": 0}, "express": {"hours": 3.0, "fee": 0}},
	# What's bought in town and too big to carry, or not wanted in a bag, on tomorrow's free pallet. Only buying in town orders
	# from it (see TownTrade), so it's never on the phone, sells nothing and can't be rung.
	"town": {"name": "From town", "short": "Town", "about": "", "phone": "", "righto": "", "icon": "taxi", "sells": {}, "hidden": true,
		"standard": {"days": 1, "hour": TownStock.PALLET_HOUR, "fee": 0}, "express": {"days": 1, "hour": TownStock.PALLET_HOUR, "fee": 0}},
}


# Whether they have it to sell now.
static func has_in(state: Dictionary, item: String) -> bool:
	return not ONLY_IN.has(item) or Seasons.now(state) == ONLY_IN[item]


# Whether it's in the phone book, so it can be ordered from.
static func is_listed(who: String) -> bool:
	return BUSINESSES.has(who) and not who in HIDDEN and not BUSINESSES[who].get("hidden", false)


# In hours since the land was new, so it keeps going up from one day to the next.
static func now(state: Dictionary) -> float:
	return state.day * 24.0 + state.hour


static func is_delivering(state: Dictionary) -> bool:
	return state.hour >= OPENS and state.hour < SHUTS


# When it would come if it were ordered now.
static func due(state: Dictionary, from: String, way: String) -> float:
	var how: Dictionary = BUSINESSES[from][way]
	return soon(state, how.hours) if how.has("hours") else (state.day + how.days) * 24.0 + how.hour


static func first_thing(state: Dictionary) -> float:
	return (state.day + 1) * 24.0 + OPENS


# This many hours from now, or first thing in the morning.
static func soon(state: Dictionary, hours: float) -> float:
	var at: float = state.hour + hours
	return first_thing(state) if at >= SHUTS else state.day * 24.0 + maxf(at, OPENS)


static func fee(from: String, way: String) -> int:
	return BUSINESSES[from][way].fee


# How many come in what's paid for once.
static func pack_of(item: String) -> int:
	return PACKS.get(item, 1)


# Nothing for what they've stopped selling, as an order in an old save may have some.
static func price(from: String, goods: Dictionary) -> int:
	return goods.keys().reduce(func(sum, item): return sum + goods[item] / pack_of(item) * BUSINESSES[from].sells.get(item, 0), 0)


# How much of a pallet it takes.
static func stacks(goods: Dictionary) -> int:
	return goods.keys().reduce(func(sum, item): return sum + ceili(goods[item] / float(Bag.stack_of(item))), 0)


# "today, about 2:00 pm", "tomorrow, about 8:00 am" or "in 2 days".
static func when(state: Dictionary, at: float) -> String:
	var days := floori(at / 24.0) - int(state.day)
	if days > 1:
		return "in %d days" % days
	if now(state) >= at:
		return "any minute now"
	return "%s, about %s" % ["tomorrow" if days == 1 else "today", Day.words(fposmod(at, 24.0))]


# The hour today the next delivery sets out, or -1 with none still to come before the evening, when a nap has to be over.
static func next_today(state: Dictionary) -> float:
	var hours: Array = state.get("orders", {}).values().filter(func(one): return not one.is_out).map(func(one): return one.due - state.day * 24.0) \
		.filter(func(hour): return hour > state.hour and hour <= Day.CAN_SLEEP_FROM)
	return hours.min() if not hours.is_empty() else -1.0


# How much water can be ordered now: whole loads of BY that the tank has room for.
static func most_water(state: Dictionary) -> int:
	return Water.room_in(state) / BY * BY


static func water_price(many: int) -> int:
	return many * BUSINESSES[WATER].each


# The water on its way: the order's id, or 0.
static func water_order(state: Dictionary) -> int:
	for id: int in state.get("orders", {}):
		if state.orders[id].from == WATER:
			return id
	return 0


static func is_an_order(one: Variant) -> bool:
	if one is Dictionary and one.get("from") == WATER:
		return (one.get("water") is int and one.water > 0 and one.get("goods") is Dictionary and one.goods.is_empty()
			and one.get("paid") is int and one.get("by") is String and one.get("due") is float and is_finite(one.due))
	return (one is Dictionary and BUSINESSES.has(one.get("from")) and one.get("goods") is Dictionary and not one.goods.is_empty()
		and one.goods.keys().all(func(item): return Things.ITEMS.has(item) and one.goods[item] is int and one.goods[item] > 0) and stacks(one.goods) <= STACKS
		and one.get("paid") is int and one.get("by") is String and one.get("due") is float and is_finite(one.due))
