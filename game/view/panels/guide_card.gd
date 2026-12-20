class_name GuideCard
extends ChunkyPanel

# The first-days guide (Tutorial), in the top left under the clock: which step it's on, what to do, and how far along it is.
# It's worked out from the land, so everyone sees the same step and anyone who joins late sees where the group's up to. Hide
# puts it away on this PC until the next game. Skip guide ends it for everyone, once it's been pressed twice. When the last step
# is done while I'm here, it says so until I close it.

const WIDTH := 300.0
const GAP := 8.0
# Working out the progress goes through everything carried and stored, so not every frame.
const LOOKS_EVERY := 0.25
# How long Skip guide waits to be pressed again.
const SURE_SECONDS := 4.0
const SKIP := "Skip guide"
const SURE := "Skip for everyone?"
const DONE_LINE := "Done! %s."
const DONE_MORE := "Done! %s, and %d more."
const SKIPPED_LINE := "%s skipped the first-days guide."

# Hide was pressed: put away on this PC until the next game.
var is_put_away := false
var _is_finale := false
var _count := Chunky.label("", Brush.WORDS - 2, Chunky.FAINT)
var _title := Chunky.paragraph("", WIDTH, Brush.WORDS + 1)
var _how := Chunky.paragraph("", WIDTH, Brush.WORDS - 1)
var _progress := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
var _garden := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
var _close: ChunkyButton
var _hide: ChunkyButton
var _skip: ChunkyButton
var _looked_at := -INF
var _sure_until := -INF


func _init() -> void:
	_close = ChunkyButton.new([{"words": "Close"}], func() -> void: _is_finale = false, true)
	_hide = ChunkyButton.new([{"words": "Hide"}], func() -> void: is_put_away = true)
	_skip = ChunkyButton.new([{"words": SKIP}], _press_skip)
	super([_count, _title, _how, _progress, _garden, Chunky.row([_close, _hide, _skip], 8)], 12.0, 6)
	visible = false
	# Only the buttons take clicks: the rest of it never gets in the way of the land under it.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Whether there's anything to show on this land.
func wants(state: Dictionary) -> bool:
	return _is_finale or Tutorial.is_on(state) and not is_put_away


# A new game: whatever was put away or finished is forgotten.
func forget() -> void:
	is_put_away = false
	_is_finale = false
	_sure_until = -INF
	_looked_at = -INF


# A "tutorial" change, as it comes. Gives a news line to say, or "".
func heard(change: Dictionary) -> String:
	_looked_at = -INF
	if change.get("skipped", false):
		_is_finale = false
		return SKIPPED_LINE % change.get("by", "Someone")
	if change.get("done", false):
		_is_finale = true
	# Several at once, by someone who ran ahead, are one line.
	var given = change.get("passed", [])
	var passed: Array = (given if given is Array else []).filter(func(one): return one is int and one >= 1 and one <= Tutorial.STEPS.size())
	if passed.is_empty():
		return ""
	var last: String = Tutorial.STEPS[passed[-1] - 1].title
	return DONE_LINE % last if passed.size() == 1 else DONE_MORE % [last, passed.size() - 1]


func show_state(state: Dictionary, corner: Rect2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _looked_at > LOOKS_EVERY:
		_looked_at = now
		_fill(state, now)
	reset_size()
	position = Vector2(corner.position.x, corner.end.y + GAP).round()


func _fill(state: Dictionary, now: float) -> void:
	_close.visible = _is_finale
	_hide.visible = not _is_finale
	_skip.visible = not _is_finale
	_skip.parts = [{"words": SURE if now < _sure_until else SKIP}]
	if _is_finale:
		_put(_count, "First days")
		_put(_title, Tutorial.FINISHED)
		_put(_how, Tutorial.FINISHED_WORDS)
		_put(_progress, "")
		_put(_garden, "")
		return
	var step := Tutorial.step_of(state)
	var about: Dictionary = Tutorial.STEPS[step - 1]
	_put(_count, "First days: step %d of %d" % [step, Tutorial.STEPS.size()])
	_put(_title, about.title)
	_put(_how, with_keys(about.how))
	_put(_progress, with_keys(Tutorial.progress(state, step)))
	_put(_garden, "\n".join(Tutorial.garden_lines(state, step)))


# Only when it's changed, so the card isn't laid out again for nothing. Empty lines take no room.
static func _put(label: PixelLabel, text: String) -> void:
	if label.text != text:
		label.text = text
	label.visible = text != ""


# Words with {action} for each key, as I have them now.
static func with_keys(words: String) -> String:
	for action in Keys.ACTIONS:
		words = words.replace("{%s}" % action["id"], Keys.cap(action["id"]))
	return words


# Twice, as it's for everyone.
func _press_skip() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _sure_until:
		_sure_until = -INF
		Session.ask("guide_skip")
	else:
		_sure_until = now + SURE_SECONDS
	_looked_at = -INF
