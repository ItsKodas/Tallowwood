class_name CraftPanel
extends ChunkyPanel

# What C opens: a picture of everything there is to make. The picked one is big beside them, with what it needs and how many
# of each are here, and one button makes as many as I ask. What takes a workbench is greyed unless I'm beside one, and so is
# anything I'm short of. Along the bottom is what's being made, and by a bench what the biggest unfinished plans still need.

signal closed

const ABOUT := "Uses your bag, then storage nearby"
const AWAY := "Stand by a workbench to make this"
const COLUMNS := 4
# In chunky pixels.
const SQUARE := 22.0
# How much bigger the picked one is than the squares' pictures.
const BIG := 2.0
const PLANS_SHOWN := 2
const MOST_SHOWN := 999
const ENOUGH := PlainLook.RATINGS.good
const SHORT := PlainLook.RATINGS.poor
# Counting what's in storage takes too long for every frame.
const LOOKS_EVERY := 0.25

# {item: Square}, what's made by hand first.
var squares := {}
var picked := ""
# How many lots, and it stays while the panel's open.
var many := 1
var name_label := Chunky.label("")
var have := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var makes := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var many_label := Chunky.label("1")
# Each is {row, icon, words, here}, as many as the most any recipe takes.
var need_rows := []
var minus := ChunkyButton.new([{"words": "-", "size": Chunky.TITLE}], func(): _step(-1))
var plus := ChunkyButton.new([{"words": "+", "size": Chunky.TITLE}], func(): _step(1))
var most_button := ChunkyButton.new([{"words": "Most"}], _press_most)
var make_button := ChunkyButton.new([{"words": "Make"}], _make, true)
# In place of the buttons, when it can only be made at a workbench and I'm not by one.
var note := Chunky.label(AWAY, Brush.WORDS - 1, Chunky.FAINT)
var my_queue := QueueList.new("In your hands")
var bench_queue := QueueList.new("At the workbench")
# What the plans still take, a line each.
var plans := Chunky.stack([], 4)

var _folks: Folks
var _hands: Hands
# The workbench I'm beside, or 0.
var _bench := 0
var _big := Picture.new(BIG)
var _words_part: VBoxContainer
var _step_boxes := []
var _side_box: VBoxContainer
var _buttons: HBoxContainer
var _buttons_or_note: MarginContainer
var _queues: HBoxContainer
var _counts := {}
var _last_plans := []
var _until_look := 0.0


func _init(folks: Folks, hands: Hands) -> void:
	_folks = folks
	_hands = hands
	var title := Chunky.label("Crafting", Chunky.TITLE)
	var about := Chunky.label(ABOUT, Brush.WORDS - 1, Chunky.FAINT)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part in [title, about]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "C"}], func(): closed.emit())
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var by_hand := Things.RECIPES.keys().filter(func(item): return Making.is_by_hand(item))
	var items := by_hand + Things.RECIPES.keys().filter(func(item): return not item in by_hand)
	for item in items:
		var square := Square.new(item)
		square.pressed.connect(pick.bind(item))
		squares[item] = square
		grid.add_child(square)
	_queues = Chunky.row([my_queue, bench_queue], 14)
	super([Chunky.stack([
		Chunky.row([title, about, close], 14),
		Chunky.row([grid, _side(items)], 14),
		plans,
		_queues], 8)])
	my_queue.is_by_hand = true
	# A bench holds more lots, and there's room across for them.
	bench_queue.across = 3
	refresh()


# The picked one, big, beside what it needs, and under them the buttons to make it.
func _side(items: Array) -> Control:
	_big.item = items[0]
	_words_part = Chunky.stack([name_label, have, makes], 2)
	_words_part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var about_it := Chunky.row([_big, _words_part], 8)
	about_it.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var most_takes: int = Things.RECIPES.values().map(func(recipe): return recipe.takes.size()).max()
	var needs := Chunky.stack([Chunky.label("Needs, for each", Brush.WORDS - 1, Chunky.FAINT)], 2)
	var first: String = Things.RECIPES[items[0]].takes.keys()[0]
	for i in most_takes:
		var one := {"icon": ChunkyLine.new([{"icon": first}]), "words": Chunky.label(""), "here": Chunky.label("")}
		for part in [one.words, one.here]:
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		one.row = Chunky.row([one.icon, one.words, one.here], 6)
		need_rows.append(one)
		needs.add_child(one.row)
	many_label.side = HORIZONTAL_ALIGNMENT_CENTER
	many_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var steps := []
	for button in [minus, plus]:
		button.tooltip_text = Clicks.HINT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		steps.append(Chunky.row([button], 0))
	most_button.tooltip_text = "As many as you can make with what's here"
	make_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons = Chunky.row([steps[0], many_label, steps[1], most_button, make_button], 6)
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note.visible = false
	# One on top of the other, and only one's seen.
	_buttons_or_note = MarginContainer.new()
	_buttons_or_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [_buttons, note]:
		_buttons_or_note.add_child(part)
	var out := Chunky.stack([Chunky.row([about_it, needs], 16), _buttons_or_note], 10)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_step_boxes = steps
	_side_box = out
	return out


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# Everything on the picked one's side is as wide as it is for the widest it could be, so nothing moves when the pick or the
# counts change. Letters are a different size in a small window, so it's worked out again then.
func _fit() -> void:
	var small := Brush.WORDS - 1
	var widest := 0.0
	var needs_widest := 0.0
	for item in Things.RECIPES:
		var recipe: Dictionary = Things.RECIPES[item]
		widest = maxf(widest, Brush.words_size(Things.ITEMS[item].name).x)
		widest = maxf(widest, Brush.words_size("Makes %s" % Things.some(item, recipe.gives), -1.0, small).x)
		for of in recipe.takes:
			needs_widest = maxf(needs_widest, Brush.words_size(Things.some(of, recipe.takes[of])).x)
	widest = maxf(widest, Brush.words_size("You have %d+" % MOST_SHOWN, -1.0, small).x)
	_words_part.custom_minimum_size.x = ceilf(widest)
	for one in need_rows:
		one.words.at_least = ceilf(needs_widest)
		one.here.at_least = ceilf(Brush.words_size("%d+ here" % MOST_SHOWN).x)
	many_label.wraps_at = ceilf(Brush.words_size(str(Making.MOST_AT_ONCE)).x) + 1.0
	# As wide as they're high.
	var step := ceilf(Brush.words_size("Make").y + ChunkyButton.PAD.y * 2.0)
	for box in _step_boxes:
		box.custom_minimum_size.x = step
	# The same height either way.
	_buttons_or_note.custom_minimum_size.y = step
	# With room on the row for the most it could ever say.
	var make_widest := 0.0
	for item in Things.RECIPES:
		make_widest = maxf(make_widest, Brush.words_size("Make %s" % Things.some(item, Making.MOST_AT_ONCE * Things.RECIPES[item].gives)).x)
	var buttons := Brush.words_size("Most").x + make_widest + ChunkyButton.PAD.x * 4.0
	_side_box.custom_minimum_size.x = ceilf(step * 2.0 + many_label.wraps_at + buttons + 6.0 * 4.0 + 2.0)
	# Room for the bench's queue even while it isn't there, so the panel's no wider by a bench. Each queue's worked out its own
	# width by now.
	_queues.custom_minimum_size.x = my_queue.custom_minimum_size.x + 14.0 + bench_queue.custom_minimum_size.x


func pick(item: String) -> void:
	picked = item
	for one in squares:
		squares[one].is_picked = one == item
	_show_picked()


func _press_most() -> void:
	many = _most(picked)
	_show_picked()


func _step(way: int) -> void:
	many = clampi(many + way * Clicks.at_press(), 1, Making.MOST_AT_ONCE)
	_show_picked()


func _make() -> void:
	Session.ask("make", {"id": _at(picked), "item": picked, "many": many})


# Where this is made: the workbench, or 0 for by hand.
func _at(item: String) -> int:
	return 0 if Making.is_by_hand(item) else _bench


func _who(item: String) -> Variant:
	return Session.me if Making.is_by_hand(item) else _bench


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		refresh()


# How many of one thing there are to make item out of, where it's made, which is what the host counts too.
func _count(item: String, of: String) -> int:
	var is_at_bench := not Making.is_by_hand(item) and _bench != 0
	var key := "%s %s" % [is_at_bench, of]
	if not _counts.has(key):
		var spot := Plot.middle(Plot.area(Session.state.builds[_bench])) if is_at_bench else _folks.spot
		_counts[key] = Homestead.has_of(Session.state, Session.me, spot, of, is_at_bench)
	return _counts[key]


# How many lots there's enough here for.
func _lots(item: String) -> int:
	var takes: Dictionary = Things.RECIPES[item].takes
	return takes.keys().map(func(of): return _count(item, of) / takes[of]).min()


func _can_make(item: String) -> bool:
	return (Making.is_by_hand(item) or _bench != 0) and _lots(item) > 0


# As many as there's enough for, and room for in the queue, or 1 if that's none.
func _most(item: String) -> int:
	var work: Dictionary = Session.state.work.get(_who(item), {})
	var room: int = (Making.HANDS_HOLD if Making.is_by_hand(item) else Making.BENCH_HOLDS) - work.get("jobs", []).reduce(func(sum, job): return sum + job.many, 0)
	return clampi(mini(_lots(item), room), 1, Making.MOST_AT_ONCE)


func refresh() -> void:
	if not Session.is_in():
		return
	_counts.clear()
	_bench = _hands.bench_beside()
	bench_queue.visible = _bench != 0
	plans.visible = _bench != 0
	bench_queue.bench = _bench
	for queue in [my_queue, bench_queue]:
		queue.refresh()
	for item in squares:
		squares[item].is_greyed = not _can_make(item)
	if picked == "":
		var can: Array = squares.keys().filter(_can_make)
		pick(squares.keys()[0] if can.is_empty() else can[0])
	else:
		_show_picked()
	if _bench != 0:
		_show_plans()


func _show_picked() -> void:
	var recipe: Dictionary = Things.RECIPES[picked]
	_big.item = picked
	_big.tint = ChunkyButton.CANT if squares[picked].is_greyed else Color.WHITE
	name_label.text = Things.ITEMS[picked].name
	have.text = "You have %s" % _up_to(_count(picked, picked))
	var takes: Array = recipe.takes.keys()
	for i in need_rows.size():
		var one: Dictionary = need_rows[i]
		# Kept but not seen, so what's under it stays put.
		one.row.modulate.a = 1.0 if i < takes.size() else 0.0
		if i >= takes.size():
			continue
		var here := _count(picked, takes[i])
		one.icon.parts = [{"icon": takes[i]}]
		one.words.text = Things.some(takes[i], recipe.takes[takes[i]])
		one.here.text = "%s here" % _up_to(here)
		one.here.color = ENOUGH if here >= recipe.takes[takes[i]] else SHORT
	makes.text = "Makes %s" % Things.some(picked, recipe.gives)
	many_label.text = str(many)
	var words := [{"words": "Make %s" % Things.some(picked, many * recipe.gives)}]
	if make_button.parts != words:
		make_button.parts = words
	make_button.disabled = not _can_make(picked)
	note.visible = not Making.is_by_hand(picked) and _bench == 0
	_buttons.visible = not note.visible


# What it says the picked one needs: [words, how many here, whether that's enough] for each.
func shown_needs() -> Array:
	return need_rows.filter(func(one): return one.row.modulate.a > 0.0).map(func(one): return [one.words.text, one.here.text, one.here.color == ENOUGH])


func _up_to(many_here: int) -> String:
	return str(many_here) if many_here <= MOST_SHOWN else "%d+" % MOST_SHOWN


# The biggest buildings that aren't finished, a line each with a button for what's missing.
func _show_plans() -> void:
	var still := Carpentry.still_needed(Session.state).slice(0, PLANS_SHOWN)
	var has := {}
	for item in squares:
		if Making.is_by_hand(item):
			continue
		# What's on its way counts too, or it would be made twice.
		has[item] = _count(item, item) + Making.coming(Session.state, _who(item), item) + Session.state.work.get(_who(item), {}).get("ready", {}).get(item, 0)
	if _last_plans == [still, has]:
		return
	_last_plans = [still, has.duplicate()]
	for row in plans.get_children():
		plans.remove_child(row)
		row.queue_free()
	for plan in still:
		var goods: Array = plan.needs.keys().map(func(item): return Things.some(item, plan.needs[item]))
		var lots := {}
		for item in plan.needs:
			var short: int = plan.needs[item] - has.get(item, 0)
			# The next plan can't count on the same ones.
			has[item] = maxi(-short, 0)
			if short > 0 and Things.RECIPES.has(item):
				lots[item] = ceili(float(short) / Things.RECIPES[item].gives)
		var said := "%s's plan, %d by %d, still needs %s" % [Things.names(plan.drew), plan.size.x, plan.size.y, " and ".join(goods)]
		if lots.is_empty():
			said = "%s's plan, %d by %d: enough made or on the way" % [Things.names(plan.drew), plan.size.x, plan.size.y]
		var words := Chunky.label(said, Brush.WORDS - 1)
		words.can_trim = true
		words.tooltip_text = said
		words.mouse_filter = Control.MOUSE_FILTER_STOP
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var button := ChunkyButton.new([{"words": "Make it all"}], func():
			for item in lots:
				Session.ask("make", {"id": _bench, "item": item, "many": mini(lots[item], Making.MOST_AT_ONCE)}))
		# Not seen but still there, so the line's as high and what's under it stays put.
		if lots.is_empty():
			button.disabled = true
			button.modulate.a = 0.0
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plans.add_child(Chunky.row([words, button], 10))


# One thing that can be made, to pick. Orange round the picked one, and greyed with a dashed edge if it can't be made here.
class Square extends BaseButton:
	var item: String
	var is_picked := false:
		set(value):
			if is_picked != value:
				is_picked = value
				queue_redraw()
	var is_greyed := false:
		set(value):
			if is_greyed != value:
				is_greyed = value
				queue_redraw()


	func _init(what: String) -> void:
		item = what
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tooltip_text = Things.ITEMS[item].name + ("" if Making.is_by_hand(item) else ", at a workbench")
		set_notify_transform(true)
		for changed in [mouse_entered, mouse_exited]:
			changed.connect(queue_redraw)


	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()


	func _fit() -> void:
		custom_minimum_size = Vector2.ONE * SQUARE * Pixels.of(self)
		queue_redraw()


	func _draw() -> void:
		var brush := Brush.new(self)
		var rect := Rect2(Vector2.ZERO, size)
		var fill := ChunkyButton.LIT if is_hovered() else Brush.DARK
		var line := PlainLook.HIGHLIGHT if is_picked else Chunky.FAINT if is_greyed else Brush.LIGHT
		brush.box(rect, fill, Color.TRANSPARENT if is_greyed else line)
		if is_greyed:
			_dashes(brush.each, line)
		elif is_picked:
			# Twice as thick, so it's clear which.
			var corner := Brush.snapped_on(self, Vector2.ONE * brush.each)
			var inside := Rect2(corner, Brush.snapped_on(self, size - Vector2.ONE * brush.each) - corner)
			for edge in [Rect2(inside.position, Vector2(inside.size.x, brush.each)), Rect2(inside.position.x, inside.end.y - brush.each, inside.size.x, brush.each),
				Rect2(inside.position, Vector2(brush.each, inside.size.y)), Rect2(inside.end.x - brush.each, inside.position.y, brush.each, inside.size.y)]:
				draw_rect(edge, line)
		var texture := Icons.texture(item)
		brush.picture(texture, ((size - texture.get_size() * brush.each) / 2.0).round(), ChunkyButton.CANT if is_greyed else Color.WHITE)


	# Its edge, two chunky pixels on and two off, with the corners nicked as Brush does.
	func _dashes(each: float, color: Color) -> void:
		var corner := Brush.snapped_on(self, Vector2.ZERO)
		var rect := Rect2(corner, Brush.snapped_on(self, size) - corner)
		var inside := rect.grow(-each)
		for i in roundi(inside.size.x / each):
			if i % 4 < 2:
				draw_rect(Rect2(inside.position.x + i * each, rect.position.y, each, each), color)
				draw_rect(Rect2(inside.position.x + i * each, inside.end.y, each, each), color)
		for i in roundi(inside.size.y / each):
			if i % 4 < 2:
				draw_rect(Rect2(rect.position.x, inside.position.y + i * each, each, each), color)
				draw_rect(Rect2(inside.end.x, inside.position.y + i * each, each, each), color)


	func _make_custom_tooltip(for_text: String) -> Object:
		return Brush.tip(for_text)


	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSFORM_CHANGED:
			queue_redraw()


# An icon drawn bigger, in a space big enough for any of them.
class Picture extends Control:
	var item := "":
		set(value):
			if item != value:
				item = value
				queue_redraw()
	var tint := Color.WHITE:
		set(value):
			if tint != value:
				tint = value
				queue_redraw()
	var _times := 1.0


	func _init(times: float) -> void:
		_times = times
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_notify_transform(true)


	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()


	func _fit() -> void:
		var most := Vector2.ZERO
		for one in Things.RECIPES:
			most = most.max(Icons.texture(one).get_size())
		custom_minimum_size = (most * _times * Pixels.of(self)).ceil()
		queue_redraw()


	func _draw() -> void:
		if item == "":
			return
		var texture := Icons.texture(item)
		var big := texture.get_size() * _times * Pixels.of(self)
		draw_texture_rect(texture, Rect2(Brush.snapped_on(self, ((size - big) / 2.0).round()), big), false, tint)


	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSFORM_CHANGED:
			queue_redraw()
