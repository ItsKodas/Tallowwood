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
	t.eq(land.request(SAM, "not_for_sale", {"id": pile}), "", "")
	t.eq(Homestead.on_offer(land.state), {}, "and it can still be kept back")


# Every stockpile beside the sign is in its shop, but only what drivers buy goes on the sign.
func test_only_stockpiles_of_what_drivers_buy_sell(t):
	begin()
	# Out of the way.
	land.stand(JO, Vector2(40.5, 12.5))
	var piles := {}
	var x := 12
	for what in Things.BUILDS:
		if not Things.is_stockpile(what):
			continue
		land.stand(SAM, Vector2(x + 1.5, 6.5))
		var id := build(SAM, what, Vector2i(x, 4))
		var item: String = Things.BUILDS[what].only[0]
		give(SAM, {item: 20})
		land.request(SAM, "store_matching", {"id": id})
		t.eq([Zones.zone_of(land.state, id), Bag.count(land.state.builds[id].slots, item)], [Zones.zone_of(land.state, sign), 20], what)
		piles[item] = id
		# Side by side, so every one is near enough the sign to be in its shop.
		x += 3
	land.stand(SAM, Plot.START_SPOTS[0] + PLAYS_AT)
	t.eq(land.request(SAM, "paint", {"id": sign, "sells": piles.keys()}), "", "")
	# A sign holds only so many goods, the first it's given.
	var goods := piles.keys().filter(func(item): return item in Things.GOODS).slice(0, Homestead.MOST_GOODS)
	t.eq(land.state.builds[sign].sells, goods, "the sign only takes what drivers buy")
	var offered := {}
	for item in goods:
		offered[item] = [piles[item]]
	t.eq(Homestead.on_offer(land.state), offered, "")


# Saves from before zones: stockpiles of what drivers buy, which all started out private and never sold, go on sale
# once, and any made private after that stay out of every shop.
func test_old_stockpiles_go_on_sale_once(t):
	begin()
	var pile := wood_pile(10)
	land.stand(SAM, Vector2(6.5, 8.5))
	var planks := build(SAM, "planks_stockpile", Vector2i(2, 10))
	var bare := build(SAM, "stone_stockpile", Vector2i(8, 10))
	# As they were saved before.
	var old: Dictionary = land.state.duplicate(true)
	for field in ["zones", "kept_out", "next_zone", "piles_sell"]:
		old.erase(field)
	old.builds[pile].is_private = true
	old.builds[planks].is_private = true
	var later: Dictionary = old.duplicate(true)
	var loaded := Homestead.new(old, land.today)
	t.eq([pile, planks, bare].filter(func(id): return loaded.state.builds[id].has("is_private")), [], "nothing's private any more")
	t.eq(Homestead.on_offer(loaded.state), {"wood": [pile]}, "")
	# Made private again after that, it stays out.
	later.piles_sell = true
	var again := Homestead.new(later, land.today)
	t.eq([Zones.zone_of(again.state, pile), Homestead.on_offer(again.state)], [0, {}], "")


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
	land.change({"do": "build", "id": id, "build": {"what": "planks_stockpile", "cell": Vector2i(3, 13), "turn": 0, "left": 0, "by": SAM, "slots": slots}})
	var outside := Vector2(4.5, 10.5)
	t.eq(Homestead.has_of(land.state, SAM, outside, "planks"), 100, "someone outside")
	t.eq(Homestead.has_of(land.state, SAM, outside, "planks", true), 0, "a bench outside")
	t.eq(Homestead.has_of(land.state, SAM, Vector2(4.5, 30.5), "planks"), 0, "too far")
