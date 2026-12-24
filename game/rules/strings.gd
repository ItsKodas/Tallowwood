class_name Strings
extends RefCounted

# Strings of lights hung between hooks. A hook is a wooden post's id (an int) or a wall's edge (a Vector2i, named as in
# Edges), and a string is {what, from, to, by} in state.strings. Strings aren't builds, so they're in nobody's way.

const POST := "light_post"
const KINDS := ["string_lights", "christmas_lights"]
# Flat across the ground, from hook to hook.
const LONGEST := 8.0
const MOST_ON_HOOK := 4
# How high a hook is, on a post or a wall, and how tall a post is: as tall as a wall, so it fits under a roof.
const HOOK_HIGH := 1.85
const POST_HIGH := 1.9
# How much a string sags for each tile it's long, and at most. The lowest point is always above everyone's head.
const SAG_PER_TILE := 0.05
const MOST_SAG := 0.4
const LOWEST := HOOK_HIGH - MOST_SAG
const BULB_EVERY := 0.5
const LEAST_BULBS := 3
# How far a wall's hook stands off the wall, on the side facing the string's other end.
const HOOK_OUT := 0.1
# On a wall it's drawn this much further out again, clear of the log along the top.
const DRAWN_OUT := 0.08
# How finely a string is checked for going over parking.
const PARKING_STEP := 0.25

const TOO_LONG := "Too long. 8 tiles at most"
const POST_FULL := "That post is full"
const WALL_FULL := "That wall is full"
const WALL_IN_WAY := "There's a wall in the way"
const OVER_PARKING := "Not over parking"
const ALREADY := "Those two are already joined"
const SAME_HOOK := "Pick another post or wall"
const IN_THE_WAY := "A string of lights is in the way"


static func is_kind(what: Variant) -> bool:
	return what is String and Things.BUILDS.get(what, {}).get("is_string", false)


# Whether it's the right sort of value for a hook, whatever's there.
static func is_well_formed(hook: Variant) -> bool:
	return typeof(hook) == TYPE_INT or (typeof(hook) == TYPE_VECTOR2I and Edges.is_edge(hook))


# A finished post, or a wall, door or window that's built.
static func is_hook(state: Dictionary, hook: Variant) -> bool:
	if typeof(hook) == TYPE_INT:
		var build: Dictionary = state.builds.get(hook, {})
		return build.get("what") == POST and build.get("left", 1) <= 0
	return typeof(hook) == TYPE_VECTOR2I and Edges.is_edge(hook) and state.walls.has(hook)


static func is_same(one: Variant, other: Variant) -> bool:
	return typeof(one) == typeof(other) and one == other


# Roughly where a hook is, before knowing which side of a wall.
static func _rough(state: Dictionary, hook: Variant) -> Vector2:
	return Plot.middle_of(state.builds[hook]) if typeof(hook) == TYPE_INT else Edges.middle(hook)


# Where a hook is on the map. A wall's is just off it, on the side toward.
static func flat_of(state: Dictionary, hook: Variant, toward: Vector2) -> Vector2:
	if typeof(hook) == TYPE_INT:
		return Plot.middle_of(state.builds[hook])
	var middle := Edges.middle(hook)
	var axis := 0 if hook.x & 1 == 0 else 1
	var out := Vector2.ZERO
	out[axis] = HOOK_OUT if toward[axis] >= middle[axis] else -HOOK_OUT
	return middle + out


# Both ends on the map.
static func flat_ends(state: Dictionary, string: Dictionary) -> Array[Vector2]:
	return [flat_of(state, string.from, _rough(state, string.to)), flat_of(state, string.to, _rough(state, string.from))]


static func ends_of(state: Dictionary, string: Dictionary) -> Array[Vector3]:
	var flat := flat_ends(state, string)
	for i in 2:
		var hook: Variant = [string.from, string.to][i]
		if typeof(hook) == TYPE_VECTOR2I:
			flat[i] += (flat[i] - Edges.middle(hook)) * DRAWN_OUT / HOOK_OUT
	return [Vector3(flat[0].x, HOOK_HIGH, flat[0].y), Vector3(flat[1].x, HOOK_HIGH, flat[1].y)]


static func sag(length: float) -> float:
	return minf(length * SAG_PER_TILE, MOST_SAG)


static func bulb_count(length: float) -> int:
	return maxi(LEAST_BULBS, roundi(length / BULB_EVERY) + 1)


# Evenly along it, both ends included, dipping most in the middle.
static func bulbs(state: Dictionary, string: Dictionary) -> Array[Vector3]:
	var ends := ends_of(state, string)
	var length := Vector2(ends[0].x, ends[0].z).distance_to(Vector2(ends[1].x, ends[1].z))
	var many := bulb_count(length)
	var dips := sag(length)
	var out: Array[Vector3] = []
	for i in many:
		var along := float(i) / (many - 1)
		out.append(ends[0].lerp(ends[1], along) + Vector3.DOWN * dips * 4.0 * along * (1.0 - along))
	return out


static func on_hook(state: Dictionary, hook: Variant) -> Array[int]:
	var out: Array[int] = []
	for id: int in state.get("strings", {}):
		var string: Dictionary = state.strings[id]
		if is_same(string.from, hook) or is_same(string.to, hook):
			out.append(id)
	return out


static func _bays(state: Dictionary) -> Dictionary:
	var out := {}
	for build in state.builds.values():
		if Parking.is_bay(build.what):
			for cell in Plot.cells_of(build):
				out[cell] = true
	return out


# What's wrong with a string from a to b on the map, or "". walls are the hooks it hangs from, which don't count. A wall
# that's only planned counts too, so lights never stop it being built.
static func why_not_span(state: Dictionary, a: Vector2, b: Vector2, walls: Array) -> String:
	if a.distance_to(b) > LONGEST + 0.0001:
		return TOO_LONG
	var others: Dictionary = state.walls.merged(state.get("plans", {}))
	for edge in walls:
		others.erase(edge)
	if not Edges.is_clear(a, b, others):
		return WALL_IN_WAY
	var bays := _bays(state)
	if not bays.is_empty():
		var steps := maxi(ceili(a.distance_to(b) / PARKING_STEP), 1)
		for i in steps + 1:
			if bays.has(Vector2i(a.lerp(b, float(i) / steps).floor())):
				return OVER_PARKING
	return ""


# What's wrong with hanging one from one hook to another, or "". Reach and paying are the host's to check.
static func why_not(state: Dictionary, what: Variant, from: Variant, to: Variant) -> String:
	if not is_kind(what) or not is_well_formed(from) or not is_well_formed(to):
		return Homestead.NONSENSE
	if not is_hook(state, from) or not is_hook(state, to):
		return Homestead.GONE
	if is_same(from, to):
		return SAME_HOOK
	for string in state.get("strings", {}).values():
		if (is_same(string.from, from) and is_same(string.to, to)) or (is_same(string.from, to) and is_same(string.to, from)):
			return ALREADY
	for hook in [from, to]:
		if on_hook(state, hook).size() >= MOST_ON_HOOK:
			return POST_FULL if typeof(hook) == TYPE_INT else WALL_FULL
	var flat := flat_ends(state, {"from": from, "to": to})
	return why_not_span(state, flat[0], flat[1], [from, to].filter(func(hook): return typeof(hook) == TYPE_VECTOR2I))


# The strings that pass over an edge, not counting any hung on it.
static func crossing(state: Dictionary, edge: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for id: int in state.get("strings", {}):
		var string: Dictionary = state.strings[id]
		if is_same(string.from, edge) or is_same(string.to, edge):
			continue
		var flat := flat_ends(state, string)
		if not Edges.is_clear(flat[0], flat[1], {edge: true}):
			out.append(id)
	return out


static func middle(state: Dictionary, string: Dictionary) -> Vector2:
	var flat := flat_ends(state, string)
	return (flat[0] + flat[1]) / 2.0


# To the nearest point of it, on the map.
static func far_from(state: Dictionary, string: Dictionary, spot: Vector2) -> float:
	var flat := flat_ends(state, string)
	return spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, flat[0], flat[1]))


# Takes away any string that isn't right: a hook gone or malformed, or not a string at all. A save edited by hand, or one
# whose wall went some other way, could have one.
static func drop_bad(state: Dictionary) -> void:
	var strings: Dictionary = state.get_or_add("strings", {})
	for id in strings.keys():
		var string: Variant = strings[id]
		var is_good: bool = typeof(id) == TYPE_INT and string is Dictionary and is_kind(string.get("what")) and string.get("by") is String \
				and is_hook(state, string.get("from")) and is_hook(state, string.get("to")) and not is_same(string.from, string.to)
		if not is_good:
			strings.erase(id)
		elif id >= state.get("next_id", 0):
			state.next_id = id + 1


# From before strings: the string lights that were one build with a post at each end become two posts and a string between
# them, and plans for them become two planned posts. One whose posts don't fit leaves what it cost in piles. Only once.
const OLD := "string_lights"
const OLD_POSTS_AT := 1.3
const OLD_PULLS := 6
const OLD_PULL := 0.1
const OLD_COST := {"wood": 2, "grass": 4}
const PILES_WITHIN := 6


static func convert_old(state: Dictionary) -> void:
	state.get_or_add("strings", {})
	if state.get("strings_from_builds") == true:
		return
	state.strings_from_builds = true
	# All taken away first, because an old one's shape can't be worked out any more.
	var olds := []
	for id in state.builds.keys():
		if state.builds[id] is Dictionary and state.builds[id].get("what") == OLD:
			olds.append(state.builds[id])
			state.builds.erase(id)
	for old in olds:
		if not _is_old_place(old):
			continue
		var by: String = old.by if old.get("by") is String else ""
		var spots := _post_spots(state, old)
		# One placed freely could have had a wall built across it since.
		if spots.size() == 2 and why_not_span(state, spots[0], spots[1], []) != "":
			spots = []
		if spots.is_empty():
			_leave_piles(state, _old_middle(old))
			continue
		var posts: Array[int] = []
		for spot in spots:
			posts.append(state.next_id)
			state.builds[state.next_id] = Plot.anywhere(POST, spot, _degrees_of(old)).merged({"left": 0, "by": by})
			state.next_id += 1
		state.strings[state.next_id] = {"what": OLD, "from": posts[0], "to": posts[1], "by": by}
		state.next_id += 1
	var wants := []
	for id in state.wanted.keys():
		if state.wanted[id] is Dictionary and state.wanted[id].get("what") == OLD:
			wants.append(state.wanted[id])
			state.wanted.erase(id)
	for want in wants:
		if not _is_old_place(want) or not want.get("by") is String:
			continue
		for spot in _post_spots(state, want):
			state.wanted[state.next_id] = Plot.anywhere(POST, spot, _degrees_of(want)).merged({"by": want.by})
			state.next_id += 1


static func _is_old_place(old: Dictionary) -> bool:
	if not old.get("cell") is Vector2i or not old.get("turn") is int:
		return false
	return not old.has("at") or (old.at is Vector2 and old.get("angle") is int)


# Old ones were 3 tiles long, lined up or not.
static func _old_middle(old: Dictionary) -> Vector2:
	return old.at if old.has("at") else Vector2(old.cell) + Vector2(Vector2i(3, 1) if old.turn % 2 == 0 else Vector2i(1, 3)) / 2.0


static func _degrees_of(old: Dictionary) -> int:
	return posmod(old.angle, 360) if old.has("at") else posmod(old.turn, 4) * 90


# Where its two posts can go: at each end, or pulled in toward the middle a little at a time. [] if either can't. A post
# never shuts the only way somewhere, such as a gap in a fence the old light stood in.
static func _post_spots(state: Dictionary, old: Dictionary) -> Array[Vector2]:
	var middle := _old_middle(old)
	var along := Vector2.RIGHT.rotated(deg_to_rad(_degrees_of(old)))
	var blocked := Plot.blocked(state)
	var out: Array[Vector2] = []
	for side in [-1.0, 1.0]:
		for pull in OLD_PULLS + 1:
			var spot: Vector2 = middle + along * side * (OLD_POSTS_AT - pull * OLD_PULL)
			var post := Plot.anywhere(POST, spot, _degrees_of(old))
			if Homestead.why_not_there(state, post, []) == "" and Orders.leaves_a_way(post, blocked):
				out.append(spot)
				break
		if out.size() < (1 if side < 0.0 else 2):
			return []
	return out


# One pile for each thing it cost, on the nearest tiles a pile can go.
static func _leave_piles(state: Dictionary, middle: Vector2) -> void:
	var from := Vector2i(middle.floor())
	var left := OLD_COST.keys()
	for ring in PILES_WITHIN + 1:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if left.is_empty() or maxi(absi(x), absi(y)) != ring:
					continue
				var cell := from + Vector2i(x, y)
				if Homestead.why_not_here(state, "pile", cell, 0, []) != "":
					continue
				var item: String = left.pop_front()
				var slots := Bag.empty(1)
				Bag.put(slots, item, OLD_COST[item])
				state.builds[state.next_id] = {"what": "pile", "cell": cell, "turn": 0, "left": 0, "slots": slots}
				state.next_id += 1
