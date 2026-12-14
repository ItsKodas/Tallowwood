# The prompt may not cover anything you can use, wherever you stand.
const SCREENS := [Vector2(1280, 720), Vector2(1280, 800), Vector2(1680, 720)]
const SIZE_ON_SCREEN := 3.0


# Where a spot on the ground is in the window while the camera follows someone.
func on_screen(spot: Vector2, me: Vector2, screen: Vector2) -> Vector2:
	var middle := me.clamp(Main.FOLLOWS_WITHIN.position, Main.FOLLOWS_WITHIN.end)
	var each := Iso.pixels_per_unit(int(screen.y / SIZE_ON_SCREEN)) * SIZE_ON_SCREEN
	var seen := Iso.camera_basis().inverse() * (Vector3(spot.x, 0.0, spot.y) - Vector3(middle.x, Main.EYE_HEIGHT, middle.y))
	return screen / 2.0 + Vector2(seen.x, -seen.y) * each

func shape(rect: Rect2, me: Vector2, screen: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		out.append(on_screen(corner, me, screen))
	return out

func view_to_test() -> Dictionary:
	var view := World.start(1, {"Sam": "cook", "Alex": "grower"}).view_for_players()
	view.phase = "dusk"
	view.pots.sauce.says = Lines.CATCHING
	view.pots.meat.says = Lines.CATCHING
	view.yard.sign.line = "SMOKED BEEF"
	for i in 4:
		view.crates[40 + i] = Food.make("beef").merged({"id": 40 + i, "where": "ground"}, true)
	return view


func test_the_prompt_covers_nothing_you_can_use(t):
	var view := view_to_test()
	var blocked := Walking.blocked_cells(view)
	var all := Stations.places(view)
	var bench_area := Rect2(Layout.BENCH_AREA)
	for screen: Vector2 in SCREENS:
		for station in Layout.STATIONS.keys() + [Stations.BUILD_AREA]:
			var box := Overlay.prompt_place(StationWords.prompt(station, view), ThemeDB.fallback_font, screen)
			t.ok(Rect2(Vector2.ZERO, screen).encloses(box), "%s: on the screen" % station)
			var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
			var rect: Rect2 = all.get(station, bench_area)
			var covered := {}
			for cell: Vector2i in Walking.open_ground(blocked):
				var me := Vector2(cell) + Vector2.ONE / 2.0
				if not rect.grow(1.0).has_point(me):
					continue
				for other in all.keys() + [Stations.BUILD_AREA]:
					if not Geometry2D.intersect_polygons(corners, shape(all.get(other, bench_area), me, screen)).is_empty():
						covered[other] = me
			t.eq(covered, {}, "at the %s in a %s window" % [station, screen])
