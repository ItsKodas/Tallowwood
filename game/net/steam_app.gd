class_name SteamApp
extends Node

# The one place the game talks to Steam, through the GodotSteam add-on. Nothing else may name its Steam class, because
# without the add-on's files (as when someone deletes them) that name doesn't exist and every script using it would fail
# to load. Here it's only ever found while running. Without Steam, or if it won't start, this stays off and does nothing.
#
# GodotSteam 4.24, as read from the add-on itself (Steamworks SDK 1.65):
#   steamInitEx(app_id: int, embed_callbacks: bool) -> {status: int (0 is OK), verbal: String}
#   run_callbacks(), getSteamID() -> int
#   setRichPresence(key, value) -> bool, clearRichPresence()
#   getFriendRelationship(steam_id) -> int (3 is a friend)
#   activateGameOverlayInviteDialogConnectString(connect: String)
#   signal join_game_requested(user: int, connect: String)
#   initRelayNetworkAccess(), setGlobalConfigValueInt32(config: int, value: int) -> bool
#   createListenSocketP2P(virtual_port, options: Dictionary) -> int, closeListenSocket(socket) -> bool
#   connectP2P(remote_steam_id, virtual_port, options: Dictionary) -> int, acceptConnection(conn) -> int (1 is OK)
#   closeConnection(conn, reason: int, debug: String, linger: bool) -> bool
#   sendMessageToConnection(conn, bytes, flags) -> {result: int (1 is OK), message_number}; over 512 KB gives result 8
#   receiveMessagesOnConnection(conn, max) -> [{payload: PackedByteArray, identity: int, connection, flags, ...}]
#   signal network_connection_status_changed(conn: int, connection: Dictionary, old_state: int), where connection has
#     identity, listen_socket, connection_state (1 connecting, 2 finding a route, 3 connected, 4 closed by the other
#     end, 5 a problem here, 0 none), end_reason (1000 to 1999 are ours)
#   send flags: 0 unreliable, 1 no Nagle, 8 reliable

const APP_ID := 5902640
const INIT_OK := 0

# The GodotSteam singleton, or a pretend one in tests. null while off.
var _api: Object = null
var _id := 0


# api is for tests and tools. Otherwise it's the add-on's, and only in the real game: copies run from the editor or for
# tests would otherwise show up on Steam as you playing.
func start(api: Variant = null) -> bool:
	if api == null and OS.has_feature("template") and Engine.has_singleton("Steam"):
		api = Engine.get_singleton("Steam")
	if api == null:
		return false
	var started: Dictionary = api.steamInitEx(APP_ID, false)
	if started.get("status", -1) != INIT_OK:
		return false
	_api = api
	_id = api.getSteamID()
	return true


func is_on() -> bool:
	return _api != null


func my_id() -> int:
	return _id


func _process(_delta: float) -> void:
	if _api != null:
		_api.run_callbacks()
