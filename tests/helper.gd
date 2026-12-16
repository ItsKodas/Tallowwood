extends RefCounted

# What the tests about the land share.

const SAM := "Sam"
const JO := "Jo"

var land: Homestead


func start(names := [SAM]) -> void:
	land = Homestead.start(7)
	for i in names.size():
		land.arrive(names[i], Looks.clean({"name": names[i]}))
		land.stand(names[i], Plot.START_SPOTS[i])
	land.take_changes()


func clear_land() -> void:
	for cell in land.state.wild.keys():
		grow(cell, "")


func grow(cell: Vector2i, what: String) -> void:
	land.change({"do": "wild", "cell": cell, "what": what})


func give(name: String, goods: Dictionary) -> void:
	var bar: Array = land.state.people[name].bar.duplicate(true)
	for item in goods:
		Bag.put(bar, item, goods[item])
	land.set_person(name, {"bar": bar})


func swing(name: String, slot: int, cells: Array) -> String:
	land._time += 1.0
	return land.request(name, "swing", {"slot": slot, "cells": cells})


# Places it with just enough, and hammers it until it's done. Gives its id, or 0 if it can't go there.
func build(name: String, what: String, cell: Vector2i, turn := 0) -> int:
	give(name, Things.BUILDS[what].cost)
	if land.request(name, "place", {"what": what, "cell": cell, "turn": turn}) != "":
		return 0
	var id: int = land.state.next_id - 1
	for i in Things.BUILDS[what].hits:
		land._time += 1.0
		land.request(name, "hammer", {"id": id})
	return id


func pack_count(name: String, item: String) -> int:
	return Bag.count(land.state.people[name].pack, item)


# Every slot of the hotbar taken, by stacks nobody gathers.
func fill_bar(name: String) -> void:
	var bar := Bag.empty(Things.BAR)
	for i in Things.BAR:
		bar[i] = {"item": "bricks", "count": Things.STACK}
	land.set_person(name, {"bar": bar})


func fill_pack(name: String) -> void:
	var pack := Bag.empty(Carry.slots_of(land.state.people[name].back))
	for i in pack.size():
		pack[i] = {"item": "planks", "count": Things.STACK}
	land.set_person(name, {"pack": pack})


func bar_count(name: String, item: String) -> int:
	return Bag.count(land.state.people[name].bar, item)


# Everything of one kind, wherever it is.
func all_of(item: String) -> int:
	var sum := 0
	for person in land.state.people.values():
		sum += Carry.count(person, item)
	for one in land.state.builds.values():
		sum += Bag.count(one.get("slots", []), item)
	return sum
