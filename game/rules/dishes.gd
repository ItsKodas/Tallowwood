class_name Dishes
extends RefCounted

# The kitchen: cold food made at a prep table from what we grow, kept in a fridge, and sold at a counter to hungry drivers.
# Each dish earns about twice what its crops would at the sign, so none wins.

const RECIPES := {
	"garden_salad": {"takes": {"lettuces": 1, "tomatoes": 1, "radishes": 1}, "gives": 5},
	"salad_sandwich": {"takes": {"loaves": 1, "lettuces": 1, "tomatoes": 2}, "gives": 6},
	"pumpkin_wrap": {"takes": {"wraps": 1, "pumpkins": 1, "tomatoes": 2}, "gives": 7},
	"fruit_cup": {"takes": {"strawberries": 4, "pineapples": 1}, "gives": 8},
}
const ALL := ["garden_salad", "salad_sandwich", "pumpkin_wrap", "fruit_cup"]
# One lot, standing at the table the whole time. Staff take half again as long.
const PREP_SECONDS := 8.0
const STAFF_SLOWER := 1.5
# Plates are carried by hand, not in a bag.
const PLATES := 2
# The queue goes straight out from a counter's front.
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
const NO_PLATE := "You need it on a plate in your hands. Take it from the fridge."
const NOBODY_ORDERED := "Nobody's ordered that."
const NOT_BEHIND := "Stand behind the counter to serve."
const BEATEN := "%s got there first."
const NOTHING_WAITING := "Nobody's waiting."


static func is_dish(item: String) -> bool:
	return RECIPES.has(item)


static func price(dish: String) -> int:
	return Things.ITEMS[dish].price


# Where customers stand: straight out from the counter's front, nearest first.
static func queue_spots(counter: Dictionary) -> Array:
	var out := []
	var out_from := Vector2.from_angle(Plot.angle_of(counter) - PI / 2.0)
	for i in QUEUE:
		out.append(Plot.middle_of(counter) + out_from * (0.95 + i * 0.75))
	return out


# Where whoever's serving stands.
static func behind(counter: Dictionary) -> Vector2:
	return Plot.middle_of(counter) - Vector2.from_angle(Plot.angle_of(counter) - PI / 2.0) * 0.85


# Nothing between the counter and its queue but open air or a serving window. Not a wall, and not a door.
static func has_open_front(state: Dictionary, counter: Dictionary) -> bool:
	var inside := Vector2i(Plot.middle_of(counter).floor())
	var outside := Vector2i(queue_spots(counter)[0].floor())
	if (outside - inside).length_squared() != 1:
		return true
	var wall: Dictionary = state.get("walls", {}).get(Edges.between(inside, outside), {})
	return wall.is_empty() or wall.what == "serving_window"


static func is_behind(counter: Dictionary, spot: Vector2) -> bool:
	return spot.distance_to(behind(counter)) < 0.6


# The counter a menu board is for: the nearest whose front is close enough, or 0.
static func counter_for(state: Dictionary, board: Dictionary) -> int:
	var best := 0
	var least := MENU_WITHIN
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "counter" and build.left <= 0:
			var far: float = queue_spots(build)[0].distance_to(Plot.middle_of(board))
			if far <= least:
				best = id
				least = far
	return best


const FRONT_SHUT := "Closed: the counter's front is walled in"


# Why a menu board isn't selling anything, or "" when it is.
static func why_closed(state: Dictionary, board: Dictionary) -> String:
	if not board.get("is_open", false):
		return "Closed: switched off"
	if board.get("menu", []).is_empty():
		return "Closed: nothing's on the menu"
	var counter := counter_for(state, board)
	if counter == 0:
		return "Closed: no counter near it"
	if not has_open_front(state, state.builds[counter]):
		return FRONT_SHUT
	return ""


# Why nobody can order at a counter, or "" when they can. The same test drivers use.
static func why_counter_closed(state: Dictionary, id: int) -> String:
	var counter: Dictionary = state.builds[id]
	if counter.left > 0:
		return "Closed: not finished"
	if not has_open_front(state, counter):
		return FRONT_SHUT
	if menu_at(state, id).is_empty():
		return "Closed. Open up at a menu board"
	return ""


# What's on sale at a counter: whatever's ticked on open boards for it.
static func menu_at(state: Dictionary, counter: int) -> Array:
	var out := []
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "menu_board" and build.left <= 0 and build.get("is_open", false) and counter_for(state, build) == counter:
			for dish in build.get("menu", []):
				if not dish in out:
					out.append(dish)
	return out
