class_name Discord
extends Node

# Tells the Discord app on this PC what I'm doing, and hears when someone clicked Join. One thread alone talks to
# Discord, because on Windows a read that's waiting would hold up a write from anywhere else. It only reads when an
# answer's due: after each thing it sends, and after a ping every PING_SECONDS, which is also when it finds out that
# someone joined. Without Discord, nothing happens, and it tries again every RETRY_SECONDS.

signal join_asked(secret: String)

const RETRY_SECONDS := 30.0
const PING_SECONDS := 1.0
const PIPES := 10
const STOP_MSEC := 300

# Workers still waiting on Discord when they were stopped, with their threads. Kept, so neither is freed while running.
static var _left_running: Array = []

# Gives something with store_buffer, get_buffer, flush, get_error and close, or null. Tests give a pretend Discord.
var opener: Callable = Discord.open_pipe

var _worker: Worker = null
var _thread: Thread
var _is_on := true
# Wanted before the thread's started, as in tests that set things up first.
var _first: Variant = null
var _has_first := false


func _ready() -> void:
	start()


func _exit_tree() -> void:
	stop()


func start() -> void:
	if _thread != null:
		return
	_worker = Worker.new(opener)
	if _has_first:
		_worker.want(_first)
	_thread = Thread.new()
	_thread.start(_worker.work)


# Quick, even if Discord's slow to answer: a read that's waiting can't be stopped, so then the worker's left to finish
# by itself, and quitting doesn't wait for it.
func stop() -> void:
	if _thread == null:
		return
	_worker.stop()
	var until := Time.get_ticks_msec() + STOP_MSEC
	while _thread.is_alive() and Time.get_ticks_msec() < until:
		OS.delay_msec(5)
	if _thread.is_alive():
		_left_running.append([_thread, _worker])
	else:
		_thread.wait_to_finish()
	_thread = null
	_worker = null


# now is for DiscordWire.activity_for. Only a change is sent.
func show_now(now: Dictionary) -> void:
	_want(DiscordWire.activity_for(now) if _is_on else null)


# Off clears what's shown, and Join stops doing anything.
func set_on(on: bool) -> void:
	_is_on = on
	if not on:
		_want(null)


func is_on() -> bool:
	return _is_on


func _want(activity: Variant) -> void:
	if _worker == null:
		_first = activity
		_has_first = true
	else:
		_worker.want(activity)


func _process(_delta: float) -> void:
	if _worker == null:
		return
	for secret in _worker.take_joins():
		if _is_on and secret != "":
			join_asked.emit(secret)


static func open_pipe() -> Variant:
	for i in PIPES:
		var pipe := FileAccess.open("\\\\?\\pipe\\discord-ipc-%d" % i, FileAccess.READ_WRITE)
		if pipe != null:
			return pipe
	return null


# So Discord can start the game when someone clicks Join before it's open: what goes in the registry, as a .reg file,
# which keeps the exe's path exactly as it is, spaces and all.
static func launch_entry(exe: String) -> String:
	var key := "HKEY_CURRENT_USER\\Software\\Classes\\discord-%s" % DiscordWire.APP_ID
	var path := exe.replace("/", "\\").replace("\\", "\\\\").replace("\"", "\\\"")
	return "\r\n".join([
		"Windows Registry Editor Version 5.00", "",
		"[%s]" % key, "@=\"URL:Run game %s protocol\"" % DiscordWire.APP_ID, "\"URL Protocol\"=\"\"", "",
		"[%s\\DefaultIcon]" % key, "@=\"%s\"" % path, "",
		"[%s\\shell\\open\\command]" % key, "@=\"\\\"%s\\\"\"" % path, "", ""])


# Only in the real game, never from the editor or tests. Gives reg's exit code.
static func register_launch(exe: String) -> int:
	var file_path := OS.get_user_data_dir().path_join("discord_launch.reg")
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return -1
	# reg wants it in UTF-16, with the mark that says so.
	file.store_buffer(PackedByteArray([0xFF, 0xFE]) + launch_entry(exe).to_utf16_buffer())
	file.close()
	var code := OS.execute("reg", ["import", file_path.replace("/", "\\")])
	DirAccess.remove_absolute(file_path)
	return code


# Everything the thread uses, so nothing of it goes when the node does.
class Worker:
	extends RefCounted

	var _opener: Callable
	var _lock := Mutex.new()
	var _running := true
	# What's wanted on show, null for nothing, and which change it is. Only under _lock.
	var _wanted: Variant = null
	var _version := 0
	var _joins: Array[String] = []

	func _init(opener: Callable) -> void:
		_opener = opener

	func want(activity: Variant) -> void:
		_lock.lock()
		if activity != _wanted or _version == 0:
			_wanted = activity
			_version += 1
		_lock.unlock()

	func stop() -> void:
		_lock.lock()
		_running = false
		_lock.unlock()

	func take_joins() -> Array[String]:
		_lock.lock()
		var out := _joins.duplicate()
		_joins.clear()
		_lock.unlock()
		return out

	func _is_running() -> bool:
		_lock.lock()
		var out := _running
		_lock.unlock()
		return out

	func work() -> void:
		var pipe: Variant = null
		var sent := 0
		var retry_at := 0
		var talked := 0
		var pings := 0
		if OS.has_feature("template"):
			Discord.register_launch(OS.get_executable_path())
		while _is_running():
			var now := Time.get_ticks_msec()
			if pipe == null:
				if now >= retry_at:
					pipe = _opener.call()
					if pipe != null and not _hello(pipe):
						pipe.close()
						pipe = null
					sent = 0
					talked = now
					retry_at = now + int(RETRY_SECONDS * 1000.0)
				if pipe == null:
					OS.delay_msec(50)
				continue
			_lock.lock()
			var version := _version
			var wanted: Variant = _wanted
			_lock.unlock()
			var ok := true
			if version != sent:
				var args := {"pid": OS.get_process_id()}
				if wanted != null:
					args.activity = wanted
				ok = _ask(pipe, {"cmd": "SET_ACTIVITY", "args": args, "nonce": "set%d" % version})
				sent = version
				talked = now
			elif now - talked >= int(PING_SECONDS * 1000.0):
				pings += 1
				ok = _send(pipe, DiscordWire.PING, {"n": pings}) and _wait_for(pipe, DiscordWire.PONG, "")
				talked = now
			else:
				OS.delay_msec(50)
			if not ok:
				pipe.close()
				pipe = null
				retry_at = Time.get_ticks_msec() + int(RETRY_SECONDS * 1000.0)
		if pipe != null:
			_send(pipe, DiscordWire.CLOSE, {})
			pipe.close()

	func _hello(pipe: Variant) -> bool:
		if not _send(pipe, DiscordWire.HANDSHAKE, {"v": 1, "client_id": DiscordWire.APP_ID}):
			return false
		var ready := _read(pipe)
		if ready.op != DiscordWire.FRAME or ready.body.get("evt") != "READY":
			return false
		return _ask(pipe, {"cmd": "SUBSCRIBE", "evt": "ACTIVITY_JOIN", "nonce": "join"})

	func _send(pipe: Variant, op: int, body: Dictionary) -> bool:
		pipe.store_buffer(DiscordWire.frame(op, body))
		pipe.flush()
		return pipe.get_error() == OK

	# Sends a command and reads up to its answer.
	func _ask(pipe: Variant, body: Dictionary) -> bool:
		return _send(pipe, DiscordWire.FRAME, body) and _wait_for(pipe, DiscordWire.FRAME, body.nonce)

	# Reads until op comes back, with the nonce if there is one. A join on the way is kept for the main thread, and a
	# ping from Discord is answered. False if Discord's gone.
	func _wait_for(pipe: Variant, op: int, nonce: String) -> bool:
		for i in 32:
			var said := _read(pipe)
			match said.op:
				-1, DiscordWire.CLOSE:
					return false
				DiscordWire.PING:
					if not _send(pipe, DiscordWire.PONG, said.body):
						return false
					continue
			var secret := DiscordWire.join_secret_from(said.body)
			if secret != "":
				_lock.lock()
				_joins.append(secret)
				_lock.unlock()
				continue
			if said.op == op and (nonce == "" or said.body.get("nonce") == nonce):
				return true
		return false

	# {op, body}, with op -1 if it's cut short.
	func _read(pipe: Variant) -> Dictionary:
		var head: PackedByteArray = pipe.get_buffer(8)
		if head.size() < 8:
			return {"op": -1, "body": {}}
		var length := head.decode_s32(4)
		if length < 0 or length > 1 << 20:
			return {"op": -1, "body": {}}
		var bytes: PackedByteArray = pipe.get_buffer(length)
		if bytes.size() < length:
			return {"op": -1, "body": {}}
		var body: Variant = JSON.parse_string(bytes.get_string_from_utf8())
		return {"op": head.decode_s32(0), "body": body if body is Dictionary else {}}
