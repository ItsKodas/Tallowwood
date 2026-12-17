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

# Someone clicked Join on a friend, or accepted an invite, while the game was open.
signal join_asked(connect: String)

const APP_ID := 5902640
const INIT_OK := 0
const FRIEND := 3
const RESULT_OK := 1
# Our own reasons for closing a connection. Steam keeps 1000 to 1999 for games.
const LEFT_ON_PURPOSE := 1001
const LEFT := 1000
const SEND_UNRELIABLE := 1
const SEND_RELIABLE := 8
# Connection states, as Steam numbers them.
const CONNECTING := 1
const FINDING_ROUTE := 2
const CONNECTED := 3
const CLOSED_BY_PEER := 4
const PROBLEM_HERE := 5
# Steam holds little and won't go fast, which is too slow for a welcome of up to 1 MB. Its own sense of the line's speed
# still decides how fast, up to the most. The least is left as Steam has it, for slow lines, where more would lose
# everyone's messages while someone joins.
const CONFIG_SEND_BUFFER := 9
const CONFIG_SEND_RATE_MIN := 10
const CONFIG_SEND_RATE_MAX := 11
const SEND_BUFFER_BYTES := 4194304
const SEND_RATE_MAX := 4194304
const MOST_RECEIVED := 256

# The GodotSteam singleton, or a pretend one in tests. null while off.
var _api: Object = null
var _id := 0
# What Steam has been told, so only a change is sent.
var _shown := {}
# What Steam started the game with, for a Join while it was closed.
var _launch := ""
# Connection changes since take_changes, from Steam's callbacks.
var _changes: Array[Dictionary] = []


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
	_launch = SteamWire.connect_from_args(OS.get_cmdline_args())
	api.join_game_requested.connect(func(_user: int, connect: String): join_asked.emit(connect))
	api.network_connection_status_changed.connect(_on_connection_changed)
	api.initRelayNetworkAccess()
	api.setGlobalConfigValueInt32(CONFIG_SEND_BUFFER, SEND_BUFFER_BYTES)
	api.setGlobalConfigValueInt32(CONFIG_SEND_RATE_MAX, SEND_RATE_MAX)
	return true


func is_on() -> bool:
	return _api != null


func my_id() -> int:
	return _id


func _process(_delta: float) -> void:
	run_callbacks()


# Steam only says anything here. SteamRoute calls it too, so connections move on between frames.
func run_callbacks() -> void:
	if _api != null:
		_api.run_callbacks()


# presence is from SteamWire.presence_for. Only what's changed is sent.
func show_now(presence: Dictionary) -> void:
	if _api == null:
		return
	for key in presence:
		if _shown.get(key) != presence[key]:
			_api.setRichPresence(key, presence[key])
			_shown[key] = presence[key]


func is_friend(id: int) -> bool:
	return _api != null and _api.getFriendRelationship(id) == FRIEND


# Steam's own list of friends to invite, in its overlay.
func invite(connect: String) -> void:
	if _api != null:
		_api.activateGameOverlayInviteDialogConnectString(connect)


# What Steam said to join when it started the game, or "".
func launch_connect() -> String:
	return _launch


# For SteamRoute: connections to and from other Steam accounts, through Steam's relays. Handles are Steam's own numbers,
# and -1 means it couldn't.

func listen() -> int:
	if _api == null:
		return -1
	var socket: int = _api.createListenSocketP2P(SteamWire.VIRTUAL_PORT, {})
	return socket if socket != 0 else -1


func stop_listening(socket: int) -> void:
	if _api != null:
		_api.closeListenSocket(socket)


func connect_to(id: int) -> int:
	if _api == null:
		return -1
	var conn: int = _api.connectP2P(id, SteamWire.VIRTUAL_PORT, {})
	return conn if conn != 0 else -1


func accept(conn: int) -> bool:
	return _api != null and _api.acceptConnection(conn) == RESULT_OK


func close(conn: int, on_purpose: bool) -> void:
	if _api != null:
		_api.closeConnection(conn, LEFT_ON_PURPOSE if on_purpose else LEFT, "", false)


# Latest-only messages go unreliably, and at once.
func send(conn: int, bytes: PackedByteArray, reliable: bool) -> bool:
	if _api == null:
		return false
	var sent: Dictionary = _api.sendMessageToConnection(conn, bytes, SEND_RELIABLE if reliable else SEND_UNRELIABLE)
	return sent.get("result", 0) == RESULT_OK


func receive(conn: int) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	if _api == null:
		return out
	for message in _api.receiveMessagesOnConnection(conn, MOST_RECEIVED):
		out.append(message.get("payload", PackedByteArray()))
	return out


# Each {conn, id, socket, state, on_purpose}. state is "asking" (someone wants to come in), "open" or "closed".
func take_changes() -> Array[Dictionary]:
	var out := _changes
	_changes = []
	return out


func _on_connection_changed(conn: int, connection: Dictionary, _old_state: int) -> void:
	var state := ""
	match int(connection.get("connection_state", 0)):
		CONNECTING:
			state = "asking" if connection.get("listen_socket", 0) != 0 else ""
		CONNECTED:
			state = "open"
		CLOSED_BY_PEER, PROBLEM_HERE:
			state = "closed"
	if state != "":
		_changes.append({
			"conn": conn, "id": int(connection.get("identity", 0)), "socket": int(connection.get("listen_socket", 0)),
			"state": state, "on_purpose": connection.get("end_reason", 0) == LEFT_ON_PURPOSE,
		})
