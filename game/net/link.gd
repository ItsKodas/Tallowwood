class_name Link
extends RefCounted

# The connection between PCs. It carries Messages, notices who has gone quiet, and cuts off
# anyone who breaks the limits. Session decides what the messages mean.
# The messages themselves travel by routes: EnetRoute, straight to an address and port, and SteamRoute, through Steam's
# relays. A host can have both at once. Each connection on any route gets
# its own number, so Session never knows which way someone came.

signal opened(peer: int)
# on_purpose is true if they said they were leaving.
signal closed(peer: int, on_purpose: bool)
signal arrived(peer: int, kind: String, body: Dictionary)
signal too_fast(peer: int, kind: String)

const HOST := 1
const QUIET_SECONDS := 8.0
const HEARTBEAT_SECONDS := 1.0
# If this PC freezes, the others weren't quiet. They just haven't been heard yet.
const LONGEST_QUIET_STEP := 1.0
# All kinds together. Well above what piles up during a hiccup.
const FLOOD_PER_SECOND := 400

# For net_check only: seconds to hold back every message.
var delay := 0.0
# By kind: {count, bytes, biggest}.
var sent := {}

var _routes: Array = []
var _is_host := false
var _is_open := false
# By number. The host is 1, and each connection gets the next number, never a used one. Each is {route, handle, quiet,
# since, counts, total}.
var _peers := {}
# Each route's {handle: number}.
var _numbers := {}
var _last_number := HOST
var _held_back: Array[Dictionary] = []
var _clock := 0.0
var _next_heartbeat := HEARTBEAT_SECONDS


func host(port: int) -> Error:
	_is_host = true
	var route := EnetRoute.new()
	var error := route.host(port)
	if error == OK:
		_add(route)
	return error


func join(address: String, port: int) -> Error:
	var route := EnetRoute.new()
	var error := route.join(address, port)
	if error == OK:
		_add(route)
	return error


# For the host: Steam friends can come in through Steam too, with or without host(port).
func host_steam(app: SteamApp) -> Error:
	_is_host = true
	var route := SteamRoute.listening(app)
	if route == null:
		return ERR_CANT_CREATE
	_add(route)
	return OK


func join_steam(app: SteamApp, host_id: int) -> Error:
	var route := SteamRoute.joining(app, host_id)
	if route == null:
		return ERR_CANT_CONNECT
	_add(route)
	return OK


func _add(route: Variant) -> void:
	_routes.append(route)
	_numbers[route] = {}
	_is_open = true


func is_open() -> bool:
	return _is_open


func routes() -> Array:
	return _routes


func has_enet() -> bool:
	return _routes.any(func(route): return route is EnetRoute)


# The Steam ID someone came by, or 0 if they didn't come through Steam.
func steam_id_of(peer: int) -> int:
	if not _peers.has(peer) or not _peers[peer].route is SteamRoute:
		return 0
	return _peers[peer].route.id_of(_peers[peer].handle)


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	for route in _routes:
		route.close()
	_routes.clear()
	_numbers.clear()
	_peers.clear()
	_held_back.clear()


func step(seconds: float) -> void:
	_clock += seconds
	_next_heartbeat -= seconds
	if _next_heartbeat <= 0.0:
		_next_heartbeat = HEARTBEAT_SECONDS
		send(_peers.keys(), "here")
	_send_held_back()
	_hear()
	_lose_the_quiet(seconds)


func send(peers: Array, kind: String, body := {}) -> void:
	if peers.is_empty():
		return
	var bytes := Messages.pack(kind, body)
	for peer in peers:
		if delay > 0.0:
			_held_back.append({"at": _clock + delay, "peer": peer, "kind": kind, "bytes": bytes})
		else:
			_put(peer, kind, bytes)


# Where this one's connected from: a house for addresses, or a Steam account.
func house_of(peer: int) -> String:
	if not _peers.has(peer):
		return ""
	return _peers[peer].route.house_of(_peers[peer].handle)


func flush() -> void:
	for route in _routes:
		route.flush()


# Drops someone without telling Session, which already knows.
func cut(peer: int) -> void:
	if _peers.has(peer):
		var known: Dictionary = _peers[peer]
		known.route.drop(known.handle)
		_numbers[known.route].erase(known.handle)
		_peers.erase(peer)


# Everything since the last call, with the headers the internet connection carries too.
func take_bytes_on_the_wire() -> int:
	var out := 0
	for route in _routes:
		out += route.take_bytes_sent()
	return out


# Closing in the middle is safe: whatever's left is never looked at.
func _hear() -> void:
	for route in _routes.duplicate():
		if not _is_open or not route in _routes:
			return
		for news in route.poll():
			if not _is_open:
				return
			match news[0]:
				"opened":
					_meet(route, news[1])
				"closed":
					_say_goodbye(route, news[1], news[2])
				"arrived":
					var number: int = _numbers[route].get(news[1], 0)
					if _peers.has(number):
						_receive(number, news[2])


func _meet(route: Variant, handle: Variant) -> void:
	if _is_host:
		_last_number += 1
	_numbers[route][handle] = _last_number
	_peers[_last_number] = {"route": route, "handle": handle, "quiet": 0.0, "since": _clock, "counts": {}, "total": 0}
	opened.emit(_last_number)


# The host may also go away before it was ever reached.
func _say_goodbye(route: Variant, handle: Variant, on_purpose: bool) -> void:
	var number: int = _numbers[route].get(handle, 0 if _is_host else HOST)
	_numbers[route].erase(handle)
	if _peers.erase(number) or not _is_host:
		closed.emit(number, on_purpose)


func _receive(peer: int, bytes: PackedByteArray) -> void:
	var from := Messages.FROM_PLAYER if _is_host else Messages.FROM_HOST
	var kind := Messages.kind_of(bytes, from)
	_peers[peer].quiet = 0.0
	var pace := _pace(peer, kind) if _is_host else "fine"
	if pace == "too fast":
		too_fast.emit(peer, kind)
		return
	var body: Variant = null if pace == "flood" else Messages.open(bytes, from)
	if body == null:
		_lose(peer)
	else:
		arrived.emit(peer, kind, body)


# Checked before opening a message, so sending lots of them costs the host next to nothing.
func _pace(peer: int, kind: String) -> String:
	var traffic: Dictionary = _peers[peer]
	if _clock - traffic.since >= 1.0:
		traffic.merge({"since": _clock, "counts": {}, "total": 0}, true)
	traffic.total += 1
	traffic.counts[kind] = traffic.counts.get(kind, 0) + 1
	if traffic.total > FLOOD_PER_SECOND:
		return "flood"
	return "too fast" if kind != "" and traffic.counts[kind] > Messages.KINDS[kind].per_second else "fine"


func _lose_the_quiet(seconds: float) -> void:
	for peer in _peers.keys():
		if not _peers.has(peer):
			continue
		_peers[peer].quiet += minf(seconds, LONGEST_QUIET_STEP)
		if _peers[peer].quiet >= QUIET_SECONDS:
			_lose(peer)


func _lose(peer: int) -> void:
	if _peers.has(peer):
		cut(peer)
		closed.emit(peer, false)


func _send_held_back() -> void:
	while not _held_back.is_empty() and _held_back[0].at <= _clock:
		var next: Dictionary = _held_back.pop_front()
		_put(next.peer, next.kind, next.bytes)


func _put(peer: int, kind: String, bytes: PackedByteArray) -> void:
	if not _peers.has(peer):
		return
	_peers[peer].route.send(_peers[peer].handle, bytes, Messages.KINDS[kind].get("latest_only", false))
	var tally: Dictionary = sent.get_or_add(kind, {"count": 0, "bytes": 0, "biggest": 0})
	tally.count += 1
	tally.bytes += bytes.size()
	tally.biggest = maxi(tally.biggest, bytes.size())
