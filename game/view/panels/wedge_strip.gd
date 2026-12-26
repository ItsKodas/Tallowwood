class_name WedgeStrip
extends ChunkyPanel

# Setting and striking wedges in a deposit, in a strip along the bottom of the screen like the furnace's. MineHands asks for it
# (wedges_asked), and Main opens it, keeps it in place, turns me to face the deposit while it's open and closes it as I walk off. It's
# always wherever the deposit itself is up to, so it carries on from what anyone's done. Two people can have theirs out at one,
# or three at a large one (state.mine.on), and closing it lets a friend in.

signal closed

const WIDE := ScrapStrip.WIDE
const HIGH := ScrapStrip.HIGH
const LEFT_WIDE := ScrapStrip.LEFT_WIDE
# Room for four lines of what it says on the smallest window, so it keeps its size, and the wedges stay put under the mouse, whatever
# it's saying.
const LEFT_HIGH := 198.0
const HAD_ENOUGH := "You've got your %d of %s for today"
const NAMES := {Deposits.COPPER: "Copper", Deposits.IRON: "Iron", Deposits.EGG: "A thunder egg"}
# What an egg would give, by what Splitting.gives says.
const EGG_GIVES := {Splitting.GRAVEL: "Only gravel", Splitting.HALF: "One good half", Splitting.PAIR: "A whole pair"}
const TITLES := {Splitting.WEDGE: "1 Wedges", Splitting.STRIKE: "2 Strike"}
# How long what came of it stays up before it closes by itself, so the pickaxe can be got on with.
const SPLIT_FOR := 1.6
# The same when it cracked short, with why to read.
const POOR_FOR := 3.2
# What the board asks for, and how long why it can't be done stays up.
const ASKS: Array[String] = ["ore_wedge", "ore_loosen", "ore_strike"]
const TOLD_FOR := 5.0

# The deposit it's for, by its first tile.
var first: Vector2i
var board := WedgeBoard.new()
var _play: Callable
# Gives {name: {"at", "facing"}} for everyone in the mine, as Splitting.is_lighting wants them.
var _people: Callable
var _words := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1)
var _about := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _count := Chunky.label("")
var _blows := Chunky.label("", Brush.WORDS - 1)
# How much it'd give now: lumps, or for an egg, what in words.
var _lumps := Lumps.new()
var _egg := Chunky.label("", Brush.WORDS - 1)
var _titles := {}
# How I'm going as a Miner, at the end of the step titles.
var miner := TradeBar.new(Trades.MINER)
# Whether I've got hold of it, and how long I've waited to hear.
var _is_mine := false
var _waited := 0.0
var _split_since := 0.0
# Why what I last asked for can't be done, and how much longer it's up.
var _told := ""
var _told_left := 0.0


func _init(on_first: Vector2i, play := Callable(), people := Callable()) -> void:
	first = on_first
	_play = play
	_people = people
	var left := Chunky.stack([Chunky.label(NAMES[Deposits.kind_of(Mine.kind(first))]), _about, _words], 8)
	left.custom_minimum_size = Vector2(LEFT_WIDE, LEFT_HIGH)
	var titles := Chunky.row([], 16)
	for part in TITLES:
		_titles[part] = Chunky.label(TITLES[part], Brush.WORDS - 1, Chunky.FAINT)
		titles.add_child(_titles[part])
	titles.add_child(miner)
	board.custom_minimum_size = ScrapStrip.BOARD_SIZE
	board.rang.connect(func(name: String, loud: float, high: float):
		if _play.is_valid():
			_play.call(name, loud, high))
	board.wedge_wanted.connect(func(spot: int): _ask("ore_wedge", {"spot": spot}))
	board.loosen_wanted.connect(func(spot: int): _ask("ore_loosen", {"spot": spot}))
	board.struck.connect(func(spot: int, is_heavy: bool, saw: int): _ask("ore_strike", {"spot": spot, "is_heavy": is_heavy, "saw": saw}))
	board.stirred.connect(func(): _ask("ore_start"))
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([_count, _blows, _lumps, _egg, done], 6)
	super([Chunky.row([left, Chunky.stack([titles, board], 5), right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	Session.changed.connect(_hear_change)
	_ask("ore_start")


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)
	if Session.changed.is_connected(_hear_change):
		Session.changed.disconnect(_hear_change)


# Main calls this as it closes, however that comes about: a friend can have a go. Sent home, the host's let go of it for me.
func put_away() -> void:
	if Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE:
		Session.ask("ore_off")


# Whether I'm striking, for my character to show.
func is_busy() -> bool:
	return board.is_busy()


# How long since my hammer last came down, for my character's to come down with it.
func since_blow() -> float:
	return board.since_blow()


func _ask(action: String, args := {}) -> void:
	if is_inside_tree():
		Session.ask(action, {"first": first}.merged(args))


func _hear_answer(action: String, why: String) -> void:
	# Once it's down there's nothing to be at, but what came of it stays up a moment.
	if action == "ore_start" and why != "" and not _is_mine and board.stage != Splitting.COLLECT:
		closed.emit()
	elif action in ASKS and why != Homestead.NONSENSE:
		_told = why
		_told_left = TOLD_FOR if why != "" else 0.0
		_say()


# What to do next, or why the last thing couldn't be done.
func _say() -> void:
	_words.text = _told if _told_left > 0.0 else board.says()


func _hear_change(change: Dictionary) -> void:
	if change.do == "mine" and (change.field == "deposits" and change.get("key", first) == first or change.has("gone") and change.gone == first):
		_show(change)


# Main calls this on changes anywhere.
func refresh() -> void:
	_show({})


func _show(did: Dictionary) -> void:
	if Mine.deposit_at(first) != first:
		closed.emit()
		return
	var work := Splitting.at(Session.state, first)
	var about := Splitting.shape(Session.state, first)
	var stage := Splitting.stage(work, about)
	var on := Splitting.on_it(Session.state, first)
	# The host has me off it: I was too far away, or nothing was happening. Once it's split there's no more to hold on to.
	if _is_mine and not Session.me in on and stage != Splitting.COLLECT:
		closed.emit()
		return
	_is_mine = Session.me in on
	board.show_work(work, about, posmod(Hill.count_of(first), 100003), stage, did)
	for part in _titles:
		_titles[part].color = PlainLook.HIGHLIGHT if part == stage else Chunky.FAINT
	var is_egg: bool = about.kind == Deposits.EGG
	_count.text = "%d of %d in" % [Splitting.set_in(work), about.wants] if stage == Splitting.WEDGE \
			else "%d of %d gold" % [work.wedges.filter(func(one): return Splitting.is_right(one, about)).size(), about.wants]
	var blows := Splitting.blows_left(work, about)
	_blows.text = "" if stage == Splitting.COLLECT else "%d %s left" % [blows, "blow" if blows == 1 else "blows"]
	_blows.color = Brush.LIGHT if blows > about.wants or stage != Splitting.STRIKE else PlainLook.HIGHLIGHT
	var me := Whose.id_of(Session.state, Session.me)
	board.counts = Perks.has(Session.state, me, Trades.MINER, Perks.COUNTS)
	# What it'd give as it is now, once there's anything to go by.
	var share := Splitting.evenness(work, about)
	miner.refresh()
	# Gravel's nobody's work.
	miner.lot = Trades.grade(Trades.level(Session.state, me, Trades.MINER), share, Trades.MINER) if stage != Splitting.WEDGE and not (is_egg and Splitting.gives(work, about) == Splitting.GRAVEL) else 0
	_lumps.visible = not is_egg
	_egg.visible = is_egg
	if is_egg:
		_egg.text = EGG_GIVES[Splitting.gives(work, about)] if stage != Splitting.WEDGE else ""
	else:
		_lumps.show_them(Deposits.ORES[about.kind], about.most, share, Splitting.gives(work, about) if stage != Splitting.WEDGE else 0)
	_say()
	var with := on.filter(func(name): return name != Session.me)
	_about.text = "With %s" % TownWords.names(with) if not with.is_empty() else "Every wedge gold gives a whole pair" if is_egg \
			else HAD_ENOUGH % [MineState.A_DAY, Deposits.METALS[about.kind]] if _left(about) <= 0 else "%d more %s for you today" % [_left(about), "lump" if _left(about) == 1 else "lumps"]
	_about.visible = _about.text != ""


# How much of this ore I can still have today.
func _left(about: Dictionary) -> int:
	return MineState.left_today(Session.state, Session.me, Deposits.ORES[about.kind])


func _process(delta: float) -> void:
	if not _is_mine and board.stage != Splitting.COLLECT:
		_waited += delta
		if _waited > ScrapStrip.GIVES_UP:
			closed.emit()
			return
	if board.stage == Splitting.COLLECT:
		_split_since += delta
		_told_left = 0.0
		if _split_since > (SPLIT_FOR if Splitting.is_clean(board.work, board.shape) else POOR_FOR):
			closed.emit()
			return
	# A friend's light shows me where the hollows are.
	var lit := false
	if _people.is_valid() and Mine.deposit_at(first) == first:
		var people: Dictionary = _people.call()
		people.erase(Session.me)
		lit = people.keys().any(func(name: String) -> bool: return range(Deposits.THIRDS).any(func(third: int) -> bool: return Splitting.is_lighting(Session.state, name, people[name], first, Mine.kind(first), third)))
	if lit != board.is_lit:
		board.is_lit = lit
	_told_left -= delta
	_say()


# A lump for each there could be, filling up one after another to what it'd give now, with those it'd round to standing out.
class Lumps extends Control:
	const EACH := 22.0
	const GAP := 3.0
	const A_ROW := 4
	const EMPTY := Color(1.0, 1.0, 1.0, 0.22)

	var _ore := MineState.ORE
	var _most := 0
	var _share := 0.0
	var _gives := 0

	func _init() -> void:
		custom_minimum_size = Vector2((EACH + GAP) * A_ROW - GAP, EACH * 2.0 + GAP)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func show_them(ore: String, most: int, share: float, gives: int) -> void:
		_ore = ore
		_most = most
		_share = share
		_gives = gives
		queue_redraw()

	func _draw() -> void:
		var picture := Icons.texture(_ore)
		var size_of := picture.get_size()
		for i in _most:
			var at := Vector2(i % A_ROW, i / A_ROW) * (EACH + GAP)
			draw_texture_rect(picture, Rect2(at, Vector2.ONE * EACH), false, EMPTY)
			# From the bottom up, in whole rows of its own dots.
			var full := clampf(_share * _most - i, 0.0, 1.0)
			var rows := roundf(full * size_of.y) if i >= _gives else size_of.y
			if rows > 0.0:
				var from := size_of.y - rows
				draw_texture_rect_region(picture, Rect2(at + Vector2(0.0, from / size_of.y * EACH), Vector2(EACH, rows / size_of.y * EACH)), Rect2(0.0, from, size_of.x, rows), Color.WHITE if i < _gives else Color(1.0, 1.0, 1.0, 0.6))
