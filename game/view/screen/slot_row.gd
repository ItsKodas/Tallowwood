class_name SlotRow
extends Control

# Slots with a picture and a number in each, for the hotbar, the backpack and storage. Clicking one says which. Dragging
# starts a drag for SlotDrag if anything's listening for it, and otherwise says both ends once it's let go.

signal clicked(slot: int, is_right: bool)
signal dragged(from: int, to: int)
signal drag_started(slot: int)
# Shift or Ctrl + click, to send a stack straight across. Only if anything's listening: otherwise it's a click, where
# Shift and Ctrl say how many.
signal quick_clicked(slot: int)

# How far the mouse moves with the button down before it's a drag, in chunky pixels.
const DRAG_AFTER := 3.0

# In chunky pixels.
const CELL := 19
const GAP := 1
const ICON := 13
# The water bar on a can's slot: in this far from each side, and this far up from the bottom, in chunky pixels.
const WATER_IN := 4
const WATER_UP := 2
const WATER_COLOR := Color("5f9fe0")
# The bright fridge mark's cold blue, apart from the salmon of StorageMap.STRAY.
const BRIGHT_MARK := Color("7fd0ff")
# The hotbox's bright flame mark: orange round a yellow core, as Sparks.flames burn.
const FLAME := Color("f58f34")
const FLAME_CORE := Color("fdd97a")
# Its pixels, 3 by 4 from the top left: a tip, then wider, with the core low down where a flame burns hottest.
const FLAME_PIXELS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(2, 2), Vector2i(0, 3), Vector2i(2, 3)]
const FLAME_CORE_PIXELS := [Vector2i(1, 2), Vector2i(1, 3)]
# A faint mark is see-through, so it's there without shouting.
const FAINT_ALPHA := 0.5
# Between the slots and a tip right above them.
const TIP_GAP := 2
# Over a stack with food of more than one age in it, whose bar is for what goes off first.
const MIXED := "First to go: %d."
const REST := "The rest last longer."
# The wisp over hot food: pale and a little see-through.
const WISP := Color(0.94, 0.93, 0.9, 0.8)

var slots := []:
	set(value):
		if slots != value:
			var is_resized: bool = value.size() != slots.size()
			slots = value
			_next_hot = _soonest_hot()
			# So the words under the mouse keep up.
			if _under >= 0:
				_look_at(_under if _under < slots.size() else -1)
			# A bigger backpack, worn while it's open.
			if is_resized:
				_fit()
			queue_redraw()
# The one in my hand, or -1.
var chosen := -1:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
# What picks each one, written in its corner, or none.
var keys := []
# What pointing at an empty one says, or nothing.
var empty_tip := ""
# What a tip that has to go over the mouse goes above, or null for only the slot: the HUD's hint line and Sleep are over the hotbar.
var tips_above: Control = null
# Which of mine these are: "bar" or "pack".
var list := "bar"
# The one being dragged out, drawn faded, or -1.
var faded := -1:
	set(value):
		if faded != value:
			faded = value
			queue_redraw()
# Slots from here on can only be emptied, or -1 if they all work.
var usable := -1:
	set(value):
		if usable != value:
			usable = value
			queue_redraw()

# How much water I have, shown along the bottom of any slot with a watering can in it, or -1 for none.
var water := -1:
	set(value):
		if water != value:
			water = value
			queue_redraw()

# How much I can hold, which is that bar when it's full.
var water_most := Water.CAN_HOLDS:
	set(value):
		if water_most != value:
			water_most = value
			queue_redraw()

# How many drinks are in my bottle, shown the same way in any slot with one in it, or -1 for none.
var sips := -1:
	set(value):
		if sips != value:
			sips = value
			queue_redraw()

# Where this row keeps things, for the food in it: "fridge", "hotbox", "shelf" (any other storage), or "" for hands, the
# hotbar, the backpack and the Storage app.
var place := "":
	set(value):
		if place != value:
			place = value
			queue_redraw()

# The plate in hand shown here, {cold_at, dries} as in Hot.out_of_hotbox, set by the HUD, or {}. While it's set, a hot dish's
# stage, wisp and words go by it, and the row is redrawn each second on the cook clock.
var warm := {}:
	set(value):
		if warm != value:
			warm = value
			if _under >= 0 and _under < slots.size():
				_look_at(_under)
			queue_redraw()

# Set when this storage is in a shop's zone: the Stocker never fills fridges, so a mark there stays faint.
var in_shop := false:
	set(value):
		if in_shop != value:
			in_shop = value
			queue_redraw()

# A fridge's row: food keeps longer in there, and says so.
var in_fridge: bool:
	get:
		return place == "fridge"

var columns: int:
	set(value):
		if columns != value:
			columns = value
			_fit()

static var _spots := {}
var _pressed := -1
var _pressed_at := Vector2.ZERO
var _under := -1
# The tip that's up, or the last one that was: a PixelLabel or a FoodTip.
var _tip: Control = null
var _hour := -1
# The soonest a hot stack shown here dries out, so its wisp, colour and words change then, not at the next hour.
var _next_hot := INF
# The cook clock's second last drawn, while a plate in hand is shown, and this PC's own, which its wisp swaps sides by.
var _cook_second := -1
var _own_second := -1


func _init(across: int) -> void:
	columns = across
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(_look_at.bind(-1))


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# Food crosses into "use it today" and "on the turn" as the clock runs, and hot food dries out, so the look and the words
# follow it.
func _process(_delta: float) -> void:
	var hour := floori(Ages.now)
	var second := floori(Ages.cook_now) if not warm.is_empty() else -1
	var own := floori(Main.land_clock) if not warm.is_empty() else -1
	if hour == _hour and Ages.now < _next_hot and second == _cook_second and own == _own_second:
		return
	_hour = hour
	_cook_second = second
	_own_second = own
	_next_hot = _soonest_hot()
	queue_redraw()
	if _under >= 0 and _under < slots.size():
		_look_at(_under)


# The hour the first hot stack here that's still hot dries out, or INF.
func _soonest_hot() -> float:
	var out := INF
	for slot in slots:
		if slot != null and Dishes.is_hot(slot.item) and Hot.slot_is_hot(slot):
			out = minf(out, float(slot.hot))
	return out


func fit_to(count: int) -> void:
	slots = Bag.empty(count)
	_fit()


func _fit() -> void:
	if is_inside_tree():
		var rows := ceili(float(slots.size()) / columns)
		custom_minimum_size = (Vector2(columns, rows) * (CELL + GAP) - Vector2.ONE * GAP) * Pixels.of(self)
		queue_redraw()


# How wide it is with this many slots across.
func wide_with(across: int) -> float:
	return (across * (CELL + GAP) - GAP) * Pixels.of(self)


func rect_of(slot: int) -> Rect2:
	var each := Pixels.of(self)
	return Rect2(Vector2(slot % columns, slot / columns) * (CELL + GAP) * each, Vector2.ONE * CELL * each)


func global_rect_of(slot: int) -> Rect2:
	return get_global_transform() * rect_of(slot)


func slot_at(at: Vector2) -> int:
	for i in slots.size():
		if rect_of(i).has_point(at):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look_at(slot_at(event.position))
		if _pressed != -1 and event.button_mask & MOUSE_BUTTON_MASK_LEFT and event.position.distance_to(_pressed_at) > DRAG_AFTER * Pixels.of(self) and drag_started.has_connections():
			var slot := _pressed
			_pressed = -1
			if slots[slot] != null:
				drag_started.emit(slot)
	if not event is InputEventMouseButton or not event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	accept_event()
	var slot := slot_at(event.position)
	if event.pressed:
		_pressed = slot
		_pressed_at = event.position
	else:
		if slot != -1 and slot == _pressed and (event.shift_pressed or event.ctrl_pressed) and event.button_index == MOUSE_BUTTON_LEFT and quick_clicked.has_connections():
			quick_clicked.emit(slot)
		elif slot != -1 and slot == _pressed:
			clicked.emit(slot, event.button_index == MOUSE_BUTTON_RIGHT)
		# Rows that drag with the mouse move things through that instead.
		elif slot != -1 and _pressed != -1 and not drag_started.has_connections():
			dragged.emit(_pressed, slot)
		_pressed = -1
	queue_redraw()


func _look_at(slot: int) -> void:
	var is_still := slot == _under or slot == -1
	_under = slot
	tooltip_text = "" if slot == -1 else empty_tip if slots[slot] == null else _tip_of(slots[slot])
	if is_still:
		_redo_tip()
	queue_redraw()


# What's under the mouse changed while its tip was up. Words are swapped for the new ones, and food's keep up by themselves (FoodTip).
# Going from one to the other, or to nothing, the tip goes, till the mouse moves again.
func _redo_tip() -> void:
	if not is_instance_valid(_tip) or not _tip.is_inside_tree() or _tip.get_window() == get_window():
		return
	var is_food := not left_under().is_empty()
	if tooltip_text == "" or is_food != _tip is FoodTip:
		# Never straight away: this is often the mouse leaving me, and if it's going onto the tip, hiding that part way through crashes
		# the engine (Godot 4.8 keeps hold of the window under the mouse). So does taking anything with a tip out of the tree from
		# mouse_exited or mouse_entered.
		_tip.get_window().hide.call_deferred()
	elif not is_food and _tip.text != tooltip_text:
		_tip.text = tooltip_text
		_tip.get_window().reset_size()
		_lift.call_deferred(_tip)


func _tip_of(stack: Dictionary) -> String:
	var tip: String = "Hammer" if stack.item == Things.HAMMER else Things.ITEMS[stack.item].name
	if Dishes.is_hot(stack.item) and not warm.is_empty():
		tip += "\n" + Hot.plate_words(warm)
	# A hot dish with nothing to say how hot it is says nothing, rather than that it's cold.
	elif Dishes.is_hot(stack.item) and not stack.has("hot"):
		pass
	elif Ages.is_food(stack.item) or Ages.is_waste(stack.item):
		tip += "\n" + Ages.words(stack, place, in_shop)
	else:
		tip = ItemWords.under(tip, stack.item, Session.state, Session.me)
	return tip


# The stage of a slot's food, 0 for anything that isn't food.
func stage_of(slot: Dictionary) -> int:
	if Dishes.is_hot(slot.item) and not warm.is_empty():
		return 0 if Hot.plate_is_hot(warm) else 1
	return Ages.stage(slot, in_fridge) if Ages.is_food(slot.item) else 0


# Whether the food in a slot is hot, so it steams: a plate in hand by warm, and a hotbox's stack by its hot.
func is_hot_at(slot: int) -> bool:
	var stack: Variant = slots[slot]
	if stack == null or not Dishes.is_hot(stack.item):
		return false
	return Hot.plate_is_hot(warm) if not warm.is_empty() else Hot.slot_is_hot(stack)


# What the picture in a slot is drawn with: tinted by how old its food is, plain for anything else.
func colour_for(slot: Dictionary) -> Color:
	return tint_of(stage_of(slot))


# The corner mark of a slot: 0 for none, 1 faint, 2 bright. Food that keeps best somewhere gets one; it's bright when it's in
# a back-store storage slot that isn't that place: in a shop's storage nobody can act on it, so it's faint.
static func mark_of(slot: Variant, at: String, in_shop := false) -> int:
	if slot == null:
		return 0
	var best := Ages.best_place(slot.item)
	if best == "":
		return 0
	return 2 if at != "" and at != best and not in_shop else 1


# What a food's picture is coloured by, as it ages: 0 fresh, 1 use it today, 2 on the turn, 3 rotten.
static func tint_of(stage: int) -> Color:
	if stage == 1:
		return Color(0.86, 0.84, 0.72)
	if stage == 2:
		return Color(0.72, 0.62, 0.48)
	return Color.WHITE


# Three dark specks on a food that's on the turn, in picture pixels, fixed by the item so they never flicker, and only ever
# on the food itself.
static func spots_of(item: String) -> Array:
	if _spots.has(item):
		return _spots[item]
	var image := Icons.texture(item).get_image()
	var on := []
	for y in range(2, ICON - 2):
		for x in range(2, ICON - 2):
			if image.get_pixel(x, y).a > 0.0:
				on.append(Vector2i(x, y))
	var out := []
	var seed := item.hash()
	while out.size() < 3 and not on.is_empty():
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		out.append(on.pop_at((seed >> 8) % on.size()))
	_spots[item] = out
	return out


func _draw() -> void:
	var brush := Brush.new(self)
	for i in slots.size():
		var rect := rect_of(i)
		var is_spare := usable >= 0 and i >= usable
		brush.box(rect, ChunkyButton.LIT if i == _under else Brush.DARK.darkened(0.3) if is_spare else Brush.DARK, PlainLook.HIGHLIGHT if i == chosen else Brush.LIGHT if i == _under else PlainLook.FAINT.darkened(0.6 if is_spare else 0.35))
		if slots[i] != null:
			var corner := rect.position + Vector2.ONE * (CELL - ICON) / 2.0 * brush.each
			var tint := colour_for(slots[i])
			if i == faded:
				tint.a = 0.3
			brush.picture(Icons.texture(slots[i].item), corner, tint)
			if stage_of(slots[i]) == 2:
				_draw_spots(slots[i].item, corner, brush.each, tint.a)
			if i != faded and is_hot_at(i):
				_draw_wisp(rect, brush.each)
		# On top, so a picture never hides part of it.
		if i < keys.size():
			brush.words(keys[i], rect.position + Vector2(4.0, 5.0) * brush.each, Brush.WORDS - 4, Chunky.FAINT)
		if slots[i] == null or i == faded:
			continue
		if water >= 0 and slots[i].item in Things.CANS:
			_draw_water(rect, brush.each, float(water) / water_most)
		if sips >= 0 and slots[i].item == Things.BOTTLE:
			_draw_water(rect, brush.each, float(sips) / Water.BOTTLE_HOLDS)
		if Bag.stack_of(slots[i].item) > 1 and slots[i].item != Things.HAMMER:
			var text := str(slots[i].count)
			var wide := Brush.words_size(text).x
			brush.words(text, rect.end - Vector2(wide / 2.0 + brush.each * 1.5, brush.each * 4.0))
		var mark := mark_of(slots[i], place, in_shop)
		if mark > 0:
			_draw_mark(rect, brush.each, mark, Ages.best_place(slots[i].item))


# Where the food keeps best, 3 by 4 pixels in the top right corner a pixel in from the border: for "hotbox" a flame, and
# otherwise a tiny fridge, a door with a line across it. Bright at level 2, faint at 1.
func _draw_mark(rect: Rect2, each: float, level: int, best: String) -> void:
	var corner := Vector2(rect.end.x - 5.0 * each, rect.position.y + 2.0 * each)
	if best == "hotbox":
		var colours := flame_colours(level)
		for pixel in FLAME_PIXELS:
			draw_rect(Rect2(corner + Vector2(pixel) * each, Vector2.ONE * each), colours[0])
		for pixel in FLAME_CORE_PIXELS:
			draw_rect(Rect2(corner + Vector2(pixel) * each, Vector2.ONE * each), colours[1])
		return
	var colour := BRIGHT_MARK if level == 2 else faint_mark()
	draw_rect(Rect2(corner, Vector2(3, 4) * each), colour)
	draw_rect(Rect2(corner + Vector2(0, 1) * each, Vector2(3, 1) * each), Color(Brush.DARK, 0.7))


# What every faint mark is drawn in: a see-through grey, so a mark where the food should be stays quiet.
static func faint_mark() -> Color:
	return Color(PlainLook.FAINT, FAINT_ALPHA)


# The flame's [outside, core]: orange round yellow when bright, the faint grey when faint, like the fridge.
static func flame_colours(level: int) -> Array:
	return [FLAME, FLAME_CORE] if level == 2 else [faint_mark(), faint_mark()]


# Steam off hot food: two pale pixels above the picture, one up and to the side of the other, swapping sides each game hour so
# it reads as rising, and each second for a plate in hand. That's by this PC's own clock, which stops while the game's paused:
# a client's cook clock can step back a little when the host's reading arrives, and the wisp needn't keep time with anyone
# else's. The HUD's plates box draws the same.
func _draw_wisp(rect: Rect2, each: float) -> void:
	var tick := floori(Main.land_clock) if not warm.is_empty() else floori(Ages.now)
	var side := 1 if posmod(tick, 2) == 0 else -1
	var middle := rect.position + Vector2(floorf(CELL / 2.0), 0.0) * each
	draw_rect(Rect2(middle + Vector2(0, 2) * each, Vector2.ONE * each), WISP)
	draw_rect(Rect2(middle + Vector2(side, 1) * each, Vector2.ONE * each), WISP)


# Dark specks on top of the picture, each one of its own pixels.
func _draw_spots(item: String, corner: Vector2, each: float, alpha: float) -> void:
	for spot in spots_of(item):
		draw_rect(Rect2(corner + Vector2(spot) * each, Vector2.ONE * each), Color(0.24, 0.15, 0.09, alpha))


# A small blue bar along the bottom, under the picture, as full as the can, in a dark groove.
func _draw_water(rect: Rect2, each: float, part: float) -> void:
	var long := CELL - WATER_IN * 2
	var full := roundi(long * clampf(part, 0.0, 1.0))
	var corner := rect.position + Vector2(WATER_IN, CELL - WATER_UP) * each
	draw_rect(Rect2(corner - Vector2.ONE * each, Vector2(long + 2, 2) * each), Brush.DARK.darkened(0.5))
	if full > 0:
		draw_rect(Rect2(corner, Vector2(full, 1) * each), WATER_COLOR)


# How long the food under the mouse has left, for its bar, and its name, or {} if it has no time to show.
func left_under() -> Dictionary:
	var stack: Variant = slots[_under] if _under >= 0 and _under < slots.size() else null
	if stack == null or not Ages.is_food(stack.item):
		return {}
	var left := Hot.plate_left(warm) if Dishes.is_hot(stack.item) and not warm.is_empty() else Ages.left(stack, place, in_shop)
	if left.is_empty():
		return {}
	# Lots as old as each other are only different friends' food.
	var lots := Bag.lots_of(stack)
	var first := lots.filter(func(lot): return Ages.as_fresh(stack.item, lots[0], lot))
	if first.size() < lots.size():
		var many: int = first.reduce(func(sum, lot): return sum + lot.count, 0)
		left.advice = "%s %s" % [MIXED % many, left.advice if left.advice != "" else REST]
	var good := Trades.how_many(lots)
	if good != "":
		left.advice = good if left.advice == "" else "%s %s" % [good, left.advice]
	return left.merged({"name": Trades.named(Things.ITEMS[stack.item].name, lots)})


func _make_custom_tooltip(for_text: String) -> Object:
	_tip = Brush.tip(for_text) if left_under().is_empty() else FoodTip.new(left_under)
	_tip.ready.connect(_lift.bind(_tip), CONNECT_DEFERRED)
	return _tip


# With no room under the mouse, as on the hotbar, a tip goes over it, where it'd cover the tops of the slots along from this one. So
# it goes right above them, and above anything in tips_above.
func _lift(tip: Control) -> void:
	var window := tip.get_window()
	if _under < 0 or _under >= slots.size() or window == get_window():
		return
	# Longer words can take one past the right edge.
	window.position.x = clampi(window.position.x, 0, maxi(floori(get_viewport_rect().size.x) - window.size.x, 0))
	var slot_top := floori(global_rect_of(_under).position.y)
	var top := slot_top if tips_above == null else mini(slot_top, floori(tips_above.global_position.y))
	if window.position.y < slot_top and window.position.y + window.size.y > top - TIP_GAP:
		window.position.y = maxi(top - window.size.y - TIP_GAP, 0)
