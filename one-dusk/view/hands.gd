class_name Hands
extends Node

# Does what I ask for with E and the panels. It opens and closes the one panel, spends the time that timed work takes,
# sends every request, and keeps what the host refused. Anything else on this PC that asks the host for something goes
# through requests here too, or answers would get mixed up.

# Two quick clicks on these mean two. On anything else, the second is an accident.
const CAN_REPEAT := ["feed"]
# Pushed this far by a vehicle or a bench, I'm not at the station any more.
const PUSHED_AWAY := 0.5

var requests := Requests.new(Session.ask)
var work := TimedWork.new()
var refusals := Refusals.new()
var panel: StationPanel = null

var _main: Main
var _opened_at := Vector2.ZERO


func _init(main: Main) -> void:
	_main = main
	Session.answered.connect(requests.hear)
	requests.refused.connect(refusals.say)


# E was pressed at this station.
func use(station: String) -> void:
	if work.word == "" and panel == null and _main.place.view.players.has(Session.me):
		do(StationUse.at(station, _main.place.view, Session.me))


# See StationUse and StationPanel for what's in a deed.
func do(deed: Dictionary) -> void:
	if deed.has("say"):
		refusals.say(deed.say)
	elif deed.has("open"):
		open(deed.open)
	elif deed.has("ask") and TimedWork.SECONDS.has(deed.ask):
		close()
		_main.crew.face(_main.station, Stations.places(_main.place.view))
		work.start(deed.ask, _main.crew.spot, _is_still_on.bind(deed), _ask.bind(deed))
	elif deed.has("ask"):
		_ask(deed)


# page(view, me) gives the panel its words and buttons.
func open(page: Callable) -> void:
	close()
	panel = StationPanel.new(page)
	_opened_at = _main.crew.spot
	_main.keys.take(panel)
	panel.chose.connect(do)
	panel.closed.connect(close)
	_main.panels.add_child(panel)
	panel.show_view(_main.place.view, Session.me)


func close() -> void:
	if panel == null:
		return
	_main.keys.give_back(panel)
	panel.hide()
	panel.queue_free()
	panel = null


# Once a frame.
func step(seconds: float) -> void:
	refusals.step(seconds)
	work.step(seconds, _main.crew.spot)
	if panel != null and _main.crew.spot.distance_to(_opened_at) > PUSHED_AWAY:
		close()


func show_view(view: Dictionary) -> void:
	if panel != null and view.players.has(Session.me):
		panel.show_view(view, Session.me)


# The connection has gone, or it's a new game.
func reset() -> void:
	close()
	work.stop()
	refusals.clear()
	requests.forget()


func _unhandled_input(event: InputEvent) -> void:
	if work.word != "" and event.is_action_pressed("ui_cancel"):
		work.stop()
		get_viewport().set_input_as_handled()


func _ask(deed: Dictionary) -> void:
	if requests.is_waiting(deed.ask, deed.args) and not deed.ask in CAN_REPEAT:
		return
	requests.ask(deed.ask, deed.args, _on_answer.bind(deed, 0 if panel == null else panel.get_instance_id()))


# The panel it was asked from may have closed by now, or be another one.
func _on_answer(ok: bool, _why: String, deed: Dictionary, asked_from: int) -> void:
	if not ok or panel == null or panel.get_instance_id() != asked_from:
		return
	if deed.has("typed"):
		panel.clear_box()
	if deed.get("closes", false):
		close()


func _is_still_on(deed: Dictionary) -> bool:
	return not deed.has("still") or deed.still.call(_main.place.view, Session.me)
