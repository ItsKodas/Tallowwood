class_name PrepStrip
extends ChunkyPanel

# Making food by hand at a prep table, in a strip along the bottom of the screen so the counter and the road stay in view.
# Pick a dish on the left and make it on the board: chop each food, put each serving together, stack them up. The host puts it in the fridge, and while
# there's enough the same dish starts again. Staff at the table wait out a bar instead (see Kitchen).

signal closed

const HIGH := 190.0
const WIDE := 1100.0
const LIST_WIDE := 250.0
const BOARD_SIZE := Vector2(420.0, 112.0)
const FRIDGE_DOTS := 4.0
# How often a long gesture makes its sound.
const RUSTLE_EVERY := 0.22

var id: int
var steps: PrepSteps = null
var board := PrepBoard.new()
var _play: Callable
# The host's lot this board is for. 0 while the host hasn't started it yet.
var _lot := 0
var _sent_done := false
var _buttons := {}
var _counts := {}
var _titles: Array[PixelLabel] = []
var _words := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _plates := Chunky.label("", Brush.WORDS - 2, Chunky.FAINT)
var _stop := ChunkyButton.new([{"words": "Stop"}], stop)
var _rustled := 0.0
var _is_refreshing := false
var _is_settling := false


func _init(build_id: int, play := Callable()) -> void:
	id = build_id
	_play = play
	var list := Chunky.stack([Chunky.label("What shall we make?")], 4)
	for dish in Dishes.ALL:
		var recipe: Dictionary = Dishes.RECIPES[dish]
		var button := ChunkyButton.new([{"icon": dish}, {"words": "%s  x%d" % [_first_big(Things.ITEMS[dish].one), recipe.gives]}], pick.bind(dish))
		button.tooltip_text = "Takes %s. $%d each." % [_takes(recipe.takes), Dishes.price(dish)]
		button.size_flags_horizontal = Control.SIZE_FILL
		_buttons[dish] = button
		list.add_child(button)
	list.custom_minimum_size.x = LIST_WIDE
	var titles := Chunky.row([], 16)
	for words in ["1 Chop", "2 Put together", "3 Stack"]:
		var title := Chunky.label(words, Brush.WORDS - 1, Chunky.FAINT)
		_titles.append(title)
		titles.add_child(title)
	board.custom_minimum_size = BOARD_SIZE
	board.happened.connect(_heard)
	board.maker = Session.me
	var middle := Chunky.stack([titles, board, _words], 6)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fridge := TextureRect.new()
	fridge.texture = PrepPictures.texture("fridge")
	fridge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fridge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fridge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fridge.custom_minimum_size = fridge.texture.get_size() * FRIDGE_DOTS
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([fridge, _plates, _stop, done], 6)
	super([Chunky.row([list, middle, right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	_count()
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)
	# Closing the strip frees the table, even between lots, when the host's already started the next.
	if steps != null or _is_at_table():
		Session.ask("stop_prep")
		steps = null


static func _first_big(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


static func _takes(takes: Dictionary) -> String:
	return ", ".join(takes.keys().map(func(item): return Things.ITEMS[item].get("one", item) if takes[item] == 1 else "%d %s" % [takes[item], Things.ITEMS[item].name.to_lower()]))


# Whether there's enough to hand for a lot of this, as it was when the strip opened or the last lot was made.
func can_make(dish: String) -> bool:
	var takes: Dictionary = Dishes.RECIPES[dish].takes
	return takes.keys().all(func(item): return _counts.get(item, 0) >= takes[item])


func _count() -> void:
	_counts.clear()
	if not Session.state.get("builds", {}).has(id) or not Session.state.get("people", {}).has(Session.me):
		return
	var spot := Plot.middle_of(Session.state.builds[id])
	for dish in Dishes.ALL:
		for item in Dishes.RECIPES[dish].takes:
			if not _counts.has(item):
				_counts[item] = Homestead.has_of(Session.state, Session.me, spot, item, true)


func pick(dish: String) -> void:
	if steps != null:
		return
	_begin(dish, 0)
	Session.ask("prep", {"id": id, "dish": dish})
	refresh()


func stop() -> void:
	if steps != null or _is_at_table():
		_end(false)
		Session.ask("stop_prep")


# Whether the host has me making something at this table.
func _is_at_table() -> bool:
	var job: Dictionary = Session.state.get("prepping", {}).get(Session.me, {})
	return job.get("id", 0) == id and job.get("by_hand", false)


func _begin(dish: String, lot: int) -> void:
	if steps != null and steps.is_done():
		board.slide_out(steps)
	steps = PrepSteps.new(dish, mini(Dishes.RECIPES[dish].gives, PrepSteps.MOST))
	board.steps = steps
	_lot = lot
	_sent_done = false


func _end(was_made: bool) -> void:
	if was_made and steps != null:
		board.slide_out(steps)
	steps = null
	board.steps = null
	_lot = 0
	_count()


# Main calls this on every change anywhere, so it only looks at my lot here and never starts the board over for the same one.
func refresh() -> void:
	if _is_refreshing:
		return
	_is_refreshing = true
	var job: Dictionary = Session.state.get("prepping", {}).get(Session.me, {})
	var is_mine := _is_at_table()
	if steps != null:
		if _lot == 0:
			if is_mine and job.dish == steps.dish:
				_lot = job.lot
		elif (not is_mine or job.lot != _lot) and not _is_settling:
			# A friend hears the host's changes one at a time: a finished lot goes, then the next one starts. So what's
			# become of mine is only looked at once they've all come.
			_is_settling = true
			_settle.call_deferred()
	if steps != null and steps.is_done() and _lot > 0 and not _sent_done:
		_sent_done = true
		Session.ask("prep_done", {"id": id, "dish": steps.dish, "again": true})
		_is_refreshing = false
		refresh()
		return
	_show()
	_is_refreshing = false


func _settle() -> void:
	_is_settling = false
	if steps == null or _lot == 0:
		return
	var job: Dictionary = Session.state.get("prepping", {}).get(Session.me, {})
	var is_mine := _is_at_table()
	if is_mine and job.lot == _lot:
		return
	if is_mine and job.lot > _lot and job.dish == steps.dish:
		_begin(job.dish, job.lot)
		_count()
	else:
		_end(steps.is_done())
	refresh()


func _show() -> void:
	var at := steps.step if steps != null else -1
	for i in _titles.size():
		_titles[i].color = PlainLook.HIGHLIGHT if i == at else Chunky.FAINT
	_words.text = steps.words() if steps != null else "Pick something to make. It goes in the fridge."
	_plates.text = "%d of %d" % [steps.stacked, steps.plates] if steps != null else ""
	_stop.visible = steps != null
	for dish in _buttons:
		_buttons[dish].disabled = steps != null
		_buttons[dish].modulate.a = 1.0 if steps == null and can_make(dish) else 0.45


func _hear_answer(action: String, why: String) -> void:
	if action == "prep" and why != "" and steps != null and _lot == 0:
		_end(false)
		_show()


func _process(delta: float) -> void:
	_rustled += delta


func _heard(words: Array[String]) -> void:
	for word in words:
		match word:
			"cut":
				_sound("chop", 0.35)
			"pick":
				_sound("tick", 0.2)
			"drop":
				_sound("put_leafy", 0.5)
			"miss":
				_sound("tick", 0.3)
			"roll":
				if _rustled >= RUSTLE_EVERY:
					_rustled = 0.0
					_sound("cloth", 0.3)
			"pack":
				_sound("press" if steps != null and steps.dish in ["garden_salad", "fruit_cup"] else "cloth", 0.45)
			"stack":
				_sound("stacked", 0.5)
			"done":
				_sound("finished", 0.6)
	if "done" in words:
		refresh()
	else:
		_show()


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
