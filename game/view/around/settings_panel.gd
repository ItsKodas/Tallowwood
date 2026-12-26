class_name SettingsPanel
extends ChunkyPanel

# The settings, in tabs: Sound, Game, Controls and Online. It opens from the Esc menu, and from the title screen too. A line
# along the bottom says what's under the pointer. What doesn't fit a small window scrolls.

signal closed

const TABS := ["Sound", "Game", "Controls", "Online"]
const WIDTH := 760.0
const NAME_WIDTH := 190.0
# Left round the panel, so it never touches the window's edge.
const ROOM := 24.0
const DISCORD_TIP := "Whether Discord shows you playing, and friends can join from there"
const FRIENDS_OF_FRIENDS_TIP := "Whether people who aren't your Steam friends can join through someone here."
const INVITE_ONLY_TIP := "On, friends need a Steam invite or a code. Off, they can click Join on you in any game you host"
const PORT_TIP := "The port friends join on, from 1024 to 65535"
const ROUTER_TIP := "Whether I ask your router to let friends in when you host"
const NEXT_HOST := "Used from the next time you host"
const UNDERGROUND_TIP := "Whether the black down the mine is a little lighter, for anyone who can't see in it"
const BREEZE_TIP := "How much the grass and trees move. Less has thinner grass and is easier on your PC. Still stops them moving"
const CONSOLE_TIP := "Commands for testing, on the title screen and while you host: give yourself things, or open a stop part way through the game"
const GUIDE_TIP := "Whether a new game starts with the first-days guide: one small goal at a time, up to your first salad sold"

# The tab I had open last, until the game closes.
static var last_tab := "Sound"

var _parts: Dictionary
var _folder := ""
var _settings_path := ViewSettings.SETTINGS_FILE
var _tab := ""
var _tab_buttons := {}
var _content := Chunky.stack([], 14)
var _scroll := ChunkyScroll.new(_content)
var _help := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
# The strip's room: two lines on Controls, whose tips are long, so pointing at one never makes the panel taller.
var _help_room := Chunky.stack([_help], 0)
var _body := Chunky.stack([], 12)
var _full_switch: ChunkyButton = null
var _port: LineEdit = null
var _controls: ControlsPage = null
# Along the bottom: Back, and Reset all while Controls shows.
var _bottom: HBoxContainer
# The last port that was fine, for when I type something that isn't.
var _good_port := ""


# parts: music, sounds, radio and all (Volumes), night, ui, full_screen (null in tests), discord and steam (null without),
# settings_path, and folder, where the port is kept.
func _init(parts: Dictionary) -> void:
	_parts = parts
	_folder = parts.get("folder", "")
	_settings_path = parts.get("settings_path", ViewSettings.SETTINGS_FILE)
	super([_body], 18.0)
	# No card behind it, like the start of the day's, reads through.
	solid = true
	_content.custom_minimum_size.x = WIDTH
	_help.at_least = WIDTH
	_help.custom_minimum_size.y = Brush.words_size("Mg", -1.0, Brush.WORDS - 1).y
	var tabs := Chunky.row([], 8)
	for name: String in TABS:
		var tab := ChunkyButton.new([{"words": name}], show_tab.bind(name))
		tab.toggle_mode = true
		tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_tab_buttons[name] = tab
		tabs.add_child(tab)
	var back := ChunkyButton.new([{"words": "Back"}], closed.emit)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(tabs)
	_body.add_child(_scroll)
	_body.add_child(_help_room)
	_bottom = Chunky.row([spacer, back], 8)
	_body.add_child(_bottom)
	show_tab(last_tab if last_tab in TABS else TABS[0])


func _ready() -> void:
	# A port typed and never entered is kept when this closes.
	tree_exiting.connect(_check_port)
	var ui: UiSize = _parts.get("ui")
	if ui != null:
		ui.changed.connect(_refit)
	var full_screen: FullScreen = _parts.get("full_screen")
	if full_screen != null:
		full_screen.changed.connect(_follow_full_screen)
	_refit()


# What this much window leaves for the rows: what's above and below them stays, and the rest scrolls.
func _refit() -> void:
	if not is_inside_tree():
		return
	_scroll.at_most = INF
	_help_room.custom_minimum_size.y = Brush.words_size("Mg\nMg" if _controls != null else "Mg", -1.0, Brush.WORDS - 1).y
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var chrome := _body.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y + 36.0
	_scroll.at_most = maxf(60.0, get_viewport_rect().size.y - chrome - ROOM * 2.0)


func show_tab(name: String) -> void:
	if not name in TABS:
		return
	_tab = name
	last_tab = name
	if _port != null:
		_check_port()
		_port = null
	_full_switch = null
	if _controls != null:
		_controls.cancel()
		# The page frees it as it goes.
		if is_instance_valid(_controls.reset_all) and _controls.reset_all.get_parent() == _bottom:
			_bottom.remove_child(_controls.reset_all)
		_controls = null
	for tab: String in _tab_buttons:
		_tab_buttons[tab].set_pressed_no_signal(tab == name)
	for row in _content.get_children():
		_content.remove_child(row)
		row.queue_free()
	for row in _rows(name):
		_content.add_child(row)
	if _controls != null:
		_bottom.add_child(_controls.reset_all)
		_bottom.move_child(_controls.reset_all, 0)
	help("")
	_refit()


func tab() -> String:
	return _tab


# The Controls page while its tab is open, else null.
func controls() -> ControlsPage:
	return _controls


# What the strip along the bottom says.
func help(words: String) -> void:
	_help.text = words


# Esc steps back inside here first. False when there's nothing here to step back from.
func back() -> bool:
	if _controls != null and _controls.is_waiting():
		_controls.cancel()
		return true
	if _port != null and _port.has_focus():
		_port.release_focus()
		return true
	return false


func _rows(name: String) -> Array:
	match name:
		"Sound":
			return _sound_rows()
		"Game":
			return _game_rows()
		"Controls":
			_controls = ControlsPage.new(help)
			return [_controls]
		"Online":
			return _online_rows()
	return []


func _sound_rows() -> Array:
	return [
		_row("Master", MusicRow.new(_parts.all), "How loud the whole game is. Music, Sounds and Radio are each a share of it", "Turns everything below up or down"),
		_row("Music", MusicRow.new(_parts.music), "How loud the music is"),
		_row("Sounds", MusicRow.new(_parts.sounds), "How loud the sounds are"),
		_row("Radio", MusicRow.new(_parts.radio), "How loud the radios are"),
	]


func _game_rows() -> Array:
	var rows := [
		_row("UI size", SizeRow.new(_parts.ui), "How big words and boxes are"),
		_row("Night", NightRow.new(_parts.night), "How bright nights are"),
		_row("Brighter underground", _switch("On", "Off", func() -> bool: return _parts.night.is_brighter_underground, func() -> void:
			_parts.night.set_brighter_underground(not _parts.night.is_brighter_underground)
			_parts.night.save_settings()), UNDERGROUND_TIP),
		_row("Grass and wind", _choice({Breeze.FULL: "Full", Breeze.LESS: "Less", Breeze.STILL: "Still"}, func() -> String: return Breeze.choice, func(to: String) -> void:
			Breeze.choice = to
			ViewSettings.save_breeze(to, _settings_path)
			if _parts.has("breeze"):
				_parts.breeze.call()), BREEZE_TIP),
	]
	var full_screen: FullScreen = _parts.get("full_screen")
	_full_switch = _switch("On", "Off", func() -> bool: return full_screen != null and full_screen.is_full(), func() -> void:
		if full_screen != null:
			full_screen.switch())
	var key := Chunky.label("F11", Brush.WORDS - 1, Chunky.FAINT)
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rows.append(_row("Full screen", Chunky.row([_full_switch, key], 10), "F11 or Alt + Enter does it too"))
	rows.append(_row("First-days guide", _switch("Yes", "No", func() -> bool: return Session.guides, func() -> void:
		Session.guides = not Session.guides
		ViewSettings.save_guide(Session.guides, _settings_path)), GUIDE_TIP, "For new games you host"))
	var console_switch := _switch("On", "Off", func() -> bool: return Console.is_on, func() -> void:
		Console.is_on = not Console.is_on
		ViewSettings.save_console(Console.is_on, _settings_path))
	var console_key := Chunky.label("The key left of 1", Brush.WORDS - 1, Chunky.FAINT)
	console_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rows.append(_row("Console", Chunky.row([console_switch, console_key], 10), CONSOLE_TIP))
	return rows


func _online_rows() -> Array:
	var rows := []
	var discord: Discord = _parts.get("discord")
	if discord != null:
		rows.append(_row("Discord", _switch("Shown", "Hidden", discord.is_on, func() -> void:
			discord.set_on(not discord.is_on())
			ViewSettings.save_discord(discord.is_on(), _settings_path)), DISCORD_TIP))
	var steam: SteamApp = _parts.get("steam")
	if steam != null and steam.is_on():
		rows.append(_row("Friends of friends", _switch("Can join", "Can't join", func() -> bool: return Session.friends_of_friends, func() -> void:
			Session.friends_of_friends = not Session.friends_of_friends
			ViewSettings.save_friends_of_friends(Session.friends_of_friends, _settings_path)), FRIENDS_OF_FRIENDS_TIP, "Through Steam, while you host"))
	if discord != null or (steam != null and steam.is_on()):
		rows.append(_row("Invite only", _switch("On", "Off", func() -> bool: return Session.invite_only, func() -> void:
			Session.set_invite_only(not Session.invite_only)
			ViewSettings.save_invite_only(Session.invite_only, _settings_path)), INVITE_ONLY_TIP, "While you host"))
	rows.append(_row("Port", _port_row(), PORT_TIP, NEXT_HOST))
	rows.append(_row("Open it on my router", _switch("On", "Off", func() -> bool: return ViewSettings.load_open_router(_settings_path), func() -> void:
		ViewSettings.save_open_router(not ViewSettings.load_open_router(_settings_path), _settings_path)), ROUTER_TIP, NEXT_HOST))
	return rows


# A name, what it works, and under that anything it needs said. Pointing at the working part puts the tip in the strip.
func _row(name: String, part: Control, tip: String, under := "") -> Control:
	var label := Chunky.label(name)
	label.at_least = NAME_WIDTH
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var work: Control = part
	if under != "":
		work = Chunky.stack([part, Chunky.label(under, Brush.WORDS - 1, Chunky.FAINT)], 4)
	_tipped(part, tip)
	return Chunky.row([label, work], 12)


func _tipped(part: Control, tip: String) -> void:
	for one: Control in [part] + part.find_children("*", "Control", true, false):
		if one.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			one.mouse_entered.connect(help.bind(tip))
			one.mouse_exited.connect(help.bind(""))


# Two words on a button that flips what it says.
func _switch(words_on: String, words_off: String, is_on: Callable, flip: Callable) -> ChunkyButton:
	var button := ChunkyButton.new([{"words": words_on if is_on.call() else words_off}])
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		flip.call()
		button.parts = [{"words": words_on if is_on.call() else words_off}])
	return button


# A button for each of a few words, with the one that's picked held down. words is {what it's called: what it says}.
func _choice(words: Dictionary, now: Callable, pick: Callable) -> Control:
	var out := Chunky.row([], 8)
	for one: String in words:
		var button := ChunkyButton.new([{"words": words[one]}])
		button.toggle_mode = true
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.set_pressed_no_signal(one == now.call())
		button.set_meta("choice", one)
		button.pressed.connect(func() -> void:
			pick.call(one)
			for other: ChunkyButton in out.get_children():
				other.set_pressed_no_signal(other.get_meta("choice") == now.call()))
		out.add_child(button)
	return out


# F11 and Alt + Enter flip it while this is open.
func _follow_full_screen() -> void:
	if _full_switch != null and is_instance_valid(_full_switch):
		var full: FullScreen = _parts.get("full_screen")
		_full_switch.parts = [{"words": "On" if full.is_full() else "Off"}]


func _port_row() -> Control:
	var kept: String = Remembered.read(_folder).port if _folder != "" else ""
	_good_port = kept if PcAddresses.port_from(kept) != 0 and kept.strip_edges() != "" else str(Session.PORT)
	_port = LineEdit.new()
	_port.max_length = str(PcAddresses.HIGHEST_PORT).length()
	_port.text = _good_port
	_port.text_submitted.connect(func(_text: String) -> void: _check_port())
	_port.focus_exited.connect(_check_port)
	var field := Chunky.field(_port, 110.0)
	var default := ChunkyButton.new([{"words": "Default"}], func() -> void:
		_port.text = str(Session.PORT)
		_check_port())
	default.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([field, default], 10)


# A port that's no good goes back to the last one that was.
func _check_port() -> void:
	if _port == null:
		return
	var port := PcAddresses.port_from(_port.text)
	if port == 0:
		_port.text = _good_port
		return
	_port.text = str(port)
	# Only a port that's changed is written, so leaving a tab or the panel never touches the file for nothing.
	if str(port) != _good_port:
		_good_port = str(port)
		if _folder != "":
			Remembered.save_port(_folder, _good_port)
