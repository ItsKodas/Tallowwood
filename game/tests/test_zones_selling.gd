extends "res://tests/helper.gd"

# Selling by zone: a sign sells from the storage in its own zone, however far that is, and storage in no zone (the back
# store) never sells. Builds go straight in as changes, as the host's own do, so zones grow round them by themselves.

# Eight signs, each further than 10 from the others' rooms, so each has a zone of its own, and a ninth that waits.
const APART: Array[Vector2i] = [
	Vector2i(5, 0), Vector2i(25, 0), Vector2i(45, 0), Vector2i(65, 0),
	Vector2i(5, 20), Vector2i(25, 20), Vector2i(45, 20), Vector2i(65, 20),
]
const NINTH := Vector2i(45, 40)
const SIGN_AT := Vector2i(20, 1)

var _was := []


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.take_changes()


# Finished. Gives its id.
func put(what: String, cell: Vector2i, more := {}) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	if what == "sign":
		build.sells = []
	land.change({"do": "build", "id": id, "build": build.merged(more, true)})
	return id


func stock(id: int, item: String, many: int) -> void:
	var slots := Bag.empty(land.state.builds[id].slots.size())
	slots[0] = {"item": item, "count": many}
	land.set_build(id, {"slots": slots})


func move(id: int, cell: Vector2i) -> void:
	land.change({"do": "build", "id": id, "build": land.state.builds[id].merged({"cell": cell}, true)})


func zone_of(id: int) -> int:
	return Zones.zone_of(land.state, id)


func paint(id: int, cell: Vector2i, is_on := true) -> String:
	return land.request(SAM, "zone_paint", {"id": id, "from": cell, "to": cell, "is_on": is_on})


func keep(item: String, many: int) -> void:
	land.change({"do": "keep", "item": item, "many": many})


func sell(id: int, item: String, many: int) -> int:
	return land.sell(item, many, id, Vector2.ZERO)


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].slots, item)


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# Drives on until every car's gone, up to most seconds. How long a driver takes to walk over, find nothing and drive off
# depends on where the car stopped and on each driver's speeds, which are random, so it's not a set time.
func drive_until_gone(most := 300.0) -> void:
	var took := 0.0
	while not land.traffic.vehicles.is_empty() and took < most:
		drive(1.0)
		took += 1.0


# A driver who wants this is on the way to some storage. Gives where to.
func walking_over(item: String) -> int:
	land.traffic.add(true, "car", [item])
	for i in 2000:
		if not land.traffic.shoppers.is_empty() and land.traffic.shoppers[0].from != 0:
			break
		drive(0.1)
	return land.traffic.shoppers[0].get("from", 0) if not land.traffic.shoppers.is_empty() else 0


# A sign selling wood, and a crate of wood four tiles away in its zone. Gives [sign, crate].
func a_shop() -> Array:
	var sign := put("sign", SIGN_AT, {"sells": ["wood"]})
	var crate := put("crate", Vector2i(24, 3))
	stock(crate, "wood", 10)
	return [sign, crate]


func test_a_sign_sells_only_from_its_zone(t):
	begin()
	var shop := a_shop()
	var sign: int = shop[0]
	var near: int = shop[1]
	t.eq([zone_of(sign), zone_of(near)], [1, 1], "the crate beside it is in its zone")
	t.eq(paint(1, Vector2i(24, 3), false), "", "")
	t.eq(zone_of(near), 0, "rubbed out, so it's in the back store")
	var far := put("crate", Vector2i(36, 1))
	stock(far, "wood", 10)
	t.eq(zone_of(far), 0, "15 away is too far to join by itself")
	var at: Dictionary = land.state.builds[sign]
	t.eq([Homestead.shelves_near(land.state, at), Homestead.stock_near(land.state, at, "wood")], [[], 0], "nothing in its zone")
	t.eq(Homestead.on_offer(land.state), {}, "so nothing's on offer")
	t.eq(sell(near, "wood", 3), 0, "four tiles away in the back store doesn't sell")
	t.eq(paint(1, Vector2i(36, 1)), "", "")
	t.eq(zone_of(far), 1, "painted in")
	t.eq([Homestead.shelves_near(land.state, at), Homestead.stock_near(land.state, at, "wood")], [[far], 10], "")
	t.eq(Homestead.on_offer(land.state), {"wood": [far]}, "15 tiles away in its zone does")
	t.eq(sell(far, "wood", 3), 3, "")
	t.eq([count(near, "wood"), count(far, "wood")], [10, 7], "")


func test_shelves_are_nearest_the_sign_first(t):
	begin()
	var sign := put("sign", SIGN_AT, {"sells": ["wood"]})
	var far := put("crate", Vector2i(28, 1))
	var near := put("crate", Vector2i(23, 1))
	var middle := put("crate", Vector2i(25, 1))
	t.eq(Homestead.shelves_near(land.state, land.state.builds[sign]), [near, middle, far], "")


func test_the_back_store_never_sells(t):
	begin()
	var sign := put("sign", SIGN_AT, {"sells": ["wood"]})
	var crate := put("crate", Vector2i(50, 30))
	stock(crate, "wood", 10)
	t.eq(zone_of(crate), 0, "far from every zone")
	t.eq([Homestead.on_offer(land.state), sell(crate, "wood", 3)], [{}, 0], "")
	land.traffic.add(true, "car", ["wood"])
	drive(40.0)
	t.eq([land.today.stopped, land.state.money, count(crate, "wood")], [0, 0, 10], "nobody stops for it")
	# Deleting the zone puts the sign and its crate in the back store, right beside each other.
	var beside := put("crate", Vector2i(23, 1))
	stock(beside, "wood", 10)
	t.eq(zone_of(beside), 1, "")
	t.eq(land.request(SAM, "zone", {"do": "delete", "id": 1, "name": ""}), "", "")
	t.eq([zone_of(sign), zone_of(beside)], [0, 0], "")
	t.eq(Homestead.shelves_near(land.state, land.state.builds[sign]), [], "a sign in no zone has no storage")
	t.eq([Homestead.on_offer(land.state), sell(beside, "wood", 3)], [{}, 0], "")
	t.ok(Homestead.is_sold_out(land.state, land.state.builds[sign], "wood"), "")


func test_keep_back_holds_the_kept_amount_in_the_zone(t):
	begin()
	var sign := put("sign", SIGN_AT, {"sells": ["pumpkins"]})
	var shop := put("crate", Vector2i(23, 1))
	var back := put("crate", Vector2i(24, 3))
	t.eq(paint(1, Vector2i(24, 3), false), "", "")
	stock(shop, "pumpkins", 30)
	stock(back, "pumpkins", 50)
	keep("pumpkins", 40)
	t.eq(Homestead.stock_near(land.state, land.state.builds[sign], "pumpkins"), 30, "the back store isn't counted")
	t.eq(Homestead.on_offer(land.state), {}, "30 in the zone is under the 40 kept")
	t.eq([Homestead.can_spare(land.state, "pumpkins", shop), sell(shop, "pumpkins", 99)], [0, 0], "")
	t.ok(Homestead.is_sold_out(land.state, land.state.builds[sign], "pumpkins"), "")
	stock(shop, "pumpkins", 50)
	t.eq(Homestead.on_offer(land.state), {"pumpkins": [shop]}, "50 in the zone")
	t.eq(Homestead.can_spare(land.state, "pumpkins", shop), 10, "leaves 10 to spare")
	t.eq(sell(shop, "pumpkins", 99), 10, "")
	t.eq([count(shop, "pumpkins"), count(back, "pumpkins")], [40, 50], "")


# Every sign in a zone holds back the same, as they all count the whole zone.
func test_two_signs_in_one_zone_share_its_storage(t):
	begin()
	var one := put("sign", SIGN_AT, {"sells": ["wood"]})
	var two := put("sign", Vector2i(27, 1), {"sells": ["wood"]})
	var near_one := put("crate", Vector2i(16, 1))
	var far_from_one := put("crate", Vector2i(34, 1))
	t.eq([zone_of(two), zone_of(near_one), zone_of(far_from_one)], [1, 1, 1], "one zone")
	stock(near_one, "wood", 3)
	stock(far_from_one, "wood", 50)
	var near := func(id): return Homestead.stock_near(land.state, land.state.builds[id], "wood")
	t.eq([near.call(one), near.call(two)], [53, 53], "")
	keep("wood", 50)
	t.eq(sell(far_from_one, "wood", 9), 3, "")
	t.eq(Homestead.on_offer(land.state), {}, "")


func test_not_for_sale_tiles_stay_out_when_the_zone_grows(t):
	begin()
	var shop := a_shop()
	var crate: int = shop[1]
	t.eq(land.request(SAM, "not_for_sale", {"id": crate}), "", "")
	t.eq([zone_of(crate), Homestead.on_offer(land.state)], [0, {}], "not for sale")
	put("sign", Vector2i(16, 1), {"sells": ["wood"]})
	put("counter", Vector2i(22, 6))
	move(shop[0], Vector2i(21, 1))
	t.eq(land.state.zones.size(), 1, "the zone grew")
	t.ok(land.state.zones[1].cells.has(Vector2i(25, 3)), "beside the crate")
	t.eq(zone_of(crate), 0, "but not over it")
	t.eq([Homestead.on_offer(land.state), sell(crate, "wood", 3), land.state.money], [{}, 0, 0], "it still doesn't sell")


func test_sell_refuses_storage_rubbed_out_of_its_zone(t):
	# Rubbed out while a driver walks over.
	begin()
	var crate: int = a_shop()[1]
	t.eq(walking_over("wood"), crate, "on the way")
	t.eq(paint(1, Vector2i(24, 3), false), "", "")
	drive_until_gone()
	t.eq([land.state.money, count(crate, "wood"), land.traffic.vehicles.size()], [0, 10, 0], "they leave with nothing")
	# The sign taken down while they walk over, which deletes the zone.
	begin()
	var shop := a_shop()
	t.eq(walking_over("wood"), shop[1], "")
	land.change({"do": "build", "id": shop[0], "build": null})
	t.eq(zone_of(shop[1]), 0, "")
	drive_until_gone()
	t.eq([land.state.money, count(shop[1], "wood"), land.traffic.vehicles.size()], [0, 10, 0], "nothing's sold without the sign")
	# Painted into another zone, whose sign doesn't sell wood. Coming along the road, the car reaches that sign first and
	# stops by it, so the driver walks the furthest here: about 50 to 60 seconds there and back and off the land.
	begin()
	shop = a_shop()
	put("sign", Vector2i(60, 1), {"sells": ["stone"]})
	t.eq(walking_over("wood"), shop[1], "")
	t.eq(paint(2, Vector2i(24, 3)), "", "")
	t.eq(zone_of(shop[1]), 2, "")
	drive_until_gone()
	t.eq([land.state.money, count(shop[1], "wood"), land.traffic.vehicles.size()], [0, 10, 0], "the other sign doesn't sell wood")
	# And it does sell when nothing changes.
	begin()
	shop = a_shop()
	t.eq(walking_over("wood"), shop[1], "")
	drive(60.0)
	t.ok(land.state.money > 0 and count(shop[1], "wood") < 10, "sold")


# A crew's land of 6000 builds, with eight signs side by side in one shop and a quarter of the rest crates: working out
# what's on offer and what a prep table wants is quick, as every shopper and idle cook asks often. The zones' storage is
# kept, not looked for through every build on each ask. Before it was, these took about 64 ms and 55 ms.
func test_selling_and_cooking_are_quick_on_a_full_land(t):
	begin()
	var both := [{"item": "wood", "count": 20}, {"item": "stone", "count": 20}, null, null]
	for i in 8:
		var x := 4 + i * 4
		put("sign", Vector2i(x, 1), {"sells": ["wood", "stone", "pumpkins"]})
		for c in 6:
			put("crate", Vector2i(x - 2 + c % 3, 3 + c / 3), {"slots": both.duplicate(true)})
	put("counter", Vector2i(10, 14))
	put("fridge", Vector2i(12, 16))
	var table := put("prep_table", Vector2i(8, 16))
	put("menu_board", Vector2i(10, 11))
	# The rest straight into the state, as nothing's beside a shop.
	var kinds := ["fence", "light_post", "crate", "planter"]
	var k := 0
	while land.state.builds.size() < 6000:
		var build := {"what": kinds[k % 4], "cell": Vector2i(k % 88, 20 + (k / 88) % 48), "turn": 0, "left": 0}
		if build.what == "crate":
			build.slots = [{"item": "wood", "count": 5}, null, null, null]
		Homestead.apply(land.state, {"do": "build", "id": land.state.next_id, "build": build})
		k += 1
	t.eq(land.state.zones.size(), 1, "one shop")
	var state := land.state
	t.eq(Homestead.on_offer(state).get("wood", []).size(), 48, "every crate by the signs is on offer, and no other")
	# The best of three, so a busy PC doesn't fail it: it's the code being timed.
	var offer := 1 << 30
	var cook := 1 << 30
	for i in 3:
		var began := Time.get_ticks_usec()
		Homestead.on_offer(state)
		offer = mini(offer, Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		Staff.wanted_dish(land, SAM, state.builds[table])
		cook = mini(cook, Time.get_ticks_usec() - began)
	print("  on_offer took %d us, wanted_dish %d us" % [offer, cook])
	t.ok(offer < 12000, "what's on offer in under 12 ms: %d us" % offer)
	t.ok(cook < 25000, "what a prep table wants in under 25 ms: %d us" % cook)


# A real window, so the panel lays out as it would.
func in_session() -> void:
	begin()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land


func leave_session() -> void:
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


# What the panel says above the goods, or "" for nothing.
func warning(id: int) -> String:
	var tree: SceneTree = Engine.get_main_loop()
	var panel := SignPanel.new(id)
	tree.root.add_child(panel)
	await tree.process_frame
	var out := ""
	for label: PixelLabel in panel.find_children("*", "PixelLabel", true, false):
		if label.is_visible_in_tree() and label.text.begins_with("Not in a shop"):
			out = label.text
	var said := panel.find_children("*", "PixelLabel", true, false).map(func(label): return label.text)
	panel.free()
	return out if SignPanel.ABOUT in said else "no help line"


func test_a_sign_outside_every_zone_says_so(t):
	in_session()
	t.eq(SignPanel.ABOUT, "Pick up to three. Drivers stop for what's on the sign and in storage in its shop. Drivers never take what you keep.", "")
	var row := GoodsRow.new("wood", func(): pass)
	t.ok(not "is_private" in row, "nothing's private any more")
	row.free()
	var lone := put("sign", SIGN_AT)
	t.eq(await warning(lone), "", "in a shop")
	t.eq(paint(1, Zones.cell_of(land.state, land.state.builds[lone]), false), "", "")
	t.eq([zone_of(lone), land.state.zones.size()], [0, 1], "")
	t.eq(await warning(lone), "Not in a shop", "rubbed out, with room for more zones")
	leave_session()
	in_session()
	var signs := []
	for cell in APART:
		signs.append(put("sign", cell))
	t.eq(land.state.zones.size(), 8, "")
	var ninth := put("sign", NINTH)
	t.eq(zone_of(ninth), 0, "")
	t.eq(await warning(ninth), "Not in a shop. 8 shops is the most.", "eight zones already")
	t.eq(paint(1, Zones.cell_of(land.state, land.state.builds[signs[0]]), false), "", "")
	t.eq([zone_of(signs[0]), land.state.zones.size()], [0, 8], "")
	t.eq(await warning(signs[0]), "Not in a shop", "making room wouldn't help one that's rubbed out")
	leave_session()
