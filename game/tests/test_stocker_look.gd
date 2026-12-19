extends "res://tests/stocking_land.gd"

# What a Stocker carries, as everyone sees it: a stack of boxes, whatever is in them.


func test_boxes_code_reads_back(t):
	t.eq(Traffic.carried(Traffic.BOXES_CODE), "boxes", "")
	t.ok(Traffic.BOXES_CODE >= Things.GOODS.size(), "above every goods index")
	t.ok(Traffic.BOXES_CODE != Traffic.GRILLED_CODE, "not a grilled plate")
	t.ok(Traffic.BOXES_CODE < Traffic.DISHES_FROM, "below the dishes")
	t.ok(not Traffic.is_plate(Traffic.BOXES_CODE), "an armful, not a plate")


func test_a_walker_with_goods_sends_boxes(t):
	shop()
	stocker()
	var walker: Dictionary = land.staff.walkers[0]
	t.eq(land.staff.packed()[4], -1.0, "empty arms")
	walker.loads = [{"item": "wood", "many": 4, "from": back, "cell": Vector2i(60, 40)}]
	t.eq(land.staff.packed()[4], float(Traffic.BOXES_CODE), "boxes")
	walker.loads = []
	t.eq(land.staff.packed()[4], -1.0, "empty again")


func test_a_counter_worker_still_sends_their_plate(t):
	shop()
	stocker()
	var walker: Dictionary = land.staff.walkers[0]
	walker.carries = Dishes.ALL[0]
	t.eq(land.staff.packed()[4], float(Traffic.carry_code(Dishes.ALL[0])), "the plate")


func test_boxes_make_a_handful(t):
	t.ok(PersonLook.handful("boxes", 4) is Mesh, "a mesh")


# Three boxes you can tell apart: the cards alternate clearly, with a dark seam far darker than either.
func test_boxes_read_as_separate_boxes(t):
	var a := PersonLook.BOX_CARD.get_luminance()
	var b := PersonLook.BOX_CARD_ALT.get_luminance()
	var seam := PersonLook.BOX_SEAM.get_luminance()
	t.ok(a - b >= 0.12, "cards alternate: %.2f vs %.2f" % [a, b])
	t.ok(b - seam >= 0.1, "the seam is darker than the darker card: %.2f vs %.2f" % [b, seam])


# The stack stands wider than the torso and its top is above the shoulders, so it isn't taken for clothing, and it keeps to
# the limits every armful keeps to.
func test_boxes_stand_clear_of_the_body(t):
	var box := PersonLook._make_handful("boxes", 4).get_aabb()
	for gender in ["male", "female"]:
		var shoulder: float = 0.42 + (Figure.BUILDS[gender].arm.y - Figure.HIP) * PersonLook.SIZE - 0.66
		t.ok(box.end.y > shoulder + 0.1, "%s: top %.2f above the shoulders %.2f" % [gender, box.end.y, shoulder])
	t.ok(box.size.x >= 0.42, "wide enough to read: %.2f" % box.size.x)
	t.ok(box.size.x <= 0.52 and box.size.z <= 0.36, "fits the arms: %s" % box.size)
	t.ok(box.end.y <= PersonLook.BOTTOM + 0.42, "stays below the face: %.2f" % box.end.y)
	t.ok(box.position.y >= PersonLook.BOTTOM - 0.01, "sits on the hands")


# No two faces lie in one plane (the seam would flicker through): the seam starts and ends inside the cards.
func test_the_seam_is_inside_the_stack(t):
	var ys := {}
	for v: Vector3 in PersonLook._make_handful("boxes", 4).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		ys[snappedf(v.y, 0.0001)] = true
	var base: float = PersonLook.BOTTOM
	var top := base + 0.37
	t.ok(ys.has(snappedf(base, 0.0001)) and ys.has(snappedf(base + 0.01, 0.0001)), "the seam's base is above the cards' base")
	t.ok(ys.has(snappedf(top, 0.0001)) and ys.has(snappedf(top - 0.01, 0.0001)), "the seam's top is under the top card's top")
