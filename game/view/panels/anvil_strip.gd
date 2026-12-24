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
const SWAPPED := "It's where your %s one was"
const TITLES := {"bronze": "Sharpen the edge", "iron": "Heat it, and hammer it while it's hot"}
# What's left of the forge's fire.
const FIRE_FOR := "The coals are good for %d more"
const FIRE_TAKES := "The coals are nearly out. Next it burns %s"
const FIRE_OUT := "The coals are nearly out, and there's no charcoal to hand"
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
# What the one on me is made of that it'll take the place of, or "".
var _was_of := ""
var _waited := 0.0
# How many taps the host was last told of, and how long ago.
var _told := 0
var _since_told := 0.0
# Why the forge wouldn't, for a moment.
var _refused := ""
var _refused_for := 0.0
# How many taps in all the host last said it's hot enough for.
var _good_for := 0


func _init(build_id: int, rough: String, play := Callable()) -> void:
	id = build_id
	item = rough
	_play = play
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture = Icons.texture(item)
	_icon.custom_minimum_size = _icon.texture.get_size() * ScrapStrip.ICON_DOTS
	_name.text = Things.ITEMS[Bronze.made_into(item)].name
	var left := Chunky.stack([_name, _about, _words], 8)
	left.custom_minimum_size.x = LEFT_WIDE
	board.custom_minimum_size = ScrapStrip.BOARD_SIZE
	board.heard.connect(_sound)
	board.tapped.connect(_on_tap)
	_told = Sharpening.taps(Session.state.people[Session.me], item)
	board.start(Bronze.kind_of(item), _told, Bronze.metal_of(item) == "iron")
	board.lifted.connect(_heat)
	if Carry.count(Session.state.people[Session.me], Bronze.done(Bronze.kind_of(item))) > 0:
		_was_of = "bronze"
	elif Carry.count(Session.state.people[Session.me], Bronze.kind_of(item)) > 0:
		_was_of = "copper"
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([_icon, done], 8)
	super([Chunky.row([left, Chunky.stack([Chunky.label(TITLES[Bronze.metal_of(item)], Brush.WORDS - 1, PlainLook.HIGHLIGHT), board], 5), right], 14)], 12.0)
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
	if board.is_done() and Carry.count(me, Bronze.made_into(item)) > 0:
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
		return
	if board.is_iron:
		var good_for: int = me.get("heated", {}).get(item, 0)
		if good_for != _good_for:
			_good_for = good_for
			board.until = good_for
		_say_fire()


# How long the forge's coals last, in place of what's always so.
func _say_fire() -> void:
	var forge := Forging.by(Session.state, id)
	if forge == 0:
		return
	var left := Forging.fire(Session.state.builds[forge])
	var burns := Forging.fuel(func(of: String) -> int: return Homestead.has_of(Session.state, Session.me, Plot.middle_of(Session.state.builds[id]), of, true))
	_about.text = FIRE_FOR % left if left > 0 else FIRE_TAKES % burns if burns != "" else FIRE_OUT


# Out of the fire. The host has every tap so far first, or this heat would start from too few.
func _heat() -> void:
	_tell()
	Session.ask("anvil_heat", {"id": id, "item": item})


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
	_about.text = SWAPPED % _was_of if _was_of != "" else IN_BAG
	_sound("finished", 0.5)


func _hear_answer(action: String, why: String) -> void:
	if action == "anvil_start" and why != "" and not _is_mine:
		closed.emit()
	elif action == "anvil_heat" and why == "":
		# The answer can get here before the change does, which says for sure.
		var me: Dictionary = Session.state.people[Session.me]
		board.heated(maxi(me.get("heated", {}).get(item, 0), Sharpening.taps(me, item) + Forging.A_HEAT))
	elif action == "anvil_heat":
		board.went_cold()
		_refused = why
		_refused_for = 4.0


func _process(delta: float) -> void:
	_since_told += delta
	_waited += delta
	_refused_for = maxf(_refused_for - delta, 0.0)
	if board.is_iron:
		_words.text = _refused if _refused_for > 0.0 else board.says()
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
