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
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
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


# The ring is dots of one chunky pixel round an empty middle, whatever the window's size. At the smallest window it was
# drawn with dots two chunky pixels wide round a circle about four across, so it showed as a solid disc.
func test_a_ring_has_a_hole_at_every_size(t):
	for each in [3.52, 2.4, 2.0, 1.5]:
		var middle := Vector2(100.0, 60.0)
		var full := Overlay.ring_dots(middle, 1.0, each)
		t.eq(full.size(), Overlay.RING_DOTS, "%s: every dot" % each)
		t.ok(full.all(func(dot: Rect2) -> bool: return dot.size == Vector2.ONE * each), "%s: one chunky pixel each" % each)
		t.ok(not full.any(func(dot: Rect2) -> bool: return dot.grow(-0.01).has_point(middle)), "%s: nothing in the middle" % each)
		var overlaps := 0
		for i in full.size():
			for j in range(i + 1, full.size()):
				if full[i].grow(-0.01).intersects(full[j].grow(-0.01)):
					overlaps += 1
		t.eq(overlaps, 0, "%s: no dot over another" % each)
		var wide: Rect2 = full.reduce(func(sum: Rect2, dot: Rect2) -> Rect2: return sum.merge(dot), full[0])
		t.ok(wide.size.x >= 7.0 * each and wide.size.x <= 10.0 * each, "%s: %s wide" % [each, wide.size.x / each])
	t.eq(Overlay.ring_dots(Vector2.ZERO, 0.2, 2.0).size(), 4, "a fifth left: four dots")
	t.eq(Overlay.ring_dots(Vector2.ZERO, 0.0, 2.0).size(), 0, "")


# The counter's ticket says what the front buyer wants, so their icon is left off; their patience ring stays.
func test_no_icon_but_a_ring_for_whoever_the_counters_ticket_shows(t):
	var marks := Overlay.out_of({7: ["wood", 40.0, 90.0], 8: ["wood", 80.0, 90.0], 9: ["", 10.0, 90.0]})
	t.eq(marks.map(func(m): return m.id), [7, 8], "a ring for each who wants something")
	var state := {"builds": {1: {"what": "counter", "ticket": {"id": 7, "item": "wood", "many": 2}}, 2: {"what": "counter", "ticket": null}, 3: {"what": "crate"}}}
	var marked := Overlay.mark_tickets(marks, state)
	t.eq(marked.map(func(m): return [m.id, m.is_ticketed]), [[7, true], [8, false]], "both still have a mark; only the ticketed one skips its icon")
	t.ok(marked[0].share > 0.0, "the ring is kept")
	t.ok(not Overlay.mark_tickets(marks, {"builds": {}}).any(func(m): return m.is_ticketed), "no ticket up, every icon drawn")
