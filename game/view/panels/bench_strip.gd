class_name BenchStrip
extends ChunkyPanel

# Working at a bench by hand, in a strip along the bottom of the screen like the anvil's. What's queued there stays queued however this closes. The
# host counts my strokes (Benchwork), and this tells it how many there've been a few times a second. After a while without one, my place at the bench
# is anyone's, and my next stroke takes it back.

signal closed
# I want to add more to the queue.
signal wants_more

const WIDE := ScrapStrip.WIDE
const HIGH := ScrapStrip.HIGH
const LEFT_WIDE := ScrapStrip.LEFT_WIDE
const TELLS_EVERY := 0.2
const ASKS_EVERY := 0.6
const SAYS_FOR := 3.0
# It stays this long after the last one's made, so it doesn't flash past.
const LINGERS := 2.5
const ALL_DONE := "All done"
const HOLD := "Or just hold the button down, for a slower go"
const FULL := "Nowhere to put any more. Take some, or build storage nearby"
const WITH_ME := "%s with you"
const THEN := "Then %s"

var id: int
var board := BenchBoard.new()
var _play: Callable
var _name := Chunky.label("")
var _left := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _then := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _words := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1)
var _with := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _how := Chunky.label("", Brush.WORDS - 1, PlainLook.HIGHLIGHT)
var _pace := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _icon := TextureRect.new()
var _got := Chunky.label("", Brush.WORDS)
var _take: ChunkyButton
# {item: how many have been made here since this opened}, whoever by.
var _made := {}
# Which hold on the bench the host has me on, or 0, and board.strokes as I asked for it. _told is how many since it knows of.
var _go := 0
var _from := 0
var _told := 0
var _since_told := 0.0
var _since_asked := 99.0
# Why I can't, for a moment.
var _refused := ""
var _refused_for := 0.0
var _empty_for := 0.0


func _init(build_id: int, play := Callable()) -> void:
	id = build_id
	_play = play
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var left := Chunky.stack([_name, _left, _then, _words, _with], 6)
	left.custom_minimum_size.x = LEFT_WIDE
	board.custom_minimum_size = ScrapStrip.BOARD_SIZE
	board.heard.connect(_sound)
	board.stroked.connect(_on_stroke)
	_how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_take = ChunkyButton.new([{"words": "Take"}], func(): Session.ask("collect", {"id": id}), true)
	_take.visible = false
	var more := ChunkyButton.new([{"words": "Queue more"}], func(): wants_more.emit())
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([Chunky.row([_icon, _got], 6), _take, more, done], 6)
	super([Chunky.row([left, Chunky.stack([Chunky.row([_how, _pace], 8), board], 5), right], 14)], 12.0)
	custom_minimum_size.y = HIGH


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	refresh()
	# So it goes on from here, not in from nothing.
	board.shown = board.left
	_take_hold(0)


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)


# Main calls this as it closes, however that comes about.
func put_away() -> void:
	_tell()
	Session.ask("hands_off")


# Which of Messages.WORK my character's at, or "".
func doing() -> String:
	return Benches.looks_like(board.motion) if board.is_busy() and _go != 0 else ""


# How long each swing takes, going this fast.
func pace() -> float:
	return Benches.swing_seconds(board.motion, board.speed)


# Asks for a place at the bench. ahead is how many strokes of mine it's missed already.
func _take_hold(ahead: int) -> void:
	if _since_asked < ASKS_EVERY:
		return
	_since_asked = 0.0
	_from = board.strokes - ahead
	Session.ask("bench_start", {"id": id})


func _on_stroke() -> void:
	if _go == 0:
		_take_hold(1)


func _tell() -> void:
	if _go == 0 or board.strokes - _from <= _told:
		return
	_told = board.strokes - _from
	_since_told = 0.0
	Session.ask("bench_work", {"id": id, "go": _go, "strokes": _told})


# Main calls this on changes anywhere.
func refresh() -> void:
	var state := Session.state
	if not state.get("people", {}).has(Session.me) or not state.builds.has(id):
		return
	var me: Dictionary = state.people[Session.me]
	if me.get("asleep", false) or not me.get("seat", {}).is_empty() or Rescue.is_out(me):
		closed.emit()
		return
	var on: Dictionary = state.get("hands_on", {}).get(Session.me, {})
	var go: int = on.get("go", 0) if on.get("id", 0) == id and on.get("piece", 0) == Benches.PIECE else 0
	if go != _go:
		_go = go
		_told = 0
	_show(state)


func _show(state: Dictionary) -> void:
	var work: Dictionary = state.work.get(id, {})
	var jobs: Array = work.get("jobs", [])
	var ready: Dictionary = work.get("ready", {})
	_take.visible = not ready.is_empty()
	if _take.visible:
		var words := [{"words": "Take %d" % Making.total(ready)}]
		if _take.parts != words:
			_take.parts = words
	board.is_on = Making.has_work(state, id) and (_go != 0 or _refused_for <= 0.0)
	if jobs.is_empty():
		board.left = 0.0
		_left.text = ""
		_then.text = ""
		_words.text = ALL_DONE
		_with.text = ""
		_how.text = ""
		return
	var item: String = jobs[0].item
	board.show_work(item, jobs[0].many - Making.share(work))
	_name.text = Things.ITEMS[item].name
	_left.text = "%d to come" % (jobs[0].many * Things.RECIPES[item].gives)
	_then.text = THEN % Things.some(jobs[1].item, jobs[1].many * Things.RECIPES[jobs[1].item].gives) if jobs.size() > 1 else ""
	_how.text = board.how()
	_show_got(item)
	var others := Benches.working_at(state, id).filter(func(name): return name != Session.me)
	if work.get("staff", "") != "":
		others.append(work.staff)
	_with.text = "" if others.is_empty() else WITH_ME % Benches.taken_by(others).trim_suffix(".") if _go != 0 else Benches.taken_by(others)
	if _refused_for <= 0.0:
		_words.text = FULL if Making.is_full(state, id) else HOLD


func _show_got(item: String) -> void:
	var picture := Icons.texture(item)
	if _icon.texture != picture:
		_icon.texture = picture
		_icon.custom_minimum_size = picture.get_size() * 2.0
	_got.text = str(_made.get(item, 0))


# Main tells me something's been made at a bench.
func made(change: Dictionary) -> void:
	if change.who is int and change.who == id:
		_made[change.item] = _made.get(change.item, 0) + change.many
		_show_got(change.item)


func _hear_answer(action: String, why: String) -> void:
	if action == "bench_start" and why != "" and _go == 0:
		_refused = why
		_refused_for = SAYS_FOR
		_words.text = why


func _process(delta: float) -> void:
	_since_told += delta
	_since_asked += delta
	_refused_for = maxf(_refused_for - delta, 0.0)
	if not Session.state.get("people", {}).has(Session.me) or not Session.state.get("builds", {}).has(id):
		return
	board.top = Benches.top_for(Session.state, Session.me)
	_pace.text = board.pace_words()
	_show(Session.state)
	if _since_told >= TELLS_EVERY:
		_tell()
	var has_any: bool = not Session.state.work.get(id, {}).get("jobs", []).is_empty()
	_empty_for = 0.0 if has_any else _empty_for + delta
	if _empty_for > LINGERS and not _take.visible:
		closed.emit()


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
