class_name EnetRoute
extends RefCounted

# One way for Link's messages to travel: straight between PCs, over the internet or at home, to an address and port.
# It uses ENetConnection because ENetMultiplayerPeer closes everything after one failed send, and Windows refuses to
# send while Wi-Fi reconnects. Each connection is an ENetPacketPeer, which Link calls a handle.
#
# Every route has the same few calls, so Link can't tell them apart: poll, send, drop, house_of, take_bytes_sent, flush
# and close.

# Far more than can play, because ones that never finish connecting take up a place for half a minute.
const MOST_CONNECTIONS := 256
# ENet must not give up before Link.QUIET_SECONDS does.
const TIMEOUT_MSEC := [32, 12000, 30000]
const LEAVING := 1
const UDP_HEADER_BYTES := 28
const CHANNELS := 2
const RELIABLE_CHANNEL := 0
const LATEST_ONLY_CHANNEL := 1
const MOST_EVENTS_PER_STEP := 5000

var _enet := ENetConnection.new()
var _is_open := false


func host(port: int) -> Error:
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
	enet_peer.callv("set_timeout", TIMEOUT_MSEC)
	_is_open = true
	return OK


func is_open() -> bool:
	return _is_open


# Everything since the last call: ["opened", handle], ["closed", handle, on_purpose] or ["arrived", handle, bytes].
# After a failed send the rest still get their turn.
func poll() -> Array:
	var out := []
	var failures := 0
	for i in MOST_EVENTS_PER_STEP:
		if not _is_open:
			break
		var news := _enet.service()
		match news[0]:
			ENetConnection.EVENT_NONE:
				break
			ENetConnection.EVENT_ERROR:
				failures += 1
				if failures > MOST_CONNECTIONS:
					break
			ENetConnection.EVENT_CONNECT:
				news[1].callv("set_timeout", TIMEOUT_MSEC)
				out.append(["opened", news[1]])
			ENetConnection.EVENT_DISCONNECT:
				out.append(["closed", news[1], news[2] == LEAVING])
			ENetConnection.EVENT_RECEIVE:
				out.append(["arrived", news[1], news[1].get_packet()])
	return out


func send(handle: Variant, bytes: PackedByteArray, latest_only: bool) -> void:
	if latest_only:
		handle.send(LATEST_ONLY_CHANNEL, bytes, 0)
	else:
		handle.send(RELIABLE_CHANNEL, bytes, ENetPacketPeer.FLAG_RELIABLE)


# At once, and nothing's heard about it after.
func drop(handle: Variant) -> void:
	handle.peer_disconnect_now()


# Everyone in one house is the same, and so is a whole network of the newer, longer kind.
func house_of(handle: Variant) -> String:
	var address: String = handle.get_remote_address()
	return address if not address.contains(":") else ":".join(address.split(":").slice(0, 4))


# Everything since the last call, with the headers the internet connection carries too.
func take_bytes_sent() -> int:
	if not _is_open:
		return 0
	var packets := _enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS)
	return int(_enet.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) + packets * UDP_HEADER_BYTES)


func flush() -> void:
	if _is_open:
		_enet.flush()


# Tells everyone it's leaving on purpose.
func close() -> void:
	if not _is_open:
		return
	_is_open = false
	for enet_peer in _enet.get_peers():
		if enet_peer.is_active():
			enet_peer.peer_disconnect_now(LEAVING)
	_enet.destroy()
