class_name Zoning
extends RefCounted

# Shop zones on the host: what anyone asks of them, from anywhere, as storage's setup is. The rules are in Zones.
# Every change made for a request says who did it, with the zone's name, so everyone hears "Sam changed Cafe".

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func _zones() -> Dictionary:
	return _home().state.zones


# {do: "make" | "rename" | "delete", id, name}. Make takes the next id and the lowest "Shop %d" free, whatever's asked.
func ask_zone(name: String, args: Dictionary) -> String:
	var does: String = args.get("do") if args.get("do") is String else ""
	if does == "make":
		return _make(name)
	if not does in ["rename", "delete"] or not args.get("id") is int:
		return Homestead.NONSENSE
	if not _zones().has(args.id):
		return Zones.GONE
	if does == "delete":
		_send(name, {"do": "zone", "id": args.id, "zone": null}, _zones()[args.id].name)
		return ""
	return _rename(name, args.id, args.get("name"))


func _make(name: String) -> String:
	var state := _home().state
	if _zones().size() >= Zones.MOST:
		return Zones.TOO_MANY
	var zone := {"name": Zones.next_name(state), "cells": {}, "by": name, "is_auto": false, "is_painted": false}
	_send(name, {"do": "zone", "id": state.next_zone, "zone": zone}, zone.name)
	return ""


func _rename(name: String, id: int, typed: Variant) -> String:
	if not typed is String:
		return Homestead.NONSENSE
	var called := Looks.tidy(typed, Zones.NAME_LETTERS)
	if called == "":
		return Homestead.NONSENSE
	if called == _zones()[id].name:
		return ""
	for other in _zones():
		if other != id and _zones()[other].name.to_lower() == called.to_lower():
			return Zones.NAME_TAKEN
	_send(name, {"do": "zone_name", "id": id}, called)
	return ""


# A rectangle painted into a zone, or rubbed out of it. It's clipped to the plot. Painting takes tiles from any other zone
# and clears them of being kept out; rubbing out takes only this zone's tiles, and keeps them out.
func paint(name: String, id: int, from: Vector2i, to: Vector2i, is_on: bool) -> String:
	if not _zones().has(id):
		return Zones.GONE
	# Brought to just off the plot first, so a hostile corner can't overflow.
	var one := from.clamp(-Vector2i.ONE, Plot.SIZE)
	var other := to.clamp(-Vector2i.ONE, Plot.SIZE)
	var drawn := Rect2i(one.min(other), (other - one).abs() + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, Plot.SIZE))
	if not drawn.has_area():
		return Homestead.NONSENSE
	var has: Dictionary = _zones()[id].cells
	var cells := Plot.cells(drawn).filter(func(cell): return has.has(cell) != is_on)
	return _change_cells(name, id, cells, is_on)


# Every tile of a storage build in a zone leaves it, and is kept out, so it's back store and no zone grows over it again.
func not_for_sale(name: String, id: int) -> String:
	var state := _home().state
	if not state.builds.has(id):
		return Homestead.GONE
	var build: Dictionary = state.builds[id]
	var zone := Zones.zone_of(state, id)
	if not Zones.is_storage(build) or zone == 0:
		return Homestead.NONSENSE
	# By the zone each tile's in. Any that's in none is kept out along with the build's own zone's.
	var by_zone := {zone: []}
	for cell in _tiles_of(build):
		var in_zone := Zones.zone_at(state, cell)
		by_zone.get_or_add(in_zone if in_zone != 0 else zone, []).append(cell)
	for each in by_zone:
		_send(name, {"do": "zone_cells", "id": each, "cells": by_zone[each], "is_on": false, "by_hand": true}, _zones()[each].name)
	return ""


# Back-store storage put in the zone beside it, every tile, as painting would. The panel offers the zone that was beside
# it when it opened, so it's refused if that's changed since.
func put_in_zone(name: String, id: int, zone: int) -> String:
	var state := _home().state
	if not _zones().has(zone):
		return Zones.GONE
	if not state.builds.has(id):
		return Homestead.GONE
	var build: Dictionary = state.builds[id]
	if not Zones.is_storage(build) or Zones.zone_of(state, id) != 0:
		return Homestead.NONSENSE
	if Zones.beside(state, build) != zone:
		return Zones.GONE
	var has: Dictionary = _zones()[zone].cells
	return _change_cells(name, zone, _tiles_of(build).filter(func(cell): return not has.has(cell)), true)


# By hand. Nothing changes, so nothing's sent, when there are no cells.
func _change_cells(name: String, id: int, cells: Array, is_on: bool) -> String:
	if cells.is_empty():
		return ""
	if is_on and not Zones.fits(_home().state, id, cells.size()):
		return Zones.FULL % _zones()[id].name
	_send(name, {"do": "zone_cells", "id": id, "cells": cells, "is_on": is_on, "by_hand": true}, _zones()[id].name)
	return ""


static func _tiles_of(build: Dictionary) -> Array:
	return Plot.cells_of(build).filter(func(cell): return Plot.is_land(cell))


# A change made for a request: with who asked, and the zone's name, read before it's applied, so a delete still has it.
func _send(name: String, change: Dictionary, zone_name: String) -> void:
	_home().change(change.merged({"by": name, "says": true, "name": zone_name}))
