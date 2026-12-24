extends "res://tests/playing_together.gd"

# A character renamed in the menu comes back to a save under the new name, and everything there that knew the old one knows
# the new one, on every PC.

const ZED := "Zed"
const QUILL := "Quill"


# Everywhere a player's name is kept as a whole key or a whole string value, as a path, with the name in it as it is. A name
# inside other words ("Zed" in "Zedda") isn't the name.
static func places_of(value: Variant, name: String, path := "") -> Array:
	var out := []
	if value is Dictionary:
		for key in value:
			var here := "%s/%s" % [path, key]
			if key is String and key == name:
				out.append(here + " (key)")
			out.append_array(places_of(value[key], name, here))
	elif value is Array:
		for i in value.size():
			out.append_array(places_of(value[i], name, "%s[%d]" % [path, i]))
	elif value is String and value == name:
		out.append(path)
	return out


# The same places, with the old name in them put as the new one.
static func moved(paths: Array, from: String, to: String) -> Array:
	var out := paths.map(func(one: String) -> String: return one.replace("/" + from, "/" + to))
	out.sort()
	return out


static func _person(name: String) -> Dictionary:
	return {"look": {"name": name, "gender": "male"}, "here": false, "bar": [], "asleep": false, "bed": 0, "seat": {}, "out": {}}


# Zed in every place a player's name is kept, beside Sam and Jo, a staff member and someone asking for work.
static func state_with_zed() -> Dictionary:
	return {
		"people": {"Sam": _person("Sam"), ZED: _person(ZED), "Jo": _person("Jo")},
		"staff": {"Kim": {"look": 5, "job": "counter", "post": 0, "start": 6, "end": 14, "worked": 0.0}},
		"applicant": {"id": 1002, "name": "Lee", "sign": 7},
		"contacts": {ZED: {1001: {"kind": "car", "day": 1}}, "Jo": {1003: {"kind": "ute", "day": 1}}},
		"phone": {"day": 1, "swapped": {ZED: true}, "rang": {ZED: 1001}, "answers": {1001: "yes"}, "coming": {1001: 9.0}, "callers": {1001: ZED}},
		"heard": {ZED: ["rain"], "Jo": ["rain"]},
		"work": {
			ZED: {"jobs": [{"item": "rope", "many": 1, "by": ZED}], "ready": {}, "left": 1.0},
			7: {"jobs": [{"item": "planks", "many": 2, "by": ZED}, {"item": "planks", "many": 1, "by": "Jo"}], "ready": {}, "left": 2.0},
		},
		"heading": {ZED: {"id": 7}},
		"carrying": {ZED: 7},
		"prepping": {ZED: {"id": 8, "dish": "garden_salad"}, "Kim": {"id": 8, "dish": "garden_salad"}},
		"plans": {Vector2i(1, 2): {"what": "wall", "by": ZED}},
		"wanted": {9: {"what": "crate", "cell": Vector2i(3, 3), "turn": 0, "by": ZED}},
		"roofs": {Vector2i(4, 4): {"what": "roof", "of": "tin", "turn": 0, "by": ZED}},
		"builds": {
			7: {"what": "workbench", "cell": Vector2i(8, 8), "turn": 0, "left": 0, "by": ZED, "takes": {"tags": [], "items": ["wood"], "by": ZED}},
			8: {"what": "wireless", "cell": Vector2i(9, 9), "turn": 0, "left": 0, "by": "Jo", "tuned_by": ZED},
			14: {"what": "counter", "cell": Vector2i(10, 9), "turn": 0, "left": 0, "by": "Sam", "served_by": ZED},
			# Tomorrow's pallet from town, for whoever bought what's on it.
			16: {"what": "pallet", "cell": Vector2i(12, 2), "turn": 0, "left": 0, "slots": [], "from_town": [ZED, "Jo"]},
		},
		"strings": {10: {"what": "string_lights", "from": 7, "to": 8, "by": ZED}},
		"soil": {Vector2i(5, 5): {"what": "lettuce", "by": ZED}},
		"orders": {
			11: {"from": "hardware", "goods": {}, "paid": 3, "by": ZED, "due": 1.0, "is_out": false},
			15: {"from": "town", "goods": {"neon_star": 1}, "paid": 0, "by": "Jo", "buyers": ["Jo", ZED], "due": 32.0, "is_out": false},
		},
		# The town's finds, who's been there today, what the keepers remember, and Wal's cabs.
		"town": {"shown": ["find_bowser", ""], "since": [1, 1], "found": {"find_kero_lamp": {"by": ZED, "day": 1}, "find_mile_post": {"by": "Jo", "day": 1}},
			"changes_on": 4, "trips": {ZED: {"carried": {"neon_star": 1}, "coming": {}}, "Jo": {"carried": {}, "coming": {}}}, "told": false,
			"remembers": {"rays": {"by": ZED, "item": "wireless", "day": 1}, "dots": {"by": "Jo", "item": "tomato_seeds", "day": 1}}},
		"taxi": {
			"out": {"by": ZED, "doing": "waiting", "at": 10.0, "until": 10.5, "warned": false, "riders": [ZED, "Jo"], "holds": {ZED: 10.4, "Sam": 10.3}},
			"home": {"by": "Jo", "doing": "going", "at": 11.0, "until": 11.2, "warned": true, "riders": ["Jo"], "holds": {}},
			"empty_until": 0.0,
		},
		"zones": {1: {"name": "Shop", "cells": {}, "by": ZED, "is_auto": false, "is_painted": false}},
		"floors": {Vector2i(6, 6): {"what": "floor", "drew": ZED, "built": ZED}},
		"walls": {Vector2i(7, 7): {"what": "wall", "drew": ZED, "built": "Jo"}},
		"no_parking": {12: ZED, 13: "Jo"},
		"regulars": {1001: {"topic": "rain", "day": 1, "kind": "car", "heard_by": ["Jo", ZED]}},
		"report": {"day": 1, "drew": {ZED: 2}, "built": {ZED: 1}, "praised": {ZED: 1}, "has_paid": [ZED], "passed_out": [ZED], "stored_for": [ZED], "staff_left": ["Kim"]},
	}


func test_every_field_moves(t):
	var state := state_with_zed()
	var before := places_of(state, ZED)
	t.ok(before.size() >= 30, "Zed's all over it to start with: %d" % before.size())
	People.rename(state, ZED, QUILL)
	t.eq(places_of(state, ZED), [], "nowhere left")
	var after := places_of(state, QUILL)
	after.sort()
	t.eq(after, moved(before, ZED, QUILL), "Quill everywhere Zed was")
	t.eq(state.people[QUILL].look.name, QUILL, "")
	t.eq([state.work[7].jobs[1].by, state.no_parking[13], state.walls[Vector2i(7, 7)].built], ["Jo", "Jo", "Jo"], "nobody else's")


func test_twice_does_nothing(t):
	var state := state_with_zed()
	People.rename(state, ZED, QUILL)
	var once := state.duplicate(true)
	People.rename(state, ZED, QUILL)
	t.ok(state == once, "the same again")
	People.rename(state, "Jo", QUILL)
	t.ok(state == once, "nor onto someone who's there")
	People.rename(state, "Nobody", "Ann")
	t.ok(state == once, "nor someone who isn't")


func test_key_order_is_kept(t):
	var state := state_with_zed()
	People.rename(state, ZED, QUILL)
	t.eq(state.people.keys(), ["Sam", QUILL, "Jo"], "")


func test_staff_with_the_same_name_is_left_alone(t):
	var state := state_with_zed()
	state.staff[ZED] = state.staff.Kim.duplicate()
	People.rename(state, ZED, QUILL)
	t.eq(state.prepping.get(ZED), {"id": 8, "dish": "garden_salad"}, "the staff member's prepping stays")
	t.eq(state.builds[14].served_by, ZED, "and what they served")
	t.ok(state.staff.has(ZED) and not state.staff.has(QUILL), "staff are never renamed")
	t.eq(state.people.keys(), ["Sam", QUILL, "Jo"], "the player is")
	t.eq([state.carrying.get(QUILL), state.work[7].jobs[0].by], [7, QUILL], "")


func test_every_pc_applies_it(t):
	var state := state_with_zed()
	Homestead.apply(state, {"do": "renamed", "from": ZED, "to": QUILL})
	t.eq(state.people.keys(), ["Sam", QUILL, "Jo"], "")


func test_the_name_back_there(t):
	var state := state_with_zed()
	t.eq(People.name_back(state, ZED, ZED), ZED, "the same name")
	t.eq(People.name_back(state, ZED, QUILL), QUILL, "a new one")
	t.eq(People.name_back(state, ZED, "jo"), "jo 2", "not another player's")
	t.eq(People.name_back(state, ZED, "Kim"), "Kim 2", "nor staff's")
	t.eq(People.name_back(state, ZED, "Lee"), "Lee", "the one asking for work is only there while they're waiting")
	t.eq(People.name_back(state, ZED, "Lee", "Lee"), "Lee 2", "")
	state.people["Sam 2"] = state.people.Sam.duplicate(true)
	t.eq(People.name_back(state, "Sam 2", "Sam"), "Sam 2", "Sam 2 while Sam's here")


# The whole-game sweep: everything that keeps a player's name, done the way the game does it.

# Where Zed stands for most of it, with everything within reach to build.
const HERE := Vector2(40.5, 8.5)
const ON_ROAD := Vector2(40.5, -3.95)
# Each field Zed's name should turn up in, in the save, once Zed's done everything.
const SAVED_FIELDS := [
	"people", "contacts", "phone/rang", "phone/swapped", "phone/callers", "work", "plans", "wanted", "roofs", "builds",
	"strings", "soil", "orders", "zones", "floors", "walls", "no_parking", "carrying", "heading", "prepping", "report/drew",
	"report/built", "report/has_paid", "report/passed_out",
]
# Gone as Zed goes: nothing's carried, headed for or being made ready by anyone who isn't here.
const GONE_WITH_THEM := ["carrying", "heading", "prepping"]

# The host's land, while the sweep goes on.
var _home: Homestead


# Zed asks, as Zed's PC would.
func _ask(action: String, args: Dictionary) -> String:
	_home._time += 1.0
	return _home.request(ZED, action, args)


# Zed's hotbar holds the tools everyone starts with, and these.
func _hold(goods: Dictionary) -> void:
	var bar := Bag.starting_bar()
	for item in goods:
		Bag.put(bar, item, goods[item])
	_home.set_person(ZED, {"bar": bar})


func _slot(item: String) -> int:
	var bar: Array = _home.state.people[ZED].bar
	for i in bar.size():
		if bar[i] != null and bar[i].item == item:
			return i
	return -1


# Zed stands right in front of it.
func _beside(id: int) -> void:
	var area := Plot.area(_home.state.builds[id])
	_home.stand(ZED, Vector2(area.get_center().x, area.end.y + 0.4))


# Zed puts it up, with just enough, and hammers it until it's done. Its id, or 0.
func _build(what: String, cell: Vector2i, turn := 0) -> int:
	_hold(Things.BUILDS[what].cost)
	_home.stand(ZED, HERE)
	if _ask("place", {"what": what, "cell": cell, "turn": turn}) != "":
		return 0
	var id: int = _home.state.next_id - 1
	_beside(id)
	for i in Things.BUILDS[what].hits:
		_ask("hammer", {"id": id})
	_home.stand(ZED, HERE)
	return id if _home.state.builds.get(id, {}).get("left", 1) == 0 else 0


# Someone else's, for Zed to use.
func _put(what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = _home.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0, "by": "Sam"}.merged(extra)
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	_home.change({"do": "build", "id": id, "build": build})
	return id


# Zed hits it until it's built, or it can't be.
func _raise(at: Vector2i) -> void:
	for i in 20:
		if _ask("build_piece", {"at": at}) != "" or not _home.state.plans.has(at):
			return


func _drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		_home.traffic.step(0.05)
		_home.kitchen.step(0.05)
		_home.staff.step(0.05)
		_home.rescue.step(0.05)
		_home.phone.step(0.05)


# Whether something's sitting down by the road for a chat.
func _sitting() -> Dictionary:
	for one in _home.traffic.shoppers:
		if one.doing == "sitting":
			return one
	return {}


# The fields of these that have name in them somewhere.
static func fields_with(value: Dictionary, name: String, fields: Array) -> Array:
	var found := places_of(value, name)
	return fields.filter(func(field): return found.any(func(path): return path.begins_with("/%s/" % field) or path.begins_with("/%s[" % field)))


func test_whole_game_sweep(t):
	var sam := hosting("Sam")
	var zed := joining("Zed")
	joining("Jo")
	_home = sam.world
	var w := _home
	# Room to work, with no tank in the way and nobody driving in unless they're asked.
	for cell in w.state.wild.keys():
		if Rect2i(30, 0, 32, 24).has_point(cell):
			w.change({"do": "wild", "cell": cell, "what": ""})
	for id in w.state.builds.keys():
		w.change({"do": "build", "id": id, "build": null})
	# Nor the old shack.
	for at in w.state.walls.keys() + w.state.floors.keys().map(func(cell): return Edges.of_cell(cell)):
		w.change({"do": "piece", "at": at, "piece": null})
	w.traffic._until_next = [1e9, 1e9]
	w.traffic._until_hungry = 1e9
	w.staff._until_applicant = 1e9
	w.phone.says_yes = 1.0
	w.change({"do": "money", "money": 5000})
	w.change({"do": "clock", "hour": 12.0})

	# Building.
	var bench := _build("workbench", Vector2i(35, 10))
	var crate := _build("crate", Vector2i(38, 11))
	var bed := _build("bed", Vector2i(43, 11))
	var seat := _build("bench", Vector2i(41, 3))
	_build("campfire", Vector2i(40, 5))
	var help := _build("help_wanted", Vector2i(37, 7))
	var road_sign := _build("sign", Vector2i(40, 1))
	t.ok([bench, crate, bed, seat, help, road_sign].all(func(id): return id > 0), "Zed builds: %s" % [[bench, crate, bed, seat, help, road_sign]])
	_hold({"wireless": 1})
	t.eq(_ask("set_down", {"slot": _slot("wireless"), "cell": Vector2i(42, 6), "turn": 0}), "", "sets down a radio")
	var radio: int = w.state.next_id - 1
	_beside(radio)
	t.eq(_ask("tune", {"id": radio, "is_on": true, "station": "jazz", "volume": 3}), "", "tunes it")
	w.stand(ZED, HERE)
	t.eq(_ask("takes", {"ids": [crate], "tag": "Food", "item": "", "is_on": true}), "", "says what the crate takes")
	var posts := []
	for at in [Vector2(34.5, 4.5), Vector2(37.5, 4.5)]:
		_hold(Things.BUILDS[Strings.POST].cost)
		t.eq(_ask("place", {"what": Strings.POST, "cell": Vector2i(at.floor()), "turn": 0, "at": at, "angle": 0}), "", "a post")
		posts.append(w.state.next_id - 1)
		_beside(posts.back())
		_ask("hammer", {"id": posts.back()})
		w.stand(ZED, HERE)
	_hold(Things.BUILDS.string_lights.cost)
	t.eq(_ask("hang", {"what": "string_lights", "from": posts[0], "to": posts[1]}), "", "hangs lights")
	t.eq(_ask("want", {"what": "crate", "cell": Vector2i(36, 8), "turn": 0}), "", "plans a crate")
	# A room of one tile, with a roof.
	var room := Vector2i(39, 14)
	var floor_at := Edges.of_cell(room)
	t.eq(_ask("plan", {"what": "timber_floor", "from": floor_at, "to": floor_at, "is_area": false}), "", "draws a floor")
	var sides := Plot.SIDES.map(func(side): return Edges.between(room, room + side))
	for side in sides:
		t.eq(_ask("plan", {"what": "timber_wall", "from": side, "to": side, "is_area": false}), "", "draws a wall")
	_hold({"planks": 40})
	w.stand(ZED, Vector2(room) + Vector2(0.5, 0.5))
	for at in [floor_at] + sides:
		_raise(at)
	t.ok(w.state.floors.has(room) and sides.all(func(side): return w.state.walls.has(side)), "builds the room")
	_hold({"planks": 40})
	t.eq(_ask("roof", {"at": room, "what": "gable", "of": "planks", "turn": 0}), "", "roofs it")
	w.stand(ZED, HERE)
	var more := [Edges.of_cell(Vector2i(41, 15)), Edges.of_cell(Vector2i(42, 15))]
	t.eq(_ask("plan", {"what": "timber_floor", "from": more[0], "to": more[1], "is_area": true}), "", "draws more")
	# Outside.
	w.stand(ZED, HERE)
	_hold({"hoe": 1, "radish_seeds": 1})
	t.eq(_ask("tend", {"cell": Vector2i(41, 9), "slot": _slot("hoe")}), "", "digs")
	t.eq(_ask("tend", {"cell": Vector2i(41, 9), "slot": _slot("radish_seeds")}), "", "plants")
	w.change({"do": "wild", "cell": Vector2i(39, 9), "what": "gum"})
	t.eq(_ask("swing", {"slot": _slot(Things.AXE), "cells": [Vector2i(39, 9)]}), "", "chops")
	t.eq(_ask("no_parking", {"from": 3, "to": 4, "is_on": true}), "", "no parking")
	t.eq(_ask("zone", {"do": "make", "id": 0, "name": ""}), "", "makes a zone")
	t.eq(_ask("order", {"from": "seeds", "goods": {"radish_seeds": 5}, "way": Pages.STANDARD}), "", "orders")
	# Resting.
	_beside(seat)
	t.eq(_ask("sit", {"id": seat, "place": 0}), "", "sits")
	t.eq(_ask("get_up", {}), "", "")
	_beside(bed)
	t.eq(_ask("lie_down", {"bed": bed}), "", "lies down")
	t.eq(_ask("get_up", {}), "", "")
	# A chat with someone resting: the road sign shows REST AREA by itself.
	w.change({"do": "clock", "hour": 21.0})
	w.traffic.add(true, "car").rests = true
	var resting := {}
	for i in 400:
		_drive(0.5)
		resting = _sitting()
		if not resting.is_empty():
			break
	t.ok(not resting.is_empty(), "someone sits down")
	if not resting.is_empty():
		w.stand(ZED, resting.at + Vector2(1.0, 0.5))
		t.eq(_ask("chat", {"id": resting.id}), "", "chats")
	# Knocked down, and looked after.
	w.stand(ZED, ON_ROAD)
	var car := w.traffic.add(true, "car")
	car.merge({"x": ON_ROAD.x + 0.5, "speed": 8.0}, true)
	t.eq(_ask("knocked", {"id": car.id}), "", "knocked down")
	_drive(Rescue.LONGEST + 0.5)
	t.ok(w.today.get("has_paid", []).has(ZED), "the ambulance came")
	w.stand(ZED, HERE)

	# The day ends, with Zed out on his feet, and another starts.
	w.end_day()
	w.change({"do": "day_started", "by": "Sam"})
	w.change({"do": "clock", "hour": 12.0})
	_hold({"planks": 20})
	w.stand(ZED, Vector2(41.5, 14.5))
	_raise(more[0])
	t.ok(w.today.get("built", {}).has(ZED), "builds today too")
	w.stand(ZED, HERE)
	# The phone: two numbers, a call back and someone to come and work.
	w.phone.add_contact(ZED, 1001, "car")
	w.phone.add_contact(ZED, 1002, "ute", false)
	t.eq(_ask("ring", {"id": 1001}), "", "rings someone")
	t.eq(_ask("offer_work", {"id": 1002}), "", "offers work")
	var app := {}
	for i in 600:
		_drive(0.5)
		app = w.state.get("applicant", {})
		if not app.is_empty():
			break
	t.ok(not app.is_empty(), "someone comes to the sign")
	if not app.is_empty():
		w.stand(ZED, w.traffic.shopper(app.id).at)
		t.eq(_ask("chat", {"id": app.id}), "", "chats with them")
		t.eq(_ask("hire", {"id": app.id}), "", "hires them")
	# Making, by hand and at the bench, and getting dinner ready.
	_hold({"wood": 20})
	t.eq(_ask("make", {"id": 0, "item": "sticks", "many": 3}), "", "makes by hand")
	_beside(bench)
	t.eq(_ask("make", {"id": bench, "item": "planks", "many": 3}), "", "makes at the bench")
	var table := _put("prep_table", Vector2i(47, 15))
	_put("fridge", Vector2i(47, 16))
	_hold({"lettuces": 4, "tomatoes": 4, "radishes": 4})
	w.stand(ZED, Vector2(48.0, 14.6))
	t.eq(_ask("prep", {"id": table, "dish": "garden_salad"}), "", "preps")
	w.stand(ZED, HERE)
	t.eq(_ask("heading", {"id": crate}), "", "heads for the crate")
	t.eq(_ask("carry", {"id": crate}), "", "picks it up")
	# Hands full, so what Zed's making by hand stays when he goes.
	var full := Bag.empty(Things.BAR)
	for i in full.size():
		full[i] = {"item": "bricks", "count": Things.STACK}
	var pack := Bag.empty(Carry.slots_of(w.state.people[ZED].back))
	for i in pack.size():
		pack[i] = {"item": "planks", "count": Things.STACK}
	w.set_person(ZED, {"bar": full, "pack": pack})
	sam.save()
	t.eq(fields_with(sam.saves()[0].state, ZED, SAVED_FIELDS), SAVED_FIELDS, "Zed's done everything")

	# Zed goes, and comes back as Quill.
	zed.leave()
	run(0.5)
	let_in(zed, QUILL)
	run(0.5)
	t.eq(zed.me, QUILL, "")
	sam.save()
	var save: Dictionary = sam.saves()[0]
	t.eq(places_of(save.state, ZED), [], "no Zed in the land")
	t.eq(places_of(save.today, ZED), [], "nor in today")
	t.eq(places_of([save.tokens, save.places], ZED), [], "nor in who's who and where")
	var kept := SAVED_FIELDS.filter(func(field): return not field in GONE_WITH_THEM)
	t.eq(fields_with(save.state, QUILL, kept), kept, "Quill instead")
	t.eq(places_of([w._spots, w._swung, w._came_late, w.crowd._players, w.rescue.calls, w.traffic.vehicles], ZED), [], "nor anywhere the host keeps")
	var walkers: Array = w.traffic.shoppers + w.staff.walkers
	t.eq(places_of(walkers, ZED) + places_of(walkers, Crowd.PLAYER + ZED), [], "nor with anyone walking about")
	t.ok(SESSION._is_usable(save), "it still opens")
	sam.leave()
	t.eq(sam.host({"name": "Sam"}, save, _port), OK, "")
	t.ok(sam.state.work.has(QUILL), "what Quill was making by hand is still there")
	t.ok(sam.state.work.get(bench, {}).get("jobs", []).any(func(job): return job.by == QUILL), "and at the bench")
