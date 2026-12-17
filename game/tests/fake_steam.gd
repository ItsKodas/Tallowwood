extends RefCounted

# A pretend GodotSteam singleton for tests, with the same names the real one has. Nothing here reaches Steam.

signal join_game_requested(user: int, connect: String)
signal network_connection_status_changed(connect_handle: int, connection: Dictionary, old_state: int)

const FRIEND_RELATION_FRIEND := 3

var init_status := 0
var id := 76561198000000001
# Every call made, as [name, args...].
var calls: Array = []
var relations := {}
# From fake_steam_net.gd, for the networking. null for a fake that only shows presence.
var net: Object = null
# Connection changes waiting for run_callbacks, as [handle, connection, old_state].
var pending: Array = []


func steamInitEx(app_id: int, embed_callbacks: bool) -> Dictionary:
	calls.append(["steamInitEx", app_id, embed_callbacks])
	return {"status": init_status, "verbal": "" if init_status == 0 else "Steam isn't running."}


func getSteamID() -> int:
	return id


func run_callbacks() -> void:
	var waiting := pending
	pending = []
	for change in waiting:
		network_connection_status_changed.emit(change[0], change[1], change[2])


func initRelayNetworkAccess() -> void:
	calls.append(["initRelayNetworkAccess"])


func setGlobalConfigValueInt32(config: int, value: int) -> bool:
	calls.append(["setGlobalConfigValueInt32", config, value])
	return true


func createListenSocketP2P(_virtual_port: int, _options: Dictionary) -> int:
	return net.listen(id) if net != null else 0


func closeListenSocket(socket: int) -> bool:
	return net.stop_listening(socket)


func connectP2P(remote_steam_id: int, virtual_port: int, _options: Dictionary) -> int:
	return net.connect_from(id, remote_steam_id, virtual_port) if net != null else 0


func acceptConnection(handle: int) -> int:
	return net.accept(handle)


func closeConnection(handle: int, reason: int, _debug: String, _linger: bool) -> bool:
	return net.close(handle, reason)


func sendMessageToConnection(handle: int, message: PackedByteArray, flags: int) -> Dictionary:
	calls.append(["send", handle, message.size(), flags])
	return net.send(handle, message, flags)


func receiveMessagesOnConnection(handle: int, max_messages: int) -> Array:
	return net.receive(handle, max_messages)


func setRichPresence(key: String, value: String) -> bool:
	calls.append(["setRichPresence", key, value])
	return true


func getFriendRelationship(steam_id: int) -> int:
	return relations.get(steam_id, 0)


func activateGameOverlayInviteDialogConnectString(connect: String) -> void:
	calls.append(["activateGameOverlayInviteDialogConnectString", connect])


func calls_to(name: String) -> Array:
	return calls.filter(func(call): return call[0] == name)
