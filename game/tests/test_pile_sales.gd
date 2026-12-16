extends "res://tests/helper.gd"

# Selling from stockpiles, and using them from close by.

var sign := 0


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	sign = build(SAM, "sign", Vector2i(20, 1))
	land.request(SAM, "paint", {"id": sign, "sells": ["wood"]})


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


func wood_pile(many: int) -> int:
	var pile := build(SAM, "wood_stockpile", Vector2i(24, 3))
	give(SAM, {"wood": many})
	land.request(SAM, "store_matching", {"id": pile})
	return pile


func test_a_new_stockpile_beside_a_sign_sells(t):
	begin()
	var pile := wood_pile(30)
	t.eq(Bag.count(land.state.builds[pile].slots, "wood"), 30, "")
	t.eq(Homestead.on_offer(land.state), {"wood": [pile]}, "it's for sale straight away")
	land.traffic.add(true, "car", ["wood"]).many = 4
	drive(60.0)
	t.eq([land.state.money, Bag.count(land.state.builds[pile].slots, "wood")], [4 * Things.ITEMS.wood.price, 26], "a driver bought from it")
	t.eq(land.request(SAM, "private", {"id": pile, "is_private": true}), "", "")
	t.eq(Homestead.on_offer(land.state), {}, "and it can still be made private")


func test_only_stockpiles_of_what_drivers_buy_start_open(t):
	begin()
	var x := 2
	for what in Things.BUILDS:
		if not Things.is_stockpile(what):
			continue
		land.stand(SAM, Vector2(x + 1.5, 8.5))
		var id := build(SAM, what, Vector2i(x, 10))
		x += 5
		t.eq(land.state.builds[id].is_private, not Things.BUILDS[what].only[0] in Things.GOODS, what)


func test_old_stockpiles_go_on_sale_once(t):
	begin()
	var pile := wood_pile(10)
	land.stand(SAM, Vector2(6.5, 8.5))
	var planks := build(SAM, "planks_stockpile", Vector2i(2, 10))
	var bare := build(SAM, "stone_stockpile", Vector2i(8, 10))
	# As they were saved before.
	var old: Dictionary = land.state.duplicate(true)
	old.erase("piles_sell")
	old.builds[pile].is_private = true
	old.builds[planks].is_private = true
	old.builds[bare].erase("is_private")
	var loaded := Homestead.new(old, land.today)
	t.eq([loaded.state.builds[pile].is_private, loaded.state.builds[planks].is_private, loaded.state.builds[bare].is_private], [false, true, false], "")
	t.eq(Homestead.on_offer(loaded.state), {"wood": [pile]}, "")
	# Made private again after that, it stays private.
	loaded.state.builds[pile].is_private = true
	var again := Homestead.new(loaded.state.duplicate(true), land.today)
	t.eq(again.state.builds[pile].is_private, true, "")


func lay(tiles: Rect2i) -> void:
	for cell in Plot.cells(tiles):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
	for cell in Plot.cells(tiles):
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				land.state.walls[Edges.between(cell, cell + side)] = {"what": "timber_wall", "drew": SAM, "built": SAM}
	# As a piece being built would.
	Homestead._buildings_of = {}


# Like a crate in there, someone close by outside can use it through the wall. A bench outside still leaves it alone.
func test_someone_outside_uses_a_stockpile_just_inside(t):
	begin()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	lay(Rect2i(2, 12, 5, 4))
	t.eq(Roofs.building(land.state, Vector2i(3, 13)).size(), 20, "closed in")
	var id: int = land.state.next_id
	var slots := Bag.empty(Things.BUILDS.planks_stockpile.slots)
	Bag.put(slots, "planks", 100)
	land.change({"do": "build", "id": id, "build": {"what": "planks_stockpile", "cell": Vector2i(3, 13), "turn": 0, "left": 0, "by": SAM, "slots": slots, "is_private": true}})
	var outside := Vector2(4.5, 10.5)
	t.eq(Homestead.has_of(land.state, SAM, outside, "planks"), 100, "someone outside")
	t.eq(Homestead.has_of(land.state, SAM, outside, "planks", true), 0, "a bench outside")
	t.eq(Homestead.has_of(land.state, SAM, Vector2(4.5, 30.5), "planks"), 0, "too far")
