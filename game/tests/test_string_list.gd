extends RefCounted

# The strings of lights handed to the shaders: nearest first, only those that can show, packed into a small picture.


func one(a: Vector3, b: Vector3, kind := 0) -> Dictionary:
	return {"a": a, "b": b, "sag": 0.2, "bulbs": 9, "kind": kind, "seed": 0.25, "lit": 1.0}


func test_nearest_ranks_by_nearest_point(t):
	var long := one(Vector3(-10.0, 1.85, 0.5), Vector3(10.0, 1.85, 0.5))
	var short := one(Vector3(3.0, 1.85, 0.0), Vector3(4.0, 1.85, 0.0))
	var ranked := StringList.nearest([short, long], Vector3.ZERO)
	t.eq(ranked.map(func(each): return each.a), [long.a, short.a], "the long one passes right by")


func test_in_view_keeps_long_strings(t):
	var across := one(Vector3(-30.0, 1.85, 0.0), Vector3(30.0, 1.85, 0.0))
	var away := one(Vector3(-30.0, 1.85, 40.0), Vector3(30.0, 1.85, 40.0))
	var looking_down := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
	var kept := StringList.in_view([across, away], Vector3.ZERO, looking_down, Vector2(10.0, 10.0))
	t.eq(kept.size(), 1, "both ends off screen, but it crosses it")
	t.eq(kept[0].a, across.a, "")


func test_pack_layout(t):
	var image := StringList.pack([one(Vector3(1, 2, 3), Vector3(4, 5, 6), 1).merged({"share": 0.5})])
	t.eq(image.get_size(), Vector2i(StringList.MOST, 3), "")
	t.eq(image.get_pixel(0, 0), Color(1, 2, 3, 9), "one end, and how many bulbs")
	t.eq(image.get_pixel(0, 1), Color(4, 5, 6, 0.2), "the other end, and the sag")
	t.eq(image.get_pixel(0, 2), Color(0.5, 1, 0.25, 0), "how bright, which kind, and its twinkle")
	t.eq(image.get_pixel(1, 0), Color(0, 0, 0, 0), "unused columns are empty")


func test_cutoff_fades(t):
	var many := []
	for i in 40:
		many.append(one(Vector3(i, 1.85, 0.0), Vector3(i, 1.85, 1.0)))
	var kept := StringList.nearest(many, Vector3.ZERO)
	t.eq(kept.size(), StringList.MOST, "")
	t.eq(kept[0].share, 1.0, "the nearest in full")
	t.ok(kept[StringList.MOST - 1].share < 1.0, "the last fading")
