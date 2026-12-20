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
		t.ok(Edges.sides(edge).all(func(cell): return Rect2i(Vector2i.ZERO, Town.SIZE).has_point(cell)), "wall %s is inside" % edge)
		t.ok(Pieces.goes_at(layout.walls[edge].what, edge), "a %s goes at %s" % [layout.walls[edge].what, edge])
	for cell in layout.roofs:
		t.ok(Rect2i(Vector2i.ZERO, Town.SIZE).has_point(cell), "roof %s inside" % cell)


func test_every_display_and_counter_can_be_walked_to(t):
	var layout := Town.layout()
	var blocked := Town.blocked()
	for id in layout.builds:
		t.eq(Town.area_of(layout.builds[id]), Plot.area(layout.builds[id]), "build %d's tiles are its kind's" % id)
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
	t.eq(Town.displays("berts").size(), TownStock.SHOWS)
	t.eq(Town.displays("lornas").size(), TownStock.LORNAS.size())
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
	# The sign's on the grass across from the rank, off the road and the footpaths, and nobody walks through its posts.
	t.eq(street.sign, Town.SIGN)
	for post in Town.sign_posts():
		t.ok(Town.can_walk(post) and not Rect2(Town.BITUMEN).has_point(post), "post %s" % post)
		t.ok(Town.FOOTPATHS.all(func(path): return not Rect2(path).has_point(post)), "post %s" % post)
		var moved := post + Vector2(-0.5, 0.0)
		for i in 20:
			moved = Walking.step(moved, Vector2.RIGHT, 0.1, Town.blocked())
		t.ok(moved.x < post.x, "a post blocks walking: %s" % moved)
	# Every verandah is over the north footpath.
	for verandah: Rect2i in street.verandahs:
		t.ok(verandah.position.y == 16 and verandah.size.y == 2, "verandah %s" % verandah)
	t.eq(Town.displays("lornas").size(), 8)
	t.eq(Town.SHOPS.berts.hellos.size(), 3)


# The cab waits in the middle of the main street, in front of Bert's, with everyone landing on the footpath beside it.
func test_the_rank_is_mid_street(t):
	t.eq(Town.RANK, Vector2(31.0, 19.0), "")
	var box := Box.of(Town.RANK, Taxi.SIZE)
	t.ok(Rect2(Town.BITUMEN).encloses(Rect2(Town.RANK - Taxi.SIZE / 2.0, Taxi.SIZE)), "on the bitumen")
	for post in Town.posts():
		t.ok(not box.overlaps(Box.of(post, Town.POST)), "clear of the verandah post at %s" % post)
		t.ok(box.far_from(post) > 0.4, "well clear of the post at %s: %s" % [post, box.far_from(post)])


func test_arrival_spots_are_clear_and_apart(t):
	t.eq(Town.ARRIVES.size(), Session.MOST_PLAYERS, "one each, for ten friends")
	var doors: Array = Town.DOORS.values().map(func(x: int) -> Vector2i: return Vector2i(x, 16))
	t.eq(doors, [Vector2i(21, 16), Vector2i(32, 16)], "")
	for spot in Town.ARRIVES:
		for post in Town.posts():
			t.ok(spot.distance_to(post) >= 0.4, "%s clear of the post at %s" % [spot, post])
		t.ok(not Vector2i(spot.floor()) in doors, "%s isn't in front of a door" % spot)
		t.ok(Taxi.rank_box().far_from(Town.to_sim(spot)) <= Homestead.REACH, "%s is beside the cab" % spot)
	for i in Town.ARRIVES.size():
		for j in range(i + 1, Town.ARRIVES.size()):
			t.ok(Town.ARRIVES[i].distance_to(Town.ARRIVES[j]) >= Taxi.LANDS_APART, "%s and %s apart" % [Town.ARRIVES[i], Town.ARRIVES[j]])
