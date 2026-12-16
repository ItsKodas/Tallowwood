class_name Watering
extends RefCounted

# The morning step of watering: what the rain, the dry day and the sprinklers do between one day and the next, and filling,
# pouring and watering with a can. The host's only, apart from what's static. Nothing here is random, so the same land always
# gives the same morning.
#
# The water a can holds is kept with the person, as people[name].water, so handing a can over or putting it away doesn't move
# the water, and two cans hold no more than one.

const CAN_EMPTY := "The can's empty. Fill it at a tank or a pond."
const CAN_FULL := "The can's full."
const TANK_EMPTY := "The tank's empty."
const NOTHING_TO_WATER := "Nothing there needs water."

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Run as a day ends, with state.day still the day that's ending. ended is the hour it ended at, and been_here is everyone who
# was on the land at any point today. Sends one change for all of it, if anything changed.
func morning(ended: float, been_here: Array) -> void:
	var land := _home()
	var state: Dictionary = land.state
	var day: int = state.day
	var number: int = state.number
	var rained := Water.has_rained(number, day, ended)

	# The tanks the rain fills.
	var ids: Array = state.builds.keys()
	ids.sort()
	var levels := {}
	var tanks := {}
	for id: int in ids:
		var build: Dictionary = state.builds[id]
		if build.what != "tank":
			continue
		var was: int = build.get("water", 0)
		levels[id] = was
		if build.left > 0 or Water.is_covered(state, Plot.cells_of(build)):
			continue
		var since: float = build.done_hour if build.get("done_day", -1) == day and build.has("done_hour") else Weather.DAY_START
		levels[id] = mini(was + Water.tank_gain(number, day, ended, since), Water.TANK_HOLDS)
		if levels[id] != was:
			tanks[id] = levels[id]

	# The crops: watered, rained on, or left to wait.
	var soils := {}
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		var is_wet: bool = soil.get("watered", -1) == day or rained and not Water.is_covered(state, [cell])
		var by: String = soil.get("by", "")
		var after := Garden.overnight(soil, day, is_wet, by == "" or by in been_here)
		if after != soil:
			soils[cell] = after

	# The sprinklers water tomorrow's crops, from the tanks that are left.
	var tomorrow := day + 1
	for id: int in ids:
		var sprinkler: Dictionary = state.builds[id]
		if sprinkler.what != "sprinkler" or sprinkler.left > 0:
			continue
		var from: Vector2i = sprinkler.cell
		var sources: Array = Water.tanks_for(state, sprinkler)
		for offset in Water.SPRINKLES:
			var cell: Vector2i = from + offset
			var soil: Dictionary = soils.get(cell, state.soil.get(cell, {}))
			if soil.is_empty() or not Garden.is_growing(soil, tomorrow) or soil.get("watered", -1) == tomorrow:
				continue
			var from_tank := -1
			for tank: int in sources:
				if levels[tank] > 0:
					from_tank = tank
					break
			if from_tank < 0:
				break
			levels[from_tank] -= 1
			tanks[from_tank] = levels[from_tank]
			var wet := soil.duplicate()
			wet.watered = tomorrow
			soils[cell] = wet

	# A tank that ended where it began has nothing to tell.
	for id: int in tanks.keys():
		if tanks[id] == state.builds[id].get("water", 0):
			tanks.erase(id)
	if not soils.is_empty() or not tanks.is_empty():
		land.change({"do": "garden", "soil": soils, "tanks": tanks})


# A person's water from a save, put right: 0 if it's missing or makes no sense, and never more than a can holds.
static func fill_in(person: Dictionary) -> void:
	var water: Variant = person.get("water")
	person.water = clampi(water, 0, Water.CAN_HOLDS) if water is int else 0


# The can in their hand, from a tank or a pond. A tank gives what it has, and a pond never runs dry. Filling and pouring both
# send poured, which is only news, so anyone near hears the water.
func fill(name: String, id: int, slot: int) -> String:
	var land := _home()
	if not _is_can(name, slot):
		return Homestead.NONSENSE
	var why := _why_not_use(name, id, ["tank", "pond"])
	if why != "":
		return why
	var has: int = land.state.people[name].water
	if has >= Water.CAN_HOLDS:
		return CAN_FULL
	var build: Dictionary = land.state.builds[id]
	var gets := Water.CAN_HOLDS - has
	if build.what == "tank":
		var level: int = build.get("water", 0)
		if level <= 0:
			return TANK_EMPTY
		gets = mini(gets, level)
		land.set_build(id, {"water": level - gets})
	land.set_person(name, {"water": has + gets})
	land.change({"do": "poured", "by": name, "id": id})
	return ""


# Empties the can in their hand into a tank, as much as fits.
func pour(name: String, id: int, slot: int) -> String:
	var land := _home()
	if not _is_can(name, slot):
		return Homestead.NONSENSE
	var why := _why_not_use(name, id, ["tank"])
	if why != "":
		return why
	var has: int = land.state.people[name].water
	if has <= 0:
		return CAN_EMPTY
	var level: int = land.state.builds[id].get("water", 0)
	var goes := mini(has, Water.TANK_HOLDS - level)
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
	if not _is_can(name, slot) or cells.size() > Water.CAN_HOLDS * 2 or not cells.all(func(cell: Variant) -> bool: return cell is Vector2i):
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
		var wet: Dictionary = state.soil[cell].duplicate()
		wet.watered = state.day
		soils[cell] = wet
		has -= 1
	if soils.is_empty():
		return CAN_EMPTY if has <= 0 else NOTHING_TO_WATER
	land.change({"do": "garden", "soil": soils, "tanks": {}})
	land.set_person(name, {"water": has})
	# Only news, so everyone sees and hears it done.
	land.change({"do": "watered", "by": name, "cells": soils.keys()})
	return ""


# Whether someone standing at spot can water that tile: near enough, and not through a wall. Hands marks a row by this too.
static func reaches(spot: Vector2, cell: Vector2i, around: Obstacles) -> bool:
	var rect := Rect2i(cell, Vector2i.ONE)
	return Plot.far_from(spot, rect) <= Homestead.BUILD_REACH + Homestead.REACH_SLACK and Homestead.is_clear_to(spot, rect, around)


func _is_can(name: String, slot: int) -> bool:
	var bar: Array = _home().state.people[name].bar
	return slot >= 0 and slot < bar.size() and bar[slot] != null and bar[slot].item == Things.WATERING_CAN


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
