class_name Hud
extends Control

# The corner with the date, the time and the money, the hotbar along the bottom, and one line above it for what I can
# do right now.

signal slot_clicked(slot: int, is_right: bool)
signal off_hand_clicked
signal pages_pressed
signal sleep_pressed
# The way drawing goes: see Drafting.
signal shape_picked(shape: String)

# How long the Phone button shakes as the phone buzzes, as long as its sound.
const SHAKES_FOR := 0.6
const MARGIN := 12.0
const GAP := 8.0
# Today's profit beside the money, up and down.
const PROFIT := Color("9fd67a")
const LOSS := Color("ef7a62")
const LIGHT_ON := Color(1.0, 0.9, 0.6)
# Between the hotbar and the lines over it.
const STACKED := 8

var bar := SlotRow.new(Things.BAR)
# The Off hand slot: empty and faded till there's something to hold in it, like a flashlight.
var off_hand := SlotRow.new(1)
# Right over the hotbar, only while there's any to show.
var gloom := GloomBar.new()
# At the very bottom left, under who's here.
var energy := EnergyBar.new()
# A line of parts for Brush above the hotbar, or [].
# In build mode the tray takes the bottom of the screen, so the hotbar, the hint line, Sleep and the phone go.
var is_building := false:
	set(value):
		is_building = value
		_bottom.visible = not value
		_pages.visible = not value
		_under.visible = not value
var line := []:
	set(value):
		if line != value:
			line = value
			_line.parts = value
			_line.visible = not value.is_empty()
			_line_room.visible = _line.visible

var _clock := ChunkyButton.new([])
# What I'm making by hand.
var _making := ChunkyButton.new([])
var _line := ChunkyButton.new([])
# Room on its left that moves it over (see keep_line_clear).
var _line_room := MarginContainer.new()
var _sleep := ChunkyButton.new([{"icon": "bed"}, {"words": "Sleep"}, Keys.part("sleep")], func(): sleep_pressed.emit())
var _pages := ChunkyButton.new([{"icon": "phone"}, {"words": "Phone"}, Keys.part("phone")], func(): pages_pressed.emit())
var _shakes: Tween
var _shapes: HBoxContainer
# The keys I had when the caps here were made.
var _keys_were := -1
var _bottom: VBoxContainer
# The hotbar and the Off hand, side by side.
var _row: HBoxContainer
# Holds the energy bar, which shows and hides itself.
var _under := Control.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for note in [_clock, _line, _making]:
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [_line_room, _sleep]:
		part.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		part.visible = false
	_line.visible = false
	_line_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_room.add_child(_line)
	bar.fit_to(Things.BAR)
	bar.clicked.connect(func(slot, is_right): slot_clicked.emit(slot, is_right))
	off_hand.clicked.connect(func(_slot, is_right): if not is_right: off_hand_clicked.emit())
	off_hand.fit_to(1)
	off_hand.slots = [null]
	off_hand.empty_tip = "Off hand"
	off_hand.modulate.a = 0.5
	_shapes = Chunky.row([
		ChunkyButton.new([{"words": "One by one"}], func(): shape_picked.emit(Drafting.PAINT)),
		ChunkyButton.new([{"key": "Shift"}, {"words": "Line"}], func(): shape_picked.emit(Drafting.LINE)),
		ChunkyButton.new([{"key": "Ctrl + Shift"}, {"words": "Area"}], func(): shape_picked.emit(Drafting.AREA))], 6)
	_shapes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_shapes.visible = false
	_row = Chunky.row([bar, off_hand], 14)
	# In the middle however long the line over it is.
	_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bottom = Chunky.stack([_sleep, _shapes, _line_room, gloom, _row], STACKED)
	for row in [bar, off_hand]:
		row.tips_above = _bottom
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom.offset_bottom = -MARGIN
	_bottom.offset_top = -MARGIN
	_clock.position = Vector2.ONE * MARGIN
	_pages.tooltip_text = "Order things in, and see what's on its way"
	_pages.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_pages.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_pages.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_clock)
	add_child(_pages)
	add_child(_making)
	add_child(_bottom)
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.add_child(energy)
	add_child(_under)


# The hotbar corners and the Phone button, in my keys as they are now.
func _show_caps() -> void:
	var numbers := range(1, Things.BAR + 1).map(func(number): return Keys.cap("hotbar_%d" % number))
	if bar.keys != numbers:
		bar.keys = numbers
		bar.queue_redraw()
	if _keys_were != Keys.version:
		_keys_were = Keys.version
		_pages.parts = [{"icon": "phone"}, {"words": "Phone"}, Keys.part("phone")]


# The flashlight, or the plates I'm carrying. Faded while empty, and lit up while the flashlight's on. With a hot plate in hand,
# the one going cold soonest is shown, steaming while it's hot, and its words say how hot it is.
func _show_off_hand(person: Dictionary, is_off_hand: bool) -> void:
	var off: Variant = person.get("off_hand")
	var plates: Array = person.get("plates", [])
	var warm := soonest_plate(person)
	var shown: Array = [{"item": warm.dish if not warm.is_empty() else plates[0].dish, "count": plates.size()} if not plates.is_empty() else off]
	# How good each is, when they're all the same dish.
	if not plates.is_empty() and plates.all(func(plate): return plate.dish == plates[0].dish):
		shown = [Bag.with_lots(shown[0], plates.map(func(plate): return {"count": 1, "grade": Trades.grade_of(plate)} if Trades.grade_of(plate) > 0 else {"count": 1}))]
	if off_hand.slots != shown:
		off_hand.slots = shown
	if off_hand.warm != warm:
		off_hand.warm = warm
	# Warm while the flashlight's on. The bright edge is for the picked box, as on the hotbar.
	off_hand.modulate = Color(1.0, 1.0, 1.0, 0.5) if shown[0] == null else LIGHT_ON if off != null and person.get("light_on", false) else Color.WHITE
	# The key that picks the box.
	var keys := [Keys.cap("off_hand")]
	if off_hand.keys != keys:
		off_hand.keys = keys
		off_hand.queue_redraw()
	off_hand.chosen = 0 if is_off_hand else -1


# Of the hot plates in someone's hands, the one to show: of the hot ones, the one going cold soonest, which a serve would take
# (see Kitchen.soonest_cold). A cold one only when none is hot. {} for none.
static func soonest_plate(person: Dictionary) -> Dictionary:
	var out := {}
	var is_hot := false
	for plate: Dictionary in person.get("plates", []):
		if not plate.has("cold_at"):
			continue
		var hot := Hot.plate_is_hot(plate)
		if out.is_empty() or hot and not is_hot or hot == is_hot and Kitchen.cold_in(plate) < Kitchen.cold_in(out):
			out = plate
			is_hot = hot
	return out


# Today's profit beside the money: green when up, red when down.
static func _profit_part(state: Dictionary) -> Dictionary:
	var profit := Homestead.profit_today(state)
	if profit > 0:
		return {"words": "+$%d" % profit, "tint": PROFIT}
	if profit < 0:
		return {"words": "-$%d" % -profit, "tint": LOSS}
	return {"words": "+$0"}


# slot is the hotbar's picked box, or -1 while the Off hand is picked, which H does.
func show_state(state: Dictionary, me: String, slot: int) -> void:
	var is_dark: bool = state.hour >= Day.CAN_SLEEP_FROM or state.hour < 5.0
	var parts := [{"icon": "moon" if is_dark else "sun"}, {"words": Day.words(state.hour)}, {"icon": "coin"}, {"words": "$%d" % state.money}, _profit_part(state)]
	if _clock.parts != parts:
		_clock.parts = parts
	var date := [{"icon": Seasons.of(state.day)}, {"words": Seasons.on_screen(state.day)}]
	if _clock.over != date:
		_clock.over = date
	# Every time, because the window may have changed too.
	_clock.reset_size()
	_show_making(state, me)
	_lift_pages()
	bar.slots = state.people[me].bar
	bar.water_most = Water.can_holds(state.people[me])
	bar.water = state.people[me].get("water", 0)
	bar.sips = state.people[me].get("sips", 0)
	bar.chosen = slot
	_show_caps()
	_show_off_hand(state.people[me], slot < 0)
	# Before the evening only once someone else has turned in. Z and beds work any time.
	# Only at the stop, where the beds are.
	_sleep.visible = Homestead.where_of(state, me) == Town.STOP and not state.people[me].asleep and (state.hour >= Day.CAN_SLEEP_FROM or state.people.values().any(func(person): return person.here and person.asleep))
	# Orange once it matters.
	var is_late: bool = state.hour >= Tiredness.FROM and _sleep.visible
	var words := "Sleep before 3 am" if is_late else "Sleep"
	if _sleep.is_main != is_late or _sleep.parts[1].words != words or _sleep.parts[2] != Keys.part("sleep"):
		_sleep.is_main = is_late
		_sleep.parts = [{"icon": "bed"}, {"words": words}, Keys.part("sleep")]
	if _clock.is_main != is_late:
		_clock.is_main = is_late


# At the very bottom left, drawn shorter if the hotbar's close, or over the hotbar if there's no room even then.
func place_energy() -> void:
	var room := _row.get_global_rect().position.x - MARGIN - GAP
	energy.fit_to(room)
	energy.size = energy.custom_minimum_size
	var bottom := bar_room().position.y - GAP if energy.size.x > room else size.y - MARGIN
	energy.position = Vector2(MARGIN, bottom - energy.size.y).round()


# How far down anything else at the bottom left may go.
func lowest_left() -> float:
	return energy.position.y - GAP if energy.is_visible_in_tree() else size.y - MARGIN


# Moves the hint line to the right, off whatever's beside it at the bottom left, as far as there's room.
func keep_line_clear(corners: Array[Rect2]) -> void:
	if not _line.is_visible_in_tree():
		return
	# By what it needs now: its own box is still the last hint's until the frame after the words change.
	var needs := _line.get_combined_minimum_size()
	var left := (size.x - needs.x) / 2.0
	var under: Control = gloom if gloom.visible else _row
	var at := Rect2(left, under.get_global_rect().position.y - STACKED - needs.y, needs.x, needs.y)
	var ends := size.x - MARGIN
	var phone := _pages.get_global_rect()
	if _pages.is_visible_in_tree() and phone.position.y < at.end.y and phone.end.y > at.position.y:
		ends = phone.position.x - GAP
	var over := 0.0
	for one in corners:
		if one.position.y < at.end.y and one.end.y > at.position.y:
			over = maxf(over, one.end.x + GAP - left)
	# It's in the middle with its room, so it moves half as far as the room's wide.
	var room := ceili(clampf(over, 0.0, maxf(ends - at.end.x, 0.0)) * 2.0)
	if _line_room.get_theme_constant("margin_left") != room:
		_line_room.add_theme_constant_override("margin_left", room)


# Over the end of the hotbar if the window's too narrow for both.
func _lift_pages() -> void:
	var ends := (size.x + bar.size.x + off_hand.size.x + 14.0) / 2.0
	var up := MARGIN + (bar.size.y + 8.0 if ends + 8.0 > size.x - MARGIN - _pages.size.x else 0.0)
	if _pages.offset_bottom != -up:
		_pages.offset_bottom = -up
		# Not its size now, which is still the old one just after the window's changed.
		_pages.offset_top = -up - _pages.get_combined_minimum_size().y


# How many things are new on the phone.
func show_new(many: int) -> void:
	_pages.number = many


# The Phone button shakes from side to side, twice, as the phone buzzes.
func shake_phone() -> void:
	if _shakes != null:
		_shakes.kill()
	_shakes = create_tween()
	_shakes.tween_method(_push_pages, 0.0, SHAKES_FOR, SHAKES_FOR)


func _push_pages(at: float) -> void:
	# Still between the two buzzes, and at the end.
	var is_on := fmod(at, SHAKES_FOR / 2.0) < SHAKES_FOR * 0.3 and at < SHAKES_FOR
	var over := Pixels.of(self) * (1.0 if int(at / 0.035) % 2 == 0 else -1.0) if is_on else 0.0
	_pages.offset_right = -MARGIN + over
	_pages.offset_left = _pages.offset_right - _pages.get_combined_minimum_size().x


# Beside the clock, because it goes on wherever I walk.
func _show_making(state: Dictionary, me: String) -> void:
	var work: Dictionary = state.work.get(me, {})
	_making.visible = not work.is_empty()
	if work.is_empty():
		return
	var is_stuck: bool = not work.ready.is_empty()
	var item: String = work.ready.keys()[0] if is_stuck else work.jobs[0].item
	var words := "No room for your %s" % Things.ITEMS[item].name.to_lower() if is_stuck else "%d to come" % (work.jobs[0].many * Things.RECIPES[item].gives)
	var parts := [{"icon": item}, {"words": words}]
	if _making.parts != parts:
		_making.parts = parts
	_making.reset_size()
	_making.position = Vector2(_clock.get_rect().end.x + GAP, MARGIN)


# Ways to draw, while I'm drawing. A door goes in one at a time.
func show_shapes(mode: String, what: String, shape: String) -> void:
	_shapes.visible = mode == Hands.DRAWING and what != "door"
	_shapes.get_child(1).visible = mode == Hands.DRAWING
	for i in 3:
		_shapes.get_child(i).is_main = shape == [Drafting.PAINT, Drafting.LINE, Drafting.AREA][i]


# Moves the clock over, so the build menu doesn't cover it.
func make_way(x: float) -> void:
	_clock.position.x = MARGIN + x


# Where the corner is, so nothing else goes there.
func corner() -> Rect2:
	return _clock.get_global_rect()


# Every box of it that's showing.
func boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for one: Control in [_clock, _making, _sleep, _shapes, _line, gloom, energy, _row, _pages]:
		if one.is_visible_in_tree():
			out.append(one.get_global_rect())
	return out


func phone_button() -> ChunkyButton:
	return _pages


func clock_box() -> Control:
	return _clock


func top_of_bar() -> float:
	return _bottom.get_global_rect().position.y


# The hotbar and the Off hand, with room over them for the hint line and Sleep whether they're showing or not, so whatever
# keeps clear of it never moves as they come and go.
func bar_room() -> Rect2:
	var row := _row.get_global_rect()
	var over := (_sleep.get_combined_minimum_size().y + STACKED) * 2.0
	return Rect2(row.position - Vector2(0.0, over), row.size + Vector2(0.0, over))
