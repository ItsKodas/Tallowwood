class_name WedgeStrip
extends ChunkyPanel

# Setting and striking wedges in a slab, in a strip along the bottom of the screen like the furnace's. MineHands asks for it
# (wedges_asked), and Main opens it, keeps it in place, turns me to face the slab while it's open and closes it as I walk off. It's
# always wherever the slab itself is up to, so it carries on from what anyone's done. Up to two people have theirs out at one
# slab (state.mine.on), and closing it lets a friend in.

signal closed

const WIDE := ScrapStrip.WIDE
const HIGH := ScrapStrip.HIGH
const LEFT_WIDE := ScrapStrip.LEFT_WIDE
# Room for four lines of what it says on the smallest window, so it keeps its size, and the wedges stay put under the mouse, whatever
# it's saying.
const LEFT_HIGH := 198.0
const HAD_ENOUGH := "You've got your 12 for today"
const TITLES := {Slabs.WEDGE: "1 Wedges", Slabs.STRIKE: "2 Strike"}
# How long what came of it stays up before it closes by itself, so the pickaxe can be got on with.
const SPLIT_FOR := 1.6

# Which of Mine.FACES it's for, and the number of the slab there as it opened.
var face: int
var n := 0
var board := WedgeBoard.new()
var _play: Callable
# Gives {name: {"at", "facing"}} for everyone in the mine, as Slabs.raked wants them.
var _people: Callable
var _words := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1)
var _about := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _count := Chunky.label("")
var _titles := {}
# Whether I've got hold of it, and how long I've waited to hear.
var _is_mine := false
var _waited := 0.0
var _split_since := 0.0


func _init(on_face: int, play := Callable(), people := Callable()) -> void:
	face = on_face
	_play = play
	_people = people
	var left := Chunky.stack([Chunky.label("The slab"), _about, _words], 8)
	left.custom_minimum_size = Vector2(LEFT_WIDE, LEFT_HIGH)
	var titles := Chunky.row([], 16)
	for part in TITLES:
		_titles[part] = Chunky.label(TITLES[part], Brush.WORDS - 1, Chunky.FAINT)
		titles.add_child(_titles[part])
	board.custom_minimum_size = ScrapStrip.BOARD_SIZE
	board.rang.connect(func(name: String, loud: float, high: float):
		if _play.is_valid():
			_play.call(name, loud, high))
	board.wedge_wanted.connect(func(spot: int): _ask("slab_wedge", {"spot": spot}))
	board.loosen_wanted.connect(func(spot: int): _ask("slab_loosen", {"spot": spot}))
	board.struck.connect(func(spot: int, is_heavy: bool, saw: int): _ask("slab_strike", {"spot": spot, "is_heavy": is_heavy, "saw": saw}))
	board.stirred.connect(func(): _ask("slab_start"))
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([_count, done], 8)
	super([Chunky.row([left, Chunky.stack([titles, board], 5), right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	n = _slab().get("n", 0)
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	Session.changed.connect(_hear_change)
	_ask("slab_start")


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)
	if Session.changed.is_connected(_hear_change):
		Session.changed.disconnect(_hear_change)


# Main calls this as it closes, however that comes about: a friend can have a go. Sent home, the host's let go of it for me.
func put_away() -> void:
	if Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE:
		Session.ask("slab_off")


# Whether I'm striking, for my character to show.
func is_busy() -> bool:
	return board.is_busy()


# How long since my hammer last came down, for my character's to come down with it.
func since_blow() -> float:
	return board.since_blow()


func _slab() -> Dictionary:
	return Slabs.at(Session.state, face)


func _ask(action: String, args := {}) -> void:
	if is_inside_tree():
		Session.ask(action, {"face": face, "n": n}.merged(args))


func _hear_answer(action: String, why: String) -> void:
	# Once it's down there's nothing to be at, but what came of it stays up a moment.
	if action == "slab_start" and why != "" and not _is_mine and board.stage != Slabs.BREAK:
		closed.emit()


func _hear_change(change: Dictionary) -> void:
	if change.do == "mine" and change.field == "slabs" and change.get("key", -1) == face:
		_show(change)


# Main calls this on changes anywhere.
func refresh() -> void:
	_show({})


func _show(did: Dictionary) -> void:
	var slab := _slab()
	if slab.is_empty() or slab.n != n:
		closed.emit()
		return
	var about := Slabs.shape(Session.state, face, n)
	var stage := Slabs.stage(slab, about)
	var on := Slabs.on_it(Session.state, face)
	# The host has me off it: I was too far away, or nothing was happening. Once it's split there's no more to hold on to.
	if _is_mine and not Session.me in on and stage != Slabs.BREAK:
		closed.emit()
		return
	_is_mine = Session.me in on
	board.show_slab(slab, about, stage, did)
	for part in _titles:
		_titles[part].color = PlainLook.HIGHLIGHT if part == stage else Chunky.FAINT
	_count.text = "%d of %d in" % [Slabs.set_in(slab), about.wants] if stage == Slabs.WEDGE \
			else "%d of %d sing" % [slab.wedges.filter(func(one): return Slabs.sings(one, about)).size(), about.wants]
	_words.text = board.says()
	var with := on.filter(func(name): return name != Session.me)
	_about.text = HAD_ENOUGH if Slabs.left_today(Session.state, Session.me) <= 0 else "With %s" % TownWords.names(with) if not with.is_empty() else "%d %s today" % _left()
	_about.visible = _about.text != ""


# How much ore I can still have today.
func _left() -> Array:
	var left := Slabs.left_today(Session.state, Session.me)
	return [left, "more lump for you" if left == 1 else "more lumps for you"]


func _process(delta: float) -> void:
	if not _is_mine and board.stage != Slabs.BREAK:
		_waited += delta
		if _waited > ScrapStrip.GIVES_UP:
			closed.emit()
			return
	if board.stage == Slabs.BREAK:
		_split_since += delta
		if _split_since > SPLIT_FOR:
			closed.emit()
			return
	# A friend's light shows me where the hollows are.
	var lit := false
	if _people.is_valid():
		var people: Dictionary = _people.call()
		people.erase(Session.me)
		var from := Slabs.raked(Session.state, people, face)
		lit = maxf(from.left, from.right) >= 1.0
	if lit != board.is_lit:
		board.is_lit = lit
	_words.text = board.says()
