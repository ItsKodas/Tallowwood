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
