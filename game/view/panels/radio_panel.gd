class_name RadioPanel
extends ChunkyPanel

# Tuning a radio: on or off, which station, and how loud. Every press asks the host for all three, going on from what this
# panel last asked for, so a quick second press isn't lost while the first one's answer is still on its way.

signal closed

const NO_SIGNAL := "no_signal"
# The window glows like the dial on the radio itself while it's on, with dark words on it.
const LIT := BuildLook.DIAL_LIGHT
# The volume blocks not lit: the window's own glow, darkened by 30% (as LIT.darkened(0.3), which a constant can't call).
const UNLIT_BLOCK := LIT * Color(0.7, 0.7, 0.7, 1.0)
# The station's name, big: its letters come out at least half as big again as the list's at every window size (Chunky.TITLE
# rounds to the list's own size in a small window).
const BIG := 30

var id: int
# {is_on, station, volume}, as I last asked for it or heard it is.
var _tune := {}
# Presses I've sent that the host hasn't answered yet.
var _waiting := 0
# Says how the station is coming through here: "no_signal" while it can't be heard.
var _status_of: Callable
var _window: ChunkyPanel
var _station := Chunky.label("", BIG, Brush.DARK)
var _blocks := Loudness.new()
var _no_signal := Chunky.label("No signal", Brush.WORDS - 1, Brush.DARK)
var _tuning := RadioKnob.new(RadioDial.KEYS.size())
var _volume := RadioKnob.new(RadioDial.MOST_VOLUME + 1)
var _switch := ChunkyButton.new([])
var _stations: Array[ChunkyButton] = []
var _tuned_by := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)


func _init(build_id: int, status_of := func(_id: int) -> String: return "") -> void:
	id = build_id
	_status_of = status_of
	_switch.pressed.connect(func() -> void: _ask({"is_on": not _tune.get("is_on", false)}))
	_tuning.turned.connect(func(at: int) -> void: _ask({"station": RadioDial.KEYS[at]}))
	_volume.turned.connect(func(loud: int) -> void: _ask({"volume": loud}))
	_fit_name()
	_station.side = HORIZONTAL_ALIGNMENT_CENTER
	_blocks.ink = Brush.DARK
	_blocks.dim = UNLIT_BLOCK
	_blocks.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_no_signal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var shown := Chunky.stack([_station, _blocks, _no_signal], 6)
	shown.alignment = BoxContainer.ALIGNMENT_CENTER
	_window = ChunkyPanel.new([shown], 10.0)
	_window.line = Brush.DARK
	var list := GridContainer.new()
	list.columns = 3
	list.add_theme_constant_override("h_separation", 6)
	list.add_theme_constant_override("v_separation", 6)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for one: Dictionary in RadioDial.STATIONS:
		var key: String = one.key
		var called: String = one.name
		var button := ChunkyButton.new([{"words": called}], _pick.bind(key))
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stations.append(button)
		list.add_child(button)
	_tuned_by.can_trim = true
	_tuned_by.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tuned_by.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "E"}], func() -> void: closed.emit())
	super([Chunky.row([Grille.new(), _window, _controls()], 12), list, Chunky.row([_tuned_by, close], 10)])
	fill = GoodsLook.RADIO_WOOD
	line = Paint.SLATS
	if Session.state.builds.has(id):
		_tune = RadioDial.fields(Session.state.builds[id])
	refresh()


# The knobs, each with its name under it, and the switch under the volume.
func _controls() -> GridContainer:
	var out := GridContainer.new()
	out.columns = 2
	out.add_theme_constant_override("h_separation", 12)
	out.add_theme_constant_override("v_separation", 6)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for knob: RadioKnob in [_tuning, _volume]:
		knob.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		out.add_child(knob)
	for words: String in ["Tuning", "Volume"]:
		var label := Chunky.label(words)
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		out.add_child(label)
	var nothing := Control.new()
	nothing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_child(nothing)
	# As wide as its column, so it's the same size saying On or Off.
	_switch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.add_child(_switch)
	return out


func _ready() -> void:
	get_window().size_changed.connect(_fit_name)


# As wide as the longest name, which changes a little with the window, so every name sits in the middle of the window.
func _fit_name() -> void:
	var longest: float = RadioDial.STATIONS.map(func(one: Dictionary) -> float: return Brush.words_size(one.name, -1.0, BIG).x).max()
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
	_show(_no_signal, _tune.get("is_on", false) and _status_of.call(id) == NO_SIGNAL)


# Hidden things keep their room, so the panel never changes size under the mouse.
static func _show(item: CanvasItem, is_shown: bool) -> void:
	item.modulate.a = 1.0 if is_shown else 0.0


# Someone may have just taken it down, or tuned it.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	var on: bool = _tune.is_on
	var key: String = _tune.station
	var loud: int = _tune.volume
	_switch.parts = [{"words": "On" if on else "Off"}]
	_switch.is_main = on
	_window.fill = LIT if on else Brush.DARK
	_window.queue_redraw()
	_station.text = RadioDial.name_of(key)
	_show(_station, on)
	_show(_blocks, on)
	_blocks.lit = loud
	_tuning.value = maxi(RadioDial.KEYS.find(key), 0)
	_volume.value = loud
	for i in _stations.size():
		_stations[i].set_pressed_no_signal(on and RadioDial.KEYS[i] == key)
		_stations[i].queue_redraw()
	var by: String = Session.state.builds[id].get("tuned_by", "")
	_tuned_by.text = "Tuned by %s" % by
	_show(_tuned_by, by != "")
	_show(_no_signal, on and _status_of.call(id) == NO_SIGNAL)


# A click on the list tunes straight to it. While it's on, the one it's on stays lit, even when that's the one clicked.
func _pick(key: String) -> void:
	_ask({"station": key})
	refresh()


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
	var ink := ChunkySlider.FILLED
	var dim := UNLIT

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
			draw_rect(Rect2(Vector2(i * (SIZE.x + GAP), 0.0) * each, SIZE * each), ink if i < lit else dim)


# The speaker on the radio's front: cream cloth behind the case's wooden slats.
class Grille:
	extends Control

	# In chunky pixels: how wide it is, and a slat every so many down it, inside an edge.
	const WIDE := 30.0
	const EVERY := 3
	const EDGE := 2

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		resized.connect(queue_redraw)

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _fit() -> void:
		custom_minimum_size.x = WIDE * Pixels.of(self)
		queue_redraw()

	func _draw() -> void:
		var brush := Brush.new(self)
		var each := brush.each
		brush.box(Rect2(Vector2.ZERO, size), Paint.CHINA, Brush.DARK)
		var high := floori(size.y / each)
		var y := EDGE + 1
		while y + 1 < high - EDGE:
			var corner := Brush.snapped_on(self, Vector2(EDGE * each, y * each))
			draw_rect(Rect2(corner, Vector2(size.x - EDGE * 2.0 * each, each)), Paint.SLATS_SHADE)
			y += EVERY
