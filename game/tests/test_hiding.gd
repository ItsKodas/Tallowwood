extends RefCounted

# Who counts as hidden, so that what's in front of them goes thin.

const HERE := Vector2(10.5, 10.5)
# One step straight towards the camera.
const NEARER := Vector2(0.7, -0.7)


func _is_hidden_by(mesh: Mesh, stands: Transform3D, was_hidden := false, high := -1.0) -> bool:
	var hiding := Hiding.new([func(_spot): return [[mesh, stands]]] as Array[Callable])
	return hiding.is_hidden(Hiding.spots_on(HERE, high), was_hidden)


func _at(spot: Vector2, up := 0.0) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(spot.x, up, spot.y))


func test_low_things_never_hide_anyone(t):
	for variant in WildLook.VARIANTS:
		t.ok(not _is_hidden_by(WildLook.mesh("boulder", variant), _at(HERE + NEARER)), "a boulder")
	t.ok(not _is_hidden_by(BuildLook.mesh("crate"), _at(HERE + NEARER)), "a crate")


func test_a_wall_hides_whoever_is_behind_it(t):
	var wall := BoxMesh.new()
	wall.size = Vector3(4.0, 4.0, 0.1)
	var across := Basis(Iso.camera_basis().x, Vector3.UP, Iso.camera_basis().x.cross(Vector3.UP))
	var before := Transform3D(across, Vector3(HERE.x, 1.0, HERE.y) + Vector3(NEARER.x, 0.0, NEARER.y))
	t.ok(_is_hidden_by(wall, before), "in front")
	t.ok(_is_hidden_by(wall, before, false, 0.4), "asleep behind it")
	before.origin -= Vector3(NEARER.x, 0.0, NEARER.y) * 2.0
	t.ok(not _is_hidden_by(wall, before), "behind")


func test_everything_that_could_cover_someone_is_looked_at(t):
	var cells := Hiding.cells_before(HERE)
	t.ok(Vector2i(11, 9) in cells, "right in front")
	t.ok(Vector2i(16, 4) in cells, "a tall tree further off")
	t.ok(not Vector2i(5, 15) in cells, "never behind")
	t.ok(cells.size() < 90, "%d cells" % cells.size())


# A person and the trees round them, turned about the plot's middle in step with the camera.
func _turned(at: Vector2, turn: int) -> Vector2:
	var middle := Vector2(Plot.SIZE) / 2.0
	return (at - middle).rotated(turn * PI / 4.0) + middle


func _turned_cell(cell: Vector2i, turn: int) -> Vector2i:
	return Vector2i(_turned(Vector2(cell) + Vector2.ONE * 0.5, turn).floor())


func test_every_turn_hides_like_the_first(t):
	var trees: Array[Vector2] = []
	for x in range(-6, 13, 2):
		for y in range(-13, 7, 2):
			trees.append(HERE + Vector2(x, y) * 0.9)
	var gum := WildLook.mesh("gum", 0)
	Iso.turn = 0
	var first := trees.map(func(tree): return Hiding.could_cover(tree, HERE))
	var first_cells := Hiding.cells_before(HERE)
	var first_hidden := trees.map(func(tree): return _is_hidden_by(gum, _at(tree)))
	t.ok(first.count(true) > 5 and first.count(false) > 5, "some trees could cover and some couldn't")
	t.ok(first_hidden.has(true), "a tree hides them")
	for turn in range(1, Iso.TURNS):
		Iso.turn = turn
		var person := _turned(HERE, turn)
		var hiding := Hiding.new([] as Array[Callable])
		for i in trees.size():
			var tree := _turned(trees[i], turn)
			t.eq(Hiding.could_cover(tree, person), first[i], "turn %d, tree %s" % [turn, trees[i] - HERE])
			var stands := Transform3D(Basis(Vector3.UP, -turn * PI / 4.0), Vector3(tree.x, 0.0, tree.y))
			hiding._sources = [func(_spot): return [[gum, stands]]] as Array[Callable]
			t.eq(hiding.is_hidden(Hiding.spots_on(person), false), first_hidden[i], "hidden at turn %d, tree %s" % [turn, trees[i] - HERE])
		var cells := Hiding.cells_before(person)
		cells.sort()
		# Every cell nearby whose middle could cover them, and no others.
		var want := []
		for x in range(floori(person.x) - 12, floori(person.x) + 13):
			for y in range(floori(person.y) - 12, floori(person.y) + 13):
				if Hiding.could_cover(Vector2(x + 0.5, y + 0.5), person):
					want.append(Vector2i(x, y))
		t.eq(cells, want, "the cells looked at, turn %d" % turn)
		if turn % 2 == 0:
			var turned := first_cells.map(func(cell): return _turned_cell(cell, turn))
			turned.sort()
			t.eq(cells, turned, "the same cells turned, turn %d" % turn)
	Iso.turn = 0


# Whatever's nearer the camera is picked first, whichever way it looks.
func test_what_is_nearer_follows_the_turn(t):
	for turn in Iso.TURNS:
		Iso.turn = turn
		t.ok(Hands._nearness(HERE - Iso.up()) > Hands._nearness(HERE), "turn %d" % turn)
		t.near(Hands._nearness(HERE + Iso.right()), Hands._nearness(HERE - Iso.right()), "across the screen is level, turn %d" % turn)
	Iso.turn = 0


func test_it_clears_bit_by_bit_and_forgets_whoever_left(t):
	var wall := BoxMesh.new()
	wall.size = Vector3.ONE * 4.0
	var stands := [_at(HERE + Vector2(40.0, 0.0))]
	var hiding := Hiding.new([func(_spot): return [[wall, stands[0]]]] as Array[Callable])
	hiding.step(0.1, {"Sam": Hiding.spots_on(HERE)})
	t.eq(hiding._people.Sam.share, 0.0)
	stands[0] = _at(HERE + NEARER * 5.0, 2.0)
	hiding.step(0.1, {"Sam": Hiding.spots_on(HERE)})
	t.ok(hiding._people.Sam.share > 0.0 and hiding._people.Sam.share < 1.0, "partly")
	for i in 5:
		hiding.step(0.1, {"Sam": Hiding.spots_on(HERE)})
	t.eq(hiding._people.Sam.share, 1.0)
	hiding.step(0.1, {})
	t.eq(hiding._people.size(), 0)


# Tall shelves a step in front hide all of someone but the top of their head, and they still go thin. A counter they're
# serving from, which hides as much of them, never does.
func _box(high: float, ahead: float) -> Array:
	var box := BoxMesh.new()
	box.size = Vector3(3.0, high, 0.1)
	var across := Basis(Iso.camera_basis().x, Vector3.UP, Iso.camera_basis().x.cross(Vector3.UP))
	return [box, Transform3D(across, Vector3(HERE.x, high / 2.0, HERE.y) + Vector3(NEARER.x, 0.0, NEARER.y) * ahead)]


func test_tall_things_hiding_all_but_a_head_go_thin(t):
	var shelves := _box(2.0, 1.6)
	t.ok(_is_hidden_by(shelves[0], shelves[1]), "tall shelves a step in front")
	t.ok(_is_hidden_by(shelves[0], shelves[1], true), "and they stay thin")
	var counter := _box(1.06, 0.3)
	t.ok(not _is_hidden_by(counter[0], counter[1]), "a counter they're serving from")
	var further := _box(2.0, 4.0)
	t.ok(not _is_hidden_by(further[0], further[1]), "tall shelves too far off to hide much of them")


# A cab's looked for along it: a gum in front of only its front end still goes thin, though it would never hide a person
# standing where the cab's middle is.
func test_a_tree_in_front_of_part_of_a_cab_goes_thin(t):
	var gum := WildLook.mesh("gum", 0)
	var cab := Hiding.spots_along(HERE, 0.0, Taxi.SIZE.x, Taxi.SIZE.y, CabLook.HIGH)
	# Its canopy's over the front end four steps nearer the camera.
	var front := HERE + Vector2(Taxi.SIZE.x * 0.4, 0.0)
	var before := _at(front + NEARER * 4.0)
	var hiding := Hiding.new([func(_spot): return [[gum, before]]] as Array[Callable])
	t.ok(hiding.is_hidden(cab, false, true), "the cab, with a gum in front of its front end")
	t.ok(not hiding.is_hidden(Hiding.spots_on(HERE - Vector2(Taxi.SIZE.x * 0.4, 0.0)), false), "a person at its other end isn't")
	hiding.step(0.1, {}, {" cab": cab})
	t.ok(hiding._people[" cab"].share > 0.0, "and it goes thin")
	var behind := Hiding.new([func(_spot): return [[gum, _at(front - NEARER * 4.0)]]] as Array[Callable])
	t.ok(not behind.is_hidden(cab, false, true), "but not one behind it")
