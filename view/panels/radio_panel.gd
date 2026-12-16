class_name RadioPanel
extends ChunkyPanel

# Tuning a radio: on or off, which station, and how loud. Every press asks the host for all three, going on from what this
# panel last asked for, so a quick second press isn't lost while the first one's answer is still on its way.

signal closed

# The station's name always has room for the longest one, so the arrows stay put.
const LONGEST := ["104.9 Sunshine FM", "Triple J Unearthed"]
const NO_SIGNAL := "no_signal"

var id: int
# {is_on, station, volume}, as I last asked for it or heard it is.
var _tune := {}
# Presses I've sent that the host hasn't answered yet.
var _waiting := 0
# Says how the station is coming through here: "no_signal" while it can't be heard.
var _status_of: Callable
var _switch := ChunkyButton.new([])
var _back := ChunkyButton.new([{"words": "<"}])
var _next := ChunkyButton.new([{"words": ">"}])
var _station := Chunky.label("")
var _softer := ChunkyButton.new([{"words": "-"}])
var _louder := ChunkyButton.new([{"words": "+"}])
var _blocks := Loudness.new()
var _tuned_by := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _no_signal := Chunky.label("No signal", Brush.WORDS - 1, Chunky.FAINT)


func _init(build_id: int, status_of := func(_id: int) -> String: return "") -> void:
	id = build_id
	_status_of = status_of
	_switch.pressed.connect(func() -> void: _ask({"is_on": not _tune.get("is_on", false)}))
	_back.pressed.connect(_turn_dial.bind(-1))
	_next.pressed.connect(_turn_dial.bind(1))
	_softer.pressed.connect(_turn_volume.bind(-1))
	_louder.pressed.connect(_turn_volume.bind(1))
	var title := Chunky.label("Radio", Chunky.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fit_name()
	_station.side = HORIZONTAL_ALIGNMENT_CENTER
	_station.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_station.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var volume := Chunky.label("Volume")
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_blocks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tuned_by.can_trim = true
	var notes := Chunky.stack([_tuned_by, _no_signal], 2)
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "E"}], func() -> void: closed.emit())
	close.size_flags_vertical = Control.SIZE_SHRINK_END
	super([Chunky.row([title, _switch], 10), Chunky.row([_back, _station, _next], 8), Chunky.row([volume, _softer, _blocks, _louder], 8),
		Chunky.row([notes, close], 10)])
	if Session.state.builds.has(id):
		_tune = RadioDial.fields(Session.state.builds[id])
	refresh()


func _ready() -> void:
	get_window().size_changed.connect(_fit_name)


# As wide as the longest name, which changes a little with the window, so the name can sit in the middle.
func _fit_name() -> void:
	var longest: float = LONGEST.map(func(name: String) -> float: return Brush.words_size(name).x).max()
	_station.wraps_at = ceilf(longest)
	_station.fit()


func _enter_tree() -> void:
	Session.changed.connect(_hear)
	Session.answered.connect(_hear_answer)


func _exit_tree() -> void:
	for heard in [[Session.changed, _hear], [Session.answered, _hear_answer]]:
		if heard[0].is_connected(heard[1]):
			heard[0].disconnect(heard[1])


func _process(_delta: float) -> void:
	_show(_no_signal, _status_of.call(id) == NO_SIGNAL)


# Faint lines keep their room while they're hidden, so the panel never grows under the mouse.
static func _show(line: PixelLabel, is_shown: bool) -> void:
	line.modulate.a = 1.0 if is_shown else 0.0


# Someone may have just taken it down, or tuned it.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	var on: bool = _tune.is_on
	var key: String = _tune.station
	var loud: int = _tune.volume
	_switch.parts = [{"words": "Turn it off" if on else "Turn it on"}]
	_switch.is_main = not on
	_station.text = RadioDial.name_of(key)
	_blocks.lit = loud
	_softer.disabled = loud <= 0
	_louder.disabled = loud >= RadioDial.MOST_VOLUME
	var by: String = Session.state.builds[id].get("tuned_by", "")
	_tuned_by.text = "Tuned by %s" % by
	_show(_tuned_by, by != "")
	_show(_no_signal, _status_of.call(id) == NO_SIGNAL)


func _turn_dial(by: int) -> void:
	var at := RadioDial.KEYS.find(_tune.station)
	_ask({"station": RadioDial.KEYS[posmod(at + by, RadioDial.KEYS.size())]})


func _turn_volume(by: int) -> void:
	var loud: int = _tune.volume
	_ask({"volume": clampi(loud + by, 0, RadioDial.MOST_VOLUME)})


func _ask(fields: Dictionary) -> void:
	if not Session.state.builds.has(id):
		return
	var wanted := _tune.merged(fields, true)
	if wanted == _tune:
		return
	_tune = wanted
	_waiting += 1
	refresh()
	Session.ask("tune", {"id": id, "is_on": wanted.is_on, "station": wanted.station, "volume": wanted.volume})


# What the host changed. Each change to this radio from me answers one of my presses. Until they're all answered, only
# someone else tuning it changes what the panel shows.
func _hear(change: Dictionary) -> void:
	if change.do != "build" or change.id != id:
		return
	if change.build == null:
		closed.emit()
		return
	var by: String = change.build.get("tuned_by", "")
	if by == Session.me and _waiting > 0:
		_waiting -= 1
	if by != Session.me or _waiting == 0:
		_tune = RadioDial.fields(change.build)
	refresh()


# A press the host turned down never comes back as a change.
func _hear_answer(action: String, why: String) -> void:
	if action != "tune" or why == "" or _waiting == 0:
		return
	_waiting -= 1
	if _waiting == 0 and Session.state.builds.has(id):
		_tune = RadioDial.fields(Session.state.builds[id])
	refresh()


# Ten blocks, lit up to how loud it is.
class Loudness:
	extends Control

	const SIZE := Vector2(5.0, 9.0)
	const GAP := 2.0
	const UNLIT := Color("4a3f61")

	var lit := 0:
		set(value):
			lit = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _fit() -> void:
		var each := Pixels.of(self)
		custom_minimum_size = Vector2(SIZE.x * RadioDial.MOST_VOLUME + GAP * (RadioDial.MOST_VOLUME - 1), SIZE.y) * each
		queue_redraw()

	func _draw() -> void:
		var each := Pixels.of(self)
		for i in RadioDial.MOST_VOLUME:
			draw_rect(Rect2(Vector2(i * (SIZE.x + GAP), 0.0) * each, SIZE * each), ChunkySlider.FILLED if i < lit else UNLIT)
