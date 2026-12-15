extends RefCounted

# How a radio looks: as a build, on a shelf or a pallet, in someone's hands and as an icon, and its dial lit while it plays.

const TALLEST := 0.7


func test_radio_is_drawn(t):
	var shape := BuildLook.mesh("wireless")
	t.ok(shape.get_surface_count() > 0, "the build has a shape")
	for turn in 4:
		var box: AABB = BuildLook.standing("wireless", Vector2i(10, 10), turn) * shape.get_aabb()
		t.ok(box.size.y > 0.3, "turn %d: it can be seen" % turn)
		t.ok(box.end.y <= TALLEST, "turn %d: no taller than %.1f: %.2f" % [turn, TALLEST, box.end.y])
		t.ok(box.position.y >= -0.001, "turn %d: it stands on the ground" % turn)
		t.ok(Rect2(10.0, 10.0, 1.0, 1.0).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "turn %d: inside its cell" % turn)
	t.ok(IconPictures.PICTURES.has("wireless"), "it has an icon")


func test_icon_is_eleven_square_in_known_colours(t):
	var rows: PackedStringArray = (IconPictures.PICTURES.get("wireless", "") as String).strip_edges().split("\n")
	t.eq(rows.size(), IconPictures.SIZE, "")
	for row in rows:
		t.eq(row.length(), IconPictures.SIZE, row)
		for letter in row:
			t.ok(letter == "." or IconPictures.COLORS.has(letter), "colour %s" % letter)
	t.ok(Icons.texture("wireless") != null, "")


# The icon has the dial and aerial on the side the camera sees them on, and the grille on the other.
func test_icon_is_the_way_round_the_radio_looks(t):
	# Facing the radio's front at turn 0, which is how it's set down: is the dial on the left of the screen?
	var right := Iso.camera_basis(0).x
	var dial_on_left := right.dot(Vector3(GoodsLook.DIAL.x, 0.0, 0.0)) < 0.0
	t.ok(Iso.camera_basis(0).z.dot(Vector3.FORWARD) > 0.0, "the camera sees its front")
	var rows: PackedStringArray = (IconPictures.PICTURES.get("wireless", "") as String).strip_edges().split("\n")
	var dial_row := ""
	for row in rows:
		if "o" in row:
			dial_row = row
	var middle := IconPictures.SIZE / 2.0
	t.eq(dial_row.find("o") < middle, dial_on_left, "the dial's side: %s" % dial_row)
	t.eq(dial_row.find("b") < middle, not dial_on_left, "the grille's slats: %s" % dial_row)
	t.eq(rows[0].find("S") < middle, dial_on_left, "the aerial is over the dial: %s" % rows[0])


func test_a_radio_in_storage_sits_in_its_slot(t):
	for what in ["pallet", "shelves", "crate", "pile", "bay"]:
		var room: AABB = BuildLook.spaces(what)[0]
		var blocks := Blocks.new()
		GoodsLook.pile(blocks, "wireless", 1, room)
		var drawn := blocks.mesh()
		t.ok(drawn.get_surface_count() > 0, "%s: a radio is drawn" % what)
		t.ok(room.grow(0.001).encloses(drawn.get_aabb()), "%s: it fits its slot: %s in %s" % [what, drawn.get_aabb(), room])
		t.ok(drawn.get_aabb().size.x > room.size.x * 0.4, "%s: it's big enough to make out" % what)
	var slots: Array = Bag.empty(Things.BUILDS.shelves.slots)
	slots[0] = {"item": "wireless", "count": 1}
	t.ok(BuildLook.contents("shelves", slots).get_surface_count() > 0, "on the shelves")


func test_a_radio_held(t):
	var box := PersonLook.handful("wireless", 1).get_aabb()
	t.ok(box.size.x > 0.2 and box.size.x <= 0.52, "a radio's width in the hands: %.2f" % box.size.x)
	t.ok(absf(box.get_center().x) < 0.03, "")


func test_the_dial_lights_up_while_it_plays(t):
	var builds := Builds.new()
	var all := {7: {"what": "wireless", "cell": Vector2i(4, 4), "turn": 1, "left": 0}.merged(RadioDial.fields({}))}
	builds.show_all(all)
	var one: Dictionary = builds._drawn[7]
	t.ok(one.has("dial"), "a radio has a dial light")
	t.ok(not one.dial.visible, "dark while it's off")
	var lamp: AABB = one.dial.get_aabb()
	t.ok(lamp.size.y <= 0.06 and lamp.size.x <= 0.2, "a thin light across the dial: %s" % lamp.size)
	all[7] = all[7].merged({"is_on": true, "station": "jazz", "volume": 3, "tuned_by": "Sam"}, true)
	builds.change(7)
	t.ok(one.dial.visible, "lit once it's tuned in")
	all[7] = all[7].merged({"is_on": false}, true)
	builds.change(7)
	t.ok(not one.dial.visible, "dark again once it's turned off")
	all[7] = all[7].merged({"is_on": true, "left": 1}, true)
	builds.change(7)
	t.ok(not one.dial.visible, "not while it's still being built")
	# An old save's radio, with nothing about its dial.
	all[8] = {"what": "wireless", "cell": Vector2i(6, 4), "turn": 0, "left": 0}
	builds.change(8)
	t.ok(not builds._drawn[8].dial.visible, "")
	builds.free()


# The dial's light shines by itself, so it would stay solid while the case around it goes see-through around someone
# hidden behind it. It goes out then instead, and it never casts a shadow.
func test_the_dial_goes_with_the_case(t):
	var builds := Builds.new()
	var all := {7: {"what": "wireless", "cell": Vector2i(4, 4), "turn": 0, "left": 0, "is_on": true, "station": "jazz", "volume": 3}}
	builds.show_all(all)
	var dial: MeshInstance3D = builds._drawn[7].dial
	t.eq(dial.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow")
	t.ok(dial.visible, "lit")
	# Someone standing just behind it, as the camera sees it.
	var spot: Vector3 = builds._drawn[7].node.transform * GoodsLook.DIAL
	var behind := spot - Iso.camera_basis().z * 1.0
	var was: Array = Blocks.thin
	Blocks.thin = [Vector4(behind.x, behind.y, behind.z, 1.0)]
	builds.light_dials()
	t.ok(not dial.visible, "out while the case is thin")
	Blocks.thin = []
	builds.light_dials()
	t.ok(dial.visible, "lit again once it's whole")
	Blocks.thin = was
	builds.free()


# An item missing from Things.ITEMS stacks as usual instead of erroring.
func test_stack_of_an_unknown_item(t):
	t.eq(Bag.stack_of("no_such_thing"), Things.STACK, "")
	t.eq(Bag.stack_of("wireless"), 1, "")


# Storage counts each thing in its own stacks: a radio a slot, not 20.
func test_storage_counts_in_stacks(t):
	t.eq(StoragePanel.most_in(30, "wood"), 30 * Things.STACK, "")
	t.eq(StoragePanel.most_in(4, "wireless"), 4, "")
