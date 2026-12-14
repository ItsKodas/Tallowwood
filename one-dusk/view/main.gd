class_name Main
extends Control

# The game's scene. It passes on what Session says to the place, the people, the corner notes and my hands, and
# tells whoever listens when E is pressed at a station.

signal use_pressed(station: String)

# Starts a game from the command line until there's a lobby.
const TRY_OUT := "res://tools/try_out.gd"
# The middle of the picture is this high up a person.
const EYE_HEIGHT := 0.7
# The camera stops following this close to the edges of the map. It stops early on the road side, which keeps
# the radio and the shelves out from under the prompt.
const FOLLOWS_WITHIN := Rect2(3.5, 2.5, 17.0, 8.8)

var screen := PixelScreen.new()
var place := Place.new()
var crew := Crew.new()
# Anything that needs the keyboard, such as a box to type in, takes it here.
var keys := crew.keys
var hands := Hands.new(self)
# Choosing a spot with the mouse.
var placing := Placing.new(self)
var ready_note := ReadyNote.new(func(deed): hands.do(deed))
# Full size, on top of everything. Station panels go in here.
var panels := Control.new()
# Where E would work now, or "".
var station := ""

# Off in tests, so nothing starts by itself.
var reads_command_line := true

var _overlay: Overlay
var _hud := Hud.new()
var _radio_note := RadioNote.new()


func _ready() -> void:
	theme = PlainLook.theme()
	screen.world.add_child(place)
	screen.world.add_child(crew)
	screen.world.add_child(placing.outline)
	screen.world.add_child(WarmUp.new())
	_overlay = Overlay.new(screen, place, crew)
	var music := Music.new()
	for layer in [screen, _overlay, _hud, _radio_note, placing, ready_note, music, MusicButton.new(music), panels, hands]:
		add_child(layer)
	for layer in [_overlay, _hud, placing, panels]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Session.joined.connect(_on_joined)
	Session.looks_changed.connect(crew.show_looks)
	Session.state_changed.connect(_on_state_changed)
	Session.event.connect(place.hear)
	Session.player_moved.connect(crew.hear)
	Session.lost_host.connect(hands.reset)
	use_pressed.connect(hands.use)
	if reads_command_line and ResourceLoader.exists(TRY_OUT):
		add_child(load(TRY_OUT).new(self))


func _process(delta: float) -> void:
	hands.step(delta)
	crew.busy = hands.work.word
	crew.step(delta)
	station = place.station_near(Vector3(crew.spot.x, 0.0, crew.spot.y), crew.facing, Session.me)
	place.highlight(station)
	place.yard.mark(hands.ticket)
	_overlay.prompt = _prompt()
	_overlay.refusals = hands.refusals.showing()
	_overlay.notes = _hud.covers()
	_overlay.panel = Rect2() if hands.panel == null else hands.panel.get_global_rect()
	_overlay.shows_names = Input.is_action_pressed("show_names")
	placing.step(delta)
	var middle := placing.looks_at(crew.spot).clamp(FOLLOWS_WITHIN.position, FOLLOWS_WITHIN.end)
	screen.look_at_spot(Vector3(middle.x, EYE_HEIGHT, middle.y))
	if not place.sky.light.is_empty():
		screen.show_light(place.sky.light)


func _exit_tree() -> void:
	Blocks.kept.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use") and station != "" and keys.are_free():
		use_pressed.emit(station)


func _on_joined(_player: String, spot: Vector2, facing: float) -> void:
	place.clear()
	hands.reset()
	_hud.clear()
	_radio_note.hide()
	ready_note.hide()
	crew.enter(spot, facing)


func _on_state_changed(view: Dictionary) -> void:
	place.show_view(view)
	crew.show_view(view)
	hands.show_view(view)
	_hud.show_view(view, Session.me, hands.mine())
	_radio_note.show_view(view)
	ready_note.show_view(view, Session.me)


func _prompt() -> String:
	if hands.work.word != "":
		return StationWords.working(hands.work.word)
	if placing.is_open():
		return placing.hint
	return StationWords.prompt(station, place.view, Session.me, hands.mine()) if station != "" and keys.are_free() else ""
