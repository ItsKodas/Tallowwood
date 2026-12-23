class_name AnvilStrip
extends ChunkyPanel

# Sharpening a rough bronze tool by hand at an anvil, in a strip along the bottom of the screen like the furnace's. The tool stays in
# my bag the whole time, and how far I've got stays with me, so closing the strip loses nothing. The last tap swaps it for my copper
# one. One person's at an anvil at a time (state.hands_on).

signal closed

const WIDE := ScrapStrip.WIDE
const HIGH := ScrapStrip.HIGH
const LEFT_WIDE := ScrapStrip.LEFT_WIDE
const GIVES_UP := ScrapStrip.GIVES_UP
# The host's told after this many taps, or once I've stopped for this long, and again if it hasn't heard.
const TELLS_EVERY := 3
const TELLS_AFTER := 0.5
const STAYS := "It stays in your bag, so you can stop any time"
const SWAPPED := "It's where your copper one was"
const IN_BAG := "It's in your bag"

var id: int
# The rough tool I'm on.
var item: String
var board := AnvilBoard.new()
var is_finished := false
var _play: Callable
var _name := Chunky.label("")
var _about := Chunky.paragraph(STAYS, LEFT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _words := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1)
var _icon := TextureRect.new()
var _is_mine := false
# Whether there's a copper one on me for it to take the place of.
var _has_copper := false
var _waited := 0.0
# How many taps the host was last told of, and how long ago.
var _told := 0
var _since_told := 0.0


func _init(build_id: int, rough: String, play := Callable()) -> void:
	id = build_id
	item = rough
	_play = play
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture = Icons.texture(item)
	_icon.custom_minimum_size = _icon.texture.get_size() * ScrapStrip.ICON_DOTS
	_name.text = Things.ITEMS[Bronze.done(Bronze.kind_of(item))].name
	var left := Chunky.stack([_name, _about, _words], 8)
	left.custom_minimum_size.x = LEFT_WIDE
	board.custom_minimum_size = ScrapStrip.BOARD_SIZE
	board.heard.connect(_sound)
	board.tapped.connect(_on_tap)
	_told = Sharpening.taps(Session.state.people[Session.me], item)
	board.start(Bronze.kind_of(item), _told)
	_has_copper = Carry.count(Session.state.people[Session.me], Bronze.kind_of(item)) > 0
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([_icon, done], 8)
	super([Chunky.row([left, Chunky.stack([Chunky.label("Sharpen the edge", Brush.WORDS - 1, PlainLook.HIGHLIGHT), board], 5), right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	_words.text = board.says()


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	Session.ask("anvil_start", {"id": id, "item": item})
	refresh()


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)


# Main calls this as it closes, however that comes about: the anvil's anyone's again, and what I've done so far is kept.
func put_away() -> void:
	if _is_mine and not is_finished:
		_tell()
	Session.ask("hands_off")


# Whether I'm tapping, for my character to show.
func is_busy() -> bool:
	return _is_mine and board.is_busy()


# Main calls this on changes anywhere.
func refresh() -> void:
	if is_finished or not Session.state.get("people", {}).has(Session.me):
		return
	var me: Dictionary = Session.state.people[Session.me]
	# It's sharp, and the host's about to say so.
	if board.is_done() and Carry.count(me, Bronze.done(Bronze.kind_of(item))) > 0:
		return
	var has_hold := Homestead.hands_on_by(Session.state, id) == Session.me
	if _is_mine and not has_hold:
		# The host has me off it: I was too far away, or worse.
		closed.emit()
		return
	_is_mine = _is_mine or has_hold
	if Carry.count(me, item) <= 0:
		# Handed over, or put away.
		closed.emit()


func _on_tap(taps: int) -> void:
	_words.text = board.says()
	if taps >= Sharpening.TAPS or taps - _told >= TELLS_EVERY:
		_tell()


func _tell() -> void:
	if board.taps <= Sharpening.taps(Session.state.people[Session.me], item):
		return
	_told = board.taps
	_since_told = 0.0
	Session.ask("anvil_tap", {"id": id, "item": item, "taps": board.taps})


# Main tells me it's sharp, and mine.
func sharpened(made: String) -> void:
	is_finished = true
	board.is_sharp = true
	_icon.texture = Icons.texture(made)
	_words.text = board.says()
	_about.text = SWAPPED if _has_copper else IN_BAG
	_sound("finished", 0.5)


func _hear_answer(action: String, why: String) -> void:
	if action == "anvil_start" and why != "" and not _is_mine:
		closed.emit()


func _process(delta: float) -> void:
	_since_told += delta
	_waited += delta
	if not _is_mine and _waited > GIVES_UP:
		closed.emit()
		return
	if is_finished or not _is_mine or _since_told < TELLS_AFTER or not Session.state.get("people", {}).has(Session.me):
		return
	# Again and again until the host has every one, however far behind it's got.
	_tell()


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
