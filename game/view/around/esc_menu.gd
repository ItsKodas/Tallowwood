class_name EscMenu
extends ChunkyPanel

# What Esc opens: keep playing, Settings, who's playing, the address for friends and the way out. Everything waits behind it, unless a
# friend's here.

signal closed
signal left
signal settings_pressed

const WIDTH := 400.0
# Left above and below a page, so it never touches the window's edge.
const ROOM := 24.0
const NOT_SAVED := "Test stop: nothing here is saved"

var _router: Router
# Null without Steam. Then there's nothing about it here.
var _steam: SteamApp
# Off while Settings is open on top, so Enter presses that and not this.
var hears_enter := true
# Where Invite only is kept.
var _settings_path := ViewSettings.SETTINGS_FILE
# Null without Discord.
var _discord: Discord
# What a page that's too long for the window scrolls in, or null.
var _scroll: ChunkyScroll = null
var _body := Chunky.stack([], 10)
# On the first page, and only seen while the game waits: a friend can come or go while this is open.
var _paused: Control = null


func _init(router: Router, steam: SteamApp = null, settings_path := ViewSettings.SETTINGS_FILE, discord: Discord = null) -> void:
	_steam = steam if steam != null and steam.is_on() else null
	_settings_path = settings_path
	_discord = discord
	_router = router
	super([_body], 18.0)
	_body.custom_minimum_size.x = WIDTH
	_show_first()


func _ready() -> void:
	get_viewport().size_changed.connect(_refit)
	_refit()


func _process(_delta: float) -> void:
	if is_instance_valid(_paused) and not _paused.is_queued_for_deletion() and _paused.visible != Session.is_paused():
		_paused.visible = Session.is_paused()
		reset_size()


func _show_first() -> void:
	var rows := [
		_button([{"icon": "flame"}, {"words": "Keep playing"}], closed.emit, true),
		_button([{"words": "Settings"}], settings_pressed.emit),
	]
	_paused = Chunky.label("Paused", Brush.WORDS, Chunky.FAINT)
	_paused.visible = Session.is_paused()
	rows.push_front(_paused)
	# A test stop's gone once it's left.
	var is_lost := Session.is_host() and not Session.is_saved()
	if is_lost:
		rows.push_front(Chunky.label(NOT_SAVED, Brush.WORDS, Chunky.FAINT))
	if Session.state.place_name != "":
		rows.push_front(Chunky.label(Session.state.place_name, Chunky.TITLE))
	rows.append(_button([{"words": "Players"}], func(): _show_page("Players", PlayersPage.new())))
	if Session.is_host():
		rows.append(_button([{"icon": "ute"}, {"words": "Invite friends"}], func(): _show_page("Invite friends", Invite.new(_router, _steam, _settings_path, _discord))))
	# Only the host invites to an invite-only game.
	elif _steam != null and Session.steam_host() != "" and not Session.is_invite_only():
		rows.append(_button([{"icon": "ute"}, {"words": "Invite Steam friends"}], func(): _steam.invite(SteamWire.connect_for(Session.steam_host(), Session.party()))))
	rows.append(_button([{"words": "Save and leave" if Session.is_host() and not is_lost else "Leave"}], left.emit))
	_show(rows)


# Enter presses the orange button here too, and never reaches anything behind.
func _unhandled_input(event: InputEvent) -> void:
	if hears_enter and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		closed.emit()


func _show_page(title: String, page: Control) -> void:
	_scroll = ChunkyScroll.new(page)
	# Tabbing to a button below the fold brings it into view.
	_scroll.follow_focus = true
	_show([Chunky.label(title, Chunky.TITLE), _scroll, _button([{"words": "Back"}], _show_first)])
	_refit()


# What this much window leaves for the page: the title and Back stay, and the rest scrolls.
func _refit() -> void:
	var scroll := _scroll
	if scroll == null or not is_inside_tree():
		return
	scroll.at_most = INF
	await get_tree().process_frame
	if not is_inside_tree() or scroll != _scroll:
		return
	var chrome := _body.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y + 36.0
	scroll.at_most = maxf(60.0, get_viewport_rect().size.y - chrome - ROOM * 2.0)
	reset_size()


func _show(rows: Array) -> void:
	_scroll = null if not rows.has(_scroll) else _scroll
	for row in _body.get_children():
		_body.remove_child(row)
		row.queue_free()
	for row in rows:
		_body.add_child(row)
	reset_size()


static func _button(parts: Array, pressed: Callable, is_main := false) -> ChunkyButton:
	return ChunkyButton.new(parts, pressed, is_main)
