class_name FurnaceStrip
extends ChunkyPanel

# Working a furnace by hand, in a strip along the bottom of the screen like the scrap bay's: loading it, pumping the bellows and
# pouring the bars. It's always on whichever part the furnace itself is up to (Smelting.next), so it carries on from wherever
# anyone left it. One person's at a furnace at a time (state.hands_on), and closing the strip lets someone else have it.

signal closed

const WIDE := ScrapStrip.WIDE
const HIGH := ScrapStrip.HIGH
const ICON_DOTS := ScrapStrip.ICON_DOTS
const GIVES_UP := ScrapStrip.GIVES_UP
const TITLES := {FurnaceBoard.LOAD: "1 Load", FurnaceBoard.MELT: "2 Melt", FurnaceBoard.POUR: "3 Pour"}
const NO_ANSWER := "No answer. Try again"
# A refusal stays up this long before what to do next is said again.
const SAID_FOR := 4.0

var id: int
var board := FurnaceBoard.new()
var _play: Callable
var _words := Chunky.paragraph("", ScrapStrip.LEFT_WIDE, Brush.WORDS - 1)
var _in_it := Chunky.paragraph("", ScrapStrip.LEFT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _icon := TextureRect.new()
var _got := Chunky.label("0 bars")
var _titles := {}
var _load: ChunkyButton
var _take: ChunkyButton
# What the host hasn't answered yet, such as "furnace_melt", and for how long.
var _waiting := ""
var _waited := 0.0
# Turned away, it's a moment before the board can ask again, as it would every frame.
var _holds_off := 0.0
var _is_mine := false
var _said_for := SAID_FOR
var _made := 0
var _bump := 0.0
# The most I could load as I last looked, so finding more moves the pick up with it.
var _most := -1


func _init(build_id: int, play := Callable()) -> void:
	id = build_id
	_play = play
	_icon.texture = Icons.texture(Smelting.BARS)
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = _icon.texture.get_size() * ICON_DOTS
	var left := Chunky.stack([Chunky.label("Furnace"), _in_it, _words], 8)
	left.custom_minimum_size.x = ScrapStrip.LEFT_WIDE
	var titles := Chunky.row([], 16)
	for part in TITLES:
		_titles[part] = Chunky.label(TITLES[part], Brush.WORDS - 1, Chunky.FAINT)
		titles.add_child(_titles[part])
	board.custom_minimum_size = ScrapStrip.BOARD_SIZE
	board.heard.connect(_sound)
	board.picked.connect(func(bars):
		board.bars = bars
		_sound("tick", 0.4)
		_show())
	board.quarter_melted.connect(func(): _ask("furnace_melt"))
	board.mould_filled.connect(func(): _ask("furnace_pour"))
	_load = ChunkyButton.new([{"words": "Load it"}], func(): _ask("furnace_load", {"bars": board.bars}), true)
	_take = ChunkyButton.new([{"words": "Take bars"}], func(): _ask("furnace_take"), true)
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([Chunky.row([_icon, _got], 6), _load, _take, done], 8)
	super([Chunky.row([left, Chunky.stack([titles, board], 5), right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	_ask("furnace_start")


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)


# Main calls this as it closes, however that comes about: the furnace is anyone's again, with whatever's in it.
func put_away() -> void:
	# Whether or not the host has said I have hold of it: it may be about to.
	Session.ask("hands_off")


# Whether I'm working at it, for my character to show.
func is_busy() -> bool:
	return _is_mine and board.is_busy()


func _has_hold() -> bool:
	return Homestead.hands_on_by(Session.state, id) == Session.me


func _ask(action: String, args := {}) -> void:
	# Before I've got hold of it, nothing but that and taking cool bars.
	if _waiting != "" or _holds_off > 0.0 or not is_inside_tree() or not _is_mine and not action in ["furnace_start", "furnace_take"]:
		return
	# Set first: the host answers before ask returns.
	_waiting = action
	_waited = 0.0
	if not Session.ask(action, {"id": id}.merged(args)):
		_waiting = ""


# Main calls this on changes anywhere.
func refresh() -> void:
	var build: Variant = Session.state.get("builds", {}).get(id)
	if not build is Dictionary or not Session.state.get("people", {}).has(Session.me):
		return
	var has_hold := _has_hold()
	if _is_mine and not has_hold:
		# The host has me off it: I was too far away, or worse.
		closed.emit()
		return
	_is_mine = has_hold
	if has_hold and _waiting == "furnace_start":
		_waiting = ""
	var most := Smelting.can_load(has.bind(build))
	if most != _most:
		_most = most
		board.most = most
		# As many as there's enough for, to begin with.
		board.bars = most
	board.show_part(Smelting.next(build), build)
	_show()


static func _bars(many: int) -> String:
	return "%d %s" % [many, "bar" if many == 1 else "bars"]


# "3 bits, 3 ore and 2 wood".
static func takes_words(takes: Dictionary) -> String:
	return Things.names(takes.keys().map(func(item): return "%d %s" % [takes[item], {"copper_bits": "bits", "copper_ore": "ore"}.get(item, item)]))


static func has(item: String, build: Dictionary) -> int:
	return Homestead.has_of(Session.state, Session.me, Plot.middle_of(build), item, true)


# Main tells me what the host did for me here.
func worked(did: String, many: int) -> void:
	_waiting = ""
	match did:
		"load":
			_sound("put_stone", 0.5)
		"melt":
			_sound("finished" if board.melted >= Smelting.QUARTERS else "tick", 0.4)
		"pour":
			_sound("put_stone", 0.4)
		"take":
			_made += many
			_bump = 1.0
			_got.text = _bars(_made)
			_sound("lifted", 0.6)
	_said_for = SAID_FOR
	refresh()


func _hear_answer(action: String, why: String) -> void:
	if action != _waiting or why == "":
		return
	_waiting = ""
	if action == "furnace_start":
		closed.emit()
		return
	_words.text = why
	_said_for = 0.0
	_holds_off = 0.5


func _show() -> void:
	var build: Variant = Session.state.get("builds", {}).get(id)
	if not build is Dictionary:
		return
	var pot := Smelting.pot(build)
	for part in _titles:
		_titles[part].color = PlainLook.HIGHLIGHT if part == board.part or part == FurnaceBoard.POUR and board.part == FurnaceBoard.WAIT else Chunky.FAINT
	_load.visible = board.part == FurnaceBoard.LOAD
	_load.disabled = board.bars <= 0
	_show_moulds(build)
	if board.part == FurnaceBoard.LOAD and board.bars > 0:
		_in_it.text = "Takes " + takes_words(Smelting.takes(board.bars, has.bind(build)))
	elif not pot.is_empty():
		_in_it.text = ("%s to pour" if pot.melted >= Smelting.QUARTERS else "Copper for %s") % _bars(pot.bars)
	else:
		_in_it.text = ""
	if _said_for >= SAID_FOR:
		_words.text = Smelting.why_not_load(has.bind(build)) if board.part == FurnaceBoard.LOAD and board.most <= 0 else board.says()


# What's in the moulds changes with the clock, so it's looked at each frame.
func _show_moulds(build: Dictionary) -> void:
	var cool := Smelting.cool_ones(build, Ages.cook_now)
	if _take.visible != (cool > 0):
		_take.visible = cool > 0
	if board.part in [FurnaceBoard.LOAD, FurnaceBoard.WAIT] and cool <= 0 and not Smelting.moulds(build).is_empty() and (board.bars <= 0 or board.part == FurnaceBoard.WAIT):
		_in_it.text = "Bars cooling. About %d minutes to go" % Smelting.minutes(build, Ages.cook_now)


func _process(delta: float) -> void:
	_waited += delta
	_holds_off = maxf(_holds_off - delta, 0.0)
	if _waiting != "" and _waited > GIVES_UP:
		var was := _waiting
		_waiting = ""
		if was == "furnace_start":
			closed.emit()
			return
		_words.text = NO_ANSWER
		_said_for = 0.0
	if _said_for < SAID_FOR:
		_said_for += delta
		if _said_for >= SAID_FOR:
			_show()
	var build: Variant = Session.state.get("builds", {}).get(id)
	if build is Dictionary:
		_show_moulds(build)
	if _bump > 0.0:
		_bump = maxf(_bump - delta * 4.0, 0.0)
		_icon.pivot_offset = _icon.size / 2.0
		_icon.scale = Vector2.ONE * (1.0 + 0.2 * _bump)


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
