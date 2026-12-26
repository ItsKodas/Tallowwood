class_name Tops
extends RefCounted

# What a radio or a bell (RIDERS) can stand on besides the ground: the top of a table, or the ledge of a window. One on a
# top remembers which build it's on (on), and one on a ledge which wall edge (ledge). Either way it has at and angle, like
# anything that can go anywhere. The host keeps it in step when its table moves or its table or window goes.

# The top faces as BuildLook draws them: how high, and how big before turning.
const TOPS := {
	"picnic_table": {"high": 0.75, "size": Vector2(1.8, 0.8)},
	"prep_table": {"high": 0.9, "size": Vector2(1.86, 0.72)},
	"counter": {"high": 1.06, "size": Vector2(1.0, 0.66)},
	"crate": {"high": 0.56, "size": Vector2(0.92, 0.92)},
}
# How high each window's ledge is: PieceLook's LEDGE and HATCH_LEDGE, and half the ledge board. Glass has no gap.
const LEDGES := {"timber_window": 0.755, "stone_window": 0.755, "serving_window": 1.05}
# How deep each ledge's board is, across the wall.
const LEDGE_DEPTHS := {"timber_window": 0.32, "stone_window": 0.32, "serving_window": 0.56}
# Only these ride: the radio, the bell, Hillcrest's crockery and tea towels, the small things from town that aren't seats, a
# candle, and thunder eggs.
const RIDERS := ["wireless", "bell", "crockery", "tea_towels", "neon_open", "neon_leaf", "neon_kookaburra", "neon_star", "neon_arrow", "valve_radio", "pot_fern",
	"find_kero_lamp", "find_rail_lamp", "find_cream_can", "find_road_map", "find_servo_clock", "find_cooler", "find_oil_rack", "find_water_bag",
	"find_thermos", "find_school_bell", "find_lunch_tin", "find_fruit_crate", "find_suitcase", "find_tin_truck", "find_typewriter", "old_milk_crate",
	"old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap", "old_cordial_bottle", "old_fishing_reel", "old_picture_frame", "carved_kookaburra", "candle",
	"blue_egg_half", "blue_egg_pair", "honey_egg_half", "honey_egg_pair", "red_egg_half", "red_egg_pair", "smoky_egg_half", "smoky_egg_pair", "opal_egg_half", "opal_egg_pair"]

const OVER_EDGE := "That would hang over the edge."
const NO_LEDGE := "There's no ledge there."


static func is_up(build: Dictionary) -> bool:
	return build.has("on") or build.has("ledge")


# Whether it's out of everyone's way: up on a table or a ledge, or a lamp that hangs. See Hung.
static func rides(build: Dictionary) -> bool:
	return is_up(build) or Hung.is_hung(build.what)


static func top_box(table: Dictionary) -> Box:
	var top: Dictionary = TOPS[table.what]
	return Box.of(Plot.middle_of(table), top.size, Plot.angle_of(table))


# Lined up with the wall, facing one way out of it or the other.
static func ledge_angles(edge: Vector2i) -> Array[int]:
	return [0, 180] if edge.x & 1 == 1 else [90, 270]


# As a build, from Plot.anywhere. top is {on, at} or {ledge}. On a ledge it's in the middle of the piece, facing whichever
# way out is nearest angle.
static func riding(what: String, top: Dictionary, angle: int) -> Dictionary:
	if top.has("ledge"):
		var edge: Vector2i = top.ledge
		var best := -1
		for one in ledge_angles(edge):
			if best < 0 or _apart(one, angle) < _apart(best, angle):
				best = one
		return Plot.anywhere(what, Edges.middle(edge), best).merged({"ledge": edge})
	var at: Vector2 = top.at
	var on: int = top.on
	return Plot.anywhere(what, at, angle).merged({"on": on})


static func _apart(one: int, other: int) -> int:
	var turned := posmod(one - other, 360)
	return mini(turned, 360 - turned)


# Where a radio goes when its table goes from was to now: {at, angle, cell, turn}. It keeps its place on the top and turns
# with it.
static func carried(radio: Dictionary, was: Dictionary, now: Dictionary) -> Dictionary:
	var turned := Plot.angle_of(now) - Plot.angle_of(was)
	var at: Vector2 = radio.at
	var angle: int = radio.angle
	var out := Plot.anywhere(radio.what, Plot.middle_of(now) + (at - Plot.middle_of(was)).rotated(turned), posmod(angle + roundi(rad_to_deg(turned)), 360))
	out.erase("what")
	return out


# How far off the ground it stands. 0 if what it was on has gone. lowered gives how far down a window's ledge is drawn, for
# whoever sees it dropped low from indoors.
static func high_of(state: Dictionary, build: Dictionary, lowered := Callable()) -> float:
	if build.has("on"):
		var table: Dictionary = state.get("builds", {}).get(build.on, {})
		var what: String = table.get("what", "")
		return TOPS[what].high if TOPS.has(what) else 0.0
	if build.has("ledge"):
		var piece: Dictionary = state.get("walls", {}).get(build.ledge, {})
		return LEDGES.get(piece.get("what", ""), 0.0) - (lowered.call(build.ledge) if lowered.is_valid() and LEDGES.has(piece.get("what", "")) else 0.0)
	return 0.0


# The first top the line from the camera meets, nearest from: {on, at} on a finished table, {ledge, at} on a window's
# ledge, or {} if it meets none. Only what's within building reach of where the line comes down is looked at. lowered is the
# same as for high_of().
static func top_at(state: Dictionary, from: Vector3, towards: Vector3, lowered := Callable()) -> Dictionary:
	if towards.y >= 0.0:
		return {}
	var down := from - towards * from.y / towards.y
	var ground := Vector2(down.x, down.z)
	var near := Homestead.BUILD_REACH + 2.0
	var best := {}
	var nearest := INF
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if not TOPS.has(build.what) or build.left > 0 or Plot.middle_of(build).distance_to(ground) > near:
			continue
		var met := meets(from, towards, TOPS[build.what].high)
		if met.size() == 2 and met[1] < nearest and top_box(build).far_from(met[0]) < 0.0001:
			nearest = met[1]
			best = {"on": id, "at": met[0]}
	for edge: Vector2i in state.walls:
		var what: String = state.walls[edge].get("what", "")
		if not LEDGES.has(what) or Edges.middle(edge).distance_to(ground) > near:
			continue
		var met := meets(from, towards, LEDGES[what] - (lowered.call(edge) if lowered.is_valid() else 0.0))
		if met.size() == 2 and met[1] < nearest and _ledge_face(edge, what).has_point(met[0]):
			nearest = met[1]
			best = {"ledge": edge, "at": met[0]}
	return best


# Where the line comes to this height, and how far it is from from: [at, far], or [] if it's behind where it starts or
# never gets there.
static func meets(from: Vector3, towards: Vector3, high: float) -> Array:
	if is_zero_approx(towards.y):
		return []
	var along := (high - from.y) / towards.y
	if along < 0.0:
		return []
	var at := from + towards * along
	return [Vector2(at.x, at.z), along * towards.length()]


# The top of a window's ledge: the wall's room along it, and the board's depth across it.
static func _ledge_face(edge: Vector2i, what: String) -> Rect2:
	var face := Edges.rect(edge)
	var depth: float = LEDGE_DEPTHS[what]
	var middle := Edges.middle(edge)
	if edge.x & 1 == 1:
		return Rect2(face.position.x, middle.y - depth / 2.0, face.size.x, depth)
	return Rect2(middle.x - depth / 2.0, face.position.y, depth, face.size.y)


# What a plan of it can't do: only a real one rides.
static func real_only(what: String) -> String:
	var cost: Dictionary = Things.BUILDS[what].cost
	var parts: Array = cost.keys().map(func(item: String) -> String: return Things.some(item, cost[item]))
	if Things.BUILDS[what].get("gives_cost", false) or not Things.BUILDS[what].has("item"):
		return "Needs %s." % " and ".join(parts)
	return "Needs %s, or a %s in your hands." % [" and ".join(parts), Things.ITEMS[Things.BUILDS[what].item].name.to_lower()]


# What whoever takes away what these ride on gets back, as {item: how many}.
static func given_back(state: Dictionary, riders: Array[int]) -> Dictionary:
	var out := {}
	for id in riders:
		var own := Things.given_back(state.builds[id].what)
		for item: String in own:
			out[item] = out.get(item, 0) + own[item]
	return out


# What's on this table.
static func riders_on(state: Dictionary, id: int) -> Array[int]:
	var out: Array[int] = []
	for one in state.builds:
		if state.builds[one].get("on") is int and state.builds[one].on == id:
			out.append(one)
	return out


# What's on this window's ledge.
static func riders_at(state: Dictionary, edge: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for one in state.builds:
		if state.builds[one].get("ledge") is Vector2i and state.builds[one].ledge == edge:
			out.append(one)
	return out


# For a save: anything that says it's on something that isn't there, or isn't a top or a ledge, is on the ground. Only
# RIDERS ride, and they always have at and angle. One that says both keeps its table. A ledge holds one, the first.
static func drop_bad(state: Dictionary) -> void:
	var ledges := {}
	var ids: Array = state.builds.keys()
	ids.sort()
	for id in ids:
		var build: Dictionary = state.builds[id]
		if not build.get("what") in RIDERS or not build.has("at"):
			build.erase("on")
			build.erase("ledge")
			continue
		if build.has("on"):
			var on: Variant = build.on
			if not on is int or not state.builds.has(on) or not TOPS.has(state.builds[on].get("what")):
				build.erase("on")
		if build.has("ledge"):
			var edge: Variant = build.ledge
			if not edge is Vector2i or not LEDGES.has(state.walls.get(edge, {}).get("what")) or build.has("on") or ledges.has(edge):
				build.erase("ledge")
			else:
				ledges[edge] = true
