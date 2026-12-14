class_name Invite
extends ChunkyPanel

# The host's address, with a button that copies what to send friends. It looks again every few seconds, so turning the
# VPN on after pressing Host is fine.

const WIDTH := 270.0
const LOOK_SECONDS := 3.0
const THANKS_SECONDS := 2.0
const MOST_ADDRESSES := 2

var _rows := Chunky.stack([], 8)
var _shown: Variant = null


func _init() -> void:
	super([Chunky.label("Your address, for friends"), _rows], 12.0, 8)
	var timer := Timer.new()
	timer.wait_time = LOOK_SECONDS
	timer.autostart = true
	timer.timeout.connect(func(): show_addresses(PcAddresses.mine()))
	add_child(timer)


func _ready() -> void:
	show_addresses(PcAddresses.mine())


func show_addresses(found: Array[Dictionary]) -> void:
	var is_alone := is_nobody_in_yet(Session.conditions, Session.looks)
	if _shown == [found, is_alone]:
		return
	_shown = [found, is_alone]
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var rows := []
	if not PcAddresses.has_vpn(found):
		rows.append(_small(ConnectWords.NO_VPN, PlainLook.RATINGS.poor))
	for one in found.filter(func(each): return each.from != PcAddresses.SAME_HOUSE).slice(0, MOST_ADDRESSES):
		rows.append(_address(one))
	var at_home := PcAddresses.in_the_house(found.filter(func(each): return each.from == PcAddresses.SAME_HOUSE).slice(0, MOST_ADDRESSES))
	if at_home != "" and not PcAddresses.has_vpn(found):
		rows.append(_small(ConnectWords.IN_THE_HOUSE % at_home))
	if is_alone and PcAddresses.has_vpn(found):
		rows.append(_small(ConnectWords.NOBODY_YET))
	for row in rows:
		_rows.add_child(row)
	reset_size()


# Someone who got in and left again shows that the firewall isn't the trouble.
static func is_nobody_in_yet(conditions: Dictionary, looks: Dictionary) -> bool:
	return looks.size() == 1 and who_left(conditions, looks).is_empty()


static func who_left(conditions: Dictionary, looks: Dictionary) -> Array:
	return conditions.keys().filter(func(player): return not conditions[player].here and not looks.has(player))


func _address(one: Dictionary) -> Control:
	var words := Chunky.stack([Chunky.label(one.address, Chunky.TITLE), Chunky.label(one.from, Brush.WORDS - 2, Chunky.FAINT)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Chunky.row([words, copy_button("Copy", func(): return ConnectWords.invitation(one))])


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


static func _small(text: String, color := Chunky.FAINT) -> PixelLabel:
	return Chunky.paragraph(text, WIDTH, Brush.WORDS - 1, color)
