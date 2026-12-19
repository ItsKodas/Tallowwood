extends RefCounted

# Tallowwood's main street: where things are, and that everyone can get to them.


func test_town_fits_the_drawn_frame(t):
	var layout := Town.layout()
	t.ok(Rect2i(Vector2i.ZERO, Plot.SIZE).encloses(Rect2i(Vector2i.ZERO, Town.SIZE)), "the town fits the shader maps")
	for cell in layout.floors:
		t.ok(Rect2i(Vector2i.ZERO, Town.SIZE).has_point(cell), "floor %s inside" % cell)
	for id in layout.builds:
		t.ok(Rect2i(Vector2i.ZERO, Town.SIZE).encloses(Town.area_of(layout.builds[id])), "build %d inside" % id)
		t.ok(id >= Town.FIRST_ID, "build %d is numbered on its own" % id)
	for edge in layout.walls:
		t.ok(Edges.is_edge(edge), "wall %s is on an edge" % edge)


func test_every_display_and_counter_can_be_walked_to(t):
	# Their kinds are Task 2's. Until they're in Things, they're counted as solid tiles by hand.
	var has_kinds := Things.BUILDS.has("town_table") and Things.BUILDS.has("town_shelf")
	var layout := Town.layout()
	var blocked: Obstacles
	if has_kinds:
		blocked = Town.blocked()
	else:
		var bare := layout.duplicate()
		bare.builds = {}
		for id in layout.builds:
			if Things.BUILDS.has(layout.builds[id].what):
				bare.builds[id] = layout.builds[id]
		blocked = Plot.blocked(bare)
		for id in layout.builds:
			if not Things.BUILDS.has(layout.builds[id].what):
				for cell in Plot.cells(Town.area_of(layout.builds[id])):
					blocked.cells[cell] = true
	var fronts := {}
	for id in layout.builds:
		var build: Dictionary = layout.builds[id]
		if build.what == "bench":
			continue
		var goals := {}
		for cell in Town.front_cells(build):
			goals[cell] = true
		fronts[id] = goals
	t.ok(fronts.size() >= 2, "there are things to walk to")
	for spot in Town.ARRIVES:
		t.ok(Town.can_walk(spot), "arrival %s is in town" % spot)
		for id in fronts:
			var route := Route.find(spot, fronts[id], blocked)
			t.ok(route != null, "%s reaches the front of build %d" % [spot, id])
			if route != null:
				var nearest := 1000.0
				for cell: Vector2i in fronts[id]:
					nearest = minf(nearest, Plot.far_from(Vector2(cell) + Vector2.ONE * 0.5, Town.area_of(layout.builds[id])))
				t.ok(nearest <= Homestead.REACH, "the front of build %d is in reach" % id)


func test_keepers_stand_behind_their_counters(t):
	for shop in Town.SHOPS:
		var spot := Town.keeper_spot(shop)
		t.eq(Town.shop_at(spot), shop, "%s's keeper is inside" % shop)
		var cell := Vector2i(spot.floor())
		t.ok(not Town.layout().builds.values().any(func(build): return Town.area_of(build).has_point(cell)), "%s's keeper isn't in a build" % shop)
		t.ok(Town.layout().floors.has(cell), "%s's keeper is on the floor" % shop)


func test_frames_go_both_ways(t):
	var at := Vector2(20.5, 17.0)
	t.eq(Town.to_local(Town.to_sim(at)), at)
	t.ok(Town.is_town_spot(Town.to_sim(at)))
	t.ok(not Town.is_town_spot(Plot.START))
	t.ok(not Town.is_town_spot(Town.RIDING_SPOT))


func test_town_is_far_from_the_stop(t):
	# Farther than anything reaches: Homestead.PEOPLE_REACH, BUILD_REACH, USES_INDOORS_WITHIN, RadioDial's 40.
	t.ok(Town.OFFSET.x - Plot.SIZE.x - Plot.WANDERS > 100.0)


func test_bert_has_six_slots_and_lorna_a_display_each(t):
	# TownStock is Task 2's. Until it's there this checks the numbers the plan gives, and after that it checks against it.
	var stock: Variant = load("res://rules/town_stock.gd") if ResourceLoader.exists("res://rules/town_stock.gd") else null
	t.eq(Town.displays("berts").size(), stock.SHOWS if stock != null else 6)
	t.eq(Town.displays("lornas").size(), stock.LORNAS.size() if stock != null else 8)
	t.eq(Town.displays("lornas").map(func(id): return Town.layout().builds[id].shows), Town.LORNAS_SHOWS as Array)
	t.eq(Town.displays("berts").map(func(id): return Town.layout().builds[id].slot), [0, 1, 2, 3, 4, 5])


func test_shops_and_hours(t):
	t.eq(Town.shop_at(Vector2(22.0, 12.0)), "lornas")
	t.eq(Town.shop_at(Vector2(22.0, 20.0)), "")
	t.ok(not Town.is_open(8.99)); t.ok(Town.is_open(9.0)); t.ok(not Town.is_open(17.0))


func test_the_street(t):
	var street := Town.street()
	t.eq(street.facades.map(func(f): return f.words), ["BANK", "NEWSAGENCY", "HABERDASHERY"])
	t.eq(street.gums.size(), 4)
	t.eq(street.sign, Vector2(2.0, 21.0))
	# Every verandah is over the north footpath.
	for verandah: Rect2i in street.verandahs:
		t.ok(verandah.position.y == 16 and verandah.size.y == 2, "verandah %s" % verandah)
	t.eq(Town.displays("lornas").size(), 8)
	t.eq(Town.SHOPS.berts.hellos.size(), 3)
