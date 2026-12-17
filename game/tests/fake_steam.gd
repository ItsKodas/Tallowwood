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
