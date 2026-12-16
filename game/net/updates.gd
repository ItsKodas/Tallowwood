class_name Updates
extends Node

# Asks GitHub, once a run, for the newest release of the game, and says if it's newer than this one. Only the real game
# asks, never the editor or tests. Nothing about the player goes with it, and without an answer nothing happens.

signal found(version: String, page: String)

const LATEST := "https://api.github.com/repos/ItsKodas/Tallowwood/releases/latest"
# The page that's opened, made here from the version, so nothing GitHub says can open anything else.
const PAGE := "https://github.com/ItsKodas/Tallowwood/releases/tag/v%s"
const SECONDS := 10.0
const MOST_BYTES := 256 * 1024

# What GitHub said this run, {version, page}, so going back to the title doesn't ask again. Any answer at all counts as
# asked; no answer, or leaving the title before it came, means asking again next time.
static var latest := {}
static var _asked := false

var _mine: String
var _request: HTTPRequest


func _init(mine: String) -> void:
	_mine = mine


func _ready() -> void:
	if not latest.is_empty():
		_tell.call_deferred()
		return
	if _asked:
		return
	_asked = true
	_request = HTTPRequest.new()
	_request.timeout = SECONDS
	_request.body_size_limit = MOST_BYTES
	_request.request_completed.connect(_on_answer)
	add_child(_request)
	if _request.request(LATEST, ["Accept: application/vnd.github+json", "User-Agent: Tallowwood"]) != OK:
		_give_up()


func _exit_tree() -> void:
	if _request != null:
		_give_up()


func _give_up() -> void:
	_asked = false
	if _request != null:
		_request.queue_free()
		_request = null


func _on_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_give_up()
		return
	_request.queue_free()
	_request = null
	if code == 200:
		latest = read_release(body)
		_tell()


func _tell() -> void:
	if not latest.is_empty() and is_newer(latest.version, _mine):
		found.emit(latest.version, latest.page)


# {version, page} from GitHub's answer, or nothing if it isn't one of ours.
static func read_release(body: PackedByteArray) -> Dictionary:
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		return {}
	var said: Variant = json.data
	if not said is Dictionary or not said.get("tag_name") is String:
		return {}
	var version: String = said.tag_name.trim_prefix("v")
	if numbers_of(version).is_empty() or version.contains("-"):
		return {}
	return {"version": version, "page": PAGE % version}


# "0.4.2" against "0.4.1": only the numbers count, so a test build of 0.4.1 is the same as 0.4.1.
static func is_newer(theirs: String, mine: String) -> bool:
	var a := numbers_of(theirs)
	var b := numbers_of(mine)
	for i in maxi(a.size(), b.size()):
		var x: int = a[i] if i < a.size() else 0
		var y: int = b[i] if i < b.size() else 0
		if x != y:
			return x > y
	return false


static func numbers_of(version: String) -> Array[int]:
	var out: Array[int] = []
	for part in version.get_slice("-", 0).split("."):
		if not part.is_valid_int():
			return []
		out.append(part.to_int())
	return out
