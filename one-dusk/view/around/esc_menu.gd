class_name EscMenu
extends ChunkyPanel

# What Esc opens: keep playing, the music, the keys, the connections and the way out. The game goes on behind it.

signal closed
signal left
signal finish_pressed

const WIDTH := 400.0
const LEAVE := "Leave the game? The others keep playing, and you can join again while %s is hosting."
const LEAVE_LOBBY := "Leave the game? You can join again until they start."
const STOP := "Stop hosting? The game ends for everyone. You can carry on later from the start of day %d."
const STOP_EARLY := "Stop hosting? The game ends for everyone, and nothing's saved yet."
const STOP_QUESTIONS := "Stop hosting? Anyone still writing answers would lose them."

const FINISH := "Finish here? That's the evening done for everyone, after %s. A few questions next."
const TOO_LATE_TO_FINISH := "Day %d has already started. You can finish here after it."

var _music: Music
var _can_finish := false
var _body := Chunky.stack([], 10)


# can_finish is for the host, between two days.
func _init(music: Music, can_finish := false) -> void:
	_music = music
	_can_finish = can_finish
	super([_body], 18.0)
	_body.custom_minimum_size.x = WIDTH
	_show_first()


# view is what the place shows, or {} in the lobby.
static func before_leaving(view: Dictionary) -> String:
	if not Session.is_host():
		return LEAVE_LOBBY if view.is_empty() else LEAVE % Session.host_name()
	if view.is_empty() or view.phase == "practice":
		return STOP_EARLY
	return STOP_QUESTIONS if view.over else STOP % view.day


static func before_finishing(view: Dictionary) -> String:
	return FINISH % ("1 day" if view.day == 2 else "%d days" % (view.day - 1))


func _show_first() -> void:
	var can_leave := "Stop hosting" if Session.is_host() else "Leave"
	var finish := [_button([{"icon": "ready"}, {"words": "Finish here"}], finish_pressed.emit)] if _can_finish else []
	_show([
		_button([{"icon": "flame"}, {"words": "Keep playing"}], closed.emit, true),
		Chunky.row([Chunky.label("Music"), MusicRow.new(_music)], 12),
		_button([{"key": "E"}, {"words": "How to play"}], _show_page.bind("How to play", KeysPicture)),
		_button([{"icon": "radio"}, {"words": "Connections"}], _show_page.bind("Connections", Connections)),
	] + finish + [
		_button([{"icon": "ute"}, {"words": can_leave}], left.emit),
	])


# Enter presses the orange button here too, and never reaches anything behind.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		closed.emit()


func _show_page(title: String, page: Variant) -> void:
	_show([Chunky.label(title, Chunky.TITLE), page.new(), _button([{"words": "Back"}], _show_first)])


func _show(rows: Array) -> void:
	for row in _body.get_children():
		_body.remove_child(row)
		row.queue_free()
	for row in rows:
		_body.add_child(row)
	reset_size()


static func _button(parts: Array, pressed: Callable, is_main := false) -> ChunkyButton:
	return ChunkyButton.new(parts, pressed, is_main)
