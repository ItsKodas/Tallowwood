class_name TownStock
extends RefCounted

# What the shops sell in Tallowwood: neon and painted boards at Lorna's, one-off road-heritage finds and a few ordinary
# pieces at Bert's, and a few town-only things at Ray's, Col's and Dot's. Each is an item in Things.ITEMS, tagged Town, and
# a build of the same id that's made only by setting it down. None of them has a price in Things, so nothing from town is
# ever sold at the stop. What they count for is in Rest. Ray's, Col's and Dot's also sell their phone stock, at the phone's
# prices (see price): those are ordinary items, not town things.

# The category of a town build's kind, in Things.BUILDS. Build mode lists no such category. Not Town.IN_TOWN, which is a place.
const CATEGORY := "Town"

# Lorna's, in display order.
const LORNAS: Array[String] = ["neon_open", "neon_leaf", "neon_kookaburra", "neon_star", "neon_arrow", "board_welcome", "board_drive_safe", "board_roos"]
# Ray's, Col's and Dot's own, in display order.
const RAYS: Array[String] = ["valve_radio"]
const COLS: Array[String] = ["camp_chair", "bunting", "canvas_awning"]
const DOTS: Array[String] = ["pot_fern", "pot_frangipani"]
# Bert's one-offs, in pool order: there's one of each for the whole crew.
const FINDS: Array[String] = ["find_bowser", "find_enamel_sign", "find_mile_post", "find_bus_bench", "find_drum_planter", "find_kero_lamp",
	"find_rail_lamp", "find_tractor_seat", "find_cream_can", "find_road_map", "find_servo_clock", "find_cooler", "find_phone_box",
	"find_truck_grille", "find_wagon_wheel", "find_delivery_bike", "find_oil_rack", "find_water_bag", "find_thermos", "find_school_bell",
	"find_roo_sign", "find_hand_pump", "find_traffic_light", "find_post_box", "find_crossing_sign", "find_lunch_tin", "find_fruit_crate",
	"find_suitcase", "find_tin_truck", "find_typewriter"]
# Bert's ordinary pieces, which fill his shelves when he's short of finds. There's always another.
const ORDINARY: Array[String] = ["old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap", "old_cordial_bottle",
	"old_fishing_reel", "old_picture_frame"]
# What Bert has in only for Christmas, and what the town gives and never sells. See Christmas.
const CHRISTMAS: Array[String] = ["christmas_tree", "wreath", "tinsel"]
const GIVEN: Array[String] = ["carved_kookaburra"]
# Every town thing, in the order of Things.FROM_TOWN.
const ALL: Array[String] = LORNAS + RAYS + COLS + DOTS + FINDS + ORDINARY + CHRISTMAS + GIVEN
# The phone business behind each shop that has one, in Pages.BUSINESSES. What it sells on the phone it sells in person too.
const BUSINESSES := {"rays": "radio", "cols": "camping", "dots": "seeds"}
# Kinds whose names are plural: "some tomato seeds", "some bunting flags".
const PLURAL := Things.SEEDS + ["bunting", "tinsel"]

# Bert's shelves: how many are on show, and every how many days how many change.
const SHOWS := 6
const CHANGES_EVERY := 3
const CHANGES := 2
# The town pallet comes the next morning at this hour.
const PALLET_HOUR := 8.0
# Ray, Col and Dot remember the last order from their shop for this many days.
const REMEMBERS := 7

# price is in dollars. big things come on the town pallet. line is where it came from, for Bert's.
const ABOUT := {
	"neon_open": {"price": 60, "line": "", "big": false},
	"neon_leaf": {"price": 45, "line": "", "big": false},
	"neon_kookaburra": {"price": 45, "line": "", "big": false},
	"neon_star": {"price": 45, "line": "", "big": false},
	"neon_arrow": {"price": 45, "line": "", "big": false},
	"board_welcome": {"price": 35, "line": "", "big": true},
	"board_drive_safe": {"price": 35, "line": "", "big": true},
	"board_roos": {"price": 35, "line": "", "big": true},
	"valve_radio": {"price": 70, "line": "", "big": false},
	"camp_chair": {"price": 25, "line": "", "big": false},
	"bunting": {"price": 45, "line": "", "big": true},
	"canvas_awning": {"price": 60, "line": "", "big": true},
	"pot_fern": {"price": 50, "line": "", "big": false},
	"pot_frangipani": {"price": 55, "line": "", "big": true},
	"find_bowser": {"price": 150, "line": "Off a servo that shut in '78.", "big": true},
	"find_enamel_sign": {"price": 90, "line": "Hung over a garage workshop on the old road.", "big": true},
	"find_mile_post": {"price": 60, "line": "BRISBANE 38. Dug up when the road went metric.", "big": true},
	"find_bus_bench": {"price": 70, "line": "Sat outside the general store till the bus stopped coming.", "big": true},
	"find_drum_planter": {"price": 50, "line": "Painted by the kids at the old school in '83.", "big": true},
	"find_kero_lamp": {"price": 45, "line": "Lit a farmhouse kitchen before the power came through.", "big": false},
	"find_rail_lamp": {"price": 55, "line": "Swung on the platform when the line still ran to the coast.", "big": false},
	"find_tractor_seat": {"price": 40, "line": "A dairy farmer's milking stool, made from his old tractor.", "big": false},
	"find_cream_can": {"price": 35, "line": "Left at the farm gate for the cream truck every morning.", "big": false},
	"find_road_map": {"price": 40, "line": "The old highway before the motorway, from a servo window.", "big": false},
	"find_servo_clock": {"price": 50, "line": "Kept time over a counter for forty years. Still a bit slow.", "big": false},
	"find_cooler": {"price": 35, "line": "Went to every cricket match in the district.", "big": false},
	"find_phone_box": {"price": 120, "line": "Stood outside the post office till everyone had a mobile.", "big": true},
	"find_truck_grille": {"price": 80, "line": "Off a cattle truck that did the coast run for thirty years.", "big": true},
	"find_wagon_wheel": {"price": 60, "line": "Off a bullock dray that hauled logs down the range.", "big": true},
	"find_delivery_bike": {"price": 70, "line": "The butcher's boy rode it round town with the Saturday orders.", "big": true},
	"find_oil_rack": {"price": 50, "line": "Stood by the pumps till the servo went self-serve.", "big": false},
	"find_water_bag": {"price": 25, "line": "Hung off a bull bar on every trip to the coast.", "big": false},
	"find_thermos": {"price": 25, "line": "Kept a truckie's tea hot on the night run.", "big": false},
	"find_school_bell": {"price": 40, "line": "Rang the kids in at a one-teacher school up the range.", "big": false},
	"find_roo_sign": {"price": 55, "line": "Stood on the range road till a log truck clipped it.", "big": true},
	"find_hand_pump": {"price": 65, "line": "Pumped bore water for a farmhouse up the range.", "big": true},
	"find_traffic_light": {"price": 90, "line": "Stood at the only crossroads in town till '91.", "big": true},
	"find_post_box": {"price": 75, "line": "Emptied every Tuesday, outside the pub.", "big": true},
	"find_crossing_sign": {"price": 60, "line": "Warned the road of the cane train till the mill shut.", "big": true},
	"find_lunch_tin": {"price": 25, "line": "Went to the cane fields every day for forty years.", "big": false},
	"find_fruit_crate": {"price": 25, "line": "Carried pineapples down to the rail siding.", "big": false},
	"find_suitcase": {"price": 35, "line": "Left on the platform at the old station. Nobody came back for it.", "big": false},
	"find_tin_truck": {"price": 30, "line": "Somebody's Christmas present in '62. Still has its tray.", "big": false},
	"find_typewriter": {"price": 45, "line": "Typed the shire's letters for thirty years.", "big": false},
	"old_milk_crate": {"price": 10, "line": "There's always one more milk crate.", "big": false},
	"old_enamel_jug": {"price": 15, "line": "Chipped, but it pours.", "big": false},
	"old_kero_tin": {"price": 10, "line": "Empty. Bert checked.", "big": false},
	"old_teapot": {"price": 10, "line": "Pours a bit sideways.", "big": false},
	"old_hubcap": {"price": 15, "line": "Rolled off something on the range road.", "big": false},
	"old_cordial_bottle": {"price": 10, "line": "Green glass. Empty a long time.", "big": false},
	"old_fishing_reel": {"price": 15, "line": "Caught a few in the creek, apparently.", "big": false},
	"old_picture_frame": {"price": 10, "line": "The picture's long gone.", "big": false},
	"christmas_tree": {"price": 40, "line": "Grown up the range. Bert picks them himself.", "big": true},
	"wreath": {"price": 12, "line": "Gum leaves and gumnuts, wired up at Bert's counter.", "big": false},
	"tinsel": {"price": 10, "line": "Out of a box marked GOOD TINSEL.", "big": false},
	# Never for sale.
	"carved_kookaburra": {"price": 0, "line": "Carved in town, one for everybody.", "big": false},
}

# When a town build lights up, from its kind's lit: while the place is open, after dark, or by day (bunting, which is only
# seen in daylight).
const LIT_OPEN := "open"
const LIT_NIGHT := "night"
const LIT_DAY := "day"


static func is_town(item: String) -> bool:
	return ABOUT.has(item)


# Whether a build kind is from town: a town thing, or one of the shops' own displays.
static func is_town_build(what: String) -> bool:
	return Things.BUILDS.get(what, {}).get("in", "") == CATEGORY


static func is_big(item: String) -> bool:
	return ABOUT.get(item, {}).get("big", false)


static func is_find(item: String) -> bool:
	return item in FINDS


# "lornas", "berts", "rays", "cols" or "dots", as in Town.SHOPS, or "". Phone stock gives the shop that sells it.
static func shop_of(item: String) -> String:
	if item in LORNAS:
		return "lornas"
	if item in FINDS or item in ORDINARY or item in CHRISTMAS:
		return "berts"
	if item in RAYS:
		return "rays"
	if item in COLS:
		return "cols"
	if item in DOTS:
		return "dots"
	var business := business_of(item)
	return BUSINESSES.find_key(business) if business != "" else ""


# The phone business ("radio", "camping" or "seeds") whose stock this is, or "".
static func business_of(item: String) -> String:
	for shop: String in BUSINESSES:
		if Pages.BUSINESSES[BUSINESSES[shop]].sells.has(item):
			return BUSINESSES[shop]
	return ""


# Whether it's something Ray's, Col's or Dot's sells on the phone, so in person too.
static func is_phone_stock(item: String) -> bool:
	return business_of(item) != ""


# In dollars: a town thing's own price, or phone stock's phone price, so the two can never drift apart. 0 for anything else.
static func price(item: String) -> int:
	if ABOUT.has(item):
		return ABOUT[item].price
	var business := business_of(item)
	return Pages.BUSINESSES[business].sells[item] if business != "" else 0


static func is_plural(item: String) -> bool:
	return item in PLURAL


# Whether a town build is lit now, so it counts. One that needs no light always is.
static func is_lit(in_state: Dictionary, what: String, hour: float) -> bool:
	match Things.BUILDS.get(what, {}).get("lit", ""):
		LIT_OPEN:
			return not in_state.get("is_closed", false)
		LIT_NIGHT:
			return Rest.is_night(hour)
		LIT_DAY:
			return not Rest.is_night(hour)
	return true


# "the old bowser", "the neon OPEN sign", "the WELCOME board".
static func the(item: String) -> String:
	return "the " + _lowered(Things.ITEMS[item].name)


# "an old bowser", "a neon star", "a WELCOME board", "some bunting flags".
static func a(item: String) -> String:
	var words := _lowered(Things.ITEMS[item].name)
	if is_plural(item):
		return "some " + words
	return ("an " if words.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + words


# The name with its first letter lowered, unless its first word is all capitals, as a board's words are.
static func _lowered(name: String) -> String:
	var first := name.get_slice(" ", 0)
	if first.length() > 1 and first == first.to_upper():
		return name
	return name.left(1).to_lower() + name.substr(1)
