class_name Town
extends RefCounted

# Tallowwood's main street, as fixed data in the stop's own format. It's never in the shared state: layout() builds it once for
# everyone. It's drawn at local cells 0..SIZE, and the host keeps people in town at OFFSET plus their place in it.

# Where a person is: at the stop, in the cab, or in town. A person with no where is at the stop.
const STOP := "stop"
const RIDING := "riding"
const IN_TOWN := "town"

const NAME := "Tallowwood"
# Local cells, inside Plot.SIZE so the shader maps hold it.
const SIZE := Vector2i(64, 40)
# The host's town is this far along from the stop, so every reach, serving and blocking check at the stop is too far.
const OFFSET := Vector2(1000.0, 0.0)
const RIDING_SPOT := Vector2(-500.0, 0.0)
# The cab at the town rank, facing along +x: in the middle of the main street, in front of Bert's, its box clear of the
# verandah posts.
const RANK := Vector2(31.0, 19.0)
# Cabs drive along the street here, in their own half of it and out from the kerb the rank is at.
const CAB_LANE := 20.25
# One for each player, nearest first, on the north footpath beside the rank, as Plot.START_SPOTS: clear of the verandah posts
# and of the cells in front of the doors, and at least Taxi.LANDS_APART from each other, so ten friends land on ten spots.
const ARRIVES: Array[Vector2] = [
	Vector2(31.0, 17.4), Vector2(30.0, 17.4), Vector2(32.0, 17.4), Vector2(29.0, 17.4), Vector2(33.0, 17.4),
	Vector2(30.5, 16.45), Vector2(31.5, 16.45), Vector2(29.5, 16.45), Vector2(28.5, 16.45), Vector2(33.5, 16.45),
]
# Open from OPENS to SHUTS, in hours of the day.
const OPENS := 9.0
const SHUTS := 17.0

# Builds here are numbered from this, their own numbering and never the stop's.
const FIRST_ID := 1000000

# The phone business behind Ray's, Col's and Dot's is TownStock.BUSINESSES, and their name and short are the phone's. painted
# is what's on the verandah's sign, when it isn't the name in capitals.
const SHOPS := {
	"lornas": {"name": "Lorna's Signs & Neon", "short": "Lorna's", "rect": Rect2i(18, 8, 8, 8), "keeper": "Lorna",
		"hellos": ["Have a look around, love.", "Mind the cords, they're live.", "Everything's lit up for you to see."]},
	"berts": {"name": "Bert's Old Wares", "short": "Bert's", "rect": Rect2i(28, 7, 10, 9), "keeper": "Bert",
		"hellos": ["G'day. Everything's got a story.", "Have a squiz. No rush.", "Some of this lot's older than me."]},
	"rays": {"name": "Ray's Radio & Repairs", "short": "Ray's", "rect": Rect2i(40, 8, 8, 8), "keeper": "Ray", "painted": "RAY'S RADIO",
		"hellos": ["G'day. Every set in here's been off and on again.", "They all come tuned and ready to go.", "Mind the valves. They get hot."]},
	"cols": {"name": "Col's Camping & Disposals", "short": "Col's", "rect": Rect2i(4, 8, 12, 8), "keeper": "Col",
		"hellos": ["Good on ya for coming in.", "Tested every one of these on a long walk to nowhere.", "Packs, swags and billies. Take your time."]},
	"dots": {"name": "Dot's Seeds & Sprouts", "short": "Dot's", "rect": Rect2i(50, 8, 10, 8), "keeper": "Dot",
		"hellos": ["Hello, love. If it grows, I've got it.", "If something won't grow, come and tell me about it.", "Lovely to see a face. Have a look round."]},
}
# Where each shop's door is, along its front.
const DOORS := {"lornas": 21, "berts": 32, "rays": 45, "cols": 9, "dots": 54}
# Shopfronts with no door, at the two ends of the street, for looks only: {rect, words}, and neon for the sign on the false front.
const FACADES := [
	{"rect": Rect2i(0, 8, 4, 8), "words": "BARBER", "neon": "neon_star"},
	{"rect": Rect2i(60, 8, 4, 8), "words": "DRAPER"},
]
# The shop whose false front the neon kookaburra's on.
const NEON_ON := "rays"

# The street, which TownGround draws. Rows of cells along x.
const BITUMEN := Rect2i(0, 18, 64, 6)
const FOOTPATHS: Array[Rect2i] = [Rect2i(0, 16, 64, 2), Rect2i(0, 24, 64, 2)]
# The TALLOWWOOD sign's middle: on the grass across the road, between the bench and the gum, where the cab drives past it as it
# pulls in (see CabLook.ALONG_FROM). Its board runs along SIGN_ALONG, so it faces the town's camera as Main first turns it (see
# Main.TOWN_TURN), and its two posts are SIGN_LONG apart less a little at each end.
const SIGN := Vector2(21.0, 27.6)
const SIGN_ALONG := Vector2(0.70710678, 0.70710678)
const SIGN_LONG := 4.6
const SIGN_POST := Vector2(0.1, 0.1)
const GUMS: Array[Vector2] = [Vector2(6.5, 25.5), Vector2(24.5, 25.5), Vector2(34.5, 25.5), Vector2(54.5, 25.5)]
const BENCHES: Array[Vector2i] = [Vector2i(14, 25), Vector2i(44, 25)]
# Things out on the street for looks only: one of Col's camp chairs, across the road from his shop, facing it. Nothing here's
# for sale, and F never picks it.
const ON_SHOW := [{"what": "camp_chair", "cell": Vector2i(11, 25), "turn": 0}]
# The strings of bunting across the street: the x of each, by Col's and by Dot's, clear of the rank and the benches. Each runs
# from the verandah's sign to a pole at the back of the south footpath.
const BUNTING_ACROSS: Array[float] = [12.5, 52.5]
const BUNTING_POLE_Y := 25.85
const BUNTING_POLE := Vector2(0.08, 0.08)
# The verandahs' timber posts stand along the kerb side of the north footpath, this far apart at most, and this big.
const POSTS_EVERY := 3.0
const POST_Y := 17.9
const POST := Vector2(0.11, 0.11)

# What Lorna shows, in display order: four shelves along the north wall, two on the east wall, then two tables.
const LORNAS_SHOWS: Array[String] = ["neon_open", "neon_leaf", "neon_kookaburra", "neon_star", "neon_arrow", "board_welcome", "board_drive_safe", "board_roos"]
# What each shop shows, display by display, in display order. Bert's changes, so it's in the state (see TownTrade).
const SHOWS := {
	"lornas": LORNAS_SHOWS,
	# Two shelves on the north wall, then two tables.
	"rays": ["wireless", "valve_radio", "wireless", "valve_radio"],
	# Two shelves on the north wall, then three floor spots.
	"cols": ["day_pack", "hiking_pack", "camp_chair", "bunting", "canvas_awning"],
	# Five shelves on the north wall and one on each side wall, a table, a floor spot, then a second shelf on the east wall. The
	# last four came with the seasons: a third shelf there, two tables, and a second shelf on the west wall.
	"dots": ["radish_seeds", "lettuce_seeds", "tomato_seeds", "strawberry_runners", "pumpkin_seeds", "pineapple_tops", "seed_potatoes",
		"pot_fern", "pot_frangipani", "wheat_seeds", "beetroot_seeds", "corn_seeds", "watermelon_seeds", "sweet_potato_slips"],
}
# A display is two tiles long and one deep, like the radio's table.
const DISPLAY := Vector2i(2, 1)

static var _layout := {}
static var _blocked: Obstacles = null


static func to_sim(local: Vector2) -> Vector2:
	return local + OFFSET


static func to_local(sim: Vector2) -> Vector2:
	return sim - OFFSET


static func is_town_spot(sim: Vector2) -> bool:
	return Rect2(OFFSET, Vector2(SIZE)).has_point(sim)


# Where anyone in town can stand, in local cells.
static func can_walk(local: Vector2) -> bool:
	return Rect2(Vector2.ZERO, Vector2(SIZE)).has_point(local)


static func is_open(hour: float) -> bool:
	return OPENS <= hour and hour < SHUTS


# The shop whose floor has this spot, or "".
static func shop_at(local: Vector2) -> String:
	for key in SHOPS:
		if SHOPS[key].rect.has_point(Vector2i(local.floor())):
			return key
	return ""


# The words painted on a shop's verandah sign.
static func painted(shop: String) -> String:
	return SHOPS[shop].get("painted", SHOPS[shop].name.to_upper())


# The shop in town for a phone business ("rays" for "radio"), or "".
static func shop_for(business: String) -> String:
	for shop: String in TownStock.BUSINESSES:
		if TownStock.BUSINESSES[shop] == business:
			return shop
	return ""


# The ids of the display builds in a shop, in slot order for Bert's.
static func displays(shop: String) -> Array[int]:
	var out: Array[int] = []
	var builds: Dictionary = layout().builds
	for id: int in builds:
		if builds[id].get("shop", "") == shop:
			out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return builds[a].get("slot", a) < builds[b].get("slot", b))
	return out


# The shop's counter build.
static func counter(shop: String) -> int:
	var builds: Dictionary = layout().builds
	for id: int in builds:
		if builds[id].what == "counter" and shop_at(Vector2(Plot.middle_of(builds[id]))) == shop:
			return id
	return -1


# The build of a thing that's on show on the street, or -1.
static func on_show(what: String) -> int:
	var builds: Dictionary = layout().builds
	for id: int in builds:
		if builds[id].what == what and builds[id].get("on_show", false):
			return id
	return -1


# Where its keeper stands, behind the counter.
static func keeper_spot(shop: String) -> Vector2:
	var build: Dictionary = layout().builds[counter(shop)]
	return Plot.middle_of(build) - Vector2(Plot.side_way("front", build.turn)) * 0.85


# The tiles of a display, a counter or a thing on show. A display's size is the same for both kinds, so this works before
# they're in Things.
static func area_of(build: Dictionary) -> Rect2i:
	if build.what == "counter" or build.get("on_show", false):
		return Plot.area(build)
	return Rect2i(build.cell, Vector2i(DISPLAY.y, DISPLAY.x) if build.turn % 2 == 1 else DISPLAY)


# The row of tiles in front of it, where people stand.
static func front_cells(build: Dictionary) -> Array[Vector2i]:
	var rect := area_of(build)
	return Plot.cells(Rect2i(rect.position + Plot.side_way("front", build.turn) * rect.size, rect.size))


static func layout() -> Dictionary:
	if _layout.is_empty():
		_layout = _make()
	return _layout


# What nobody can walk through in town, the town's edge included: a ring of tiles round SIZE, as it's drawn inside the stop's
# frame, where walking alone would go as far as Plot.can_wander_to.
static func blocked() -> Obstacles:
	if _blocked == null:
		_blocked = Plot.blocked(layout())
		for gum in GUMS:
			_blocked.grown[Vector2i(gum.floor())] = "gum"
		for cell in Plot.cells(Rect2i(Vector2i(-1, -1), SIZE + Vector2i(2, 2))):
			if not Rect2i(Vector2i.ZERO, SIZE).has_point(cell):
				_blocked.cells[cell] = true
		var posts := posts()
		for i in posts.size():
			_blocked.add_box(-1 - i, Box.of(posts[i], POST))
		var sign_posts := sign_posts()
		for i in sign_posts.size():
			_blocked.add_box(-1 - posts.size() - i, Box.of(sign_posts[i], SIGN_POST))
		var poles := bunting_poles()
		for i in poles.size():
			_blocked.add_box(-1 - posts.size() - sign_posts.size() - i, Box.of(poles[i], BUNTING_POLE))
	return _blocked


# Where the pole at the south end of each string of bunting stands.
static func bunting_poles() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for x in BUNTING_ACROSS:
		out.append(Vector2(x, BUNTING_POLE_Y))
	return out


# Where the TALLOWWOOD sign's two posts stand.
static func sign_posts() -> Array[Vector2]:
	var far := SIGN_LONG / 2.0 - 0.25
	return [SIGN - SIGN_ALONG * far, SIGN + SIGN_ALONG * far]


# Where each verandah's posts stand: at both ends of it and evenly between, no more than POSTS_EVERY apart.
static func posts() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for rect: Rect2i in street().verandahs:
		var many := maxi(ceili(rect.size.x / POSTS_EVERY), 1)
		for i in many + 1:
			out.append(Vector2(lerpf(rect.position.x + 0.15, rect.end.x - 0.15, float(i) / many), POST_Y))
	return out


# What TownGround draws that isn't in layout().
static func street() -> Dictionary:
	var verandahs: Array[Rect2i] = []
	var facades := []
	for key in SHOPS:
		var rect: Rect2i = SHOPS[key].rect
		verandahs.append(Rect2i(rect.position.x, 16, rect.size.x, 2))
	for facade in FACADES:
		verandahs.append(Rect2i(facade.rect.position.x, 16, facade.rect.size.x, 2))
		facades.append(facade.duplicate())
	return {"bitumen": BITUMEN, "footpaths": FOOTPATHS.duplicate(), "verandahs": verandahs, "facades": facades, "sign": SIGN,
		"gums": GUMS.duplicate(), "neon": SHOPS[NEON_ON].rect}


static func _make() -> Dictionary:
	var out := {"floors": {}, "walls": {}, "roofs": {}, "builds": {}, "wild": {}, "soil": {}, "plans": {}, "wanted": {}, "strings": {}}
	var next := [FIRST_ID]
	for key in SHOPS:
		_building(out, SHOPS[key].rect, DOORS[key])
	for facade in FACADES:
		_building(out, facade.rect, -1)
	# Lorna's.
	_shows(out, next, "lornas", [["town_shelf", Vector2i(18, 8), 2], ["town_shelf", Vector2i(20, 8), 2], ["town_shelf", Vector2i(22, 8), 2],
		["town_shelf", Vector2i(24, 8), 2], ["town_shelf", Vector2i(25, 10), 3], ["town_shelf", Vector2i(25, 12), 3],
		["town_table", Vector2i(18, 11), 2], ["town_table", Vector2i(20, 11), 2]])
	_add(out, next, "counter", Vector2i(23, 13), 2, {})
	# Bert's: three shelves on the north wall, and three floor spots, where his big finds stand.
	for i in 3:
		_add(out, next, "town_shelf", Vector2i(29 + i * 3, 7), 2, {"shop": "berts", "slot": i})
	for i in 3:
		_add(out, next, "town_floor", Vector2i(29 + i * 3, 10), 2, {"shop": "berts", "slot": 3 + i})
	# The counter's near the door, so Bert says hello as I come in (TownFolk.HELLO_WITHIN).
	_add(out, next, "counter", Vector2i(34, 13), 2, {})
	for cell in BENCHES:
		_add(out, next, "bench", cell, 0, {})
	# Step 2's shops come after, so step 1's builds keep their ids.
	# Ray's: wirelesses and valve radios, on two shelves on the north wall and two tables, with the counter by the door.
	_shows(out, next, "rays", [["town_shelf", Vector2i(41, 8), 2], ["town_shelf", Vector2i(44, 8), 2], ["town_table", Vector2i(41, 11), 2],
		["town_table", Vector2i(44, 11), 2]])
	_add(out, next, "counter", Vector2i(46, 13), 2, {})
	# Col's: packs on two shelves on the north wall, and the chair, the bunting and the awning standing on three floor spots, with
	# the counter near the door.
	_shows(out, next, "cols", [["town_shelf", Vector2i(5, 8), 2], ["town_shelf", Vector2i(8, 8), 2], ["town_floor", Vector2i(5, 11), 2],
		["town_floor", Vector2i(8, 11), 2], ["town_floor", Vector2i(13, 11), 2]])
	_add(out, next, "counter", Vector2i(11, 13), 2, {})
	# Dot's: seeds round the walls, the fern on a table and the frangipani on a floor spot, with the counter east of the door,
	# where Ray's front doesn't hide it from the street.
	var dots := []
	for i in 5:
		dots.append(["town_shelf", Vector2i(50 + i * 2, 8), 2])
	dots.append_array([["town_shelf", Vector2i(50, 10), 1], ["town_shelf", Vector2i(59, 10), 3], ["town_table", Vector2i(52, 11), 2],
		["town_floor", Vector2i(54, 11), 2]])
	_shows(out, next, "dots", dots)
	_add(out, next, "counter", Vector2i(56, 13), 2, {})
	# What's on show on the street comes after every shop's own, so those keep their ids.
	for one in ON_SHOW:
		_add(out, next, one.what, one.cell, one.turn, {"on_show": true})
	# Bert's moulds, on shelves of their own along his east wall, apart from his finds, which change. Late, so everything before
	# keeps its id. They've no slot, so they come after his six in displays().
	for one: Array in [["pickaxe_mould", 11], ["axe_mould", 13], ["scythe_mould", 8]]:
		_add(out, next, "town_shelf", Vector2i(37, one[1]), 3, {"shop": "berts", "shows": one[0]})
	# Dot's wheat seeds, on a shelf of their own south of the seed potatoes, where Ray's front never hides it. Last, for the
	# same reason.
	_add(out, next, "town_shelf", Vector2i(59, 12), 3, {"shop": "dots", "shows": "wheat_seeds"})
	# Bert's mould for an iron pickaxe, across from his others, on his west wall. After Dot's, for the same reason.
	_add(out, next, "town_shelf", Vector2i(28, 12), 1, {"shop": "berts", "shows": "iron_pickaxe_mould"})
	# Dot's seeds that came with the seasons, last for the same reason. The packets are where their fronts face the camera: under
	# the wheat, in line with the fern and behind the counter. The slips look the same all round, so they're on the west wall.
	for one: Array in [["town_shelf", Vector2i(59, 14), 3, "beetroot_seeds"], ["town_table", Vector2i(52, 13), 2, "corn_seeds"],
			["town_table", Vector2i(56, 10), 2, "watermelon_seeds"], ["town_shelf", Vector2i(50, 12), 1, "sweet_potato_slips"]]:
		_add(out, next, one[0], one[1], one[2], {"shop": "dots", "shows": one[3]})
	return out


# A shop's displays, each [what, cell, turn], showing SHOWS[shop] in order.
static func _shows(out: Dictionary, next: Array, shop: String, displays: Array) -> void:
	for i in displays.size():
		_add(out, next, displays[i][0], displays[i][1], displays[i][2], {"shop": shop, "shows": SHOWS[shop][i]})


static func _add(out: Dictionary, next: Array, what: String, cell: Vector2i, turn: int, more: Dictionary) -> void:
	var build := {"what": what, "cell": cell, "turn": turn, "left": 0}
	build.merge(more)
	out.builds[next[0]] = build
	next[0] += 1


# Floor, roof and walls round a rect. Its front is the south side, along y 16. door is the x of its door, or -1 for none.
static func _building(out: Dictionary, rect: Rect2i, door: int) -> void:
	for cell in Plot.cells(rect):
		out.floors[cell] = {"what": "timber_floor", "drew": "", "built": ""}
		out.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": ""}
		for side in Plot.SIDES:
			if rect.has_point(cell + side):
				continue
			var what := "timber_wall"
			if side == Vector2i.DOWN:
				if cell.x == door:
					what = "door"
				elif cell.x != rect.position.x and cell.x != rect.end.x - 1:
					what = "timber_glass_window"
			out.walls[Edges.between(cell, cell + side)] = {"what": what, "drew": "", "built": ""}
