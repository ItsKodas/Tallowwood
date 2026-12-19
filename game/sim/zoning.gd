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
		_delete(name, args.id)
		return ""
	return _rename(name, args.id, args.get("name"))


# Its own tills are kept out, so they stay out of every shop until someone paints them in, moves them or
# builds them again, and it isn't made again. Then any shop that missed out on a zone can have one.
func _delete(name: String, id: int) -> void:
	var state := _home().state
	var waiting := _waiting()
	var own := Zones.shops_in(state, id).map(func(shop): return Zones.cell_of(state, state.builds[shop]))
	if not own.is_empty():
		_home().change({"do": "zone_cells", "by": name, "id": id, "cells": own, "is_on": false, "by_hand": true})
	_send(name, {"do": "zone", "id": id, "zone": null}, _zones()[id].name)
	_grow(waiting)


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


# By hand. Nothing changes, so nothing's sent, when there are no cells. A zone that made itself goes when its last sign or
# counter is painted into another, and a shop that missed out on a zone can have one then. Rubbing out never removes one.
# Everyone hears of a zone that loses tiles to it: that it changed, first, as its tiles leave it, or that it went.
func _change_cells(name: String, id: int, cells: Array, is_on: bool) -> String:
	var state := _home().state
	if cells.is_empty():
		return ""
	if is_on and not Zones.fits(state, id, cells.size()):
		return Zones.FULL % _zones()[id].name
	# {zone: its tiles being taken}
	var losing := {}
	for cell in cells if is_on else []:
		var other := Zones.zone_at(state, cell)
		if other != 0 and other != id:
			losing.get_or_add(other, []).append(cell)
	var waiting := _waiting() if not losing.is_empty() else []
	for other: int in losing:
		if not _goes(other, losing[other]):
			_send(name, {"do": "zone_cells", "id": other, "cells": losing[other], "is_on": false, "by_hand": false}, _zones()[other].name)
	_send(name, {"do": "zone_cells", "id": id, "cells": cells, "is_on": is_on, "by_hand": true}, _zones()[id].name)
	if _clear(losing.keys(), name, true):
		_grow(waiting)
	return ""


# Whether a zone goes once it's lost these tiles: one that made itself, unpainted and unnamed, left with no shop.
func _goes(id: int, losing: Array) -> bool:
	var state := _home().state
	var zone: Dictionary = _zones()[id]
	return zone.is_auto and not zone.is_painted and not zone.get("from_sign", false) and Zones.shops_in(state, id).all(func(shop): return Zones.cell_of(state, state.builds[shop]) in losing)


static func _tiles_of(build: Dictionary) -> Array:
	return Plot.cells_of(build).filter(func(cell): return Plot.is_land(cell))


# After any change to a build, once it's applied and queued, so everyone has the build before the zone change it caused.
# Only a build that was finished, or is now, matters. A shop moved or taken away takes its zone with it if the zone made
# itself and has no shop left. A shop finished or moved grows a zone round it, and then any room left goes to shops that
# missed out on a zone. And storage or a fridge or prep table finished or moved joins the zone of a shop beside it.
func after_build(was: Variant, id: int) -> void:
	var state := _home().state
	var now: Dictionary = state.builds.get(id, {})
	var was_done: bool = was is Dictionary and was.get("left", 0) <= 0
	var is_done: bool = not now.is_empty() and now.get("left", 0) <= 0
	if not was_done and not is_done:
		return
	var is_new := is_done and (not was_done or not Homestead.same_place(was, now))
	var waiting := []
	if was_done and (now.is_empty() or is_new) and Zones.is_shop(state, was):
		# Only its own zone can have lost its last shop. The shop that moved is never one that waits: it grows below,
		# before them, so moving it never hands its zone to another.
		var others := _waiting(id)
		if _clear([Zones.zone_at(state, Zones.cell_of(state, was))], _by(was)):
			waiting = others
	if is_new and Zones.is_shop(state, now):
		_grow_round(now, was if was_done and Zones.is_shop(state, was) else {})
	elif is_new and (Zones.is_storage(now) or Zones.is_kitchen(now)):
		var zone := Zones.joins(state, now, id)
		if zone != 0:
			_change({"do": "zone_cells", "id": zone, "cells": [Zones.cell_of(state, now)], "is_on": true, "by_hand": false}, _by(now))
	_grow(waiting)


# The finished tills in no zone, lowest id first.
func _waiting(moved := 0) -> Array:
	return Zones.shops_in(_home().state, 0).filter(func(id): return id != moved)


# Each of these zones that made itself, and isn't painted or named, goes if it has no shop left. Whether any went. When
# it went for something someone asked, everyone hears it.
func _clear(zones: Array, by: String, says := false) -> bool:
	var state := _home().state
	var any := false
	for id in zones:
		var zone: Dictionary = _zones().get(id, {})
		# A zone made from an old road sign keeps its tiles, and says there's no till (see OldShops).
		if not zone.is_empty() and zone.is_auto and not zone.is_painted and not zone.get("from_sign", false) and Zones.shops_in(state, id).is_empty():
			if says:
				_send(by, {"do": "zone", "id": id, "zone": null}, zone.name)
			else:
				_change({"do": "zone", "id": id, "zone": null}, by)
			any = true
	return any


# Shops that missed out on a zone, while there's room, except any whose own tile is kept out, or that's in a zone by now.
func _grow(waiting: Array) -> void:
	var state := _home().state
	for id in waiting:
		var build: Dictionary = state.builds.get(id, {})
		if not build.is_empty() and Zones.is_shop(state, build) and Zones.zone_of(state, id) == 0 and not state.kept_out.has(Zones.cell_of(state, build)):
			_grow_round(build)


# A new zone first if it needs one, then its tiles. When no more zones can be made, there's none, but its own tile stops
# being kept out all the same, so it has one once there's room. was is where a shop that moved was, so it can go back to
# its own zone.
func _grow_round(build: Dictionary, was := {}) -> void:
	var state := _home().state
	var grown := Zones.growth(state, build, was)
	var zone: int = grown.zone
	var own := Zones.cell_of(state, build)
	if zone < 0 and state.kept_out.has(own):
		_change({"do": "kept_out", "cells": [own], "is_on": false}, _by(build))
	if zone < 0 or grown.cells.is_empty():
		return
	var by := _by(build)
	if zone == 0:
		zone = state.next_zone
		_change({"do": "zone", "id": zone, "zone": {"name": Zones.next_name(state), "cells": {}, "by": by, "is_auto": true, "is_painted": false}}, by)
	var cells := []
	cells.assign(grown.cells)
	_change({"do": "zone_cells", "id": zone, "cells": cells, "is_on": true, "by_hand": false}, by)


# Whoever asked for what caused it, or else whoever's build it is.
func _by(build: Dictionary) -> String:
	return _home().asker if _home().asker != "" else build.get("by", "")


# A change zones made by themselves: nobody hears of it.
func _change(change: Dictionary, by: String) -> void:
	_home().change(change.merged({"by": by}))


# A change made for a request: with who asked, and the zone's name, read before it's applied, so a delete still has it.
func _send(name: String, change: Dictionary, zone_name: String) -> void:
	_home().change(change.merged({"by": name, "says": true, "name": zone_name}))
