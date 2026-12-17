extends RefCounted

# Pretend Steam accounts that can reach each other through pretend relays, for tests. Each app(id) is a pretend GodotSteam
# singleton (fake_steam.gd) for that account. Nothing here reaches Steam.

const FAKE := preload("res://tests/fake_steam.gd")
const MOST_MESSAGE_BYTES := 524288
const CONNECTING := 1
const CONNECTED := 3
const CLOSED_BY_PEER := 4
const PROBLEM_HERE := 5

var _apis := {}
var _next_handle := 100
# By handle: {owner, id (the other end's), other (its handle), socket, state, inbox}
var conns := {}
# By socket: owner id.
var sockets := {}
# Every send is refused while this is on.
var refusing := false


func app(id: int) -> Object:
	var api := FAKE.new()
	api.id = id
	api.net = self
	_apis[id] = api
	return api


func new_handle() -> int:
	_next_handle += 1
	return _next_handle


func listen(owner: int) -> int:
	var socket := new_handle()
	sockets[socket] = owner
	return socket


func stop_listening(socket: int) -> bool:
	return sockets.erase(socket)


func connect_from(owner: int, to: int, _port: int) -> int:
	var socket: int = sockets.find_key(to) if sockets.values().has(to) else 0
	var mine := new_handle()
	conns[mine] = {"owner": owner, "id": to, "other": 0, "socket": 0, "state": CONNECTING, "inbox": []}
	if socket == 0 or not _apis.has(to):
		_close(mine, PROBLEM_HERE, 0)
		return mine
	var theirs := new_handle()
	conns[theirs] = {"owner": to, "id": owner, "other": mine, "socket": socket, "state": CONNECTING, "inbox": []}
	conns[mine].other = theirs
	_tell(theirs, 0)
	return mine


func accept(handle: int) -> int:
	if not conns.has(handle) or conns[handle].state != CONNECTING:
		return 2
	var other: int = conns[handle].other
	for end in [handle, other]:
		conns[end].state = CONNECTED
		_tell(end, CONNECTING)
	return 1


func close(handle: int, reason: int) -> bool:
	if not conns.has(handle):
		return false
	var other: int = conns[handle].other
	conns.erase(handle)
	if conns.has(other):
		_close(other, CLOSED_BY_PEER, reason)
	return true


func send(handle: int, bytes: PackedByteArray, flags: int) -> Dictionary:
	# Steam's queue is full, as with a friend whose line can't keep up.
	if refusing:
		return {"result": 25, "message_number": -1}
	if bytes.size() > MOST_MESSAGE_BYTES:
		return {"result": 8, "message_number": -1}
	if not conns.has(handle) or conns[handle].state != CONNECTED:
		return {"result": 3, "message_number": -1}
	var other: int = conns[handle].other
	if conns.has(other):
		conns[other].inbox.append({"payload": bytes, "identity": conns[handle].owner, "connection": other, "flags": flags})
	return {"result": 1, "message_number": 1}


func receive(handle: int, most: int) -> Array:
	if not conns.has(handle):
		return []
	var inbox: Array = conns[handle].inbox
	var out := inbox.slice(0, most)
	conns[handle].inbox = inbox.slice(most)
	return out


# As if Steam closed on that PC: every connection it had ends, at both ends, and not on purpose.
func vanish(id: int) -> void:
	for handle in conns.keys():
		if conns.has(handle) and conns[handle].owner == id:
			var other: int = conns[handle].other
			_close(handle, PROBLEM_HERE, 0)
			if conns.has(other):
				_close(other, PROBLEM_HERE, 0)


func _close(handle: int, state: int, reason: int) -> void:
	var old: int = conns[handle].state
	conns[handle].state = state
	conns[handle].end_reason = reason
	_tell(handle, old)


func _tell(handle: int, old: int) -> void:
	var conn: Dictionary = conns[handle]
	_apis[conn.owner].pending.append([handle, {"identity": conn.id, "listen_socket": conn.socket, "connection_state": conn.state, "end_reason": conn.get("end_reason", 0)}, old])
