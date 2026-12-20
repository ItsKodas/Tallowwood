extends RefCounted

# Several PCs playing together, each a Session of its own, over a real connection on this one. What test_session and
# test_rename share.

const SESSION := preload("res://net/session.gd")
const STEP := 0.05

static var FOLDER := "user://test_session_%d/" % OS.get_process_id()
# A block of a hundred ports each. tests/all.gd runs several at once and numbers each, and two worktrees' runs can go
# at once too, so its block comes from both its number and the run's.
static var _next_port := 27100 + (OS.get_process_id() / 4 if not OS.has_environment("TALLOWWOOD_TEST_RUN")
		else int(OS.get_environment("TALLOWWOOD_TEST_RUN")) / 4 + int(OS.get_environment("TALLOWWOOD_TEST_SHARD"))) % 220 * 100

var _port := 0
var _sessions := []
var _seen := {}
# Pretend Steam accounts, made when a test wants them.
var _net: Object = null
var _steam_apps := []


func _init() -> void:
	_next_port += 1
	_port = _next_port


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for session in _sessions:
			session.leave()
			session.free()
		for app in _steam_apps:
			app.free()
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


# Until the check comes true, or for at most so many real seconds: what friends say takes longer to get through on a
# busy PC.
func run_until(check: Callable, seconds := 5.0) -> void:
	var stop_at := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < stop_at:
		run(STEP)


# With the day started, as most tests want it going.
func hosting(owner := "Sam", save := {}) -> Node:
	var out := pc(owner)
	out.host({"name": owner}, save, _port)
	begin(out)
	return out


# As if someone had pressed Start day. Most tests aren't about the place's name, so it's left as it is.
func begin(host: Node) -> void:
	if host.state.get("awaits_start", false):
		host.world.change({"do": "day_started", "by": host.me})


# token is the character's, or "" for this PC's first.
func joining(owner: String, name := owner, token := "") -> Node:
	var out := pc(owner)
	let_in(out, name, token)
	return out


# With the key from whoever's hosting, as a join code has.
func let_in(friend: Node, name: String, token := "") -> void:
	rejoin(friend, {"name": name}, token)


# With a whole look.
func rejoin(friend: Node, look: Dictionary, token := "") -> void:
	friend.join("127.0.0.1", look, _port, Door.CODE, _sessions.filter(func(session): return session.is_host())[0]._door.key, token)
	run(1.0)


# As if on this person's PC, signed in to Steam as id.
func steam_pc(owner: String, id: int) -> Node:
	if _net == null:
		_net = preload("res://tests/fake_steam_net.gd").new()
	var app := SteamApp.new()
	app.start(_net.app(id))
	_steam_apps.append(app)
	var out := pc(owner)
	out.steam = app
	return out


# Hosting on Steam as 765, with 766 as a Steam friend.
func steam_hosting() -> Node:
	var out := steam_pc("Sam", 765)
	out.steam._api.relations = {766: SteamApp.FRIEND}
	out.host({"name": "Sam"}, {}, _port)
	begin(out)
	return out


func steam_join(friend: Node, host: Node, name: String) -> void:
	friend.join_steam(765, {"name": name}, host.party())
	run(1.0)


# Right next to it, with whatever's on this cell gone and this there instead.
func set_up(host: Node, cell: Vector2i, what: String) -> void:
	host.world.change({"do": "wild", "cell": cell, "what": what})
