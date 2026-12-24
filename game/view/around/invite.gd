class_name Invite
extends ChunkyPanel

# The join code to send friends, the address and password for anyone who'd rather type those, whether the router is
# letting them in, and Invite only. Opening this also starts letting friends join, if they can't already.

const WIDTH := 330.0
const LOOK_SECONDS := 3.0
const THANKS_SECONDS := 2.0
const MOST_AT_HOME := 2
const INVITE_ONLY_ON := "Invite only: On"
const INVITE_ONLY_OFF := "Invite only: Off"

# null in tests.
var _router: Router
# null without Steam.
var _steam: SteamApp
var _rows := Chunky.stack([], 8)
var _password := LineEdit.new()
var _about_password := Chunky.paragraph(ConnectWords.PASSWORD_IS_FOR, WIDTH - 90.0, Brush.WORDS - 1, Chunky.FAINT)
var _shown := []
var _settings_path := ViewSettings.SETTINGS_FILE
var _invite_only := ChunkyButton.new([{"words": INVITE_ONLY_ON}])
var _about_invite_only := Chunky.paragraph("", WIDTH - 130.0, Brush.WORDS - 1, Chunky.FAINT)


# discord is null without it. With neither Steam nor Discord there's no Join button to hide, so no Invite only.
func _init(router: Router, steam: SteamApp = null, settings_path := ViewSettings.SETTINGS_FILE, discord: Discord = null) -> void:
	_router = router
	_settings_path = settings_path
	_steam = steam if steam != null and steam.is_on() else null
	_password.text = Session.password()
	_password.max_length = Door.LONGEST
	_password.text_changed.connect(func(text): _about_password.text = ConnectWords.PASSWORD_IS_FOR if text.strip_edges() == Session.password() else ConnectWords.PRESS_CHANGE)
	_password.text_submitted.connect(func(_text): _change_password())
	var change := ChunkyButton.new([{"words": "Change"}], _change_password)
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_about_password.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_invite_only.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_invite_only.pressed.connect(_switch_invite_only)
	_about_invite_only.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show_invite_only()
	var parts: Array = [_rows, Chunky.field(_password, WIDTH), Chunky.row([change, _about_password])]
	if _steam != null or discord != null:
		parts.append(Chunky.row([_invite_only, _about_invite_only]))
	else:
		_invite_only.free()
		_about_invite_only.free()
	# A joiner in an invite-only game leaves inviting to the host.
	if _steam != null and (Session.is_host() or not Session.is_invite_only()):
		parts.push_front(ChunkyButton.new([{"icon": "ute"}, {"words": "Invite Steam friends"}], _invite_on_steam))
	super(parts, 12.0, 8)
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
	var rows := _rows_for(is_open)
	if rows == _shown:
		return
	_shown = rows
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for row in rows:
		_rows.add_child(_to_copy(row.copy) if row.has("copy") else Chunky.paragraph(row.words, WIDTH, Brush.WORDS - 1, row.color))
	reset_size()


# [{copy} or {words, color}]
func _rows_for(is_open: bool) -> Array:
	if not is_open:
		return [{"words": ConnectWords.NOT_OPEN, "color": PlainLook.RATINGS.poor}]
	# Open by Steam alone: the port's busy, so there's no code or address.
	if not Session.has_codes():
		return [{"words": ConnectWords.STEAM_ONLY, "color": PlainLook.RATINGS.okay}]
	if _router == null:
		return []
	var out := []
	var is_asking := _router.how in ["", Router.TRYING]
	if _router.address != "":
		out.append({"words": ConnectWords.SEND_CODE, "color": Brush.LIGHT})
		out.append({"copy": Session.join_code(_router.address, _router.port)})
	elif not is_asking:
		out.append({"words": ConnectWords.NO_PUBLIC_ADDRESS, "color": PlainLook.RATINGS.poor})
	out.append({"words": ConnectWords.about(_router), "color": Chunky.FAINT if is_asking or _router.how == Router.OPEN else PlainLook.RATINGS.okay})
	var at_home := [_router.here] if _router.here != "" else PcAddresses.at_home().slice(0, MOST_AT_HOME)
	if not at_home.is_empty():
		out.append({"words": ConnectWords.IN_THE_HOUSE, "color": Chunky.FAINT})
		out.append_array(at_home.map(func(address): return {"copy": Session.join_code(address, Session.port())}))
	if _router.address != "":
		out.append({"words": ConnectWords.BY_ADDRESS, "color": Brush.LIGHT})
		out.append({"copy": PcAddresses.full(_router.address, _router.port)})
	return out


# Steam's own list of friends, in its overlay. Only once the game's open, which this page does as soon as it's shown.
func _invite_on_steam() -> void:
	if Session.steam_host() != "":
		_steam.invite(SteamWire.connect_for(Session.steam_host(), Session.party()))


func _change_password() -> void:
	var is_same := _password.text.strip_edges() == Session.password()
	if is_same:
		_about_password.text = ConnectWords.PASSWORD_IS_FOR
	elif Session.change_password(_password.text):
		_about_password.text = ConnectWords.PASSWORD_CHANGED
		_password.text = Session.password()
		_password.release_focus()
		_look()
	else:
		_about_password.text = ConnectWords.SHORT_PASSWORD


# Kept on this PC, and Steam and Discord hear straight away.
func _switch_invite_only() -> void:
	Session.set_invite_only(not Session.invite_only)
	ViewSettings.save_invite_only(Session.invite_only, _settings_path)
	_show_invite_only()


func _show_invite_only() -> void:
	_invite_only.parts = [{"words": INVITE_ONLY_ON if Session.invite_only else INVITE_ONLY_OFF}]
	_about_invite_only.text = ConnectWords.INVITE_ONLY_ON if Session.invite_only else ConnectWords.INVITE_ONLY_OFF


# Copying gives just this, with nothing around it.
func _to_copy(what: String) -> Control:
	var words := Chunky.label(what)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([words, copy_button("Copy", func(): return what)])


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
