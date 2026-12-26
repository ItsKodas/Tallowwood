class_name Around
extends Control

# Everything around playing: the title screen, what comes after it, the card each morning, the Esc menu, notices and news.

const RENAME := "What do you want to call it?"
const DELETE := "Delete %s? It's on %s with $%d. Once it's gone you can't get it back."
const STARTED_BY := "%s started the day."
const CANT_KEEP := "This carries on from an earlier morning, which writes over the save that can't be opened. There has to be a copy of that one first, and it couldn't be made. Is the disk full?"
const CANT_RENAME := "That couldn't be saved. The disk might be full."
const CANT_DELETE := "Some of it is still there. Try again in a moment."
const STRUGGLING := "Connection's struggling."
const NOT_KEPT := "The game can't save on this PC. Check the disk isn't full. It'll keep trying."
const HURRYING := "%s asleep, so the night's going faster."
const NAP := "%s's having a nap until %s. Once everyone here is asleep, time goes by fast."
const EARLY_NIGHT := "%s turned in early. Once everyone here is asleep, the rest of the day goes by fast."
const KEPT_AGAIN := "Saving's working again."
# For a line that stays up as long as it's said again.
const A_MOMENT := 0.3
const SOON := 8.0
const OPEN_AGAIN_SECONDS := 5.0
const DISCORD_SECONDS := 1.0
const LEAVE_TO_JOIN := "Leave to join a friend?"
const CLOSES_FOR_ALL := " This closes the game for everyone here."
const NAME_FIRST := "Make your character, then press Join."
const PRESET_FRIENDS := "Friends are here. Open one on your own, so nobody gets left behind."
const PRESET_OPENING := "Opening %s. Nothing you do there is saved."
# With the character's name, for a joiner the host made someone new for, when this PC has other characters too.
const FIRST_TIME := "First time here as %s."
const BAD_DISCORD_JOIN := "That Join didn't work. Ask your friend to invite you again."
const BAD_STEAM_JOIN := "That Steam invite didn't say which game. Ask for a new one."

# My first minute on new land, or null once it's over.
var arrival: Arrival = null
# Off for tests that can't wait.
var arrives := true
var _is_new := false
var notice := Notice.new()
var console: Console
var news := News.new()
# "title", "opening", "characters", "morning" or "", and what it's made of.
var showing := ""
var screen: Control = null
# The one I host on.
var port := Session.PORT
var router: Router = null

var _main: Main
var _music: Music
var _sounds: Sounds
var _radio: RadioVolume
var _night: NightBrightness
var _menu: EscMenu = null
var _settings: SettingsPanel = null
var _way := Opening.COOP
# What I joined with, a tidy code or address, and the password for an address.
var _way_in := ""
var _password := ""
var _asked_look := {}
# The token of the character I host or join as, beside _asked_look. "" is this PC's first.
var _asked_token := ""
# Where the Characters screen goes back to: "title", or the way in it was opened from. Never "characters".
var _back_from_characters := "title"
# Whether the Characters screen opens straight into the maker, for someone with nobody to play as yet.
var _makes_first := false
# What was in the address and port boxes, {address, port}, just as it was typed, while I'm on the Characters screen
# after Change. It goes back in the boxes when I come back, then it's {} again.
var _typed := {}
var _is_kept := true
# Only while friends are expected and can't get in yet.
var _is_stuck := false
# How many were asleep early last frame, so the notice comes once each time someone more turns in.
var _early_asleep := 0
# The last day I was told, while I was out, that the rest had gone to bed.
var _told_in_bed := 0
var _until_open := 0.0
# A Join from Discord, kept until there's a moment to act on it.
var _held_join := {}
# A Join that came with nobody to play as, while the maker's open for it: {from: "discord", code} with a tidy code, or
# {from: "steam", way} with Steam's {host, party}. Its Done is Join. {} the rest of the time.
var _waiting_join := {}
# Joining by Steam: {host, party}, or {} for a code or address. Kept for Try again.
var _steam_way := {}
var _discord_where := ""
var _discord_since := 0
var _until_discord := 0.0
# Since I joined, whether there may be a card of what I missed still to show (MissedCard).
var _may_have_missed := false


# News goes just under me, beside the panels, which go in between: an open panel covers it, and notices and the Esc
# menu go over both.
func _ready() -> void:
	get_parent().add_child(news)
	get_parent().move_child(news, get_index())


# Never put beside me, so it goes with me.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(news) and news.get_parent() == null:
		news.free()


func _init(main: Main, music: Music, sounds: Sounds, radio: RadioVolume, night: NightBrightness) -> void:
	_main = main
	_music = music
	_sounds = sounds
	_radio = radio
	_night = night
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	console = Console.new(_can_open_console, _open_preset)
	add_child(console)
	add_child(notice)
	if main.uses_router:
		router = Router.new()
		router.changed.connect(_on_router_changed)
		add_child(router)
	notice.visibility_changed.connect(func(): _main.folks.keys.take(notice) if notice.visible else _main.folks.keys.give_back(notice))
	console.visibility_changed.connect(func(): _main.folks.keys.take(console) if console.visible else _main.folks.keys.give_back(console))
	Session.joined.connect(_on_joined)
	Session.changed.connect(_on_changed)
	Session.keeping_changed.connect(_on_keeping_changed)
	Session.could_not_join.connect(_on_could_not_join)
	Session.lost_host.connect(_on_lost_host)
	Session.invite_only_changed.connect(_on_invite_only_changed)


# The title screen. Anything half typed is forgotten.
func open() -> void:
	_typed = {}
	_waiting_join = {}
	_leave_for("title")


# What comes after it, for the way I picked. Also where I end up when something goes wrong on the way in. With nobody to
# play as yet, the maker comes first, and Done goes on to the way.
func open_way(way := _way) -> void:
	_way = way
	_steam_way = {}
	_waiting_join = {}
	if _playing().is_empty():
		_back_from_characters = way
		_makes_first = true
		_leave_for("characters")
	else:
		_leave_for("opening")


# The Characters screen, with the list. back is where it goes back to: "title", or the way in it was opened from.
func _open_characters(back: String) -> void:
	_back_from_characters = back
	_makes_first = false
	_swap("characters")


# Change, from New, Co-op or Load. What's in the boxes is kept just as it is, for when I come back.
func _change_character() -> void:
	_typed = {"address": (screen as Opening).address(), "port": (screen as Opening).port()}
	_open_characters(_way)


# Play as, Back, or Done when the maker came first: back where I came from, as whoever's played as now. With nobody left,
# that's the title.
func _leave_characters() -> void:
	if _back_from_characters == "title" or _playing().is_empty():
		open()
	else:
		_way = _back_from_characters
		_swap("opening")


# The character played as, or {} with nobody yet. The very first time, the saves are searched for whoever played on
# this PC before.
func _playing() -> Dictionary:
	return Characters.playing(Characters.read(Session.folder, Session.saves))


# Every token of this PC's characters, live and deleted, and this PC's first, which is never anyone else's.
func _mine() -> Array:
	var out := Characters.tokens(Characters.read(Session.folder))
	var first := Saves.token(Session.folder)
	if not first in out:
		out.append(first)
	return out


func _leave_for(wanted: String) -> void:
	close_menu()
	console.close()
	_stop_arriving()
	Session.leave()
	news.clear()
	_main.empty()
	_music.play(Music.MENU)
	_swap(wanted)


# Only once it's been turned on, on the title screen or for the host while playing, and not while typing somewhere else.
func _can_open_console() -> bool:
	var typing: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if not Console.is_on or notice.visible or has_menu() or _main.loading.is_busy or typing is LineEdit or typing is TextEdit:
		return false
	return showing == "title" or Session.is_in() and Session.is_host() and showing == "" and arrival == null


# For the console: opens a stop part way through the game (Presets) to test, on my own as whoever I play as. Whatever I'm playing is
# left first, as from the Esc menu, so it's saved unless it's another of these. Gives what to say.
func _open_preset(which: String) -> String:
	if Session.is_in() and not Session.is_alone():
		return PRESET_FRIENDS
	var character := _playing()
	if character.is_empty():
		return ConnectWords.NO_NAME
	_leave_for_preset.call_deferred(which, character)
	return PRESET_OPENING % Presets.LIST[which].name


func _leave_for_preset(which: String, character: Dictionary) -> void:
	if Session.is_in():
		open()
	console.close()
	var kept := PcAddresses.port_from(Remembered.read(Session.folder).port)
	port = kept if kept != 0 else Session.PORT
	_way = Opening.LOAD
	_main.load_land("Setting up the stop", _start_preset.bind(which, Characters.look_of(character), character.token))


func _start_preset(which: String, look: Dictionary, token: String) -> void:
	if not host(look, Presets.save_of(which, Session.player_hosting()), false, token):
		notice.say(ConnectWords.PORT_IN_USE, {"OK": func(): pass})
		return
	Presets.hand_out(Session.world, Session.me, which)


func has_menu() -> bool:
	return _menu != null or _settings != null


# Esc, once nothing else wants it.
func press_esc() -> void:
	if _settings != null:
		if not _settings.back():
			close_settings()
	elif _menu != null:
		close_menu()
	# Until the day starts, Esc opens the menu over the morning card, so there's still a way out.
	elif showing == "morning" and not awaits_start():
		_swap("")
	elif showing == "missed":
		_heard_missed()
	elif Session.is_in() and not notice.visible:
		# Before the menu asks whether it's paused.
		Session.wants_pause = true
		_menu = EscMenu.new(router, _main.steam, _main.settings_path, _main.discord)
		_menu.closed.connect(close_menu)
		_menu.left.connect(open)
		_menu.settings_pressed.connect(open_settings)
		add_child(_menu)
		_main.folks.keys.take(_menu)
		move_child(notice, -1)


# I've read what I missed, so it's not shown again.
func _heard_missed() -> void:
	_may_have_missed = false
	_swap("")
	Session.ask("heard_missed")


# The settings, over the Esc menu, or over the title screen.
func open_settings() -> void:
	if _settings != null:
		return
	# It may be turned off in there.
	console.close()
	_settings = SettingsPanel.new({
		"music": _music, "sounds": _sounds, "radio": _radio, "all": _main.all_volume, "night": _night, "ui": _main.ui,
		"breeze": _main.show_breeze, "full_screen": _main.full_screen, "discord": _main.discord, "steam": _main.steam,
		"settings_path": _main.settings_path, "folder": Session.folder,
	})
	_settings.closed.connect(close_settings)
	add_child(_settings)
	_settings.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_main.folks.keys.take(_settings)
	if _menu != null:
		_menu.hears_enter = false
		_menu.modulate.a = 0.5
	move_child(notice, -1)


func close_settings() -> void:
	if _settings != null:
		_main.folks.keys.give_back(_settings)
		_settings.queue_free()
		_settings = null
	if _menu != null:
		_menu.hears_enter = true
		_menu.modulate.a = 1.0


func close_menu() -> void:
	close_settings()
	if _menu != null:
		_main.folks.keys.give_back(_menu)
		_menu.queue_free()
		_menu = null


# Whether the day is waiting at dawn for someone to press Start day.
static func awaits_start() -> bool:
	return Session.is_in() and Session.state.get("awaits_start", false)


# Start day on the morning card: it starts for everyone, and the card goes when the host says it has.
func _start_day() -> void:
	if awaits_start():
		Session.ask("start_day")
	else:
		_swap("")


func _swap(wanted: String) -> void:
	console.close()
	if screen != null:
		_main.folks.keys.give_back(screen)
		remove_child(screen)
		screen.queue_free()
	showing = wanted
	_main.show_title(wanted == "title")
	_main.show_stage(wanted in ["opening", "characters"])
	# Before any screen that shows who I play as, so it's them, and Session knows.
	if wanted in ["title", "opening", "characters"]:
		_playing()
	screen = _make(wanted)
	if screen != null:
		add_child(screen)
		move_child(screen, 0)
		_main.folks.keys.take(screen)


func _make(wanted: String) -> Control:
	match wanted:
		"title":
			var title := TitleScreen.new(_main.title, not Session.saves().is_empty() or Session.skipped > 0)
			title.chosen.connect(open_way)
			title.characters_pressed.connect(_open_characters.bind("title"))
			title.exit_pressed.connect(_main.close_game)
			title.settings_pressed.connect(open_settings)
			return title
		"opening":
			var last_time := Remembered.read(Session.folder)
			# Back from the Characters screen, with what was typed just as it was.
			last_time.merge(_typed, true)
			_typed = {}
			var data := Characters.read(Session.folder)
			var live: Array = data.characters.map(func(c): return c.token)
			var out := Opening.new(_main.stage, _way, last_time, Session.saves(), Session.skipped, Characters.playing(data), live)
			out.change_pressed.connect(_change_character)
			out.host_pressed.connect(func(): _host({}))
			out.join_pressed.connect(_join_typed_address)
			out.carry_on_pressed.connect(_host)
			out.rename_pressed.connect(_rename)
			out.delete_pressed.connect(_delete)
			out.back_pressed.connect(_back_to_title)
			return out
		"characters":
			var out := CharactersScreen.new(_main.stage, Session.folder, _makes_first, "Done" if _waiting_join.is_empty() else "Join", notice.say)
			out.left.connect(func(_played): _leave_characters())
			out.made.connect(_on_made)
			out.cancelled.connect(open)
			return out
		"morning":
			var report: Dictionary = Session.state.report
			var mine := Whose.id_of(Session.state, Session.me)
			var more := []
			if Perks.has(Session.state, mine, Trades.GROWER, Perks.ROUNDS):
				more.append_array(MorningCard.rounds(Session.state, report))
			if Perks.has(Session.state, mine, Trades.MINER, Perks.SHORT):
				more.append_array(Miners.short_lines(Session.state))
			if not more.is_empty():
				report = report.merged({"rounds": more})
			var season := MorningCard.season_note(Session.state)
			var christmas := Christmas.morning_note(Session.state, Session.me)
			if season.is_empty():
				season = christmas
			elif not christmas.is_empty():
				season = season.merged({"lines": christmas.lines + season.lines, "short": christmas.short + " " + season.short}, true)
			if not season.is_empty():
				report = report.merged({"season": season})
			var ring := MorningCard.water_to_ring(Session.state, report)
			if ring > 0:
				report = report.merged({"ring": ring})
			elif Pages.water_order(Session.state) == 0:
				report = report.merged({"by_can": true})
			var day := int(Session.state.day)
			if day > Seasons.began(Session.state) and Seasons.is_the_wet(day) and not Seasons.is_the_wet(day - 1):
				report = report.merged({"the_wet": true})
			var low := MorningCard.low_note(Session.state)
			if not low.is_empty():
				report = report.merged({"low": low})
			# A bed only leaves me a bit slow for half an hour, which isn't worth a line.
			var person: Dictionary = Session.state.people[Session.me]
			var card := MorningCard.new(report, person.sore_until if person.get("groggy", 1.0) >= 1.0 else 0.0, Session.state.day, Session.state.place_name != "")
			card.closed.connect(_start_day)
			card.filled.connect(func(id: int, crop: String): Session.ask("field", {"do": "stand_in", "id": id, "crop": crop}))
			card.sorted.connect(func(dishes: Array, does: String, goods: Dictionary): Session.ask("nearly_out", {"dishes": dishes, "do": does, "goods": goods}))
			card.rang.connect(func(): Session.ask("order_water", {"many": ring}))
			return card
		"missed":
			var card := MissedCard.new(MissedCard.mine(Session.state, Session.me), Perks.pick_words(Session.state, Whose.id_of(Session.state, Session.me)), MissedCard.season_words(Session.state), Christmas.has_one(Session.state, Session.me))
			card.closed.connect(_heard_missed)
			return card
	return null


func _process(delta: float) -> void:
	_until_discord -= delta
	# A new day, a loaded morning or joining one: the card stays up until the day's started.
	if awaits_start() and showing == "" and arrival == null and _menu == null and not notice.visible:
		_swap("morning")
	elif _may_have_missed and showing == "" and arrival == null and _menu == null and _settings == null and not notice.visible and Session.is_in() \
			and not Session.state.people[Session.me].asleep and not Finding.is_on(Session.state):
		# Once I'm in and the day's going: what people had of mine while I was away, if anyone did, and any present that's waiting.
		if MissedCard.mine(Session.state, Session.me).is_empty() and not Christmas.has_one(Session.state, Session.me):
			_may_have_missed = false
		else:
			_swap("missed")
	# Steam is told the same, as often.
	if _until_discord <= 0.0:
		_until_discord = DISCORD_SECONDS
		if _main.discord != null:
			_main.discord.show_now(discord_now())
		if _main.steam != null:
			_main.steam.show_now(SteamWire.presence_for(steam_now()))
	_act_on_join()
	# A Join that waits for me to finish on the Characters screen says so there.
	if screen is CharactersScreen:
		(screen as CharactersScreen).join_waits = not _held_join.is_empty()
	if router != null:
		router.want(Session.port() if Session.has_codes() else 0)
	if not Session.is_host():
		_is_stuck = false
	elif _is_stuck:
		_until_open -= delta
		if _until_open <= 0.0:
			_until_open = OPEN_AGAIN_SECONDS
			if Session.open_up() == OK:
				_is_stuck = false
				news.say(ConnectWords.OPEN_NOW, SOON)
	if Session.is_struggling():
		news.say(STRUGGLING, A_MOMENT, News.ERROR)
	if not _is_kept and Session.is_in():
		news.say(NOT_KEPT, A_MOMENT, News.ERROR)
	if Session.is_in() and not Session.state.people[Session.me].asleep:
		var asleep: Array = Session.people_here().filter(func(name): return Session.state.people[name].asleep)
		if Homestead.is_hurrying(Session.state):
			news.say(HURRYING % ("%s's" % asleep[0] if asleep.size() == 1 else "%d of you are" % asleep.size()), A_MOMENT)
		var early: int = asleep.size() if Session.state.hour < Day.CAN_SLEEP_FROM else 0
		if early > _early_asleep and not Homestead.is_hurrying(Session.state):
			var wake: float = Homestead.wake_of(Session.state.people[asleep[0]])
			news.say(NAP % [asleep[0], Day.words(wake)] if early == 1 and wake > 0.0 else EARLY_NIGHT % ("%s has" % asleep[0] if early == 1 else "%d of you have" % early))
		_early_asleep = early
		_say_who_is_in_bed()
	news.over = _main.hud.top_of_bar() if Session.is_in() and _main.hud.is_visible_in_tree() else size.y - News.MARGIN
	if _main.talk != null:
		news.over = _main.talk.top_of_board()
	# Wal's strip sits over the hotbar, or the chat's board, or the build tray, and the news goes over it, never across it.
	if _main.cab_strip.visible:
		news.over = minf(news.over, _main.cab_strip.get_global_rect().position.y - Hud.GAP)
	# The same for a furnace's, a bench's or any other strip for working by hand.
	if _main.has_strip():
		news.over = minf(news.over, _main.panel.get_global_rect().position.y - Hud.GAP)
	# Not over the phone's Close button. A sideways phone fills most of the window, so news goes over it in the middle.
	var is_upright_phone: bool = _main.panel is PhonePanel and not _main.panel.is_sideways
	news.beside = _main.panel.get_global_rect().end.x - news.get_global_rect().position.x if is_upright_phone else 0.0
	for card in [screen, _menu, _settings]:
		if card is ChunkyPanel:
			card.reset_size()
			card.position = ((size - card.size) / 2.0).round()
	# With Settings open, the Esc panel waits at the left edge, faded.
	if _menu != null and _settings != null:
		_menu.position = Vector2(News.MARGIN, roundf((size.y - _menu.size.y) / 2.0))


# Hosting and joining.

func _host(save: Dictionary) -> void:
	# Whoever I play as brings their whole look, every time. A save only keeps their clothes, and the host puts those back on.
	if not _knows_who_i_am():
		return
	var character := _playing()
	var look := Characters.look_of(character)
	var wanted := PcAddresses.port_from((screen as Opening).port())
	if wanted == 0:
		notice.say(ConnectWords.BAD_PORT, {"OK": func(): pass})
		return
	port = wanted
	_read_router_switch()
	if not Session.keep_unopened(save):
		notice.say(CANT_KEEP, {"OK": func(): pass})
		return
	# Better to hear it now than after all the loading.
	# With Steam, Steam friends can come in anyway.
	if save.is_empty() and _way == Opening.COOP and not Session.can_host(port) and Session.steam == null:
		notice.say(ConnectWords.PORT_IN_USE, {"OK": func(): pass})
		return
	_remember()
	_asked_look = look
	_asked_token = character.token
	_main.load_land("Growing the bush" if save.is_empty() else "Going home", _start.bind(look, save))


func _rename(save: Dictionary) -> void:
	notice.ask(RENAME, Session.name_of(save), Homestead.PLACE_LETTERS, {"Rename": func():
		if Looks.tidy(notice.typed(), Homestead.PLACE_LETTERS) == "":
			_rename(save)
		elif Session.rename_save(save, notice.typed()):
			_keep_typed()
			_swap("opening")
		else:
			notice.say(CANT_RENAME, {"OK": func(): pass}), "Back": func(): pass})


# Enter and Esc keep it.
func _delete(save: Dictionary) -> void:
	var name := Session.name_of(save)
	var called := name if name != "" else "this save"
	notice.say(DELETE % [called, Seasons.in_full(save.state.day), save.state.money], {"Keep it": func(): pass, "Delete": func():
		var is_gone := Session.delete_save(save)
		_keep_typed()
		if Session.saves().is_empty() and Session.skipped == 0:
			open()
		else:
			_swap("opening")
		if not is_gone:
			notice.say(CANT_DELETE, {"OK": func(): pass})}, 0)


# As the character in _asked_token. With Invite only off, friends can join whatever I host. Otherwise a save played only by this
# PC's characters is still played alone.
func _start(look: Dictionary, save: Dictionary) -> void:
	var with_friends: bool = _way == Opening.COOP or not Session.invite_only or not Session.friends_in(save.get("tokens", {}), _mine()).is_empty()
	if with_friends and _way != Opening.COOP and not host(look, save, true, _asked_token):
		with_friends = false
	if not Session.is_in() and not host(look, save, with_friends, _asked_token):
		notice.say(ConnectWords.PORT_IN_USE, {"OK": func(): pass})


# Whether to ask the router is decided as hosting starts, and stays that way until the next time.
func _read_router_switch() -> void:
	if router != null:
		router.asks_router = ViewSettings.load_open_router(_main.settings_path)


# False if this PC can't. token is the character's, and "" is this PC's first.
func host(look: Dictionary, save := {}, is_open := true, token := "") -> bool:
	_asked_look = look
	_asked_token = token
	_is_new = save.is_empty()
	_read_router_switch()
	return Session.host(look, save, port, is_open, token) == OK


# What I typed is still there if I only pressed the wrong button. A blank name or half an address doesn't replace a good one.
func _back_to_title() -> void:
	_keep_typed()
	open()


# What's in the boxes, for when the page is made again. Nothing that's empty or wrong.
func _keep_typed() -> void:
	var before := Remembered.read(Session.folder)
	var typed := (screen as Opening).address().strip_edges()
	var tidy := JoinCode.tidy(typed)
	var typed_port := (screen as Opening).port().strip_edges()
	Remembered.save(Session.folder, tidy if tidy != "" or typed == "" else before.address, before.password, typed_port if PcAddresses.port_from(typed_port) != 0 else before.port)


func _join_typed_address() -> void:
	if not _knows_who_i_am():
		return
	var character := _playing()
	var look := Characters.look_of(character)
	var typed := (screen as Opening).address()
	var tidy := JoinCode.tidy(typed)
	if tidy == "":
		notice.say(ConnectWords.NO_WAY_IN if typed.strip_edges() == "" else ConnectWords.BAD_WAY_IN, {"OK": func(): pass})
		return
	_remember()
	if JoinCode.read(tidy).is_empty():
		_ask_password(tidy, look, character.token)
	else:
		join(tidy, look, character.token)


# Only for an IP address. Nothing typed asks again.
func _ask_password(address: String, look: Dictionary, token: String) -> void:
	var before := Remembered.read(Session.folder)
	notice.ask(ConnectWords.ASK_PASSWORD, before.password, Door.LONGEST, {"Join": func():
		if notice.typed().strip_edges() == "":
			_ask_password(address, look, token)
			return
		Remembered.save(Session.folder, before.address, notice.typed(), before.port)
		join(address, look, token, notice.typed()), "Back": func():
		# There's nothing behind it after losing the host.
		if showing != "opening":
			open_way()})


# way_in is a tidy code or address. Only an address needs the password. token is the character's.
func join(way_in: String, look: Dictionary, token: String, password := "") -> void:
	_way = Opening.COOP
	_steam_way = {}
	_way_in = way_in
	_password = password
	_asked_look = look
	_asked_token = token
	_main.load_land("Finding your friends", _try_to_join)


# way is {host, party} from SteamWire.read_connect. token is the character's.
func join_by_steam(way: Dictionary, look: Dictionary, token: String) -> void:
	_way = Opening.COOP
	_way_in = ""
	_password = ""
	_steam_way = way
	_asked_look = look
	_asked_token = token
	_main.load_land("Finding your friends", _try_to_join)


func _try_to_join() -> void:
	notice.say(ConnectWords.TRYING, {"Cancel": open_way})
	if not _steam_way.is_empty():
		if Session.join_steam(_steam_way.host, _asked_look, _steam_way.party, _asked_token) != OK:
			_on_could_not_join(Session.CANT_REACH)
		return
	var code := JoinCode.read(_way_in)
	var parts := PcAddresses.parts(_way_in) if code.is_empty() else code
	var error := Session.join(parts.address, _asked_look, parts.port, Door.PASSWORD, _password, _asked_token) if code.is_empty() else Session.join(parts.address, _asked_look, parts.port, Door.CODE, code.key, _asked_token)
	if error != OK:
		_on_could_not_join(Session.CANT_REACH)


# Trying the same wrong thing again won't help.
func _on_could_not_join(why: String) -> void:
	var again := {"Try again": _try_to_join}
	if why in [Session.NOT_FRIEND, Session.STALE]:
		again = {}
	elif why == Session.WRONG:
		again = {"Type it again": _ask_password.bind(_way_in, _asked_look, _asked_token)} if JoinCode.read(_way_in).is_empty() else {}
	var choices := again.merged({"Back": open_way})
	var words := ConnectWords.advice(why, _way_in, not _steam_way.is_empty())
	# The host lets in anyone who's been there before, who might have been one of my others.
	if why == Session.NOT_FRIEND and _has_others():
		words += " " + ConnectWords.ANOTHER_CHARACTER
	notice.say(words, choices)


# Whether this PC has more than one character, so whoever I'm playing as might not be the one a friend knows.
func _has_others() -> bool:
	return Characters.read(Session.folder).characters.size() > 1


# Whether there's anyone to play as.
func _knows_who_i_am() -> bool:
	if _playing().is_empty():
		notice.say(ConnectWords.NO_NAME, {"OK": func(): pass})
		return false
	return true


func _remember() -> void:
	var typed := (screen as Opening).address()
	var tidy := JoinCode.tidy(typed)
	Remembered.save(Session.folder, tidy if tidy != "" else typed.strip_edges(), Remembered.read(Session.folder).password, (screen as Opening).port().strip_edges())


# What Session says.

func _on_joined(_position: Vector2, _facing: float) -> void:
	_may_have_missed = true
	notice.hide()
	close_menu()
	_is_kept = true
	_swap("")
	# So playing as the wrong one is never silent.
	if Session.is_in() and not Session.is_host() and Session.is_new_here and _has_others():
		news.say(FIRST_TIME % _asked_look.name, SOON)
	if Session.me != _asked_look.name:
		news.say("You're %s here." % Session.me, SOON)
	if _way != Opening.COOP:
		_look_if_stuck()
	if Session.is_open() and router != null:
		news.say(ConnectWords.ASKING_ROUTER, SOON)
	if not Session.is_host() and Session.state.place_name != "":
		news.say("Welcome to %s" % Session.state.place_name)


# Whether friends should be able to join what I host and can't, as something else has the port. Then I'm told, and it's tried again
# every so often. Only people from other PCs count as friends: a save played by two of mine is still played alone.
func _look_if_stuck() -> void:
	var is_for_friends: bool = Session.is_host() and Session.is_saved() and (not Session.invite_only or not Session.friends_in(Session.tokens(), _mine()).is_empty())
	var was := _is_stuck
	_is_stuck = is_for_friends and not Session.is_open()
	if _is_stuck and not was:
		news.say(ConnectWords.NOT_OPEN, SOON * 2.0, News.ERROR)
		_until_open = OPEN_AGAIN_SECONDS


# Once a night, if I'm still out when everyone at the stop has gone to bed.
func _say_who_is_in_bed() -> void:
	var state := Session.state
	if _told_in_bed == state.day or state.hour < Day.CAN_SLEEP_FROM or Homestead.where_of(state, Session.me) == Town.STOP:
		return
	var there := Session.people_here().filter(func(name): return Homestead.where_of(state, name) == Town.STOP)
	if not there.is_empty() and there.all(func(name): return state.people[name].asleep):
		_told_in_bed = state.day
		news.say(TownWords.in_bed(there), SOON)


# Once the land's there: who's in town or at the mine, for anyone joining while friends are away, and the land's first minute, if nobody's
# named it yet. Whatever's news waits until that's over.
func arrive() -> void:
	_told_in_bed = 0
	# A cab that's waiting, or about to, can't be rung for.
	var cab := Taxi.cab_of(Session.state, "out")
	for place in Taxi.RANKS:
		var cab_waits: bool = cab.get("doing", "") in ["coming", "waiting"] and Taxi.goes_to(cab) == place
		var note := TownWords.join_note(away_for(Session.state, Session.me, place), Session.state.hour, cab_waits, place)
		if note != "":
			news.say(note, SOON)
	if not arrives or not Session.is_host() or Session.state.place_name != "":
		return
	arrival = Arrival.new(_main.folks, _main.highway(), _main.sounds(), _is_new)
	arrival.finished.connect(_stop_arriving)
	add_child(arrival)
	move_child(arrival, 0)
	_main.folks.keys.take(arrival)
	news.hide()
	news.set_process(false)


# Who someone joining hears is in a place: friends there, or in a cab on the way or waiting at the rank. Not anyone still in the
# cab at the stand, which the joiner can see, nor anyone on the way home.
static func away_for(in_state: Dictionary, me: String, place: String) -> Array:
	var at_stand: Array = Taxi.cab_of(in_state, "out").get("riders", []) if Taxi.cab_of(in_state, "out").get("doing", "") == "waiting" else []
	var going_home: Array = []
	for key in Taxi.HOMEWARD:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") == "going":
			going_home.append_array(cab.get("riders", []))
	return Taxi.who_is_at(in_state, place).filter(func(name): return name != me and not name in at_stand and not name in going_home)


func _stop_arriving() -> void:
	if arrival == null:
		return
	_main.folks.keys.give_back(arrival)
	arrival.queue_free()
	arrival = null
	news.show()
	news.set_process(true)


func _on_changed(change: Dictionary) -> void:
	if showing == "morning" and screen is MorningCard and change.do in ["order", "leave_out", "came", "went", "person"]:
		var is_theirs: bool = change.do == "order" and change.order != null and change.order.from == RunningLow.FROM
		(screen as MorningCard).look_at_low(Session.state, RunningLow.ORDER if is_theirs else RunningLow.LEAVE if change.do == "leave_out" else "")
	match change.do:
		"morning":
			_swap("morning")
		"day_started":
			if showing == "morning":
				_swap("")
			if change.by != Session.me:
				news.say(STARTED_BY % change.by)
			# Once, the morning the paper starts.
			if Session.state.paper.first == Session.state.day and Mailbox.id_in(Session.state) != 0:
				news.say(Paper.TOLD_OF % Keys.cap("use_facing"), News.SECONDS * 2.0)
		"order":
			if showing == "morning" and change.order != null and change.order.from == Pages.WATER and screen is MorningCard:
				(screen as MorningCard).has_rung()
		"field_stand_in":
			if showing == "morning" and screen is MorningCard:
				(screen as MorningCard).has_filled(Session.state)
		"came":
			if change.name != Session.me:
				news.say("%s is here." % change.name, News.SECONDS, News.CAME)
		# The one renamed knows already.
		"renamed":
			if change.to != Session.me:
				news.say("%s is %s now." % [change.from, change.to])
		"went":
			news.say("%s has gone." % change.name, News.SECONDS, News.WENT)
			if router != null:
				router.check_soon()
		"called":
			if not Session.is_host():
				news.say("This place is called %s now." % change.name)
			# Once the host's named the place, the first day's card gets its Start day button.
			if showing == "morning":
				_swap("morning")
		"no_way":
			news.say("A driver can't get to your storage. Clear its green side, or turn it around.", News.SECONDS, News.WARNING)


# The Invite friends page says it all already.
func _on_router_changed() -> void:
	if not Session.is_open() or has_menu():
		return
	if router.how == Router.OPEN and router.address != "":
		news.say(ConnectWords.CAN_JOIN, SOON * 2.0)
	elif router.how in [Router.CLOSED, Router.SHARED] and Session.steam != null:
		news.say(ConnectWords.STEAM_BUT_ROUTER, SOON * 2.0)
	elif router.how in [Router.CLOSED, Router.SHARED]:
		news.say(ConnectWords.NOT_LET_IN, SOON * 2.0, News.ERROR)


func _on_keeping_changed(is_kept: bool) -> void:
	_is_kept = is_kept
	if is_kept:
		news.say(KEPT_AGAIN)


func _on_lost_host(was_on_purpose: bool) -> void:
	close_menu()
	_main.close_panel()
	if Session.was_kicked:
		notice.say(Session.KICKED, {"Back": open_way})
		return
	notice.say(ConnectWords.HOST_FINISHED if was_on_purpose else ConnectWords.LOST_HOST, {"Try again": _try_to_join, "Back": open_way})


# Discord: what it shows, and Join.

# For DiscordWire.activity_for. The time on it starts when this changes between the title, solo and with friends.
func discord_now() -> Dictionary:
	var where := DiscordWire.where_for(Session.is_in(), showing in ["title", "opening"], Session.is_host(), Session.is_open())
	if where != _discord_where:
		_discord_where = where
		_discord_since = int(Time.get_unix_time_from_system())
	var out := {"where": where, "since": _discord_since, "invite_only": Session.is_invite_only()}
	if where != DiscordWire.TITLE:
		out.day = Session.state.day
		out.here = Session.people_here().size()
		out.party = Session.party()
	if where == DiscordWire.FRIENDS and Session.has_codes() and router != null and router.address != "":
		out.code = Session.join_code(router.address, router.port)
	return out


# Steam and Discord are told on the next frame, so a Join button goes, or comes, straight away.
func _on_invite_only_changed() -> void:
	_until_discord = 0.0
	if Session.is_in():
		_look_if_stuck()


# For SteamWire.presence_for: what Discord's told, and who Join points at.
func steam_now() -> Dictionary:
	var out := discord_now()
	out.steam_host = Session.steam_host()
	return out


func on_discord_join(secret: String) -> void:
	_held_join = {"from": "discord", "text": secret}
	_act_on_join()


# connect is what Steam handed over: a Join on a friend, an invite, or the command line it started the game with.
func on_steam_join(connect: String) -> void:
	_held_join = {"from": "steam", "text": connect}
	_act_on_join()


# Not while loading, arriving, asking something or on the morning card: it waits for the title or the game.
func _act_on_join() -> void:
	if _held_join.is_empty() or notice.visible or _main.loading.visible or arrival != null:
		return
	var held := _held_join
	# The maker's open for an earlier one, so this one takes its place.
	if showing in ["title", "opening"] or (showing == "characters" and not _waiting_join.is_empty()):
		_held_join = {}
		_join_held(held)
	elif Session.is_in() and showing == "":
		_held_join = {}
		var words := LEAVE_TO_JOIN + (CLOSES_FOR_ALL if Session.is_host() and Session.people_here().size() > 1 else "")
		notice.say(words, {"Leave and join": func():
			open()
			_join_held(held), "Stay": func(): pass})


func _join_held(held: Dictionary) -> void:
	if held.from == "steam":
		_join_from_steam(held.text)
	else:
		_join_from_discord(held.text)


# The same as from Discord, but by Steam.
func _join_from_steam(connect: String) -> void:
	var way := SteamWire.read_connect(connect)
	if way.is_empty():
		notice.say(BAD_STEAM_JOIN, {"OK": func(): pass})
		return
	var character := _playing()
	if character.is_empty():
		_make_first({"from": "steam", "way": way})
	else:
		join_by_steam(way, Characters.look_of(character), character.token)


# Straight in as the character played as, or, with nobody yet, the maker first.
func _join_from_discord(code: String) -> void:
	var tidy := JoinCode.tidy(code)
	if JoinCode.read(tidy).is_empty():
		notice.say(BAD_DISCORD_JOIN, {"OK": func(): pass})
		return
	var character := _playing()
	if character.is_empty():
		_make_first({"from": "discord", "code": tidy})
	else:
		join(tidy, Characters.look_of(character), character.token)


# Someone with nobody to play as makes them first, and the maker's Join goes straight in with waiting. Not through
# open_way, which would forget it. Cancel goes to the title and drops it. If the maker's already open for an earlier
# one, waiting takes its place.
func _make_first(waiting: Dictionary) -> void:
	var is_open := showing == "characters" and not _waiting_join.is_empty()
	_waiting_join = waiting
	if is_open:
		return
	_back_from_characters = "title"
	_makes_first = true
	_leave_for("characters")
	notice.say(NAME_FIRST, {"OK": func(): pass})


# Done in the maker that came first: on to the way I picked, or straight into a Join that was waiting, as the one just
# made.
func _on_made() -> void:
	var waiting := _waiting_join
	_waiting_join = {}
	var character := _playing()
	if waiting.is_empty() or character.is_empty():
		_leave_characters()
	elif waiting.from == "steam":
		join_by_steam(waiting.way, Characters.look_of(character), character.token)
	else:
		join(waiting.code, Characters.look_of(character), character.token)
