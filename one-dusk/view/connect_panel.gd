class_name ConnectPanel
extends PanelContainer

# Beside the room: who's here and how their connection is, and for the host, the address to give out.

signal leave_pressed

const WIDTH := 330.0
# Between it and the edge of the window.
const MARGIN := 24
const MOST_ADDRESSES := 4
const MOST_TO_COPY := 2
# Beyond these they scroll, so they never push the buttons off the window. Six people and two VPN addresses fit.
const MOST_LIST_HEIGHT := 200.0
const MOST_ADDRESSES_HEIGHT := 170.0
const ADDRESS_SECONDS := 3.0
const THANKS_SECONDS := 2.0

var _people := PlainLook.stack([], 6)
var _my_fps := PlainLook.label("", PlainLook.SMALL, PlainLook.FAINT)
var _addresses := PlainLook.stack([], 8)
var _nobody_yet := PlainLook.paragraph(ConnectWords.NOBODY_YET, PlainLook.SMALL, PlainLook.FAINT)
var _for_host: VBoxContainer
var _leave := PlainLook.button("Leave", leave_pressed.emit)
var _shown_addresses: Array[Dictionary] = []


func _init() -> void:
	custom_minimum_size.x = WIDTH
	_for_host = PlainLook.stack([
		PlainLook.label("Address for your friends", PlainLook.NORMAL, PlainLook.AMBER), _scrolling(_addresses, MOST_ADDRESSES_HEIGHT), _nobody_yet,
		_copy_button("Copy results", _results),
	], 10)
	add_child(PlainLook.stack([
		PlainLook.label("Who's here", PlainLook.NORMAL, PlainLook.AMBER), _scrolling(_people, MOST_LIST_HEIGHT), _my_fps, _for_host, _leave,
	], 14))
	var timer := Timer.new()
	timer.wait_time = ADDRESS_SECONDS
	timer.autostart = true
	timer.timeout.connect(show_addresses)
	add_child(timer)


func enter() -> void:
	_for_host.visible = Session.is_host()
	_leave.text = "Stop hosting" if Session.is_host() else "Leave"
	_addresses_changed([])
	show_addresses()


func show_people() -> void:
	for row in _people.get_children():
		_people.remove_child(row)
		row.queue_free()
	for player in Session.looks:
		_people.add_child(_person(player, Session.looks[player].color))
	for player in who_left(Session.conditions, Session.looks):
		_people.add_child(_gone(player))
	_nobody_yet.visible = is_nobody_in_yet(Session.conditions, Session.looks)
	if Session.conditions.has(Session.me):
		_my_fps.text = "Your PC: %d frames per second" % roundi(Engine.get_frames_per_second())


# Looks again every few seconds, so turning the VPN on after pressing Host is fine.
func show_addresses() -> void:
	if not Session.is_host():
		return
	var found := PcAddresses.mine().slice(0, MOST_ADDRESSES)
	if found != _shown_addresses or _addresses.get_child_count() == 0:
		_addresses_changed(found)


func _addresses_changed(found: Array[Dictionary]) -> void:
	_shown_addresses = found
	for row in _addresses.get_children():
		row.queue_free()
	if not Session.is_host():
		return
	if not PcAddresses.has_vpn(found):
		_addresses.add_child(PlainLook.paragraph(ConnectWords.NO_VPN, PlainLook.SMALL, PlainLook.RATINGS.poor))
	for each in found.filter(func(f): return f.from != PcAddresses.SAME_HOUSE).slice(0, MOST_TO_COPY):
		_addresses.add_child(_address(each))
	var at_home := PcAddresses.in_the_house(found)
	if at_home != "":
		_addresses.add_child(PlainLook.paragraph(ConnectWords.IN_THE_HOUSE % at_home, PlainLook.SMALL, PlainLook.FAINT))


func _address(each: Dictionary) -> Control:
	var words := PlainLook.stack([PlainLook.label(each.from, PlainLook.SMALL, PlainLook.FAINT), PlainLook.label(each.address)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var copy := _copy_button("Copy", func(): return each.address)
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return PlainLook.row([words, copy])


func _person(player: String, color: String) -> Control:
	var name := PlainLook.label(player + (" (you)" if player == Session.me else ""))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	return PlainLook.row([PlainLook.dot(color), name, _delay(player)])


func _gone(player: String) -> Control:
	var name := PlainLook.label(player, PlainLook.NORMAL, PlainLook.FAINT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	return PlainLook.row([name, PlainLook.label("not connected", PlainLook.SMALL, PlainLook.FAINT)])


# The host is listed first and has no delay to itself.
func _delay(player: String) -> Label:
	if player == Session.looks.keys()[0]:
		return PlainLook.label("host", PlainLook.SMALL, PlainLook.FAINT)
	var theirs: Dictionary = Session.conditions.get(player, {})
	var delay: int = theirs.delay if theirs.get("here", false) else Attendance.NOT_MEASURED
	if delay == Attendance.NOT_MEASURED:
		return PlainLook.label("measuring", PlainLook.SMALL, PlainLook.FAINT)
	var rating := ConnectWords.rating(delay)
	return PlainLook.label("%d ms, %s" % [delay, rating], PlainLook.SMALL, PlainLook.RATINGS[rating])


func _results() -> String:
	var when := Time.get_datetime_string_from_system(false, true).left(16)
	return ConnectWords.results(Session.conditions, Session.me, Session.version, when)


func _copy_button(text: String, what: Callable) -> Button:
	var out := PlainLook.button(text, func(): DisplayServer.clipboard_set(what.call()), PlainLook.SMALL)
	out.pressed.connect(_say_copied.bind(out, text))
	return out


func _say_copied(button: Button, text: String) -> void:
	button.text = "Copied"
	await get_tree().create_timer(THANKS_SECONDS).timeout
	if is_instance_valid(button):
		button.text = text


# As tall as what's in it, up to a point.
static func _scrolling(content: Control, most_height: float) -> ScrollContainer:
	var out := ScrollContainer.new()
	out.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.add_child(content)
	content.minimum_size_changed.connect(func(): out.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, most_height))
	return out


static func who_left(conditions: Dictionary, looks: Dictionary) -> Array:
	return conditions.keys().filter(func(player): return not conditions[player].here and not looks.has(player))


# Someone who got in and left again shows that the firewall isn't the trouble.
static func is_nobody_in_yet(conditions: Dictionary, looks: Dictionary) -> bool:
	return looks.size() == 1 and who_left(conditions, looks).is_empty()
