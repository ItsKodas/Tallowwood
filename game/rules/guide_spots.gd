class_name GuideSpots
extends RefCounted

# Good free spots for what the first-days guide says to put down, by the same rules as placing it (Homestead.why_not_there).
# They're only suggestions: anywhere the rules allow does just as well. Each is {what, cell, turn}, or {} when there's nowhere
# good, and then nothing's marked.

# A bed to dig, which isn't a build.
const BED := "bed"
# How far from where it'd like to be it'll look, in tiles.
const LOOKS := 11
# A bell and its queue stay this far back from the highway.
const BELL_BACK := 5
const TURN := 0


# was is the spot suggested last, kept for as long as it's still good, so the mark never wanders about.
static func find(state: Dictionary, what: String, was: Dictionary) -> Dictionary:
	if what in Tutorial.KITCHEN and has_shack_kitchen(state):
		return _in_shack(state, what)
	var taken := _taken(state)
	if was.get("what", "") == what and not was.has("ledge") and _is_good(state, was, taken):
		return was
	if what == BED:
		for cell in _patch(state):
			if _is_good(state, {"what": BED, "cell": cell, "turn": TURN}, taken):
				return {"what": BED, "cell": cell, "turn": TURN}
	var from := _wants(state, what)
	var middle := Vector2i(from.floor())
	var cells: Array[Vector2i] = []
	for x in range(-LOOKS, LOOKS + 1):
		for y in range(-LOOKS, LOOKS + 1):
			cells.append(middle + Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var far_a := (a - middle).length_squared()
		var far_b := (b - middle).length_squared()
		return far_a < far_b if far_a != far_b else a < b)
	for cell in cells:
		var spot := {"what": what, "cell": cell, "turn": TURN}
		if _is_good(state, spot, taken):
			return spot
	return {}


# Whether the old shack's mended with room for what's still to build of the kitchen, and no bell anywhere but on its window. The
# guide's words only send anyone there when its marks do.
static func has_shack_kitchen(state: Dictionary) -> bool:
	if not Shack.is_mended(state):
		return false
	var ledge := _window(state)
	# Room for all of them together.
	var also := {}
	for what: String in Tutorial.KITCHEN:
		var built: Array = state.builds.values().filter(func(build): return build.what == what)
		if what == "bell" and not built.is_empty():
			if not built.any(func(build): return build.get("ledge") == ledge):
				return false
		elif built.is_empty():
			var spot := _in_shack(state, what, also)
			if spot.is_empty():
				return false
			if not spot.has("ledge"):
				for cell in Plot.cells(area(spot)):
					also[cell] = true
	return true


static func _window(state: Dictionary) -> Vector2i:
	return Shack.area(state).position * 2 + Shack.WINDOW


# In the old shack: the bell on the window's ledge, and the rest along the back first, where someone can still get to them. also is
# tiles that are spoken for.
static func _in_shack(state: Dictionary, what: String, also := {}) -> Dictionary:
	var at := Shack.area(state).position
	if what == "bell":
		var bell := Dishes.faced(state, Tops.riding(what, {"ledge": _window(state)}, 0))
		return bell if Homestead.why_not_kept(state, bell, []) == "" and Dishes.has_open_front(state, bell) and Dishes.has_room_behind(state, bell) else {}
	var cells := Shack.building(state)
	var used := also.duplicate()
	for build: Dictionary in state.builds.values() + state.get("wanted", {}).values():
		if build.has("cell") and not Tops.rides(build):
			for cell: Vector2i in Plot.cells_of(build):
				used[cell] = true
	# Behind the bell's for whoever serves, and nothing shuts the door off.
	var kept := {Shack.inside(at): true, at + Vector2i(Shack.SIZE.x - 1, Shack.DOOR.y / 2): true}
	for y in range(Shack.SIZE.y - 1, -1, -1):
		for x in Shack.SIZE.x:
			var spot := {"what": what, "cell": at + Vector2i(x, y), "turn": TURN}
			var here := area(spot)
			var is_free := func(cell): return cells.has(cell) and not used.has(cell)
			if Plot.cells(here).all(func(cell): return is_free.call(cell) and not kept.has(cell)) and Homestead.why_not_kept(state, spot, []) == "" \
					and Plot.cells(here).any(func(cell): return Plot.SIDES.any(func(side): return not here.has_point(cell + side) and is_free.call(cell + side))):
				return spot
	return {}


# The tiles it covers.
static func area(spot: Dictionary) -> Rect2i:
	return Rect2i(spot.cell, Vector2i.ONE) if spot.what == BED else Plot.area(spot)


# Everywhere something is or is going to be. Grass and flowers don't count, as they're built over.
static func _taken(state: Dictionary) -> Dictionary:
	var out := {}
	for build: Dictionary in state.builds.values() + state.get("wanted", {}).values():
		if build.has("cell") and not Tops.rides(build):
			for cell: Vector2i in Plot.cells_of(build):
				out[cell] = true
	for cell in state.soil:
		out[cell] = true
	# Nothing's suggested on the old shack or in the hole in its floor, or where a queue goes at its window.
	var shack := Shack.area(state)
	if shack.has_area():
		for cell in Plot.cells(shack) + Plot.cells(Shack.queue(shack.position)):
			out[cell] = true
	for cell in state.wild:
		if not state.wild[cell] in Things.TRAMPLED:
			out[cell] = true
	return out


# Where things go round the old shack, from its top left tile: work and storage in the yard behind the tank (Shack.YARD), with
# the garden past them (Shack.PATCH), and a seat and what sells in a row out the front, clear of the window's queue and the way to
# the door.
const ROUND_SHACK := {
	"workbench": Vector2(6.5, 5.5),
	Things.BLANK_PILE: Vector2(9.5, 5.5),
	"campfire": Vector2(13.5, 1.5),
	Tills.BOX: Vector2(8.5, -0.5),
	"crate": Vector2(10.5, 0.5),
	"help_wanted": Vector2(-1.5, -0.5),
}


# Where it'd be best: the sign by the road near the way in, round the old shack while that stands, and everything else near what
# it works with.
static func _wants(state: Dictionary, what: String) -> Vector2:
	var shack := Shack.area(state)
	# A crate or a stockpile goes by what it's for, wherever that went.
	var is_led: bool = what == "crate" and _strays(state, Tills.BOX, shack) or what == Things.BLANK_PILE and _strays(state, "workbench", shack)
	if shack.has_area() and ROUND_SHACK.has(what) and not is_led:
		return Vector2(shack.position) + ROUND_SHACK[what]
	match what:
		"sign":
			return Plot.START + Vector2(2.0, -3.5)
		"workbench":
			return Plot.START + Vector2(4.0, 3.0)
		Tills.BOX:
			return _by(state, ["sign"], Vector2(2.0, 2.0))
		"crate":
			return _by(state, [Tills.BOX], Vector2(2.0, 0.0))
		Things.BLANK_PILE:
			return _by(state, ["workbench"], Vector2(3.0, 3.0))
		"help_wanted":
			return _by(state, ["sign"], Vector2(-4.0, 2.0))
		"bell":
			return _by(state, [Tills.BOX, "sign"], Vector2(6.0, 4.0))
		"prep_table":
			return _by(state, ["bell", "counter"], Vector2(-2.0, 2.0))
		"fridge":
			return _by(state, ["bell", "counter"], Vector2(2.0, 2.0))
		"campfire":
			return Plot.START + Vector2(-3.0, 0.0)
		"stump":
			return _by(state, ["campfire"], Vector2(-2.0, 0.0))
		BED:
			# Beside the last one dug, so they make a patch.
			if not state.soil.is_empty():
				return Vector2(state.soil.keys()[-1]) + Vector2.ONE / 2.0
			return Plot.START + Vector2(-2.0, 5.0)
	return Plot.START


# The garden's tiles, row by row, or none with no shack or once a bed's been dug somewhere else.
static func _patch(state: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var shack := Shack.area(state)
	var patch := Rect2i(shack.position + Shack.PATCH.position, Shack.PATCH.size)
	if not shack.has_area() or not state.soil.is_empty() and not patch.has_point(state.soil.keys()[-1]):
		return out
	for y in range(patch.position.y, patch.end.y):
		for x in range(patch.position.x, patch.end.x):
			out.append(Vector2i(x, y))
	return out


# Whether one of these stands somewhere other than where it's suggested by the shack.
static func _strays(state: Dictionary, what: String, shack: Rect2i) -> bool:
	var best: Vector2 = Vector2(shack.position) + ROUND_SHACK[what]
	var built: Array = state.builds.values().filter(func(build): return build.what == what)
	return not built.is_empty() and not built.any(func(build): return Plot.middle_of(build).distance_to(best) < 3.0)


# Beside the first of these that's standing, or else a little way from the way in.
static func _by(state: Dictionary, whats: Array, off: Vector2) -> Vector2:
	for what in whats:
		for build: Dictionary in state.builds.values():
			if build.what == what:
				return Plot.middle_of(build) + off
	return Plot.START + off


static func _is_good(state: Dictionary, spot: Dictionary, taken: Dictionary) -> bool:
	var here := area(spot)
	# There's room to walk round it, and it's never on the way in.
	var round_it := here.grow(0 if spot.what == BED else 1)
	if round_it.has_point(Vector2i(Plot.START.floor())):
		return false
	for x in range(round_it.position.x, round_it.end.x):
		for y in range(round_it.position.y, round_it.end.y):
			if taken.has(Vector2i(x, y)):
				return false
	if spot.what == BED:
		return here.position.y >= Plot.BY_ROAD and Farming.why_not_till(state, spot.cell) == ""
	if Homestead.why_not_kept(state, spot, []) != "":
		return false
	match spot.what:
		"crate":
			return _joins_with(state, spot, Tills.BOX)
		"bell":
			return here.position.y >= BELL_BACK and Dishes.has_open_front(state, spot) and Dishes.has_room_behind(state, spot) \
				and Dishes.queue_spots(state, spot).all(func(at: Vector2) -> bool: return not taken.has(Vector2i(at.floor())))
		"prep_table", "fridge":
			return _joins_with(state, spot, "") and not _is_in_a_queue(state, here)
	return true


# Whether it'd be in the same shop as an honesty box, or for the kitchen, as somewhere that serves.
static func _joins_with(state: Dictionary, spot: Dictionary, what: String) -> bool:
	var zone := Zones.zone_at(state, Zones.cell_of(state, spot))
	if zone == 0:
		zone = Zones.joins(state, spot)
	if zone == 0:
		return false
	return Zones.serves(state, zone) if what == "" else state.builds.keys().any(func(id): return state.builds[id].what == what and Zones.zone_of(state, id) == zone)


# Never where customers line up, or whoever serves them stands.
static func _is_in_a_queue(state: Dictionary, here: Rect2i) -> bool:
	return Dishes.serving_spots(state).any(func(id):
		var spots: Array = Dishes.queue_spots(state, state.builds[id]) + [Dishes.behind(state, state.builds[id])]
		return spots.any(func(at: Vector2) -> bool: return here.has_point(Vector2i(at.floor()))))
