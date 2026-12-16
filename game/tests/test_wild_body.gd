extends RefCounted

# Where wild things stand, and the little of each anyone bumps into.


# The numbers WildLook.standing worked out before they moved to WildBody, so nothing moves on screen.
static func _as_it_was(cell: Vector2i, what: String) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(cell)
	var loose := 0.1 if Things.WILD.get(what, {}).get("is_solid", true) else 0.22
	var size := luck.randf_range(0.88, 1.14)
	var turn := luck.randf() * TAU
	var foot := Vector3(cell.x + 0.5 + luck.randf_range(-loose, loose), 0.0, cell.y + 0.5 + luck.randf_range(-loose, loose))
	return {"variant": luck.randi() % 3, "transform": Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), foot)}


func test_everything_stands_where_it_did(t):
	for i in 200:
		var cell := Vector2i(i % 44, i / 44 - 3)
		for what in ["gum", "grass", "log"]:
			var now := WildLook.standing(cell, what)
			var was := _as_it_was(cell, what)
			t.eq(now.variant, was.variant, "%s at %s" % [what, cell])
			t.ok(now.transform.is_equal_approx(was.transform), "%s at %s" % [what, cell])


# Nothing anyone bumps into is wider than what's drawn at its foot.
func test_bodies_fit_inside_what_is_drawn(t):
	for what in Things.WILD:
		var body: Dictionary = Things.WILD[what].get("body", {})
		if body.is_empty():
			continue
		for variant in WildBody.VARIANTS:
			var box := WildLook.mesh(what, variant).get_aabb()
			var at: Vector2 = body.at[variant] if body.has("at") else Vector2.ZERO
			var wide := minf(at.x - box.position.x, box.end.x - at.x)
			var long := minf(at.y - box.position.z, box.end.z - at.y)
			t.ok(body.round <= wide + 0.02, "%s %d is %.2f wide each way" % [what, variant, wide])
			t.ok(body.round + body.get("long", 0.0) / 2.0 <= long + 0.02, "%s %d is %.2f long each way" % [what, variant, long])
			# Nor much smaller, or people would walk into it. A tree's spread out at the top, so it's only its trunk.
			t.ok(WildLook.THINS.has(what) or body.round + body.get("long", 0.0) / 2.0 >= long * 0.6, "%s %d covers most of it" % [what, variant])
	# Trees are wide at the top, so the trunk's what counts: a gum's is 0.25 at the foot and a wattle's 0.11.
	t.ok(Things.WILD.gum.body.round <= 0.25 and Things.WILD.wattle.body.round <= 0.11, "no wider than the trunks")


func test_only_solid_things_have_bodies(t):
	for what in Things.WILD:
		var has_body: bool = Things.WILD[what].has("body")
		t.ok(not has_body or Things.WILD[what].is_solid, what)
		t.ok(not (has_body and Things.WILD[what].has("slows")), "%s blocks or slows, not both" % what)
		t.eq(WildBody.of(Vector2i(5, 5), what).is_empty(), not has_body, what)
	t.ok(Things.WILD.bush.is_solid and Things.WILD.bush.slows == 0.5, "travellers still go round bushes, and people push through")


func test_a_log_lies_the_way_it_is_drawn(t):
	for i in 30:
		var cell := Vector2i(i, 7)
		var placed: Dictionary = WildBody.placed(cell, "log")
		var body := WildBody.of(cell, "log")
		var stands: Transform3D = WildLook.standing(cell, "log").transform
		# The log's drawn along its own z.
		var along := stands.basis * Vector3.BACK
		var way: Vector2 = Vector2(along.x, along.z).normalized()
		t.ok(body[0].far_from(placed.foot + way * 0.48 * placed.size) < body[1], "near an end of it at %s" % cell)
		t.ok(body[0].far_from(placed.foot - way * 0.48 * placed.size) < body[1], "near the other end at %s" % cell)
		t.ok(body[0].far_from(placed.foot + way * 0.55 * placed.size) > body[1], "but not past it at %s" % cell)
		var side: Vector2 = placed.foot + Vector2(along.z, -along.x).normalized() * 0.3 * placed.size
		t.ok(body[0].far_from(side) > body[1], "nothing out to its side at %s" % cell)


# Whatever's on one tile, anyone can still stand in the middle of the next, so walks from middle to middle get through.
func test_nothing_reaches_the_next_tile_s_middle(t):
	for what in Things.WILD:
		var worst := INF
		for x in 44:
			for y in range(-2, 34):
				var cell := Vector2i(x, y)
				var body := WildBody.of(cell, what)
				if body.is_empty():
					continue
				for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
					var middle := Vector2(cell + side) + Vector2.ONE * 0.5
					worst = minf(worst, body[0].far_from(middle) - body[1] - Walking.ELBOW)
		t.ok(worst > 0.0, "%s leaves the next tile's middle free, by %.2f" % [what, worst])
