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
		# The closed fronts stand at the very ends, so their end walls are along the town's edge.
		t.ok(Edges.sides(edge).any(func(cell): return Rect2i(Vector2i.ZERO, Town.SIZE).has_point(cell)), "wall %s is inside" % edge)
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
	t.eq(Town.displays("berts").size(), TownStock.SHOWS + Things.MOULDS.size() + TownStock.CHRISTMAS.size(), "his finds, a shelf for each mould, and what he has in for Christmas")
	t.eq(Town.displays("lornas").size(), TownStock.LORNAS.size())
	t.eq(Town.displays("lornas").map(func(id): return Town.layout().builds[id].shows), Town.LORNAS_SHOWS as Array)
	t.eq(Town.displays("berts").slice(0, TownStock.SHOWS).map(func(id): return Town.layout().builds[id].slot), [0, 1, 2, 3, 4, 5])
	t.eq(Town.displays("berts").slice(TownStock.SHOWS).map(func(id): return Town.layout().builds[id].shows), Things.MOULDS + TownStock.CHRISTMAS)


func test_shops_and_hours(t):
	t.eq(Town.shop_at(Vector2(22.0, 12.0)), "lornas")
	t.eq(Town.shop_at(Vector2(22.0, 20.0)), "")
	t.ok(not Town.is_open(8.99)); t.ok(Town.is_open(9.0)); t.ok(not Town.is_open(17.0))


func test_the_street(t):
	var street := Town.street()
	t.eq(street.facades, Town.FACADES, "a closed front at each end of the street")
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
	t.eq(doors, [Vector2i(21, 16), Vector2i(32, 16), Vector2i(45, 16), Vector2i(9, 16), Vector2i(54, 16)], "")
	for spot in Town.ARRIVES:
		for post in Town.posts():
			t.ok(spot.distance_to(post) >= 0.4, "%s clear of the post at %s" % [spot, post])
		t.ok(not Vector2i(spot.floor()) in doors, "%s isn't in front of a door" % spot)
		t.ok(Taxi.rank_box().far_from(Town.to_sim(spot)) <= Homestead.REACH, "%s is beside the cab" % spot)
	for i in Town.ARRIVES.size():
		for j in range(i + 1, Town.ARRIVES.size()):
			t.ok(Town.ARRIVES[i].distance_to(Town.ARRIVES[j]) >= Taxi.LANDS_APART, "%s and %s apart" % [Town.ARRIVES[i], Town.ARRIVES[j]])


func test_five_shops_and_two_closed_fronts(t):
	t.eq(Town.SHOPS.keys(), ["lornas", "berts", "rays", "cols", "dots"])
	t.eq(Town.FACADES.map(func(one): return [one.rect, one.words]), [[Rect2i(0, 8, 4, 8), "BARBER"], [Rect2i(60, 8, 4, 8), "DRAPER"]])
	for facade in Town.FACADES:
		for key in Town.SHOPS:
			t.ok(not facade.rect.intersects(Town.SHOPS[key].rect), "%s clear of %s" % [facade.words, key])
		t.eq(Town.shop_at(Vector2(facade.rect.get_center())), "", "nobody goes in")
	t.eq([Town.SHOPS.rays.rect, Town.SHOPS.cols.rect, Town.SHOPS.dots.rect], [Rect2i(40, 8, 8, 8), Rect2i(4, 8, 12, 8), Rect2i(50, 8, 10, 8)])
	for shop in TownStock.BUSINESSES:
		var phone: Dictionary = Pages.BUSINESSES[TownStock.BUSINESSES[shop]]
		t.eq([Town.SHOPS[shop].name, Town.SHOPS[shop].short], [phone.name, phone.short])
		t.eq(Town.shop_for(TownStock.BUSINESSES[shop]), shop)
	t.eq(Town.shop_for("timber"), "", "no shop in town for Gully Road")
	t.eq(Town.shop_for(""), "", "")
	t.eq([Town.SHOPS.rays.keeper, Town.SHOPS.cols.keeper, Town.SHOPS.dots.keeper], ["Ray", "Col", "Dot"])
	for shop in Town.SHOPS:
		t.ok(TownTalk.HELLOS[shop][""].size() >= 3, shop)
	t.eq(Town.street().neon, Rect2i(40, 8, 8, 8))
	t.eq(Town.NEON_ON, "rays")
	t.eq([Town.DOORS.rays, Town.DOORS.cols, Town.DOORS.dots], [45, 9, 54])


func test_each_shop_shows_what_it_sells(t):
	for shop in ["lornas", "rays", "cols", "dots"]:
		t.eq(Town.displays(shop).map(func(id): return Town.layout().builds[id].shows), Town.SHOWS[shop], shop)
	var own := {"rays": TownStock.RAYS, "cols": TownStock.COLS, "dots": TownStock.DOTS}
	for shop in own:
		var wanted: Array = own[shop] + Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells.keys()
		for item in wanted:
			t.ok(item in Town.SHOWS[shop], "%s shows %s" % [shop, item])
		for item in Town.SHOWS[shop]:
			t.ok(item in wanted, "%s sells %s" % [shop, item])
	# Shelves first, then tables, then floor spots, as the brief lays them out, then Dot's wheat seeds and the seasons' four,
	# which came later.
	var kinds := {"rays": ["town_shelf", "town_shelf", "town_table", "town_table"],
		"cols": ["town_shelf", "town_shelf", "town_floor", "town_floor", "town_floor"],
		"dots": ["town_shelf", "town_shelf", "town_shelf", "town_shelf", "town_shelf", "town_shelf", "town_shelf", "town_table", "town_floor", "town_shelf",
			"town_shelf", "town_table", "town_table", "town_shelf"]}
	for shop in kinds:
		t.eq(Town.displays(shop).map(func(id): return Town.layout().builds[id].what), kinds[shop], shop)


func test_big_things_stand_on_floor_spots(t):
	# Ray's, Col's and Dot's only. Lorna's boards stay on her shelves and tables, shrunk, as before.
	for shop in ["rays", "cols", "dots"]:
		for id in Town.displays(shop):
			var build: Dictionary = Town.layout().builds[id]
			if TownStock.is_big(build.shows):
				t.eq(build.what, "town_floor", "%s in %s" % [build.shows, shop])


func test_painted_names_fit(t):
	for shop in Town.SHOPS:
		var width := float(Town.SHOPS[shop].rect.size.x)
		var lines := TownGround.sign_lines(Town.painted(shop), width)
		t.ok(TownGround.words_dot(lines[1], width, TownGround.SIGN_TO - TownGround.SIGN_FROM) >= TownGround.WORDS_LEAST, shop)
	for facade in Town.FACADES:
		t.eq(TownGround.sign_lines(facade.words, 4.0), ["", facade.words])
		t.ok(TownGround.words_dot(facade.words, 4.0, TownGround.SIGN_TO - TownGround.SIGN_FROM) >= TownGround.WORDS_LEAST, facade.words)
	t.eq(TownGround.sign_lines(Town.painted("rays"), 8.0), ["", "RAY'S RADIO"], "the kookaburra keeps Ray's false front")
	t.eq(Town.painted("lornas"), "LORNA'S SIGNS & NEON", "a shop with no painted words has its name")


# Shelves stand against a wall, facing into the room. Nothing stands on a display's or counter's front cells, or on a door
# cell, and each keeper stands clear of them all.
func test_room_to_shop(t):
	var builds: Dictionary = Town.layout().builds
	var taken := {}
	for id in builds:
		for cell in Plot.cells(Town.area_of(builds[id])):
			t.ok(not taken.has(cell), "build %d overlaps another at %s" % [id, cell])
			taken[cell] = id
	for shop in Town.SHOPS:
		var rect: Rect2i = Town.SHOPS[shop].rect
		var door := Vector2i(Town.DOORS[shop], rect.end.y - 1)
		var keeper := Vector2i(Town.keeper_spot(shop).floor())
		var clear := {door: "the door", keeper: "the keeper"}
		for id in Town.displays(shop) + [Town.counter(shop)]:
			var build: Dictionary = builds[id]
			t.ok(rect.encloses(Town.area_of(build)), "%s's build %d is inside" % [shop, id])
			for cell in Town.front_cells(build):
				t.ok(rect.has_point(cell), "%s's build %d faces into the room" % [shop, id])
				t.ok(not taken.has(cell), "%s's build %d has room in front: %s" % [shop, id, cell])
				t.ok(cell != keeper, "%s's keeper isn't in front of build %d" % [shop, id])
			t.ok(not Town.area_of(build).has_point(door), "%s's build %d is clear of the door" % [shop, id])
			if build.what == "town_shelf":
				var behind := Town.area_of(build).position - Plot.side_way("front", build.turn)
				t.ok(not rect.has_point(behind), "%s's shelf %d is against a wall" % [shop, id])
		t.ok(keeper != door, "%s's keeper is clear of the door" % shop)


# Ray, Col and Dot are near enough the door to say hello as I come in (TownFolk.HELLO_WITHIN).
func test_keepers_greet_at_the_door(t):
	for shop in ["rays", "cols", "dots"]:
		var inside := Vector2(Town.DOORS[shop] + 0.5, Town.SHOPS[shop].rect.end.y - 0.5)
		t.ok(inside.distance_to(Town.keeper_spot(shop)) <= TownFolk.HELLO_WITHIN - 0.5, "%s: %s" % [shop, inside.distance_to(Town.keeper_spot(shop))])


func test_a_local_looks_in_rays_window(t):
	var walls: Dictionary = Town.layout().walls
	var window := Edges.between(Vector2i(43, 15), Vector2i(43, 16))
	t.eq(walls[window].what, "timber_glass_window", "")
	t.eq(Town.shop_at(Vector2(43.5, 15.5)), "rays", "")
	t.ok(43 != Town.DOORS.rays, "")


# Lorna and Bert are near enough their doors to say hello as I come in, as Ray, Col and Dot are.
func test_lorna_and_bert_greet_at_the_door(t):
	for shop in ["lornas", "berts"]:
		var inside := Vector2(Town.DOORS[shop] + 0.5, Town.SHOPS[shop].rect.end.y - 0.5)
		t.ok(inside.distance_to(Town.keeper_spot(shop)) <= TownFolk.HELLO_WITHIN - 0.5, "%s: %s" % [shop, inside.distance_to(Town.keeper_spot(shop))])
