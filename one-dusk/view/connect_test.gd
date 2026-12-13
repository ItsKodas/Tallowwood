extends Control

# The connection test. Five friends check from home that they can all join each other.
# For a second copy on the same PC, for testing only, start it with: -- --copy=2

const TITLE := "One Dusk: connection test"
const COPY_OPTION := "--copy="
const REMEMBERED_FILE := "connection_test.cfg"
const REMEMBERED := "last_time"
const MARGIN := 24
const NORMAL_DPI := 96.0

var _start: ConnectStart
var _room := ConnectRoom.new()
var _cover := ColorRect.new()
var _beside := Control.new()
var _panel := ConnectPanel.new()
var _notice := Notice.new()
var _address := ""


func _ready() -> void:
	get_window().title = TITLE
	_read_options()
	_fit_screen()
	theme = PlainLook.theme()
	_start = ConnectStart.new()
	_build()
	_fill_in_last_time()
	_start.host_pressed.connect(_host)
	_start.join_pressed.connect(_join_typed_address)
	_panel.leave_pressed.connect(_ask_to_leave)
	Session.joined.connect(_on_joined)
	Session.looks_changed.connect(_on_looks_changed)
	Session.conditions_changed.connect(func(_conditions): _panel.show_people())
	Session.player_moved.connect(_room.hear)
	Session.could_not_join.connect(_on_could_not_join)
	Session.lost_host.connect(_say_lost)
	await _get_ready()
	_show_start()


# Each copy on one PC needs its own folder, because the host tells people apart by what's in it.
func _read_options() -> void:
	for option in OS.get_cmdline_user_args():
		var number := option.trim_prefix(COPY_OPTION).to_int()
		if option.begins_with(COPY_OPTION) and number > 0:
			Session.folder = "user://copy_%d/" % number
			DirAccess.make_dir_recursive_absolute(Session.folder)
			get_window().title += " (copy %d)" % number


# The window is measured in pixels, so on a very sharp screen it would come out tiny.
func _fit_screen() -> void:
	var window := get_window()
	var room := DisplayServer.screen_get_usable_rect(window.current_screen)
	var bigger := clampf(DisplayServer.screen_get_dpi(window.current_screen) / NORMAL_DPI, 1.0, 3.0)
	var largest := minf(room.size.x / float(window.size.x), room.size.y / float(window.size.y)) * 0.9
	if room.has_area() and bigger > 1.0 and largest > 1.0:
		window.size = Vector2i(window.size * minf(bigger, largest))
		window.move_to_center()


func _build() -> void:
	add_child(_room)
	_cover.color = PlainLook.DUSK
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	_start.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_start)
	_beside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_beside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put_in_corner(PlainLook.title(), Control.PRESET_TOP_LEFT)
	_put_in_corner(PlainLook.label("Walk with WASD or the arrow keys.", PlainLook.SMALL, PlainLook.FAINT), Control.PRESET_BOTTOM_LEFT)
	_put_in_corner(_panel, Control.PRESET_TOP_RIGHT)
	add_child(_beside)
	add_child(_notice)


func _put_in_corner(what: Control, corner: Control.LayoutPreset) -> void:
	_beside.add_child(what)
	what.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, MARGIN)
	what.grow_horizontal = Control.GROW_DIRECTION_BEGIN if corner == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END


# Behind the cover. The words go up a moment before the window may freeze.
func _get_ready() -> void:
	_start.hide()
	_beside.hide()
	var words := PlainLook.label("Getting ready. This can take a few seconds.")
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cover.add_child(words)
	for i in 2:
		await get_tree().process_frame
	await _room.warm_up()
	words.queue_free()


func _show_start() -> void:
	_cover.show()
	_start.show()
	_beside.hide()
	_room.hide()


# Hosting and joining.

func _host() -> void:
	if not _knows_who_i_am():
		return
	_remember()
	if Session.host(_start.look()) != OK:
		_notice.say(ConnectWords.PORT_IN_USE, {"OK": _show_start})


func _join_typed_address() -> void:
	if not _knows_who_i_am():
		return
	_address = PcAddresses.tidy(_start.address())
	if _address == "":
		_notice.say(ConnectWords.NO_ADDRESS if _start.address().strip_edges() == "" else ConnectWords.BAD_ADDRESS, {"OK": _show_start})
		return
	_remember()
	_join()


func _join() -> void:
	_notice.say("Trying %s. This can take up to 10 seconds." % _address, {"Cancel": _leave})
	if Session.join(_address, _start.look()) != OK:
		_on_could_not_join(Session.CANT_REACH)


func _knows_who_i_am() -> bool:
	if _start.look().name == "":
		_notice.say(ConnectWords.NO_NAME, {"OK": _show_start})
		return false
	return true


func _ask_to_leave() -> void:
	if Session.is_host():
		_notice.say("Stop hosting? Everyone else will be disconnected. Copy the results first if you still need them.", {"Keep hosting": func(): pass, "Stop hosting": _leave})
	else:
		_leave()


func _leave() -> void:
	Session.leave()
	_show_start()


# What Session says.

func _on_joined(_player: String, spot: Vector2, facing: float) -> void:
	_notice.hide()
	_cover.hide()
	_start.hide()
	_room.enter(spot, facing)
	_room.show()
	_panel.enter()
	_beside.show()


func _on_looks_changed(looks: Dictionary) -> void:
	_room.show_people(looks)
	_panel.show_people()


func _on_could_not_join(why: String) -> void:
	_notice.say(ConnectWords.advice(why, _address), {"Try again": _join, "Back": _leave})


func _say_lost() -> void:
	_notice.say(ConnectWords.LOST_HOST, {"Try again": _join, "Back": _leave})


# Last time's name, color and address.

func _fill_in_last_time() -> void:
	var file := ConfigFile.new()
	file.load(Session.folder + REMEMBERED_FILE)
	var look := Looks.clean({"name": file.get_value(REMEMBERED, "name", ""), "color": file.get_value(REMEMBERED, "color", "")})
	if not file.has_section_key(REMEMBERED, "name"):
		look.name = ""
		look.color = Looks.CHOICES.color.pick_random()
	_start.fill_in(look, str(file.get_value(REMEMBERED, "address", "")))


func _remember() -> void:
	var file := ConfigFile.new()
	file.set_value(REMEMBERED, "name", _start.look().name)
	file.set_value(REMEMBERED, "color", _start.look().color)
	file.set_value(REMEMBERED, "address", _start.address().strip_edges())
	file.save(Session.folder + REMEMBERED_FILE)
