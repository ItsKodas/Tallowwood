class_name Main
extends Control

# The game's scene. It passes on what Session says to the place, the people, the corner, the guide and my hands, and
# tells whoever listens when E is pressed at a station.

signal use_pressed(station: String)

# Starts a game from the command line, for testing. Friends' copies don't have it.
const TRY_OUT := "res://tools/try_out.gd"
# The middle of the picture is this high up a person.
const EYE_HEIGHT := 0.7
# Any smaller and the character screen doesn't fit.
const SMALLEST_WINDOW := Vector2i(740, 620)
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
# The title, the opening, the lobby and everything else that isn't playing.
var around: Around
# The picture behind the title screen, over the whole place. null until it's first needed.
var title: TitleView = null
# The picture behind the opening. It's made with the title and drawn under it for a moment, because its first picture takes
# most of a second.
var stage: Stage = null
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
# Whether the place is only for show, because nobody's playing yet.
var _is_dusk_scene := false
var _warm_up := WarmUp.new()


func _ready() -> void:
	get_window().min_size = SMALLEST_WINDOW
	# Everything on it, or letters and pictures go blurry.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	theme = PlainLook.theme()
	screen.world.add_child(place)
	screen.world.add_child(crew)
	screen.world.add_child(placing.outline)
	screen.world.add_child(_warm_up)
	_overlay = Overlay.new(screen, place, crew)
	_guide = Guide.new(self, _overlay)
	var music := Music.new()
	_music_button = MusicButton.new(music)
	around = Around.new(self, music)
	for layer in [screen, _overlay, _hud, _radio_note, _ticket_note, placing, ready_note, _guide, music, _music_button, panels, around, hands]:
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
	if reads_command_line:
		_start_from(Options.read(OS.get_cmdline_user_args()))


func _process(delta: float) -> void:
	hands.step(delta)
	crew.busy = hands.work.word
	crew.ticket = hands.ticket
	_ticket_note.show_ticket(place.view, hands.ticket)
	crew.step(delta)
	station = "" if _is_dusk_scene else place.station_near(Vector3(crew.spot.x, 0.0, crew.spot.y), crew.facing, Session.me)
	place.highlight(station)
	place.yard.mark(crew.tickets())
	if hands.panel != null:
		hands.panel.tickets = crew.tickets()
	_overlay.shows_names = around.showing == "lobby" or Input.is_action_pressed("show_names") and keys.are_free()
	placing.step(delta)
	var middle: Vector2 = placing.looks_at(crew.spot).clamp(FOLLOWS_WITHIN.position, FOLLOWS_WITHIN.end)
	screen.look_at_spot(Vector3(middle.x, EYE_HEIGHT, middle.y))
	_guide.seat_strip()
	_overlay.keep_clear = keep_clear()
	if stage != null and not is_instance_valid(_warm_up):
		stage.visible = around.showing == "opening"
	var is_covered := stage != null and stage.visible or title != null and title.visible
	_overlay.visible = not is_covered
	screen.rests = is_covered and not is_instance_valid(_warm_up)
	if not place.sky.light.is_empty():
		screen.show_light(place.sky.light)


func _exit_tree() -> void:
	Blocks.kept.clear()
	Icons.kept.clear()
	Brush.kept_font = null


# The stop at dusk with nobody working in it, behind the opening and the lobby.
func show_dusk() -> void:
	if not _is_dusk_scene:
		_is_dusk_scene = true
		place.clear()
		place.show_view(DuskScene.view())
	crew.show_view(place.view)


# Kept while it's hidden, so going back to it is instant.
func show_title(is_up: bool) -> void:
	if is_up and title == null:
		title = TitleView.new()
		add_child(title)
		move_child(title, screen.get_index() + 1)
		_make_stage()
	if title != null:
		title.visible = is_up


func show_stage() -> void:
	_make_stage()
	stage.start()
	stage.show()


func _make_stage() -> void:
	if stage == null:
		stage = Stage.new()
		add_child(stage)
		move_child(stage, screen.get_index() + 1)


# How far down the note at the top of the screen reaches, or 0.
func top_note_end() -> float:
	return _radio_note.covers().end.y


# How far the corner reaches from the left, or 0.
func corner_end() -> float:
	return _hud.covers().end.x


# Where everything along the edges of the screen is.
func edges() -> Array:
	var out := [_hud.covers(), _music_button.get_global_rect(), _radio_note.covers(), _ticket_note.covers(), ready_note.covers()] + around.covers()
	return out.filter(func(rect): return rect.has_area())


# The same, and an open strip.
func keep_clear() -> Array:
	var strip := [] if hands.panel == null else [hands.panel.covers(), hands.panel.explains()]
	return edges() + strip.filter(func(rect): return rect.has_area())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use") and station != "" and keys.are_free():
		use_pressed.emit(station)
	elif event.is_action_pressed("ui_cancel"):
		around.press_esc()


# A second copy on one PC needs its own folder, because the host tells people apart by what's in it. Any other option is
# for try_out.gd.
func _start_from(options: Dictionary) -> void:
	get_window().title = "One Dusk"
	WindowSize.fit(get_window())
	if options.has("copy"):
		Session.folder = "user://copy_%d/" % options.copy.to_int()
		DirAccess.make_dir_recursive_absolute(Session.folder)
		options.erase("copy")
	if not options.is_empty() and ResourceLoader.exists(TRY_OUT):
		add_child(load(TRY_OUT).new(self, options))
	else:
		around.open()


# Nobody here and nothing going on.
func empty() -> void:
	_is_dusk_scene = false
	place.clear()
	hands.reset()
	_hud.clear()
	_guide.clear()
	_radio_note.hide()
	_ticket_note.hide()
	ready_note.hide()
	crew.clear()


func _on_joined(_player: String, spot: Vector2, facing: float) -> void:
	empty()
	crew.enter(spot, facing)


# From the lobby the visitors drive off and the light goes round to the next day, with no jump.
func _on_state_changed(view: Dictionary) -> void:
	_is_dusk_scene = false
	place.show_view(view)
	crew.show_view(view)
	hands.show_view(view)
	_hud.show_view(view, Session.me)
	_radio_note.show_view(view)
	ready_note.show_view(view, Session.me)
	_guide.show_view(view)
