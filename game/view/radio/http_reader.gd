class_name HttpReader
extends RefCounted

# Reads a URL over a plain TCP or TLS connection, the way radio streams are served: an HTTP/1.0 request, redirects
# followed, and the body read as it comes. Calls block until they are done or the deadline passes, so use them off
# the main thread. The deadline is a time on the Time.get_ticks_msec() clock. is_stopping is asked while waiting
# and ends the wait when it gives true.

const MAX_REDIRECTS := 5
const MAX_HEAD := 16384
const LOOKUP_MSEC := 50
const POLL_MSEC := 20

# The time (Time.get_ticks_msec()) after which reading gives up. Set by open, and can be moved by the caller.
var deadline := 0
var url := ""
# The headers of the final answer (lowercase names).
var headers := {}

var _tcp: StreamPeerTCP
var _tls: StreamPeerTLS
var _peer: StreamPeer
var _held := PackedByteArray()
var _done := true


# {code, headers (lowercase names)} from the text of a response head. The code is 0 if there is none.
static func parse_head(head: String) -> Dictionary:
	var lines := head.split("\r\n")
	var code := 0
	var parts := lines[0].strip_edges().split(" ", false)
	if parts.size() >= 2 and (parts[0].begins_with("HTTP/") or parts[0] == "ICY"):
		code = parts[1].to_int()
	var headers := {}
	for i in range(1, lines.size()):
		var colon := lines[i].find(":")
		if colon > 0:
			headers[lines[i].substr(0, colon).strip_edges().to_lower()] = lines[i].substr(colon + 1).strip_edges()
	return {"code": code, "headers": headers}


# {tls, host, port, path} of a URL. The path keeps its query.
static func split_url(address: String) -> Dictionary:
	var tls := address.begins_with("https://")
	var rest := address.substr(address.find("://") + 3) if "://" in address else address
	rest = rest.get_slice("#", 0)
	var cut := rest.length()
	for mark in ["/", "?"]:
		var found := rest.find(mark)
		if found >= 0:
			cut = mini(cut, found)
	var host := rest.substr(0, cut)
	var path := rest.substr(cut)
	if not path.begins_with("/"):
		path = "/" + path
	var port := 443 if tls else 80
	if ":" in host:
		port = host.get_slice(":", 1).to_int()
		host = host.get_slice(":", 0)
	return {"tls": tls, "host": host, "port": port, "path": path}


# OK once the final answer is 200 and the body can be read; otherwise an error. Gives up at the deadline (the clock
# time in msec) or when is_stopping says so.
func open(address: String, deadline_msec: int, is_stopping := Callable()) -> int:
	close()
	deadline = deadline_msec
	var target := address
	for _round in MAX_REDIRECTS + 1:
		var made := _request(target, is_stopping)
		if made != OK:
			close()
			return made
		var head := _read_head(is_stopping)
		if head.is_empty():
			var why := ERR_TIMEOUT if _out_of_time(is_stopping) else ERR_CONNECTION_ERROR
			close()
			return why
		var code: int = head.code
		var sent: Dictionary = head.headers
		if code in [301, 302, 303, 307, 308]:
			var where: String = sent.get("location", "")
			close()
			if where == "":
				return ERR_FILE_BAD_PATH
			target = Hls.absolute(where, target)
			continue
		if code != 200:
			close()
			return ERR_FILE_BAD_PATH
		url = target
		headers = sent
		_done = false
		return OK
	close()
	return ERR_CANT_RESOLVE


# Up to "most" bytes of the body; waits for some to come. Empty at the end, on failure, or when time is up.
func read(most: int, is_stopping := Callable()) -> PackedByteArray:
	if not _held.is_empty():
		var first := _held.slice(0, most)
		_held = _held.slice(most)
		return first
	while not _done:
		if _out_of_time(is_stopping):
			_done = true
			break
		# Take what has come first, and only then ask whether the connection is still up, so the last bytes
		# before the end are not lost.
		var got := _available(most)
		if not got.is_empty():
			return got
		if not _poll():
			_done = true
			break
		OS.delay_msec(POLL_MSEC)
	return PackedByteArray()


func is_done() -> bool:
	return _done and _held.is_empty()


func close() -> void:
	if _tls != null:
		_tls.disconnect_from_stream()
	if _tcp != null:
		_tcp.disconnect_from_host()
	_tls = null
	_tcp = null
	_peer = null
	_held = PackedByteArray()
	_done = true


func _out_of_time(is_stopping: Callable) -> bool:
	return Time.get_ticks_msec() >= deadline or (is_stopping.is_valid() and is_stopping.call())


# Connects, does TLS if needed, and sends the request.
func _request(address: String, is_stopping: Callable) -> int:
	var parts := split_url(address)
	var host: String = parts.host
	var found := _lookup(host, is_stopping)
	if found == "":
		return ERR_TIMEOUT if _out_of_time(is_stopping) else ERR_CANT_RESOLVE
	_tcp = StreamPeerTCP.new()
	if _tcp.connect_to_host(found, int(parts.port)) != OK:
		return ERR_CANT_CONNECT
	_peer = _tcp
	while true:
		_tcp.poll()
		var status := _tcp.get_status()
		if status == StreamPeerTCP.STATUS_CONNECTED:
			break
		if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
			return ERR_CANT_CONNECT
		if _out_of_time(is_stopping):
			return ERR_TIMEOUT
		OS.delay_msec(POLL_MSEC)
	if parts.tls:
		_tls = StreamPeerTLS.new()
		if _tls.connect_to_stream(_tcp, host, TLSOptions.client()) != OK:
			return ERR_CANT_CONNECT
		_peer = _tls
		while true:
			_tls.poll()
			var status := _tls.get_status()
			if status == StreamPeerTLS.STATUS_CONNECTED:
				break
			if status != StreamPeerTLS.STATUS_HANDSHAKING:
				return ERR_CANT_CONNECT
			if _out_of_time(is_stopping):
				return ERR_TIMEOUT
			OS.delay_msec(POLL_MSEC)
	var text := "GET %s HTTP/1.0\r\nHost: %s\r\nUser-Agent: Tallowwood\r\nIcy-MetaData: 0\r\nConnection: close\r\n\r\n" % [parts.path, host]
	return _peer.put_data(text.to_utf8_buffer())


# The IP address of a host name ("" if it can't be found), asked for without blocking.
func _lookup(host: String, is_stopping: Callable) -> String:
	if host.is_valid_ip_address():
		return host
	var id := IP.resolve_hostname_queue_item(host)
	var address := ""
	while true:
		var status := IP.get_resolve_item_status(id)
		if status == IP.RESOLVER_STATUS_DONE:
			address = IP.get_resolve_item_address(id)
			break
		if status != IP.RESOLVER_STATUS_WAITING or _out_of_time(is_stopping):
			break
		OS.delay_msec(LOOKUP_MSEC)
	IP.erase_resolve_item(id)
	return address


# Reads up to the end of the head; what came after it is kept for read. Empty if it never came.
func _read_head(is_stopping: Callable) -> Dictionary:
	var got := PackedByteArray()
	# Where to look for the end from: only what is new, and the three bytes before it that could start the end.
	var looked_to := 0
	_done = false
	while true:
		# Looked for before the size limit: one read can bring the head and the body's start, up to MAX_HEAD bytes.
		var end := find_end(got, maxi(looked_to - 3, 0))
		looked_to = got.size()
		if end >= 0:
			_held = got.slice(end + 4)
			return parse_head(got.slice(0, end + 2).get_string_from_ascii())
		if got.size() >= MAX_HEAD or _out_of_time(is_stopping):
			break
		var more := _available(MAX_HEAD - got.size())
		got.append_array(more)
		if more.is_empty():
			if not _poll():
				break
			OS.delay_msec(POLL_MSEC)
	_done = true
	return {}


# Where the blank line after a head ("\r\n\r\n") starts, looking from "from" on, or -1.
static func find_end(bytes: PackedByteArray, from: int) -> int:
	for i in range(from, bytes.size() - 3):
		if bytes[i] == 13 and bytes[i + 1] == 10 and bytes[i + 2] == 13 and bytes[i + 3] == 10:
			return i
	return -1


# Whether the connection is still up. With TLS, the TLS stream is the one to ask: it looks after its own socket.
func _poll() -> bool:
	if _tls != null:
		_tls.poll()
		return _tls.get_status() == StreamPeerTLS.STATUS_CONNECTED
	_tcp.poll()
	return _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED


# What has come, up to "most" bytes. Nothing once the connection is down (asking then would only print errors).
func _available(most: int) -> PackedByteArray:
	if _peer == null:
		return PackedByteArray()
	var up := _tls.get_status() == StreamPeerTLS.STATUS_CONNECTED if _tls != null else _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED
	if not up:
		return PackedByteArray()
	var count := mini(_peer.get_available_bytes(), most)
	if count <= 0:
		return PackedByteArray()
	var got: Array = _peer.get_partial_data(count)
	if got[0] != OK:
		return PackedByteArray()
	var bytes: PackedByteArray = got[1]
	return bytes
