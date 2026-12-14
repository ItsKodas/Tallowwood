class_name Around
extends Control

# Everything around playing: the title screen, the opening, the lobby, practice, the card between days, and the vote and
# the questions after the last one. It works out which of them belongs on the screen from what Session says, and shows only that.
# The Esc menu, notices and the news go over whichever it is.

const PRACTICE_SECONDS := 12.0
const ABOUT_ME_SECONDS := 10.0
const MARGIN := 12.0
const INVITE_TOP := 64.0
# Below the music button, and its slider when that's open.
const SIDE_TOP := 104.0
# These need the keyboard, or have to be answered, so nobody walks about behind them.
const STRUGGLING := "Connection's struggling."
const NOT_KEPT := "The game can't save on this PC. Check the disk isn't full. It'll keep trying."
const KEPT_AGAIN := "Saving's working again."
# For a line that stays up as long as it's said again.
const A_MOMENT := 0.3
const TAKES_KEYS := ["title", "opening", "vote", "result", "questions"]
# Only to read, so they stay out of the way.
const AT_THE_SIDE := ["pause", "waiting", "thanks"]

var notice := Notice.new()
var news := News.new()
# The screen that's up, by name, and what it's made of. "" while there's only the game.
var showing := ""
var screen: Control = null

# Tests host on their own port, and watch what would be opened.
var port := Session.PORT
var open_file: Callable = OS.shell_open
var show_in_folder: Callable = OS.shell_show_in_file_manager

var _main: Main
var _music: Music
var _menu: EscMenu = null
# Whether nobody's playing, and which way in from the title I last picked.
var _is_opening := false
var _is_at_title := false
var _way := Opening.COOP
var _in_lobby := false
var _view := {}
# The address I last tried, and the look I came with.
var _address := ""
var _asked_look := {}
var _was_here := []
# The pause whose card I've closed, by its day.
var _read_day := 0
# How the vote went, until I've seen it. null if there's nothing to see.
var _result: Variant = null
var _has_answered := false
var _has_sent := false
var _who_is_finished := Session.NOT_YET
var _is_kept := true
# Kept while I'm away, so dropping out doesn't lose what I'd written.
var _questions := {}
var _has_said_practice := false
var _invite: Invite = null


func _init(main: Main, music: Music) -> void:
	_main = main
	_music = music
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(news)
	add_child(notice)
	notice.visibility_changed.connect(func(): _take_keys(notice) if notice.visible else _main.keys.give_back(notice))
	Session.joined.connect(_on_joined)
	Session.looks_changed.connect(_on_looks_changed)
	Session.jobs_changed.connect(_on_jobs_changed)
	Session.state_changed.connect(_on_state_changed)
	Session.asked.connect(_on_asked)
	Session.vote_ended.connect(_on_vote_ended)
	Session.finished_changed.connect(_on_finished_changed)
	Session.keeping_changed.connect(_on_keeping_changed)
	Session.could_not_join.connect(_on_could_not_join)
	Session.lost_host.connect(_on_lost_host)


# The title screen.
func open() -> void:
	_go_to(true)


# What comes after it, for the way I picked. Also where I end up when something goes wrong on the way in.
func open_way(way := _way) -> void:
	_way = way
	_go_to(false)


func _go_to(is_title: bool) -> void:
	Session.leave()
	_forget()
	_is_opening = true
	_is_at_title = is_title
	news.clear()
	_main.empty()
	_main.show_dusk()
	_music.play(Music.MENU)
	refresh()


# Where everything of mine is, so signs and words keep off it.
func covers() -> Array:
	var out := news.covers()
	if screen != null and not showing in ["title", "opening"]:
		out.append_array(screen.covers() if screen.has_method("covers") else [screen.get_global_rect()])
	if _invite != null:
		out.append(_invite.get_global_rect())
	return out


# Esc, once nothing else wants it.
func press_esc() -> void:
	if _menu != null:
		_close_menu()
	elif Session.me != "" and not notice.visible:
		_menu = EscMenu.new(_music, Session.is_host() and Session.world != null and Session.world.can_finish())
		_menu.closed.connect(_close_menu)
		_menu.left.connect(_ask_to_leave)
		_menu.finish_pressed.connect(_ask_to_finish)
		add_child(_menu)
		_take_keys(_menu)
		get_viewport().gui_release_focus()
		move_child(notice, -1)
		refresh()


# The name of the screen that belongs up now.
func what_to_show() -> String:
	if Session.me == "":
		if not _is_opening:
			return ""
		return "title" if _is_at_title else "opening"
	if _view.is_empty():
		return "lobby" if _in_lobby else ""
	if _view.phase == "practice":
		return "practice"
	if _view.phase != "pause":
		return ""
	if _result != null:
		return "result"
	if not _view.last_night.is_empty() and _read_day != _view.day:
		return "pause"
	if not _view.over:
		return ""
	match Session.now_asked:
		PrivateAnswers.ANOTHER_DAY:
			return "vote"
		PrivateAnswers.QUESTIONS:
			return "questions"
	match _who_is_finished:
		Session.EVERYONE:
			return "all_done"
		Session.EVERYONE_HERE:
			return "here_done"
	if _has_sent:
		return "thanks"
	return "waiting" if _has_answered else ""


func refresh() -> void:
	var wanted := what_to_show()
	if wanted != showing or (screen is PauseCard and screen.is_last != _view.over):
		_swap(wanted)
	if screen is Lobby:
		screen.show_jobs()
	elif screen is PracticeNote:
		screen.show_view(_view)
	_show_invite()


func _swap(wanted: String) -> void:
	if screen != null:
		if screen is Opening:
			screen.person().queue_free()
		_main.keys.give_back(screen)
		remove_child(screen)
		screen.queue_free()
	showing = wanted
	_main.show_title(wanted == "title")
	screen = _make(wanted)
	_main.looks_at = Opening.LOOKS_AT if wanted == "opening" else null
	_main.screen.closer = 2 if wanted == "opening" else 1
	if screen == null:
		return
	add_child(screen)
	move_child(screen, 0)
	if wanted in TAKES_KEYS:
		_take_keys(screen)


# A strip left open would still answer to E and the numbers.
func _take_keys(who: Control) -> void:
	_main.hands.close()
	_main.keys.take(who)


func _make(wanted: String) -> Control:
	match wanted:
		"title":
			var title := TitleScreen.new(_main.title, not Session.saved_days().is_empty() or not Session.skipped_days.is_empty())
			title.chosen.connect(open_way)
			return title
		"opening":
			return _make_opening()
		"lobby":
			return Lobby.new()
		"practice":
			if not _has_said_practice:
				_has_said_practice = true
				news.say(PracticeNote.ONCE, PRACTICE_SECONDS)
			return PracticeNote.new()
		"pause":
			return PauseCard.new(_view, _close_pause_card)
		"vote":
			return EndCards.vote()
		"waiting":
			return EndCards.waiting()
		"result":
			return EndCards.result(_result, _close_result)
		"questions":
			return _make_questions()
		"thanks":
			return EndCards.hosts_thanks() if Session.is_host() else EndCards.thanks(open)
		"all_done":
			return EndCards.all_done(_open_report, _show_folder, open)
		"here_done":
			return EndCards.here_done(_open_report, _show_folder, _ask_to_stop_waiting)
	return null


func _make_opening() -> Opening:
	var out := Opening.new(_way, Remembered.read(Session.folder), Session.saved_days(), Session.skipped_days)
	out.host_pressed.connect(_host)
	out.join_pressed.connect(_join_typed_address)
	out.carry_on_pressed.connect(_carry_on)
	out.back_pressed.connect(_back_to_title)
	_main.screen.world.add_child(out.person())
	return out


func _make_questions() -> Questions:
	var out := Questions.new()
	if not _questions.is_empty():
		out.answers = _questions
	_questions = out.answers
	return out


# In the middle, or at the side for what's only to read.
func _process(_delta: float) -> void:
	if Session.is_struggling():
		news.say(STRUGGLING, A_MOMENT)
	if not _is_kept and Session.me != "":
		news.say(NOT_KEPT, A_MOMENT)
	news.under = _main.top_note_end()
	for card in [screen, _menu]:
		if card is ChunkyPanel:
			card.reset_size()
			card.position = ((size - card.size) / 2.0).round()
			if card == screen and showing in AT_THE_SIDE:
				card.position = Vector2(size.x - card.size.x - MARGIN, SIDE_TOP)
	if _invite != null:
		_invite.position = Vector2(MARGIN, INVITE_TOP)


# Hosting and joining.

func _host() -> void:
	if _knows_who_i_am():
		_remember()
		host((screen as Opening).look())


# False if this PC can't, after saying why.
func host(look: Dictionary) -> bool:
	_asked_look = look
	if Session.host(look, port) == OK:
		return true
	_say(ConnectWords.PORT_IN_USE)
	return false


# What I typed is still there if I only pressed the wrong button. A blank name or half an address doesn't replace a good one.
func _back_to_title() -> void:
	var before := Remembered.read(Session.folder)
	var look := (screen as Opening).look()
	if look.name == "":
		look.name = before.look.name
	var typed := (screen as Opening).address().strip_edges()
	var tidy := PcAddresses.tidy(typed)
	Remembered.save(Session.folder, look, tidy if tidy != "" or typed == "" else before.address)
	open()


func _carry_on(evening: int, day: int) -> void:
	if not _knows_who_i_am():
		return
	_remember()
	if host((screen as Opening).look()) and Session.carry_on(evening, day) != OK:
		Session.leave()
		notice.say(ConnectWords.CANT_CARRY_ON, {"OK": open_way})


func _join_typed_address() -> void:
	if not _knows_who_i_am():
		return
	var typed := (screen as Opening).address()
	var tidy := PcAddresses.tidy(typed)
	if tidy == "":
		_say(ConnectWords.NO_ADDRESS if typed.strip_edges() == "" else ConnectWords.BAD_ADDRESS)
		return
	_remember()
	join(tidy, (screen as Opening).look())


func join(address: String, look: Dictionary) -> void:
	_way = Opening.COOP
	_address = address
	_asked_look = look
	_try_to_join()


func _try_to_join() -> void:
	notice.say(ConnectWords.TRYING % _address, {"Cancel": open_way})
	if Session.join(_address, _asked_look, port) != OK:
		_on_could_not_join(Session.CANT_REACH)


func _knows_who_i_am() -> bool:
	if (screen as Opening).look().name == "":
		_say(ConnectWords.NO_NAME)
		return false
	return true


func _say(words: String) -> void:
	notice.say(words, {"OK": func(): pass})


func _remember() -> void:
	var typed := (screen as Opening).address()
	var tidy := PcAddresses.tidy(typed)
	Remembered.save(Session.folder, (screen as Opening).look(), tidy if tidy != "" else typed.strip_edges())


func _ask_to_leave() -> void:
	var words := EscMenu.before_leaving(_view)
	_close_menu()
	notice.say(words, {"Keep playing": func(): pass, "Stop hosting" if Session.is_host() else "Leave": open})


func _ask_to_finish() -> void:
	_close_menu()
	notice.say(EscMenu.before_finishing(_view), {"Keep playing": func(): pass, "Finish here": _finish})


# The last one to get ready can start the day while the host is being asked.
func _finish() -> void:
	if Session.finish_here() != OK:
		_say(EscMenu.TOO_LATE_TO_FINISH % _view.day)


func _ask_to_stop_waiting() -> void:
	notice.say(EndCards.STOP_WAITING, {"Keep the game open": func(): pass, "Stop hosting": open})


func _close_menu() -> void:
	if _menu == null:
		return
	_main.keys.give_back(_menu)
	_menu.queue_free()
	_menu = null


# What Session says.

func _on_joined(_player: String, _spot: Vector2, _facing: float) -> void:
	notice.hide()
	_close_menu()
	_forget()
	refresh()


# A new game, or the same one again. What I've written for the questions stays.
func _forget() -> void:
	_is_opening = false
	_in_lobby = false
	_view = {}
	_was_here = []
	_read_day = 0
	_result = null
	_has_answered = false
	_has_sent = false
	_who_is_finished = Session.NOT_YET
	_is_kept = true
	_has_said_practice = false


func _on_looks_changed(looks: Dictionary) -> void:
	if Session.me == "" or not looks.has(Session.me):
		return
	for line in NewsWords.came_and_went(_was_here, looks.keys(), Session.me):
		news.say(line)
	_was_here = looks.keys()
	refresh()


# Only in the lobby. Coming back to a game gives me my old look, whatever I picked.
func _on_jobs_changed(_jobs: Dictionary) -> void:
	if not _in_lobby:
		_in_lobby = true
		_questions = {}
		_main.crew.walks_in = not Session.is_host()
		_main.show_dusk()
		_music.play(Music.MENU)
		for line in NewsWords.about_me(_asked_look, Session.looks[Session.me]):
			news.say(line, ABOUT_ME_SECONDS)
	refresh()


func _on_state_changed(view: Dictionary) -> void:
	for line in NewsWords.dropped_and_back(_view.get("players", {}), view.players):
		news.say(line)
	for line in NewsWords.heard_the_news(_view, view, Session.me):
		news.say(line, ABOUT_ME_SECONDS)
	_view = view
	if not view.over:
		_questions = {}
	refresh()


func _on_asked(what: String) -> void:
	_has_sent = what == "" and Session.now_due == PrivateAnswers.QUESTIONS
	_has_answered = what == "" and Session.now_due == PrivateAnswers.ANOTHER_DAY
	refresh()


func _on_vote_ended(another_day: bool) -> void:
	_result = another_day
	_has_answered = false
	refresh()


func _on_finished_changed(who: String) -> void:
	_who_is_finished = who
	refresh()


func _on_keeping_changed(is_kept: bool) -> void:
	_is_kept = is_kept
	if is_kept:
		news.say(KEPT_AGAIN)


func _on_could_not_join(why: String) -> void:
	notice.say(ConnectWords.advice(why, _address), {"Try again": _try_to_join, "Back": open_way})


func _on_lost_host() -> void:
	_close_menu()
	if _has_sent:
		notice.say(ConnectWords.HOST_FINISHED, {"OK": open})
	else:
		notice.say(ConnectWords.LOST_HOST, {"Try again": _try_to_join, "Back": open_way})


# What the cards do.

func _close_pause_card() -> void:
	_read_day = _view.day
	refresh()


func _close_result() -> void:
	_result = null
	refresh()


# Made when it's asked for, so anyone who finished late is in it.
func _open_report() -> void:
	var path := NightLog.write_report(Session.log_path())
	if path != "":
		open_file.call(ProjectSettings.globalize_path(path))


func _show_folder() -> void:
	show_in_folder.call(ProjectSettings.globalize_path(Session.log_path()))


# While some of a crew that's carrying on aren't back yet, the host still needs the address.
func _show_invite() -> void:
	var is_wanted: bool = Session.is_host() and _view.get("phase", "") == "pause" and not _view.over and _view.players.values().any(func(player): return not player.connected)
	if is_wanted and _invite == null:
		_invite = Invite.new()
		add_child(_invite)
		move_child(_invite, 0)
	elif not is_wanted and _invite != null:
		_invite.queue_free()
		_invite = null
