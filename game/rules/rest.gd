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
# What only gives a share of what its kind does. A candle's a small light, and costs next to nothing.
const GIVES := {"candle": 0.5}
const SHADY := ["gum", "wattle"]
# What a town thing that counts as one kind also gives way to, made within reach: a potted plant counts as flowers, and a
# friend's flower box is flowers too.
const GIVES_WAY := {"flowers": ["planter"]}
# Height above the ground and how far forward of the seat's line someone sits on each. Folks uses these too.
# The town's seats are as TownThingsLook.SEAT_TOPS draws them: the bus bench as the park bench, the tractor seat round.
const SITS := {"bench": [0.28, 0.12], "log_bench": [0.29, 0.02], "stump": [0.285, 0.06], "picnic_table": [0.3, 0.0],
	"find_bus_bench": [0.28, 0.12], "find_tractor_seat": [0.3, 0.04], "camp_chair": [0.32, 0.04]}
# How far in front of a seat someone stands before sitting down.
const IN_FRONT := 0.72
# A finished canvas awning within this many tiles of a seat keeps the sun off it. It's only a hint left out: an awning adds
# no worth.
const AWNING_SHADES := 1.0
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

# Which builds are from town and count: see _town_builds.
static var _builds_version := 0
static var _town_index := {}


static func is_night(hour: float) -> bool:
	return hour >= 19.0 or hour < 6.0


static func is_outdoors(in_state: Dictionary, cell: Vector2i) -> bool:
	return not in_state.floors.has(cell)


# What counts around a spot, best first: [{kind, id, worth}]. id is the build's, or -1 for something wild. After what's
# made, at most one thing from town counts too (see town_counts). among, from comforts_near, saves going through every
# build. For a seat inside a building (its tiles, as Roofs.building gives them), only what's in that building counts, town
# things too, and nothing wild.
static func around(in_state: Dictionary, at: Vector2, hour: float, among: Variant = null, building := {}) -> Array:
	var side := 1 if is_night(hour) else 0
	var made := {}
	var found := _made(in_state, at, made, among, building)
	var out := []
	for kind in found:
		var list: Array = found[kind]
		list.sort_custom(func(a, b): return a[2] > b[2] or a[2] == b[2] and a[0] < b[0])
		for i in mini(list.size(), COUNTS.size()):
			var worth: float = WORTH[kind][side] * COUNTS[i] * list[i][2]
			if worth > 0.0:
				out.append({"kind": kind, "id": list[i][1], "worth": worth})
	# With no town things anywhere, as on most stops, there's nothing more to look for.
	if not _town_builds(in_state).is_empty():
		var town := _town_best(in_state, at, hour, made, building)
		if not town.is_empty():
			# What only gives a share doesn't stop a town thing of its kind from counting: the town thing takes its place.
			out = out.filter(func(one): return one.kind != town.kind or not in_state.builds.get(one.id, {}).get("what", "") in GIVES)
			out.append(town)
	out.sort_custom(func(a, b): return a.worth > b.worth)
	return out


# The one thing from town that counts near a seat, as {kind, id, worth}, or {}. It counts as what it looks like (its kind's
# counts_as), and only while it's lit. Of those within reach, it's whichever is worth most at this hour, the nearer on a tie,
# leaving out any kind something made within reach of the seat already is, indoors or out (or one it GIVES_WAY to). So a friend's work always comes first, and money alone can't
# make a good spot. Where it stands doesn't matter: on a table or a ledge, indoors or out, except that for a seat inside a
# building only a find in that building counts (see around).
static func town_counts(in_state: Dictionary, seat: Vector2, hour: float) -> Dictionary:
	var made := {}
	_made(in_state, seat, made)
	return _town_best(in_state, seat, hour, made)


static func _town_best(in_state: Dictionary, at: Vector2, hour: float, made: Dictionary, building := {}) -> Dictionary:
	var side := 1 if is_night(hour) else 0
	var best := {}
	var nearest := INF
	for id in _town_builds(in_state):
		var build: Variant = in_state.builds.get(id)
		if not build is Dictionary:
			continue
		var kind: Dictionary = Things.BUILDS.get(build.what, {})
		var counts: String = kind.get("counts_as", "")
		if kind.get("in", "") != TownStock.CATEGORY or counts == "" or made.has(counts) or build.left > 0:
			continue
		if GIVES_WAY.get(counts, []).any(func(other: String) -> bool: return made.has(other)):
			continue
		if not TownStock.is_lit(in_state, build.what, hour) or not building.is_empty() and not building.has(build.cell):
			continue
		var far := Plot.far_from(at, Plot.area(build))
		var worth: float = WORTH[counts][side]
		if far > WITHIN or worth <= 0.0:
			continue
		if best.is_empty() or worth > best.worth or worth == best.worth and (far < nearest or far == nearest and id < best.id):
			best = {"kind": counts, "id": id, "worth": worth}
			nearest = far
	return best


# A build's come, gone or changed (Homestead.apply): which builds are from town and count for something is looked at again.
static func builds_changed() -> void:
	_builds_version += 1


# The ids of the town builds that count as something, in in_state's builds. Kept until a build changes, or the builds are
# another lot (a save opened, a joiner's copy) or a different size, so a seat's score doesn't walk every build twice.
static func _town_builds(in_state: Dictionary) -> Array:
	var builds: Dictionary = in_state.builds
	if _town_index.is_empty() or _town_index.version != _builds_version or not is_same(_town_index.builds, builds) or _town_index.size != builds.size():
		var ids := []
		for id in builds:
			var kind: Dictionary = Things.BUILDS.get(builds[id].get("what", ""), {})
			if kind.get("in", "") == TownStock.CATEGORY and kind.get("counts_as", "") != "":
				ids.append(id)
		_town_index = {"version": _builds_version, "builds": builds, "size": builds.size(), "ids": ids}
	return _town_index.ids


# What something made counts as beside a seat, one of WORTH's, or "" for nothing: itself, or what it stands in for, as a
# copper lamp does for a lantern. Never a town thing, which counts its own way.
static func kind_of(what: String) -> String:
	if WORTH.has(what):
		return what
	var kind: Dictionary = Things.BUILDS.get(what, {})
	return "" if kind.get("in", "") == TownStock.CATEGORY else kind.get("counts_as", "")


# What's made near a spot that counts: {kind: [[how far, id, share]]}, share as in GIVES. Only what's outdoors counts, or
# for a seat in a building only what's in it. made gets every kind made within reach, indoors or out, as {kind: true}, but
# for what only gives a share: a town thing never counts for one of those. Builds from town have no kind_of, so they're
# never here. among, from comforts_near, is the builds to look at instead of every build.
static func _made(in_state: Dictionary, at: Vector2, made: Dictionary, among: Variant = null, building := {}) -> Dictionary:
	var found := {}
	for id in in_state.builds if among == null else among:
		var build: Dictionary = in_state.builds.get(id, {})
		var kind := kind_of(build.get("what", ""))
		if kind == "" or build.left > 0:
			continue
		var area: Variant = _areas.get(id) if among != null else null
		var far := Plot.far_from(at, Plot.area(build) if area == null else area)
		if far > WITHIN:
			continue
		var share: float = GIVES.get(build.what, 1.0)
		if share == 1.0:
			made[kind] = true
		var is_here: bool = is_outdoors(in_state, build.cell) if building.is_empty() else building.has(build.cell)
		if is_here:
			found.get_or_add(kind, []).append([far, id, share])
	# A string of lights counts from its middle, so one long string doesn't light up seats all over the place.
	var strings: Dictionary = in_state.get("strings", {})
	for id in strings:
		var string: Dictionary = strings[id]
		if not Strings.is_hook(in_state, string.from) or not Strings.is_hook(in_state, string.to):
			continue
		var middle := Strings.middle(in_state, string)
		if at.distance_to(middle) <= WITHIN:
			made["string_lights"] = true
			var tile := Vector2i(middle.floor())
			var is_here: bool = is_outdoors(in_state, tile) if building.is_empty() else building.has(tile)
			if is_here:
				found.get_or_add("string_lights", []).append([at.distance_to(middle), id, 1.0])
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
				found.get_or_add("flowers", []).append([far, -1, 1.0])
			elif what in SHADY and far <= SHADE_WITHIN:
				found.get_or_add("shade", []).append([far, -1, 1.0])
	return found


# What's praised of what's around (from around()): the best that isn't from town, as nobody made those. {} if there's none.
static func praised(in_state: Dictionary, found: Array) -> Dictionary:
	for one in found:
		if not is_from_town(in_state, one):
			return one
	return {}


# Whether one of what's around (from around()) is a town build's.
static func is_from_town(in_state: Dictionary, one: Dictionary) -> bool:
	return one.id >= 0 and TownStock.is_town_build(in_state.builds.get(one.id, {}).get("what", ""))


static func score(in_state: Dictionary, at: Vector2, hour: float, among: Variant = null, building := {}) -> float:
	return around(in_state, at, hour, among, building).reduce(func(sum, one): return sum + one.worth, 0.0)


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


# The builds that could count round a spot (around's among): those WORTH counts whose top left tile is in a square of the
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
		if kind_of(what) != "":
			var area := Plot.area(build)
			_areas[id] = area
			_widest = maxi(_widest, maxi(area.size.x, area.size.y))
			_grid.get_or_add(Vector2i((Vector2(build.cell) / SQUARE).floor()), []).append(id)
		if Things.BUILDS.get(what, {}).has("seats"):
			_seat_ids.append(id)


# What someone says as they leave a seat here, or "". Something good about a real thing that's there, or a hint at what's
# missing, never about something that isn't. turn, when it's given, says whether whoever built it may be named now (see
# Thanks.builder_turn): it's asked last, as saying yes is their turn taken.
static func remark(in_state: Dictionary, at: Vector2, hour: float, luck: RandomNumberGenerator, turn := Callable()) -> String:
	var found := around(in_state, at, hour)
	var worth: float = found.reduce(func(sum, one): return sum + one.worth, 0.0)
	if worth >= GOOD:
		var best := praised(in_state, found)
		var lines: Array = PRAISE.get(best.get("kind", ""), [])
		if lines.is_empty():
			return ""
		var by := Homestead.by_of(in_state, best.id)
		if by != "" and luck.randf() < 0.5 and PRAISE_BY.has(best.kind) and (not turn.is_valid() or turn.call(by)):
			return PRAISE_BY[best.kind][luck.randi() % PRAISE_BY[best.kind].size()].replace("{by}", _called(in_state, by))
		return lines[luck.randi() % lines.size()]
	var kinds := found.map(func(one): return one.kind)
	var hints := []
	if is_night(hour):
		if not "lantern" in kinds and not "string_lights" in kinds and not "campfire" in kinds:
			hints.append(HINTS.dark)
		if not "campfire" in kinds:
			hints.append(HINTS.fire)
	else:
		if not "planter" in kinds and not "flowers" in kinds:
			hints.append(HINTS.colour)
		if not "shade" in kinds and not is_under_awning(in_state, at):
			hints.append(HINTS.sun)
		if not "birdbath" in kinds and not "pond" in kinds:
			hints.append(HINTS.water)
	return "" if hints.is_empty() else hints[luck.randi() % hints.size()]


# What someone who's eaten at this seat says to whoever built it, or "". Nobody built a town one. turn is as remark's,
# and pick chooses one of the lines (Thanks.pick). lines are what to say instead of the seat's own.
static func seat_remark(in_state: Dictionary, id: int, turn: Callable, pick: Callable, lines := []) -> String:
	var what: String = in_state.builds.get(id, {}).get("what", "")
	var by := Homestead.by_of(in_state, id)
	if by == "" or TownStock.is_town_build(what) or Whose.seat_lines(what).is_empty() or not turn.call(by):
		return ""
	return pick.call(lines if not lines.is_empty() else Whose.seat_lines(what)).replace("{by}", _called(in_state, by))


# What to call whoever goes by this name: the character that player plays now.
static func _called(in_state: Dictionary, by: String) -> String:
	var now := Whose.name_of(in_state, Whose.id_of(in_state, by))
	return now if now != "" else by


# Whether a finished canvas awning is within AWNING_SHADES of a spot.
static func is_under_awning(in_state: Dictionary, at: Vector2) -> bool:
	for id in in_state.builds:
		var build: Dictionary = in_state.builds[id]
		if build.what == "canvas_awning" and build.left <= 0 and Plot.far_from(at, Plot.area(build)) <= AWNING_SHADES:
			return true
	return false


# What someone says about a find near where they sat, or "" with none: the nearest finished one within WITHIN. It's only a
# remark: a find counts for nothing, and nobody's praised for it. {the} and {a} are what it is, {by} who found it.
static func find_remark(in_state: Dictionary, at: Vector2, luck: RandomNumberGenerator) -> String:
	return about_find(in_state, nearest_find(in_state, at), luck)


# The nearest finished find within WITHIN of a spot, or "".
static func nearest_find(in_state: Dictionary, at: Vector2) -> String:
	var nearest := INF
	var item := ""
	for id in in_state.builds:
		var build: Dictionary = in_state.builds[id]
		if not TownStock.is_find(build.what) or build.left > 0:
			continue
		var far := Plot.far_from(at, Plot.area(build))
		if far <= WITHIN and far < nearest:
			nearest = far
			item = build.what
	return item


# One of FIND_LINES about a find, or "" for none.
static func about_find(in_state: Dictionary, item: String, luck: RandomNumberGenerator) -> String:
	if item == "":
		return ""
	var by: String = in_state.get("town", {}).get("found", {}).get(item, {}).get("by", "")
	var line: String = FIND_LINES[luck.randi() % FIND_LINES.size()]
	# Whoever found it isn't known here any more, so the question is who.
	if "{by}" in line and not in_state.get("people", {}).has(by):
		line = FIND_LINES[0]
	return line.replace("{the}", TownStock.the(item)).replace("{a}", TownStock.a(item)).replace("{by}", by)


# What someone says of a seat that isn't a good spot, as a hint at what's missing.
const HINTS := {
	"dark": "Bit dark out here, isn't it?",
	"fire": "Cold one tonight. A fire'd go down well.",
	"colour": "Nice enough spot. Could do with a bit of colour.",
	"sun": "Sun's a bit fierce on this seat.",
	"water": "Bit of water about would be nice. For the birds.",
}

const FIND_LINES := ["Who found {the}?", "{by} found {the}? Good eye.", "Haven't seen {a} like that since I was a kid."]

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
