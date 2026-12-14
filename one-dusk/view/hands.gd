class_name Hands
extends Node

# Does what I ask for with E and the strips of icons. It opens and closes the one strip, spends the time that timed work
# takes, sends every request, and keeps what the host refused. Anything else on this PC that asks the host for something
# goes through requests here too, or answers would get mixed up.
# Besides what StationUse and the strip say about deeds, one can have:
#   facing    the spot on the map to turn to, instead of the station
#   ticket    the diner whose ticket I pick up, or 0 to put it back
#   note      words for my own speech bubble, such as a taste
# and for when the host has said yes:
#   closes    true closes the strip it was asked from
#   done      words for my speech bubble
#   tells     true puts the host's own words in it
#   hear      a page(view, me, words) to open with the host's words

# Two quick clicks on these mean two. On anything else, the second is an accident.
const CAN_REPEAT := ["feed"]
# This far from where I opened it, I've walked off, even if it's still within reach.
const WALKED_OFF := 1.2
const TOLD_SECONDS := 5.0

var requests := Requests.new(Session.ask)
var work := TimedWork.new()
var refusals := Refusals.new()
# What the last thing I tasted was like, or how the last thing I did went.
var told := Refusals.new(TOLD_SECONDS)
var panel: Strip = null
# The diner whose order ticket I've picked up, or 0.
var ticket := 0

var _main: Main
var _opened_at := ""
var _opened_from := Vector2.ZERO


func _init(main: Main) -> void:
	_main = main
	Session.answered.connect(requests.hear)
	requests.refused.connect(refusals.say)


# E was pressed at this station.
func use(station: String) -> void:
	if work.word == "" and panel == null:
		do(deed_at(station))


# What E does at this station now.
func deed_at(station: String) -> Dictionary:
	var view := _main.place.view
	return StationUse.at(station, view, Session.me, mine()) if view.get("players", {}).has(Session.me) else {}


# What I'm up to that the view doesn't say: {ticket, busy, at_bench, others, due}. at_bench is for someone who's at a
# vehicle's station only because its people are sitting at a bench near them. others is what everyone else is up to, as
# in Crew.others(). due is what there is to answer, if anything.
func mine() -> Dictionary:
	var at: Variant = Stations.places(_main.place.view).get(_main.station) if not _main.place.view.is_empty() else null
	var spot := _main.crew.spot
	var is_beside: bool = at != null and spot.distance_to(spot.clamp(at.position, at.end)) <= Stations.REACH
	return {
		"ticket": ticket, "busy": work.word, "at_bench": _main.station.begins_with(Stations.VEHICLE) and not is_beside,
		"others": _main.crew.others(), "due": Session.now_due,
	}


func do(deed: Dictionary) -> void:
	var was_on: String = "" if panel == null or deed.has("ticket") else panel.highlighted().get("key", "")
	ticket = deed.get("ticket", ticket)
	if deed.has("note"):
		tell(deed.note)
	elif deed.has("say"):
		refusals.say(deed.say)
	elif deed.has("open"):
		open(deed.open, was_on)
	elif deed.has("place"):
		close()
		_main.placing.open(deed)
	elif deed.has("ask") and TimedWork.SECONDS.has(deed.ask):
		close()
		if deed.has("facing"):
			_main.crew.facing = (deed.facing - _main.crew.spot).angle()
		else:
			_main.crew.face(_main.station, Stations.places(_main.place.view))
		work.start(deed.ask, _main.crew.spot, _is_still_on.bind(deed), _ask.bind(deed))
	elif deed.has("ask"):
		_ask(deed)
	elif deed.get("closes", false):
		close()


func tell(words: String) -> void:
	told.clear()
	told.say(words)


# page(view, me) says what there is to choose from. See StripItems. It starts on this key, if it's there.
func open(page: Callable, starts_on := "") -> void:
	close()
	panel = Strip.new(page)
	_opened_at = _main.station
	_opened_from = _main.crew.spot
	panel.chose.connect(do)
	panel.closed.connect(close)
	_main.panels.add_child(panel)
	panel.tickets = _main.crew.tickets()
	panel.show_view(_main.place.view, Session.me)
	panel.go_to(starts_on)


func close() -> void:
	if panel == null:
		return
	panel.hide()
	panel.queue_free()
	panel = null


# Once a frame.
func step(seconds: float) -> void:
	refusals.step(seconds)
	told.step(seconds)
	work.step(seconds, _main.crew.spot)
	if panel != null and (_main.station != _opened_at or _main.crew.spot.distance_to(_opened_from) > WALKED_OFF):
		close()


func show_view(view: Dictionary) -> void:
	var diner: Variant = YardWords.find(view.yard.diners, ticket)
	if diner == null or not StationWords.is_waiting(diner):
		ticket = 0
	if panel != null and view.players.has(Session.me):
		panel.show_view(view, Session.me)


# The connection has gone, or it's a new game.
func reset() -> void:
	close()
	_main.placing.close()
	work.stop()
	ticket = 0
	refusals.clear()
	told.clear()
	requests.forget()


func _unhandled_input(event: InputEvent) -> void:
	if work.word != "" and event.is_action_pressed("ui_cancel"):
		work.stop()
		get_viewport().set_input_as_handled()


func _ask(deed: Dictionary) -> void:
	if requests.is_waiting(deed.ask, deed.args) and not deed.ask in CAN_REPEAT:
		return
	requests.ask(deed.ask, deed.args, _on_answer.bind(deed, 0 if panel == null else panel.get_instance_id()))


# The strip it was asked from may have closed by now, or be another one.
func _on_answer(ok: bool, why: String, deed: Dictionary, asked_from: int) -> void:
	if not ok:
		return
	if deed.has("done"):
		tell(deed.done)
	if deed.has("tells"):
		tell(why)
	if deed.has("hear"):
		open(deed.hear.bind(why))
	elif deed.get("closes", false) and panel != null and panel.get_instance_id() == asked_from:
		close()


func _is_still_on(deed: Dictionary) -> bool:
	return not deed.has("still") or deed.still.call(_main.place.view, Session.me)
