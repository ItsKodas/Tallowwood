class_name Farming
extends RefCounted

# Hoeing, planting and picking. The host's only, apart from what's static.

const GROWING := "Something's growing there."
const NO_HOE_HERE := "That's no good for digging."
const NOTHING_TO_PICK := "It isn't ready to pick yet."
# How to clear it is said by whoever reads this, in their own keys.
const DEAD := "It's dead."
const TOO_ROUGH := "The soil's gone rough. Use the hoe on it first."

# The ones a tool does, instead of a hand.
const DIGS := ["till", "untill"]
const TOO_LATE := "Somebody got to that first."
const NOTHING_TO_DO := "Nothing there wants that."
const FRIENDS := "%s dug that today.\nPlant it one tile at a time."
# How many tiles go in one armful, and in one long row (Perks).
const MOST_PICKED := 25
const ROW := 10
# For whoever doesn't say what they thought was growing.
const ANYTHING := "anything"

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# What someone would do to this tile with this in their hand: "till", "untill", "plant", "pick", "water" or "". Picking takes
# nothing at all. A hoe freshens up bare soil that's worn, and does nothing to soil that's fresh.
static func job(state: Dictionary, cell: Vector2i, item: String) -> String:
	if state.soil.has(cell):
		var soil: Dictionary = state.soil[cell]
		if Garden.is_ripe(soil, state.day):
			return "pick"
		if Garden.is_dead(soil):
			return ""
		if item in Things.CANS:
			return "water" if Water.needs_water(state, cell) else ""
		if Things.kind_of(item) == Things.PICKAXE:
			return "" if Garden.is_planted(soil) else "untill"
		if item == Things.HOE:
			return "till" if not Garden.is_planted(soil) and soil.get("worn", Garden.FRESH) > Garden.FRESH else ""
		return "plant" if Garden.can_plant(soil) and Garden.crop_of(item) != "" else ""
	return "till" if item == Things.HOE and why_not_till(state, cell) == "" else ""


static func why_not_till(state: Dictionary, cell: Vector2i) -> String:
	if not Plot.is_land(cell):
		return NO_HOE_HERE
	if state.soil.has(cell):
		return GROWING if Garden.is_planted(state.soil[cell]) else ""
	if state.wild.has(cell):
		return Homestead.CLEAR_IT
	if state.floors.has(cell):
		return NO_HOE_HERE
	# A radio on a window ledge only hangs over the ground.
	if state.builds.values().any(func(build): return not Tops.rides(build) and cell in Plot.cells_of(build)):
		return Homestead.NOT_CLEAR
	if Shifts.is_held_cell(Shifts.holds(state), cell):
		return Shifting.MOVE_HERE
	return Homestead.PLANNED if state.plans.has(Edges.of_cell(cell)) or Carpentry.is_wanted_in(state, {"what": "pile", "cell": cell, "turn": 0}) else ""


# Whether it's bare soil that has to be hoed again before anything's planted.
static func is_too_rough(state: Dictionary, cell: Vector2i) -> bool:
	return state.soil.has(cell) and not Garden.is_planted(state.soil[cell]) and not Garden.can_plant(state.soil[cell])


# Which friend dug this bare soil today, or "". A row leaves it for them.
static func dug_by_friend(state: Dictionary, cell: Vector2i, name: String) -> String:
	var soil: Dictionary = state.soil.get(cell, {})
	var by: String = soil.get("by", "")
	return by if by != name and not Garden.is_planted(soil) and Garden.is_claimed(soil, state.day) else ""


# slot is what's in their hand. meant is what they saw that they'd be doing, in case somebody else has been there since.
func tend(name: String, cell: Vector2i, slot: int, meant := "") -> String:
	var land := _home()
	var carry := land.carried(name)
	var bar: Array = carry.bar
	if slot < 0 or slot >= bar.size():
		return Homestead.NONSENSE
	var off := _why_not_at(name, cell)
	if off != "":
		return off
	var item: String = "" if bar[slot] == null else bar[slot].item
	var does := job(land.state, cell, item)
	if meant != "" and does != meant:
		return TOO_LATE
	if does == "" and Garden.is_dead(land.state.soil.get(cell, {})):
		return DEAD
	if does == "" and item in Things.CANS:
		return Watering.NOTHING_TO_WATER
	if does == "" and Garden.crop_of(item) != "" and is_too_rough(land.state, cell):
		return TOO_ROUGH
	if does == "":
		return NOTHING_TO_PICK if Garden.is_planted(land.state.soil.get(cell, {})) else why_not_till(land.state, cell)
	# Nothing's planted where a move's landing, as it would hold the move up.
	if does == "plant" and Shifts.is_held_cell(Shifts.holds(land.state), cell):
		return Shifting.MOVE_HERE
	if does == "plant" and not Seasons.can_plant_now(land.state, Garden.crop_of(item)):
		return Seasons.not_now(Garden.crop_of(item))
	# Hands are as quick as whoever's clicking.
	if does in DIGS and land.is_too_soon(name):
		return ""
	# Nothing there at all is grass again.
	var soil: Variant = null if does == "untill" else Garden.dug(name, land.state.day)
	var what := ""
	var gives := {}
	var grades := {}
	var water: int = land.state.people[name].get("water", 0)
	var planted_by := []
	match does:
		"plant":
			what = Garden.crop_of(item)
			soil = Garden.plant(what, land.state.day, name)
			# Where it's rained already today, the sprinklers save their water.
			if not Water.looks_watered(land.state.merged({"soil": {cell: soil}}, true), cell) and land.watering.sprinkle(cell):
				soil.watered = land.state.day
			Bag.take_from(bar, slot, 1)
		"pick":
			what = land.state.soil[cell].what
			gives = {what: Things.CROPS[what].gives}
			if not Carry.fits(carry, gives):
				return land.no_room()
			var like := Garden.mark(land.state, land.state.soil[cell])
			grades = {Trades.grade_of(like): gives[what]}
			Carry.put(carry, what, gives[what], like)
			land.today.gathered[what] = land.today.gathered.get(what, 0) + gives[what]
			land.ingredients.picked([land.state.soil[cell]], gives[what])
			planted_by.append(land.state.soil[cell].get("by", ""))
			soil = Garden.picked(land.state.soil[cell], land.state.day)
		"water":
			if water <= 0:
				return Watering.CAN_EMPTY
			what = land.state.soil[cell].what
			soil = Garden.watered(land.state.soil[cell], land.state.day)
	land.change({"do": "soil", "cell": cell, "soil": soil})
	if does in DIGS:
		land.resting.worked(name, Energy.MEDIUM)
	if does == "water":
		land.set_person(name, Watering.after_watering(land.state.people[name], 1))
	elif not does in DIGS:
		land.set_carried(name, carry)
	land.change({"do": "tended", "by": name, "cell": cell, "does": does, "what": what, "gives": gives}.merged({} if grades.is_empty() else {"grades": grades, "planted_by": planted_by}))
	return ""


# Everything ripe in the patch round this tile, as far as they can reach and carry (Perks.ARMFUL).
func armful(name: String, cell: Vector2i) -> String:
	var land := _home()
	var state := land.state
	if not _has(name, Perks.ARMFUL):
		return Homestead.NONSENSE
	var off := _why_not_at(name, cell)
	if off != "":
		return off
	if not Garden.is_ripe(state.soil.get(cell, {}), state.day):
		return TOO_LATE
	var what: String = state.soil[cell].what
	var each: int = Things.CROPS[what].gives
	var carry := land.carried(name)
	var spot := land.spot_of(name)
	var around := land.in_the_way()
	var soils := {}
	# How many of each grade.
	var grades := {}
	var planted_by := {}
	for one: Vector2i in Garden.patch(state, cell, func(to: Vector2i) -> bool: return Watering.reaches(spot, to, around), MOST_PICKED):
		if not Carry.fits(carry, {what: each}):
			break
		var like := Garden.mark(state, state.soil[one])
		grades[Trades.grade_of(like)] = grades.get(Trades.grade_of(like), 0) + each
		Carry.put(carry, what, each, like)
		planted_by[state.soil[one].get("by", "")] = true
		soils[one] = Garden.picked(state.soil[one], state.day)
	if soils.is_empty():
		return land.no_room()
	var gives := {what: each * soils.size()}
	land.today.gathered[what] = land.today.gathered.get(what, 0) + gives[what]
	land.ingredients.picked(soils.keys().map(func(one): return state.soil[one]), each)
	land.change({"do": "garden", "soil": soils, "tanks": {}})
	land.set_carried(name, carry)
	land.change({"do": "tended", "by": name, "cell": cell, "does": "pick", "what": what, "gives": gives, "cells": soils.keys(), "grades": grades, "planted_by": planted_by.keys()})
	return ""


# A row hoed, or planted with the seeds in this slot, in order (Perks.LONG_ROWS). A tile that can't be is passed over and the rest still are.
func row(name: String, slot: int, cells: Array) -> String:
	var land := _home()
	var state := land.state
	var carry := land.carried(name)
	var bar: Array = carry.bar
	if not _has(name, Perks.LONG_ROWS) or slot < 0 or slot >= bar.size() or bar[slot] == null or cells.size() > ROW \
			or not cells.all(func(cell: Variant) -> bool: return cell is Vector2i):
		return Homestead.NONSENSE
	var item: String = bar[slot].item
	var does := "till" if item == Things.HOE else "plant"
	var what := Garden.crop_of(item)
	if does == "plant" and what == "":
		return Homestead.NONSENSE
	if does == "plant" and not Seasons.can_plant_now(state, what):
		return Seasons.not_now(what)
	if does == "till" and land.is_too_soon(name):
		return ""
	var spot := land.spot_of(name)
	var around := land.in_the_way()
	var holds := Shifts.holds(state)
	var soils := {}
	for cell: Vector2i in cells:
		if soils.has(cell) or bar[slot] == null or job(state, cell, item) != does or not Watering.reaches(spot, cell, around) or does == "plant" and Shifts.is_held_cell(holds, cell):
			continue
		# What a friend's just dug is theirs to plant. One tile at a time still can be, if they've asked for a hand.
		if does == "plant" and dug_by_friend(state, cell, name) != "":
			continue
		if does == "till":
			soils[cell] = Garden.dug(name, state.day)
			continue
		var soil := Garden.plant(what, state.day, name)
		if not Water.looks_watered(state.merged({"soil": {cell: soil}}, true), cell) and land.watering.sprinkle(cell):
			soil.watered = state.day
		soils[cell] = soil
		Bag.take_from(bar, slot, 1)
	if soils.is_empty():
		return NOTHING_TO_DO
	land.change({"do": "garden", "soil": soils, "tanks": {}})
	if does == "plant":
		land.set_carried(name, carry)
	else:
		land.resting.worked(name, Energy.MEDIUM)
	land.change({"do": "tended", "by": name, "cell": soils.keys()[0], "does": does, "what": what, "gives": {}, "cells": soils.keys()})
	return ""


func _has(name: String, perk: String) -> bool:
	return Perks.has(_home().state, Whose.id_of(_home().state, name), Trades.GROWER, perk)


# Digs up what's growing here, or lets bare soil go back to grass. Seeds only come back on the day they went in.
func clear(name: String, cell: Vector2i, meant := ANYTHING) -> String:
	var land := _home()
	if not land.state.soil.has(cell):
		return Homestead.GONE
	if meant != ANYTHING and meant != land.state.soil[cell].what:
		return TOO_LATE
	var off := _why_not_at(name, cell, Homestead.BUILD_REACH)
	if off != "":
		return off
	var soil: Dictionary = land.state.soil[cell]
	var gives := {}
	if Garden.is_planted(soil) and soil.planted == land.state.day:
		gives[Things.CROPS[soil.what].seed] = 1
		var pockets := Pockets.new(land, name)
		if not pockets.give(gives):
			return _home().no_room()
		pockets.keep()
	land.change({"do": "soil", "cell": cell, "soil": Garden.dug(name, land.state.day) if Garden.is_planted(soil) else null})
	land.resting.worked(name, Energy.MEDIUM)
	land.change({"do": "tended", "by": name, "cell": cell, "does": "clear", "what": soil.what, "gives": gives})
	return ""


func _why_not_at(name: String, cell: Vector2i, within := Homestead.REACH) -> String:
	var land := _home()
	var rect := Rect2i(cell, Vector2i.ONE)
	if not Plot.is_land(cell) or Plot.far_from(land.spot_of(name), rect) > within + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	return "" if Homestead.is_clear_to(land.spot_of(name), rect, land.in_the_way()) else Homestead.BEHIND_WALL


# Anything in a save that doesn't make sense is dropped, so it's never a reason not to open it.
static func drop_bad_soil(state: Dictionary) -> void:
	if not state.soil is Dictionary:
		state.soil = {}
	for cell in state.soil.keys():
		if not cell is Vector2i or not Plot.is_land(cell) or not Garden.is_soil(state.soil[cell]):
			state.soil.erase(cell)
		else:
			Garden.fill_in(state.soil[cell], state.day)
