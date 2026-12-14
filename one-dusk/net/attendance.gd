class_name Attendance
extends RefCounted

# The host's notes on everyone who has joined since they started hosting, by token. Someone who comes back
# gets their old name and place, and everyone can see how each connection is going.

const MOST_GONE := 12
const MOST_FPS := 999
const NOT_MEASURED := -1
# Longer than anyone can be quiet for.
const MOST_DELAY_MSEC := 10000
# The middle one of the last few is shown, so one slow moment doesn't make a good connection look poor.
const DELAYS_KEPT := 7
const DELAYS_NEEDED := 3

var _notes := {}


# "Sam 2" stays "Sam 2", and nobody else gets that name while they're away.
func name_for(token: String, wanted: String) -> String:
	var note: Dictionary = _notes.get(token, {})
	if note.get("wanted") == wanted:
		return note.player
	var others := _notes.keys().filter(func(other): return other != token)
	return Looks.unused_name(wanted, others.map(func(other): return _notes[other].player))


# {} if they haven't been here before.
func place_for(token: String) -> Dictionary:
	return _notes.get(token, {}).get("place", {}).duplicate()


# Arriving twice means they lost us before we noticed.
func arrive(token: String, player: String, wanted: String) -> void:
	if _notes.get(token, {}).get("here", false):
		leave(token, _notes[token].place, true)
	var note: Dictionary = _notes.get_or_add(token, {"place": {}, "delays": [], "last_delay": NOT_MEASURED, "fps": 0, "seconds": 0.0, "drops": 0})
	note.merge({"player": player, "wanted": wanted, "here": true, "dropped": false}, true)


func leave(token: String, place: Dictionary, dropped: bool) -> void:
	if not _notes.has(token):
		return
	var note: Dictionary = _notes[token]
	if note.delays.size() >= DELAYS_NEEDED:
		note.last_delay = _middle(note.delays)
	note.merge({"place": place.duplicate(), "here": false, "dropped": dropped, "delays": [], "fps": 0}, true)
	note.drops += 1 if dropped else 0
	# The latest to leave goes last, so the earliest is forgotten first.
	_notes.erase(token)
	_notes[token] = note
	var gone := _notes.keys().filter(func(other): return not _notes[other].here)
	if gone.size() > MOST_GONE:
		_notes.erase(gone[0])


# Gone, but not because they chose to leave.
func has_dropped(token: String) -> bool:
	return _notes.get(token, {}).get("dropped", false)


func count(seconds: float) -> void:
	for note in _notes.values():
		if note.here:
			note.seconds += seconds


func add_delay(token: String, msec: int) -> void:
	if msec < 0 or msec > MOST_DELAY_MSEC:
		return
	var delays: Array = _notes[token].delays
	delays.append(msec)
	if delays.size() > DELAYS_KEPT:
		delays.pop_front()


func set_fps(token: String, fps: int) -> void:
	_notes[token].fps = clampi(fps, 0, MOST_FPS)


# Goes to everyone, so it must never hold a token. For someone who has gone, delay is their last one.
func report() -> Dictionary:
	var out := {}
	for note in _notes.values():
		out[note.player] = {
			"delay": _middle(note.delays) if note.here else note.last_delay, "fps": note.fps, "seconds": int(note.seconds), "drops": note.drops, "here": note.here,
		}
	return out


static func _middle(delays: Array) -> int:
	if delays.size() < DELAYS_NEEDED:
		return NOT_MEASURED
	var in_order := delays.duplicate()
	in_order.sort()
	return in_order[in_order.size() / 2]
