class_name PlayersPage
extends ChunkyPanel

# Everyone playing here: me first, then the host, then the rest, each with how long their messages take to reach the host
# and back. The host can kick anyone else, with a second click to be sure, and let back whoever they've kicked.

const WIDTH := 330.0
const LOOK_SECONDS := 0.5
# A second click on Kick this soon does it.
const SURE_SECONDS := 4.0
# But not this soon, so a double click only asks.
const DOUBLE_SECONDS := 0.5
# Up to this many thousandths of a second is good, then okay, then poor.
const GOOD := 100
const OKAY := 250
const ALONE := "Nobody else is here."
const LATENCY_IS := "The number is their latency: how long a message takes to the host and back. Lower is better."
const KEPT_OUT := "Kicked. They can't join until you let them back, or next open this game. If they turn up as someone else, set a new password under Invite friends."

const LARKS := "Mucking around"
const LARKS_ARE := "Click a friend beside you to pick them up, and click again to throw them. Holding any key for a second gets you down."
const LARKS_OFF := "The host has it switched off."
const TIRING := "Getting tired"
const TIRING_IS := "Hard work wears you out and slows you down till you sit, eat or sleep. Nobody ever has to stop."
const FIRE := "Fire danger"
const FIRE_IS := "A sign across the highway shows it each day from Spring till the rain breaks, and bad days are hazy. Nothing burns."

var _rows := Chunky.stack([], 8)
# What's shown, as _wanted gives it, so the rows are only made again when who's here changes and never under the mouse.
var _shown := []
# {player: the label with their latency}
var _times := {}
# Who's Kick has been clicked once, and for how much longer.
var _asked := ""
var _sure_for := 0.0


func _init() -> void:
	super([_rows], 12.0, 8)
	var timer := Timer.new()
	timer.wait_time = LOOK_SECONDS
	timer.autostart = true
	timer.timeout.connect(look)
	add_child(timer)


func _ready() -> void:
	look()


func _process(delta: float) -> void:
	if _asked != "":
		_sure_for -= delta
		if _sure_for <= 0.0:
			_asked = ""
			look()


# Me, the host, then everyone else in the order they first came.
static func in_order() -> Array:
	var here := Session.people_here()
	var first := [Session.me, Session.host_name()].filter(func(name): return name in here)
	var out := []
	for name in first + here:
		if not name in out:
			out.append(name)
	return out


func look() -> void:
	if not Session.is_in():
		return
	var players := in_order()
	var wanted := [players, Session.host_name(), Session.kicked(), _asked, Larks.are_on(Session.state), Energy.is_on(Session.state), FireDanger.is_on(Session.state)]
	if wanted != _shown:
		_shown = wanted
		_fill(players)
	for player in _times:
		var took := Session.latency_of(player)
		_times[player].text = "%d ms" % took if took >= 0 else "..."
		_times[player].color = Chunky.FAINT if took < 0 else PlainLook.RATINGS.good if took <= GOOD else PlainLook.RATINGS.okay if took <= OKAY else PlainLook.RATINGS.poor


func _fill(players: Array) -> void:
	_times = {}
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for player: String in players:
		_rows.add_child(_player_row(player))
	if players.size() < 2:
		_rows.add_child(Chunky.paragraph(ALONE, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
	else:
		_rows.add_child(Chunky.paragraph(LATENCY_IS, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
	_add_switch(LARKS, LARKS_ARE, Larks.are_on(Session.state), _press_larks)
	_add_switch(TIRING, TIRING_IS, Energy.is_on(Session.state), _press_tiring)
	_add_switch(FIRE, FIRE_IS, FireDanger.is_on(Session.state), _press_fire)
	var out := Session.kicked()
	if not out.is_empty():
		_rows.add_child(Chunky.paragraph(KEPT_OUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
		for player: String in out:
			_rows.add_child(_row([_name(player, Chunky.FAINT), _button("Let back", _let_back.bind(player), false)]))
	reset_size()


# One of the host's switches for the whole land, which everyone can see.
func _add_switch(called: String, about: String, is_on: bool, pressed: Callable) -> void:
	var words := "On" if is_on else "Off"
	var part: Control = _button(words, pressed.bind(not is_on), is_on, "Switch it %s for everyone" % ("off" if is_on else "on")) if Session.is_host() else Chunky.label(words, Brush.WORDS, Chunky.FAINT)
	_rows.add_child(_row([_name(called, Brush.LIGHT), part]))
	_rows.add_child(Chunky.paragraph(about if is_on or Session.is_host() else LARKS_OFF, WIDTH, Brush.WORDS - 1, Chunky.FAINT))


func _press_larks(on: bool) -> void:
	Session.set_larks(on)
	look()


func _press_tiring(on: bool) -> void:
	Session.set_tiring(on)
	look()


func _press_fire(on: bool) -> void:
	Session.set_fire(on)
	look()


func _player_row(player: String) -> Control:
	var is_host_here := player == Session.host_name()
	var words := player + (" (you)" if player == Session.me else "")
	var parts := [_name(words, Brush.LIGHT)]
	if is_host_here:
		parts.append(Chunky.label("Host", Brush.WORDS, Chunky.FAINT))
	else:
		_times[player] = Chunky.label("...", Brush.WORDS, Chunky.FAINT)
		parts.append(_times[player])
	if Session.is_host() and player != Session.me:
		var is_asked := player == _asked
		parts.append(_button("Kick?" if is_asked else "Kick", _press_kick.bind(player), is_asked, "Click again to kick %s" % player if is_asked else "Take %s out of this game" % player))
	return _row(parts)


func _name(words: String, color: Color) -> PixelLabel:
	var label := Chunky.label(words, Brush.WORDS, color)
	label.can_trim = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


func _button(words: String, pressed: Callable, is_main: bool, tip := "") -> ChunkyButton:
	var button := ChunkyButton.new([{"words": words}], pressed, is_main)
	button.tooltip_text = tip
	return button


func _row(parts: Array) -> Control:
	var row := Chunky.row(parts, 10)
	row.custom_minimum_size.x = WIDTH
	for part in parts:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return row


# Once asks, and again soon after does it.
func _press_kick(player: String) -> void:
	if _asked == player and _sure_for > SURE_SECONDS - DOUBLE_SECONDS:
		return
	if _asked == player:
		_asked = ""
		Session.kick(player)
	else:
		_asked = player
		_sure_for = SURE_SECONDS
	look()


func _let_back(player: String) -> void:
	Session.let_back(player)
	look()
