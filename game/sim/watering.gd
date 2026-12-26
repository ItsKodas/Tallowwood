class_name Watering
extends RefCounted

# The rain getting to the tank as it falls, the morning step of watering (what the dry day and the sprinklers do between one day and the
# next), and filling, pouring and watering with a can, laying pipes, and bare soil wearing away. The host's only, apart from what's static. Nothing here is random,
# so the same land always gives the same morning: which soil wears comes from the land's number, the day and the tile.
#
# The water a can holds is kept with the person, as people[name].water, so handing a can over or putting it away doesn't move
# the water, and two cans hold no more than one. A copper can anywhere on someone lets them carry more (Water.can_holds), and once
# it leaves them the extra goes with it: see spilt.

const CAN_EMPTY := "The can's empty. Fill it at the tank, a tap or a pond."
const CAN_FULL := "The can's full."
const NOTHING_TO_WATER := "Nothing there needs water."
const NOT_FROM_TANK := "Only what came out of the tank can go back in."
const NO_TANK := "There's no tank to join it to."
const NO_BIGGER := "There's no bigger tank to put in yet."
const TOO_DEAR := "That's more than you have."
const ALL_JOINED := "That's joined already."
# One bare tile in this many wears a stage further each night.
const WEARS := 3
# How many days before a crop dies the morning card says so.
const WARNS_BY := 2

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# The rain, as it falls.

# What a save says of today's rain, made sound. One from before it was kept has had none of it, as it all used to go in at the end
# of the day.
static func mend_rain(state: Dictionary) -> void:
	var rain: Variant = state.get("rain")
	if not rain is Dictionary or not rain.get("day") is int or not rain.get("to") is float or not rain.get("part") is float or not is_finite(rain.part):
		state.rain = {"day": state.day, "to": Weather.DAY_START, "part": 0.0}


# Every game hour, once it's struck.
func step() -> void:
	var state := _home().state
	if state.rain.day != state.day or floori(state.hour) > floori(state.rain.to):
		catch_rain(state.hour)


# What's fallen since last time, up to this hour today, goes into the tank off everything that's joined to it now. What there's no room
# for spills.
func catch_rain(until: float) -> void:
	var land := _home()
	var state := land.state
	var had: Dictionary = state.rain if state.rain.day == state.day else {"day": state.day, "to": Weather.DAY_START, "part": state.rain.part}
	var id := Water.tank_in(state)
	var hours := Water.rain_hours(state.number, state.day, until, had.to, Weather.forced_in(state), Seasons.began(state))
	var now := {"day": state.day, "to": maxf(until, had.to), "part": had.part}
	if id == 0 or hours.light + hours.heavy <= 0.0:
		# Nothing anyone else needs to hear of.
		state.rain = now
		return
	var falls: float = (hours.light + hours.heavy * Water.HEAVY_TIMES) * Water.fills_an_hour(state) + had.part
	var level := Water.level(state)
	var holds := Water.holds(state.builds[id])
	var water := mini(level + floori(falls), holds)
	now.part = 0.0 if water >= holds else falls - floorf(falls)
	land.change({"do": "rain", "id": id, "water": water, "rain": now})


# Pipes.

func pipe(name: String, cells: Array, is_on: bool) -> String:
	var why := Pipes.why_not_lay(cells)
	if why != "":
		return why
	var pipes: Dictionary = _home().state.pipes
	_lay(name, cells.filter(func(cell: Vector2i) -> bool: return pipes.has(cell) != is_on), is_on)
	return ""


# Joins these up to the tank, or everything there is with none.
func join_up(name: String, ids: Array) -> String:
	var state := _home().state
	if ids.size() > Pipes.MOST_AT_ONCE or not ids.all(func(id: Variant) -> bool: return id is int):
		return Homestead.NONSENSE
	if Water.tank_in(state) == 0:
		return NO_TANK
	var wants := Pipes.left_out(state, true) + Pipes.planned_left_out(state)
	var cells := Pipes.way_to_all(state, wants if ids.is_empty() else ids.filter(func(id: int) -> bool: return id in wants), ids.is_empty())
	if cells.is_empty():
		return ALL_JOINED
	_lay(name, cells, true)
	return ""


# What was joined to the tank stays joined once it's moved from was.
func after_tank_moved(was: Dictionary) -> void:
	_lay("", Pipes.way_after_move(_home().state, was), true)


# And something that takes water that was joined, once it's been moved.
func after_moved(id: int) -> void:
	_lay("", Pipes.way_to_all(_home().state, [id]), true)


# The tiles of these that are under a roof joined to the tank, asked before they're moved.
func joined_of(cells: Array) -> Array:
	var out := []
	for roof: Dictionary in Pipes.net(_home().state).roofs:
		if roof.is_joined:
			out += roof.cells.filter(func(cell: Vector2i) -> bool: return cell in cells)
	return out


# And afterwards, by how far they went, so a building that's moved still fills the tank.
func after_roofs_moved(cells: Array, off: Vector2i) -> void:
	if cells.is_empty():
		return
	var state := _home().state
	var goals := []
	for roof: Dictionary in Pipes.net(state).roofs:
		if not roof.is_joined and cells.any(func(cell: Vector2i) -> bool: return cell + off in roof.cells):
			goals.append(Pipes.goals_of_roof(roof.cells))
	_lay("", Pipes.lay_to(state, goals), true)


func _lay(name: String, cells: Array, is_on: bool) -> void:
	if not cells.is_empty():
		_home().change({"do": "pipes", "cells": cells, "is_on": is_on, "by": name})


# A bigger tank where this one stands, for what it costs. The water's kept, and so is everything joined to it.
func bigger_tank(name: String) -> String:
	var land := _home()
	var state := land.state
	var id := Water.tank_in(state)
	var next := Water.next_size(state)
	if next.is_empty():
		return NO_BIGGER
	var why := land.why_not_touch(name, state.builds[id])
	if why != "":
		return why
	if Homestead.carried_by(state, id) != "":
		return Homestead.CARRIED
	if next.money > state.money:
		return TOO_DEAR
	var pockets := Pockets.new(land, name)
	if not pockets.take(next.cost):
		return Carpentry.still_needs(next.cost, pockets.count)
	pockets.keep()
	land.today.tank = land.today.get("tank", 0) + next.money
	land.change({"do": "money", "money": state.money - next.money, "spent": {Books.SUPPLIES: next.money}})
	land.set_build(id, {"size": Water.size_of(state.builds[id]) + 1})
	land.change({"do": "bigger_tank", "by": name, "id": id})
	return ""


# The morning.

# Run as a day ends, with state.day still the day that's ending. ended is the hour it ended at, and been_here is everyone who
# was on the land at any point today. Sends one change for all of it, if anything changed.
func morning(ended: float, been_here: Array) -> void:
	catch_rain(ended)
	var land := _home()
	var state: Dictionary = land.state
	var day: int = state.day
	var number: int = state.number
	var rained := Water.has_rained_by(state, ended)

	# The crops: watered, rained on, or left to wait.
	var soils := {}
	# {what: how many tiles} that had none, for the morning card.
	var went_dry := {}
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		var is_wet: bool = soil.get("watered", -1) == day or rained and not Water.is_covered(state, [cell])
		var by: String = soil.get("by", "")
		var after := Garden.overnight(soil, day, is_wet, by == "" or by in been_here)
		if after != soil:
			soils[cell] = after
		if not is_wet and Garden.is_growing(soil, day) and not Garden.is_dead(after):
			went_dry[soil.what] = went_dry.get(soil.what, 0) + 1
	if not went_dry.is_empty():
		land.today.went_dry = went_dry

	# The sprinklers joined to the tank water tomorrow's crops, for as long as there's water in it.
	var tank := Water.tank_in(state)
	var ran := _run_sprinklers(soils, Water.level(state), day + 1)
	var level: int = ran.level
	if ran.missed > 0:
		land.today.ran_dry = ran.missed

	# Bare soil wears, a tile here and a tile there. One that's gone back to grass is null.
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		if not Garden.is_planted(soil) and wears(number, day, cell) and not _waits(cell):
			soils[cell] = Garden.wear(soil)

	var tanks := {tank: level} if level != Water.level(state) else {}
	if not soils.is_empty() or not tanks.is_empty():
		land.change({"do": "garden", "soil": soils, "tanks": tanks})


# What's growing that'll be dead within this many mornings if nothing waters it: {what: how many tiles}. day is the day that's starting, with
# last night already counted. Not what a friend who's away planted, as it gets no drier till they're back (morning).
static func dying(state: Dictionary, day: int, within := WARNS_BY) -> Dictionary:
	return Garden.count(state, func(_cell: Vector2i, soil: Dictionary) -> bool: return _is_dying(state, soil, day, within))


static func _is_dying(state: Dictionary, soil: Dictionary, day: int, within: int) -> bool:
	var by: String = soil.get("by", "")
	return Garden.is_growing(soil, day) and soil.get("dry", 0) >= Water.DIES_AT - within and soil.get("watered", -1) != day \
		and (by == "" or state.people.get(by, {}).get("here", false))


# Whether a load of water would save any of it: a sprinkler joined to the tank reaches it.
static func can_save(state: Dictionary, day: int) -> bool:
	return _sprinklers(state).any(func(id: int) -> bool:
		return Water.sprinkles(state.builds[id].what).any(func(offset: Vector2i) -> bool:
			var soil: Dictionary = state.soil.get(state.builds[id].cell + offset, {})
			return not soil.is_empty() and _is_dying(state, soil, day, WARNS_BY)))


# The finished ones joined to the tank, lowest first.
static func _sprinklers(state: Dictionary) -> Array:
	var ids: Array = Pipes.net(state).builds.keys().filter(func(id: int) -> bool: return state.builds[id].what in Water.SPRINKLERS and state.builds[id].left <= 0)
	ids.sort()
	return ids


# The sprinklers joined to the tank go round what's growing that hasn't had water on this day, until this much runs out, driest first, so a
# short tank never lets some die while others have water every day. What they water goes in soils, over what's there. With has_rained, what's out in the open has had its water. Gives {level: what's left, missed: how many tiles they'd have watered with more}.
func _run_sprinklers(soils: Dictionary, level: int, day: int, has_rained := false) -> Dictionary:
	var state := _home().state
	# {cell: how many days it's been dry}, in the order they're watered.
	var wants := {}
	for id: int in _sprinklers(state):
		var sprinkler: Dictionary = state.builds[id]
		for offset in Water.sprinkles(sprinkler.what):
			var cell: Vector2i = sprinkler.cell + offset
			var soil: Dictionary = soils.get(cell, state.soil.get(cell, {}))
			if soil.is_empty() or not Garden.is_growing(soil, day) or soil.get("watered", -1) == day or has_rained and not Water.is_covered(state, [cell]):
				continue
			wants[cell] = soil.get("dry", 0)
	var cells: Array = wants.keys()
	if cells.size() > level:
		var order := {}
		for cell: Vector2i in cells:
			order[cell] = order.size()
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return wants[a] > wants[b] if wants[a] != wants[b] else order[a] < order[b])
	var waters := clampi(level, 0, cells.size())
	for cell: Vector2i in cells.slice(0, waters):
		var wet: Dictionary = soils.get(cell, state.soil.get(cell)).duplicate()
		wet.watered = day
		soils[cell] = wet
	return {"level": level - waters, "missed": cells.size() - waters}


# A load of water's come. The sprinklers run straight away over whatever they had none for this morning, then the rest stays in the tank.
func pour_in(many: int) -> void:
	var land := _home()
	var state := land.state
	var id := Water.tank_in(state)
	var soils := {}
	var ran := _run_sprinklers(soils, Water.level(state) + many, state.day, Water.has_rained_by(state, state.hour))
	if soils.is_empty():
		land.set_build(id, {"water": ran.level})
	else:
		land.change({"do": "garden", "soil": soils, "tanks": {id: ran.level}})


# Whether it's in a field that's waiting for its crop's season.
func _waits(cell: Vector2i) -> bool:
	var crop := Paddocks.crop_for(_home().state, cell)
	return crop != "" and not Seasons.can_plant_now(_home().state, crop)


# Whether bare soil here wears on the night after this day.
static func wears(number: int, day: int, cell: Vector2i) -> bool:
	return hash([number, day, cell]) % WEARS == 0


# Waters seeds that have just gone in where a finished sprinkler joined to the tank reaches, if there's any in it. Gives whether one did.
func sprinkle(cell: Vector2i) -> bool:
	var land := _home()
	var state := land.state
	var level := Water.level(state)
	if level <= 0:
		return false
	for id: int in Pipes.net(state).builds:
		var sprinkler: Dictionary = state.builds[id]
		if sprinkler.what in Water.SPRINKLERS and sprinkler.left <= 0 and (cell - sprinkler.cell) in Water.sprinkles(sprinkler.what):
			land.set_build(Water.tank_in(state), {"water": level - 1})
			return true
	return false


# A person's water from a save, put right: 0 if it's missing or makes no sense, and never more than their can holds. pond is how
# much of it didn't come out of the tank, so can't go back in: from a pond, or what a dry tank gave. Older saves have none.
static func fill_in(person: Dictionary) -> void:
	var water: Variant = person.get("water")
	person.water = clampi(water, 0, Water.can_holds(person)) if water is int else 0
	var pond: Variant = person.get("pond")
	person.pond = clampi(pond, 0, person.water) if pond is int else 0


# What's in someone's can once they've put some on the garden. Pond water goes first, so as much tank water as can be is kept
# to go back in the tank.
static func after_watering(person: Dictionary, used: int) -> Dictionary:
	var water: int = person.get("water", 0)
	var pond: int = person.get("pond", 0)
	return {"water": water - used, "pond": maxi(pond - used, 0)}


# Someone as they are now, with no more water than they can hold. Homestead.apply asks this of every change to a person, so
# however a copper can leaves them, they never keep its water in an ordinary one.
static func spilt(person: Dictionary) -> Dictionary:
	var water: Variant = person.get("water")
	if not water is int or water <= Water.CAN_HOLDS:
		return person
	var over: int = water - Water.can_holds(person)
	return person if over <= 0 else person.merged(after_watering(person, over), true)


# The can in their hand, from the tank, a tap joined to it, or a pond. It always fills: once the tank's dry, the rest only counts as a
# pond's does, so nobody can fill the tank from nothing. Filling and pouring both send poured, which is only news, so anyone near hears the water.
func fill(name: String, id: int, slot: int) -> String:
	var land := _home()
	var state := land.state
	if not _is_can(name, slot):
		return Homestead.NONSENSE
	var why := _why_not_use(name, id, [Water.TANK, Pipes.TAP, "pond"])
	if why != "":
		return why
	if not Water.fills_cans(state, id):
		return Pipes.NOT_JOINED
	var person: Dictionary = state.people[name]
	var has: int = person.water
	var gets := Water.can_holds(person) - has
	if gets <= 0:
		return CAN_FULL
	var level := Water.level(state)
	var from_tank := 0 if state.builds[id].what == "pond" else mini(gets, level)
	if from_tank > 0:
		land.set_build(Water.tank_in(state), {"water": level - from_tank})
	land.set_person(name, {"water": has + gets, "pond": int(person.get("pond", 0)) + gets - from_tank})
	land.change({"do": "poured", "by": name, "id": id})
	return ""


# Why someone can't have a drink here, or "": the tank, or a tap that's joined to it.
func why_not_drink(name: String, id: int) -> String:
	var why := _why_not_use(name, id, [Water.TANK, Pipes.TAP])
	return why if why != "" else "" if Water.fills_cans(_home().state, id) else Pipes.NOT_JOINED


# Empties the can in their hand into the tank, as much as fits. Only water that came out of it goes back in: the rest stays in the
# can, so a pond can't stand in for the rain.
func pour(name: String, id: int, slot: int) -> String:
	var land := _home()
	if not _is_can(name, slot):
		return Homestead.NONSENSE
	var why := _why_not_use(name, id, [Water.TANK])
	if why != "":
		return why
	var has: int = land.state.people[name].water
	if has <= 0:
		return CAN_EMPTY
	var pond: int = land.state.people[name].get("pond", 0)
	if has <= pond:
		return NOT_FROM_TANK
	var level := Water.level(land.state)
	var goes := mini(has - pond, Water.holds(land.state.builds[id]) - level)
	if goes <= 0:
		return Homestead.FULL
	land.set_build(id, {"water": level + goes})
	land.set_person(name, {"water": has - goes})
	land.change({"do": "poured", "by": name, "id": id})
	return ""


# Waters along a row, in order, until the can's empty. A tile that doesn't need it, or that's too far off or behind a wall, is
# passed over and the rest still get watered.
func water_row(name: String, slot: int, cells: Array) -> String:
	var land := _home()
	if not _is_can(name, slot) or cells.size() > Water.can_holds(_home().state.people[name]) * 2 or not cells.all(func(cell: Variant) -> bool: return cell is Vector2i):
		return Homestead.NONSENSE
	var state: Dictionary = land.state
	var has: int = state.people[name].water
	var spot := land.spot_of(name)
	var soils := {}
	for cell: Vector2i in cells:
		if has <= 0:
			break
		if soils.has(cell) or not Water.needs_water(state, cell):
			continue
		if not reaches(spot, cell, land.in_the_way()):
			continue
		soils[cell] = Garden.watered(state.soil[cell], state.day)
		has -= 1
	if soils.is_empty():
		return CAN_EMPTY if has <= 0 else NOTHING_TO_WATER
	land.change({"do": "garden", "soil": soils, "tanks": {}})
	var person: Dictionary = state.people[name]
	land.set_person(name, after_watering(person, person.water - has))
	# Only news, so everyone sees and hears it done.
	land.change({"do": "watered", "by": name, "cells": soils.keys()})
	return ""


# Whether someone standing at spot can water that tile: near enough, and not through a wall. Hands marks a row by this too.
static func reaches(spot: Vector2, cell: Vector2i, around: Obstacles) -> bool:
	var rect := Rect2i(cell, Vector2i.ONE)
	return Plot.far_from(spot, rect) <= Water.ROW_REACH + Homestead.REACH_SLACK and Homestead.is_clear_to(spot, rect, around)


func _is_can(name: String, slot: int) -> bool:
	var bar: Array = _home().state.people[name].bar
	return slot >= 0 and slot < bar.size() and bar[slot] != null and bar[slot].item in Things.CANS


# Why someone can't fill from or pour into this, or "". kinds is what it has to be.
func _why_not_use(name: String, id: int, kinds: Array) -> String:
	var land := _home()
	if not land.state.builds.has(id):
		return Homestead.GONE
	var build: Dictionary = land.state.builds[id]
	if not build.what in kinds:
		return Homestead.NONSENSE
	if build.left > 0:
		return Homestead.FINISH_IT
	return land.why_not_reach(name, build)
