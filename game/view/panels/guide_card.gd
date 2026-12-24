class_name GuideCard
extends ChunkyPanel

# The first-days guide (Tutorial), in the top left under the clock: what the step's for, and a list that ticks itself off as
# things really happen. It's worked out from the land, so everyone sees the same ticks and anyone who joins late sees where the
# group's up to. Under the list is what's in the way, when something is, or else a tip if the task has one.
#
# Before the crew's list, everyone gets one of their own for the controls, ticked here as they try each. Finishing or skipping
# it is kept with them in the save. A few of the crew's tasks are ticked the same way, for whoever's done them (Tutorial's mine).
#
# Hide shrinks the card on this PC to a Show guide button in the same place, till that's pressed or the next game. The marks go
# away with it (GuideMarks). Skip guide ends it for everyone, once it's been pressed twice. When the
# last step is done while I'm here, it says so until I close it.
#
# Deliveries standing at the stop (Deliveries) use the same card, whether there's a guide or not. While the guide's showing they're one
# more task under its own. Without it, or with it put away, the card's theirs, with a task for each, till they're collected.
# Hide puts away the ones there now, and the next to come shows again.

# How wide its words go, and in a small window, where the pixels and so the words are bigger, more, up to this much of it.
const WIDTH := 300.0
const MOST_ACROSS := 0.4
const LEAST := WIDTH + ROOM * 2.0
const GAP := 8.0
const ROW_GAP := 6
const ROOM := 12.0
# Working out the ticks goes through everything carried and stored, so not every frame.
const LOOKS_EVERY := 0.25
# How long Skip guide waits to be pressed again.
const SURE_SECONDS := 4.0
# A full list of controls stays up this long, so the last tick's seen. Then it asks the host, and again if it never hears.
const FULL_SECONDS := 1.2
const ASKS_AGAIN := 4.0
const SKIP := "Skip guide"
const SURE := "Skip for everyone?"
const SKIP_CONTROLS := "Skip controls"
const DONE_LINE := "Done! %s."
const DONE_MORE := "Done! %s, and %d more."
const SKIPPED_LINE := "%s skipped the first-days guide."
const SHOW_GUIDE := "Show guide"
const SHOW_DELIVERY := "Show delivery"
const ONE_HERE := "A delivery's here"
const MANY_HERE := "%d deliveries are here"
# As many as get a task of their own.
const MOST_ROWS := 3
const UNPACK := "Hold {use_facing} at a pallet to unpack it all."
const UNPACK_FOR_STAFF := UNPACK + " Put the seeds in storage and staff will plant them. They won't order more till it's empty."
const MANY_UNDER_GUIDE := "Collect the %d deliveries"

# Hide was pressed: only the button to bring it back shows, on this PC.
var is_put_away := false
# What's stopping me where I am, from GuideMarks, or "". It goes before anything else that's in the way.
var says := ""
# The pallets I could go and collect from now, or [] while I'm away or busy: see main.
var deliveries: Array = []:
	set(value):
		if value != deliveries:
			_looked_at = -INF
		deliveries = value
# The pallets that were here when Hide was pressed: {id: true}.
var _hidden := {}
# How wide it may be, when the backpack's beside it and short of room, edges and all. Never less than LEAST.
var at_most := INF:
	set(value):
		if value != at_most:
			_looked_at = 0.0
		at_most = value
var _is_finale := false
var _count := Chunky.label("", Brush.WORDS - 2, Chunky.FAINT)
var _title := KeyWords.new(WIDTH, Brush.WORDS + 1)
var _about := KeyWords.new(WIDTH, Brush.WORDS - 1)
var _list := Chunky.stack([], 4)
# The deliveries, under the guide's own tasks.
var _delivery := TaskRow.new({"words": ""})
var _help := KeyWords.new(WIDTH, Brush.WORDS - 1, PlainLook.RATINGS.okay)
var _tip := KeyWords.new(WIDTH, Brush.WORDS - 2, Chunky.FAINT)
var _buttons := HFlowContainer.new()
var _close: ChunkyButton
var _hide: ChunkyButton
var _show: ChunkyButton
var _skip_controls: ChunkyButton
var _skip: ChunkyButton
# The list showing: a step's id, or "controls".
var _listed := ""
var _looked_at := -INF
var _sure_until := -INF
# The controls I've tried in this game: {id: true}.
var _tried := {}
# How I was placing something a frame ago: see watch_placing.
var _placed := {}
# How I was a frame ago, for what I've tried: see watch.
var _was := {}
# How long the controls have all been ticked for.
var _full_for := 0.0


func _init() -> void:
	_close = ChunkyButton.new([{"words": "Close"}], func() -> void: _is_finale = false, true)
	_hide = ChunkyButton.new([{"words": "Hide"}], _put_away.bind(true))
	_show = ChunkyButton.new([{"words": SHOW_GUIDE}], _put_away.bind(false))
	_show.pad = Vector2(8.0, 4.0)
	_show.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_skip_controls = ChunkyButton.new([{"words": SKIP_CONTROLS}], func() -> void: Session.ask("controls_done"))
	_skip = ChunkyButton.new([{"words": SKIP}], _press_skip)
	_buttons.custom_minimum_size.x = WIDTH
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["h_separation", "v_separation"]:
		_buttons.add_theme_constant_override(side, 6)
	for button in [_close, _hide, _skip_controls, _skip]:
		button.pad = Vector2(8.0, 4.0)
		_buttons.add_child(button)
	super([_count, _title, _about, _list, _delivery, _help, _tip, _buttons, _show], ROOM, ROW_GAP)
	visible = false
	# Only the buttons take clicks: the rest of it never gets in the way of the land under it.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# The button to bring it back has a box of its own.
func _draw() -> void:
	if not _is_small():
		super()


# Whether there's anything to show on this land, if only the button to bring it back.
func wants(state: Dictionary) -> bool:
	return is_guiding(state) or not deliveries.is_empty()


# Whether the guide itself is going, put away or not.
func is_guiding(state: Dictionary) -> bool:
	return _is_finale or Tutorial.is_on(state)


# The deliveries I haven't put away.
func shown_deliveries() -> Array:
	return deliveries.filter(func(id): return not _hidden.has(id))


# Only the button to bring it back. With no guide, is_put_away means nothing.
func _is_small() -> bool:
	return shown_deliveries().is_empty() and not _is_finale and (is_put_away or not Tutorial.is_on(Session.state))


# Show guide, on the deliveries' own card, leaves them there under it.
func _put_away(away: bool) -> void:
	if Tutorial.is_on(Session.state):
		is_put_away = away
	_hidden.clear()
	if away:
		for id: int in deliveries:
			_hidden[id] = true
	_looked_at = -INF


# A new game: whatever was put away, finished or tried is forgotten.
func forget() -> void:
	is_put_away = false
	_hidden.clear()
	deliveries = []
	_is_finale = false
	_sure_until = -INF
	_looked_at = -INF
	_listed = ""
	_tried.clear()
	_was = {}
	_placed = {}
	_full_for = 0.0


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


# Every frame I still have the controls to do. now is how I am: {walks, turn, high, slot, picks, bag, map}. It only ever looks:
# turn is which way I keep the camera, high how much of the land fits up and down, slot what's in my hand, and picks whether a
# hotbar key's just been pressed, as pressing the one that's picked already changes nothing.
func watch(now: Dictionary, delta: float) -> void:
	if now.walks:
		_tried.walk = true
	if now.bag:
		_tried.backpack = true
	if now.map:
		_tried.map = true
	if not _was.is_empty():
		var turned := posmod(now.turn - _was.turn, Iso.TURNS)
		if turned != 0:
			_tried["right" if turned * 2 <= Iso.TURNS else "left"] = true
		if now.high != _was.high:
			_tried["out" if now.high > _was.high else "in"] = true
		if now.slot != _was.slot or now.picks:
			_tried.hotbar = true
	if _tried.has("left") and _tried.has("right"):
		_tried.turn = true
	if _tried.has("in") and _tried.has("out"):
		_tried.zoom = true
	_was = now
	if next_control() != "":
		return
	# The map covers the card, so the last tick waits for it to be back.
	if visible or is_put_away:
		_full_for += delta
	if _full_for >= FULL_SECONDS:
		_full_for = FULL_SECONDS - ASKS_AGAIN
		Session.ask("controls_done")


# Every frame, for turning something and taking it off the grid. now is what I'm placing that can: {angle, off_grid}, or {} when
# there's nothing. Turned square on again is only what a tap does. Off the grid is as it's pressed, not how it was picked up.
func watch_placing(now: Dictionary) -> void:
	if not now.is_empty() and posmod(now.angle, 90) != 0:
		_tried.turned = true
	if not now.is_empty() and not _placed.is_empty() and now.off_grid != _placed.off_grid:
		_tried.off_grid = true
	_placed = now


# The next control to try, or "". GuideMarks points the hotbar out for its one.
func next_control() -> String:
	for task: Dictionary in Tutorial.CONTROLS.tasks:
		if not _tried.has(task.id):
			return task.id
	return ""


# corner is the clock it goes under, and lowest is as far down as it can go, so it's never over what's along the bottom.
func show_state(state: Dictionary, corner: Rect2, lowest: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var top := corner.end.y + GAP
	if now - _looked_at > LOOKS_EVERY:
		_looked_at = now
		var is_small := _is_small()
		var is_guided := Tutorial.is_on(state)
		_show.visible = is_small or is_guided and is_put_away and not _is_finale
		var show_words := [{"words": SHOW_GUIDE if is_guided else SHOW_DELIVERY}]
		if _show.parts != show_words:
			_show.parts = show_words
		get_theme_stylebox("panel").set_content_margin_all(0.0 if is_small else ROOM)
		queue_redraw()
		for part: Control in [_count, _title, _about, _list, _delivery, _help, _tip, _buttons]:
			part.visible = not is_small
		if not is_small:
			_fill(state, now)
			_widen()
			_squeeze(lowest - GAP - top)
	reset_size()
	position = Vector2(corner.position.x, top).round()


func _fill(state: Dictionary, now: float) -> void:
	var ids := shown_deliveries().filter(func(id): return state.builds.has(id))
	if not _is_finale and (is_put_away or not Tutorial.is_on(state)):
		_fill_deliveries(state, ids)
		return
	_delivery.visible = not ids.is_empty()
	if _delivery.visible:
		_delivery.say(Deliveries.task(state.builds[ids[0]]) if ids.size() == 1 else MANY_UNDER_GUIDE % ids.size())
		# Lit up while the arrow's on it: see GuideMarks.
		_delivery.show_as(false, not Tutorial.is_on(state) or not Tutorial.needs_controls(state, Session.me) and Tutorial.is_waiting(state), false)
	var controls := not _is_finale and Tutorial.needs_controls(state, Session.me)
	_close.visible = _is_finale
	_hide.visible = not _is_finale
	_skip.visible = not _is_finale
	_skip_controls.visible = controls
	var skip := [{"words": SURE if now < _sure_until else SKIP}]
	if _skip.parts != skip:
		_skip.parts = skip
	var help := ""
	var tip := ""
	if _is_finale:
		_show_list("", [], [], "First days", Tutorial.FINISHED, Tutorial.FINISHED_WORDS)
	elif controls:
		_show_list("controls", Tutorial.CONTROLS.tasks, _tried.keys(), "Before you start", Tutorial.CONTROLS.title, Tutorial.CONTROLS.about)
	else:
		var step := Tutorial.step_of(state)
		var about: Dictionary = Tutorial.STEPS[step - 1]
		_show_list(about.id, about.tasks, Tutorial.ticked(state, step) + _tried.keys(), "First days: %d of %d" % [step, Tutorial.STEPS.size()], about.title, Tutorial.about_of(state, step))
		help = says if says != "" else Tutorial.help_line(state, Session.me)
		for row: TaskRow in _list.get_children():
			if row.task.has("of"):
				row.show_count(Tutorial.count_of(state, row.task))
			# With an optional one left as well, the last to have a tip.
			if row.is_next and help == "":
				tip = row.task.get("tip", tip)
	_say(_help, help)
	_say(_tip, tip)


# The card when it's only the deliveries'.
func _fill_deliveries(state: Dictionary, ids: Array) -> void:
	for part: Control in [_delivery, _close, _skip, _skip_controls]:
		part.visible = false
	_hide.visible = true
	var tasks := ids.slice(0, MOST_ROWS).map(func(id): return {"id": id, "words": Deliveries.task(state.builds[id]), "optional": true})
	var are_staffs := ids.any(func(id): return state.builds[id].get("for_staff") == true)
	_show_list("deliveries %s" % [tasks], tasks, [], "", ONE_HERE if ids.size() == 1 else MANY_HERE % ids.size(), "")
	_count.visible = false
	_say(_help, "")
	_say(_tip, UNPACK_FOR_STAFF if are_staffs else UNPACK)


# A list of tasks and what's ticked. A new list's rows are made afresh, so nothing on it flashes for being done already.
func _show_list(id: String, tasks: Array, ticks: Array, count: String, title: String, about: String) -> void:
	if _count.text != count:
		_count.text = count
	_say(_title, title)
	_say(_about, about)
	var is_new := id != _listed or tasks.size() != _list.get_child_count()
	if is_new:
		_listed = id
		for row in _list.get_children():
			_list.remove_child(row)
			row.queue_free()
		for task in tasks:
			_list.add_child(TaskRow.new(task))
	_list.visible = not tasks.is_empty()
	var is_next := true
	for row: TaskRow in _list.get_children():
		var is_done: bool = row.task.id in ticks
		row.show_as(is_done, is_next and not is_done, not is_new)
		# One that's optional is there to do, and so is the one after it.
		is_next = is_next and (is_done or row.task.get("optional", false))


func _widen() -> void:
	var across := clampf(WIDTH * Pixels.of(self) / Pixels.UNITS, WIDTH, maxf(minf(get_viewport_rect().size.x * MOST_ACROSS, at_most - ROOM * 2.0), WIDTH))
	for words: KeyWords in [_title, _about, _help, _tip]:
		words.wide = across
	_buttons.custom_minimum_size.x = across
	for row: TaskRow in _list.get_children() + [_delivery]:
		row.widen(across)


# With no room for all of it, as in a small window at the biggest size: the tip goes, then what it's about, then what's been
# done already.
func _squeeze(room: float) -> void:
	for row in _list.get_children():
		row.visible = true
	for part: Control in [_tip, _about] + _list.get_children().filter(func(row): return row.is_done):
		if get_combined_minimum_size().y <= room:
			return
		part.visible = false


static func _say(words: KeyWords, text: String) -> void:
	words.text = text
	words.keep_up()
	words.visible = text != ""


# Twice, as it's for everyone.
func _press_skip() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _sure_until:
		_sure_until = -INF
		Session.ask("guide_skip")
	else:
		_sure_until = now + SURE_SECONDS
	_looked_at = -INF


# One thing to do: a box and its words, with how many of how many for one that's counted. The next to do is bright with an orange
# box, and what's done is dim with a tick, as on the phone's Tree page. Ticked while I'm watching, it flashes.
class TaskRow extends HBoxContainer:
	const DONE := Color("8d8296")
	const FLASH_SECONDS := 0.6
	const BETWEEN := 7
	# In chunky pixels.
	const BOX := 7.0

	var task: Dictionary
	var is_done := false
	var is_next := false
	var _box := Control.new()
	var _words := KeyWords.new(WIDTH, Brush.WORDS - 1)
	var _flash := 0.0

	func _init(what: Dictionary) -> void:
		task = what
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", BETWEEN)
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.draw.connect(_draw_box)
		if not task.has("of"):
			_words.text = task.words
		add_child(_box)
		add_child(_words)
		set_process(false)

	func say(words: String) -> void:
		task.words = words
		_words.text = words

	# The box is drawn in chunky pixels, so it takes what they do now.
	func widen(across: float) -> void:
		var box := ceilf(BOX * Pixels.of(self))
		_box.custom_minimum_size.x = box
		_words.wide = across - box - BETWEEN

	func show_as(done: bool, next: bool, flashes: bool) -> void:
		if flashes and done and not is_done:
			_flash = FLASH_SECONDS
			set_process(true)
		is_done = done
		is_next = next
		_words.color = Brush.LIGHT if next or _flash > 0.0 else DONE if done else Chunky.FAINT
		_words.keep_up()
		_box.queue_redraw()

	# What's been ticked stays full, though some of it's been spent since.
	func show_count(many: int) -> void:
		_words.text = "%s %d/%d" % [task.words, task.of if is_done else many, task.of]

	func _process(delta: float) -> void:
		_flash = maxf(_flash - delta, 0.0)
		queue_redraw()
		set_process(_flash > 0.0)

	# In a few steps, like everything else here.
	func _draw() -> void:
		if _flash > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size).grow(2.0), Color(PlainLook.HIGHLIGHT, snappedf(_flash / FLASH_SECONDS, 0.25) * 0.6))

	# In the middle of the first line.
	func _draw_box() -> void:
		var brush := Brush.new(_box)
		var each := brush.each
		var at := Vector2(0.0, maxf((_words.line_high() - BOX * each) / 2.0, 0.0))
		if not is_done:
			brush.box(Rect2(at, Vector2.ONE * each * BOX), PlainLook.FIELD, PlainLook.HIGHLIGHT if is_next else PlainLook.FAINT)
			return
		for y in TreeMap.TICK.size():
			for x in TreeMap.TICK[y].length():
				if TreeMap.TICK[y][x] == "#":
					_box.draw_rect(Rect2(Brush.snapped_on(_box, at + Vector2(x, y) * each), Vector2.ONE * each), PlainLook.RATINGS.good)
