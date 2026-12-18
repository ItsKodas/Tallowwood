extends "res://tests/kitchen_land.gd"

# A shop with stock to carry: the kitchen's counter, table and fridge, a crate in the counter's zone and one out the back.

var crate_in := 0
var back := 0
var zone := 0
var _staffed := 0


func shop() -> void:
	kitchen()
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
func stocker(name := "Mo", at := Vector2(30.5, 5.5)) -> String:
	_staffed += 1
	var look := 900 + _staffed
	land.change({"do": "staff", "name": name, "by": SAM, "staff": {"look": look, "job": "stocker", "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.staff.arrived({"staff": name, "id": look, "door": at})
	return ""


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
					total += load.count
	return total
