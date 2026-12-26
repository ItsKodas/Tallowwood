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
	"beetroot_salad": {"takes": {"lettuces": 1, "radishes": 1, "beetroot": 1}, "gives": 5},
	"corn_salad": {"takes": {"sweet_corn": 4, "tomatoes": 1}, "gives": 5},
	"beetroot_sandwich": {"takes": {"loaves": 1, "lettuces": 1, "beetroot": 2}, "gives": 6},
	"melon_cup": {"takes": {"watermelons": 1, "pineapples": 1}, "gives": 8},
	"cut_sweet_chips": {"takes": {"sweet_potatoes": 4}, "gives": 4},
}
# Sold on a plate, cold ones first, then those that came with the seasons: drivers' orders are packed by place in ALL, so new dishes are
# only ever added at the end.
const _FIRST_COLD := ["garden_salad", "salad_sandwich", "pumpkin_wrap", "fruit_cup"]
const _FIRST_HOT := ["hot_chips", "chicken_wings"]
const _LATER_COLD := ["beetroot_salad", "corn_salad", "beetroot_sandwich", "melon_cup"]
const _LATER_HOT := ["sweet_chips"]
const COLD := _FIRST_COLD + _LATER_COLD
const HOT := _FIRST_HOT + _LATER_HOT
const ALL := _FIRST_COLD + _FIRST_HOT + _LATER_COLD + _LATER_HOT
# What's cut at a prep table for the fryer. Not sold.
const CUT := ["cut_chips", "cut_sweet_chips"]
# Everything a kitchen makes: each dish, and each prep-table lot (CUT). Staff and the Stocker never move these.
const MADE := {"garden_salad": true, "salad_sandwich": true, "pumpkin_wrap": true, "fruit_cup": true, "hot_chips": true,
	"chicken_wings": true, "cut_chips": true, "beetroot_salad": true, "corn_salad": true, "beetroot_sandwich": true, "melon_cup": true,
	"sweet_chips": true, "cut_sweet_chips": true}
# Where a dish's plates are kept, and where it's made. A fried dish also says what goes in the fryer for it.
const ORDERS := {
	"garden_salad": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"salad_sandwich": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"pumpkin_wrap": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"fruit_cup": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"hot_chips": {"plates_in": ["hotbox"], "made_at": "fryer", "fried_from": "cut_chips"},
	"chicken_wings": {"plates_in": ["hotbox"], "made_at": "fryer", "fried_from": "wings"},
	"beetroot_salad": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"corn_salad": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"beetroot_sandwich": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"melon_cup": {"plates_in": ["fridge"], "made_at": "prep_table"},
	"sweet_chips": {"plates_in": ["hotbox"], "made_at": "fryer", "fried_from": "cut_sweet_chips"},
}
# How many of what goes in the fryer one batch of a fried dish takes from storage.
const BATCH := 4
# Staff wait out a bar of PREP_SECONDS * STAFF_SLOWER (45 seconds) for each lot when they're new to it, and less as they learn (Skills.MAKES),
# standing at the table the whole time. That's always a little slower than one of us making it by hand, practised.
const PREP_SECONDS := 30.0
const STAFF_SLOWER := 1.5
# About how long staff take over a dish for someone at the front with none made: that bar, and walking to the table and back
# with it, 5 to 11 seconds in a kitchen of the usual size, with a little over. It goes by somebody new, so nobody's kept waiting who can't. See
# Traffic.adds_meal.
const STAFF_MAKE_IN := PREP_SECONDS * STAFF_SLOWER + 15.0
# Players make a lot by hand on their own PC. The host never finishes one sooner than this, which is quicker than anyone really
# makes one, and ends one left sitting this long, so nobody holds a table by wandering off.
const HAND_SECONDS := 6.0
const HAND_LONGEST := 120.0
# Plates are carried by hand, not in a bag.
const PLATES := 2
# The queue goes straight out from a counter's or bell's front.
const QUEUE := 5
# Seconds at the front before they give up, and more for each place further back, and when there's somewhere good to sit.
const PATIENCE := 90.0
const PATIENCE_BACK := 25.0
const PATIENCE_SEAT := 30.0
const EATS_FOR := Vector2(30.0, 45.0)
# Hungry drivers at once, so the sign's customers still find room.
const MOST_PARKED := 4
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


# What one go at its station takes: a recipe's takes, or one of what a fried dish is fried from (the fryer takes 1 to 4).
# {} for anything else. The oven's dishes will say theirs here too.
static func made_from(dish: String) -> Dictionary:
	if RECIPES.has(dish):
		return RECIPES[dish].takes
	var from := fried_from(dish)
	return {from: 1} if from != "" else {}


static var _makers: Array = []


# Every build a dish in ORDERS is made at, once each, in ORDERS order.
static func makers() -> Array:
	if _makers.is_empty():
		for dish in ORDERS:
			var at := made_at(dish)
			if at != "" and not at in _makers:
				_makers.append(at)
	return _makers


# What a batch of the dish takes from storage, for the Stocker: a recipe's own takes, or for a fried dish what its batch is
# fried from (through its recipe, if it has one).
static func takes(dish: String) -> Dictionary:
	if RECIPES.has(dish):
		return RECIPES[dish].takes
	var from := fried_from(dish)
	if from == "":
		return {}
	return RECIPES[from].takes if RECIPES.has(from) else {from: BATCH}


# How many a lot of what it takes makes.
static func gives(dish: String) -> int:
	if RECIPES.has(dish):
		return RECIPES[dish].gives
	var from := fried_from(dish)
	return RECIPES[from].gives if RECIPES.has(from) else BATCH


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
	return Plot.can_walk_on(Vector2i(spot.floor())) and _built_at(state, spot) == ""


# Nothing built is long enough to be in the way of a spot this many tiles from its middle.
const CANT_REACH := 8.0


# The first solid thing built where someone would stand, or "".
static func _built_at(state: Dictionary, spot: Vector2) -> String:
	for id in state.builds:
		var other: Dictionary = state.builds[id]
		if Plot.middle_of(other).distance_squared_to(spot) > CANT_REACH * CANT_REACH:
			continue
		if not Tops.rides(other) and Things.is_solid_build(other.what) and Plot.box_of(other).far_from(spot) < Walking.ELBOW:
			return other.what
	return ""


# What's shutting a counter or bell that has something in its way, for the sign over it: {"at": where someone should be able to
# stand, "says"}, with "wall", the edge it's on, when it's a wall, or {} when nothing's in the way.
static func in_the_way(state: Dictionary, id: int) -> Dictionary:
	var spot: Dictionary = state.builds[id]
	var is_front := not has_open_front(state, spot)
	if not is_front and has_room_behind(state, spot):
		return {}
	var at: Vector2 = queue_spots(state, spot)[0] if is_front else behind(state, spot)
	var where := "in front" if is_front else "behind"
	# A counter only minds walls, and nobody minds what's behind one.
	var what := _built_at(state, at) if spot.what == "bell" else ""
	var called: String = Things.BUILDS[what].name if what != "" else ""
	if called == "" and is_front and Plot.can_walk_on(Vector2i(at.floor())):
		var wall: Variant = _wall_between(state, Plot.middle_of(spot), at)
		if wall != null:
			return {"at": at, "wall": wall, "says": "Front blocked: %s" % Things.PIECES[state.walls[wall].what].name}
	return {"at": at, "says": "%s blocked: %s" % ["Front" if is_front else "Back", called] if called != "" else "No room %s" % where}


# The edge of the first wall a straight line comes to that isn't a serving window, or null.
static func _wall_between(state: Dictionary, from: Vector2, to: Vector2) -> Variant:
	var cell := Vector2i(from.floor())
	var steps := ceili(from.distance_to(to) / 0.05)
	for i in range(1, steps + 1):
		var next := Vector2i(from.lerp(to, float(i) / steps).floor())
		if next == cell:
			continue
		# Across a corner, either way round has something in it.
		for corner: Vector2i in [Vector2i(next.x, cell.y), Vector2i(cell.x, next.y)]:
			for pair in [[cell, corner], [corner, next]]:
				var edge := Edges.between(pair[0], pair[1])
				var wall: Dictionary = {} if pair[0] == pair[1] else state.get("walls", {}).get(edge, {})
				if not wall.is_empty() and wall.what != "serving_window":
					return edge
		cell = next
	return null


# Whether a straight line crosses no wall but a serving window (or no wall at all, without windows). Across a corner,
# either way round will do.
static func _is_open_between(state: Dictionary, from: Vector2, to: Vector2, windows := true) -> bool:
	var open := func(one: Vector2i, other: Vector2i) -> bool:
		var wall: Dictionary = state.get("walls", {}).get(Edges.between(one, other), {})
		return wall.is_empty() or windows and wall.what == "serving_window"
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


# Standing where whoever's serving stands: on that one tile. Staff serve from there.
static func is_behind(state: Dictionary, counter: Dictionary, spot: Vector2) -> bool:
	return spot.distance_to(behind(state, counter)) < 0.6


# A player near enough to serve: on the server's side, past BEHIND_FROM back from its middle, and within SERVES_WITHIN of
# where the server stands, so the tiles either side and the row behind do as well as the very tile. Never through a wall.
const SERVES_WITHIN := 1.5
const BEHIND_FROM := 0.3


static func can_serve_from(state: Dictionary, counter: Dictionary, spot: Vector2) -> bool:
	if is_behind(state, counter, spot):
		return true
	var back := behind(state, counter)
	if spot.distance_to(back) >= SERVES_WITHIN:
		return false
	var middle := Plot.middle_of(counter)
	return (spot - middle).dot((middle - back).normalized()) < -BEHIND_FROM and _is_open_between(state, spot, back, false)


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


const SWITCHED_OFF := "Closed. Open it in Business"
const FRONT_SHUT := "Closed: the counter's front is walled in"
const BELL_FRONT_SHUT := "Closed: nowhere to queue in front"
const BELL_BACK_SHUT := "Closed: nowhere to stand behind it"


# Why nobody can order at a counter or bell, or "" when they can. The same test drivers use.
static func why_counter_closed(state: Dictionary, id: int) -> String:
	var counter: Dictionary = state.builds[id]
	if counter.left > 0:
		return "Closed: not finished"
	if not has_open_front(state, counter):
		return _front_shut(counter)
	if not has_room_behind(state, counter):
		return BELL_BACK_SHUT
	if not Tills.list_of(state, id).is_open:
		return SWITCHED_OFF
	return ""


# Whether whoever serves at a bell has somewhere to stand. A counter's is as it always was: not checked.
static func has_room_behind(state: Dictionary, spot: Dictionary) -> bool:
	return spot.what != "bell" or _is_room_at(state, behind(state, spot))


static func _front_shut(spot: Dictionary) -> String:
	return BELL_FRONT_SHUT if spot.what == "bell" else FRONT_SHUT
