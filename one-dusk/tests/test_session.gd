const SESSION := preload("res://net/session.gd")
const STEP := 0.05
const CREW := {"Sam": "cook", "Alex": "grower", "Jo": "yard_boss"}

# Each test run has its own folder and ports, so two runs on one PC don't trip over each other.
static var FOLDER := "user://test_session_%d/" % OS.get_process_id()
static var _next_port := 27100 + OS.get_process_id() / 4 % 220 * 100


# The internet between a player and the host: passes everything on, this many milliseconds later.
class SlowLine:
	var port := 0
	var msec := 0
	var _host_port := 0
	var _front := PacketPeerUDP.new()
	var _back := PacketPeerUDP.new()
	var _on_the_way := []

	func _init(listen_on: int, host_port: int, delay_msec: int) -> void:
		port = listen_on
		msec = delay_msec
		_host_port = host_port
		_front.bind(port, "127.0.0.1")
		_back.bind(0, "127.0.0.1")
		_back.set_dest_address("127.0.0.1", _host_port)

	func step() -> void:
		var now := Time.get_ticks_msec()
		for i in _front.get_available_packet_count():
			_on_the_way.append([now + msec, _back, _front.get_packet()])
			_front.set_dest_address("127.0.0.1", _front.get_packet_port())
		for i in _back.get_available_packet_count():
			_on_the_way.append([now + msec, _front, _back.get_packet()])
		while not _on_the_way.is_empty() and _on_the_way[0][0] <= now:
			var next: Array = _on_the_way.pop_front()
			next[1].put_packet(next[2])


var _port := 0
var _sessions := []
var _seen := {}
var _lines := []


func _init() -> void:
	_next_port += 1
	_port = _next_port

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for session in _sessions:
			session.leave()
			session.free()
		remove_folder(FOLDER)

static func remove_folder(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for inner in DirAccess.get_directories_at(folder):
		remove_folder(folder + inner + "/")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)

# A session as if on this person's own PC. Everything it signals ends up in _seen.
func pc(owner: String) -> Node:
	var session := SESSION.new()
	session.folder = FOLDER + owner + "/"
	_sessions.append(session)
	var seen := {"joined": [], "looks": [], "views": [], "events": [], "answers": [], "moves": [], "busy": [], "tickets": [], "conditions": [], "could_not_join": [], "lost_host": 0}
	_seen[session] = seen
	session.joined.connect(func(player, position, facing): seen.joined.append([player, position, facing]))
	session.looks_changed.connect(func(looks): seen.looks.append(looks))
	session.state_changed.connect(func(view): seen.views.append(view))
	session.event.connect(func(e): seen.events.append(e))
	session.answered.connect(func(ok, why): seen.answers.append([ok, why]))
	session.player_moved.connect(func(player, position, facing, busy, ticket):
		seen.moves.append([player, position, facing])
		seen.busy.append([player, busy])
		seen.tickets.append([player, ticket]))
	session.conditions_changed.connect(func(conditions): seen.conditions.append(conditions))
	session.could_not_join.connect(func(why): seen.could_not_join.append(why))
	session.lost_host.connect(func(): seen.lost_host += 1)
	return session

func run(seconds: float, sessions := _sessions) -> void:
	for i in ceili(seconds / STEP):
		for session in sessions:
			session.step(STEP)
		for line in _lines:
			line.step()
		OS.delay_msec(2)

# Slows down if it isn't quick, because ENet takes half a real second to send something lost again.
func wait_for(condition: Callable, sessions := _sessions) -> bool:
	for i in 200:
		if condition.call():
			return true
		run(STEP, sessions)
		if i > 20:
			OS.delay_msec(10)
	return false

func hosting(player := "Sam") -> Node:
	var host := pc(player)
	host.host({"name": player, "color": "red"}, _port)
	return host

func joining(player: String, owner := player) -> Node:
	var session := pc(owner)
	join_again(session, player)
	return session

func join_again(session: Node, player: String) -> void:
	session.join("127.0.0.1", {"name": player, "color": "blue"}, _port)
	wait_for(func(): return session.me != "" or not _seen[session].could_not_join.is_empty())

# Sam hosts. Alex and Jo have joined, and it's the prep of day 1.
func playing() -> Array:
	var all := [hosting(), joining("Alex"), joining("Jo")]
	all[0].start_evening(1, CREW)
	for session in all:
		session.ask("ready", {"phase": "pause"})
	wait_for(func(): return all.all(func(s): return not _seen[s].views.is_empty() and _seen[s].views.back().phase == "prep"))
	return all

func holding(host: Node, player: String) -> Variant:
	return host.world.state.players[player].holding

func pick(host: Node, session: Node) -> int:
	session.ask("pick", {"bed": "hill"})
	wait_for(func(): return holding(host, session.me) != null)
	return holding(host, session.me).id

# Someone with a changed game, who can send whatever they like.
func stranger() -> ENetMultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", _port)
	for i in 200:
		peer.poll()
		run(STEP)
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
	return peer

func send(peer: ENetMultiplayerPeer, bytes: PackedByteArray, times := 1) -> void:
	peer.set_target_peer(MultiplayerPeer.TARGET_PEER_SERVER)
	for i in times:
		peer.put_packet(bytes)

# Runs everyone and returns what the stranger was sent.
func listen(peer: ENetMultiplayerPeer, seconds := 0.5) -> Array:
	var heard := []
	for i in ceili(seconds / STEP):
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			break
		peer.poll()
		for j in peer.get_available_packet_count():
			var bytes := peer.get_packet()
			heard.append([Messages.kind_of(bytes, Messages.FROM_HOST), Messages.open(bytes, Messages.FROM_HOST)])
		run(STEP)
	return heard

# A host that says only what the test tells it to.
func fake_host() -> ENetConnection:
	var host := ENetConnection.new()
	host.create_host_bound("*", _port, 4, 2)
	return host

# True once someone has connected.
func serve(host: ENetConnection, seconds: float) -> bool:
	var connected := false
	for i in ceili(seconds / STEP):
		connected = host.service()[0] == ENetConnection.EVENT_CONNECT or connected
		run(STEP)
	return connected

func tell(host: ENetConnection, kind: String, body: Dictionary) -> void:
	host.broadcast(0, Messages.pack(kind, body), ENetPacketPeer.FLAG_RELIABLE)
	serve(host, 0.5)

# From inside this signal, the session does this. Returns what it had signalled by then.
func when(session: Node, signal_name: String, act: Callable) -> Array:
	var seen: Dictionary = _seen[session]
	var by_then := []
	session.connect(signal_name, func(..._args):
		if by_then.is_empty():
			by_then.append(str(seen))
			act.call())
	return by_then

func hello(session: Node, player: String, token: String) -> PackedByteArray:
	return Messages.pack("hello", {"version": session.version, "token": token, "look": {"name": player}})

func is_cut_off(peer: ENetMultiplayerPeer) -> bool:
	listen(peer, 1.0)
	return peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED


# The lobby.

func test_everyone_in_the_lobby_sees_everyone(t):
	var sam := hosting()
	t.eq(sam.me, "Sam", "the host plays too")
	var alex := joining("Alex")
	wait_for(func(): return alex.looks.size() == 2)
	t.eq(alex.looks.keys(), ["Sam", "Alex"], "names")
	t.eq(alex.looks, sam.looks, "same looks")
	t.eq(alex.looks.Alex, Looks.clean({"name": "Alex", "color": "blue"}), "a whole look")
	alex.change_look({"name": "Boss", "color": "green", "hat": "beanie", "gender": "female", "top": "hoodie"})
	wait_for(func(): return alex.looks.Alex.color == "green")
	t.eq(sam.looks.Alex, Looks.clean({"name": "Alex", "color": "green", "hat": "beanie", "gender": "female", "top": "hoodie"}), "changed, but the name stays")
	sam.change_look({"color": "pink"})
	wait_for(func(): return alex.looks.Sam.color == "pink")
	t.eq(alex.looks.Sam.color, "pink", "the host's look")
	alex.leave()
	wait_for(func(): return sam.looks.size() == 1)
	t.eq(sam.looks.keys(), ["Sam"], "gone")

func test_same_name_gets_a_number(t):
	hosting()
	var second := joining("Sam", "another Sam")
	t.eq(second.me, "Sam 2", "second")
	t.eq(joining("sam", "a third Sam").me, "sam 3", "third")
	t.eq(second.looks["Sam 2"].name, "Sam 2", "in the look too")

func test_people_in_the_lobby_see_each_other_walk(t):
	var sam := hosting()
	var alex := joining("Alex")
	sam.move(Vector2(4.0, 5.0), 1.5)
	alex.move(Vector2(9.0, 99.0), INF)
	wait_for(func(): return _seen[sam].moves.any(func(m): return m[1].x == 9.0) and _seen[alex].moves.any(func(m): return m[1].x == 4.0))
	t.eq(_seen[alex].moves.back(), ["Sam", Vector2(4.0, 5.0), 1.5], "Alex sees Sam")
	t.eq(_seen[sam].moves.back(), ["Alex", Vector2(9.0, 16.0), 0.0], "Sam sees Alex, kept on the map")
	t.ok(_seen[alex].moves.all(func(m): return m[0] != "Alex"), "never told about yourself")

func busy_seen(session: Node, player: String) -> Variant:
	var heard: Array = _seen[session].busy.filter(func(b): return b[0] == player)
	return null if heard.is_empty() else heard.back()[1]

func test_everyone_sees_what_everyone_is_busy_at(t):
	var all := [hosting(), joining("Alex"), joining("Jo")]
	all[0].move(Vector2(4.0, 5.0), 0.0, "plate")
	all[1].move(Vector2(9.0, 9.0), 0.0, "chop")
	all[2].move(Vector2(7.0, 9.0), 0.0)
	t.ok(wait_for(func(): return busy_seen(all[2], "Alex") == "chop" and busy_seen(all[2], "Sam") == "plate" and busy_seen(all[0], "Alex") == "chop"), "the host and the others")
	t.eq(busy_seen(all[0], "Jo"), "", "nothing")
	all[1].move(Vector2(9.0, 9.0), 0.0)
	t.ok(wait_for(func(): return busy_seen(all[2], "Alex") == "" and busy_seen(all[0], "Alex") == ""), "and when they stop")

# The host decides what can be said, whatever a player's copy sends.
func test_the_host_checks_what_people_are_busy_at(t):
	var all := [hosting(), joining("Alex"), joining("Jo")]
	all[1].move(Vector2(9.0, 9.0), 0.0, "chop")
	wait_for(func(): return busy_seen(all[2], "Alex") == "chop")
	for word in ["dancing", "CHOP", "x".repeat(30)]:
		all[1]._places["Alex"].busy = word
		_seen[all[0]].busy.clear()
		_seen[all[2]].busy.clear()
		run(0.5)
		t.eq(busy_seen(all[0], "Alex"), "", "the host hears '%s' as nothing" % word)
		t.eq(busy_seen(all[2], "Alex"), "", "and so does Jo")
	t.eq(all[0].looks.size(), 3, "Alex is still here")

func test_someone_who_drops_out_stops_being_busy(t):
	var all := playing()
	all[1].move(Vector2(6.0, 7.0), 1.0, "chop")
	wait_for(func(): return busy_seen(all[0], "Alex") == "chop")
	all[1].leave()
	wait_for(func(): return not all[0].world.state.players.Alex.connected, [all[0], all[2]])
	t.eq(all[0]._places.Alex.busy, "", "noted as nothing")
	var again := joining("Alex")
	_seen[all[2]].busy.clear()
	wait_for(func(): return busy_seen(all[2], "Alex") != null)
	t.eq(_seen[all[2]].busy.filter(func(b): return b[0] == "Alex" and b[1] != ""), [], "nor once they're back")
	t.eq(again.me, "Alex", "back")

func ticket_seen(session: Node, player: String) -> Variant:
	var heard: Array = _seen[session].tickets.filter(func(one): return one[0] == player)
	return null if heard.is_empty() else heard.back()[1]

func test_everyone_sees_whose_order_everyone_is_on(t):
	var all := [hosting(), joining("Alex"), joining("Jo")]
	all[0].move(Vector2(4.0, 5.0), 0.0, "plate", 3)
	all[1].move(Vector2(9.0, 9.0), 0.0, "", 7)
	all[2].move(Vector2(7.0, 9.0), 0.0)
	t.ok(wait_for(func(): return ticket_seen(all[2], "Alex") == 7 and ticket_seen(all[2], "Sam") == 3 and ticket_seen(all[0], "Alex") == 7), "the host and the others")
	t.eq(ticket_seen(all[0], "Jo"), 0, "nobody's")
	all[1].move(Vector2(9.0, 9.0), 0.0)
	t.ok(wait_for(func(): return ticket_seen(all[2], "Alex") == 0 and ticket_seen(all[0], "Alex") == 0), "and when it's done with")
	all[1]._places.Alex.ticket = -5
	_seen[all[0]].tickets.clear()
	run(0.5)
	t.eq(ticket_seen(all[0], "Alex"), 0, "nonsense is nobody's")

func test_someone_who_drops_out_lets_go_of_their_ticket(t):
	var all := playing()
	all[1].move(Vector2(6.0, 7.0), 1.0, "", 7)
	wait_for(func(): return ticket_seen(all[0], "Alex") == 7)
	all[1].leave()
	wait_for(func(): return not all[0].world.state.players.Alex.connected, [all[0], all[2]])
	t.eq(all[0]._places.Alex.ticket, 0, "noted as nobody's")

func test_a_lost_welcome_shows_no_ghosts(t):
	var host := fake_host()
	var alex := pc("Alex")
	alex.join("127.0.0.1", {"name": "Alex"}, _port)
	t.ok(serve(host, 1.0), "connected")
	var places := {"Sam": Vector3(1, 2, 0), "Alex": Vector3(3, 4, 0), "Jo": Vector3(5, 6, 0)}
	tell(host, "places", {"places": places, "busy": {"Sam": "chop"}, "tickets": {"Sam": 4}})
	t.eq(_seen[alex].moves, [], "before the welcome")
	tell(host, "welcome", {"player": "Alex", "position": Vector2(3, 4), "facing": 0.0})
	tell(host, "places", {"places": places, "busy": {"Sam": "chop"}, "tickets": {"Sam": 4}})
	t.eq(alex.me, "Alex", "welcome")
	t.eq(_seen[alex].moves, [], "before the looks")
	tell(host, "looks", {"looks": {"Sam": Looks.clean({"name": "Sam"}), "Alex": Looks.clean({"name": "Alex"})}})
	tell(host, "places", {"places": places, "busy": {"Sam": "chop"}, "tickets": {"Sam": 4}})
	t.eq(_seen[alex].moves, [["Sam", Vector2(1, 2), 0.0]], "not me, and not Jo, whose look isn't here yet")
	t.eq([_seen[alex].busy, _seen[alex].tickets], [[["Sam", "chop"]], [["Sam", 4]]], "and what Sam is busy at, and whose order")
	host.destroy()

func test_wrong_version_refused(t):
	hosting()
	var old := pc("Alex")
	old.version = "0.old"
	join_again(old, "Alex")
	t.eq(_seen[old].could_not_join, ["You've got an older version. Ask for the new zip."], "told why")
	t.eq(old.me, "", "not in")
	t.eq(_sessions[0].looks.size(), 1, "not in the lobby")

func test_a_very_different_version_is_told_too(t):
	hosting()
	var peer := stranger()
	send(peer, Messages.pack("hello", {"version": "99", "face": 4}))
	t.ok(listen(peer).has(["refused", {"why": "You've got an older version. Ask for the new zip."}]), "told why")

func test_unreachable_host_gives_up(t):
	var alex := pc("Alex")
	t.eq(alex.join("127.0.0.1", {"name": "Alex"}, _port), OK, "starts trying")
	run(10.1)
	t.eq(_seen[alex].could_not_join, ["Can't reach them."], "within 10 seconds, and only once")
	t.eq(_seen[alex].lost_host, 0, "never had a host")

func test_host_that_never_answers_gives_up(t):
	var silent := fake_host()
	var alex := pc("Alex")
	alex.join("127.0.0.1", {"name": "Alex"}, _port)
	t.ok(serve(silent, 10.1), "connected")
	t.eq(_seen[alex].could_not_join, ["Can't reach them."], "gave up")
	silent.destroy()

func test_a_full_crew_is_full(t):
	hosting()
	for player in ["Alex", "Jo", "Kit", "Robin", "Lee"]:
		joining(player)
	t.eq(_sessions[0].looks.size(), 6, "six is fine")
	var seventh := joining("Ash")
	t.eq(_seen[seventh].could_not_join, ["There's no room. Six is the most."], "seventh")

func test_the_same_pc_cannot_be_the_host_twice(t):
	hosting()
	var copy := joining("Alex", "Sam")
	t.eq(_seen[copy].could_not_join, ["This PC is already hosting."], "told why")
	t.eq(_sessions[0].looks.keys(), ["Sam"], "the host is untouched")

func test_only_the_host_starts_the_evening(t):
	var sam := hosting()
	var alex := joining("Alex")
	t.eq(alex.start_evening(1, {"Sam": "cook", "Alex": "fire"}), ERR_UNAUTHORIZED, "not the host")
	t.eq(sam.start_evening(1, {"Sam": "cook"}), ERR_INVALID_PARAMETER, "someone has no badge")
	t.eq(sam.start_evening(1, {"Sam": "cook", "Alex": "fire", "Jo": "grower"}), ERR_INVALID_PARAMETER, "a badge for nobody")
	t.eq(sam.start_evening(1, {"Sam": "cook", "Alex": 5}), ERR_INVALID_PARAMETER, "not a badge")
	t.eq(sam.start_evening(9, {"Sam": "cook", "Alex": "fire"}), ERR_INVALID_PARAMETER, "no such evening")
	t.eq(sam.world, null, "nothing started")
	t.eq(sam.start_evening(1, {"Sam": "cook", "Alex": "fire"}), OK, "started")
	t.eq(sam.start_evening(1, {"Sam": "cook", "Alex": "fire"}), ERR_ALREADY_IN_USE, "only once")
	t.eq(alex.world, null, "only the host runs a world")


# Playing.

func test_everyone_sees_the_same_evening(t):
	var all := playing()
	pick(all[0], all[1])
	run(0.5)
	all[0].set_process(false)
	for session in all:
		var view: Dictionary = _seen[session].views.back().duplicate(true)
		var real: Dictionary = all[0].world.view_for_players()
		for clock in ["clock", "now"]:
			view.erase(clock); real.erase(clock)
		t.eq(view, real, session.me)
		t.ok(not view.has("removed_job"), "only what players may see")

func test_views_come_five_times_a_second(t):
	var all := playing()
	_seen[all[1]].views.clear()
	run(4.0)
	var views: int = _seen[all[1]].views.size()
	t.ok(views >= 18 and views <= 22, "%d views in 4 s" % views)

func test_a_request_is_answered_after_everyone_sees_it(t):
	var all := playing()
	var alex: Node = all[1]
	var shown := []
	var seen: Dictionary = _seen[alex]
	alex.answered.connect(func(_ok, _why): shown.append(seen.views.back().players.Alex.holding))
	_seen[alex].answers.clear()
	var id := pick(all[0], alex)
	wait_for(func(): return not _seen[alex].answers.is_empty())
	t.eq(_seen[alex].answers, [[true, ""]], "answer")
	t.eq(shown, [{"what": "crate", "id": id}], "the view came first")
	_seen[alex].answers.clear()
	alex.ask("pick", {"bed": "hill"})
	wait_for(func(): return not _seen[alex].answers.is_empty())
	t.eq(_seen[alex].answers, [[false, "Your hands are full."]], "refusal")

func test_the_host_asks_the_same_way(t):
	var all := playing()
	_seen[all[0]].answers.clear()
	all[0].ask("pick", {"bed": "hill"})
	t.ok(holding(all[0], "Sam") != null, "no waiting for the network")
	run(STEP, [all[0]])
	t.eq(_seen[all[0]].answers, [[true, ""]], "answer")

func test_radio_news_is_private(t):
	var all := playing()
	for session in all:
		_seen[session].answers.clear()
	all[2].ask("answer_radio")
	wait_for(func(): return not _seen[all[2]].answers.is_empty())
	run(0.5)
	var news: String = all[0].world.state.forecast.radio
	t.eq(_seen[all[2]].answers, [[true, news]], "Jo hears it")
	for other in [all[0], all[1]]:
		t.eq(_seen[other].answers, [], other.me + " isn't told")
		t.ok(not str(_seen[other].views).contains(news), other.me + " can't find it in a view")
		t.ok(not str(_seen[other].events).contains(news), other.me + " can't find it in an event")

func test_events_reach_everyone(t):
	var all := playing()
	for session in all:
		session.ask("ready", {"phase": "prep"})
	all[1].ask("feed", {"pot": "sauce", "log": "dry_pine"})
	wait_for(func(): return all[0].world.state.phase == "dusk" and all[0].world.state.pots.sauce.fire.heat != "")
	all[0].world.tick(Tuning.EVERYDAY_LOG_SECONDS + 1.0)
	run(0.5)
	for session in all:
		t.ok(_seen[session].events.any(func(e): return e.type == "fire_out" and e.pot == "sauce"), session.me)
	t.eq(_seen[all[1]].events, _seen[all[0]].events, "the same for all")

# The last plate ends the day, and the view is sent first. So whoever ate it has already gone from the view.
func test_the_last_served_comes_after_the_day_has_ended(t):
	var all := playing()
	var world: World = all[0].world
	world.tick(Tuning.PREP_SECONDS + 1.0)
	world.request("Jo", "park", {"vehicle": world.state.yard.vehicles[0].id, "square": 1})
	world.state.yard.coming = []
	world.state.yard.diners = world.state.yard.diners.slice(0, 1)
	var diner: int = world.state.yard.diners[0].id
	world.request("Jo", "take_order", {"diner": diner})
	var plate := world.new_id()
	world.state.plates[plate] = {"id": plate, "dish": "parmy", "parts": ["chicken", "cheese"].map(Food.make) + [Food.make("tomato", "hill")], "splash": null, "by": ["Alex"], "where": "held:Alex"}
	world.state.players.Alex.holding = {"what": "plate", "id": plate}
	run(0.5)
	var shown := []
	var seen: Dictionary = _seen[all[2]]
	t.eq(seen.views.back().yard.diners.map(func(d): return d.id), [diner], "Jo can see them waiting")
	all[2].event.connect(func(e):
		if e.type == "served":
			shown.append([e.diner, seen.views.back()]))
	all[1].ask("serve", {"diner": diner})
	wait_for(func(): return not shown.is_empty())
	t.eq(shown.size(), 1, "served once")
	var view: Dictionary = shown[0][1]
	t.eq([shown[0][0], view.phase, view.yard.diners, view.yard.vehicles], [diner, "pause", [], []], "they've gone, and so has their ute")
	t.eq([view.tonight.plates.size(), view.last_night.plates.size()], [0, 1], "tonight is already last night")

func test_asking_for_nonsense_is_answered_without_sending_it(t):
	var all := playing()
	for session in all:
		_seen[session].answers.clear()
		session.ask("lay_fire", {"logs": [], "label": "x".repeat(5000)})
		session.ask("take", {"crate": session})
	run(0.5)
	for session in all:
		t.eq(_seen[session].answers, [[false, World.NONSENSE], [false, World.NONSENSE]], session.me)


# Dropping out and coming back.

func test_same_token_gets_old_character(t):
	var all := playing()
	var id := pick(all[0], all[1])
	all[1].move(Vector2(6.0, 7.0), 1.0)
	run(0.3)
	var again := joining("Somebody Else", "Alex")
	t.eq(again.me, "Alex", "old name")
	wait_for(func(): return not _seen[again].views.is_empty())
	t.eq(_seen[again].joined, [["Alex", Vector2(6.0, 7.0), 1.0]], "where they stood")
	t.eq(again.looks.Alex.color, "blue", "old look")
	var view: Dictionary = _seen[again].views.back()
	t.eq(view.players.Alex.badge, "grower", "old badge")
	t.eq(view.players.Alex.holding, {"what": "crate", "id": id}, "still carrying")
	t.eq(view.phase, "prep", "the real state")
	t.eq(view.players.size(), 3, "nobody extra")
	run(1.0)
	t.eq(_seen[all[1]].lost_host, 1, "the old connection is closed")
	t.ok(all[0].world.state.players.Alex.connected, "and closing it doesn't count as leaving")

func test_silent_player_puts_things_down(t):
	var all := playing()
	var id := pick(all[0], all[1])
	all[1].move(Vector2(6.0, 7.0), 1.0)
	run(0.5)
	var others := [all[0], all[2]]
	run(7.5, others)
	t.ok(holding(all[0], "Alex") != null, "a short hiccup is forgiven")
	run(0.7, others)
	t.eq(holding(all[0], "Alex"), null, "hands")
	t.eq(all[0].world.state.crates[id].where, "ground", "on the ground")
	t.eq(all[0].world.state.crates[id].position, Vector2(6.0, 7.0), "where they stood")
	t.eq(all[0].world.state.players.Alex.connected, false, "gone")
	wait_for(func(): return _seen[all[2]].views.back().crates[id].where == "ground", others)
	t.eq(_seen[all[2]].views.back().crates[id].position, Vector2(6.0, 7.0), "the others see it")
	var again := joining("Alex")
	t.eq(again.me, "Alex", "back in")
	t.ok(all[0].world.state.players.Alex.connected, "connected again")

func test_leaving_puts_things_down_at_once(t):
	var all := playing()
	var id := pick(all[0], all[1])
	all[1].leave()
	run(1.0)
	t.eq(all[0].world.state.crates[id].where, "ground", "on the ground")
	t.eq(all[0].world.state.players.Alex.connected, false, "gone")
	t.eq(_seen[all[1]].lost_host, 0, "leaving isn't losing the host")
	t.eq(all[1].me, "", "left")

func test_strangers_cannot_join_late(t):
	var all := playing()
	for player in ["Ash", "Alex"]:
		var late := joining(player, "late " + player)
		t.eq(_seen[late].could_not_join, ["They've already started. Ask them to add you next time."], player)
		t.eq(_seen[late].views, [], "sees nothing")
	t.eq(all[0].looks.size(), 3, "nobody added")

func test_losing_the_host(t):
	var all := playing()
	run(7.8, all.slice(1))
	t.eq(_seen[all[1]].lost_host, 0, "a short hiccup is forgiven")
	run(0.6, all.slice(1))
	t.eq(_seen[all[1]].lost_host, 1, "after 8 seconds")
	t.eq(_seen[all[2]].lost_host, 1, "for everyone")
	run(9.0, all.slice(1))
	t.eq(_seen[all[1]].lost_host, 1, "only once")
	t.eq(_seen[all[1]].could_not_join, [], "it had joined")

func test_the_host_leaving(t):
	var all := playing()
	all[0].leave()
	run(1.0)
	t.eq(_seen[all[1]].lost_host, 1, "told at once")
	t.eq(_seen[all[0]].lost_host, 0, "the host knows")

func test_a_frozen_host_window_drops_nobody(t):
	var all := playing()
	all[0].step(12.0)
	run(0.5)
	for player in CREW:
		t.ok(all[0].world.state.players[player].connected, player)

func test_the_news_can_be_heard_again_after_dropping_out(t):
	var all := playing()
	all[2].ask("answer_radio")
	run(0.1, [all[2], all[0]])
	all[2].set_process(false)
	t.ok(all[0].world.state.forecast.heard_by == "Jo", "Jo caught it")
	var again := joining("Jo")
	again.ask("answer_radio")
	wait_for(func(): return not _seen[again].answers.is_empty())
	t.eq(_seen[again].answers, [[true, all[0].world.state.forecast.radio]], "the news")


# Leaving, hosting and joining from inside a signal.

func test_leaving_from_any_signal_while_playing(t):
	for leaver in [0, 1]:
		for signal_name in ["looks_changed", "state_changed", "event", "answered", "player_moved", "conditions_changed"]:
			var all := playing()
			var session: Node = all[leaver]
			var note := "%s, %s" % [session.me, signal_name]
			var by_then := when(session, signal_name, session.leave)
			all[2].change_look({"color": "pink"})
			for i in 2:
				all[0].world.send_event("fire_out")
				session.ask("take", {"crate": -1})
			run(1.2)
			t.eq(by_then, [str(_seen[session])], note + ": nothing after leaving")
			t.eq([session.me, session.looks, session.world], ["", {}, null], note + ": left")
			t.eq(_seen[session].could_not_join, [], note + ": it had joined")
			if leaver == 1:
				t.eq(all[0].world.state.players.Alex.connected, false, note + ": the host knows")
			for other in all:
				other.leave()

func test_leaving_the_lobby_from_conditions_changed(t):
	for leaver in [0, 1]:
		var all := [hosting(), joining("Alex"), joining("Jo")]
		var session: Node = all[leaver]
		var note: String = session.me
		var by_then := when(session, "conditions_changed", session.leave)
		run(2.4)
		t.eq(by_then, [str(_seen[session])], note + ": nothing after leaving")
		t.eq([session.me, session.looks, session.conditions], ["", {}, {}], note + ": left")
		if leaver == 1:
			t.eq([all[0].conditions.Alex.here, all[0].conditions.Alex.drops], [false, 0], "the host knows, and it's no drop")
		for other in all:
			other.leave()

func test_hosting_again_from_conditions_changed_starts_afresh(t):
	var sam := hosting()
	joining("Alex")
	run(3.0)
	var port := _port
	when(sam, "conditions_changed", func(): sam.host({"name": "Kit"}, port + 50))
	run(1.2)
	_seen[sam].conditions.clear()
	run(1.2)
	t.eq(_seen[sam].conditions.map(func(c): return c.keys()), [["Kit"]], "only the new lobby")
	t.ok(sam.conditions.Kit.seconds <= 2, "counted from the start, not %d s" % sam.conditions.Kit.seconds)

func test_leaving_as_soon_as_you_are_in(t):
	var sam := pc("Sam")
	var by_then := when(sam, "joined", sam.leave)
	sam.host({"name": "Sam"}, _port)
	run(0.5)
	t.eq(by_then, [str(_seen[sam])], "host")
	t.eq(sam.me, "", "the host left")
	var kit := hosting("Kit")
	var alex := pc("Alex")
	by_then = when(alex, "joined", alex.leave)
	join_again(alex, "Alex")
	run(0.5)
	t.eq(by_then, [str(_seen[alex])], "player")
	t.eq(kit.looks.keys(), ["Kit"], "nobody else in the lobby")

func test_leaving_while_carrying_on(t):
	for signal_name in ["joined", "looks_changed"]:
		var all := playing()
		for session in all:
			session.leave()
		var sam := hosting()
		joining("Alex")
		var by_then := when(sam, signal_name, sam.leave)
		sam.carry_on(1, 1)
		run(0.5)
		t.eq(by_then, [str(_seen[sam])], signal_name + ": nothing after leaving")
		t.eq([sam.me, sam.world], ["", null], signal_name + ": left")

func test_playing_on_from_lost_host(t):
	for goes_quiet in [false, true]:
		var all := playing()
		var port := _port
		when(all[1], "lost_host", func(): all[1].host({"name": "Alex"}, port + 50))
		when(all[2], "lost_host", func(): all[2].join("127.0.0.1", {"name": "Jo"}, port + 50))
		if goes_quiet:
			run(8.5, all.slice(1))
		else:
			all[0].leave()
		wait_for(func(): return all[1].looks.size() == 2, all.slice(1))
		t.eq(all[1].looks.keys(), ["Alex", "Jo"], "a new lobby, quiet: %s" % goes_quiet)
		t.eq(all[2].me, "Jo", "joined it")
		for session in all:
			t.eq(_seen[session].could_not_join, [], "nobody was turned away")
			session.leave()

func test_trying_again_from_could_not_join(t):
	hosting()
	var port := _port
	var alex := pc("Alex")
	var right_version: String = alex.version
	alex.version = "0.old"
	when(alex, "could_not_join", func():
		alex.version = right_version
		alex.join("127.0.0.1", {"name": "Alex"}, port))
	join_again(alex, "Alex")
	wait_for(func(): return alex.me != "")
	t.eq(alex.me, "Alex", "joined the second time")
	var jo := pc("Jo")
	when(jo, "could_not_join", func(): jo.host({"name": "Jo"}, port + 50))
	jo.join("127.0.0.1", {"name": "Jo"}, port + 50)
	run(10.5)
	t.eq([jo.me, jo.is_host()], ["Jo", true], "hosts instead")
	t.eq(_seen[jo].could_not_join.size(), 1, "told once")


# Windows refuses to send at all while a VPN or Wi-Fi reconnects. Nothing can ever be sent to 240.0.0.1,
# so having it as a peer makes sending fail again and again.
func test_failed_sends_do_not_end_the_evening(t):
	var sam := hosting()
	sam._link._enet.connect_to_host("240.0.0.1", 5)
	var alex := joining("Alex")
	t.eq(alex.me, "Alex", "can still join")
	sam.start_evening(1, {"Sam": "cook", "Alex": "grower"})
	run(3.0)
	t.ok(_seen[alex].views.size() > 10, "still gets views")
	t.eq(_seen[alex].lost_host, 0, "still connected")


# Changed games.

func test_nobody_can_act_for_someone_else(t):
	var all := playing()
	for player_key in ["player", "name", "who"]:
		var body := {"action": "pick", "args": {"bed": "creek", player_key: "Jo"}, player_key: "Jo"}
		all[1]._link.send([Link.HOST], "request", body)
	run(0.5)
	t.eq(holding(all[0], "Jo"), null, "Jo did nothing")
	t.ok(holding(all[0], "Alex") != null, "Alex did")

func test_broken_messages_get_you_cut_off(t):
	var all := playing()
	var hello_kind := Messages.KINDS.keys().find("hello")
	var typed: Dictionary[int, int] = {1: 2}
	var big := PackedByteArray([hello_kind])
	big.resize(2000)
	var bad := {
		"oversized": big,
		"unknown": PackedByteArray([200, 1, 2, 3]),
		"garbage": PackedByteArray([hello_kind, 28, 0, 0, 0, 200, 0, 0, 0, 9]),
		"wrong types": PackedByteArray([hello_kind]) + var_to_bytes({"version": 5}),
		"typed": PackedByteArray([hello_kind]) + var_to_bytes(typed),
		"bad token": Messages.pack("hello", {"version": all[0].version, "token": "Sam", "look": {}}),
		"only the host sends views": Messages.pack("view", {"view": {"money": 999}}),
	}
	t.expect_error("decode")
	t.expect_error("len")
	for note in bad:
		var peer := stranger()
		send(peer, bad[note])
		t.ok(is_cut_off(peer), note)
	t.eq(all[0].looks.size(), 3, "nobody joined")
	for session in all:
		t.eq(_seen[session].lost_host, 0, session.me + " plays on")
	_seen[all[1]].answers.clear()
	pick(all[0], all[1])
	t.ok(holding(all[0], "Alex") != null, "the host still works")

func test_strangers_get_nothing_and_are_cut_off(t):
	var all := playing()
	var peer := stranger()
	send(peer, Messages.pack("request", {"action": "pick", "args": {"bed": "hill"}}))
	send(peer, Messages.pack("look", {"look": {"name": "Sam"}}))
	send(peer, Messages.pack("place", {"position": Vector2.ONE, "facing": 0.0, "busy": "", "ticket": 0}))
	var heard := listen(peer, 4.0)
	t.ok(heard.all(func(m): return m[0] == "here"), "only heartbeats: %s" % [heard.map(func(m): return m[0])])
	t.eq(all[0].world.state.beds.hill.crates, Tuning.HILL_BED_CRATES, "nothing picked")
	listen(peer, 2.0)
	t.ok(is_cut_off(peer), "cut off for never saying who they are")

func test_requests_are_limited(t):
	var all := playing()
	_seen[all[1]].answers.clear()
	run(1.1)
	for i in 60:
		all[1].ask("take", {"crate": -1})
	run(0.6)
	var heard: Array = _seen[all[1]].answers.filter(func(a): return a[1] == "There's none of that one left.")
	var limited: Array = _seen[all[1]].answers.filter(func(a): return a[1] == "Hang on, one thing at a time.")
	t.ok(heard.size() >= 10 and heard.size() <= 20, "%d got through" % heard.size())
	t.eq(heard.size() + limited.size(), 60, "every one is answered")
	_seen[all[2]].answers.clear()
	all[2].ask("take", {"crate": -1})
	wait_for(func(): return not _seen[all[2]].answers.is_empty())
	t.eq(_seen[all[2]].answers, [[false, "There's none of that one left."]], "others aren't held up")

func test_a_flood_gets_you_cut_off(t):
	var all := playing()
	var peer := stranger()
	send(peer, Messages.pack("here", {}), 1000)
	t.ok(is_cut_off(peer), "cut off")
	t.eq(_seen[all[1]].lost_host, 0, "the others play on")

func test_tokens_are_never_sent(t):
	var sam := hosting()
	var tokens := [Saves.token(FOLDER + "Sam/"), Saves.token(FOLDER + "Alex/")]
	joining("Alex")
	var peer := stranger()
	send(peer, hello(sam, "Jo", "0123456789abcdef0123456789abcdef"))
	var heard := listen(peer)
	sam.start_evening(1, CREW)
	heard += listen(peer)
	t.ok(heard.any(func(m): return m[0] == "looks") and heard.any(func(m): return m[0] == "view"), "heard plenty")
	for token in tokens + ["0123456789abcdef0123456789abcdef"]:
		t.ok(not str(heard).contains(token), "no token")


# How the connections are going.

func test_everyone_sees_the_same_conditions(t):
	var sam := hosting()
	var line := SlowLine.new(_port + 50, _port, 60)
	_lines.append(line)
	var alex := pc("Alex")
	alex.join("127.0.0.1", {"name": "Alex"}, line.port)
	var jo := joining("Jo")
	wait_for(func(): return alex.me != "")
	run(6.0)
	t.eq(sam.conditions.keys(), ["Sam", "Jo", "Alex"], "everyone")
	t.ok(sam.conditions.Alex.delay >= 115 and sam.conditions.Alex.delay < 220, "there and back, not %d ms" % sam.conditions.Alex.delay)
	t.ok(sam.conditions.Jo.delay < 60, "a quick one isn't slowed by the others, not %d ms" % sam.conditions.Jo.delay)
	t.eq(sam.conditions.Sam.delay, 0, "the host")
	for session in [alex, jo]:
		wait_for(func(): return session.conditions == sam.conditions)
		t.eq(session.conditions, sam.conditions, session.me + " sees the same")

func test_the_first_delay_shown_is_already_right(t):
	var sam := hosting()
	var alex := joining("Alex")
	var heard := []
	alex.conditions_changed.connect(func(conditions): heard.append(conditions.Alex.delay))
	wait_for(func(): return heard.any(func(delay): return delay != Attendance.NOT_MEASURED))
	var first: int = heard.filter(func(delay): return delay != Attendance.NOT_MEASURED)[0]
	t.ok(first < 60, "not %d ms" % first)
	t.eq(sam.conditions.Alex.delay, first, "the host's too")

func test_odd_replies_about_delay_are_ignored(t):
	var sam := hosting()
	var alex := joining("Alex")
	run(5.0)
	for at in [Time.get_ticks_msec() + 99999, -99999999]:
		alex._link.send([Link.HOST], "heard", {"at": at, "fps": 60})
	run(1.1)
	t.ok(sam.conditions.Alex.delay >= 0 and sam.conditions.Alex.delay < 60, "not %d ms" % sam.conditions.Alex.delay)

func test_frame_rates_reach_the_host(t):
	var sam := hosting()
	var jo := joining("Jo")
	jo._link.send([Link.HOST], "heard", {"at": Time.get_ticks_msec(), "fps": 37})
	var heard := []
	sam.conditions_changed.connect(func(conditions): heard.append(conditions.Jo.fps))
	wait_for(func(): return 37 in heard)
	t.ok(37 in heard, "Jo's: %s" % [heard])

func test_conditions_come_once_a_second(t):
	hosting()
	var alex := joining("Alex")
	var heard := []
	alex.conditions_changed.connect(func(conditions): heard.append(conditions))
	run(5.0)
	t.ok(heard.size() >= 4 and heard.size() <= 6, "%d in 5 s" % heard.size())
	alex.leave()
	t.eq(alex.conditions, {}, "none after leaving")

func test_someone_who_drops_out_of_the_lobby_gets_their_old_place_back(t):
	var sam := hosting()
	var alex := joining("Sam", "Alex")
	alex.move(Vector2(6.0, 7.0), 1.0)
	run(0.3)
	run(8.2, [sam])
	run(1.0, [sam])
	t.eq(sam.looks.keys(), ["Sam"], "dropped")
	t.eq([sam.conditions["Sam 2"].here, sam.conditions["Sam 2"].drops], [false, 1], "noted")
	join_again(alex, "Sam")
	run(1.1)
	t.eq(_seen[alex].joined.back(), ["Sam 2", Vector2(6.0, 7.0), 1.0], "old name and place")
	t.eq([sam.conditions["Sam 2"].here, sam.conditions["Sam 2"].drops], [true, 1], "back")

func test_coming_back_before_the_host_notices_counts_as_a_drop(t):
	var sam := hosting()
	var alex := joining("Alex")
	alex.move(Vector2(6.0, 7.0), 1.0)
	run(0.3)
	var again := joining("Alex", "Alex")
	run(1.1)
	t.eq(_seen[again].joined, [["Alex", Vector2(6.0, 7.0), 1.0]], "old place")
	t.eq(sam.conditions.Alex.drops, 1, "dropped once")

func test_leaving_on_purpose_is_not_a_drop(t):
	var sam := hosting()
	var alex := joining("Alex")
	alex.leave()
	wait_for(func(): return sam.looks.size() == 1)
	run(1.1)
	t.eq([sam.conditions.Alex.here, sam.conditions.Alex.drops], [false, 0], "just left")

func test_drops_are_counted_while_playing_too(t):
	var all := playing()
	run(9.2, [all[0], all[2]])
	t.eq([all[0].conditions.Alex.here, all[0].conditions.Alex.drops], [false, 1], "dropped")
	joining("Alex")
	run(1.1)
	t.eq([all[0].conditions.Alex.here, all[0].conditions.Alex.drops], [true, 1], "back")
	joining("Alex")
	run(1.1)
	t.eq([all[0].conditions.Alex.here, all[0].conditions.Alex.drops], [true, 2], "back before the host noticed")


# Saving.

func test_saved_day_loads(t):
	var all := playing()
	all[0].world.tick(Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS)
	run(0.2)
	var day_two: Dictionary = all[0].world.snapshot()
	t.eq([day_two.day, day_two.phase], [2, "pause"], "day 2 is about to start")
	for session in all:
		session.ask("ready", {"phase": "pause"})
	wait_for(func(): return all[0].world.state.phase == "prep")
	var jo_wears: Dictionary = all[0].looks.Jo
	for session in all:
		session.leave()

	var sam := hosting()
	var days: Array = sam.saved_days()
	t.eq(days.map(func(d): return [d.evening, d.day, d.over, d.players]), [[1, 2, false, CREW.keys()], [1, 1, false, CREW.keys()]], "latest first")
	var jo := joining("Josephine", "Jo")
	t.eq(jo.me, "Josephine", "just someone in the lobby")
	var ash := joining("Ash")
	t.eq(sam.carry_on(1, 2), OK, "carry on")
	var expected := day_two.duplicate(true)
	expected.players.Alex.connected = false
	t.eq(sam.world.snapshot(), expected, "the same as the start of that day")
	wait_for(func(): return jo.me == "Jo" and _seen[ash].could_not_join.size() + _seen[ash].lost_host > 0)
	t.eq(jo.me, "Jo", "old name")
	t.eq(jo.looks.Jo, jo_wears, "old look")
	t.eq(_seen[jo].views.back().players.Jo.badge, "yard_boss", "old badge")
	t.eq(ash.me, "", "not in this evening")
	var alex := joining("Alex")
	t.eq(alex.me, "Alex", "the last one comes back")
	t.ok(sam.world.state.players.Alex.connected, "connected")

func test_a_save_that_cannot_be_used(t):
	var sam := hosting()
	t.eq(sam.saved_days(), [], "none yet")
	t.eq(sam.carry_on(1, 1), ERR_FILE_NOT_FOUND, "no such day")
	sam.start_evening(1, {"Sam": "cook"})
	t.eq(sam.saved_days().size(), 1, "saved before day 1")
	t.eq(sam.carry_on(1, 1), ERR_ALREADY_IN_USE, "already playing")
	sam.leave()
	sam.version = "a newer one"
	sam.host({"name": "Sam"}, _port)
	t.eq(sam.saved_days(), [], "from another version")
	t.eq(sam.carry_on(1, 1), ERR_FILE_NOT_FOUND, "not loaded either")

# Same build number, but from before each pot had its own fire.
func test_a_save_without_both_pots_is_not_offered(t):
	var sam := hosting()
	sam.start_evening(1, {"Sam": "cook"})
	sam.leave()
	var path := FOLDER + "Sam/evening_1_day_1.save"
	var save := Saves.read(path)
	save.state.pot = save.state.pots.sauce
	save.state.erase("pots")
	t.eq(Saves.write(path, save), OK, "written")
	sam.host({"name": "Sam"}, _port)
	t.eq(sam.saved_days(), [], "not offered")
	t.eq(sam.carry_on(1, 1), ERR_FILE_NOT_FOUND, "not loaded either")
	t.eq([sam.world, sam.me, sam.looks.keys()], [null, "Sam", ["Sam"]], "still in the lobby")
	t.eq(sam.start_evening(1, {"Sam": "cook"}), OK, "a fresh evening still starts")

func test_a_broken_save_is_refused_and_hides_nothing(t):
	var sam := hosting()
	sam.start_evening(1, {"Sam": "cook"})
	sam.leave()
	var good := Saves.read(FOLDER + "Sam/evening_1_day_1.save")
	var changes := {
		"no fire in a pot": func(s): s.state.pots.meat.fire.clear(), "no bell": func(s): s.state.yard.erase("bell"),
		"no hands": func(s): s.state.players.Sam.erase("holding"), "pots in a list": func(s): s.state.pots = [1, 2],
		"a state that's text": func(s): s.state = "x", "saved at no time": func(s): s.saved_at = "x", "a version that's a number": func(s): s.version = 9,
		"a list of looks": func(s): s.looks = ["Sam"], "nobody's look": func(s): s.looks = {}, "a look that's text": func(s): s.looks.Sam = "red",
		"half a look": func(s): s.looks.Sam.erase("hat"), "someone else's look": func(s): s.looks = {"Alex": s.looks.Sam},
		"a list of tokens": func(s): s.tokens = [s.tokens.Sam], "nobody's token": func(s): s.tokens = {}, "a token that's a number": func(s): s.tokens.Sam = 5,
		"another day": func(s): s.state.day = 3,
	}
	for part in good:
		changes["no " + part] = func(s): s.erase(part)
	for what in changes:
		var bad := good.duplicate(true)
		bad.state.day = 2
		changes[what].call(bad)
		Saves.write(FOLDER + "Sam/evening_1_day_2.save", bad)
		sam.host({"name": "Sam"}, _port)
		t.eq(sam.saved_days().map(func(d): return d.day), [1], what + ": only the good one is offered")
		t.eq(sam.carry_on(1, 2), ERR_FILE_NOT_FOUND, what + ": not loaded")
		t.eq([sam.world, sam.me, sam.looks.keys(), sam._tokens.size()], [null, "Sam", ["Sam"], 1], what + ": still in the lobby")
		t.eq(sam.carry_on(1, 1), OK, what + ": the good one still loads")
		t.eq([sam.world != null, sam.me], [true, "Sam"], what + ": and plays")
		sam.leave()

# Whatever bots get up to, with every crew. Anyone may drop out at any moment.
func test_every_day_bots_play_can_be_carried_on(t):
	var sam := pc("Sam")
	for evening in [1, 2]:
		for players in Tuning.BADGES_BY_CREW:
			var crew: Array = BotEvening.NAMES.slice(0, players)
			var mornings := {}
			var looks := [0]
			var refused := []
			BotEvening.play(evening, players, Callable(), func(world):
				var state: Dictionary = world.state
				if state.phase == "pause" and not mornings.has(state.day):
					mornings[state.day] = world.snapshot()
				looks[0] += 1
				if looks[0] % 50 != 0:
					return
				var dropped := World.new()
				dropped.state = bytes_to_var(var_to_bytes(state))
				var someone: String = crew[looks[0] / 50 % players]
				dropped.put_down(someone, Vector2(3.5, 7.0)); dropped.set_connected(someone, false)
				for each in [state, dropped.state]:
					if not World.can_load(each):
						refused.append([state.day, state.phase, state.clock]))
			t.eq(refused, [], "evening %d, %d players" % [evening, players])
			for day in mornings:
				var save := {"version": sam.version, "saved_at": 5.0, "state": mornings[day], "looks": {}, "tokens": {}, "log": ""}
				for player in crew:
					save.looks[player] = Looks.clean({"name": player})
					save.tokens[player] = Saves.token(FOLDER + player + "/")
				Saves.write(FOLDER + "Sam/evening_%d_day_%d.save" % [evening, day], save)
			sam.host({"name": "Sam"}, _port)
			t.eq(sam.saved_days().filter(func(d): return d.evening == evening).size(), mornings.size(), "evening %d, %d players: all offered" % [evening, players])
			for day in mornings:
				sam.host({"name": "Sam"}, _port)
				t.eq(sam.carry_on(evening, day), OK, "evening %d day %d, %d players" % [evening, day, players])
				t.eq([sam.me, sam.world.state.day, sam.world.state.players.size()], ["Sam", day, players], "playing")
			sam.leave()

func test_only_someone_from_that_evening_can_carry_it_on(t):
	var sam := hosting()
	sam.start_evening(1, {"Sam": "cook"})
	sam.leave()
	DirAccess.remove_absolute(FOLDER + "Sam/" + Saves.TOKEN_FILE)
	sam.host({"name": "Sam"}, _port)
	t.eq(sam.carry_on(1, 1), ERR_UNAUTHORIZED, "not one of them")
	t.eq(sam.world, null, "nothing started")

func test_a_failed_save_is_tried_again(t):
	var sam := hosting()
	sam.start_evening(1, {"Sam": "cook"})
	sam.world.tick(0.1)
	sam.ask("ready", {"phase": "pause"})
	sam.world.tick(Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS)
	run(0.1)
	t.eq(sam.saved_days().map(func(d): return d.day), [2, 1], "the first time through")
	sam.leave()

	sam.host({"name": "Sam"}, _port)
	sam.start_evening(1, {"Sam": "fire"})
	sam.ask("ready", {"phase": "pause"})
	sam.world.tick(Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS)
	var start_of_day: Dictionary = sam.world.snapshot()
	var blocked := FOLDER + "Sam/evening_1_day_2.save.new"
	DirAccess.make_dir_absolute(blocked)
	run(0.1)
	t.eq(sam.saved_days().map(func(d): return d.day), [1], "the first time's day 2 isn't offered as this one")
	sam.ask("set_board", {"dishes": ["parmy", "salad"]})
	sam.ask("ready", {"phase": "pause"})
	run(1.0)
	t.eq(sam.world.state.phase, "prep", "the evening goes on")
	DirAccess.remove_absolute(blocked)
	run(6.0)
	t.eq(sam.saved_days().map(func(d): return d.day), [2, 1], "saved in the end")
	sam.leave()
	sam.host({"name": "Sam"}, _port)
	t.eq(sam.carry_on(1, 2), OK, "carry on")
	t.eq(sam.world.snapshot(), start_of_day, "from the start of that day")

func test_leaving_tries_a_failed_save_once_more(t):
	var blocked := FOLDER + "Sam/evening_1_day_2.save.new"
	for is_still_blocked in [true, false]:
		var sam := hosting()
		sam.start_evening(1, {"Sam": "cook"})
		sam.ask("ready", {"phase": "pause"})
		sam.world.tick(Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS)
		var start_of_day: Dictionary = sam.world.snapshot()
		DirAccess.make_dir_absolute(blocked)
		run(0.1)
		t.eq(sam.saved_days().map(func(d): return d.day), [1], "couldn't save day 2")
		if not is_still_blocked:
			DirAccess.remove_absolute(blocked)
		sam.leave()
		t.eq([sam.me, sam.world], ["", null], "left either way")
		sam.host({"name": "Sam"}, _port)
		if is_still_blocked:
			t.eq(sam.saved_days().map(func(d): return d.day), [1], "still couldn't")
			DirAccess.remove_absolute(blocked)
		else:
			t.eq(sam.carry_on(1, 2), OK, "saved on the way out")
			t.eq(sam.world.snapshot(), start_of_day, "from the start of that day")
		sam.leave()


# Testing help stays off.

func test_no_delay_or_extra_speed_in_normal_play(t):
	var session := pc("Sam")
	t.eq(session.test_delay, 0.0, "delay")
	t.eq(session.test_speed, 1.0, "speed")
	t.eq(session.folder, FOLDER + "Sam/", "only the tests use their own folder")
	var normal := SESSION.new()
	t.eq(normal.folder, "user://", "folder")
	normal.free()
