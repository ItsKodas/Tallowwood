class_name Hands
extends Node

# Does what I ask for with E and the strips of icons. It opens and closes the one strip, spends the time that timed work
# takes, sends every request, and keeps what the host refused. Anything else on this PC that asks the host for something
# goes through requests here too, or answers would get mixed up.

# Two quick clicks on these mean two. On anything else, the second is an accident.
const CAN_REPEAT := ["feed"]
# This far from where I opened it, I've walked off, even if it's still within reach.
const WALKED_OFF := 1.2
const TASTE_SECONDS := 5.0

var requests := Requests.new(Session.ask)
var work := TimedWork.new()
var refusals := Refusals.new()
# What the last thing I tasted was like.
var tasted := Refusals.new(TASTE_SECONDS)
var panel: Strip = null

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
	return StationUse.at(station, view, Session.me) if view.get("players", {}).has(Session.me) else {}


# See StationUse for what's in a deed. One from a strip can also have note, the words for a taste, and closes, which
# closes the strip once the host has said yes.
func do(deed: Dictionary) -> void:
	if deed.has("note"):
		taste(deed.note)
	elif deed.has("say"):
		refusals.say(deed.say)
	elif deed.has("open"):
		open(deed.open)
	elif deed.has("ask") and TimedWork.SECONDS.has(deed.ask):
		close()
		_main.crew.face(_main.station, Stations.places(_main.place.view))
		work.start(deed.ask, _main.crew.spot, _is_still_on.bind(deed), _ask.bind(deed))
	elif deed.has("ask"):
		_ask(deed)


func taste(words: String) -> void:
	tasted.clear()
	tasted.say(words)


# page(view, me) says what there is to choose from. See StripItems.
func open(page: Callable) -> void:
	close()
	panel = Strip.new(page)
	_opened_at = _main.station
	_opened_from = _main.crew.spot
	panel.chose.connect(do)
	panel.closed.connect(close)
	_main.panels.add_child(panel)
	panel.show_view(_main.place.view, Session.me)


func close() -> void:
	if panel == null:
		return
	panel.hide()
	panel.queue_free()
	panel = null


# Once a frame.
func step(seconds: float) -> void:
	refusals.step(seconds)
	tasted.step(seconds)
	work.step(seconds, _main.crew.spot)
	if panel != null and (_main.station != _opened_at or _main.crew.spot.distance_to(_opened_from) > WALKED_OFF):
		close()


func show_view(view: Dictionary) -> void:
	if panel != null and view.players.has(Session.me):
		panel.show_view(view, Session.me)


# The connection has gone, or it's a new game.
func reset() -> void:
	close()
	work.stop()
	refusals.clear()
	tasted.clear()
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
func _on_answer(ok: bool, _why: String, deed: Dictionary, asked_from: int) -> void:
	if ok and deed.get("closes", false) and panel != null and panel.get_instance_id() == asked_from:
		close()


func _is_still_on(deed: Dictionary) -> bool:
	return not deed.has("still") or deed.still.call(_main.place.view, Session.me)
