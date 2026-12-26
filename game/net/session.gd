extends Node

# Playing together. One PC hosts and runs the only Homestead. Everyone else asks for things, and gets the whole land once
# and then every change to it. Registered as the autoload Session. Each player is known by the name they were given on
# joining, and anyone can join or leave at any time.

# I'm in, and state is ready.
signal joined(position: Vector2, facing: float)
# state already has it. See Homestead.apply.
signal changed(change: Dictionary)
# Why something I asked for wasn't done, or "".
signal answered(action: String, why: String)
signal player_moved(player: String, place: Dictionary)
signal traffic_moved(traffic: Dictionary)
signal could_not_join(why: String)
# was_on_purpose is true if the host closed the game, and false if the connection went.
signal lost_host(was_on_purpose: bool)
# The host's only: false while saving isn't working.
signal keeping_changed(is_kept: bool)
# is_invite_only has changed.
signal invite_only_changed

const PORT := 24680
const MOST_PLAYERS := 10
const JOIN_SECONDS := 10.0
# Once the host's answered, a big land can take a while to come down a slow line. If the host goes, the link notices:
# while the land comes, the places and traffic sent to everyone let in keep it from going quiet.
const WELCOME_SECONDS := 60.0
const STRANGER_SECONDS := 5.0
const PLACE_SECONDS := 1.0 / 15.0
const PLACE_NUMBERS := 6
const PING_SECONDS := 2.0
const LATENCIES_SECONDS := 1.0
const DOINGS_SECONDS := 1.0
# What's shown is the middle one of this many, so one hiccup never makes someone look slow.
const PINGS_KEPT := 5
# After a step this long the host itself was held up, so the pings that were out say nothing about anyone's line.
const HELD_UP_SECONDS := 0.5
# How long someone kicked stays connected, so they're told before they're cut off.
const KICKED_SECONDS := 2.0
const TRAFFIC_SECONDS := 0.1
const SAVE_SECONDS := 120.0
const SAVE_AGAIN_SECONDS := 10.0
const STRUGGLING_SECONDS := 3.0
const MOST_CHANGES_AT_ONCE := 100
# Goes up whenever an older save can't be read any more.
# 2 has buildings in it. Both open here, but a game from before buildings must never open a 2.
# 3 has the bigger land, which an older game would read as all in the wrong place.
# 4 has shop zones, and an older game would sell what was private.
# 5 has a mine that goes on for ever. An older game would lose all that's been dug in it, and a mine in an older save starts afresh here.
# 6 has deposits and caverns in the hill's rock, which an older game would throw out as wrong, and again a mine in an older save starts afresh.
# 7 has the rocks across the way into the mine, which are a kind of rock of their own (Hill.FALLEN), so an older game would throw the hill out too.
# 8 has one tank for the whole stop, bigger than an older game knows of, and pipes to it, without which an older game would water nothing.
# 9 has the mine in layers, with iron and coal in its rock, which an older game would throw the hill out for.
# 10 has the seasons' crops and dishes in it, which an older game would throw out of storage, and the ground.
# 11 has one lot of research points for the whole stop, which an older game would take as each player's own.
const SAVE_FORMAT := 11
# The longest tag the host sends back with an answer.
const MOST_TAG := 48
const OPENS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
# Everything anyone can be seen holding.
static var _IN_HAND: Array = Things.ITEMS.keys() + [Things.HAMMER]
# The same, for looking up: {item: true}.
static var _CAN_HOLD: Dictionary = Things._set_of(_IN_HAND)
# The last few mornings of each land are kept here too, in case an evening goes wrong.
const EARLIER := "earlier/"
const UNOPENED := "_unopened_"
# In there: mornings from before buildings, where a game from back then won't find them.
const OLDER := "older/"
const MORNINGS_KEPT := 3
const SAVE_START := "land_"
const SAVE_END := ".save"
const FACING_CAMERA := -PI / 4.0

const CANT_REACH := "Can't reach the host."
const OLD_VERSION := "You've got an older version. Ask for the new zip."
const FULL := "There's no room. Ten is the most."
const SAME_PC := "This PC is already hosting."
const WRONG := "That isn't right."
# The mine's hill for someone who's just come in: how many blocks go at a time, how often, and how many lots can be on their way at once,
# so everything else still gets through on a slow line.
const HILL_BLOCKS := 32
const HILL_SECONDS := 0.05
const HILLS_ON_THE_WAY := 4
const TOO_BIG := "This land's grown too big to send."
const TOO_MANY := "Too many wrong tries. Wait a minute."
const NOT_FRIEND := "Only the host's Steam friends can join this game."
const KICKED := "The host took you out of this game. You can't come back until they let you."
# To someone new from the house of someone who was.
const HOUSE_KICKED := "The host took someone from your house out of this game, so nobody new can join from there until they let them back."
const STALE := "That invite has run out. Ask for a new one."
# Wrong passwords from one house before it has to wait. The key in a code is far too long to guess.
const MOST_WRONG := 5
const WRONG_SECONDS := 60.0
# From one house and still at the door. Any more are turned away, so one person can't easily take every connection.
const MOST_AT_DOOR := 4

# The tag the answer being heard was asked with, or "". See ask.
var answer_tag := ""
# My name here, or "" until I'm in.
var me := ""
# What everyone shares. See Homestead.state. On the host's PC it's the real one.
var state := {}
# The host's only.
var world: Homestead = null
# The host's only: saves that are there but can't be opened.
var skipped := 0
# Where this PC keeps its token and saves. Two copies on one PC each need their own.
var folder := "user://"
var version: String = ProjectSettings.get_setting("application/config/version")
# For tests only.
var test_speed := 1.0
# While I'm in the menu. Time only stops if nobody else is here.
var wants_pause := false
# Why I'm not in any more: the host took me out. Until I next host or join.
var was_kicked := false
# Whether the host made someone new for me when I came in.
var is_new_here := false

var _link: Link = null
var _my_look := {}
# The character this game is played as: given to host, join or join_steam, and never kept past leave.
var _my_token := ""
# For joining: {kind, secret}. See Door.
var _secret := {}
# Shared by everyone in this game, for Discord.
var _party := ""
# For a joiner: the host's Steam ID, from the welcome, or "" if the host isn't on Steam.
var _steam_host := ""
# Steam, if it started. Main sets it. Tests give one with a pretend Steam inside.
var steam: SteamApp = null
# For the host: whether someone who isn't the host's Steam friend may come in through Steam. Main sets it.
var friends_of_friends := false
# This PC's own choice, for when it hosts: whether friends get no Join button on anyone in the game, in Steam or Discord.
# Invites, join codes and the address work either way. Main sets it; set_invite_only changes it.
var invite_only := true
# This PC's own choice, Settings' Guide for new games: whether new land it hosts starts with the first-days guide (Tutorial).
# Main sets it from the view settings, on unless it's been turned off. Off here, so tests that host get land as they always did.
var guides := false
# Whether land this PC hosts earns what it builds (Unlocks): new land starts in chapter 1, and a save from before gets its
# chapter. Main turns it on. Off here, so tests that host get land with everything open, as they always did.
var locks := false
# For a joiner: the host's choice. On until the host says, so nobody hands out a Join the host didn't want.
var _host_invite_only := true
var _join_seconds_left := 0.0
# Whether the host's answered this try at joining, so the wait's only made longer once.
var _is_answered := false
# {player: {position, facing, held, work}}
var _places := {}
var _waits := {}
var _quiet := 0.0
var _port := PORT
# {player: thousandths of a second there and back between them and the host}, and for a joiner, the host's name.
var _latencies := {}
# {name: what they're doing} for the staff who are on. See Doings.
var _doings := {}
var _host_name := ""

# The host's only.
var _tokens := {}
var _peer_of := {}
# {peer: what's still to go to them of the mine's hill}: see _whole_hill. And for a player, whether there's still some to come, and what's
# happened to it since I came in.
var _hill_for := {}
var _waits_for_hill := false
var _since_hill: Array[Dictionary] = []
# {peer: {seconds, hello, salt}}
var _strangers := {}
# See Door.read.
var _door := {}
# {house: {count, seconds}}
var _wrong := {}
var _save_path := ""
var _is_kept := true
# {peer: {id, at}} for each ping not answered yet, and {player: [latency, ...]} of the last few, newest last.
var _pings := {}
var _took := {}
# Who can't come back until this game's next opened, or they're let back: {player: {token, account, house}}, by their
# character, their Steam account ("" if this land has never known it) and, for characters this land has never seen, where
# they connected from.
var _kicked := {}
# When the last step was, by the real clock.
var _stepped_at := 0


func _process(delta: float) -> void:
	step(delta)


func _exit_tree() -> void:
	leave()


# For everyone.

func is_host() -> bool:
	return world != null


func is_in() -> bool:
	return me != "" and not state.is_empty()


func is_struggling() -> bool:
	return is_in() and not is_host() and _quiet > STRUGGLING_SECONDS


func people_here() -> Array:
	return [] if state.is_empty() else state.people.keys().filter(func(name): return state.people[name].here)


# Who's hosting, or "" for a joiner who hasn't heard yet.
func host_name() -> String:
	return me if is_host() else _host_name


# Thousandths of a second for a message to get from the host to this player and back, or -1 while it isn't known. The host
# has none.
func latency_of(player: String) -> int:
	return roundi(_latencies.get(player, -1.0))


func staff_doings() -> Dictionary:
	return _doings


# For the host: takes a player out of the game. They're told, and can't come back until this game's next opened, or
# let_back. What they were doing ends as if they'd left. False if there's nobody like that to take out.
func kick(player: String) -> bool:
	if not is_host() or player == me or not _peer_of.has(player):
		return false
	var peer: int = _peer_of[player]
	var account := _player_of(peer)
	_kicked[player] = {"token": _tokens[player], "account": account if account != "" else Unlocks.player_of(state, player), "house": _link.house_of(peer)}
	_link.send([peer], "kicked")
	_peer_of.erase(player)
	_forget_pings(player, peer)
	# Cut off like a stranger who's had their one try, once they've had time to hear.
	_strangers[peer] = {"seconds": KICKED_SECONDS, "hello": {}}
	world.go_away(player)
	return true


# For the host: whether friends can pick each other up and throw each other here. It's kept with the land.
func set_larks(on: bool) -> void:
	if is_host():
		world.larks.set_on(on)


# For the host: whether hard work wears anyone out here. Kept with the land too.
func set_tiring(on: bool) -> void:
	if is_host():
		world.resting.set_on(on)


# For the host: whether there's a fire danger sign, and the haze that goes with it. Kept with the land.
func set_fire(on: bool) -> void:
	if is_host() and on != FireDanger.is_on(state):
		world.change({"do": "fire_on", "on": on})


# For the host: who's been kicked and can't come back yet.
func kicked() -> Array:
	return _kicked.keys()


func let_back(player: String) -> void:
	_kicked.erase(player)


func my_bar() -> Array:
	return state.people[me].bar


# Starts new land, or carries on from a save. Only lets others in if is_open, or once open_up() is called, so playing alone
# needs no connection at all. token is the character's, and "" is this PC's first. A save whose path is "" is played without ever being
# written: see is_saved.
func host(look: Dictionary, save := {}, port := PORT, is_open := true, token := "") -> Error:
	leave()
	if not keep_unopened(save):
		return ERR_FILE_CANT_WRITE
	var link := _new_link()
	var error := _let_others_in(link, port) if is_open else OK
	if error != OK:
		return error
	_link = link
	_port = port
	_party = _new_party() if is_open else ""
	if save.is_empty():
		world = Homestead.start(randi(), true, guides, locks, true)
		_save_path = new_path()
	else:
		OldLand.grow(save.state, save.places)
		world = Homestead.new(save.state, save.today)
		if locks and not Unlocks.is_on(world.state):
			Unlocks.for_old(world.state)
			# Only land that earns what it builds has one, which this only does from here.
			Farmer.fill_in(world.state)
			Paper.catch_up(world.state)
		if locks and not Discovered.is_on(world.state):
			Discovered.for_old(world.state)
		# A save from when a hoe and a can were made at a workbench gives everyone theirs as they next come.
		if locks:
			world.state.kits = true
		_tokens = save.tokens
		_places = save.places
		_save_path = save.path
		if save.get("format", SAVE_FORMAT) < SAVE_FORMAT:
			_put_mornings_away()
	state = world.state
	# Food ages by the land's clock from the start, before anything is put away for those who are away.
	Ages.set_clock(state)
	if not save.is_empty():
		for name in world.state.people:
			world.go_away(name)
	_door = Door.read(folder)
	_waits.save = SAVE_SECONDS
	_my_token = _token_or_first(token)
	is_new_here = not _is_known(_my_token)
	me = _let_in(Link.HOST, _my_token, Looks.clean(look))
	world.take_changes()
	joined.emit(_places[me].position, _places[me].facing)
	return OK


# For the host. False on a stop that's only for testing (Presets), which is gone once it's left.
func is_saved() -> bool:
	return _save_path != ""


# Where a new save goes.
func new_path() -> String:
	return folder + SAVE_START + "%d" % (Time.get_unix_time_from_system() * 1000.0) + SAVE_END


# For the host. Lets others join from now on.
func open_up() -> Error:
	if _link.is_open():
		return OK
	var error := _let_others_in(_link, _port)
	if error == OK:
		_party = _new_party()
	return error


# By the port, and by Steam if it's on. Either is enough: with Steam, friends can come in even when the port's busy.
func _let_others_in(link: Link, port: int) -> Error:
	var error := link.host(port)
	if steam != null and steam.is_on() and link.host_steam(steam) == OK:
		return OK
	return error


# For the host: whether join codes and the address work, which needs the port.
func has_codes() -> bool:
	return is_host() and _link != null and _link.has_enet()


# What Discord groups everyone here by, "" until the game's open to friends. Made up, so nothing can be learned from it.
func party() -> String:
	return _party


# The Steam ID that Join and invites point at: the host's own once the game's open, or for a joiner whatever the host
# said. "" when that's not on Steam.
func steam_host() -> String:
	if is_host():
		return str(steam.my_id()) if steam != null and steam.is_on() and is_open() else ""
	return _steam_host


# Whether this game is invite only: my own choice while I host or play alone, and the host's while I've joined someone.
func is_invite_only() -> bool:
	return invite_only if is_host() or me == "" else _host_invite_only


# Mine, kept for when I host. While I host, everyone here hears it. Turning it off opens the game I'm in, or friends would have a
# Join button for nothing. A stop that's only for testing stays shut.
func set_invite_only(on: bool) -> void:
	if on == invite_only:
		return
	invite_only = on
	if not on and is_host() and is_saved() and _link != null:
		open_up()
	if is_host() and _link != null:
		_tell_everyone("invite_only", {"on": on})
	invite_only_changed.emit()


static func _new_party() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()


func is_paused() -> bool:
	return wants_pause and is_host() and is_alone()


# For the host: whether nobody else is in the game, even if friends could join. One who does starts time again as they're let in.
func is_alone() -> bool:
	return _peer_of.values().all(func(peer: int) -> bool: return peer == Link.HOST)


func is_open() -> bool:
	return is_host() and _link != null and _link.is_open()


# Whether I could host on this one.
static func can_host(port: int) -> bool:
	var link := Link.new()
	var is_free := link.host(port) == OK
	link.close()
	return is_free


# For the host: what friends need if they type the address.
func password() -> String:
	return _door.get("password", "")


# False if it's too short. Everyone who's already here stays.
func change_password(text: String) -> bool:
	if not is_host() or not Door.is_long_enough(text):
		return false
	_door = Door.change(folder, text)
	return true


# For the host: all a friend needs, if they can reach this PC there.
func join_code(address: String, port: int) -> String:
	return JoinCode.make(address, port, _door.key)


# The one on this PC that friends come in by.
func port() -> int:
	return _port


# An error means the address can't be used at all. Otherwise joined or could_not_join follows.
# kind and secret are for Door.proof. token is the character's, and "" is this PC's first.
func join(address: String, look: Dictionary, port: int, kind: String, secret: String, token := "") -> Error:
	leave()
	var link := _new_link()
	var error := link.join(address.strip_edges(), port)
	if error != OK:
		return error
	_link = link
	_my_look = Looks.clean(look)
	_my_token = _token_or_first(token)
	_secret = {"kind": kind, "secret": secret}
	_join_seconds_left = JOIN_SECONDS
	_is_answered = false
	return OK


# Through Steam's relays to the host's Steam account. party is from the invite or Join. As with join, an error means it
# can't be tried at all, and otherwise joined or could_not_join follows.
func join_steam(host_id: int, look: Dictionary, party: String, token := "") -> Error:
	leave()
	if steam == null or not steam.is_on():
		return ERR_UNAVAILABLE
	var link := _new_link()
	var error := link.join_steam(steam, host_id)
	if error != OK:
		return error
	_link = link
	_my_look = Looks.clean(look)
	_my_token = _token_or_first(token)
	_secret = {"kind": Door.STEAM, "secret": party}
	_join_seconds_left = JOIN_SECONDS
	_is_answered = false
	return OK


# A character's token, with "" meaning this PC's first.
func _token_or_first(token: String) -> String:
	return token if token != "" else Saves.token(folder)


func leave() -> void:
	if is_host() and me != "":
		save()
	if _link != null:
		_link.close()
	_link = null
	world = null
	me = ""
	_my_token = ""
	is_new_here = false
	state = {}
	Pipes.changed()
	# So the next game never starts with this one's hill.
	Mine.use({})
	_save_path = ""
	_tokens = {}
	_places = {}
	_door = {}
	_secret = {}
	_party = ""
	_steam_host = ""
	_host_invite_only = true
	_is_kept = true
	_quiet = 0.0
	was_kicked = false
	_host_name = ""
	for list in [_waits, _peer_of, _strangers, _wrong, _latencies, _doings, _pings, _took, _kicked, _hill_for]:
		list.clear()
	_waits_for_hill = false
	_since_hill.clear()


# False if it couldn't be asked at all, so no answer will come. The tag comes back with the answer, in answer_tag, so
# whatever asked knows the answer is its own even when the host has dropped some for coming too fast.
func ask(action: String, args := {}, tag := "") -> bool:
	if not is_in():
		return false
	if is_host():
		var why := world.request(me, action, args)
		answer_tag = tag
		answered.emit(action, why)
	elif Messages.fits("request", {"action": action, "args": args, "tag": tag}):
		_link.send([Link.HOST], "request", {"action": action, "args": args, "tag": tag})
	else:
		return false
	return true


# Where I stand, what's in my hand, and what I'm busy with. Only the latest is sent. moves is how many times I've been sent
# somewhere, as Folks last took it (see Homestead.send_to), so the host can tell a place from before that and drop it. The
# host's own are dropped the same way.
func move(position: Vector2, facing: float, held: String, work: String, moves := 0) -> void:
	if not is_in():
		return
	if is_host():
		if not _is_where_now(me, position, moves):
			return
		world.stand(me, position)
		world.idlers.heard_working(me, work)
		world.digging.face(me, facing, held)
	_places[me] = {"position": position, "facing": facing, "held": held, "work": work, "moves": moves}


# For the host: whether a place someone's sent is from where they are now. One from before they were last sent somewhere is
# old, and so is one that isn't in the place they're in (see Places). Riding, there's nowhere to walk.
func _is_where_now(player: String, position: Vector2, moves: int) -> bool:
	if moves != state.people[player].get("moves", 0):
		return false
	return Places.has_spot(Homestead.where_of(state, player), position)


# For the host: whether they get the road's news. At the stop, in the cab while it waits at the stand there, and in any cab on
# the road, out or home, whose rider watches it drive off up the highway or pull in along it.
func _hears_the_road(player: String) -> bool:
	var where_now := Homestead.where_of(state, player)
	if where_now == Town.STOP:
		return true
	if where_now != Town.RIDING:
		return false
	for key in Taxi.CABS:
		var cab := Taxi.cab_of(state, key)
		var doing: String = cab.get("doing", "")
		if player in cab.get("riders", []) and (doing == "going" or doing == "waiting" and key == "out"):
			return true
	return false


# Called by _process. Tests call it to make time pass faster. Anyone hearing a signal may leave, host or join. Then _link
# changes, and whatever was going on must stop.
func step(seconds: float) -> void:
	var link := _link
	if link == null:
		return
	# Before anything's heard: what's been waiting was held up here, not on anyone's line. By the real clock, as Godot never
	# says a frame took longer than a moment.
	var now := Time.get_ticks_msec()
	if now - _stepped_at > HELD_UP_SECONDS * 1000.0:
		_pings.clear()
	_stepped_at = now
	link.step(seconds)
	if _link != link:
		return
	if is_host():
		_step_host(seconds)
	else:
		_step_player(seconds)
	if _link == link:
		link.flush()


# For the host.

func _step_host(seconds: float) -> void:
	var link := _link
	_drop_strangers(seconds)
	var day: int = state.day
	if not is_paused():
		world.tick(seconds * test_speed)
	_tell_changes()
	if _link != link:
		return
	if _is_time("hill", seconds, HILL_SECONDS):
		_send_hills()
	if _is_time("places", seconds, PLACE_SECONDS):
		_tell_everyone("places", {"places": _places_here()})
	if _is_time("traffic", seconds, TRAFFIC_SECONDS):
		var traffic: Dictionary = world.traffic.packed()
		var hearing: Array = _peer_of.keys().filter(func(player): return _peer_of[player] != Link.HOST and _hears_the_road(player)).map(func(player): return _peer_of[player])
		_link.send(hearing, "traffic", fitted_traffic(traffic, world.rescue.packed().size() + world.staff.packed().size()))
		traffic_moved.emit(traffic)
	if _is_time("ping", seconds, PING_SECONDS):
		_ping_everyone()
	if _is_time("latencies", seconds, LATENCIES_SECONDS):
		_tell_latencies()
	if _is_time("doings", seconds, DOINGS_SECONDS):
		_tell_doings()
	if state.day != day:
		_waits.save = 0.0
	if _is_time("save", seconds, SAVE_SECONDS):
		save()
		if state.day != day and is_saved():
			_keep_morning()


# One not answered yet is left to be, so a slow line shows as slow.
func _ping_everyone() -> void:
	for peer in _peer_of.values():
		if peer != Link.HOST and not _pings.has(peer):
			_pings[peer] = {"id": randi(), "at": Time.get_ticks_msec()}
			_link.send([peer], "ping", {"id": _pings[peer].id})


func _tell_latencies() -> void:
	var now := Time.get_ticks_msec()
	_latencies = {}
	for player in _peer_of:
		var peer: int = _peer_of[player]
		var took: Array = _took.get(player, []).duplicate()
		took.sort()
		if not took.is_empty():
			_latencies[player] = took[took.size() / 2]
		# Not a word for longer than this: it's at least that bad.
		if _pings.has(peer) and now - _pings[peer].at > PING_SECONDS * 2000.0:
			_latencies[player] = maxi(_latencies.get(player, 0), now - _pings[peer].at)
	_tell_everyone("latencies", {"host": me, "of": _latencies})


# Every second, with nobody on too: each may be lost on the way, and the last one says they've gone home.
func _tell_doings() -> void:
	_doings = Doings.of_staff(world)
	_tell_everyone("doings", {"of": _doings})


func _hear_pong(peer: int, player: String, id: int) -> void:
	if not _pings.has(peer) or _pings[peer].id != id:
		return
	var took: Array = _took.get_or_add(player, [])
	took.append(Time.get_ticks_msec() - int(_pings[peer].at))
	if took.size() > PINGS_KEPT:
		took.pop_front()
	_pings.erase(peer)


func _forget_pings(player: String, peer: int) -> void:
	_pings.erase(peer)
	_took.erase(player)
	_latencies.erase(player)


# The road's news, small enough that everyone opens it: with too many about, the last of the people are left out of it, a
# whole one at a time, never a car.
# kept is how many numbers at the end of people are staff and the rescue crew, who are never left out, only shoppers.
static func fitted_traffic(traffic: Dictionary, kept := 0) -> Dictionary:
	var most: int = Messages.KINDS.traffic.most_bytes
	var over := Messages.pack("traffic", traffic).size() - most
	if over <= 0:
		return traffic
	var out := traffic.duplicate()
	var person := Traffic.SHOPPER_FIELDS * 4
	var tail: PackedFloat32Array = out.people.slice(out.people.size() - kept) if kept > 0 else PackedFloat32Array()
	var shoppers: PackedFloat32Array = out.people.slice(0, out.people.size() - kept)
	while over > 0 and not shoppers.is_empty():
		var fewer := mini(ceili(float(over) / person), shoppers.size() / Traffic.SHOPPER_FIELDS)
		shoppers = shoppers.slice(0, shoppers.size() - fewer * Traffic.SHOPPER_FIELDS)
		out.people = shoppers + tail
		over = Messages.pack("traffic", out).size() - most
	return out


# Every waiting change, to everyone but whoever's just being welcomed, who has them already.
func _tell_changes(welcomed := Link.HOST) -> void:
	var link := _link
	var changes := world.take_changes()
	for change in changes:
		if change.do == "person" and change.person.get("where") == Mine.IN_MINE:
			_send_all_hill(_peer_of.get(change.name, 0))
		elif is_new_hill(change):
			_hill_for.clear()
	for from in range(0, changes.size(), MOST_CHANGES_AT_ONCE):
		_tell_everyone("changes", {"changes": changes.slice(from, from + MOST_CHANGES_AT_ONCE)}, welcomed)
	for change in changes:
		if change.do == "person":
			_heard_moved(change.name, change.person)
	for change in changes:
		if _link == link:
			changed.emit(change)


# Someone's been sent somewhere: the next places everyone's sent have them where they landed, straight away.
func _heard_moved(player: String, person: Dictionary) -> void:
	var moves: int = person.get("moves", 0)
	if not _places.has(player) or _places[player].get("moves", 0) == moves:
		return
	_places[player].moves = moves
	if person.get("landed") is Vector2:
		_places[player].position = person.landed


func _tell_everyone(kind: String, body: Dictionary, but := Link.HOST) -> void:
	_link.send(_peer_of.values().filter(func(peer): return peer != Link.HOST and peer != but), kind, body)


# Everyone's, as plain numbers, because it goes out so often. People and things go by where they are in their lists, which
# are in the same order on every PC.
func _places_here() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for player in _peer_of:
		var place: Dictionary = _places[player]
		out.append_array([
			state.people.keys().find(player), place.position.x, place.position.y, place.facing, _IN_HAND.find(place.held), maxi(Messages.WORK.find(place.work), 0),
		])
	return out


# {player: place}, leaving out anyone I haven't been told about yet.
static func places_from(numbers: PackedFloat32Array, people: Array) -> Dictionary:
	var out := {}
	for at in range(0, numbers.size() - PLACE_NUMBERS + 1, PLACE_NUMBERS):
		var who := int(numbers[at])
		if who < 0 or who >= people.size():
			continue
		var held := int(numbers[at + 4])
		out[people[who]] = {
			"position": Vector2(numbers[at + 1], numbers[at + 2]), "facing": numbers[at + 3],
			"held": "" if held < 0 else _IN_HAND[held], "work": Messages.WORK[clampi(int(numbers[at + 5]), 0, Messages.WORK.size() - 1)],
		}
	return out


# For the host: names in tokens ({name: token}) whose token isn't one of mine, so someone on another PC.
static func friends_in(tokens: Dictionary, mine: Array) -> Array:
	return tokens.keys().filter(func(name): return not tokens[name] in mine)


# For the host: who's played here as which character, {name: token}.
func tokens() -> Dictionary:
	return _tokens.duplicate()


# Whether this character has been here before.
func _is_known(token: String) -> bool:
	var before: Variant = _tokens.find_key(token)
	return before != null and state.people.has(before)


# What someone new who wants this name is called: never a player's, a staff member's, or the name of someone asking for
# work, so nobody can be taken for anyone else.
func _new_name(wanted: String) -> String:
	var taken: Array = state.people.keys() + state.get("staff", {}).keys()
	var applicant: Variant = state.get("applicant", {}).get("name")
	if applicant is String:
		taken.append(applicant)
	return Looks.unused_name(wanted, taken)


# Lets them in under the name they had before, the name they've brought if they've changed it since, or a new one, and gives
# the name.
func _let_in(peer: int, token: String, look: Dictionary) -> String:
	var before: Variant = _tokens.find_key(token)
	# Still here on a connection that's going: properly away first, with nothing carried and nowhere to go.
	if before != null and _peer_of.has(before):
		_link.cut(_peer_of[before])
		_forget_pings(before, _peer_of[before])
		_peer_of.erase(before)
		world.go_away(before)
	var player: String = _new_name(look.name) if before == null else before
	# Whoever comes back brings their body, and is dressed as they were here, whatever they've worn somewhere else since.
	# Clothes this world never had for them, from before there were those choices, come from what they've brought.
	var is_back: bool = state.people.has(player)
	if is_back:
		# And their name, unless somebody else has it here. Everything they did here is theirs under it.
		var applicant: Variant = state.get("applicant", {}).get("name")
		var wanted := People.name_back(state, player, look.name, applicant if applicant is String else "")
		if wanted != player:
			_rename(player, wanted)
			player = wanted
		var stored: Variant = state.people[player].look
		var kept: Dictionary = Looks.fill_from(stored, look) if stored is Dictionary else look.duplicate()
		for field in Looks.BODY:
			kept[field] = look[field]
		look = Looks.clean(kept)
	# Their own color, even if somebody here has taken it since and they're going without it for now.
	var own: String = state.people[player].get("own_color", look.color) if is_back else look.color
	look.merge({"name": player, "color": _free_color(player, own, is_back)}, true)
	_tokens[player] = token
	_peer_of[player] = peer
	if not _places.has(player):
		_places[player] = {"position": Plot.START_SPOTS[(_tokens.size() - 1) % Plot.START_SPOTS.size()], "facing": FACING_CAMERA}
	# Nobody comes back in town, a cab or the mine, wherever that was in an older save: they're at a start spot, in the order everyone's let in.
	var was_at: Vector2 = _places[player].position
	if Places.place_at(was_at) != Town.STOP or not Plot.can_wander_to(Vector2i(was_at.floor())):
		_places[player].position = Plot.START_SPOTS[(_peer_of.size() - 1) % Plot.START_SPOTS.size()]
	# Nobody comes back in the middle of the road.
	if _places[player].position.y < Plot.ROAD_EDGE:
		_places[player].position.y = Rescue.LANDS
	_places[player].merge({"held": "", "work": "", "position": Walking.way_out(_places[player].position, Plot.blocked(state))}, true)
	world.arrive(player, look)
	# Where they come back counts from whatever they'd last been sent to, so the person change they come back with doesn't
	# move them.
	_places[player].moves = state.people[player].get("moves", 0)
	world.set_person(player, {"own_color": own if is_back else look.color})
	world.stand(player, _places[player].position)
	world.progress.meet(player, _player_of(peer), peer == Link.HOST, _key_of(token))
	return player


# Who's playing, for the stop's points (Unlocks): their Steam ID, or "local" for the host off Steam, so one PC's characters
# share them. "" for someone who came by the port: they're known by their character.
func _player_of(peer: int) -> String:
	if peer == Link.HOST:
		return str(steam.my_id()) if steam != null and steam.is_on() else "local"
	var id := _link.steam_id_of(peer)
	return str(id) if id != 0 else ""


# Who this PC's host would be, for a game that isn't open yet: see _player_of.
func player_hosting() -> String:
	return _player_of(Link.HOST)


# A character's own key, for telling whose points are whose. It's made from their token, which only the host may know, and
# can't be turned back into it, as everyone hears this.
static func _key_of(token: String) -> String:
	return token.sha256_text().left(16)


# Everywhere someone's known by name, on every PC and in what only the host keeps. They're always away when it happens.
func _rename(from: String, to: String) -> void:
	world.rename_person(from, to)
	for list in [_tokens, _places, _peer_of]:
		People.rekey(list, from, to)


# Someone new leaves the colors of everyone who's ever been here alone, for when they're back, until that's all of them.
func _free_color(player: String, wanted: String, is_back: bool) -> String:
	var others: Array = state.people.keys().filter(func(name): return name != player)
	var here := people_here()
	var color_of := func(name): return state.people[name].look.color
	var own_of := func(name): return state.people[name].get("own_color", state.people[name].look.color)
	var taken: Array = others.filter(func(name): return name in here).map(color_of)
	if not is_back:
		var kept: Array = taken + others.map(own_of)
		var color := Looks.free_color(wanted, kept)
		if not color in kept:
			return color
	# Nobody's, if there is one, before one that's only free while whoever it belongs to is away.
	var spare := Looks.free_color(wanted, taken + others.map(own_of))
	return wanted if not wanted in taken else spare if not spare in taken else Looks.free_color(wanted, taken)


func _meet(peer: int, hello: Dictionary) -> void:
	if not _strangers.has(peer):
		return
	# Only one try each time they connect.
	if _strangers[peer].has("hello"):
		return
	_strangers[peer].hello = hello
	var why := _why_not(peer, hello)
	if why == "" and not Saves.is_token(hello.get("token")):
		_strangers.erase(peer)
		_link.cut(peer)
	elif why != "":
		_refuse(peer, why)
	else:
		_strangers[peer].salt = Door.salt()
		_link.send([peer], "door", {"salt": _strangers[peer].salt})


# The answer to "door".
func _hear_knock(peer: int, knock: Dictionary) -> void:
	if not _strangers.has(peer) or not _strangers[peer].has("salt"):
		return
	var stranger: Dictionary = _strangers[peer]
	var salt: String = stranger.salt
	stranger.erase("salt")
	# Others may have come in since the hello.
	var why := _why_not(peer, stranger.hello)
	var house := _link.house_of(peer)
	var count: int = _wrong.get(house, {"count": 0}).count
	if why == "" and knock.kind == Door.PASSWORD and count >= MOST_WRONG:
		why = TOO_MANY
	elif why == "" and knock.kind == Door.STEAM:
		why = _why_not_by_steam(peer, stranger.hello, knock.proof, salt)
	elif why == "" and not Door.lets_in(_door, knock.kind, knock.proof, salt):
		why = WRONG
		if knock.kind == Door.PASSWORD:
			_wrong[house] = {"count": count + 1, "seconds": WRONG_SECONDS}
	# Better told than left waiting for a land they can't open.
	if why == "" and Messages.is_too_big("welcome", {"state": _without_hill()}):
		why = TOO_BIG
	if why != "":
		_refuse(peer, why)
		return
	_strangers.erase(peer)
	var is_new := not _is_known(stranger.hello.token)
	var player := _let_in(peer, stranger.hello.token, Looks.clean(stranger.hello.get("look")))
	# Changes still waiting go to everyone else now. They're already in what the newcomer's sent, and a change older than
	# that could undo something in it.
	var link := _link
	_tell_changes(peer)
	if _link != link:
		return
	_link.send([peer], "welcome", {"player": player, "position": _places[player].position, "facing": _places[player].facing, "state": _without_hill(), "party": _party, "steam_host": steam_host(), "is_new": is_new})
	_link.send([peer], "invite_only", {"on": invite_only})
	_hill_for[peer] = _whole_hill()


# The mine's hill for whoever's just come in.

# The state for a welcome: only the blocks round the way in, and nothing of what's in the old shafts or been done to any deposit. The rest comes after: see _send_hills.
func _without_hill() -> Dictionary:
	var out := state.duplicate()
	out.mine = state.mine.duplicate()
	out.mine.hill = {}
	out.mine.layers = {}
	for block in Hill.FIRST_BLOCKS:
		out.mine.hill[block] = state.mine.hill[block]
		out.mine.layers[block] = state.mine.layers[block]
	out.mine.old = {}
	out.mine.deposits = {}
	return out


# All of it, as it is right now, for _send_hills to send bit by bit: {blocks: {block: its rock}, layers: the same for which layers they're in, old: {block: {tile: what's there}}, deposits: the same for what's been
# done to those, left: the blocks still to go, on_the_way: how many lots they haven't said they've got}.
func _whole_hill() -> Dictionary:
	var out := {"blocks": state.mine.hill.duplicate(true), "layers": state.mine.layers.duplicate(), "old": {}, "deposits": {}, "left": state.mine.hill.keys(), "on_the_way": 0}
	for cell: Vector2i in state.mine.old:
		out.old.get_or_add(Hill.block_of(cell), {})[cell] = state.mine.old[cell]
	for first: Vector2i in state.mine.deposits:
		out.deposits.get_or_add(Hill.block_of(first), {})[first] = state.mine.deposits[first].duplicate(true)
	return out


# One more lot to each of them, as long as they're keeping up.
func _send_hills() -> void:
	for peer: int in _hill_for.keys():
		if not peer in _peer_of.values():
			_hill_for.erase(peer)
		elif _hill_for[peer].on_the_way < HILLS_ON_THE_WAY:
			_send_some_hill(peer)


func _send_some_hill(peer: int) -> void:
	var hill: Dictionary = _hill_for[peer]
	var blocks := {}
	var layers := {}
	var old := {}
	var deposits := {}
	for block: Vector2i in hill.left.slice(0, HILL_BLOCKS):
		blocks[block] = hill.blocks[block]
		layers[block] = hill.layers[block]
		old.merge(hill.old.get(block, {}))
		deposits.merge(hill.deposits.get(block, {}))
	hill.left = hill.left.slice(HILL_BLOCKS)
	hill.on_the_way += 1
	var is_last: bool = hill.left.is_empty()
	_link.send([peer], "hill", {"hill": Hill.pack(blocks), "layers": Hill.pack(layers), "old": old, "deposits": deposits, "is_last": is_last})
	if is_last:
		_hill_for.erase(peer)


# They're off to the mine, so they get the lot before they hear that they're there. Nobody's ever in a hill they've only got some of.
func _send_all_hill(peer: int) -> void:
	while _hill_for.has(peer):
		_send_some_hill(peer)


# Whether a change is a whole other hill, instead of something happening to the one there is.
static func is_new_hill(change: Dictionary) -> bool:
	return change.do == "mine" and change.field == "hill" and not change.has("block") and not change.has("key") and not change.has("gone")


# Why they can't come in whatever they know, or "".
func _why_not(peer: int, hello: Dictionary) -> String:
	var token: Variant = hello.get("token")
	if hello.version != version:
		return OLD_VERSION
	var account := _player_of(peer)
	var house := _link.house_of(peer)
	if _kicked.values().any(func(one): return token is String and one.token == token or account != "" and one.account == account):
		return KICKED
	# Someone new from where a kicked player was is taken for them, as another character is all it takes. Anyone else who's
	# played here from the same house still comes in.
	var is_new: bool = token is String and not _is_known(token)
	if is_new and house != "" and _kicked.values().any(func(one): return one.house == house):
		return HOUSE_KICKED
	if token is String and token == _tokens[me]:
		return SAME_PC
	if _peer_of.size() >= MOST_PLAYERS and not _peer_of.has(_tokens.find_key(token)):
		return FULL
	return ""


# Through Steam: it has to have come by Steam, for the game that's open now. Then the host's Steam friends come in, anyone
# who's been here before, and with friends_of_friends anyone at all.
func _why_not_by_steam(peer: int, hello: Dictionary, proof: String, salt: String) -> String:
	var id := _link.steam_id_of(peer)
	if id == 0:
		return WRONG
	if not Door.is_this_party(_party, proof, salt):
		return STALE
	if friends_of_friends or _tokens.values().has(hello.get("token")) or (steam != null and steam.is_friend(id)):
		return ""
	return NOT_FRIEND


# They stay connected until STRANGER_SECONDS is up, so the reason has time to arrive.
func _refuse(peer: int, why: String) -> void:
	_link.send([peer], "refused", {"why": why})


func _drop_strangers(seconds: float) -> void:
	for peer in _strangers.keys():
		_strangers[peer].seconds -= seconds
		if _strangers[peer].seconds <= 0.0:
			_strangers.erase(peer)
			_link.cut(peer)
	for house in _wrong.keys():
		_wrong[house].seconds -= seconds
		if _wrong[house].seconds <= 0.0:
			_wrong.erase(house)


# Saving.

func save() -> void:
	# Without a path, it'd be written beside the game as ".new".
	if not is_saved():
		return
	var what := world.saved()
	what.merge({
		"format": SAVE_FORMAT, "saved_at": Time.get_unix_time_from_system(), "tokens": _tokens.duplicate(), "places": _places.duplicate(true),
	})
	var error := Saves.write(_save_path, what)
	_waits.save = SAVE_SECONDS if error == OK else SAVE_AGAIN_SECONDS
	if error != OK:
		push_warning("Couldn't save: %s" % error_string(error))
	if _is_kept != (error == OK):
		_is_kept = error == OK
		keeping_changed.emit(_is_kept)


# A copy of this morning, beside the last few.
func _keep_morning() -> void:
	var start := _save_path.get_file().trim_suffix(SAVE_END) + "_day_"
	DirAccess.make_dir_recursive_absolute(folder + EARLIER)
	DirAccess.copy_absolute(_save_path, folder + EARLIER + start + "%d" % state.day + SAVE_END)
	DirAccess.remove_absolute(folder + EARLIER + start + "%d" % (state.day - MORNINGS_KEPT) + SAVE_END)


# An older game that can't open this save would carry on from one of its earlier mornings: one from before the buildings, or
# from before the land grew.
func _put_mornings_away() -> void:
	DirAccess.make_dir_recursive_absolute(folder + EARLIER + OLDER)
	for file in _mornings(_save_path.get_file(), EARLIER):
		DirAccess.rename_absolute(folder + EARLIER + file, folder + EARLIER + OLDER + file)


func _mornings(name: String, inside: String) -> Array:
	var files := Array(DirAccess.get_files_at(folder + inside)) if DirAccess.dir_exists_absolute(folder + inside) else []
	return files.filter(func(file): return file.begins_with(name.trim_suffix(SAVE_END) + "_day_"))


# The latest morning kept of this save that can still be opened, or {}.
func _earlier(name: String) -> Dictionary:
	var best := {}
	for inside in [EARLIER, EARLIER + OLDER]:
		for file in _mornings(name, inside):
			var found := Saves.read(folder + inside + file)
			if _is_usable(found) and found.saved_at > best.get("saved_at", 0.0):
				best = found
	return best


# Going on from an earlier morning writes over the save that couldn't be opened. It might be from a newer version, or someone might
# still mend it, so there's a copy.
# False if there couldn't be, and then nothing may write over it. Only the first time does anything.
func keep_unopened(save: Dictionary) -> bool:
	if save.get("is_earlier", false) and FileAccess.file_exists(save.path):
		DirAccess.make_dir_recursive_absolute(folder + EARLIER)
		if not DirAccess.dir_exists_absolute(folder + EARLIER):
			return false
		var to: String = folder + EARLIER + save.path.get_file().trim_suffix(SAVE_END) + UNOPENED + "%d" % Time.get_unix_time_from_system() + SAVE_END
		# A full disk can cut it short without saying so.
		if DirAccess.copy_absolute(save.path, to) != OK or FileAccess.get_md5(to) != FileAccess.get_md5(save.path):
			return false
		save.is_earlier = false
	return true


# Everything that can be carried on, the latest first. Each is what host() takes.
func saves() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	skipped = 0
	var names := {}
	for file in DirAccess.get_files_at(folder):
		if file.begins_with(SAVE_START):
			names[file.trim_suffix(Saves.NEW)] = true
	for name in names:
		if not name.ends_with(SAVE_END):
			continue
		var found := Saves.read(folder + name)
		var is_earlier := not _is_usable(found)
		if is_earlier:
			found = _earlier(name)
		if not found.is_empty():
			out.append(found.merged({"path": folder + name, "is_earlier": is_earlier}))
		else:
			skipped += 1
	out.sort_custom(func(a, b): return a.saved_at > b.saved_at)
	return out


# What a save is called is what the place is called. "" if nobody's named it yet.
static func name_of(save: Dictionary) -> String:
	return Looks.tidy(save.state.get("place_name"), Homestead.PLACE_LETTERS)


# Nothing else about it changes, not even when it was saved. False if it couldn't be kept.
func rename_save(save: Dictionary, typed: String) -> bool:
	var name := Looks.tidy(typed, Homestead.PLACE_LETTERS)
	if name == "" or save.path == _save_path:
		return false
	var renamed := save.duplicate(true)
	renamed.erase("path")
	renamed.erase("is_earlier")
	if not keep_unopened(save):
		return false
	renamed.state.place_name = name
	return Saves.write(save.path, renamed) == OK


# All of it, with every morning kept, so there's no getting it back. False if some of it is still there.
func delete_save(save: Dictionary) -> bool:
	if save.path == _save_path:
		return false
	var name: String = save.path.get_file()
	# The mornings first. If one's stuck, the save's still there to try again.
	var files := _mornings(name, EARLIER).map(func(file): return EARLIER + file) + _mornings(name, EARLIER + OLDER).map(func(file): return EARLIER + OLDER + file)
	for file in DirAccess.get_files_at(folder + EARLIER) if DirAccess.dir_exists_absolute(folder + EARLIER) else PackedStringArray():
		if file.begins_with(name.trim_suffix(SAVE_END) + UNOPENED):
			files.append(EARLIER + file)
	for file in files + [name + Saves.NEW, name]:
		if FileAccess.file_exists(folder + file) and DirAccess.remove_absolute(folder + file) != OK:
			return false
	return true


# For the host. False if that's no name at all.
func name_place(typed: String) -> bool:
	var name := Looks.tidy(typed, Homestead.PLACE_LETTERS)
	if name == "" or not is_host():
		return false
	world.change({"do": "called", "name": name, "by": me})
	save()
	return true


# Checked before any of it is used, so a broken save is never offered.
static func _is_usable(found: Dictionary) -> bool:
	var types := {"format": TYPE_INT, "saved_at": TYPE_FLOAT, "state": TYPE_DICTIONARY, "today": TYPE_DICTIONARY, "tokens": TYPE_DICTIONARY, "places": TYPE_DICTIONARY}
	if not types.keys().all(func(field): return typeof(found.get(field)) == types[field]) or not found.format in OPENS:
		return false
	var land: Dictionary = found.state
	var keeps: Variant = land.get("keeps", {})
	if not keeps is Dictionary or not keeps.keys().all(func(item): return item in Things.GOODS and keeps[item] is int):
		return false
	if not ["builds", "people"].all(func(field): return land.get(field) is Dictionary and land[field].values().all(func(one): return one is Dictionary)):
		return false
	if not Carpentry.is_sound(land):
		return false
	# A broken zone is mended when it opens, and a bad planned move or pipe dropped. See Zones.drop_bad, Shifts.drop_bad and Pipes.drop_bad.
	if not ["zones", "kept_out", "moves", "fields", "pipes", "sprouted"].all(func(field): return land.get(field, {}) is Dictionary):
		return false
	if not land.get("sprouted", {}).values().all(func(day): return day is int):
		return false
	return (found.today.has_all(["sold", "gathered"]) and land.has_all(["number", "day", "hour", "money", "wild", "dents", "builds", "next_id", "people", "report"])
		and land.wild.values().all(func(what): return Things.WILD.has(what)) and land.builds.values().all(func(build): return Things.BUILDS.has(build.what))
		and land.people.values().all(func(person): return _are_goods(person.bar) and _are_goods(person.get("pack") if person.get("pack") is Array else [])) and land.builds.values().all(func(build): return _are_goods(build.get("slots", [])) and build.get("rubbish", []) is Array and _are_goods(build.get("rubbish", [])) and build.get("is_private", false) is bool and Storing.is_sound(build.get("takes")))
		and found.places.has_all(land.people.keys()) and found.tokens.has_all(land.people.keys()))


static func _are_goods(slots: Array) -> bool:
	return slots.all(func(slot): return slot == null or Things.ITEMS.has(slot.item))


# For someone who joined.

func _step_player(seconds: float) -> void:
	_quiet += minf(seconds, Link.LONGEST_QUIET_STEP)
	if is_in():
		Making.run_down(state, seconds)
	if me == "":
		_join_seconds_left -= seconds
		if _join_seconds_left <= 0.0:
			_give_up(CANT_REACH)
	elif _is_time("places", seconds, PLACE_SECONDS) and _places.has(me):
		_link.send([Link.HOST], "place", _places[me])


func _give_up(why: String) -> void:
	leave()
	could_not_join.emit(why)


# What arrives.

func _new_link() -> Link:
	var link := Link.new()
	link.opened.connect(_on_opened)
	link.closed.connect(_on_closed)
	link.arrived.connect(_on_arrived)
	return link


func _on_opened(peer: int) -> void:
	if is_host():
		var house := _link.house_of(peer)
		if _strangers.keys().filter(func(other): return _link.house_of(other) == house).size() >= MOST_AT_DOOR:
			_link.cut(peer)
		else:
			_strangers[peer] = {"seconds": STRANGER_SECONDS}
	else:
		_link.send([Link.HOST], "hello", {"version": version, "token": _my_token, "look": _my_look})


func _on_closed(peer: int, on_purpose: bool) -> void:
	if is_host():
		_strangers.erase(peer)
		_pings.erase(peer)
		var player: Variant = _peer_of.find_key(peer)
		if player != null:
			_peer_of.erase(player)
			_forget_pings(player, peer)
			world.go_away(player)
	elif me == "":
		_give_up(CANT_REACH)
	else:
		leave()
		lost_host.emit(on_purpose)


func _on_arrived(peer: int, kind: String, body: Dictionary) -> void:
	if is_host():
		_hear_player(peer, kind, body)
	else:
		_hear_host(kind, body)


func _hear_player(peer: int, kind: String, body: Dictionary) -> void:
	if kind == "hello":
		_meet(peer, body)
		return
	if kind == "knock":
		_hear_knock(peer, body)
		return
	var player: Variant = _peer_of.find_key(peer)
	if player == null:
		return
	match kind:
		"pong":
			_hear_pong(peer, player, body.id)
		"got_hill":
			if _hill_for.has(peer):
				_hill_for[peer].on_the_way -= 1
		"request":
			var tag: String = body.tag.left(MOST_TAG) if body.get("tag") is String else ""
			_link.send([peer], "answer", {"action": body.action, "why": world.request(player, body.action, body.args), "tag": tag})
		"place":
			if not body.position.is_finite() or not is_finite(body.facing) or not _is_where_now(player, body.position, body.moves):
				return
			var at: Vector2 = body.position
			if Homestead.where_of(state, player) == Town.STOP:
				at = at.clamp(Vector2(0.0, -Plot.WANDERS), Vector2(Plot.SIZE))
			var place := {
				"position": at, "facing": wrapf(body.facing, -PI, PI),
				"held": body.held if _CAN_HOLD.has(body.held) else "", "work": body.work if body.work in Messages.WORK else "",
			}
			_places[player] = place.merged({"moves": body.moves})
			world.stand(player, place.position)
			world.idlers.heard_working(player, place.work)
			world.digging.face(player, place.facing, place.held)
			player_moved.emit(player, place)


func _hear_host(kind: String, body: Dictionary) -> void:
	_quiet = 0.0
	match kind:
		"refused":
			_give_up(body.why)
		"door":
			if me == "" and not _is_answered:
				_is_answered = true
				_join_seconds_left = maxf(_join_seconds_left, WELCOME_SECONDS)
			if me == "":
				_link.send([Link.HOST], "knock", {"kind": _secret.kind, "proof": Door.proof(_secret.kind, _secret.secret, body.salt)})
		"welcome":
			_party = body.party
			_steam_host = body.steam_host
			is_new_here = body.is_new
			state = body.state
			# Anything counted up from another land, or this one as it was, is out of date.
			Pipes.changed()
			Mine.use(state.mine.hill, state.mine.layers)
			MineState.show_stops(state.mine)
			# The host's clock, for reading how old food is, until its clock changes come.
			Ages.set_clock(state)
			me = body.player
			_places[me] = {"position": body.position, "facing": body.facing, "held": "", "work": "", "moves": state.people[me].get("moves", 0)}
			_waits_for_hill = true
			joined.emit(body.position, body.facing)
		"changes":
			_hear_changes(body.changes)
		"hill":
			if is_in():
				_hear_hill(body)
		"answer":
			answer_tag = body.tag if body.get("tag") is String else ""
			answered.emit(body.action, body.why)
		"places":
			if is_in():
				var places := places_from(body.places, state.people.keys())
				for player in places:
					if player != me:
						player_moved.emit(player, places[player])
		"traffic":
			traffic_moved.emit(body)
		"ping":
			_link.send([Link.HOST], "pong", {"id": body.id})
		"latencies":
			_host_name = body.host
			_latencies = body.of
		"doings":
			_doings = body.of
		"kicked":
			if is_in():
				leave()
				was_kicked = true
				lost_host.emit(true)
		"invite_only":
			if body.on != _host_invite_only:
				_host_invite_only = body.on
				invite_only_changed.emit()


func _hear_changes(changes: Array) -> void:
	var link := _link
	for change in changes:
		if _link != link or not is_in():
			return
		if _waits_for_hill and change.do == "mine" and change.field in ["hill", "landings", "winding"]:
			if not is_new_hill(change):
				_since_hill.append(change)
				continue
			_waits_for_hill = false
			_since_hill.clear()
		Homestead.apply(state, change)
		changed.emit(change)


# Some more of the hill, as it was when I came in. What's happened to it since waits until it's all here, then happens in the same order as it
# did on the host's PC, so it comes out the same.
func _hear_hill(body: Dictionary) -> void:
	_link.send([Link.HOST], "got_hill")
	if not _waits_for_hill:
		return
	var blocks := Hill.unpack_blocks(body.hill)
	var layers := Hill.unpack_blocks(body.layers)
	for block: Vector2i in blocks:
		Homestead.apply(state, {"do": "mine", "field": "hill", "block": block, "value": blocks[block], "layers": layers[block]})
	state.mine.old.merge(body.old)
	# Anything that's been done to one since is here already, and stays.
	state.mine.deposits.merge(body.deposits)
	if body.is_last:
		_waits_for_hill = false
		var since := _since_hill.duplicate()
		_since_hill.clear()
		# The way to a landing couldn't be worked out till its tunnel was here.
		MineState.show_stops(state.mine)
		_hear_changes(since)


func _is_time(what: String, seconds: float, every: float) -> bool:
	_waits[what] = _waits.get(what, 0.0) - seconds
	if _waits[what] > 0.0:
		return false
	_waits[what] = every
	return true
