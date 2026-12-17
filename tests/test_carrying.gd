extends "res://tests/helper.gd"

# Carrying something across the land to move it: picked up within reach, set down anywhere else that's free. It stays where
# it was on the land until it's set down, so nothing's lost if the carrier leaves.


func put(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0}})
	return id


func at_sam() -> Vector2i:
	return Vector2i((Plot.START_SPOTS[0] + PLAYS_AT).floor())


func test_carrying_it_far(t):
	start()
	clear_land()
	var crate := put("crate", at_sam() + Vector2i(1, 1))
	var far := at_sam() + Vector2i(14, 3)
	t.eq(land.request(SAM, "move", {"id": crate, "cell": far, "turn": 0}), Homestead.TOO_FAR, "too far without carrying it")
	t.eq(land.request(SAM, "carry", {"id": crate}), "", "picked up")
	t.eq(land.state.carrying, {SAM: crate}, "")
	t.eq(land.state.builds[crate].cell, at_sam() + Vector2i(1, 1), "still where it was on the land")
	land.stand(SAM, Vector2(far) + Vector2(-1.5, 0.5))
	t.eq(land.request(SAM, "move", {"id": crate, "cell": far, "turn": 1}), "", "set down far away")
	t.eq([land.state.builds[crate].cell, land.state.builds[crate].turn], [far, 1], "")
	t.eq(land.state.carrying, {}, "and no longer carried")


func test_carrying_has_its_rules(t):
	start([SAM, JO])
	clear_land()
	var crate := put("crate", at_sam() + Vector2i(1, 1))
	var far_one := put("crate", at_sam() + Vector2i(20, 1))
	t.eq(land.request(SAM, "carry", {"id": far_one}), Homestead.TOO_FAR, "only within reach")
	t.eq(land.request(SAM, "carry", {"id": 999}), Homestead.GONE, "")
	t.eq(land.request(SAM, "carry", {"id": "x"}), Homestead.NONSENSE, "")
	var half := put("crate", at_sam() + Vector2i(-2, 1))
	land.state.builds[half].left = 2
	t.eq(land.request(SAM, "carry", {"id": half}), Homestead.NONSENSE, "not half built")
	t.eq(land.request(SAM, "carry", {"id": crate}), "", "")
	land.stand(JO, Plot.START_SPOTS[0] + PLAYS_AT + Vector2(0.5, 0.0))
	t.eq(land.request(JO, "carry", {"id": crate}), Homestead.CARRIED, "one at a time")
	t.eq(land.request(JO, "take_down", {"id": crate}), Homestead.CARRIED, "nobody takes it down from under me")
	t.eq(land.request(JO, "move", {"id": crate, "cell": at_sam() + Vector2i(2, 2), "turn": 0}), Homestead.CARRIED, "nor moves it")
	t.eq(land.request(SAM, "carry", {"id": 0}), "", "put back")
	t.eq(land.state.carrying, {}, "")
	t.eq(land.state.builds[crate].cell, at_sam() + Vector2i(1, 1), "where it always was")
	t.eq(land.request(SAM, "carry", {"id": crate}), "", "")
	land.go_away(SAM)
	t.eq(land.state.carrying, {}, "leaving puts it back")


func test_carrying_isnt_saved(t):
	start()
	clear_land()
	var crate := put("crate", at_sam() + Vector2i(1, 1))
	land.request(SAM, "carry", {"id": crate})
	var saved := land.saved()
	var back := Homestead.new(saved.state, saved.today)
	t.eq(back.state.get("carrying", {}), {}, "nobody's carrying anything after a load")
	t.ok(back.state.builds.has(crate), "and it's still there")
