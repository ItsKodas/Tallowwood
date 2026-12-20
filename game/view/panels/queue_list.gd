class_name QueueList
extends VBoxContainer

# What's being made, and under it what's next, as many to a line as across says. Any of it can go sooner, or be called off.
# Anything that's made and has nowhere to go is under it, to take away.

const WIDTH := 236.0
# In chunky pixels: a button, and the picture of what it is.
const BUTTON := 12.0
const PICTURE := 13.0
const MOST_DIGITS := "300"
const NO_ROOM := "Made, but there's no room in the storage it uses"
const OUT_OF_OVEN := "Take it out before it burns"

# The workbench, or 0 for what I'm making by hand.
var bench := 0
# Room for this many jobs is kept, so whatever's under it never moves as more are added.
var keeps_room_for := 0
var across := 2:
	set(value):
		across = value
		_rows.columns = value

var _none := Chunky.label("Nothing yet", Brush.WORDS - 1, Chunky.FAINT)
var _first := Chunky.stack([], 2)
var _rows := GridContainer.new()
# Every job's own row, in order.
var _jobs: Array[Control] = []
var _ready_words := Chunky.paragraph("", WIDTH - 80.0, Brush.WORDS - 1)
var _ready_row: Control
var _room: VBoxContainer
var _shown := []
var _bar: WorkBar = null
var _title: PixelLabel
var _take: ChunkyButton
# What it's headed. A bench's changes with the bench beside.
var title := "":
	set(value):
		title = value
		if _title != null and _title.text != value:
			_title.text = value


func _init(heading: String) -> void:
	add_theme_constant_override("separation", 4)
	_rows.columns = across
	_rows.add_theme_constant_override("h_separation", 4)
	_rows.add_theme_constant_override("v_separation", 2)
	custom_minimum_size.x = WIDTH
	_ready_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ready_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_take = ChunkyButton.new([{"words": "Take"}], func(): Session.ask("collect", {"id": bench}), true)
	_take.tooltip_text = NO_ROOM
	_ready_row = Chunky.row([_ready_words, _take], 8)
	_room = Chunky.stack([_none, _first, _rows], 4)
	_title = Chunky.label(heading)
	title = heading
	for part in [_title, _room, _ready_row]:
		add_child(part)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# As wide as full rows beside each other, so nothing moves when there are, and as high as keeps_room_for says.
func _fit() -> void:
	var each := Pixels.of(self)
	var row := (PICTURE + BUTTON * 2.0) * each + Brush.words_size(MOST_DIGITS, -1.0, Brush.WORDS - 1).x + 5.0
	custom_minimum_size.x = ceilf(maxf(WIDTH, row * across + 4.0 * (across - 1)))
	if keeps_room_for > 0:
		_room.custom_minimum_size.y = maxf(BUTTON, PICTURE) * each * (1 + ceili((keeps_room_for - 1) / float(across))) + WorkBar.HIGH + 5.0


func _process(_delta: float) -> void:
	var work := _work()
	if _bar != null and not work.is_empty():
		_bar.share = Making.share(work)


func _work() -> Dictionary:
	return Session.state.work.get(Session.me if bench == 0 else bench, {}) if Session.is_in() else {}


func refresh() -> void:
	var work := _work()
	var ready: Dictionary = work.get("ready", {})
	_ready_row.visible = not ready.is_empty() and bench != 0
	_take.tooltip_text = OUT_OF_OVEN if Making.keeps_in(Session.state, bench) else NO_ROOM
	_ready_words.text = "\n".join(ready.keys().map(func(item): return Things.some(item, ready[item])))
	var jobs: Array = work.get("jobs", [])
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
		row.custom_minimum_size.x = (WIDTH - 4.0 * (across - 1)) / across
	out.set_meta("words", words)
	return out
