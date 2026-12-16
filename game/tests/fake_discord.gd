extends RefCounted

# A pretend Discord app for tests: answers what's sent like the real one, and can say someone clicked Join.

var sent: Array = []
var events: Array = []
var is_gone := false
var _lock := Mutex.new()
var _to_read := PackedByteArray()


func store_buffer(bytes: PackedByteArray) -> void:
	_lock.lock()
	var op := bytes.decode_s32(0)
	var body: Dictionary = JSON.parse_string(bytes.slice(8).get_string_from_utf8())
	sent.append({"op": op, "body": body})
	if not is_gone:
		for event in events:
			_say(DiscordWire.FRAME, event)
		events.clear()
		match op:
			DiscordWire.HANDSHAKE:
				_say(DiscordWire.FRAME, {"cmd": "DISPATCH", "evt": "READY", "data": {"v": 1}})
			DiscordWire.FRAME:
				_say(DiscordWire.FRAME, {"cmd": body.cmd, "evt": null, "nonce": body.nonce, "data": {}})
			DiscordWire.PING:
				_say(DiscordWire.PONG, body)
	_lock.unlock()


func _say(op: int, body: Dictionary) -> void:
	_to_read.append_array(DiscordWire.frame(op, body))


func get_buffer(length: int) -> PackedByteArray:
	_lock.lock()
	var out := _to_read.slice(0, length)
	_to_read = _to_read.slice(length)
	_lock.unlock()
	return out


func flush() -> void:
	pass


func get_error() -> Error:
	return OK


func close() -> void:
	pass


func commands() -> Array:
	_lock.lock()
	var out := sent.filter(func(one): return one.op == DiscordWire.FRAME).map(func(one): return one.body.get("cmd", ""))
	_lock.unlock()
	return out


func last_activity() -> Variant:
	_lock.lock()
	var sets := sent.filter(func(one): return one.body.get("cmd", "") == "SET_ACTIVITY")
	_lock.unlock()
	return null if sets.is_empty() else sets[-1].body.args.get("activity")
