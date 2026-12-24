class_name OldTanks
extends RefCounted

# A save from before pipes, when there could be any number of tanks, or none: a sprinkler drew from any tank near it, and rain ran
# into a tank off any roof near it. Now there's one tank with all their water in, big enough for all they held, and pipes to everything
# that worked. It's done once for each save, as only one from before has no pipes.

# What one held, and cost.
const HELD := 100
const COST := {"planks": 10, "bricks": 4}
# How near a roof or a sprinkler had to be to a tank.
const ROOF_WITHIN := 2.0
const HOSE := 8.0

const ONE_NOW := "All your water's in one tank now, %s that holds %d."
const MADE_ONE := "Your water tank's %s now, which holds %d."
const PIPED := "Pipes underground run to everything that used it."
const COST_BACK := "What the other tanks cost is on a pallet by the highway."
const COST_OWED := "What the other tanks cost goes on a pallet by the highway once there's space."
const SEE_PIPES := "Pipes in build mode shows them."


# Gives the morning lines about it.
static func convert(state: Dictionary) -> Array:
	if state.has("pipes"):
		Pipes.drop_bad(state)
		_drop_extra(state)
		return []
	state.pipes = {}
	state.erase("gave_tank")
	Pipes.changed()
	# A planned tank was never paid for, and there's nowhere for another.
	for id: Variant in state.wanted.keys():
		if state.wanted[id].get("what") == Water.TANK:
			state.wanted.erase(id)
	var tanks := _tanks_in(state)
	if tanks.is_empty():
		return []
	# What each tank had to do with, before any goes.
	var goals := []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what in Water.SPRINKLERS and tanks.any(func(tank: int) -> bool: return Plot.far_from(Plot.middle_of(build), Plot.area(state.builds[tank])) <= HOSE):
			goals.append(Pipes.goals_of(build))
	for roof: Array in Water.roofs_of(state):
		if tanks.any(func(tank: int) -> bool: return _caught_off(state, state.builds[tank], roof)):
			goals.append(Pipes.goals_of_roof(roof))
	var water := 0
	for id: int in tanks:
		var was: Variant = state.builds[id].get("water", 0)
		water += clampi(was, 0, HELD) if was is int else 0
	var size := 0
	while size < Water.TANKS.size() - 1 and Water.TANKS[size].holds < tanks.size() * HELD:
		size += 1
	for id: int in tanks.slice(1):
		_take_away(state, id)
	var kept: Dictionary = state.builds[tanks[0]].duplicate()
	kept.erase("done_day")
	kept.erase("done_hour")
	kept.merge({"left": 0, "size": size, "water": mini(water, Water.TANKS[size].holds), "is_gift": true}, true)
	Homestead.apply(state, {"do": "build", "id": tanks[0], "build": kept})
	for cell in Pipes.lay_to(state, goals):
		state.pipes[cell] = true
	Pipes.changed()
	var called: String = Water.TANKS[size].name.to_lower()
	called = ("an " if called[0] in "aeiou" else "a ") + called
	var after := [] if state.pipes.is_empty() else [PIPED, SEE_PIPES]
	var holds: int = Water.TANKS[size].holds
	if tanks.size() == 1:
		return [" ".join([MADE_ONE % [called, holds]] + after)]
	var goods := {}
	for item: String in COST:
		goods[item] = COST[item] * (tanks.size() - 1)
	OldShops.owe(state, goods)
	return [" ".join([ONE_NOW % [called, holds]] + after), COST_OWED if state.has("owed_goods") else COST_BACK]


# The one that stays first: a finished one before one that's half built, and then the lowest number.
static func _tanks_in(state: Dictionary) -> Array:
	var out: Array = state.builds.keys().filter(func(id: int) -> bool: return state.builds[id].what == Water.TANK)
	out.sort_custom(func(one: int, other: int) -> bool:
		var is_done := [state.builds[one].get("left", 0) <= 0, state.builds[other].get("left", 0) <= 0]
		return is_done[0] if is_done[0] != is_done[1] else one < other)
	return out


# Rain ran off a roof into any tank this near that had the sky over it.
static func _caught_off(state: Dictionary, tank: Dictionary, roof: Array) -> bool:
	return not Water.is_covered(state, Plot.cells_of(tank)) and roof.any(func(cell: Vector2i) -> bool: return Plot.apart(Rect2i(cell, Vector2i.ONE), Plot.area(tank)) <= ROOF_WITHIN)


# Out of any planned move first, which goes with it if there's nothing else in it.
static func _take_away(state: Dictionary, id: int) -> void:
	for move: int in state.moves.keys():
		if id in state.moves[move].ids:
			state.moves[move].ids = state.moves[move].ids.filter(func(one: int) -> bool: return one != id)
			if state.moves[move].ids.is_empty() and state.moves[move].ats.is_empty():
				state.moves.erase(move)
	Homestead.apply(state, {"do": "build", "id": id, "build": null})


# Only ever the one, however a save came to have more. Its size and its water make sense.
static func _drop_extra(state: Dictionary) -> void:
	var tanks := _tanks_in(state)
	for id: int in tanks.slice(1):
		_take_away(state, id)
	if tanks.is_empty():
		return
	var tank: Dictionary = state.builds[tanks[0]]
	if not tank.get("size", 0) is int:
		tank.size = 0
	tank.left = 0
	tank.size = Water.size_of(tank)
	tank.water = clampi(tank.water, 0, Water.holds(tank)) if tank.get("water") is int else 0
