extends RefCounted

# What the tests about the land share.

const SAM := "Sam"
const JO := "Jo"

var land: Homestead

# These tests were written when the land was smaller and everyone started 22 tiles further back along the road. They still play
# there, cleared like where everyone starts now, so their tiles and spots mean what they did. It's all still on the land.
const PLAYS_AT := Vector2(-22.0, 0.0)


# New land comes with a full tank and a mailbox. Most tests are about something else, so they're taken away unless has_tank, and
# the next build gets the number it would have had without them.
func start(names := [SAM], has_tank := false) -> void:
	land = Homestead.start(7)
	for cell in land.state.wild.keys():
		if (Vector2(cell) + Vector2.ONE * 0.5).distance_to(Plot.START + PLAYS_AT) <= Plot.CLEARING:
			land.state.wild.erase(cell)
	if not has_tank:
		var ids: Array = land.state.builds.keys()
		ids.reverse()
		for id: int in ids:
			if land.state.builds[id].get("is_gift", false):
				land.change({"do": "build", "id": id, "build": null})
				if id == land.state.next_id - 1:
					land.state.next_id = id
	for i in names.size():
		land.arrive(names[i], Looks.clean({"name": names[i]}))
		land.stand(names[i], Plot.START_SPOTS[i] + PLAYS_AT)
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


# A finished till that sells these, or Everything here with none. Gives its id. Everyone who pays at an honesty box
# pays in full, so the takings come out the same every run.
func till_selling(items: Array, cell: Vector2i, what := Tills.BOX) -> int:
	land.traffic.box_roll = 0.0
	var id: int = land.state.next_id
	var till := {"items": items.duplicate(), "every_dish": false, "everything": items.is_empty(), "is_open": true}
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM, "till": till}
	if what == Tills.BOX:
		build.merge({"coins": 0, "notes": []})
	land.change({"do": "build", "id": id, "build": build})
	return id


# What drivers have paid: the wallet, and every honesty box's coins.
func paid() -> int:
	var boxes: Array = land.state.builds.values().filter(func(build): return Tills.is_box(build))
	return land.state.money + boxes.reduce(func(sum, box): return sum + box.get("coins", 0), 0)


# Traffic on its own. Lands with more going on (a kitchen, staff) drive those too, with the same name.
func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# Drives a little at a time until done says so. If most seconds pass first, it's an error (so the test fails), and false.
func drive_until(done: Callable, most := 120.0) -> bool:
	var waited := 0.0
	while not done.call():
		if waited >= most:
			push_error("drive_until: still not done after %.1f s" % most)
			return false
		drive(0.05)
		waited += 0.05
	return true
