class_name PrepStrip
extends ChunkyPanel

# Making food by hand at a prep table, in a strip along the bottom of the screen so the counter and the road stay in view.
# Pick a dish on the left and make it on the board: chop each food, put each serving together, stack them up. The host puts it in the fridge, and while
# there's enough the same dish starts again. Staff at the table wait out a bar instead (see Kitchen).
# What has a lid (salads and cups) is in the first column of the list, and the rest of the dishes in the second.
# Dough, pies, pasties and sausage rolls are on the same list, in a third column. Picking one swaps the board for their
# own part (see PastryPart) in the same spot. The middle is as big as the board's side asks for whichever is picked, and the
# pastry part is clipped to it, so the strip never changes size or moves.

signal closed

const HIGH := 190.0
# Where there is room (Main._sit_strip).
const WIDE := 1180.0
const PASTRY_WIDE := 150.0
# Small words, and how many a lot makes only in the tip, so the three columns leave the board its room in the smallest window
# (UiSize.LEAST_ROOM) and the strip's no higher than five rows.
const LIST_PAD := Vector2(4.0, 1.0)
# The pastry rows, after the dishes: the doughs, then the shapes.
const PASTRY_ROWS := ["butter_dough", "plain_dough", "pie", "pasty", "roll", Pastries.MINCE]
# The icon on each shape's row.
const SHAPE_ICONS := {"pie": ["pumpkins", "wings"], "pasty": ["potatoes", "wings"], "roll": ["wings"]}
const BOARD_SIZE := Vector2(420.0, 112.0)
const FRIDGE_DOTS := 4.0
# How often a long gesture makes its sound.
const RUSTLE_EVERY := 0.22
# Once the host's put a lot in the fridge, each serving flies off the pile into the fridge beside the board, one after
# another, and how many plates went in shows over it for a moment.
const FLY := 0.35
const FLY_GAP := 0.1
const COUNT_FOR := 1.6

var id: int
var steps: PrepSteps = null
var board := PrepBoard.new()
var _play: Callable
# The host's lot this board is for. 0 while the host hasn't started it yet.
var _lot := 0
var _sent_done := false
var _buttons := {}
var _pastry_buttons := {}
# The pastry row picked, or "" while the board's showing.
var picked_pastry := ""
var pastry: PastryPart
var _board_side: VBoxContainer
var _pastry_room := Control.new()
var _middle := Control.new()
var _counts := {}
var _titles: Array[PixelLabel] = []
var _words := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _plates := Chunky.label("", Brush.WORDS - 2, Chunky.FAINT)
var _stop := ChunkyButton.new([{"words": "Stop"}], stop)
var _rustled := 0.0
var _is_refreshing := false
var _is_settling := false
# The servings on their way to the fridge: {texture, k (its place on the pile), t}, the top first. t below 0 is still
# waiting its turn.
var flights: Array = []
# A finished pile waits here till the host says it made the lot, which can come before or after the board moves on.
var _waiting: PrepSteps = null
var _made := 0
# Plates that just went in, shown over the fridge till it's 0 again.
var into_fridge := 0
# How good they were (Trades), or 0.
var _grade := 0
var _counted := 0.0
var _bump := 0.0
var _fridge := TextureRect.new()
# Over everything in the strip, so a serving can fly out of the board.
var _sky := Control.new()
# How I'm going as a Cook, at the end of the step titles.
var cook := TradeBar.new(Trades.COOK)
# The lot's finished, but its last serving is still hopping onto the pile: it's sent off once it lands.
var _done_waits := false


func _init(build_id: int, play := Callable()) -> void:
	id = build_id
	_play = play
	var with_lids := Chunky.stack([], 4)
	var others := Chunky.stack([], 4)
	for dish in Dishes.RECIPES.keys():
		# Nothing for a fryer till we could have one.
		if dish in Dishes.CUT and not Unlocks.is_open(Session.state, "fryer"):
			continue
		var recipe: Dictionary = Dishes.RECIPES[dish]
		var button := ChunkyButton.new([{"icon": dish}, {"words": Things.ITEMS[dish].name, "size": Brush.WORDS - 2}], pick.bind(dish))
		# A lot that isn't sold, like cut chips, has no price to show.
		var price: int = Things.ITEMS[dish].get("price", 0)
		button.tooltip_text = "Makes %d. Takes %s." % [recipe.gives, _takes(recipe.takes)]
		if price > 0:
			button.tooltip_text += " $%d each." % price
		if Trades.of_item(dish) == "":
			button.tooltip_text += " How good they are is up to the fryer."
		button.size_flags_horizontal = Control.SIZE_FILL
		button.pad = LIST_PAD
		_buttons[dish] = button
		(with_lids if PrepBoard.has_lid(dish) else others).add_child(button)
	var pastries := Chunky.stack([], 4)
	for row in PASTRY_ROWS:
		if row == Pastries.MINCE:
			_pastry_buttons[row] = _mince_button()
			pastries.add_child(_pastry_buttons[row])
			continue
		var is_dough: bool = Pastries.DOUGHS.has(row)
		var parts: Array = [{"icon": row}, {"words": Things.ITEMS[row].name, "size": Brush.WORDS - 2}] if is_dough \
			else [{"icon": Pastries.id_of(row, SHAPE_ICONS[row])}, {"words": PastryPart.SHAPE_WORDS[row], "size": Brush.WORDS - 2}]
		var button := ChunkyButton.new(parts, pick_pastry.bind(row))
		var shape: Dictionary = Pastries.SHAPES.get(row, {})
		button.tooltip_text = "A ball of %s, for one tray of pastry. Takes %s" % [Things.ITEMS[row].name.to_lower(), PastryPart._list(Pastries.DOUGHS[row])] if is_dough \
			else "%d on a tray, with %s. Bake them in an oven" % [shape.tray, "one filling" if shape.most == 1 else "1 to %d fillings" % shape.most]
		button.size_flags_horizontal = Control.SIZE_FILL
		button.pad = LIST_PAD
		_pastry_buttons[row] = button
		pastries.add_child(button)
	pastries.custom_minimum_size.x = PASTRY_WIDE
	var list := Chunky.stack([Chunky.label("What shall we make?"), Chunky.row([with_lids, others, pastries], 4)], 4)
	var titles := Chunky.row([], 16)
	for words in ["1 Chop", "2 Put together", "3 Stack"]:
		var title := Chunky.label(words, Brush.WORDS - 1, Chunky.FAINT)
		_titles.append(title)
		titles.add_child(title)
	titles.add_child(cook)
	board.custom_minimum_size = BOARD_SIZE
	board.happened.connect(_heard)
	board.landed.connect(_landed)
	board.maker = Session.me
	# The board's side and the pastry part both fill the middle, which is only ever as big as the board's side asks.
	_board_side = Chunky.stack([titles, board, _words], 6)
	_board_side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_side.minimum_size_changed.connect(_fit_middle)
	pastry = PastryPart.new(id, play)
	pastry.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pastry_room.clip_contents = true
	_pastry_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pastry_room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pastry_room.add_child(pastry)
	_pastry_room.visible = false
	_middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.add_child(_board_side)
	_middle.add_child(_pastry_room)
	_fridge.texture = PrepPictures.texture("fridge")
	_fridge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fridge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fridge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fridge.custom_minimum_size = _fridge.texture.get_size() * FRIDGE_DOTS
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([_fridge, _plates, _stop, done], 6)
	super([Chunky.row([list, _middle, right], 14)], 12.0)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	custom_minimum_size.y = HIGH
	_count()
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	_fit_middle()


# The middle asks for what the board's side does, never what the pastry part would like.
func _fit_middle() -> void:
	_middle.custom_minimum_size = _board_side.get_combined_minimum_size()


func _exit_tree() -> void:
	board.land_now()
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)
	# Closing the strip frees the table, even between lots, when the host's already started the next.
	if steps != null or _is_at_table():
		Session.ask("stop_prep")
		steps = null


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
	for dish in Dishes.RECIPES.keys():
		for item in Dishes.RECIPES[dish].takes:
			if not _counts.has(item):
				_counts[item] = Homestead.has_of(Session.state, Session.me, spot, item, true)


func pick(dish: String) -> void:
	if steps != null:
		return
	_show_board()
	# A pile the host turned away is never coming.
	_waiting = null
	_made = 0
	_begin(dish, 0)
	Session.ask("prep", {"id": id, "dish": dish})
	refresh()


# A dough or a shape from the list: its part goes where the board is. Not while a lot's being made on the board.
func pick_pastry(row: String) -> void:
	if steps != null:
		return
	picked_pastry = row
	_board_side.visible = false
	_pastry_room.visible = true
	pastry.show_for(row)
	_sound("tick", 0.3)
	_show()


func _mince_button() -> ChunkyButton:
	var out := ChunkyButton.new([{"icon": Pastries.MINCE}, {"words": Things.ITEMS[Pastries.MINCE].name, "size": Brush.WORDS - 2}], pick_pastry.bind(Pastries.MINCE))
	out.tooltip_text = PastryPart.MINCE_TRAY % Pastries.MINCE_TRAY
	out.size_flags_horizontal = Control.SIZE_FILL
	out.pad = LIST_PAD
	return out


func _show_board() -> void:
	picked_pastry = ""
	_board_side.visible = true
	_pastry_room.visible = false


# Main tells me the host made dough or a tray here for me.
func pastry_made(item: String, many: int) -> void:
	pastry.made(item, many)


func stop() -> void:
	board.land_now()
	if steps != null or _is_at_table():
		_end(false)
		Session.ask("stop_prep")


# Whether the host has me making something at this table.
func _is_at_table() -> bool:
	var job: Dictionary = Session.state.get("prepping", {}).get(Session.me, {})
	return job.get("id", 0) == id and job.get("by_hand", false)


func _begin(dish: String, lot: int) -> void:
	if steps != null and steps.is_done():
		_finished(steps)
	steps = PrepSteps.new(dish, mini(Dishes.RECIPES[dish].gives, PrepSteps.MOST))
	board.steps = steps
	_lot = lot
	_sent_done = false
	_done_waits = false


func _end(was_made: bool) -> void:
	if was_made and steps != null:
		_finished(steps)
	steps = null
	board.steps = null
	_lot = 0
	_done_waits = false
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
	if steps != null and steps.is_done() and _lot > 0 and not _sent_done and not _done_waits:
		_sent_done = true
		Session.ask("prep_done", {"id": id, "dish": steps.dish, "again": true, "care": steps.care()})
		_is_refreshing = false
		refresh()
		return
	pastry.refresh()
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
	cook.refresh()
	# How it's made is settled once it's all chopped.
	cook.lot = Trades.grade(Trades.level(Session.state, Whose.id_of(Session.state, Session.me), Trades.COOK), steps.care()) \
		if steps != null and steps.step != PrepSteps.CHOP and Trades.of_item(steps.dish) == Trades.COOK else 0
	for dish in _buttons:
		_buttons[dish].disabled = steps != null
		_buttons[dish].modulate.a = 1.0 if steps == null and can_make(dish) else 0.45
	for row in _pastry_buttons:
		var button: ChunkyButton = _pastry_buttons[row]
		button.disabled = steps != null
		button.is_main = row == picked_pastry
		# Only while there's mince to be had, or some about.
		button.visible = row != Pastries.MINCE or row == picked_pastry or pastry.has_mince()
		button.modulate.a = 1.0 if steps == null and (row == picked_pastry or pastry.can_make(row)) else 0.45


func _hear_answer(action: String, why: String) -> void:
	if action == "prep" and why != "" and steps != null and _lot == 0:
		_end(false)
		_show()


func _process(delta: float) -> void:
	_rustled += delta
	if flights.is_empty() and into_fridge == 0 and _bump == 0.0:
		return
	if not flights.is_empty():
		for flight in flights:
			flight.t += delta
		while not flights.is_empty() and flights[0].t >= FLY:
			flights.pop_front()
			_bump = 1.0
			_sound("stacked", 0.3)
	elif into_fridge > 0:
		_counted += delta
		if _counted >= COUNT_FOR:
			into_fridge = 0
	_bump = maxf(_bump - delta * 6.0, 0.0)
	_fridge.pivot_offset = _fridge.size / 2.0
	_fridge.scale = Vector2.ONE * (1.0 + 0.12 * _bump)
	_sky.queue_redraw()


# Main tells me the host made a lot of mine at this table, with how many plates went in, and how good they were (Trades), if anything says.
func made(dish: String, many: int, grade := 0) -> void:
	_grade = grade
	if _waiting != null and _waiting.dish == dish:
		_send_to_fridge(_waiting, many)
		_waiting = null
	elif steps != null and steps.is_done() and steps.dish == dish:
		_made = many


# The board's moved on from a finished pile. It flies into the fridge once the host says it made it, and not if it didn't.
func _finished(packed: PrepSteps) -> void:
	if _made > 0:
		_send_to_fridge(packed, _made)
		_made = 0
	else:
		_waiting = packed


# Off the pile it goes, the top one first, from where each lies on the board.
func _send_to_fridge(packed: PrepSteps, many: int) -> void:
	_waiting = null
	flights.clear()
	for k in range(packed.stacked - 1, -1, -1):
		flights.append({"texture": PrepPictures.texture(PrepBoard.PACKED[packed.dish]), "k": k, "t": -(packed.stacked - 1 - k) * FLY_GAP})
	into_fridge = many
	_counted = 0.0


func _draw_sky() -> void:
	var to_sky := _sky.get_global_transform().affine_inverse()
	var fridge := _fridge.get_global_rect()
	var to := to_sky * fridge.get_center()
	var dot := board.dot()
	for flight in flights:
		var along := clampf(flight.t / FLY, 0.0, 1.0)
		var from: Vector2 = to_sky * (board.get_global_transform() * board.pile_point(flight.k))
		# Up and over, smaller as it goes in.
		var at := from.lerp(to, along) - Vector2(0.0, sin(along * PI) * dot * 8.0)
		var big: Vector2 = flight.texture.get_size() * dot * lerpf(1.0, 0.5, along)
		_sky.draw_texture_rect(flight.texture, Rect2((at - big / 2.0).round(), big), false)
	if into_fridge > 0 and flights.is_empty():
		var rise := _counted / COUNT_FOR
		var words := "+%d%s" % [into_fridge, Trades.after(_grade)]
		var font_size := Brush.WORDS + 4
		var size := Brush.words_size(words, -1.0, font_size) + Vector2.ONE * 8.0
		# On a dark tag over the fridge's door, rising a little as it fades.
		var corner := (to - size / 2.0 - Vector2(0.0, rise * 12.0)).round()
		var fade := 1.0 - rise * rise
		_sky.draw_rect(Rect2(corner, size), Color(Brush.DARK, 0.85 * fade))
		var ink := PlainLook.HIGHLIGHT
		ink.a = fade
		Brush.write(_sky, words, corner + Vector2(4.0, size.y - 4.0 - (size.y - 8.0 - Brush.capital(font_size)) / 2.0), ink, font_size)


func _heard(words: Array[String]) -> void:
	# A click's drop, lid and stack are heard when what it sent lands.
	_play_sounds(words.filter(func(word): return not (board.hush and word in PrepBoard.LANDING)))
	if "done" in words and board.hush:
		_done_waits = true
		_show()
	elif "done" in words:
		refresh()
	else:
		_show()


func _landed(words: Array[String]) -> void:
	_play_sounds(words)
	if "done" in words and _done_waits:
		_done_waits = false
		refresh()


func _play_sounds(words: Array) -> void:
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
			"nope":
				_sound("cant", 0.3)
			"roll":
				if _rustled >= RUSTLE_EVERY:
					_rustled = 0.0
					_sound("cloth", 0.3)
			"pack":
				_sound("press" if steps != null and PrepBoard.has_lid(steps.dish) else "cloth", 0.45)
			"stack":
				_sound("stacked", 0.5)
			"done":
				_sound("finished", 0.6)


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
