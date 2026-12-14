class_name Main
extends Control

# The game's scene. It passes on what Session says to the place, the people, the corner, the guide and my hands, and
# tells whoever listens when E is pressed at a station.

signal use_pressed(station: String)

# Starts a game from the command line until there's a lobby.
const TRY_OUT := "res://tools/try_out.gd"
# The middle of the picture is this high up a person.
const EYE_HEIGHT := 0.7
# The camera stops following this close to the edges of the map. It stops early on the road side.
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
# Full size, on top of everything. The strip of choices at a station goes in here.
var panels := Control.new()
# Where E would work now, or "".
var station := ""

# Off in tests, so nothing starts by itself.
var reads_command_line := true

var _overlay: Overlay
var _hud := Hud.new()
var _radio_note := RadioNote.new()
var _ticket_note := TicketNote.new(_hud)
var _guide: Guide
var _music_button: MusicButton


func _ready() -> void:
	theme = PlainLook.theme()
	screen.world.add_child(place)
	screen.world.add_child(crew)
	screen.world.add_child(placing.outline)
	screen.world.add_child(WarmUp.new())
	_overlay = Overlay.new(screen, place, crew)
	_guide = Guide.new(self, _overlay)
	var music := Music.new()
	_music_button = MusicButton.new(music)
	for layer in [screen, _overlay, _hud, _radio_note, _ticket_note, placing, ready_note, _guide, music, _music_button, panels, hands]:
		add_child(layer)
	for layer in [_overlay, _guide, _hud, _radio_note, _ticket_note, placing, panels]:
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
	crew.ticket = hands.ticket
	_ticket_note.show_ticket(place.view, hands.ticket)
	crew.step(delta)
	station = place.station_near(Vector3(crew.spot.x, 0.0, crew.spot.y), crew.facing, Session.me)
	place.highlight(station)
	place.yard.mark(crew.tickets())
	if hands.panel != null:
		hands.panel.tickets = crew.tickets()
	_overlay.shows_names = Input.is_action_pressed("show_names")
	placing.step(delta)
	var middle := placing.looks_at(crew.spot).clamp(FOLLOWS_WITHIN.position, FOLLOWS_WITHIN.end)
	screen.look_at_spot(Vector3(middle.x, EYE_HEIGHT, middle.y))
	_guide.seat_strip()
	_overlay.keep_clear = keep_clear()
	if not place.sky.light.is_empty():
		screen.show_light(place.sky.light)


func _exit_tree() -> void:
	Blocks.kept.clear()
	Icons.kept.clear()
	Brush.kept_font = null


# Where everything along the edges of the screen is.
func edges() -> Array:
	var out := [_hud.covers(), _music_button.get_global_rect(), _radio_note.covers(), _ticket_note.covers(), ready_note.covers()]
	return out.filter(func(rect): return rect.has_area())


# The same, and an open strip.
func keep_clear() -> Array:
	var strip := [] if hands.panel == null else [hands.panel.covers(), hands.panel.explains()]
	return edges() + strip.filter(func(rect): return rect.has_area())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use") and station != "" and keys.are_free():
		use_pressed.emit(station)


func _on_joined(_player: String, spot: Vector2, facing: float) -> void:
	place.clear()
	hands.reset()
	_hud.clear()
	_guide.clear()
	_radio_note.hide()
	_ticket_note.hide()
	ready_note.hide()
	crew.enter(spot, facing)


func _on_state_changed(view: Dictionary) -> void:
	place.show_view(view)
	crew.show_view(view)
	hands.show_view(view)
	_hud.show_view(view, Session.me)
	_radio_note.show_view(view)
	ready_note.show_view(view, Session.me)
	_guide.show_view(view)
