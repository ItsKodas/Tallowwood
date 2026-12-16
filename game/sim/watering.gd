class_name Watering
extends RefCounted

# The morning step of watering: what the rain, the dry day and the sprinklers do between one day and the next. The host's only.
# Nothing here is random, so the same land always gives the same morning.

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
