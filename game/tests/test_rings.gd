extends "res://tests/kitchen_land.gd"

# A ring over everyone waiting in a queue, sent in its own list so the people list stays as it is.


func test_rings_are_sent_only_for_people_queueing(t):
	kitchen()
	land.traffic.lively = false
	land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "queued"))
	var rings: PackedFloat32Array = land.traffic.packed().rings
	t.eq(rings.size(), Traffic.RING_FIELDS, "one person waiting")
	t.eq(Traffic.carried(int(rings[1])), "garden_salad", "")
	t.ok(rings[2] <= rings[3], "left of how long")


func test_nobody_shopping_or_eating_has_a_ring(t):
	kitchen()
	land.traffic.lively = false
	var crate := put("crate", Vector2i(26, 10))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.add(true, "car", ["wood"])
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "shopping"))
	t.eq(land.traffic.packed().rings.size(), 0, "shopping")
	land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.state.builds[counter].get("ticket", {}).get("dish", "") == "garden_salad", 240.0)
	land.state.people[SAM].plates = ["garden_salad"]
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	land.request(SAM, "serve", {"id": counter})
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "eating"))
	var waiting := land.traffic.shoppers.filter(func(s): return s.doing in ["to_queue", "queued"]).size()
	t.eq(land.traffic.packed().rings.size(), waiting * Traffic.RING_FIELDS, "the eater has none")


func test_the_traffic_message_carries_rings(t):
	t.eq(Messages.KINDS.traffic.fields.rings, TYPE_PACKED_FLOAT32_ARRAY, "")
	var big := {"vehicles": PackedFloat32Array(), "grills": PackedFloat32Array(),
			"people": PackedFloat32Array(range(Traffic.SHOPPER_FIELDS * 2000)),
			"rings": PackedFloat32Array([1.0, 2.0, 30.0, 90.0])}
	t.eq(Session.fitted_traffic(big).rings, big.rings, "people are trimmed, rings never")


func test_ring_colour(t):
	t.eq(Overlay.ring_color(0.25), Overlay.ring_color(1.0), "yellow until the last quarter")
	t.ok(Overlay.ring_color(0.24) != Overlay.ring_color(1.0), "then red")


func test_highway_hears_rings(t):
	var highway := Highway.new()
	var none := {"vehicles": PackedFloat32Array(), "people": PackedFloat32Array()}
	highway.hear(none.merged({"rings": PackedFloat32Array([7, Traffic.carry_code("garden_salad"), 30.0, 90.0, 9, Traffic.carry_code("wood"), 5.0, 120.0])}))
	t.eq(highway.rings, {7: ["garden_salad", 30.0, 90.0], 9: ["wood", 5.0, 120.0]}, "parses")
	highway.hear(none.merged({"rings": PackedFloat32Array()}))
	t.eq(highway.rings, {}, "an empty list")
	highway.hear(none.merged({"rings": PackedFloat32Array([7, Traffic.carry_code("wood"), 1.0, 90.0])}))
	highway.hear(none)
	t.eq(highway.rings, {}, "news with no rings: nobody's queueing")
	highway.free()
