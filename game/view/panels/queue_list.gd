class_name QueueList
extends VBoxContainer

# To work at this bench by hand.
signal goes_to_work(bench: int)

# %s is where, as the heading has it.
const WORK := "Work %s"

# What's being made, and under it what's next, two to a line. Any of it can go sooner, or be called off.
# A bench only gets on with it while somebody's there, so there's a button to go and do it. Anything that's made and has nowhere to go is taken away with the button beside the heading, which always has room for it.

const WIDTH := 236.0
const ACROSS := 2
# In chunky pixels: a button, and the picture of what it is.
const BUTTON := 12.0
const PICTURE := 13.0
const MOST_DIGITS := "300"
const HEADING_GAP := 8
const NO_ROOM := "Made, but there's no room in the storage it uses"

# The workbench, or 0 for what I'm making by hand.
var bench := 0

var _none := Chunky.label("Nothing yet", Brush.WORDS - 1, Chunky.FAINT)
var _first := Chunky.stack([], 2)
var _rows := GridContainer.new()
# Every job's own row, in order.
var _jobs: Array[Control] = []
var _heading: HBoxContainer
var _shown := []
var _bar: WorkBar = null
var _title: PixelLabel
var _take: ChunkyButton
var _work_button: ChunkyButton
# What it's headed. A bench's changes with the bench beside.
var title := "":
	set(value):
		title = value
		if _title != null and _title.text != value:
			_title.text = value
			_work_button.parts = [{"words": WORK % value.to_lower()}]


func _init(heading: String) -> void:
	add_theme_constant_override("separation", 4)
	_rows.columns = ACROSS
	_rows.add_theme_constant_override("h_separation", 4)
	_rows.add_theme_constant_override("v_separation", 2)
	custom_minimum_size.x = WIDTH
	_take = ChunkyButton.new([{"words": "Take"}], func(): Session.ask("collect", {"id": bench}), true)
	_take.pad = Vector2(8.0, 4.0)
	_take.visible = false
	_title = Chunky.label(heading)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title = heading
	# It says which bench, so the title goes while it's here, and nothing under it moves.
	_work_button = ChunkyButton.new([{"words": WORK % heading.to_lower()}], func(): goes_to_work.emit(bench), true)
	_work_button.pad = _take.pad
	_work_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_work_button.tooltip_text = "It only gets done while somebody's there. Working at it is much quicker than standing by"
	_work_button.visible = false
	_heading = Chunky.row([_title, _work_button, _take], HEADING_GAP)
	for part in [_heading, Chunky.stack([_none, _first, _rows], 4)]:
		add_child(part)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# As wide as full rows beside each other, so nothing moves when there are.
func _fit() -> void:
	var each := Pixels.of(self)
	var row := (PICTURE + BUTTON * 2.0) * each + Brush.words_size(MOST_DIGITS, -1.0, Brush.WORDS - 1).x + 5.0
	custom_minimum_size.x = ceilf(maxf(WIDTH, row * ACROSS + 4.0 * (ACROSS - 1)))
	_heading.custom_minimum_size.y = heading_high()


# As tall with nothing to take, so what's under it stays put.
func heading_high() -> float:
	return _take.get_combined_minimum_size().y


# About how tall it is with this many jobs in it.
func high_with(jobs: int) -> float:
	var rows := 1 + ceili((jobs - 1) / float(ACROSS))
	return heading_high() + 4.0 + maxf(BUTTON, PICTURE) * Pixels.of(self) * rows + WorkBar.HIGH + 5.0


func _process(_delta: float) -> void:
	var work := _work()
	if _bar != null and not work.is_empty():
		_bar.share = Making.share(work)


func take_button() -> ChunkyButton:
	return _take


func work_button() -> ChunkyButton:
	return _work_button


func _work() -> Dictionary:
	return Session.state.work.get(Session.me if bench == 0 else bench, {}) if Session.is_in() else {}


func refresh() -> void:
	var work := _work()
	var ready: Dictionary = work.get("ready", {})
	_take.visible = not ready.is_empty() and bench != 0
	if _take.visible:
		_show_take(ready)
	var jobs: Array = work.get("jobs", [])
	_work_button.visible = bench != 0 and not jobs.is_empty()
	_title.visible = not _work_button.visible
	_work_button.disabled = bench == 0 or not Making.has_work(Session.state, bench)
	var now := jobs.map(func(job): return [job.item, job.many, job.by])
	_none.visible = jobs.is_empty() and ready.is_empty()
	if now == _shown:
		return
	# Only the number's different most of the time, and a button mustn't go away while it's being pressed.
	var is_same := now.map(func(job): return job[0]) == _shown.map(func(job): return job[0])
	_shown = now
	if not is_same:
		for row in _jobs:
			row.get_parent().remove_child(row)
			row.queue_free()
		_jobs.clear()
		_bar = null
		for i in jobs.size():
			_jobs.append(_row(i, jobs[i].item))
			(_first if i == 0 else _rows).add_child(_jobs[i])
	for i in jobs.size():
		var words: PixelLabel = _jobs[i].get_meta("words")
		var many: int = jobs[i].many * Things.RECIPES[jobs[i].item].gives
		# There's only room for the number beside the rest, and the picture says what they are.
		words.text = Things.some(jobs[i].item, many) if i == 0 else str(many)
		words.tooltip_text = "%s, for %s" % [Things.some(jobs[i].item, many), jobs[i].by]


# What there is to take, or only how many when that won't fit beside the heading. Resting on it says the rest.
func _show_take(ready: Dictionary) -> void:
	var all: Array = ready.keys().map(func(item): return Things.some(item, ready[item]))
	var words: String = "Take %s" % all[0]
	var room := custom_minimum_size.x - _title.get_combined_minimum_size().x - HEADING_GAP - _take.pad.x * 2.0
	if all.size() > 1 or Brush.words_size(words).x > room:
		words = "Take %d" % Making.total(ready)
	if _take.parts != [{"words": words}]:
		_take.parts = [{"words": words}]
	_take.tooltip_text = "%s\n%s" % ["\n".join(all), NO_ROOM]


func _row(at: int, item: String) -> Control:
	var icon := ChunkyLine.new([{"icon": item}])
	var words := Chunky.label("", Brush.WORDS - 1)
	words.can_trim = at == 0
	words.mouse_filter = Control.MOUSE_FILTER_STOP
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sooner := IconButton.new("up", BUTTON)
	sooner.tooltip_text = "Make these sooner"
	sooner.visible = at > 0
	sooner.pressed.connect(func(): Session.ask("make_sooner", {"id": bench, "at": at, "item": item}))
	var cancel := IconButton.new("cross", BUTTON)
	cancel.tooltip_text = "Cancel. You get back what isn't made yet"
	cancel.pressed.connect(func(): Session.ask("stop_making", {"id": bench, "at": at, "item": item}))
	for part in [icon, words]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := Chunky.row([icon, words, sooner, cancel], 4 if at == 0 else 1)
	var out: Control = row
	if at == 0:
		_bar = WorkBar.new()
		out = Chunky.stack([row, _bar], 1)
	else:
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size.x = (WIDTH - 4.0 * (ACROSS - 1)) / ACROSS
	out.set_meta("words", words)
	return out
