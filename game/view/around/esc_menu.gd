class_name EscMenu
extends ChunkyPanel

# What Esc opens: keep playing, the music, sounds and radio, how big it all is, the keys, the address for friends and the way out. The day only goes on
# behind it if friends could be here.

signal closed
signal left

const WIDTH := 400.0
const KEY_WORDS := 340.0
const DISCORD_TIP := "Whether Discord shows you playing, and friends can join from there"
const FRIENDS_OF_FRIENDS_TIP := "Whether people who aren't your Steam friends can join through someone here."
const CAMERA_KEYS_TIP := "In build mode, which keys move the view. The others walk"
const KEYS := [
	["WASD", "Jog. Hold Shift to walk"], ["Mouse", "Use what's in your hand. Hold to keep going"], ["Space", "Use it on what's ahead of you"], ["1-9", "Pick from the hotbar, or use the wheel"],
	["B", "Build mode"], ["Del", "Take down or mark what's selected in build mode"], ["Right drag", "Look around in build mode. Arrows too"], ["X", "Stop what you're doing"], ["Tab", "Your character and backpack. I does it too"], ["C", "Craft, by hand or at a workbench beside you"], ["R", "Turn what you're placing. Hold it and slide the mouse to spin comforts, like benches. Shift puts them off the grid"], ["Click", "Open storage, pick up a pile, or fill the can at a pond or tank"], ["Middle click", "Hold it to pick an expression, and try a chat"], ["Right click", "Put what's in your hand in storage, or on the ground"],
	["F", "Use what you're facing: storage, a sign, bed or radio. Or sit on a bench beside you. Hold it to put in what matches, there and nearby"], ["Ctrl", "Click for 10 at once, Shift for 100, or both for 1,000"], ["Shift", "Drag to draw a line or water a row. Ctrl + Shift for an area"], ["Z", "Sleep, from 8:00 pm"], ["P", "Your phone: order deliveries, run the business, ring people"],
	["Q E", "Turn the view"], ["- +", "Zoom. Ctrl + scroll does it too"], ["N", "Hold to see names"], ["F11", "Full screen and back. Alt + Enter does it too"],
]

var _music: Music
var _sounds: Sounds
var _radio: RadioVolume
var _night: NightBrightness
var _ui: UiSize
var _router: Router
# Null without Discord at all, as in tests. Then there's no switch for it.
var _discord: Discord
# Null without Steam. Then there's nothing about it here.
var _steam: SteamApp
var _settings_path := ViewSettings.SETTINGS_FILE
# Rows close enough together that every one fits the smallest window at the biggest UI size, Steam's too.
var _body := Chunky.stack([], 8)


func _init(music: Music, sounds: Sounds, radio: RadioVolume, night: NightBrightness, ui: UiSize, router: Router, discord: Discord = null, settings_path := ViewSettings.SETTINGS_FILE, steam: SteamApp = null) -> void:
	_discord = discord
	_steam = steam if steam != null and steam.is_on() else null
	_settings_path = settings_path
	_music = music
	_sounds = sounds
	_radio = radio
	_night = night
	_ui = ui
	_router = router
	super([_body], 18.0)
	_body.custom_minimum_size.x = WIDTH
	_show_first()


func _show_first() -> void:
	var rows := [
		_button([{"icon": "flame"}, {"words": "Keep playing"}], closed.emit, true),
		Chunky.row([SizeRow.named("Music"), MusicRow.new(_music)], 12),
		Chunky.row([SizeRow.named("Sounds"), MusicRow.new(_sounds)], 12),
		Chunky.row([SizeRow.named("Radio"), MusicRow.new(_radio)], 12),
		Chunky.row([SizeRow.named("UI size"), SizeRow.new(_ui)], 12),
		Chunky.row([SizeRow.named("Night"), NightRow.new(_night)], 12),
		_camera_keys_row(),
		_button([{"words": "How to play"}], func(): _show_page("How to play", _keys())),
	]
	if _discord != null:
		var switch := ChunkyButton.new(_discord_words())
		switch.tooltip_text = DISCORD_TIP
		switch.pressed.connect(func() -> void:
			_discord.set_on(not _discord.is_on())
			ViewSettings.save_discord(_discord.is_on(), _settings_path)
			switch.parts = _discord_words())
		rows.insert(6, Chunky.row([SizeRow.named("Discord"), switch], 12))
	if _steam != null and Session.is_host():
		var others := ChunkyButton.new(_friends_of_friends_words())
		others.tooltip_text = FRIENDS_OF_FRIENDS_TIP
		others.pressed.connect(func() -> void:
			Session.friends_of_friends = not Session.friends_of_friends
			ViewSettings.save_friends_of_friends(Session.friends_of_friends, _settings_path)
			others.parts = _friends_of_friends_words())
		rows.insert(rows.size() - 1, Chunky.row([SizeRow.named("Friends of friends"), others], 12))
	if Session.is_paused():
		rows.push_front(Chunky.label("Paused", Brush.WORDS, Chunky.FAINT))
	if Session.state.place_name != "":
		rows.push_front(Chunky.label(Session.state.place_name, Chunky.TITLE))
	if Session.is_host():
		rows.append(_button([{"icon": "ute"}, {"words": "Invite friends"}], func(): _show_page("Invite friends", Invite.new(_router, _steam))))
	elif _steam != null and Session.steam_host() != "":
		rows.append(_button([{"icon": "ute"}, {"words": "Invite Steam friends"}], func(): _steam.invite(SteamWire.connect_for(Session.steam_host(), Session.party()))))
	rows.append(_button([{"words": "Save and leave" if Session.is_host() else "Leave"}], left.emit))
	_show(rows)


# In build mode, the arrows move the view and WASD walks, or the other way round.
func _camera_keys_row() -> Control:
	var switch := ChunkyButton.new(_camera_keys_words())
	switch.tooltip_text = CAMERA_KEYS_TIP
	switch.pressed.connect(func() -> void:
		var keys := BuildMode.ARROWS if ViewSettings.load_camera_keys(_settings_path) == BuildMode.WASD else BuildMode.WASD
		ViewSettings.save_camera_keys(keys, _settings_path)
		switch.parts = _camera_keys_words())
	return Chunky.row([SizeRow.named("Camera keys"), switch], 12)


func _camera_keys_words() -> Array:
	return [{"words": "WASD" if ViewSettings.load_camera_keys(_settings_path) == BuildMode.WASD else "Arrows"}]


func _friends_of_friends_words() -> Array:
	return [{"words": "Can join" if Session.friends_of_friends else "Can't join"}]


func _discord_words() -> Array:
	return [{"words": "Shown" if _discord.is_on() else "Hidden"}]


# Enter presses the orange button here too, and never reaches anything behind.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		closed.emit()


static func _keys() -> Control:
	# Two to a page's width, and the rows a little closer than elsewhere, or it's taller than a small window.
	var half := ceili(KEYS.size() / 2.0)
	return Chunky.row([KEYS.slice(0, half), KEYS.slice(half)].map(func(some):
		var out := Chunky.stack(some.map(func(row): return Chunky.row([_key(row[0]), Chunky.paragraph(row[1], KEY_WORDS, Brush.WORDS - 1)], 10)), 6)
		out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		return out), 24)


static func _key(words: String) -> Control:
	var out := ChunkyLine.new([{"key": words}])
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return out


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
