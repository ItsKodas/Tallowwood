class_name Rest
extends RefCounted

# What makes a good place to sit, for drivers who stop for a rest. A seat outdoors is as good as what's around it: a fire and
# lights after dark, flowers, water and shade by day. Different things count, not lots of one thing, so people build a place
# and not a row of campfires. There's no score on the screen; people say what they think as they go.

# How far something counts from a seat, and how close a tree has to be for shade.
const WITHIN := 6.0
const SHADE_WITHIN := 2.0
# Worth this much is a good spot.
const GOOD := 1.0
# The first of a kind counts in full, a second a little, and any more not at all.
const COUNTS := [1.0, 0.3]
# What each is worth, by day and after dark.
const WORTH := {
	"campfire": Vector2(0.3, 1.0),
	"lantern": Vector2(0.0, 0.6),
	"string_lights": Vector2(0.1, 0.6),
	"planter": Vector2(0.6, 0.1),
	"birdbath": Vector2(0.6, 0.1),
	"pond": Vector2(0.7, 0.4),
	"bbq": Vector2(0.5, 0.5),
	"flowers": Vector2(0.25, 0.0),
	"shade": Vector2(0.4, 0.0),
}
const SHADY := ["gum", "wattle"]
# Height above the ground and how far forward of the seat's line someone sits on each. Folks uses these too.
const SITS := {"bench": [0.28, 0.12], "log_bench": [0.29, 0.02], "stump": [0.285, 0.06], "picnic_table": [0.3, 0.0]}
# How far in front of a seat someone stands before sitting down.
const IN_FRONT := 0.72
# Nobody turns round to face a fire further off than this.
const FACES_FIRE := 5.0
# The squares of the grid of what counts round a seat are this many tiles across.
const SQUARE := 8

# Kept while the Zones index is the same, so while no build has come, gone, moved, changed what it is or been finished:
# every build with seats, every campfire, and {square: [ids]} of every build WORTH counts, by the square its top left tile's
# in, with the most tiles across any of them is. See _fresh. Each seat build's places, as seats gives them, are kept as
# {id: [build, places]} while it's the very same build (set_build always makes a new one). Whether it's indoors is read as
# it is now.
static var _index_of: Variant = null
static var _seat_ids := []
static var _places := {}
# {id: Plot.area} of each build in the grid.
static var _areas := {}
static var _fires := []
static var _grid := {}
static var _widest := 1


static func is_night(hour: float) -> bool:
	return hour >= 19.0 or hour < 6.0


static func is_outdoors(in_state: Dictionary, cell: Vector2i) -> bool:
	return not in_state.floors.has(cell)


# What counts around a spot, best first: [{kind, id, worth}]. id is the build's, or -1 for something wild. near, from
# comforts_near, saves going through every build. For a seat inside a building (its tiles, as Roofs.building gives them),
# only what's in that building counts, and nothing wild.
static func around(in_state: Dictionary, at: Vector2, hour: float, near: Variant = null, building := {}) -> Array:
	var side := 1 if is_night(hour) else 0
	var found := {}
	for id in in_state.builds if near == null else near:
		var build: Dictionary = in_state.builds.get(id, {})
		if build.is_empty() or not WORTH.has(build.what) or build.left > 0:
			continue
		var area: Variant = _areas.get(id) if near != null else null
		var far := Plot.far_from(at, Plot.area(build) if area == null else area)
		if far > WITHIN:
			continue
		var is_here: bool = is_outdoors(in_state, build.cell) if building.is_empty() else building.has(build.cell)
		if is_here:
			found.get_or_add(build.what, []).append([far, id])
	# A string of lights counts from its middle, so one long string doesn't light up seats all over the place.
	var strings: Dictionary = in_state.get("strings", {})
	for id in strings:
		var string: Dictionary = strings[id]
		if not Strings.is_hook(in_state, string.from) or not Strings.is_hook(in_state, string.to):
			continue
		var middle := Strings.middle(in_state, string)
		var tile := Vector2i(middle.floor())
		var is_here: bool = is_outdoors(in_state, tile) if building.is_empty() else building.has(tile)
		if at.distance_to(middle) <= WITHIN and is_here:
			found.get_or_add("string_lights", []).append([at.distance_to(middle), id])
	var cell := Vector2i(at.floor())
	for x in range(cell.x - int(WITHIN), cell.x + int(WITHIN) + 1):
		for y in range(cell.y - int(WITHIN), cell.y + int(WITHIN) + 1):
			if not building.is_empty():
				break
			var one := Vector2i(x, y)
			var what: String = in_state.wild.get(one, "")
			if what == "":
				continue
			var far := Plot.far_from(at, Rect2i(one, Vector2i.ONE))
			if what == "flowers" and far <= WITHIN:
				found.get_or_add("flowers", []).append([far, -1])
			elif what in SHADY and far <= SHADE_WITHIN:
				found.get_or_add("shade", []).append([far, -1])
	var out := []
	for kind in found:
		var list: Array = found[kind]
		list.sort_custom(func(a, b): return a[0] < b[0])
		for i in mini(list.size(), COUNTS.size()):
			var worth: float = WORTH[kind][side] * COUNTS[i]
			if worth > 0.0:
				out.append({"kind": kind, "id": list[i][1], "worth": worth})
	out.sort_custom(func(a, b): return a.worth > b.worth)
	return out


static func score(in_state: Dictionary, at: Vector2, hour: float, near: Variant = null, building := {}) -> float:
	return around(in_state, at, hour, near, building).reduce(func(sum, one): return sum + one.worth, 0.0)


# Every place to sit that visitors may use: [{id, place, at, facing, front}], with front the spot to walk to first. Only
# outdoor ones unless indoors_too, and none that are just for us. ids and fires, from kept_seats, save going through every
# build.
static func seats(in_state: Dictionary, indoors_too := false, ids: Variant = null, fires: Variant = null) -> Array:
	var out := []
	for id in in_state.builds if ids == null else ids:
		var build: Dictionary = in_state.builds.get(id, {})
		var kind: Dictionary = Things.BUILDS.get(build.get("what", ""), {})
		if not kind.has("seats") or build.left > 0 or build.get("is_private", false):
			continue
		if not indoors_too and not is_outdoors(in_state, build.cell):
			continue
		var is_turned := is_turned_for(in_state, build, fires)
		for place in kind.seats.size():
			var seat := Plot.seat(build, place, is_turned if not kind.has("turned") else kind.turned[place])
			var high: Array = SITS.get(build.what, [0.3, 0.0])
			seat.at += Vector2.from_angle(seat.facing) * high[1]
			seat.merge({"id": id, "place": place, "high": high[0], "front": Plot.off_seat(build, seat, IN_FRONT)})
			out.append(seat)
	return out


# Whether a seat with no back is sat on facing the other way, to face the nearest fire. fires is every campfire's id, if
# it's known.
static func is_turned_for(in_state: Dictionary, build: Dictionary, fires: Variant = null) -> bool:
	if Things.BUILDS[build.what].get("has_back", false):
		return false
	var middle := Plot.middle_of(build)
	var nearest := FACES_FIRE
	var to: Variant = null
	for other in in_state.builds.values() if fires == null else fires.map(func(id): return in_state.builds.get(id, {"what": ""})):
		if other.what == "campfire" and other.left <= 0 and Plot.middle_of(other).distance_to(middle) < nearest:
			nearest = Plot.middle_of(other).distance_to(middle)
			to = Plot.middle_of(other)
	return to != null and (to - middle).dot(Vector2.UP.rotated(Plot.angle_of(build))) < 0.0


# Every place to sit that visitors may use, as seats gives them, without going through every build.
static func kept_seats(in_state: Dictionary, indoors_too := false) -> Array:
	_fresh(in_state)
	var out := []
	for id: int in _seat_ids:
		var build: Dictionary = in_state.builds[id]
		var kept: Array = _places.get(id, [null])
		if not is_same(kept[0], build):
			kept = [build, seats(in_state, true, [id], _fires)]
			_places[id] = kept
		if indoors_too or is_outdoors(in_state, build.cell):
			out.append_array(kept[1])
	return out


# The builds that could count round a spot (around's near): those WORTH counts whose top left tile is in a square of the
# grid within reach.
static func comforts_near(in_state: Dictionary, at: Vector2) -> Array:
	_fresh(in_state)
	var from := Vector2i(((at - Vector2.ONE * (WITHIN + _widest)) / SQUARE).floor())
	var to := Vector2i(((at + Vector2.ONE * WITHIN) / SQUARE).floor())
	var out := []
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			out.append_array(_grid.get(Vector2i(x, y), []))
	return out


static func _fresh(in_state: Dictionary) -> void:
	var index := Zones.index(in_state)
	if is_same(_index_of, index):
		return
	_index_of = index
	_seat_ids = []
	_places = {}
	_areas = {}
	_fires = []
	_grid = {}
	_widest = 1
	for id: int in in_state.builds:
		var build: Dictionary = in_state.builds[id]
		var what: String = build.what
		if what == "campfire":
			_fires.append(id)
		if WORTH.has(what):
			var area := Plot.area(build)
			_areas[id] = area
			_widest = maxi(_widest, maxi(area.size.x, area.size.y))
			_grid.get_or_add(Vector2i((Vector2(build.cell) / SQUARE).floor()), []).append(id)
		if Things.BUILDS.get(what, {}).has("seats"):
			_seat_ids.append(id)


# What someone says as they leave a seat here, or "". Something good about a real thing that's there, or a hint at what's
# missing, never about something that isn't.
static func remark(in_state: Dictionary, at: Vector2, hour: float, luck: RandomNumberGenerator) -> String:
	var found := around(in_state, at, hour)
	var worth: float = found.reduce(func(sum, one): return sum + one.worth, 0.0)
	if worth >= GOOD:
		var best: Dictionary = found[0]
		var lines: Array = PRAISE.get(best.kind, [])
		if lines.is_empty():
			return ""
		var by := Homestead.by_of(in_state, best.id)
		if by != "" and luck.randf() < 0.5 and PRAISE_BY.has(best.kind):
			return PRAISE_BY[best.kind][luck.randi() % PRAISE_BY[best.kind].size()].replace("{by}", by)
		return lines[luck.randi() % lines.size()]
	var kinds := found.map(func(one): return one.kind)
	var hints := []
	if is_night(hour):
		if not "lantern" in kinds and not "string_lights" in kinds and not "campfire" in kinds:
			hints.append("Bit dark out here, isn't it?")
		if not "campfire" in kinds:
			hints.append("Cold one tonight. A fire'd go down well.")
	else:
		if not "planter" in kinds and not "flowers" in kinds:
			hints.append("Nice enough spot. Could do with a bit of colour.")
		if not "shade" in kinds:
			hints.append("Sun's a bit fierce on this seat.")
		if not "birdbath" in kinds and not "pond" in kinds:
			hints.append("Bit of water about would be nice. For the birds.")
	return "" if hints.is_empty() else hints[luck.randi() % hints.size()]


const PRAISE := {
	"campfire": ["Haven't sat at a proper fire in years.", "Nothing beats a fire on a night like this.", "Smells like camping. Takes me back."],
	"lantern": ["Nice bit of light out here. Feels safe.", "Good lanterns. You can see where you're putting your feet."],
	"string_lights": ["Those little lights. Lovely, that.", "Looks like a party out here with those lights up."],
	"planter": ["Who put the flowers there? Lovely.", "The flowers are a nice touch. Someone cares."],
	"birdbath": ["Saw a willy wagtail in your birdbath. Made my day.", "The birds love that birdbath. So do I."],
	"pond": ["Could listen to those frogs all night.", "The pond's beautiful. Real reeds and everything."],
	"bbq": ["Love a barbie at a rest stop.", "A barbecue! Proper rest stop, this."],
	"flowers": ["All the wildflowers out. Pretty spot.", "You left the wildflowers. Good on you."],
	"shade": ["Good bit of shade under that tree.", "Lovely and cool under the gums."],
}
const PRAISE_BY := {
	"campfire": ["{by} built the fire? Tell {by} it's a beauty.", "Good fire. Thank {by} for me."],
	"lantern": ["{by} put the lanterns up? Good thinking."],
	"string_lights": ["{by} hung those lights? Tell {by} the lights are lovely."],
	"planter": ["{by} planted those flowers? Green thumbs."],
	"birdbath": ["{by} made the birdbath? The birds say thanks."],
	"pond": ["{by} dug that pond? Worth every shovel."],
	"bbq": ["{by} built the barbie? Legend."],
}
