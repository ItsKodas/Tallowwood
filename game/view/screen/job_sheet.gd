class_name JobSheet
extends Control

# My character's jobs, top right: a job sheet on a clipboard, in the order it'll do them. Each job is a line: its name, and
# to the right what's happening, walking, building, or a few words for why it's waiting. The same job one after another,
# waiting for the same thing, is one line, with how many after its name. Pointing at a line shows the whole reason, and
# clicking it drops its jobs. At the bottom, everything the list still needs, each with what I have of it out of all it
# takes, green with enough and red without.

# The first of the line's jobs, by where it is on the list, and how many there are.
signal dropped(from: int, many: int)

const SHOWN := 6
const TITLE := "Your jobs (%d)"
const MORE := "and %d more"
const TAKE_DOWN := "Take down %s"
const CLEAR_SOIL := "Clear the soil"
const MOVE := "Move %s"
const CLICK := "Click to drop this job"
const CLICK_ALL := "Click to drop these %d jobs"
const MANY := " x%d"
const NEEDS := "To finish"
const ENOUGH_INK := Color("3f7d3a")
# Between one thing needed and the next, and between its picture and its words.
const NEEDS_GAP := 8.0
const NEED_GAP := 2.0
const WORDS := Brush.WORDS - 2
const BOARD := Color("6b4a35")
const BOARD_DARK := Color("3b2a22")
const SHEET := PlainLook.CREAM
const INK := PlainLook.DUSK
const FAINT_INK := Color("7d7088")
const SHORT_INK := Color("b8452f")
const CLIP := PlainLook.FAINT
const CLIP_DARK := Color("7d7088")
# The board round the sheet, the room inside the sheet, and the clip at the top.
const EDGE := 5.0
const PAD := 6.0
const CLIP_SIZE := Vector2(30.0, 9.0)
# Between a job's name and the words about it.
const BETWEEN := 10.0
# Below the music button, top right.
const BELOW := 40.0

var _title := ""
var _top_line := ""
var _lines: Array[Dictionary] = []
var _more := ""
# {item, text, is_short} for each thing the list needs.
var _needs: Array = []
# Pointed at, or -1.
var _pointed := -1
# The screen's scale the sheet was last fitted at.
var _scale := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_RIGHT)


# What the sheet says. doing is {serial: words} for the job my character's on, as "walking" or "building".
func show_jobs(jobs: Jobs, state: Dictionary, top_line: String, doing := {}, has := Callable()) -> void:
	var lines: Array[Dictionary] = []
	var i := 0
	while i < jobs.list.size() and lines.size() < SHOWN:
		var line := _line_of(jobs.list[i], state, doing)
		line.from = i
		i += 1
		while i < jobs.list.size() and _line_of(jobs.list[i], state, doing) == _line_of(jobs.list[line.from], state, doing):
			line.count += 1
			i += 1
		lines.append(line)
	var title := TITLE % jobs.list.size()
	var more := MORE % (jobs.list.size() - i) if i < jobs.list.size() else ""
	var needs := _needs_of(jobs, state, has)
	if lines == _lines and title == _title and top_line == _top_line and more == _more and needs == _needs and _scale == Brush.screen_scale():
		return
	_needs = needs
	_lines = lines
	_title = title
	_top_line = top_line
	_more = more
	_fit()
	queue_redraw()


# All the list's jobs take, in the order they need it, beside what I have.
static func _needs_of(jobs: Jobs, state: Dictionary, has: Callable) -> Array:
	if not has.is_valid():
		return []
	var totals := {}
	for job in jobs.list:
		var cost := Jobs.cost_of(state, job)
		for item: String in cost:
			totals[item] = totals.get(item, 0) + cost[item]
	var out := []
	for item: String in totals:
		var got: int = has.call(item)
		out.append({"item": item, "text": "%d/%d" % [got, totals[item]], "is_short": got < totals[item]})
	return out


func needs() -> Array:
	return _needs


# A job's line on its own: lines that come out the same, one after another, stack.
static func _line_of(job: Dictionary, state: Dictionary, doing: Dictionary) -> Dictionary:
	var words: String = doing.get(job.serial, "") if job.why == "" else Jobs.short_words(job.why)
	return {"name": name_of(state, job), "words": words, "why": job.why, "count": 1, "from": 0}


func title() -> String:
	return _title


func top_line() -> String:
	return _top_line


func more() -> String:
	return _more


func lines() -> Array[Dictionary]:
	return _lines


func covers(pointer: Vector2) -> bool:
	return is_visible_in_tree() and get_global_rect().has_point(pointer)


# Whether every line fits across the sheet, as it's drawn.
func words_fit() -> bool:
	var room := _room()
	for line in _lines:
		if Brush.words_size(_name_shown(line), -1.0, WORDS).x + BETWEEN + Brush.words_size(_words_shown(line), -1.0, WORDS).x > room:
			return false
	if _needs.any(func(need): return _need_size(need).x > room):
		return false
	return [_title, _top_line, _more, NEEDS].all(func(text): return Brush.words_size(text, -1.0, WORDS).x <= room)


# A small picture as tall as a line of words, then the words.
func _need_size(need: Dictionary) -> Vector2:
	var line := _line_height()
	return Vector2(line + NEED_GAP + Brush.words_size(need.text, -1.0, WORDS).x, line)


# The needs in rows across the sheet, as lists of their places in _needs.
func _need_rows() -> Array:
	var rows := []
	var wide := INF
	for i in _needs.size():
		var each := _need_size(_needs[i]).x
		if rows.is_empty() or wide + NEEDS_GAP + each > _room():
			rows.append([])
			wide = -NEEDS_GAP
		rows[-1].append(i)
		wide += NEEDS_GAP + each
	return rows


# How tall the needs are at the bottom: a line for the words, and one for each row.
func _needs_height() -> float:
	return 0.0 if _needs.is_empty() else _line_height() * (1 + _need_rows().size()) + 4.0


func _room() -> float:
	return size.x - (EDGE + PAD) * 2.0


# Some goods have long names, so the words are cut to fit their column. Pointing at the line shows them all.
func _words_shown(line: Dictionary) -> String:
	return Brush.trimmed(line.words, words_width(), WORDS)


# The name has whatever the words leave. How many is never cut.
func _name_shown(line: Dictionary) -> String:
	var words := Brush.words_size(_words_shown(line), -1.0, WORDS).x
	var many: String = MANY % line.count if line.count > 1 else ""
	var room := _room() - (words + BETWEEN if words > 0.0 else 0.0) - Brush.words_size(many, -1.0, WORDS).x
	return Brush.trimmed(line.name, room, WORDS) + many


# What a job's called on the sheet.
static func name_of(state: Dictionary, job: Dictionary) -> String:
	var place: Dictionary = job.place
	match job.kind:
		Jobs.PIECE:
			var plan: Dictionary = state.get("plans", {}).get(place.at, {})
			return Things.PIECES[plan.what].name if not plan.is_empty() else "Plan"
		Jobs.TAKE_PIECE:
			return TAKE_DOWN % Things.PIECES[place.what].name
		Jobs.TAKE_DOWN:
			return TAKE_DOWN % _build_name(state, job)
		Jobs.CLEAR_SOIL:
			return CLEAR_SOIL
		Jobs.SHIFT:
			# What the host named it as it was planned, by Shifts.name_of: its things never change what they are, and this
			# never looks for one that's just gone.
			return MOVE % state.get("moves", {}).get(place.move, {}).get("of", "")
	return _build_name(state, job)


# A job only knows a stockpile as one, as what goes in it can change, so what it's for now comes from the land.
static func _build_name(state: Dictionary, job: Dictionary) -> String:
	var what: String = job.place.what
	if Things.is_stockpile(what):
		var id := Jobs.id_of(state, job)
		var place: Dictionary = state.get("wanted" if job.kind == Jobs.WANT else "builds", {}).get(id, {})
		what = place.get("what", what)
	return Things.BUILDS[what].name


# The line for a job on the sheet, by where it is on the list, or -1.
func line_at(point: Vector2) -> int:
	for i in _lines.size():
		if line_rect(i).has_point(point):
			return i
	return -1


# Where a job's two lines are on the sheet.
func line_rect(index: int) -> Rect2:
	var line := _line_height()
	return Rect2(EDGE, _first_job_top() + line * index, size.x - EDGE * 2.0, line)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var now := line_at(event.position)
		if now != _pointed:
			_pointed = now
			queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var index := line_at(event.position)
		if index >= 0:
			accept_event()
			dropped.emit(_lines[index].from, _lines[index].count)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _pointed != -1:
		_pointed = -1
		queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	var index := line_at(at)
	if index < 0:
		return ""
	var why: String = _lines[index].why
	var click := CLICK if _lines[index].count == 1 else CLICK_ALL % _lines[index].count
	return click if why == "" else "%s\n%s" % [why, click]


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


# As wide as the longest name a job can have beside the longest of the usual words, so it never changes as jobs come and
# go. Measured each time, as the words come out a little different at each size of screen.
static func width() -> float:
	var most := 0.0
	for kind in Things.BUILDS.values() + Things.PIECES.values():
		most = maxf(most, Brush.words_size(TAKE_DOWN % kind.name, -1.0, WORDS).x)
	most += BETWEEN + words_width()
	for text in [TITLE % 999, MORE % 999, Jobs.COUNTDOWN % 30, Jobs.STOPPED]:
		most = maxf(most, Brush.words_size(text, -1.0, WORDS).x)
	return ceilf(most + (EDGE + PAD) * 2.0 + 2.0)


# Room for the words about a job: the longest of the usual ones. Anything longer is cut.
static func words_width() -> float:
	var most := 0.0
	for text in Jobs._SHORT.values() + [Jobs.WALKING, Jobs.BUILDING]:
		most = maxf(most, Brush.words_size(text, -1.0, WORDS).x)
	return most


func _line_height() -> float:
	return Brush.words_size("Ag", -1.0, WORDS).y


func _first_job_top() -> float:
	return EDGE + CLIP_SIZE.y * 0.5 + PAD + _line_height() * (2.0 if _top_line != "" else 1.0) + 3.0


func _fit() -> void:
	_scale = Brush.screen_scale()
	var line := _line_height()
	var tall := _first_job_top() + line * _lines.size() + (line if _more != "" else 0.0) + _needs_height() + PAD + EDGE
	var wide := width()
	offset_right = -Hud.MARGIN
	offset_left = -Hud.MARGIN - wide
	offset_top = Hud.MARGIN + BELOW
	offset_bottom = offset_top + roundf(tall)


func _draw() -> void:
	var line := _line_height()
	var top := CLIP_SIZE.y * 0.5
	draw_rect(Rect2(0.0, top, size.x, size.y - top), BOARD_DARK)
	draw_rect(Rect2(1.0, top + 1.0, size.x - 2.0, size.y - top - 2.0), BOARD)
	var paper := Rect2(EDGE, top + EDGE, size.x - EDGE * 2.0, size.y - top - EDGE * 2.0)
	draw_rect(paper, SHEET)
	var clip := Rect2(roundf((size.x - CLIP_SIZE.x) / 2.0), 0.0, CLIP_SIZE.x, CLIP_SIZE.y + EDGE)
	draw_rect(clip, CLIP_DARK)
	draw_rect(clip.grow(-1.0), CLIP)
	var x := EDGE + PAD
	var y := top + EDGE + PAD
	Brush.write(self, _title, Vector2(x, y + Brush.line_up(WORDS)), INK, WORDS)
	y += line
	if _top_line != "":
		Brush.write(self, _top_line, Vector2(x, y + Brush.line_up(WORDS)), SHORT_INK, WORDS)
		y += line
	draw_rect(Rect2(x, y + 1.0, paper.size.x - PAD * 2.0, 1.0), CLIP)
	for i in _lines.size():
		var rect := line_rect(i)
		if i == _pointed:
			draw_rect(rect.grow_individual(0.0, 0.0, 0.0, -1.0), Color(CLIP, 0.5))
		Brush.write(self, _name_shown(_lines[i]), Vector2(x, rect.position.y + Brush.line_up(WORDS)), INK, WORDS)
		if _lines[i].words != "":
			var color := SHORT_INK if _lines[i].why != "" else FAINT_INK
			var words := _words_shown(_lines[i])
			var right := size.x - EDGE - PAD - Brush.words_size(words, -1.0, WORDS).x
			Brush.write(self, words, Vector2(right, rect.position.y + Brush.line_up(WORDS)), color, WORDS)
	var below := _first_job_top() + line * _lines.size()
	if _more != "":
		Brush.write(self, _more, Vector2(x, below + Brush.line_up(WORDS)), FAINT_INK, WORDS)
		below += line
	if _needs.is_empty():
		return
	draw_rect(Rect2(x, below + 2.0, paper.size.x - PAD * 2.0, 1.0), CLIP)
	below += 4.0
	Brush.write(self, NEEDS, Vector2(x, below + Brush.line_up(WORDS)), FAINT_INK, WORDS)
	for row: Array in _need_rows():
		below += line
		var along := x
		for i: int in row:
			var need: Dictionary = _needs[i]
			var icon := Icons.texture(need.item)
			draw_texture_rect(icon, Rect2(Brush.snapped_on(self, Vector2(along, below)), Vector2.ONE * line), false)
			Brush.write(self, need.text, Vector2(along + line + NEED_GAP, below + Brush.line_up(WORDS)), SHORT_INK if need.is_short else ENOUGH_INK, WORDS)
			along += _need_size(need).x + NEEDS_GAP
