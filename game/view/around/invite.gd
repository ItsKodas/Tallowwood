class_name Invite
extends ChunkyPanel

# The host's address on the internet and the port, with a button that copies what to send friends, and whether the router
# is letting them in. Opening this is also what starts letting friends join.

const WIDTH := 330.0
const LOOK_SECONDS := 3.0
const THANKS_SECONDS := 2.0
const MOST_AT_HOME := 2

# null in tests.
var _router: Router
var _rows := Chunky.stack([], 8)
var _shown := []


func _init(router: Router) -> void:
	_router = router
	super([Chunky.label("Your public IP address and port"), _rows], 12.0, 8)
	var timer := Timer.new()
	timer.wait_time = LOOK_SECONDS
	timer.autostart = true
	timer.timeout.connect(_look)
	add_child(timer)


func _ready() -> void:
	if _router != null:
		_router.changed.connect(_look)
		_router.check_soon()
	_look()


func _look() -> void:
	if not Session.is_host():
		return
	var is_open := Session.open_up() == OK
	var is_alone: bool = Session.people_here().size() < 2
	var rows := _rows_for(is_open, is_alone)
	if rows == _shown:
		return
	_shown = rows
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for row in rows:
		_rows.add_child(_address(row.address) if row.has("address") else Chunky.paragraph(row.words, WIDTH, Brush.WORDS - 1, row.color))
	reset_size()


# [{address} or {words, color}]
func _rows_for(is_open: bool, is_alone: bool) -> Array:
	if not is_open:
		return [{"words": ConnectWords.NOT_OPEN, "color": PlainLook.RATINGS.poor}]
	if _router == null:
		return []
	var out := []
	var is_asking := _router.how in ["", Router.TRYING]
	if _router.address != "":
		out.append({"address": PcAddresses.full(_router.address, _router.port)})
	elif not is_asking:
		out.append({"words": ConnectWords.NO_PUBLIC_ADDRESS, "color": PlainLook.RATINGS.poor})
	out.append({"words": ConnectWords.about(_router), "color": Chunky.FAINT if is_asking or _router.how == Router.OPEN else PlainLook.RATINGS.okay})
	if is_alone and _router.how == Router.OPEN:
		out.append({"words": ConnectWords.NOBODY_YET, "color": Chunky.FAINT})
	var at_home := [_router.here] if _router.here != "" else PcAddresses.at_home().slice(0, MOST_AT_HOME)
	if not at_home.is_empty():
		out.append({"words": ConnectWords.IN_THE_HOUSE % " or ".join(at_home.map(PcAddresses.full.bind(Session.port()))), "color": Chunky.FAINT})
	return out


func _address(full: String) -> Control:
	var words := Chunky.label(full, Chunky.TITLE)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([words, copy_button("Copy", func(): return ConnectWords.INVITATION % full)])


# Says so once it's done.
static func copy_button(text: String, what: Callable) -> ChunkyButton:
	var out := ChunkyButton.new([{"words": text}])
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.pressed.connect(func():
		DisplayServer.clipboard_set(what.call())
		out.parts = [{"words": "Copied"}]
		# The button's own tween, so it goes when the button does.
		out.create_tween().tween_callback(func(): out.parts = [{"words": text}]).set_delay(THANKS_SECONDS))
	return out
