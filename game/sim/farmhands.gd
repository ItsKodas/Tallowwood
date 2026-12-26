class_name Farmhands
extends RefCounted

# What a Farmhand does, on the host, and a Whatever's needed hand when it's quiet: waters the dry crops in the gardens of their zone (Staff.works_in; Anywhere is every
# garden) and picks what's ripe, as one of us would, then carries the harvest to storage, clears what's died and plants what's
# needed (Planting). A Farmhand works every field as well (Paddocks), wherever it is.
#
# What to plant is worked out once for everyone, every LOOKS_EVERY: see _look. They fetch up to SEEDS_AT_ONCE seeds, plant the
# lot, then water them. Bare soil is planted anywhere they work, hoed first if it's worn, and new ground is only dug in a field.
#
# On their walker, host only (never saved or sent): farm, {cell, id, leg} for where they're off to (a tile, or the tank, a tap, a pond or
# storage) and how long they've walked, and store_at, when to look for storage again after none had room; water, what's in
# their can, and tank, whether it came out of the tank (not from a pond, nor from a dry one). They fill it only when it's empty, and
# only with as much as the dry crops need; when they stop, the tank's water goes back in it (any other's just tipped out), and a save
# has it back in the tank too. seeds is what they're planting, as loads are, and goes back the same way.
# fetch is {seed: many} they're on their way for, so nobody else counts on them. The harvest is in loads, as a Stocker's goods are, so bedtime, a save and going home put it away as they do.

# They pick until their arms hold this many stacks, then take it to storage.
const ARMFUL := 2
# Seconds a tile takes to water, and a crop to pick.
const WATERS_IN := 0.6
const PICKS_IN := 1.0
# And to dig, plant or clear. A little slower than any of us.
const DIGS_IN := 1.5
const PLANTS_IN := 0.8
# As many as a can waters.
const SEEDS_AT_ONCE := Water.CAN_HOLDS
# How often what to plant is worked out, at most.
const LOOKS_EVERY := 10.0
# With nowhere for the harvest, they hold it and look again after this long.
const TRIES_AGAIN := 20.0
# A tile, tank or storage they couldn't get to is left out for this long.
const SKIPS_FOR := 60.0
# How many places a look tries a way to, at most, so a land of gardens behind a fence is never all walked through at once.
const WAYS_A_LOOK := 4

var _land: WeakRef
var _clock := 0.0
# {cell or id: when it's tried again}, for each walker's name.
var _skips := {}
# {[zone, crop]: when to look again} for what nowhere had room for. A look goes through all the storage there is.
var _full := {}
# What there is to plant, or {} before the first look: see _look.
var _plan := {}
# Obstacles.parts, and what was in the way when it was worked out.
var _parts := {}
var _parts_with: Obstacles = null


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func clear() -> void:
	_skips.clear()
	_full.clear()
	_plan.clear()


func step(seconds: float) -> void:
	_clock += seconds


# Counts the time on the way. Too long, and they stop and what they were going to is left out for a while.
func walked(walker: Dictionary, seconds: float) -> void:
	var farm: Dictionary = walker.farm
	if _target(farm) == null:
		return
	farm.leg = farm.get("leg", 0.0) + seconds
	if farm.leg > Staff.LEG_SECONDS:
		walker.way = []
		_skip(walker, _target(farm))
		farm.erase("cell")
		farm.erase("id")


# Off the job, or off home: no more farm work, and what they hold is put away at once (Trips.put_away_now).
func stop(walker: Dictionary) -> void:
	if not walker.has("farm"):
		return
	leave(walker)
	walker.way = []
	_skips.erase(walker.name)


# Something else wants them (a Whatever's needed hand): their harvest, water and seeds are put away at once, and the way they're on
# is left alone, as it may be for what's next. Before a trip, not after: put_away_now ends one.
func leave(walker: Dictionary) -> void:
	if not walker.has("farm"):
		return
	_store_now(walker)
	walker.erase("farm")
	_pour_back(walker)
	_seeds_back(walker)
	_home().staff.trips.put_away_now(walker)


# What they've picked goes where they'd have carried it, as far as there's room. What's left is put_away_now's, which only knows
# the back store, then the ground.
func _store_now(walker: Dictionary) -> void:
	var home := _home()
	var one: Variant = home.state.get("staff", {}).get(walker.name)
	if walker.has("trip") or not one is Dictionary:
		return
	var zone := Staff.works_in(home.state, one)
	for item: String in _held(walker):
		var places := _places_for(walker, zone, item, _held(walker)[item])
		for place: Array in places.shares + places.rest:
			_put_in(walker, place[0], item, place[1], Trips.like_of(walker.loads, item))


# Up to this many off what they hold and into this storage. Gives how many went in.
func _put_in(walker: Dictionary, id: int, item: String, held: int, like: Dictionary) -> int:
	var home := _home()
	var build: Dictionary = home.state.builds[id]
	var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
	var many := mini(held, home.staff.trips.room(home.state, id, item, like))
	var put := many - Bag.put(slots, item, many, like) if many > 0 else 0
	if put > 0:
		home.set_build(id, {"slots": slots})
		_unload(walker, item, put)
	return put


# What's left in their can back in the tank, as far as it fits. A pond's, or what a dry tank gave, is tipped out.
func _pour_back(walker: Dictionary) -> void:
	var home := _home()
	var id := Water.tank_in(home.state)
	var goes := _goes_back(home.state, walker)
	walker.erase("water")
	walker.erase("tank")
	if goes > 0:
		home.set_build(id, {"water": Water.level(home.state) + goes})


static func _goes_back(state: Dictionary, walker: Dictionary) -> int:
	var id := Water.tank_in(state)
	if id == 0 or not walker.get("tank", false):
		return 0
	return mini(walker.get("water", 0), Water.holds(state.builds[id]) - Water.level(state))


# The seeds in their hand back where they came from, or, if that's gone or full, wherever goods in their arms would be put.
func _seeds_back(walker: Dictionary) -> void:
	var home := _home()
	var state := home.state
	var rest := []
	for load: Dictionary in walker.get("seeds", []):
		var from: Dictionary = state.builds.get(load.from, {})
		var left: int = load.many
		if from.has("slots") and Homestead.carried_by(state, load.from) == "":
			var slots: Array = from.slots.duplicate(true)
			left = Bag.put(slots, load.item, load.many)
			if left < load.many:
				home.set_build(load.from, {"slots": slots})
		if left > 0:
			rest.append(load.merged({"many": left}, true))
	walker.erase("seeds")
	if rest.is_empty():
		return
	var arms: Array = walker.get("loads", [])
	walker.loads = rest
	home.staff.trips.put_away_now(walker)
	walker.loads = arms


# A save never has water in anyone's can: the tank's water is put back in it in the copy only, and they carry on with it here.
func water_back_in(copy: Dictionary) -> void:
	for walker: Dictionary in _home().staff.walkers:
		var goes := _goes_back(copy, walker)
		if goes > 0:
			copy.builds[Water.tank_in(copy)].water = Water.level(copy) + goes


# Gives whether they found something to do. In order: a full armful to storage; a dry crop watered, or their can filled
# first; a ripe crop picked; what they hold to storage; a dead crop cleared; seeds planted; and a seed pallet of theirs cleared.
func work(walker: Dictionary, one: Dictionary) -> bool:
	var state := _home().state
	var farm: Dictionary = walker.get_or_add("farm", {})
	if not walker.has("loads"):
		walker.loads = []
	var zone := Staff.works_in(state, one)
	var is_full := _stacks(walker.loads) >= ARMFUL
	var can_store: bool = not walker.loads.is_empty() and _clock >= farm.get("store_at", 0.0)
	walker.doing = "farming"
	if is_full and can_store and _to_storage(walker, zone):
		return true
	# A Farmhand with nowhere to put a harvest holds it and stops. A Whatever's needed hand is called away all day, and puts down what
	# they hold each time, so they leave a crop on the plant, where it keeps, unless there's somewhere for it.
	var crops := _crops(walker, one, zone, not is_full, one.job == "needed")
	var dry: Array = crops[0]
	if not dry.is_empty():
		if walker.get("water", 0) > 0:
			if _water(walker, dry):
				return true
		elif _fill(walker, dry.size()):
			return true
	if not is_full and _pick(walker, crops[1]):
		return true
	if can_store and _to_storage(walker, zone):
		return true
	if _plant(walker, one, zone):
		return true
	if walker.loads.is_empty() and _clear_pallet(walker, zone):
		return true
	farm.erase("cell")
	farm.erase("id")
	walker.doing = "idle"
	return false


# Whether they work this tile: in their zone, or for a Farmhand, in any field. fields and zones are the two lookups.
static func works(one: Dictionary, zone: int, cell: Vector2i, fields: Dictionary, zones: Dictionary) -> bool:
	return zone == Staff.ANYWHERE or zones.get(cell, 0) == zone or one.job == "farmhand" and fields.has(cell)


# {cell: true} for the tiles the others are on their way to.
func _taken(walker: Dictionary) -> Dictionary:
	var out := {}
	for other in _home().staff.walkers:
		if other != walker and other.get("farm", {}).has("cell"):
			out[other.farm.cell] = true
	return out


# The tiles they work that want water, and (with picks) those ripe to pick, nearest first: [dry, ripe], in one look
# through the soil. Those another farmhand's going to, those left out for a while and those walled off are left out. So are
# the ones planted today, while they've seeds in hand: they plant the lot, then water it.
# With only_room, a ripe one nowhere has room for is left out too.
func _crops(walker: Dictionary, one: Dictionary, zone: int, picks: bool, only_room := false) -> Array:
	var home := _home()
	var state := home.state
	var taken := _taken(walker)
	var fields := Paddocks.lookup(state)
	var zones := Zones.lookup(state)
	var is_planting := walker.has("seeds")
	var rained := Water.has_rained_by(state, state.hour)
	var part := part_at(Vector2i(walker.at.floor()))
	var dry := []
	var ripe := []
	var has_room := {}
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		var what: String = soil.what
		if what == "" or taken.has(cell) or _is_skipped(walker, cell) or not works(one, zone, cell, fields, zones) or not is_in_part(cell, part):
			continue
		if picks and Garden.is_ripe(soil, state.day):
			if only_room and not has_room.has(what):
				has_room[what] = _has_room(walker, zone, what)
			if has_room.get(what, true):
				ripe.append(cell)
		# Water.needs_water, with the rain worked out once.
		elif Garden.is_growing(soil, state.day) and soil.get("watered", Garden.NEVER) != state.day and not (is_planting and soil.planted == state.day) \
				and not (rained and not Water.is_covered(state, [cell])):
			dry.append(cell)
	return [_nearest(dry, walker.at), _nearest(ripe, walker.at)]


# These tiles, nearest first, and of two as near, the one further back, then further left.
static func _nearest(cells: Array, at: Vector2) -> Array:
	var keys := []
	for cell: Vector2i in cells:
		keys.append(Vector3(at.distance_squared_to(Vector2(cell) + Vector2.ONE * 0.5), cell.y, cell.x))
	# Vectors go in order by themselves, many times quicker than by asking about each pair.
	keys.sort()
	return keys.map(func(key: Vector3) -> Vector2i: return Vector2i(int(key.z), int(key.y)))


# The nearest dry tile they can reach from here gets watered, as a can does (Watering.water_row): else they walk to one.
func _water(walker: Dictionary, cells: Array) -> bool:
	var home := _home()
	var state := home.state
	var blocked := home.in_the_way()
	for cell: Vector2i in cells:
		if Watering.reaches(walker.at, cell, blocked):
			var wet: Dictionary = state.soil[cell].duplicate()
			wet.watered = state.day
			home.change({"do": "garden", "soil": {cell: wet}, "tanks": {}})
			walker.water -= 1
			home.change({"do": "watered", "by": walker.name, "cells": [cell]})
			_face(walker, Vector2(cell) + Vector2.ONE * 0.5)
			walker.farm.erase("cell")
			walker.farm.did = "watering"
			home.staff.did(walker.name, Skills.GARDEN)
			walker.wait = WATERS_IN
			return true
	return _walk_to_tile(walker, cells)


# The nearest ripe crop they can reach from here is picked, as Farming.tend picks it: else they walk to one.
func _pick(walker: Dictionary, cells: Array) -> bool:
	var home := _home()
	var state := home.state
	for cell: Vector2i in cells:
		if _reaches(walker, cell):
			var soil: Dictionary = state.soil[cell]
			var what: String = soil.what
			var gives := {what: Things.CROPS[what].gives}
			home.today.gathered[what] = home.today.gathered.get(what, 0) + gives[what]
			home.ingredients.picked([soil], gives[what], true)
			home.change({"do": "soil", "cell": cell, "soil": Garden.picked(soil, state.day)})
			_take(walker, what, gives[what], cell, Garden.mark(state, soil, true))
			home.staff.worth.picked(walker.name, what, gives[what])
			home.change({"do": "tended", "by": walker.name, "cell": cell, "does": "pick", "what": what, "gives": gives, "planted_by": [soil.get("by", "")]})
			_face(walker, Vector2(cell) + Vector2.ONE * 0.5)
			walker.farm.erase("cell")
			walker.farm.did = "picking"
			home.staff.did(walker.name, Skills.GARDEN)
			walker.wait = PICKS_IN
			return true
	return _walk_to_tile(walker, cells)


func _reaches(walker: Dictionary, cell: Vector2i) -> bool:
	var rect := Rect2i(cell, Vector2i.ONE)
	return Plot.far_from(walker.at, rect) <= Homestead.REACH + Homestead.REACH_SLACK and Homestead.is_clear_to(walker.at, rect, _home().in_the_way())


# Into their arms, with what they've picked already. whose is the mark of whoever planted it (Garden.mark), so one load can be lots.
static func _take(walker: Dictionary, item: String, many: int, cell: Vector2i, whose := {}) -> void:
	for load: Dictionary in walker.loads:
		if load.item == item and load.from == 0 and load.get("picked", false):
			_add_lot(load, many, whose)
			return
	var load := {"item": item, "many": 0, "from": 0, "cell": cell, "picked": true}
	_add_lot(load, many, whose)
	walker.loads.append(load)


# This many more on a load. Lots with the same mark that aren't dated yet go together.
static func _add_lot(load: Dictionary, many: int, whose: Dictionary) -> void:
	var lots: Array = Bag.first_lots(load.get("like", {}), load.many) if load.many > 0 else []
	load.many += many
	for i in lots.size():
		if not lots[i].has("day") and lots[i].get("by", "") == whose.get("by", "") and Trades.grade_of(lots[i]) == Trades.grade_of(whose):
			lots[i] = lots[i].merged({"count": lots[i].count + many}, true)
			many = 0
			break
	if many > 0:
		lots.append(whose.merged({"count": many}))
	var like := Bag.like_of(lots)
	if like.is_empty():
		load.erase("like")
	else:
		load.like = like


# Which part of the land this tile's in (Obstacles.parts), or 0 if there's no telling. Someone standing in something is in the part
# they can step out to.
func part_at(cell: Vector2i) -> int:
	var blocked := _home().in_the_way()
	if blocked != _parts_with:
		# What's in the way is made afresh whenever anything wild goes, even long grass, which was never in it.
		if _parts_with == null or [blocked.cells, blocked.grown, blocked.edges, blocked.shut] != [_parts_with.cells, _parts_with.grown, _parts_with.edges, _parts_with.shut]:
			_parts = blocked.parts()
		_parts_with = blocked
	if _parts.has(cell):
		return _parts[cell]
	var out := 0
	for side in Plot.SIDES:
		if _parts.has(cell + side) and blocked.is_open(cell, cell + side):
			# Between two parts, such as with a fence put down on them, they could step out to either.
			if out != 0 and out != _parts[cell + side]:
				return 0
			out = _parts[cell + side]
	return out


# Whether a tile's in that part, so there's a way to it that nothing but a parked car could close. As part_at has just left it.
func is_in_part(cell: Vector2i, part: int) -> bool:
	return part == 0 or _parts.get(cell, part) == part


# Off to the first of these tiles there's a way to, to stand on it or beside it, with no wall between.
func _walk_to_tile(walker: Dictionary, cells: Array) -> bool:
	var blocked := _home().in_the_way()
	var from := Vector2i(walker.at.floor())
	for cell: Vector2i in cells.slice(0, WAYS_A_LOOK):
		var goals := {}
		for off: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + off
			if Plot.can_walk_on(next) and not blocked.is_taken(next) and (next == cell or blocked.is_open(next, cell)):
				goals[next] = true
		var way: Variant = Plot.way(from, goals, blocked)
		if way == null or way.is_empty():
			_skip(walker, cell)
			continue
		_set_off(walker, way, {"cell": cell})
		return true
	return false


# Planting.

# What there is to plant, worked out for everyone at most every LOOKS_EVERY, as this step's slow look (Staff._planned), and kept
# up to date by whoever plants in between. Once a field changes it's worked out again at once, whoever's looked. Gives false while
# there's none, and someone's had this step's.
#   fields: Paddocks.lookup, which is a new one whenever a field changes
#   short: {crop: {need, lacks}}, as Planting.short
#   spots: {cell: crop} for every tile that could be planted now, or once it's hoed: the crop a field has for it, or "" for
#     whatever's short. None in a field set to Leave it, dug or cleared by one of us today, or with a move planned on it
#   dead: {cell: true} for what's to be cleared
#   seeds: {id: {seed: many}}, where there are any
#   water: {id: {part: true}}: where a can can be filled (Water.fills_cans), with the parts of the land they can be got at from
func _look() -> bool:
	var home := _home()
	var state := home.state
	var fields := Paddocks.lookup(state)
	if not _plan.is_empty() and is_same(_plan.fields, fields):
		if _clock < _plan.again_at:
			return true
		if home.staff._planned:
			return true
	elif _plan.is_empty() and home.staff._planned:
		return false
	home.staff._planned = true
	var stock := Planting.stock(state)
	# What's in their arms isn't in storage yet, but it will be.
	for walker: Dictionary in home.staff.walkers:
		for load: Dictionary in walker.get("loads", []):
			stock.crops[load.item] = stock.crops.get(load.item, 0) + load.many
	for id: int in stock.seeds.keys():
		for seed: String in stock.seeds[id].keys():
			stock.seeds[id][seed] = _spare_seeds(id, seed, stock.seeds[id][seed])
	_plan = {"again_at": _clock + LOOKS_EVERY, "short": Planting.short(state, stock.crops), "spots": {}, "dead": {}, "seeds": stock.seeds, "water": {}, "fields": fields}
	var blocked := home.in_the_way()
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if Water.fills_farmhands(state, id):
			var from := {}
			for cell: Vector2i in Trips.beside(build, blocked):
				from[part_at(cell)] = true
			_plan.water[id] = from
	var planned := Planting.planned_cells(state)
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		if fields.has(cell) and state.fields[fields[cell]].how == Paddocks.LEAVE:
			continue
		if Garden.is_dead(soil):
			_plan.dead[cell] = true
		elif not Garden.is_planted(soil) and not Garden.is_claimed(soil, state.day) and not planned.has(cell):
			_set_aside(cell)
	for cell: Vector2i in fields:
		if not state.soil.has(cell) and state.fields[fields[cell]].how != Paddocks.LEAVE and Planting.can_dig(state, cell, planned):
			_set_aside(cell)
	return true


# A tile to plant, and with what: see _plan. One that's waiting for its crop's season is left be.
func _set_aside(cell: Vector2i) -> void:
	var state := _home().state
	var crop := Paddocks.crop_for(state, cell)
	if crop == "" or Seasons.can_plant_now(state, crop):
		_plan.spots[cell] = crop


# How many of these seeds here are for planting. As a Stocker's sources: none from storage left out for a while, nor what somebody's
# already on their way for.
func _spare_seeds(id: int, seed: String, many: int) -> int:
	var held: Dictionary = _home().staff.trips.held
	return 0 if held.skip.has(id) else maxi(many - held.from.get(id, {}).get(seed, 0), 0)


# The next of it: a dead crop cleared, the seeds in their hand planted, or more fetched. None are planted with nothing to water
# them from.
func _plant(walker: Dictionary, one: Dictionary, zone: int) -> bool:
	walker.farm.erase("fetch")
	if not _look():
		return false
	var state := _home().state
	var fields := Paddocks.lookup(state)
	var zones := Zones.lookup(state)
	var taken := _taken(walker)
	# Nothing's fetched for a tile they can't get to.
	var part := part_at(Vector2i(walker.at.floor()))
	var is_mine := func(cell: Vector2i) -> bool:
		return is_in_part(cell, part) and works(one, zone, cell, fields, zones) and not taken.has(cell) and not _is_skipped(walker, cell)
	if _clear_dead(walker, _plan.dead.keys().filter(is_mine)):
		return true
	var has_water: bool = _plan.water.keys().any(func(id): return (part == 0 or _plan.water[id].has(part)) and not _is_skipped(walker, id))
	var spots: Array = _plan.spots.keys().filter(is_mine) if has_water else []
	if walker.has("seeds"):
		if _sow(walker, spots):
			return true
		_seeds_back(walker)
		# Where they went back to is worked out again before anyone fetches more.
		_plan.again_at = 0.0
		return false
	return _fetch(walker, spots)


func _clear_dead(walker: Dictionary, cells: Array) -> bool:
	var home := _home()
	cells = _nearest(cells, walker.at)
	for cell: Vector2i in cells:
		if not Garden.is_dead(home.state.soil.get(cell, {})):
			_plan.dead.erase(cell)
		elif _reaches(walker, cell):
			var what: String = home.state.soil[cell].what
			home.change({"do": "soil", "cell": cell, "soil": Garden.BARE.duplicate()})
			_plan.dead.erase(cell)
			_did(walker, cell, "clear", what, DIGS_IN)
			return true
	return _walk_to_tile(walker, cells.filter(func(cell): return _plan.dead.has(cell)))


# The nearest tile that takes what's in their hand is planted, or hoed first. Those for whatever's short take the shortest of
# what they hold, and are used where they're already dug before any new ground is. Gives false once there's none left to try.
func _sow(walker: Dictionary, spots: Array) -> bool:
	var home := _home()
	var state := home.state
	var held := {}
	for load: Dictionary in walker.seeds:
		held[Garden.crop_of(load.item)] = true
	var next := _shortest_of(held.keys())
	var set_out := []
	var dug := []
	var undug := []
	for cell: Vector2i in spots:
		var crop: String = _plan.spots[cell]
		if crop != "":
			if held.has(crop):
				set_out.append(cell)
		elif next != "":
			(dug if Garden.can_plant(state.soil.get(cell, {"worn": Garden.ROUGH})) else undug).append(cell)
	var cells := _nearest(set_out + (undug if dug.is_empty() else dug), walker.at)
	var planned: Variant = null
	for cell: Vector2i in cells:
		if not _reaches(walker, cell):
			continue
		# Looked at again as it's done: any of us may have been there since.
		if planned == null:
			planned = Planting.planned_cells(state)
		if not _is_still(cell, planned):
			_plan.spots.erase(cell)
			continue
		if not Garden.can_plant(state.soil.get(cell, {"worn": Garden.ROUGH})):
			# Long grass is cut as it's dug, and comes to nothing, as it does under anything built.
			if state.wild.has(cell):
				home.change({"do": "wild", "cell": cell, "what": ""})
			home.change({"do": "soil", "cell": cell, "soil": Garden.BARE.duplicate()})
			_did(walker, cell, "till", "", DIGS_IN)
			return true
		var crop: String = _plan.spots[cell] if _plan.spots[cell] != "" else next
		_take_seed(walker, Things.CROPS[crop].seed)
		# Nobody's in particular, so it dries out and dies whoever's here.
		var soil := Garden.plant(crop, state.day)
		# As when one of us plants: a sprinkler that reaches waters it at once, unless it's rained.
		if not Water.looks_watered(state.merged({"soil": {cell: soil}}, true), cell) and home.watering.sprinkle(cell):
			soil.watered = state.day
		home.change({"do": "soil", "cell": cell, "soil": soil})
		_plan.spots.erase(cell)
		if _plan.short.has(crop):
			_plan.short[crop].lacks -= Planting.gives_in_time(crop, state.day)
		_did(walker, cell, "plant", crop, PLANTS_IN)
		return true
	cells = cells.filter(func(cell): return _plan.spots.has(cell))
	# With no way to the nearest few, such as past a parked car, they keep the seeds and try the rest next step.
	return _walk_to_tile(walker, cells) or cells.any(func(cell): return not _is_skipped(walker, cell))


# Whether a tile that could be planted at the last look still can.
func _is_still(cell: Vector2i, planned: Dictionary) -> bool:
	var state := _home().state
	if not state.soil.has(cell):
		return Paddocks.at(state, cell) != 0 and Planting.can_dig(state, cell, planned)
	var soil: Dictionary = state.soil[cell]
	return not Garden.is_planted(soil) and not Garden.is_claimed(soil, state.day) and not planned.has(cell)


# The shortest for its need of these crops, or "" if none of them's short.
func _shortest_of(crops: Array) -> String:
	var among := {}
	for crop: String in crops:
		if _plan.short.has(crop) and _plan.short[crop].lacks > 0.001:
			among[crop] = _plan.short[crop]
	return Planting.shortest(among)


static func _take_seed(walker: Dictionary, seed: String) -> void:
	for load: Dictionary in walker.seeds:
		if load.item == seed:
			load.many -= 1
			break
	walker.seeds = walker.seeds.filter(func(load): return load.many > 0)
	if walker.seeds.is_empty():
		walker.erase("seeds")


# Everyone sees and hears it done, as when one of us does it.
func _did(walker: Dictionary, cell: Vector2i, does: String, what: String, seconds: float) -> void:
	_home().change({"do": "tended", "by": walker.name, "cell": cell, "does": does, "what": what, "gives": {}})
	_face(walker, Vector2(cell) + Vector2.ONE * 0.5)
	walker.farm.erase("cell")
	walker.farm.did = "planting" if does == "plant" else "digging"
	_home().staff.did(walker.name, Skills.GARDEN)
	walker.wait = seconds


# Off to the nearest storage with the seeds that matter most, and as many there as they'll plant at once.
func _fetch(walker: Dictionary, spots: Array) -> bool:
	var home := _home()
	var state := home.state
	var wants := _seeds_wanted(walker, spots)
	if wants.is_empty():
		return false
	var first: String = wants.keys()[0]
	var ids: Array = _plan.seeds.keys().filter(func(id): return _plan.seeds[id].get(first, 0) > 0 and state.builds.has(id) and not _is_skipped(walker, id))
	_by_distance(state, ids, walker.at)
	if ids.is_empty() or not _is_at(walker, state.builds[ids[0]]):
		if not _walk_to_build(walker, ids):
			return false
		# Held for them until they're there.
		var there: Dictionary = _plan.seeds[walker.farm.id]
		walker.farm.fetch = {}
		for seed: String in wants:
			if there.get(seed, 0) > 0:
				walker.farm.fetch[seed] = mini(wants[seed], there[seed])
		return true
	var id: int = ids[0]
	var build: Dictionary = state.builds[id]
	var slots: Array = build.get("slots", []).duplicate(true) if Homestead.carried_by(state, id) == "" else []
	var got := []
	for seed: String in wants:
		var many := Bag.take(slots, seed, mini(wants[seed], _spare_seeds(id, seed, Bag.count(slots, seed))))
		if many > 0:
			got.append({"item": seed, "many": many, "from": id, "cell": Vector2i(Plot.middle_of(build).floor())})
	walker.farm.erase("id")
	# Someone's had them since: it's looked at again, by whoever comes next.
	_plan.again_at = 0.0
	if got.is_empty():
		_plan.seeds.erase(id)
		return false
	walker.seeds = got
	home.set_build(id, {"slots": slots})
	_face(walker, Plot.middle_of(build))
	walker.wait = 0.5
	return true


# {seed: many}, up to SEEDS_AT_ONCE between them, for these tiles: what's shortest first, a seed at a time, then the crops
# fields are set to. Less what the others have in hand or are on their way for, so no two go for the same seeds or tiles.
func _seeds_wanted(walker: Dictionary, spots: Array) -> Dictionary:
	var state := _home().state
	# The tiles for whatever's short, and {crop: tiles} for those set to one.
	var free := 0
	var set_to := {}
	for cell: Vector2i in spots:
		var crop: String = _plan.spots[cell]
		if crop == "":
			free += 1
		else:
			set_to[crop] = set_to.get(crop, 0) + 1
	var there := {}
	for id: int in _plan.seeds:
		if not _is_skipped(walker, id):
			for seed: String in _plan.seeds[id]:
				there[seed] = there.get(seed, 0) + _plan.seeds[id][seed]
	var lacks: Dictionary = _plan.short.duplicate(true)
	for other: Dictionary in _home().staff.walkers:
		if other == walker:
			continue
		var theirs: Dictionary = other.get("farm", {}).get("fetch", {}).duplicate()
		for seed: String in theirs:
			there[seed] = there.get(seed, 0) - theirs[seed]
		for load: Dictionary in other.get("seeds", []):
			theirs[load.item] = theirs.get(load.item, 0) + load.many
		for seed: String in theirs:
			var crop := Garden.crop_of(seed)
			for i: int in theirs[seed]:
				if set_to.get(crop, 0) > 0 and not (lacks.has(crop) and lacks[crop].lacks > 0.0 and free > 0):
					set_to[crop] -= 1
				elif lacks.has(crop):
					lacks[crop].lacks -= Planting.gives_in_time(crop, state.day)
					free -= 1
	var out := {}
	var many := 0
	while many < SEEDS_AT_ONCE and free > 0:
		var among := {}
		for crop: String in lacks:
			if lacks[crop].lacks > 0.001 and there.get(Things.CROPS[crop].seed, 0) > 0:
				among[crop] = lacks[crop]
		var crop := Planting.shortest(among)
		if crop == "":
			break
		var seed: String = Things.CROPS[crop].seed
		out[seed] = out.get(seed, 0) + 1
		there[seed] -= 1
		lacks[crop].lacks -= Planting.gives_in_time(crop, state.day)
		free -= 1
		many += 1
	for crop: String in set_to:
		var seed: String = Things.CROPS[crop].seed
		var goes := mini(mini(set_to[crop], there.get(seed, 0)), SEEDS_AT_ONCE - many)
		if goes > 0:
			out[seed] = out.get(seed, 0) + goes
			many += goes
	return out


# What's left on a pallet of seeds they ordered, when it's keeping them from ordering more (SeedOrders): an armful of what
# there's room for in storage, which _to_storage takes there. With no room it's left where it is. One kind at a time, and one hand
# at a time, as two could both be counting on the same empty slot.
func _clear_pallet(walker: Dictionary, zone: int) -> bool:
	var home := _home()
	var state := home.state
	if not home.staff.seed_orders.is_held_up or home.staff.walkers.any(func(one): return one != walker and one.get("loads", []).any(func(load): return load.get("clears", false))):
		return false
	var ids: Array = state.builds.keys().filter(func(id): return Deliveries.is_staffs(state.builds[id]) and not _is_skipped(walker, id) \
		and not _takes_off(walker, zone, id).is_empty())
	_by_distance(state, ids, walker.at)
	if ids.is_empty() or not _is_at(walker, state.builds[ids[0]]):
		return _walk_to_build(walker, ids)
	var id: int = ids[0]
	var build: Dictionary = state.builds[id]
	var slots: Array = build.slots.duplicate(true)
	var goes := _takes_off(walker, zone, id)
	for seed: String in goes:
		var many := Bag.take(slots, seed, goes[seed])
		walker.loads.append({"item": seed, "many": many, "from": id, "cell": Vector2i(Plot.middle_of(build).floor()), "clears": true})
	home.set_build(id, {"slots": slots})
	_face(walker, Plot.middle_of(build))
	walker.farm.erase("id")
	# What's where has changed, for whoever plants next.
	_plan.again_at = 0.0
	walker.wait = 0.5
	return true


# {seed: many}: up to an armful of one kind off this pallet, of what there's room for in storage and nobody else is on their way
# for. {} for none.
func _takes_off(walker: Dictionary, zone: int, id: int) -> Dictionary:
	for seed: String in Things.SEEDS:
		var many := mini(_spare_seeds(id, seed, Bag.count(_home().state.builds[id].slots, seed)), floori(float(ARMFUL) * Bag.stack_of(seed)))
		if many <= 0:
			continue
		var places := _places_for(walker, zone, seed, many)
		var room: int = (places.shares + places.rest).reduce(func(sum, place): return sum + place[1], 0)
		if room > 0:
			return {seed: mini(many, room)}
	return {}


# Their can filled at the nearest of the tank, a tap or a pond, as Watering.fill does, with only as much as this many dry tiles need;
# else they walk to it.
func _fill(walker: Dictionary, needed: int) -> bool:
	var home := _home()
	var state := home.state
	var ids: Array = state.builds.keys().filter(func(id: int) -> bool: return Water.fills_farmhands(state, id) and not _is_skipped(walker, id))
	_by_distance(state, ids, walker.at)
	for id: int in ids:
		var build: Dictionary = state.builds[id]
		if _is_at(walker, build):
			var gets := mini(Water.CAN_HOLDS, needed)
			var level := Water.level(state)
			# A dry tank still fills it, but none of that goes back in.
			walker.tank = build.what != "pond" and level > 0
			if walker.tank:
				gets = mini(gets, level)
				home.set_build(Water.tank_in(state), {"water": level - gets})
			walker.water = gets
			home.change({"do": "poured", "by": walker.name, "id": id})
			_face(walker, Plot.middle_of(build))
			walker.farm.erase("id")
			walker.wait = WATERS_IN
			return true
	return _walk_to_build(walker, ids)


# What they hold goes where it's wanted most (Harvest): the nearest of the shops that use it, each up to its share, then the rest
# wherever's best. Their zone's storage and the back store's, or anywhere's for Anywhere. Whatever there's no place for waits in their arms
# behind the rest, and with no place for any of it they look again in TRIES_AGAIN.
func _to_storage(walker: Dictionary, zone: int) -> bool:
	var state := _home().state
	var held := _held(walker)
	for item: String in held:
		var places := _places_for(walker, zone, item, held[item])
		var goes: Array = places.shares if not places.shares.is_empty() else places.rest
		if goes.is_empty():
			continue
		var many := {}
		for place: Array in goes:
			many[place[0]] = place[1]
		var ids := many.keys()
		if not places.shares.is_empty():
			_by_distance(state, ids, walker.at)
		var first: Dictionary = state.builds[ids[0]]
		if not _is_at(walker, first):
			return _walk_to_build(walker, ids.slice(0, 1))
		_put_in(walker, ids[0], item, many[ids[0]], Trips.like_of(walker.loads, item))
		_face(walker, Plot.middle_of(first))
		walker.farm.erase("id")
		walker.wait = 0.5
		return true
	walker.farm.store_at = _clock + TRIES_AGAIN
	return false


# {item: many} in their arms.
static func _held(walker: Dictionary) -> Dictionary:
	var out := {}
	for load: Dictionary in walker.get("loads", []):
		out[load.item] = out.get(load.item, 0) + load.many
	return out


# Harvest.places for this many of what they hold, less what they've lately found no way to.
func _places_for(walker: Dictionary, zone: int, item: String, many: int) -> Dictionary:
	var home := _home()
	var held: Dictionary = home.staff.trips.held.duplicate()
	held.skip = held.skip.duplicate()
	for what: Variant in _skips.get(walker.name, {}):
		if what is int and _is_skipped(walker, what):
			held.skip[what] = true
	var zones: Array = Zones.index(home.state).keys() if zone == Staff.ANYWHERE else [zone, 0]
	return Harvest.places(home.state, item, many, zones, walker.at, held, Trips.like_of(walker.loads, item))


# Whether there's room somewhere for another picking of this, on top of what they hold.
func _has_room(walker: Dictionary, zone: int, item: String) -> bool:
	if _clock < _full.get([zone, item], 0.0):
		return false
	var needs: int = Things.CROPS[item].gives + _held(walker).get(item, 0)
	var places := _places_for(walker, zone, item, needs)
	if (places.shares + places.rest).reduce(func(sum, place): return sum + place[1], 0) >= needs:
		return true
	_full[[zone, item]] = _clock + TRIES_AGAIN
	return false


static func _unload(walker: Dictionary, item: String, many: int) -> void:
	Trips._unload(walker, item, many, 0)


# Within reach of it, and not through a wall.
func _is_at(walker: Dictionary, build: Dictionary) -> bool:
	return Plot.far_from(walker.at, Plot.area(build)) <= Homestead.REACH + Homestead.REACH_SLACK \
		and Homestead.is_clear_to_build(walker.at, build, _home().in_the_way())


func _walk_to_build(walker: Dictionary, ids: Array) -> bool:
	var home := _home()
	var blocked := home.in_the_way()
	var from := Vector2i(walker.at.floor())
	for id: int in ids.slice(0, WAYS_A_LOOK):
		var way: Variant = Plot.way(from, Trips.beside(home.state.builds[id], blocked), blocked)
		if way == null or way.is_empty():
			_skip(walker, id)
			continue
		_set_off(walker, way, {"id": id})
		return true
	return false


func _set_off(walker: Dictionary, way: Array, to: Dictionary) -> void:
	var farm: Dictionary = walker.farm
	farm.erase("cell")
	farm.erase("id")
	farm.merge(to, true)
	farm.leg = 0.0
	walker.way = way


static func _by_distance(state: Dictionary, ids: Array, at: Vector2) -> void:
	var far := {}
	for id: int in ids:
		far[id] = Plot.far_from(at, Plot.area(state.builds[id]))
	ids.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b] if far[a] != far[b] else a < b)


# How many stacks their arms hold, with part stacks added up, so a bit of everything isn't an armful.
static func _stacks(loads: Array) -> float:
	return loads.reduce(func(sum, load): return sum + float(load.many) / Bag.stack_of(load.item), 0.0)


static func _target(farm: Dictionary) -> Variant:
	return farm.get("cell", farm.get("id"))


static func _face(walker: Dictionary, to: Vector2) -> void:
	if walker.at.distance_to(to) > 0.02:
		walker.facing = (to - walker.at).angle()


func _skip(walker: Dictionary, what: Variant) -> void:
	if what != null:
		_skips.get_or_add(walker.name, {})[what] = _clock + SKIPS_FOR


func _is_skipped(walker: Dictionary, what: Variant) -> bool:
	return _skips.get(walker.name, {}).get(what, -1.0) > _clock
