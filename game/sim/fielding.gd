class_name Fielding
extends RefCounted

# Fields on the host: what anyone asks of them in the Farming app, from anywhere, as shop zones are. The rules are in Paddocks.
# Every change says who did it, with the field's name, so everyone hears "Sam changed Back field".

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func _fields() -> Dictionary:
	return _home().state.fields


# {do: "make" | "rename" | "delete" | "grows" | "stand_in", id, name, how, crops, crop}. Make takes the next id and the lowest "Field %d" free,
# whatever's asked. crops is the names with commas between, as a request can't hold a list.
func ask_field(name: String, args: Dictionary) -> String:
	var does: String = args.get("do") if args.get("do") is String else ""
	if does == "make":
		return _make(name)
	if not does in ["rename", "delete", "grows", "stand_in"] or not args.get("id") is int:
		return Homestead.NONSENSE
	if not _fields().has(args.id):
		return Paddocks.GONE
	match does:
		"delete":
			_send(name, {"do": "field", "id": args.id, "field": null}, _fields()[args.id].name)
			return ""
		"rename":
			return _rename(name, args.id, args.get("name"))
		"stand_in":
			return _stand_in(name, args.id, args.get("crop"))
	return _set_grows(name, args.id, args.get("how"), args.get("crops", ""))


func _make(name: String) -> String:
	var state := _home().state
	if _fields().size() >= Paddocks.MOST:
		return Paddocks.TOO_MANY
	var field := {"name": Paddocks.next_name(state), "cells": {}, "how": Paddocks.ANYTHING, "crops": [], "by": name}
	_send(name, {"do": "field", "id": state.next_field, "field": field}, field.name)
	return ""


func _rename(name: String, id: int, typed: Variant) -> String:
	var called := Looks.tidy(typed, Paddocks.NAME_LETTERS) if typed is String else ""
	if called == "":
		return Homestead.NONSENSE
	if called == _fields()[id].name:
		return ""
	for other: int in _fields():
		if other != id and _fields()[other].name.to_lower() == called.to_lower():
			return Paddocks.NAME_TAKEN
	_send(name, {"do": "field_name", "id": id}, called)
	return ""


func _set_grows(name: String, id: int, how: Variant, listed: Variant) -> String:
	if not how in Paddocks.HOWS or not listed is String:
		return Homestead.NONSENSE
	var crops := []
	for crop: String in listed.split(",", false):
		if not Things.CROPS.has(crop) or crop in crops:
			return Homestead.NONSENSE
		if not Unlocks.is_item_open(_home().state, Things.CROPS[crop].seed):
			return Unlocks.NOT_YET
		crops.append(crop)
	if (how == Paddocks.CROPS) == crops.is_empty():
		return Homestead.NONSENSE
	var field: Dictionary = _fields()[id]
	if field.how == how and field.crops == crops:
		return ""
	_send(name, {"do": "field_grows", "id": id, "how": how, "crops": crops}, field.name)
	return ""


# What fills a field while none of its own crops are in season, or "" to let it wait.
func _stand_in(name: String, id: int, crop: Variant) -> String:
	var state := _home().state
	var field: Dictionary = _fields()[id]
	if not crop is String or field.how != Paddocks.CROPS or crop != "" and not Things.CROPS.has(crop):
		return Homestead.NONSENSE
	if crop != "" and not Unlocks.is_item_open(state, Things.CROPS[crop].seed):
		return Unlocks.NOT_YET
	if crop != "" and not Seasons.can_plant_now(state, crop):
		return Seasons.not_now(crop)
	if field.get("stand_in", "") != crop:
		_send(name, {"do": "field_stand_in", "id": id, "crop": crop}, field.name)
	return ""


# A rectangle painted into a field, or rubbed out of it, clipped to the plot. Painting takes tiles from any other field.
func paint(name: String, id: int, from: Vector2i, to: Vector2i, is_on: bool) -> String:
	var state := _home().state
	if not _fields().has(id):
		return Paddocks.GONE
	# Brought to just off the plot first, so a hostile corner can't overflow.
	var one := from.clamp(-Vector2i.ONE, Plot.SIZE)
	var other := to.clamp(-Vector2i.ONE, Plot.SIZE)
	var drawn := Rect2i(one.min(other), (other - one).abs() + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, Plot.SIZE))
	if not drawn.has_area():
		return Homestead.NONSENSE
	var has: Dictionary = _fields()[id].cells
	var cells := Plot.cells(drawn).filter(func(cell): return has.has(cell) != is_on)
	if cells.is_empty():
		return ""
	var fresh: int = cells.filter(func(cell): return Paddocks.at(state, cell) == 0).size() if is_on else 0
	if Paddocks.tiles(state) + fresh > Paddocks.MOST_TILES and fresh > 0:
		return Paddocks.FULL
	_send(name, {"do": "field_cells", "id": id, "cells": cells, "is_on": is_on}, _fields()[id].name)
	return ""


# Whether staff may ring Dot's when seeds run low.
func order_seeds(name: String, is_on: bool) -> String:
	if _home().state.orders_seeds != is_on:
		_home().change({"do": "seed_orders", "by": name, "is_on": is_on})
		_home().staff.seed_orders.look_soon()
	return ""


# With who asked, and the field's name, read before it's applied, so a delete still has it.
func _send(name: String, change: Dictionary, field_name: String) -> void:
	_home().change(change.merged({"by": name, "says": true, "name": field_name}))
