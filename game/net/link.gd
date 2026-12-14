class_name Link
extends RefCounted

# The connection between PCs. It carries Messages, notices who has gone quiet, and cuts off
# anyone who breaks the limits. Session decides what the messages mean.
# It uses ENetConnection because ENetMultiplayerPeer closes everything after one failed send, and Windows
# refuses to send while Wi-Fi reconnects.

signal opened(peer: int)
# on_purpose is true if they said they were leaving.
signal closed(peer: int, on_purpose: bool)
signal arrived(peer: int, kind: String, body: Dictionary)
signal too_fast(peer: int, kind: String)

const HOST := 1
# Far more than can play, because ones that never finish connecting take up a place for half a minute.
const MOST_CONNECTIONS := 256
const QUIET_SECONDS := 8.0
const HEARTBEAT_SECONDS := 1.0
# If this PC freezes, the others weren't quiet. They just haven't been heard yet.
const LONGEST_QUIET_STEP := 1.0
# All kinds together. Well above what piles up during a hiccup.
const FLOOD_PER_SECOND := 400
# ENet must not give up before QUIET_SECONDS does.
const ENET_TIMEOUT_MSEC := [32, 12000, 30000]
const LEAVING := 1
const UDP_HEADER_BYTES := 28
const CHANNELS := 2
const RELIABLE_CHANNEL := 0
const LATEST_ONLY_CHANNEL := 1
const MOST_EVENTS_PER_STEP := 5000

# For net_check only: seconds to hold back every message.
var delay := 0.0
# By kind: {count, bytes, biggest}.
var sent := {}

var _enet := ENetConnection.new()
var _is_host := false
var _is_open := false
# By number. The host is 1, and each connection gets the next number, never a used one.
var _peers := {}
var _last_number := HOST
var _held_back: Array[Dictionary] = []
var _clock := 0.0
var _next_heartbeat := HEARTBEAT_SECONDS


func host(port: int) -> Error:
	_is_host = true
	var error := _enet.create_host_bound("*", port, MOST_CONNECTIONS, CHANNELS)
	_is_open = error == OK
	return error


func join(address: String, port: int) -> Error:
	var error := _enet.create_host(1, CHANNELS)
	if error != OK:
		return error
	var enet_peer := _enet.connect_to_host(address, port, CHANNELS)
	if enet_peer == null:
		_enet.destroy()
		return ERR_CANT_RESOLVE
	enet_peer.callv("set_timeout", ENET_TIMEOUT_MSEC)
	_is_open = true
	return OK


func is_open() -> bool:
	return _is_open


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	for enet_peer in _enet.get_peers():
		if enet_peer.is_active():
			enet_peer.peer_disconnect_now(LEAVING)
	_peers.clear()
	_held_back.clear()
	_enet.destroy()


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


# Where this one's connected from. Everyone in one house is the same, and so is a whole network of the newer, longer kind.
func house_of(peer: int) -> String:
	if not _peers.has(peer):
		return ""
	var address: String = _peers[peer].enet_peer.get_remote_address()
	return address if not address.contains(":") else ":".join(address.split(":").slice(0, 4))


func flush() -> void:
	if _is_open:
		_enet.flush()


# Drops someone without telling Session, which already knows.
func cut(peer: int) -> void:
	if _peers.has(peer):
		_peers[peer].enet_peer.peer_disconnect_now()
		_peers.erase(peer)


# Everything since the last call, with the headers the internet connection carries too.
func take_bytes_on_the_wire() -> int:
	if not _is_open:
		return 0
	var packets := _enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS)
	return int(_enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) + packets * UDP_HEADER_BYTES)


# One event at a time, so closing in the middle is safe. After a failed send the rest still get their turn.
func _hear() -> void:
	var failures := 0
	for i in MOST_EVENTS_PER_STEP:
		if not _is_open:
			return
		var news := _enet.service()
		match news[0]:
			ENetConnection.EVENT_NONE:
				return
			ENetConnection.EVENT_ERROR:
				failures += 1
				if failures > MOST_CONNECTIONS:
					return
			ENetConnection.EVENT_CONNECT:
				_meet(news[1])
			ENetConnection.EVENT_DISCONNECT:
				_say_goodbye(news[1], news[2] == LEAVING)
			ENetConnection.EVENT_RECEIVE:
				var bytes: PackedByteArray = news[1].get_packet()
				if _peers.has(_number_of(news[1])):
					_receive(_number_of(news[1]), bytes)


func _meet(enet_peer: ENetPacketPeer) -> void:
	if _is_host:
		_last_number += 1
	enet_peer.set_meta("number", _last_number)
	enet_peer.callv("set_timeout", ENET_TIMEOUT_MSEC)
	_peers[_last_number] = {"enet_peer": enet_peer, "quiet": 0.0, "since": _clock, "counts": {}, "total": 0}
	opened.emit(_last_number)


# The host may also go away before it was ever reached.
func _say_goodbye(enet_peer: ENetPacketPeer, on_purpose: bool) -> void:
	if _peers.erase(_number_of(enet_peer)) or not _is_host:
		closed.emit(_number_of(enet_peer), on_purpose)


static func _number_of(enet_peer: ENetPacketPeer) -> int:
	return enet_peer.get_meta("number", HOST)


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
	if Messages.KINDS[kind].get("latest_only", false):
		_peers[peer].enet_peer.send(LATEST_ONLY_CHANNEL, bytes, 0)
	else:
		_peers[peer].enet_peer.send(RELIABLE_CHANNEL, bytes, ENetPacketPeer.FLAG_RELIABLE)
	var tally: Dictionary = sent.get_or_add(kind, {"count": 0, "bytes": 0, "biggest": 0})
	tally.count += 1
	tally.bytes += bytes.size()
	tally.biggest = maxi(tally.biggest, bytes.size())
