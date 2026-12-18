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
