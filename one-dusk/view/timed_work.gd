class_name TimedWork
extends RefCounted

# A job that takes a while by hand. Stay where you are and it finishes. Walking off or stop() ends it with nothing
# lost, because the host is only asked at the end.

const SECONDS := {"chop": 10.0, "plate": 6.0, "build": 8.0, "patch": 10.0}
# Time to stop walking after pressing E.
const SETTLE_SECONDS := 0.4
const MOVED := 0.1

# What I'm busy at, one of Messages.BUSY.
var word := ""

var _spot := Vector2.ZERO
var _seconds := 0.0
var _is_still_on: Callable
var _finish: Callable


# is_still_on() says whether the job can still be done. Once it can't, finish() is called straight away, because
# the host's answer says why.
func start(what: String, spot: Vector2, is_still_on: Callable, finish: Callable) -> void:
	word = what
	_spot = spot
	_seconds = 0.0
	_is_still_on = is_still_on
	_finish = finish


func step(seconds: float, spot: Vector2) -> void:
	if word == "":
		return
	_seconds += seconds
	if _seconds <= SETTLE_SECONDS:
		_spot = spot
	if spot.distance_to(_spot) > MOVED:
		stop()
	elif _seconds >= SECONDS[word] or not _is_still_on.call():
		stop()
		_finish.call()


func stop() -> void:
	word = ""
	_seconds = 0.0


# How much of it is done, from 0 to 1.
func share() -> float:
	return 0.0 if word == "" else minf(_seconds / SECONDS[word], 1.0)
