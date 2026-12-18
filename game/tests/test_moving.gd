extends "res://tests/helper.gd"

# Moving what's already built, with the hammer.

const HERE := Vector2i(23, 5)
const THERE := Vector2i(25, 7)


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 5.5))


func put(what: String, cell := HERE, more := {}) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build.merged(more, true)})
	return id


func move(id: int, cell := THERE, turn := 0) -> String:
	return land.request(SAM, "move", {"id": id, "cell": cell, "turn": turn})


func test_it_keeps_everything(t):
	begin()
	var id := put("crate")
	land.state.builds[id].slots[2] = {"item": "wood", "count": 7}
	land.set_build(id, {"takes": {"tags": [], "items": ["wood"]}})
	var before: Dictionary = land.state.builds[id].duplicate(true)
	t.eq(move(id, THERE, 3), "", "")
	t.eq(land.state.builds[id], before.merged({"cell": THERE, "turn": 3}, true), "only where it is has changed")
	var sign := put("sign", Vector2i(22, 1), {"sells": ["wood"]})
	t.eq([move(sign, Vector2i(24, 1)), land.state.builds[sign].sells], ["", ["wood"]], "")
	t.eq(move(sign, Vector2i(24, 8)), Homestead.BY_THE_ROAD, "a sign still has to be by the road")


func test_crafting_goes_on(t):
	begin()
	var id := put("workbench")
	give(SAM, {"wood": 5})
	t.eq(land.request(SAM, "make", {"id": id, "item": "planks", "many": 5}), "", "")
	var work: Dictionary = land.state.work[id].duplicate(true)
	t.eq([move(id), land.state.work[id]], ["", work], "")


func test_where_it_can_go(t):
	begin()
	var id := put("workbench")
	t.eq(move(id, HERE + Vector2i(1, 0)), "", "it isn't in its own way")
	put("crate", THERE)
	t.eq(move(id), Homestead.NOT_CLEAR, "")
	t.eq(move(id, Vector2i(60, 30)), Homestead.TOO_FAR, "")
	land.change({"do": "wanted", "id": 900, "want": {"what": "crate", "cell": Vector2i(20, 8), "turn": 0, "by": JO}})
	t.eq([move(id, Vector2i(20, 8)), land.state.wanted.has(900)], [Homestead.PLANNED, true], "")
	land.stand(JO, Vector2(26.5, 4.5))
	t.eq(move(id, Vector2i(26, 4)), Homestead.SOMEONE_THERE, "")
	t.eq(move(id, HERE, 9), Homestead.NONSENSE, "")
	t.eq(move(12345), Homestead.GONE, "")


func test_not_yet(t):
	begin()
	t.eq(move(put("crate", HERE, {"left": 2})), Homestead.FINISH_IT, "")
	var bed := put("swag", Vector2i(21, 8))
	land.set_person(JO, {"asleep": true, "bed": bed})
	t.eq(move(bed), Homestead.TAKEN, "")


func test_piles_move_too(t):
	begin()
	var id := put("pile", HERE, {"slots": [{"item": "wood", "count": 12}]})
	t.eq([move(id), land.state.builds[id].slots, land.state.builds[id].cell], ["", [{"item": "wood", "count": 12}], THERE], "")
