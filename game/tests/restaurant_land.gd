extends "res://tests/stocking_land.gd"

# A café that takes orders: the kitchen's counter on Take orders only, a picnic table out front (from Task 4), and Sam
# away from it.

const AWAY := Vector2(5.5, 30.5)
var seat := 0


func cafe(names := [SAM], takes_orders := true, with_seat := false) -> void:
	shop(names)
	land._spots[SAM] = AWAY
	if with_seat:
		seat = put("picnic_table", Vector2i(27, 12))
	if takes_orders:
		assert(land.request(SAM, "till_orders", {"id": counter, "takes_orders": true}) == "")


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)
		land.service.step(0.05)


func salads(many := 5) -> void:
	fill(fridge, {"garden_salad": many})


# Enough in the crate for a salad, so an order with no plate is Make it, never Out of it (builder review I8).
func makings() -> void:
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})


# A hungry driver who has picked `dish` from `wants` (not left to the dice: builder review I9), driven until they have
# a ticket at the front. Gives them.
func at_front(wants := ["garden_salad"], dish := "") -> Dictionary:
	var car := land.traffic.add_hungry(wants)
	assert(drive_until(func(): return car.has("hungry_for"), 120.0))
	car.ordered = dish if dish != "" else wants[0]
	assert(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0))
	return land.traffic.shopper(car.id)


func behind(name := SAM) -> void:
	land._spots[name] = Dishes.behind(land.state, land.state.builds[counter])


# At the front, and Sam takes the order, then steps away. Gives them.
func ordered(wants := ["garden_salad"], dish := "") -> Dictionary:
	var one := at_front(wants, dish)
	behind()
	assert(land.request(SAM, "serve", {"id": counter}) == "")
	land._spots[SAM] = AWAY
	return one


func order_of(one: Dictionary) -> Dictionary:
	return land.state.get("meal_orders", {}).get(one.id, {})


func beside(one: Dictionary, name := SAM) -> void:
	land._spots[name] = one.at + Vector2(0.7, 0.0)


# A plate from the fridge into someone's hands, standing by it.
func hold(dish := "garden_salad", name := SAM) -> String:
	land._spots[name] = Vector2(21.5, 10.5)
	return land.request(name, "take_plate", {"id": fridge, "dish": dish})


func piece(at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# A closed room of timber floor round the counter's queue (x 21 to 25, y 3 to 7), with the counter outside below it
# serving through a serving window, a door at the top, and a stump inside. Gives the stump's id.
func in_a_room_with_a_stump() -> int:
	var tiles := Rect2i(21, 3, 5, 5)
	for cell in Plot.cells(tiles):
		piece(Edges.of_cell(cell), "timber_floor")
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				piece(Edges.between(cell, cell + side), "timber_wall")
	piece(Edges.between(Vector2i(23, 8), Vector2i(23, 7)), "serving_window")
	piece(Edges.between(Vector2i(23, 3), Vector2i(23, 2)), "door")
	var stump := put("stump", Vector2i(21, 4))
	assert(not Roofs.building(land.state, Vector2i(23, 7)).is_empty(), "the queue's first spot is inside")
	assert(Dishes.has_open_front(land.state, land.state.builds[counter]), "served through the window")
	return stump


# Ages back as a fresh land has them, as test_hotbox's _reset does.
func _reset_ages() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0
