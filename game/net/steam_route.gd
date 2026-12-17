class_name SteamRoute
extends RefCounted

# One way for Link's messages to travel: through Steam's relays, to and from a Steam account, with no address or port to
# open. Each connection is Steam's own number for it, which Link calls a handle. It has the same calls as EnetRoute.
#
# Steam won't take a message over 512 KB, and a welcome can be bigger, so each message starts with one byte: whole, a part
# with more to come, or the last part. Parts only go reliably, which Steam keeps in order.

const WHOLE := 0
const PART := 1
const LAST := 2
const PART_BYTES := 500000
# Past this, someone's sending more than any message could be, and is cut off.
const MOST_JOINED_BYTES := 2097152
# A rough count of what Steam adds to each message, for take_bytes_sent.
const HEADER_BYTES := 40

var _app: SteamApp
var _socket := -1
# By handle: {id, is_open, joined: PackedByteArray}
var _conns := {}
var _is_open := true
var _sent := 0
# Connections Steam wouldn't take a reliable message for, to let go of at the next poll. ENet would have queued it, but
# Steam drops it, and a friend who missed a change would carry on in a different world.
var _refused: Array[int] = []


# For the host: lets Steam friends in. null if Steam won't.
static func listening(app: SteamApp) -> SteamRoute:
	var socket := app.listen()
	if socket < 0:
		return null
	var out := SteamRoute.new()
	out._app = app
	out._socket = socket
	return out


# For a friend: a connection to the host's Steam account. Whether it worked comes later, as with an address.
static func joining(app: SteamApp, host_id: int) -> SteamRoute:
	var conn := app.connect_to(host_id)
	if conn < 0:
		return null
	var out := SteamRoute.new()
	out._app = app
	out._conns[conn] = {"id": host_id, "is_open": false, "joined": PackedByteArray()}
	return out


func is_open() -> bool:
	return _is_open


# The Steam account at the other end, or 0.
func id_of(handle: Variant) -> int:
	return _conns[handle].id if _conns.has(handle) else 0


# The same events as EnetRoute.poll.
func poll() -> Array:
	var out := []
	if not _is_open:
		return out
	for conn in _refused:
		if _conns.has(conn):
			_cut(conn, out)
	_refused.clear()
	_app.run_callbacks()
	for change in _app.take_changes():
		var conn: int = change.conn
		if not _conns.has(conn):
			if change.state == "asking" and _socket >= 0 and change.socket == _socket and _app.accept(conn):
				_conns[conn] = {"id": change.id, "is_open": false, "joined": PackedByteArray()}
			continue
		match change.state:
			"open":
				if not _conns[conn].is_open:
					_conns[conn].is_open = true
					out.append(["opened", conn])
			"closed":
				_conns.erase(conn)
				# Steam keeps a closed one until it's told to let go.
				_app.close(conn, false)
				out.append(["closed", conn, change.on_purpose])
	for conn in _conns.keys():
		if _conns.has(conn) and _conns[conn].is_open:
			_hear(conn, out)
	return out


func _hear(conn: int, out: Array) -> void:
	for bytes in _app.receive(conn):
		if not _conns.has(conn):
			return
		if bytes.is_empty() or bytes[0] > LAST:
			_cut(conn, out)
			return
		if bytes[0] == WHOLE:
			out.append(["arrived", conn, bytes.slice(1)])
			continue
		var known: Dictionary = _conns[conn]
		known.joined.append_array(bytes.slice(1))
		if known.joined.size() > MOST_JOINED_BYTES:
			_cut(conn, out)
			return
		if bytes[0] == LAST:
			out.append(["arrived", conn, known.joined])
			known.joined = PackedByteArray()


func _cut(conn: int, out: Array) -> void:
	drop(conn)
	out.append(["closed", conn, false])


func send(handle: Variant, bytes: PackedByteArray, latest_only: bool) -> void:
	if not _conns.has(handle):
		return
	if latest_only or bytes.size() < PART_BYTES:
		_put(handle, PackedByteArray([WHOLE]) + bytes, not latest_only)
		return
	for at in range(0, bytes.size(), PART_BYTES):
		var is_last := at + PART_BYTES >= bytes.size()
		if not _put(handle, PackedByteArray([LAST if is_last else PART]) + bytes.slice(at, at + PART_BYTES), true):
			return


# false if Steam wouldn't take something that had to arrive. Then the connection goes at the next poll.
func _put(handle: int, bytes: PackedByteArray, reliable: bool) -> bool:
	if handle in _refused:
		return false
	_sent += bytes.size() + HEADER_BYTES
	if _app.send(handle, bytes, reliable) or not reliable:
		return true
	_refused.append(handle)
	return false


func drop(handle: Variant) -> void:
	if _conns.erase(handle):
		_app.close(handle, false)


func house_of(handle: Variant) -> String:
	return "steam:%d" % _conns[handle].id if _conns.has(handle) else ""


func take_bytes_sent() -> int:
	var out := _sent
	_sent = 0
	return out


func flush() -> void:
	pass


# Tells everyone it's leaving on purpose, and lets nobody else in.
func close() -> void:
	if not _is_open:
		return
	_is_open = false
	for conn in _conns.keys():
		_app.close(conn, true)
	_conns.clear()
	if _socket >= 0:
		_app.stop_listening(_socket)
		_socket = -1
