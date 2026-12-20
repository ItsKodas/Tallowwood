class_name EscMenu
extends ChunkyPanel

# What Esc opens: keep playing, Settings, the address for friends and the way out. The day only goes on behind it if friends
# could be here.

signal closed
signal left
signal settings_pressed

const WIDTH := 400.0

var _router: Router
# Null without Steam. Then there's nothing about it here.
var _steam: SteamApp
# Off while Settings is open on top, so Enter presses that and not this.
var hears_enter := true
# Where Invite only is kept.
var _settings_path := ViewSettings.SETTINGS_FILE
var _body := Chunky.stack([], 10)


func _init(router: Router, steam: SteamApp = null, settings_path := ViewSettings.SETTINGS_FILE) -> void:
	_steam = steam if steam != null and steam.is_on() else null
	_settings_path = settings_path
	_router = router
	super([_body], 18.0)
	_body.custom_minimum_size.x = WIDTH
	_show_first()


func _show_first() -> void:
	var rows := [
		_button([{"icon": "flame"}, {"words": "Keep playing"}], closed.emit, true),
		_button([{"words": "Settings"}], settings_pressed.emit),
	]
	if Session.is_paused():
		rows.push_front(Chunky.label("Paused", Brush.WORDS, Chunky.FAINT))
	if Session.state.place_name != "":
		rows.push_front(Chunky.label(Session.state.place_name, Chunky.TITLE))
	if Session.is_host():
		rows.append(_button([{"icon": "ute"}, {"words": "Invite friends"}], func(): _show_page("Invite friends", Invite.new(_router, _steam, _settings_path))))
	elif _steam != null and Session.steam_host() != "":
		rows.append(_button([{"icon": "ute"}, {"words": "Invite Steam friends"}], func(): _steam.invite(SteamWire.connect_for(Session.steam_host(), Session.party()))))
	rows.append(_button([{"words": "Save and leave" if Session.is_host() else "Leave"}], left.emit))
	_show(rows)


# Enter presses the orange button here too, and never reaches anything behind.
func _unhandled_input(event: InputEvent) -> void:
	if hears_enter and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		closed.emit()


func _show_page(title: String, page: Control) -> void:
	_show([Chunky.label(title, Chunky.TITLE), page, _button([{"words": "Back"}], _show_first)])


func _show(rows: Array) -> void:
	for row in _body.get_children():
		_body.remove_child(row)
		row.queue_free()
	for row in rows:
		_body.add_child(row)
	reset_size()


static func _button(parts: Array, pressed: Callable, is_main := false) -> ChunkyButton:
	return ChunkyButton.new(parts, pressed, is_main)
