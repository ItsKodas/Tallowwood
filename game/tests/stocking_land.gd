extends "res://tests/kitchen_land.gd"

# A shop with stock to carry: the kitchen's counter, table and fridge, a crate in the counter's zone and one out the back.

var crate_in := 0
var back := 0
var zone := 0
var _staffed := 0


# The kitchen's fridge set up for meals, so ingredients go in crates.
func meals_only() -> void:
	land.set_build(fridge, {"takes": {"tags": ["Meal"], "items": []}})


func shop(names := [SAM]) -> void:
	kitchen(names)
	crate_in = put("crate", Vector2i(22, 11))
	back = put("crate", Vector2i(60, 40))
	zone = Zones.zone_of(land.state, counter)
	land.state.hour = 12.0


# This storage holds exactly these goods, and nothing more than its slots hold.
func fill(id: int, goods: Dictionary) -> void:
	var slots: Array = Bag.empty(Things.BUILDS[land.state.builds[id].what].slots)
	var at := 0
	for item in goods:
		var left: int = goods[item]
		while left > 0:
			assert(at < slots.size(), "%s doesn't fit in %d slots" % [goods, slots.size()])
			var many := mini(left, Bag.stack_of(item))
			slots[at] = {"item": item, "count": many}
			at += 1
			left -= many
	land.set_build(id, {"slots": slots})


# Someone on staff whose job is stocking, here already. Gives the reason it didn't work, or "".
func stocker(name := "Mo", at := Vector2(30.5, 5.5), works_in := Staff.ANYWHERE) -> String:
	_staffed += 1
	var look := 900 + _staffed
	land.change({"do": "staff", "name": name, "by": SAM, "staff": {"look": look, "job": "stocker", "works_in": works_in, "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.staff.arrived({"staff": name, "id": look, "door": at})
	return ""


# Someone on staff for Whatever's needed (post 0, 8 to 16), here already. Gives their walker.
func handy(name := "Ash", works_in := Staff.ANYWHERE, at := Vector2(30.5, 5.5)) -> Dictionary:
	_staffed += 1
	var look := 900 + _staffed
	land.change({"do": "staff", "name": name, "by": SAM, "staff": {"look": look, "job": "needed", "works_in": works_in, "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.staff.arrived({"staff": name, "id": look, "door": at})
	var walker := land.staff.walker_of(name)
	walker.wait = 0.0
	walker.plan_in = 0.0
	return walker


# A hungry driver out of their car, held out of the queue: traffic isn't stepped while they're held, and the counter has
# nobody waiting. Gives them, to put back in land.traffic.shoppers.
func held_shopper() -> Dictionary:
	var before := land.traffic.shoppers.size()
	land.traffic.add_hungry(["garden_salad"])
	for i in 4000:
		if land.traffic.shoppers.size() > before:
			break
		land.traffic.step(0.05)
	var shopper: Dictionary = land.traffic.shoppers[-1]
	land.traffic.shoppers.erase(shopper)
	# As the queues would, with nobody in this one.
	land.set_build(counter, {"waiting": 0})
	return shopper


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].get("slots", []), item)


# How many of the item are in the zone's storage.
func in_zone(item: String, of_zone := zone) -> int:
	return Zones.storage_in(land.state, of_zone).reduce(func(sum, id): return sum + count(id, item), 0)


# Someone on staff at a counter or prep table, standing at their post already and about to look for something to do. Gives
# their walker.
func worker(job: String, post: int, name := "Kim") -> Dictionary:
	_staffed += 1
	var look := 900 + _staffed
	land.change({"do": "staff", "name": name, "by": SAM, "staff": {"look": look, "job": job, "post": post, "start": 8, "end": 16, "worked": 0.0}})
	var build: Dictionary = land.state.builds[post]
	var at: Vector2 = land.staff._spot_at({"at": Plot.middle_of(build)}, land.state.staff[name], build)
	land.staff.arrived({"staff": name, "id": look, "door": at})
	var walker := land.staff.walker_of(name)
	walker.wait = 0.0
	walker.plan_in = 0.0
	return walker


# A crate out the back, in no zone, holding these goods. Gives it.
func out_back(cell: Vector2i, goods := {}) -> int:
	var id := put("crate", cell)
	var was := Zones.zone_of(land.state, id)
	if was != 0:
		var why := land.request(SAM, "zone_paint", {"id": was, "from": cell, "to": cell, "is_on": false})
		assert(why == "", why)
	assert(Zones.zone_of(land.state, id) == 0)
	fill(id, goods)
	return id


# A pile of this, put straight down: an empty one wouldn't stay.
func pile_of(item: String, many: int, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "pile", "cell": cell, "turn": 0, "left": 0, "slots": [{"item": item, "count": many}]}})
	return id


# A pallet put down holding exactly these goods: an empty one wouldn't stay.
func pallet_of(goods: Dictionary, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	var slots: Array = Bag.empty(Things.BUILDS.pallet.slots)
	var at := 0
	for item in goods:
		slots[at] = {"item": item, "count": goods[item]}
		at += 1
	land.change({"do": "build", "id": id, "build": {"what": "pallet", "cell": cell, "turn": 0, "left": 0, "slots": slots}})
	return id


func drive_staff(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)


# The same, with no cars on the road, so nobody comes to buy anything.
func drive_quiet(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.kitchen.step(0.05)
		land.staff.step(0.05)


# Until someone's set off on a trip and then finished it, or the time's up.
func trip_done(seconds := 180.0) -> void:
	var started := false
	for i in int(seconds / 0.05):
		drive_quiet(0.05)
		var going: bool = land.staff.walkers.any(func(one): return one.has("trip"))
		if going:
			started = true
		elif started:
			return


# How many of this are in every build's slots of the state, and in every walker's arms (for the live state only).
func everywhere(item: String, in_state := {}) -> int:
	var state: Dictionary = land.state if in_state.is_empty() else in_state
	var total := 0
	for id in state.builds:
		total += Bag.count(state.builds[id].get("slots", []), item)
	if in_state.is_empty():
		for walker in land.staff.walkers:
			for load in walker.get("loads", []):
				if load.item == item:
					total += load.many
	return total


# A crew's whole land of 6000 builds: eight shops, each a 12x12 zone with an honesty box selling pumpkins, wood and stone,
# a counter, a prep table, a fridge, an open menu board and six empty crates set to Food; then fences, posts, crates and
# flower boxes everywhere else, a quarter of them crates of 5 wood and 5 pumpkins. Straight into the state, then the zones are worked out.
func full_land() -> void:
	start([SAM])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 12.0
	var state := land.state
	var squares := []
	for y in [6, 36]:
		for x in [2, 24, 46, 68]:
			squares.append(Rect2i(x, y, 12, 12))
	for i in squares.size():
		var square: Rect2i = squares[i]
		var cells := {}
		for cell in Plot.cells(square):
			cells[cell] = true
		state.zones[i + 1] = {"name": Zones.NEW_NAME % (i + 1), "cells": cells, "by": SAM, "is_auto": false, "is_painted": true}
		var at := square.position
		_full_land_build({"what": Tills.BOX, "cell": at + Vector2i(1, 1), "till": Tills.only(["pumpkins", "wood", "stone"]), "coins": 0, "notes": []})
		_full_land_build({"what": "counter", "cell": at + Vector2i(6, 4), "till": Tills.only(["pumpkin_wrap", "fruit_cup"])})
		_full_land_build({"what": "menu_board", "cell": at + Vector2i(8, 3), "menu": ["pumpkin_wrap", "fruit_cup"], "is_open": true})
		_full_land_build({"what": "prep_table", "cell": at + Vector2i(3, 5)})
		_full_land_build({"what": "fridge", "cell": at + Vector2i(3, 6), "slots": Bag.empty(Things.BUILDS.fridge.slots)})
		for c in 6:
			_full_land_build({"what": "crate", "cell": at + Vector2i(1 + c, 9), "takes": {"tags": ["Food"], "items": []}, "slots": Bag.empty(4)})
	state.next_zone = squares.size() + 1
	var kinds := ["fence", "light_post", "crate", "planter"]
	var k := 0
	var spot := 0
	while state.builds.size() < 6000:
		var cell := Vector2i(spot % Plot.SIZE.x, (spot / Plot.SIZE.x) % Plot.SIZE.y)
		spot += 1
		if squares.any(func(square): return square.has_point(cell)):
			continue
		var build := {"what": kinds[k % 4], "cell": cell}
		if build.what == "crate":
			build.slots = [{"item": "wood", "count": 5}, {"item": "pumpkins", "count": 5}, null, null]
		_full_land_build(build)
		k += 1
	Zones.changed()


func _full_land_build(build: Dictionary) -> void:
	Homestead.apply(land.state, {"do": "build", "id": land.state.next_id, "build": {"turn": 0, "left": 0, "by": SAM}.merged(build)})
