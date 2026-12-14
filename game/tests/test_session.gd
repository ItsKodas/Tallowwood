extends RefCounted

# Several PCs playing together, each a Session of its own, over a real connection on this one.

const SESSION := preload("res://net/session.gd")
const STEP := 0.05

static var FOLDER := "user://test_session_%d/" % OS.get_process_id()
static var _next_port := 27100 + OS.get_process_id() / 4 % 220 * 100

var _port := 0
var _sessions := []
var _seen := {}


func _init() -> void:
	_next_port += 1
	_port = _next_port


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for session in _sessions:
			session.leave()
			session.free()
		_remove(FOLDER)


static func _remove(folder: String) -> void:
	if DirAccess.dir_exists_absolute(folder):
		for inner in DirAccess.get_directories_at(folder):
			_remove(folder + inner + "/")
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


# As if on this person's own PC. The same owner again is the same PC.
func pc(owner: String) -> Node:
	var session := SESSION.new()
	session.folder = FOLDER + owner + "/"
	DirAccess.make_dir_recursive_absolute(session.folder)
	_sessions.append(session)
	var seen := {"why": [], "lost": 0, "answers": [], "traffic": 0, "places": {}, "was_on_purpose": null}
	_seen[session] = seen
	session.could_not_join.connect(func(why): seen.why.append(why))
	session.lost_host.connect(func(was_on_purpose):
		seen.lost += 1
		seen.was_on_purpose = was_on_purpose)
	session.player_moved.connect(func(player, place): seen.places[player] = place)
	session.answered.connect(func(_action, why): seen.answers.append(why))
	session.traffic_moved.connect(func(_traffic): seen.traffic += 1)
	return session


func run(seconds: float) -> void:
	for i in ceili(seconds / STEP):
		for session in _sessions:
			session.step(STEP)
		OS.delay_msec(2)


func hosting(owner := "Sam", save := {}) -> Node:
	var out := pc(owner)
	out.host({"name": owner}, save, _port)
	return out


func joining(owner: String, name := owner) -> Node:
	var out := pc(owner)
	out.join("127.0.0.1", {"name": name}, _port)
	run(1.0)
	return out


# Right next to it, with whatever's on this cell gone and this there instead.
func set_up(host: Node, cell: Vector2i, what: String) -> void:
	host.world.change({"do": "wild", "cell": cell, "what": what})


func test_someone_joins_midway_and_sees_the_same(t):
	var sam := hosting()
	set_up(sam, Vector2i(24, 3), "")
	sam.world._set_person("Sam", {"bar": [{"item": "wood", "count": 20}, null, null, null, null, null, null, null, null]})
	sam.move(Plot.START, 0.0, "", "")
	sam.ask("place", {"what": "crate", "cell": Vector2i(24, 3), "turn": 1})
	run(2.0)
	var jo := joining("Jo")
	t.eq([jo.me, jo.is_host()], ["Jo", false], "in")
	run(1.5)
	for session in [sam, jo]:
		session.state.hour = 0.0
	t.ok(jo.state == sam.state, "the same land, the same crate and the same people")
	t.eq(jo.people_here(), ["Sam", "Jo"], "")
	t.ok(_seen[jo].traffic > 3, "and the same traffic")


func test_a_friend_can_do_everything_the_host_can(t):
	var sam := hosting()
	var jo := joining("Jo")
	var spot: Vector2 = jo._places["Jo"].position
	var cell := Vector2i(spot.floor()) + Vector2i(0, 2)
	set_up(sam, cell, "wattle")
	jo.move(spot, 0.0, "axe", "axe")
	for i in Things.WILD.wattle.hits:
		run(0.5)
		jo.ask("swing", {"slot": 0, "cells": [cell]})
	run(0.6)
	t.ok(not sam.state.wild.has(cell) and not jo.state.wild.has(cell), "gone for both")
	t.eq([Bag.count(jo.my_bar(), "wood"), Bag.count(sam.state.people.Jo.bar, "wood")], [2, 2], "Jo has the wood")
	jo.ask("swing", {"slot": 0, "cells": [Vector2i(0, 33)]})
	jo.ask("place", {"what": "shelves", "cell": cell, "turn": 0})
	run(0.5)
	t.eq(_seen[jo].answers.back(), Homestead.NOT_ENOUGH, "and is told why not")


func test_leaving_and_coming_back(t):
	var sam := hosting()
	var jo := joining("Jo")
	sam.world._set_person("Jo", {"bar": [{"item": "stone", "count": 7}, null, null, null, null, null, null, null, null]})
	sam.state.hour = 21.0
	sam.ask("lie_down", {"bed": 0})
	run(0.3)
	t.eq(sam.state.day, 1, "Jo's still up")
	jo.leave()
	run(6.0)
	t.eq(sam.people_here(), ["Sam"], "Jo's gone")
	t.ok(sam.state.day >= 2, "so Sam's night goes by")
	var again := joining("Jo")
	t.eq([again.me, Bag.count(again.my_bar(), "stone")], ["Jo", 7], "with what Jo had")
	var other := joining("Another", "Jo")
	t.ok(other.me != "Jo" and other.me != "", "someone else called Jo is %s" % other.me)


func test_a_save_is_everyones(t):
	var sam := hosting()
	var jo := joining("Jo")
	sam.world._set_person("Jo", {"bar": [{"item": "wood", "count": 9}, null, null, null, null, null, null, null, null]})
	sam.world.change({"do": "money", "money": 123})
	sam.leave()
	run(1.0)
	t.eq([_seen[jo].lost, _seen[jo].was_on_purpose, jo.is_in()], [1, true, false], "Jo hears that Sam's gone")
	var saves: Array = sam.saves()
	t.eq([saves.size(), saves[0].state.money], [1, 123], "")
	t.eq(sam.host({"name": "Sam"}, saves[0], _port), OK, "")
	t.eq(sam.people_here(), ["Sam"], "Jo isn't here until Jo joins")
	jo.join("127.0.0.1", {"name": "Jo"}, _port)
	run(1.0)
	t.eq([jo.me, Bag.count(jo.my_bar(), "wood"), jo.state.money], ["Jo", 9, 123], "and has it all back")


func test_ten_is_the_most(t):
	hosting()
	for i in 9:
		joining("P%d" % i)
	t.eq(_sessions[0].people_here().size(), 10, "")
	t.eq(_sessions[0].people_here().map(func(name): return _sessions[0].state.people[name].look.color).size(), 10, "")
	var late := joining("Late")
	t.eq(_seen[late].why, [SESSION.FULL], "")


func test_an_older_version_is_told_so(t):
	hosting()
	var jo := pc("Jo")
	jo.version = "0"
	jo.join("127.0.0.1", {"name": "Jo"}, _port)
	run(1.0)
	t.eq(_seen[jo].why, [SESSION.OLD_VERSION], "")


func test_broken_saves_are_never_offered(t):
	var sam := hosting()
	sam.leave()
	var file := FileAccess.open(sam.folder + "land_5.save", FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	t.eq([sam.saves().size(), sam.skipped], [1, 1], "")


func test_everyone_sees_where_the_others_are(t):
	var sam := hosting()
	var jo := joining("Jo")
	var al := joining("Al")
	al.move(Vector2(12.5, 7.25), 1.5, "stone", "pickaxe")
	jo.move(Vector2(30.0, 3.0), -1.0, "", "")
	run(0.5)
	for session in [sam, jo]:
		t.eq(_seen[session].places["Al"], {"position": Vector2(12.5, 7.25), "facing": 1.5, "held": "stone", "work": "pickaxe"}, "")
	t.eq(_seen[al].places["Jo"], {"position": Vector2(30.0, 3.0), "facing": -1.0, "held": "", "work": ""}, "")
	t.eq(SESSION.places_from(PackedFloat32Array([7, 1, 1, 0, -1, 0]), ["Sam"]), {}, "nobody I haven't heard of")


func test_alone_needs_no_connection(t):
	t.expect_error("Couldn't create an ENet host")
	var other := hosting("Other")
	var sam := pc("Sam")
	t.ok(sam.host({"name": "Sam"}, {}, _port) != OK, "the port's taken")
	t.eq(sam.host({"name": "Sam"}, {}, _port, false), OK, "but that's nothing to someone alone")
	sam.state.hour = 10.0
	run(1.0)
	t.ok(sam.state.hour > 10.0 and sam.is_in() and not sam.is_open(), "the day goes on")
	t.ok(sam.open_up() != OK, "")
	other.leave()
	run(0.2)
	t.eq([sam.open_up(), sam.is_open()], [OK, true], "until there's room")
	var jo := joining("Jo")
	t.eq(jo.me, "Jo", "and then friends can join")


func test_a_broken_save_goes_back_to_this_morning(t):
	var sam := hosting()
	for i in 5:
		sam.world.change({"do": "money", "money": 100 * (i + 1)})
		sam.state.hour = Day.PASS_OUT
		run(0.1)
	var path: String = sam._save_path
	sam.leave()
	t.eq(DirAccess.get_files_at(sam.folder + SESSION.EARLIER).size(), SESSION.MORNINGS_KEPT, "the last few")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var saves: Array = sam.saves()
	t.eq([saves.size(), sam.skipped, saves[0].state.day, saves[0].state.money, saves[0].path], [1, 0, 6, 500, path], "")


func test_a_save_with_things_from_a_later_version_is_left_alone(t):
	var sam := hosting()
	sam.world._set_person("Sam", {"bar": [{"item": "pie", "count": 1}, null, null, null, null, null, null, null, null]})
	sam.leave()
	t.eq([sam.saves().size(), sam.skipped], [0, 1], "")
