class_name FurnaceStrip
extends ChunkyPanel

# Working a furnace by hand, in a strip along the bottom of the screen like the scrap bay's: loading it, pumping the bellows and
# pouring the bars, or a tool into one of Bert's moulds. It's always on whichever part the furnace itself is up to
# (Smelting.next), so it carries on from wherever anyone left it. One person's at a furnace at a time (state.hands_on), and closing the strip lets someone else have it.

signal closed
# Break it out was clicked, for Main to ask first when it's someone else's.
signal breaks_out

const WIDE := ScrapStrip.WIDE
const HIGH := ScrapStrip.HIGH
const ICON_DOTS := ScrapStrip.ICON_DOTS
const GIVES_UP := ScrapStrip.GIVES_UP
const TITLES := {FurnaceBoard.LOAD: "1 Load", FurnaceBoard.MELT: "2 Melt", FurnaceBoard.POUR: "3 Pour"}
# What the stop's first bronze pickaxe is waiting for, or its first iron one.
const NEEDS_MOULD := {"bronze": "Needs a pickaxe mould from Bert", "iron": "Needs an iron pickaxe mould from Bert"}
# With bars picked while it waits.
const MINDS := {"bronze": "A bronze pickaxe takes %d copper too, and a mould from Bert" % Bronze.COPPER_NEEDS,
	"iron": "An iron pickaxe takes %d of the ore too, and a mould from Bert" % Bronze.IRON_NEEDS}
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
# The picture of the bars and how many I've got, away while it's a tool that's being made.
var _tally: Control
var _titles := {}
var _load: ChunkyButton
var _take: ChunkyButton
var _break: ChunkyButton
# With copper and iron both to hand, {bars: the button that has me making those}.
var _instead := {}
# What the host hasn't answered yet, such as "furnace_melt", and for how long.
var _waiting := ""
var _waited := 0.0
# Turned away, it's a moment before the board can ask again, as it would every frame.
var _holds_off := 0.0
var _is_mine := false
var _said_for := SAID_FOR
var _made := 0
# Whether I've clicked on what to make, so what's picked for me doesn't change it.
var _has_picked := false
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
		board.mould = ""
		_has_picked = true
		_sound("tick", 0.4)
		_show())
	board.picked_mould.connect(func(item):
		board.mould = item
		board.bars = 0
		_has_picked = true
		_sound("tick", 0.4)
		_show())
	board.quarter_melted.connect(func(): _ask("furnace_melt"))
	board.mould_filled.connect(func(): _ask("furnace_pour"))
	_load = ChunkyButton.new([{"words": "Load it"}], func():
		if board.mould != "":
			_ask("furnace_mould", {"mould": board.mould})
		else:
			_ask("furnace_load", {"bars": board.bars, "item": board.makes}), true)
	_take = ChunkyButton.new([{"words": "Take bars"}], func(): _ask("furnace_take"), true)
	_break = ChunkyButton.new([{"words": "Break it out"}], func(): breaks_out.emit(), true)
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	_tally = Chunky.row([_icon, _got], 6)
	var right := Chunky.stack([_tally, _load, _take, _break, done], 8)
	for item: String in Smelting.MAKES:
		_instead[item] = ChunkyButton.new([{"words": "%s bars" % FurnaceBoard.metal_word(item).capitalize()}], _make_instead.bind(item))
		titles.add_child(_instead[item])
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


# Main says to, once I've been asked if it's someone else's.
func break_out(is_sure: bool) -> void:
	_ask("furnace_break", {"sure": is_sure})


# Something to say for this long, in place of what to do next.
func say(text: String, seconds := SAID_FOR) -> void:
	_words.text = text
	_said_for = SAID_FOR - seconds


# Whether I'm working at it, for my character to show.
func is_busy() -> bool:
	return _is_mine and board.is_busy()


func _has_hold() -> bool:
	return Homestead.hands_on_by(Session.state, id) == Session.me


func _ask(action: String, args := {}) -> void:
	# Before I've got hold of it, nothing but that and taking cool bars.
	if _waiting != "" or _holds_off > 0.0 or not is_inside_tree() or not _is_mine and not action in ["furnace_start", "furnace_take", "furnace_break"]:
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
	var was := board.makes
	var can := _can_make(build)
	if not can.is_empty() and not board.makes in can:
		board.makes = can[0]
	var most := Smelting.can_load(has.bind(build), board.makes) if board.makes in can else 0
	if most != _most or was != board.makes:
		_most = most
		board.most = most
		if board.mould == "":
			board.bars = mini(board.bars, most) if _has_picked else _to_begin_with(build)
	board.to_hand = Smelting.moulds_to_hand(has.bind(build))
	var after := _after(build)
	board.wanted = after if not after in board.to_hand else ""
	if board.mould != "" and board.mould != board.wanted and not board.mould in board.to_hand:
		board.bars = _to_begin_with(build)
		board.mould = ""
	# With no copper to spare for bars, or a tool there's everything for, the tool's what they've come to make.
	if board.mould == "" and not _has_picked and not board.to_hand.is_empty() and (board.bars <= 0 or Smelting.why_not_cast(build, board.to_hand[0], has.bind(build)) == ""):
		board.mould = board.to_hand[0]
		board.bars = 0
	# With only enough copper for the pickaxe, it's what's picked, to say what it's waiting for.
	elif board.mould == "" and not _has_picked and board.bars <= 0 and board.wanted != "":
		board.mould = board.wanted
	elif board.mould == board.wanted and not _has_picked and _to_begin_with(build) > 0:
		board.mould = ""
		board.bars = _to_begin_with(build)
	board.show_part(Smelting.next(build), build)
	_show()


# Which bars there's enough for, with nothing else in the moulds.
func _can_make(build: Dictionary) -> Array:
	return Smelting.MAKES.keys().filter(func(item: String) -> bool: return Smelting.can_load(has.bind(build), item) > 0 and Smelting.why_not_bars(build, item) == "")


func _make_instead(item: String) -> void:
	var build: Variant = Session.state.get("builds", {}).get(id)
	if not build is Dictionary:
		return
	board.makes = item
	board.mould = ""
	_most = Smelting.can_load(has.bind(build), item)
	board.most = _most
	board.bars = _to_begin_with(build)
	_has_picked = true
	_sound("tick", 0.4)
	_show()


# The mould for the first of its pickaxes that the stop's still to pour, iron's once there's any ore here, or "".
func _after(build: Dictionary) -> String:
	if has(Metals.ORE, build) > 0 and IronSteps.wants_pickaxe(Session.state, Session.me):
		return Bronze.IRON_MOULD
	return Bronze.mould(Things.PICKAXE) if NextSteps.wants_pickaxe(Session.state) else ""


# How many bars are picked to begin with: as many as there's enough for, but for what the stop's first pickaxe of that metal takes.
func _to_begin_with(build: Dictionary) -> int:
	var after := _after(build)
	if after == "" or (Bronze.metal_of(after) == "iron") != (board.makes == Metals.BARS):
		return board.most
	var kept: Array = Bronze.needs(after)[0]
	var spare: int = Smelting.MAKES[board.makes].reduce(func(sum: int, item: String) -> int: return sum + has(item, build), 0)
	spare -= mini(kept[1], kept[0].reduce(func(sum: int, item: String) -> int: return sum + has(item, build), 0))
	return clampi(spare / Smelting.NEEDS, 0, board.most)


static func _bars(many: int) -> String:
	return "%d %s" % [many, "bar" if many == 1 else "bars"]


# "3 bits, 3 ore and 2 wood", or "the mould, 6 bits and 2 tin".
static func takes_words(takes: Dictionary) -> String:
	var parts := takes.keys().map(func(item): return "the mould" if item in Things.MOULDS else "%d %s" % [takes[item], {"copper_bits": "bits", "copper_ore": "ore", Metals.BITS: "bits", Metals.ORE: "ore", Bronze.TIN: "tin"}.get(item, item)])
	return "%s and %s" % [", ".join(parts.slice(0, -1)), parts[-1]]


static func has(item: String, build: Dictionary) -> int:
	return Homestead.has_of(Session.state, Session.me, Plot.middle_of(build), item, true)


# Main tells me what the host did for me here.
func worked(did: String, many: int) -> void:
	_waiting = ""
	# What's next is picked for me again.
	_has_picked = false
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
		"break":
			_sound("crumble", 0.6)
	_said_for = SAID_FOR
	refresh()


func _hear_answer(action: String, why: String) -> void:
	if action != _waiting or why == "":
		return
	_waiting = ""
	if action == "furnace_start":
		closed.emit()
		return
	say(why)
	_holds_off = 0.5


func _show() -> void:
	var build: Variant = Session.state.get("builds", {}).get(id)
	if not build is Dictionary:
		return
	var pot := Smelting.pot(build)
	for part in _titles:
		_titles[part].color = PlainLook.HIGHLIGHT if part == board.part or part == FurnaceBoard.POUR and board.part == FurnaceBoard.WAIT else Chunky.FAINT
	_load.visible = board.part == FurnaceBoard.LOAD
	var short: String = "" if board.mould == "" else NEEDS_MOULD[Bronze.metal_of(board.mould)] if board.mould == board.wanted else Smelting.why_not_cast(build, board.mould, has.bind(build))
	_load.disabled = board.bars <= 0 if board.mould == "" else short != ""
	var can := _can_make(build) if board.part == FurnaceBoard.LOAD else []
	for item: String in _instead:
		_instead[item].visible = can.size() > 1 and item != board.makes
	_icon.texture = Icons.texture(board.makes if Smelting.moulds(build).is_empty() else Smelting.bars_of(build))
	_show_moulds(build)
	if board.part == FurnaceBoard.LOAD and board.mould != "":
		_in_it.text = short if short != "" else "%s: takes %s" % [Things.ITEMS[Bronze.made_into(board.mould)].name, takes_words(Smelting.cast_takes(board.mould, has.bind(build)))]
	elif Smelting.is_for_tool(build):
		_in_it.text = "%s for %s %s" % [Bronze.metal_of(pot.item).capitalize(), "your" if pot.by == Session.me else pot.by + "'s", board.tool]
	elif board.part == FurnaceBoard.LOAD and board.bars > 0:
		_in_it.text = "Takes " + takes_words(Smelting.takes(board.bars, has.bind(build), board.makes))
	elif not pot.is_empty():
		_in_it.text = "%s to pour" % _bars(pot.bars) if pot.melted >= Smelting.QUARTERS else "%s for %s" % [FurnaceBoard.metal_word(pot.item).capitalize(), _bars(pot.bars)]
	else:
		_in_it.text = ""
	if _said_for >= SAID_FOR:
		_words.text = _what_next(build)
	var makes_bars := board.bars > 0 if board.part == FurnaceBoard.LOAD else not Smelting.is_for_tool(build)
	_tally.visible = _made > 0 or makes_bars or not Smelting.moulds(build).is_empty()


# What to do next. A tool of mine that's cooling comes before anything that could go in after it.
func _what_next(build: Dictionary) -> String:
	if board.part != FurnaceBoard.LOAD:
		return board.says()
	var casting := Smelting.casting(build)
	var is_cool := Smelting.is_cast_cool(build, Ages.cook_now)
	if not casting.is_empty() and casting.by == Session.me and not _has_picked:
		return Smelting.BREAK_IT if is_cool else Smelting.LEAVE_IT
	if board.most > 0 or not board.to_hand.is_empty():
		return board.says() if board.wanted == "" or board.mould == board.wanted else MINDS[Bronze.metal_of(board.wanted)]
	return Smelting.why_not_load(has.bind(build)) if casting.is_empty() or is_cool else Smelting.LEAVE_THEIRS % casting.by


# What's in the moulds changes with the clock, so it's looked at each frame.
func _show_moulds(build: Dictionary) -> void:
	var cool := Smelting.cool_ones(build, Ages.cook_now)
	if _take.visible != (cool > 0):
		_take.visible = cool > 0
	var is_cool := Smelting.is_cast_cool(build, Ages.cook_now)
	if _break.visible != is_cool:
		_break.visible = is_cool
		_show()
	if board.part == FurnaceBoard.LOAD and board.bars <= 0 and not Smelting.casting(build).is_empty():
		_in_it.text = Smelting.cast_words(build, Session.me, Ages.cook_now)
	elif board.part in [FurnaceBoard.LOAD, FurnaceBoard.WAIT] and board.mould == "" and cool <= 0 and not Smelting.moulds(build).is_empty() and (board.bars <= 0 or board.part == FurnaceBoard.WAIT):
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
