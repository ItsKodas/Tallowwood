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


func steamInitEx(app_id: int, embed_callbacks: bool) -> Dictionary:
	calls.append(["steamInitEx", app_id, embed_callbacks])
	return {"status": init_status, "verbal": "" if init_status == 0 else "Steam isn't running."}


func getSteamID() -> int:
	return id


func run_callbacks() -> void:
	pass


func setRichPresence(key: String, value: String) -> bool:
	calls.append(["setRichPresence", key, value])
	return true


func getFriendRelationship(steam_id: int) -> int:
	return relations.get(steam_id, 0)


func activateGameOverlayInviteDialogConnectString(connect: String) -> void:
	calls.append(["activateGameOverlayInviteDialogConnectString", connect])


func calls_to(name: String) -> Array:
	return calls.filter(func(call): return call[0] == name)
