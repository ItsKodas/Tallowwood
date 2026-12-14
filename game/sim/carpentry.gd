class_name Carpentry
extends RefCounted

# Drawing buildings and putting them up. Plans cost nothing, and anyone can build one, a piece at a time. The host's only,
# apart from what's static, which is the same everywhere. See Edges for how places are named.

const MOST_PLANNED := 2000

const NEEDS_HAMMER := "You need a hammer for that. Make one at a workbench."
const FLOOR_FIRST := "Lay a floor there first."
const NO_FIRES := "Campfires stay outside."
const ON_A_FLOOR := "There's a floor there already."
const WALLS_FIRST := "Take its walls down first."
const MOVE_IT_FIRST := "Move what's on it first."
const ALREADY := "That's already there."
const HAS_HAMMER := "You have a hammer already."
const MOST_MADE := 999
const TOO_MANY := "That's as much as one person can plan. Build some of it first."

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Makes this many times over at a workbench, or as many as there's goods and room for.
func make(name: String, id: int, item: String, many: int) -> String:
	var land := _home()
	if not Things.RECIPES.has(item) or many < 1 or many > MOST_MADE:
		return Homestead.NONSENSE
	if not land.state.builds.has(id) or not Things.BUILDS[land.state.builds[id].what].get("makes", false) or land.state.builds[id].left > 0:
		return Homestead.GONE
	var off := land.why_not_reach(name, land.state.builds[id])
	if off != "":
		return off
	var recipe: Dictionary = Things.RECIPES[item]
	var pockets := Pockets.new(land, name)
	if item == Things.HAMMER:
		if land.state.people[name].get("has_hammer", false):
			return HAS_HAMMER
		if not pockets.take(recipe.takes):
			return still_needs(recipe.takes, pockets.count)
		pockets.keep()
		land.set_person(name, {"has_hammer": true})
		return ""
	var left: int = recipe.takes.keys().map(func(one): return pockets.count(one) / recipe.takes[one]).min()
	if left == 0:
		return still_needs(recipe.takes, pockets.count)
	left = mini(left, many)
	var made := 0
	# All at once if it fits, or in smaller and smaller lots until there's no more room.
	var lot := left
	while lot > 0 and left > 0:
		lot = mini(lot, left)
		if pockets.swap(_times(recipe.takes, lot), {item: recipe.gives * lot}):
			made += lot
			left -= lot
		else:
			lot /= 2
	if made == 0:
		return Homestead.NO_ROOM
	pockets.keep()
	return ""


static func _times(goods: Dictionary, many: int) -> Dictionary:
	var out := {}
	for item in goods:
		out[item] = goods[item] * many
	return out


# What people ask for, after Homestead.request has looked at it. Each gives "" if it's done, or why not.

func plan(name: String, what: String, from: Vector2i, to: Vector2i, is_area: bool) -> String:
	var state := _home().state
	if not Things.PIECES.has(what):
		return Homestead.NONSENSE
	if not state.people[name].get("has_hammer", false):
		return NEEDS_HAMMER
	var places := Pieces.laid(what, from, to, is_area)
	if places.is_empty():
		return Homestead.NONSENSE
	var new := places.filter(func(at): return piece_at(state, at).get("what", "") != what and state.plans.get(at, {}).get("what", "") != what)
	if new.is_empty():
		return ALREADY
	var mine: int = state.plans.keys().filter(func(at): return state.plans[at].by == name and not at in new).size()
	new = new.slice(0, maxi(MOST_PLANNED - mine, 0))
	if new.is_empty():
		return TOO_MANY
	_home().change({"do": "plans", "what": what, "by": name, "list": new})
	return ""


# Every plan between two places, whoever drew it.
func unplan(name: String, from: Vector2i, to: Vector2i) -> String:
	var low := from.min(to)
	var high := from.max(to)
	var gone: Array = _home().state.plans.keys().filter(func(at): return at == at.clamp(low, high))
	if not gone.is_empty():
		_home().change({"do": "plans", "what": "", "by": name, "list": gone})
	return ""


# One hit puts up one piece.
func build(name: String, at: Vector2i) -> String:
	var land := _home()
	var state := land.state
	if not state.plans.has(at):
		# Someone else has just done it.
		return "" if not piece_at(state, at).is_empty() else Homestead.GONE
	at = first_for(state, at)
	if Pieces.far_from(land.spot_of(name), at) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	var plan: Dictionary = state.plans[at]
	var why := why_not(state, plan.what, at, land.spots_here())
	if why != "":
		return why
	var pockets := Pockets.new(land, name)
	var cost: Dictionary = Things.PIECES[plan.what].cost
	if not pockets.take(cost):
		return still_needs(cost, pockets.count)
	var back := {}
	if Edges.is_cell(at):
		for id in _builds_on(state, Edges.cell_of(at)):
			if Things.BUILDS[state.builds[id].what].in == "Ground":
				back = Things.BUILDS[state.builds[id].what].cost.duplicate()
	var old := piece_at(state, at)
	if not old.is_empty():
		for item in Things.PIECES[old.what].cost:
			back[item] = back.get(item, 0) + Things.PIECES[old.what].cost[item]
	if not pockets.give(back):
		return Homestead.NO_ROOM
	if land.is_too_soon(name):
		return ""
	if Edges.is_cell(at):
		for id in _builds_on(state, Edges.cell_of(at)):
			if Things.BUILDS[state.builds[id].what].in == "Ground":
				land.change({"do": "build", "id": id, "build": null})
	pockets.keep()
	land.change({"do": "piece", "at": at, "piece": {"what": plan.what, "drew": plan.by, "built": name}})
	return ""


# Everything it cost comes back.
func take_down(name: String, at: Vector2i) -> String:
	var land := _home()
	var piece := piece_at(land.state, at)
	if piece.is_empty():
		return Homestead.GONE
	if Pieces.far_from(land.spot_of(name), at) > Homestead.BUILD_REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	if Edges.is_cell(at):
		var cell := Edges.cell_of(at)
		if not _builds_on(land.state, cell).is_empty():
			return MOVE_IT_FIRST
		for side in Plot.SIDES:
			if land.state.walls.has(Edges.between(cell, cell + side)) and not land.state.floors.has(cell + side):
				return WALLS_FIRST
	var pockets := Pockets.new(land, name)
	var cost: Dictionary = Things.PIECES[piece.what].cost
	if not pockets.give(cost):
		# Someone shut in with their hands full still has to get out, even if it's wasted.
		if Edges.is_cell(at) or not _is_shut_in(name):
			return Homestead.NO_ROOM
		pockets.reach_everywhere()
		pockets.give_what_fits(cost)
	land.change({"do": "piece", "at": at, "piece": null})
	pockets.keep()
	land.change({"do": "piece_removed", "by": name, "at": at, "gives": cost})
	return ""


func _is_shut_in(name: String) -> bool:
	var road := {}
	for x in Plot.SIZE.x:
		road[Vector2i(x, -1)] = true
	return Plot.way(Vector2i(_home().spot_of(name).floor()), road, _home().in_the_way()) == null


static func _builds_on(state: Dictionary, cell: Vector2i) -> Array:
	return state.builds.keys().filter(func(id): return Plot.area(state.builds[id]).has_point(cell))


# The finished piece here, or {}.
static func piece_at(state: Dictionary, at: Vector2i) -> Dictionary:
	return state.floors.get(Edges.cell_of(at), {}) if Edges.is_cell(at) else state.walls.get(at, {})


# What has to go up before this plan can: its floor, if that's only planned too, or itself.
static func first_for(state: Dictionary, at: Vector2i) -> Vector2i:
	if Edges.is_edge(at):
		var both := Edges.sides(at)
		if not both.any(func(cell): return state.floors.has(cell)):
			for cell in both:
				if state.plans.has(Edges.of_cell(cell)):
					return Edges.of_cell(cell)
	return at


# Why this can't go up here yet, or "". spots are where people are standing.
static func why_not(state: Dictionary, what: String, at: Vector2i, spots: Array) -> String:
	if not Pieces.goes_at(what, at):
		return Homestead.NONSENSE
	if Edges.is_cell(at):
		var cell := Edges.cell_of(at)
		if state.wild.has(cell):
			return Homestead.CLEAR_IT
		return NO_FIRES if _builds_on(state, cell).any(func(id): return state.builds[id].what == "campfire") else ""
	var both := Edges.sides(at)
	if not both.any(func(cell): return state.floors.has(cell)):
		return FLOOR_FIRST
	if state.builds.values().any(func(one): return Plot.area(one).has_point(both[0]) and Plot.area(one).has_point(both[1])):
		return Homestead.NOT_CLEAR
	if Things.PIECES[what].stops and spots.any(func(spot): return Edges.rect(at).grow(Walking.ELBOW - Walking.CLOSE * 2.0).has_point(spot)):
		return Homestead.SOMEONE_THERE
	return ""


# The first thing there isn't enough of. has says how many there are of something.
static func still_needs(cost: Dictionary, has: Callable) -> String:
	for item in cost:
		var short: int = cost[item] - has.call(item)
		if short > 0:
			return "Needs %s." % Things.some(item, short, "more ")
	return ""


# Whether what a save says about buildings makes sense.
static func is_sound(land: Dictionary) -> bool:
	for field in ["floors", "walls", "plans"]:
		if not land.get(field, {}) is Dictionary:
			return false
	for cell in land.get("floors", {}):
		if not cell is Vector2i or not _is_a_piece(land.floors[cell], Edges.of_cell(cell), ["drew", "built"]):
			return false
	for field in ["walls", "plans"]:
		for at in land.get(field, {}):
			if not at is Vector2i or field == "walls" and Edges.is_cell(at) or not _is_a_piece(land[field][at], at, ["drew", "built"] if field == "walls" else ["by"]):
				return false
	return true


static func _is_a_piece(piece: Variant, at: Vector2i, names: Array) -> bool:
	return piece is Dictionary and piece.get("what") is String and Things.PIECES.has(piece.what) and Pieces.goes_at(piece.what, at) and names.all(func(field): return piece.get(field) is String)
