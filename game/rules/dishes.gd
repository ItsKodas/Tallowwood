class_name Dishes
extends RefCounted

# The kitchen: cold food made at a prep table from what we grow, kept in a fridge, and sold at a counter or a service bell
# to hungry drivers.
# Each dish earns about twice what its crops would at the sign, so none wins.

const RECIPES := {
	"garden_salad": {"takes": {"lettuces": 1, "tomatoes": 1, "radishes": 1}, "gives": 5},
	"salad_sandwich": {"takes": {"loaves": 1, "lettuces": 1, "tomatoes": 2}, "gives": 6},
	"pumpkin_wrap": {"takes": {"wraps": 1, "pumpkins": 1, "tomatoes": 2}, "gives": 7},
	"fruit_cup": {"takes": {"strawberries": 4, "pineapples": 1}, "gives": 8},
	# Not sold: a lot of it is what the fryer cooks into hot chips.
	"cut_chips": {"takes": {"potatoes": 4}, "gives": 4},
}
# Sold on a plate, cold ones first: drivers' orders are packed by place in ALL, so new dishes are only ever added at the end.
const COLD := ["garden_salad", "salad_sandwich", "pumpkin_wrap", "fruit_cup"]
const HOT := ["hot_chips", "chicken_wings"]
const ALL := COLD + HOT
# What can be put on a menu and wanted; becomes ALL when the hotbox serves (step 3 Task 14).
const OFFERED := COLD
# Everything a kitchen makes: each dish, and each prep-table lot (cut chips). Staff and the Stocker never move these.
const MADE := {"garden_salad": true, "salad_sandwich": true, "pumpkin_wrap": true, "fruit_cup": true, "hot_chips": true,
	"chicken_wings": true, "cut_chips": true}
# Where a dish's plates are kept, and where it's made. A fried dish also says what goes in the fryer for it.
const ORDERS := {
	"garden_salad": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"salad_sandwich": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"pumpkin_wrap": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"fruit_cup": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"hot_chips": {"plates_in": ["hotbox"], "made_at": "fryer", "fried_from": "cut_chips"},
	"chicken_wings": {"plates_in": ["hotbox"], "made_at": "fryer", "fried_from": "wings"},
}
# How many of what goes in the fryer one batch of a fried dish takes from storage.
const BATCH := 4
# Staff wait out a bar of PREP_SECONDS * STAFF_SLOWER (45 seconds) for each lot, standing at the table the whole time. That's a
# little slower than one of us making it by hand, practised.
const PREP_SECONDS := 30.0
const STAFF_SLOWER := 1.5
# Players make a lot by hand on their own PC. The host never finishes one sooner than this, which is quicker than anyone really
# makes one, and ends one left sitting this long, so nobody holds a table by wandering off.
const HAND_SECONDS := 6.0
const HAND_LONGEST := 120.0
# Plates are carried by hand, not in a bag.
const PLATES := 2
# The queue goes straight out from a counter's or bell's front.
const QUEUE := 5
const MENU_WITHIN := 4.0
# Seconds at the front before they give up, and more for each place further back, and when there's somewhere good to sit.
const PATIENCE := 90.0
const PATIENCE_BACK := 25.0
const PATIENCE_SEAT := 30.0
const EATS_FOR := Vector2(30.0, 45.0)
# Hungry drivers at once, so the sign's customers still find room.
const MOST_PARKED := 4
# Each wants this many of the dishes, and stops if any's on the menu.
const WANTS := 2
# How near the prep table someone has to stay.
const STAYS_WITHIN := Homestead.REACH + Homestead.REACH_SLACK + 0.5

const RAN_OUT := "Something it needs was used up."
const NO_FRIDGE := "Nowhere to keep it. Put a fridge near the table, with room in it."
const MOVED_AWAY := "You walked away from the table."
const NOT_ON_MENU := "Nobody wants that today."
const HANDS_FULL := "Your hands are full. Two plates at most."
const NO_ROOM_FOR_LIGHT := "No room in your bag for the flashlight."
const NO_PLATE := "You need it on a plate in your hands. Take it from the fridge."
const NOBODY_ORDERED := "Nobody's ordered that."
const NOT_BEHIND := "Stand behind the counter to serve."
const NOT_BEHIND_BELL := "Stand behind the bell to serve."
const BEATEN := "%s got there first."
const NOTHING_WAITING := "Nobody's waiting."


# Sold on a plate. Cut chips are a lot made at a prep table, not a dish.
static func is_dish(item: String) -> bool:
	return item in ALL


static func is_hot(item: String) -> bool:
	return item in HOT


# The storage a dish's plates are kept in, nearest first ([] for what isn't a dish).
static func plates_in(dish: String) -> Array:
	return ORDERS.get(dish, {}).get("plates_in", [])


# The build a dish is made at ("" for none).
static func made_at(dish: String) -> String:
	return ORDERS.get(dish, {}).get("made_at", "")


# What the fryer cooks a hot dish from ("" for none).
static func fried_from(dish: String) -> String:
	return ORDERS.get(dish, {}).get("fried_from", "")


# What a batch of the dish takes from storage, for the Stocker: a recipe's own takes, or for a fried dish what its batch is
# fried from (through its recipe, if it has one).
static func takes(dish: String) -> Dictionary:
	if RECIPES.has(dish):
		return RECIPES[dish].takes
	var from := fried_from(dish)
	if from == "":
		return {}
	return RECIPES[from].takes if RECIPES.has(from) else {from: BATCH}


static func price(dish: String) -> int:
	return Things.ITEMS[dish].price


# Somewhere to serve from: a counter, or a bell anywhere but on a counter, which already serves. Unfinished ones too.
static func is_serving_spot(state: Dictionary, build: Dictionary) -> bool:
	if build.what == "counter":
		return true
	return build.what == "bell" and state.builds.get(build.get("on", 0), {}).get("what", "") != "counter"


# The finished serving spots.
static func serving_spots(state: Dictionary) -> Array:
	return state.builds.keys().filter(func(id): return state.builds[id].left <= 0 and is_serving_spot(state, state.builds[id]))


# The serving spot a build stands for: itself, or the counter a bell's on. 0 for anything else.
static func spot_for(state: Dictionary, id: int) -> int:
	var build: Dictionary = state.builds.get(id, {})
	if build.is_empty():
		return 0
	if is_serving_spot(state, build):
		return id
	return build.on if build.what == "bell" and build.get("on") is int else 0


# Which way its front faces. A bell on a window ledge is turned to face out when it's put there (faced).
static func _out_of(spot: Dictionary) -> Vector2:
	return Vector2.from_angle(Plot.angle_of(spot) - PI / 2.0)


# Where customers stand: straight out from the front, nearest first. A bell's line starts on the first tile clear of
# what it stands on.
static func queue_spots(state: Dictionary, spot: Dictionary) -> Array:
	var out := []
	var out_from := _out_of(spot)
	var is_bell: bool = spot.what == "bell"
	var first := _stand(state, spot, out_from, FRONT_GAP) if is_bell else Vector2.ZERO
	for i in QUEUE:
		out.append(first + out_from * i * 0.75 if is_bell else Plot.middle_of(spot) + out_from * (0.95 + i * 0.75))
	return out


# Where whoever's serving stands.
static func behind(state: Dictionary, spot: Dictionary) -> Vector2:
	if spot.what == "bell":
		return _stand(state, spot, -_out_of(spot), BACK_GAP)
	return Plot.middle_of(spot) - _out_of(spot) * 0.85


# How far past what a bell stands on its queue starts and its server stands, as a counter's are past the counter.
const FRONT_GAP := 0.65
const BACK_GAP := 0.55


# The middle of the first tile this way from a bell, past what it stands on by gap, that's clear of it: somewhere anyone
# can stand and walk to.
static func _stand(state: Dictionary, bell: Dictionary, way: Vector2, gap: float) -> Vector2:
	var under := _under(state, bell)
	var from: Vector2 = Plot.middle_of(bell)
	var far := _out_through(under, from, way) + gap
	var first := Vector2.INF
	for i in 12:
		var middle := Vector2(Vector2i((from + way * far).floor())) + Vector2.ONE * 0.5
		if first == Vector2.INF:
			first = middle
		if under.far_from(middle) >= Walking.ELBOW + 0.05:
			return middle
		far += 0.25
	return first


# What a bell stands on: the wall its window's in, its table, or the ground under itself.
static func _under(state: Dictionary, bell: Dictionary) -> Box:
	if bell.has("ledge"):
		return Box.of_rect(Edges.rect(bell.ledge))
	var table: Dictionary = state.builds.get(bell.get("on", 0), {})
	return Plot.box_of(table if Tops.TOPS.has(table.get("what", "")) else bell)


# How far a line goes from inside a box to its edge.
static func _out_through(box: Box, from: Vector2, way: Vector2) -> float:
	var at := (from - box.middle).rotated(-box.angle)
	var along := way.rotated(-box.angle)
	var out := INF
	for axis in 2:
		if not is_zero_approx(along[axis]):
			out = minf(out, (signf(along[axis]) * box.half[axis] - at[axis]) / along[axis])
	return maxf(out, 0.0) if out != INF else 0.0


# Nothing between the counter and its queue but open air or a serving window. Not a wall, and not a door. A bell's first
# spot also has to be somewhere to stand, with nothing built on it, and on a ledge the window is the opening.
static func has_open_front(state: Dictionary, counter: Dictionary) -> bool:
	if counter.what == "bell":
		return _bell_has_open_front(state, counter)
	var inside := Vector2i(Plot.middle_of(counter).floor())
	var outside := Vector2i(queue_spots(state, counter)[0].floor())
	if (outside - inside).length_squared() != 1:
		return true
	var wall: Dictionary = state.get("walls", {}).get(Edges.between(inside, outside), {})
	return wall.is_empty() or wall.what == "serving_window"


static func _bell_has_open_front(state: Dictionary, bell: Dictionary) -> bool:
	var first: Vector2 = queue_spots(state, bell)[0]
	if not _is_room_at(state, first):
		return false
	return bell.has("ledge") or _is_open_between(state, Plot.middle_of(bell), first)


# Whether someone can stand on this tile: on the land or the verge, with nothing solid built there.
static func _is_room_at(state: Dictionary, spot: Vector2) -> bool:
	if not Plot.can_walk_on(Vector2i(spot.floor())):
		return false
	for id in state.builds:
		var other: Dictionary = state.builds[id]
		if not Tops.rides(other) and Things.is_solid_build(other.what) and Plot.box_of(other).far_from(spot) < Walking.ELBOW:
			return false
	return true


# Whether a straight line crosses no wall but a serving window. Across a corner, either way round will do.
static func _is_open_between(state: Dictionary, from: Vector2, to: Vector2) -> bool:
	var open := func(one: Vector2i, other: Vector2i) -> bool:
		var wall: Dictionary = state.get("walls", {}).get(Edges.between(one, other), {})
		return wall.is_empty() or wall.what == "serving_window"
	var cell := Vector2i(from.floor())
	var steps := ceili(from.distance_to(to) / 0.05)
	for i in range(1, steps + 1):
		var next := Vector2i(from.lerp(to, float(i) / steps).floor())
		if next == cell:
			continue
		if (next - cell).length_squared() == 1:
			if not open.call(cell, next):
				return false
		else:
			var one := Vector2i(next.x, cell.y)
			var other := Vector2i(cell.x, next.y)
			if not (open.call(cell, one) and open.call(one, next) or open.call(cell, other) and open.call(other, next)):
				return false
		cell = next
	return true


static func is_behind(state: Dictionary, counter: Dictionary, spot: Vector2) -> bool:
	return spot.distance_to(behind(state, counter)) < 0.6


# A bell on a window ledge faces out of the building: away from the side with a floor, or else from the side with a roof.
# With nothing to tell them apart it stays as it's turned. Anything else comes back as it is.
static func faced(state: Dictionary, build: Dictionary) -> Dictionary:
	if build.get("what") != "bell" or not build.get("ledge") is Vector2i:
		return build
	var both := Edges.sides(build.ledge)
	var inside := -1
	for field in ["floors", "roofs"]:
		var has: Array = both.map(func(cell): return state.get(field, {}).has(cell))
		if inside < 0 and has[0] != has[1]:
			inside = 0 if has[0] else 1
	if inside < 0:
		return build
	var out := Vector2(both[1 - inside] - both[inside])
	var angle := posmod(roundi(rad_to_deg(out.angle() + PI / 2.0)), 360)
	return build.merged({"angle": angle, "turn": Plot.anywhere(build.what, build.at, angle).turn}, true)


# The serving spot a menu board is for: the nearest whose front is close enough, or 0. among, when given, is every id worth
# looking at, in the order the builds are in.
static func counter_for(state: Dictionary, board: Dictionary, among: Variant = null) -> int:
	var best := 0
	var least := MENU_WITHIN
	for id in state.builds if among == null else among:
		var build: Dictionary = state.builds[id]
		if build.left <= 0 and is_serving_spot(state, build):
			var far: float = queue_spots(state, build)[0].distance_to(Plot.middle_of(board))
			if far <= least:
				best = id
				least = far
	return best


# Every finished serving spot whose front is close enough to a menu board, nearest first. It's for the nearest (counter_for).
static func spots_near(state: Dictionary, board: Dictionary) -> Array:
	var near := serving_spots(state).filter(func(id): return queue_spots(state, state.builds[id])[0].distance_to(Plot.middle_of(board)) <= MENU_WITHIN)
	near.sort_custom(func(a, b): return queue_spots(state, state.builds[a])[0].distance_to(Plot.middle_of(board)) < queue_spots(state, state.builds[b])[0].distance_to(Plot.middle_of(board)))
	return near


const FRONT_SHUT := "Closed: the counter's front is walled in"
const BELL_FRONT_SHUT := "Closed: nowhere to queue in front"
const BELL_BACK_SHUT := "Closed: nowhere to stand behind it"


# Why a menu board isn't selling anything, or "" when it is.
static func why_closed(state: Dictionary, board: Dictionary) -> String:
	if not board.get("is_open", false):
		return "Closed: switched off"
	if board.get("menu", []).is_empty():
		return "Closed: nothing's on the menu"
	var counter := counter_for(state, board)
	if counter == 0:
		return "Closed: no counter or bell near it"
	if not has_open_front(state, state.builds[counter]):
		return _front_shut(state.builds[counter])
	if not has_room_behind(state, state.builds[counter]):
		return BELL_BACK_SHUT
	return ""


# Why nobody can order at a counter or bell, or "" when they can. The same test drivers use.
static func why_counter_closed(state: Dictionary, id: int) -> String:
	var counter: Dictionary = state.builds[id]
	if counter.left > 0:
		return "Closed: not finished"
	if not has_open_front(state, counter):
		return _front_shut(counter)
	if not has_room_behind(state, counter):
		return BELL_BACK_SHUT
	if menu_at(state, id).is_empty():
		return "Closed. Open up at a menu board"
	return ""


# Whether whoever serves at a bell has somewhere to stand. A counter's is as it always was: not checked.
static func has_room_behind(state: Dictionary, spot: Dictionary) -> bool:
	return spot.what != "bell" or _is_room_at(state, behind(state, spot))


static func _front_shut(spot: Dictionary) -> String:
	return BELL_FRONT_SHUT if spot.what == "bell" else FRONT_SHUT


# What's on sale at a counter or bell: whatever's ticked on open boards for it.
static func menu_at(state: Dictionary, counter: int) -> Array:
	var out := []
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "menu_board" and build.left <= 0 and build.get("is_open", false) and counter_for(state, build) == counter:
			for dish in build.get("menu", []):
				if not dish in out:
					out.append(dish)
	return out
