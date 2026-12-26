class_name PhonePanel
extends ChunkyPanel

# The phone in my pocket: a home screen of apps, and whichever one I've got open. P brings it back where I left it.

signal closed

const HOME := ""
const DELIVERY := "delivery"
const CONTACTS := "contacts"
const PARKING := "parking"
const STORAGE := "storage"
const TAXI := "taxi"
const TREE := "tree"
const FARMING := "farming"
const TRADES := "trades"
const CALENDAR := "calendar"
# In the order they're on the home screen.
const APPS := {
	DELIVERY: {"name": "Delivery", "icon": "truck"},
	CONTACTS: {"name": "Contacts", "icon": "contacts"},
	PARKING: {"name": "Parking", "icon": "parking"},
	STORAGE: {"name": "Storage", "icon": "crate"},
	FARMING: {"name": "Farming", "icon": "lettuces"},
	TAXI: {"name": "Taxi", "icon": "taxi"},
	TREE: {"name": "Research", "icon": "research"},
	TRADES: {"name": "Trades", "icon": "trades"},
	CALENDAR: {"name": "Calendar", "icon": "calendar"},
}
# Storage, Farming, Parking, Research, Trades and Calendar turn it sideways, so what's on them has room. Every other app has it upright.
const SIDEWAYS := [PARKING, STORAGE, FARMING, TREE, TRADES, CALENDAR]
# Back and Home are drawn with dots this many times the usual size, so they're easy to hit.
const BIG_BAR := 1.5
const SCREEN_WIDTH := 330.0
# How tall the glass gets when there's room.
const TALLEST := 460.0
# Sideways, the whole phone is this share of the window, and never more than the room there is.
const WIDE_SHARE := Vector2(0.85, 0.8)
# How long it takes to turn, either way.
const TURN_SECONDS := 0.25
const BODY := Color("26222e")
const EDGE := Color("6b6178")
const GLASS := Color("1e2a3a")

# Where it was last left, while the game's open: the app, and the page in it, which the app says.
static var last_app := HOME
static var last_page: Variant = null

var app := HOME
# Whether it's turned for an app in SIDEWAYS.
var is_sideways := false
var _clock := Chunky.label("")
var _money := Chunky.label("")
var _holder := Chunky.stack([], 0)
var _scroll := ChunkyScroll.new(_holder)
var _shown: Control = null
# The home screen's apps, in order.
var _tiles := []
# Where a sideways app goes. It fills the glass and never scrolls: the wheel is the app's.
var _wide := Chunky.stack([], 0)
var _glass: VBoxContainer
var _screen: ChunkyPanel
var _slot := Slot.new()
# Back up one screen, Home, and Close along the bottom, or down the right side when it's sideways: Back at the top, Home
# in the middle and Close at the bottom.
var back_button: NavButton = ArrowButton.new(func(): go_back())
var home_button: NavButton = HomeButton.new(func(): go_home())
var close_button: ChunkyButton
var _bar := BoxContainer.new()
# Back and Close each get one end of the bar, and equal room, so Home sits in the middle.
var _back_end := BoxContainer.new()
var _close_end := BoxContainer.new()
# The earpiece, the screen and the bar, down the phone, or across it when it's sideways.
var _body := BoxContainer.new()
# How far through a turn it is, and 1 once it's done.
var _turned := 1.0
# Its size when it started turning, and which way it turns.
var _turn_from := Vector2.ZERO
var _turn_way := 0.0
# What room there is on screen, which Main says. Otherwise the whole window.
var room := Vector2.INF


func _init(open_on := HOME, resume := false) -> void:
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_glass = Chunky.stack([Chunky.row([_clock, _money], 8), _scroll, _wide], 10)
	_screen = ChunkyPanel.new([_glass], 10.0)
	_screen.fill = GLASS
	_screen.line = EDGE
	_holder.custom_minimum_size.x = SCREEN_WIDTH
	close_button = ChunkyButton.new([{"words": "Close"}, Keys.part("phone")], func(): closed.emit())
	back_button.tooltip_text = "Back (%s or Esc)" % Keys.cap("phone_back")
	for big: NavButton in [back_button, home_button]:
		big.grow = BIG_BAR
	home_button.tooltip_text = "Home"
	_back_end.add_child(back_button)
	_close_end.add_child(close_button)
	for end: BoxContainer in [_back_end, _close_end]:
		end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		end.size_flags_vertical = Control.SIZE_EXPAND_FILL
		end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_end.alignment = BoxContainer.ALIGNMENT_BEGIN
	_close_end.alignment = BoxContainer.ALIGNMENT_END
	for part in [_back_end, home_button, _close_end]:
		_bar.add_child(part)
	_bar.add_theme_constant_override("separation", 10)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", 10)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [_slot, _screen, _bar]:
		_body.add_child(part)
	super([_body], 12.0)
	fill = BODY
	line = EDGE
	_lay_out()
	show_app(open_on)
	# Got out again with the phone key: back on the page it was put away on, if that's still there.
	if resume and _shown.has_method("go_to"):
		_shown.go_to(last_page)


func _ready() -> void:
	fit(_room())


# Opens an app, or the home screen.
func show_app(which: String) -> void:
	app = which if APPS.has(which) else HOME
	last_app = app
	back_button.disabled = app == HOME
	if _shown != null:
		_shown.get_parent().remove_child(_shown)
		_shown.queue_free()
	match app:
		DELIVERY:
			_shown = DeliveryApp.new()
		CONTACTS:
			_shown = ContactsApp.new()
		PARKING:
			_shown = ParkingApp.new()
		STORAGE:
			_shown = StorageApp.new()
		FARMING:
			_shown = FarmingApp.new()
		TAXI:
			_shown = TaxiApp.new()
		TREE:
			_shown = TreeApp.new()
		TRADES:
			_shown = TradesApp.new()
		CALENDAR:
			_shown = CalendarApp.new()
		_:
			_shown = _home_screen()
	if _shown.has_signal("back"):
		_shown.back.connect(show_app.bind(HOME))
	var was_sideways := is_sideways
	is_sideways = app in SIDEWAYS
	(_wide if is_sideways else _holder).add_child(_shown)
	if is_sideways != was_sideways:
		_lay_out()
		if is_inside_tree():
			_turn()
	_scroll.scroll_vertical = 0
	refresh()


# Up one screen: an app steps up its own pages if it has them, and otherwise it's home. Nothing to do on the home screen.
func go_back() -> void:
	if app == HOME:
		return
	if _shown.has_method("go_back"):
		_shown.go_back()
	else:
		show_app(HOME)


func go_home() -> void:
	show_app(HOME)


# Put away: which page it's on, for the phone key to bring it back to.
func put_away() -> void:
	last_page = _shown.where() if _shown != null and _shown.has_method("where") else null


func delivery() -> DeliveryApp:
	return _shown as DeliveryApp


func contacts() -> ContactsApp:
	return _shown as ContactsApp


func parking() -> ParkingApp:
	return _shown as ParkingApp


func storage() -> StorageApp:
	return _shown as StorageApp


func farming() -> FarmingApp:
	return _shown as FarmingApp


func taxi() -> TaxiApp:
	return _shown as TaxiApp


func tree() -> TreeApp:
	return _shown as TreeApp


func trades() -> TradesApp:
	return _shown as TradesApp


func calendar() -> CalendarApp:
	return _shown as CalendarApp


# An app on the home screen, or null when something else is showing.
func app_tile(which: String) -> Control:
	return _tiles[APPS.keys().find(which)] if app == HOME else null


func _home_screen() -> Control:
	var tiles := []
	for which in APPS:
		tiles.append(AppTile.new(APPS[which].name, APPS[which].icon, show_app.bind(which)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for tile in tiles:
		grid.add_child(tile)
	_tiles = tiles
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return Chunky.stack([grid], 0)


# A title at the top of every app. The way back is on the phone's bar.
static func head(title: String) -> Control:
	var words := Chunky.label(title, Chunky.TITLE)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return words


# Lines of words as wide as the screen. They don't stretch with what's beside them, so nothing that's once been wider
# holds the screen wide.
static func words(text: String, size := Brush.WORDS - 1, color := Chunky.FAINT, width := SCREEN_WIDTH) -> PixelLabel:
	var out := Chunky.paragraph(text, width, size, color)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return out


# How wide what's on the screen wants to be. Never more than SCREEN_WIDTH, if it all fits.
func screen_width() -> float:
	return _holder.get_combined_minimum_size().x


# Upright, as tall as it can be in room, and no taller: the screen scrolls past that. Sideways, a share of the window.
func fit(within: Vector2) -> void:
	if is_sideways:
		custom_minimum_size = (get_viewport_rect().size * WIDE_SHARE).min(within).floor()
		return
	custom_minimum_size = Vector2.ZERO
	var others := get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	# The glass is the same height on every app, so it's always an upright handset.
	_scroll.fills = true
	_scroll.at_most = clampf(within.y - others, 80.0, TALLEST)


func _room() -> Vector2:
	return room if room.is_finite() else get_viewport_rect().size - Vector2.ONE * Hud.MARGIN * 2.0


func _process(delta: float) -> void:
	if _turned < 1.0:
		_turned = minf(_turned + delta / TURN_SECONDS, 1.0)
		_show_turn()
	if not Session.is_in():
		return
	fit(_room())
	refresh()


# Upright, or sideways with the earpiece on the left and the bar down the right. Only ever laid out one way up: words are
# never drawn turned.
func _lay_out() -> void:
	_body.vertical = not is_sideways
	_scroll.visible = not is_sideways
	_wide.visible = is_sideways
	_slot.custom_minimum_size = Vector2(Slot.SIZE.y, Slot.SIZE.x) if is_sideways else Slot.SIZE
	_bar.vertical = is_sideways
	for end: BoxContainer in [_back_end, _close_end]:
		end.vertical = is_sideways
	for part: Control in [back_button, close_button, home_button]:
		part.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slot.size_flags_horizontal = Control.SIZE_FILL if is_sideways else Control.SIZE_SHRINK_CENTER
	_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER if is_sideways else Control.SIZE_FILL
	# The bar runs the whole length of the phone either way, so its ends are the phone's ends.
	_bar.size_flags_horizontal = Control.SIZE_FILL if is_sideways else Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_FILL
	_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_sideways else Control.SIZE_FILL
	if not is_sideways:
		custom_minimum_size = Vector2.ZERO


# It's laid out the new way at once, with the glass blank, and turns a quarter about its middle while it grows or shrinks
# from the size it was. The app shows once it's still.
func _turn() -> void:
	_turn_from = size
	fit(_room())
	reset_size()
	_turn_way = PI / 2.0 if is_sideways else -PI / 2.0
	_turned = 0.0
	_show_turn()


func _show_turn() -> void:
	var is_turning := _turned < 1.0
	for part: Control in [_glass, _bar]:
		part.modulate.a = 0.0 if is_turning else 1.0
	pivot_offset = size / 2.0
	if not is_turning:
		rotation = 0.0
		scale = Vector2.ONE
		return
	# Eased, with no bounce.
	var eased := 1.0 - pow(1.0 - _turned, 3.0)
	rotation = _turn_way * (1.0 - eased)
	# A quarter turn swaps across and down, so it starts as big as it was. It grows once it's mostly turned, and shrinks
	# before it turns much, so its corners never sweep far past the window.
	var was := Vector2(_turn_from.y, _turn_from.x) / size.max(Vector2.ONE)
	var grown := pow(eased, 3.0) if is_sideways else 1.0 - pow(1.0 - eased, 3.0)
	scale = was.lerp(Vector2.ONE, grown)


# Time goes by while it's open, so it looks every frame and only writes what's changed.
func refresh() -> void:
	if not Session.is_in():
		return
	var clock := Day.words(fposmod(Session.state.hour, 24.0))
	if _clock.text != clock:
		_clock.text = clock
	var money := "$%d" % Session.state.money
	if _money.text != money:
		_money.text = money
	if _shown != null and _shown.has_method("refresh"):
		_shown.refresh()
	if app == HOME:
		var whose := Whose.id_of(Session.state, Session.me)
		app_tile(TRADES).number = Perks.to_pick_in_all(Session.state, whose) + Perks.asks(Session.state, whose).size()
	_even_ends()


# Upright, Back's end and Close's end are as wide as the wider, so Home is in the middle.
func _even_ends() -> void:
	var wide := 0.0
	if not is_sideways:
		wide = maxf(back_button.get_combined_minimum_size().x, close_button.get_combined_minimum_size().x)
	for end: BoxContainer in [_back_end, _close_end]:
		if not is_equal_approx(end.custom_minimum_size.x, wide):
			end.custom_minimum_size.x = wide


# The earpiece, at the top, or down the left side when it's sideways.
class Slot extends Control:
	const SIZE := Vector2(56.0, 8.0)

	func _init() -> void:
		custom_minimum_size = SIZE

	func _draw() -> void:
		Brush.new(self).box(Rect2(Vector2.ZERO, size), PhonePanel.EDGE, PhonePanel.EDGE)


# One app on the home screen: a big icon with its name under it, and a number in its corner when it's got something for me.
class AppTile extends BaseButton:
	const WIDE := 100.0
	const PAD := 10.0
	const ICON_SCALE := 2.0
	const NUMBER := Brush.WORDS - 2

	var number := 0:
		set(value):
			if number != value:
				number = value
				queue_redraw()
	var _name: String
	var _icon: String

	func _init(app_name: String, icon: String, on_press: Callable) -> void:
		_name = app_name
		_icon = icon
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for changed in [mouse_entered, mouse_exited]:
			changed.connect(queue_redraw)
		pressed.connect(on_press)

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _big() -> Vector2:
		return Icons.texture(_icon).get_size() * Brush.new(self).each * ICON_SCALE

	# The icon, then its name under it.
	func _fit() -> void:
		custom_minimum_size = Vector2(WIDE, ceilf(PAD + _big().y + PAD / 2.0 + Brush.words_size(_name).y + PAD))
		queue_redraw()

	func _draw() -> void:
		var brush := Brush.new(self)
		brush.box(Rect2(Vector2.ZERO, size), ChunkyButton.LIT if is_hovered() else Brush.DARK)
		var big := _big()
		var corner := Brush.snapped_on(self, Vector2((size.x - big.x) / 2.0, PAD))
		draw_texture_rect(Icons.texture(_icon), Rect2(corner, big), false)
		var words := Brush.words_size(_name)
		Brush.write(self, _name, Vector2((size.x - words.x) / 2.0, PAD + big.y + PAD / 2.0 + Brush.line_up()), Brush.LIGHT)
		if number > 0:
			var need := Brush.words_size(str(number), -1.0, NUMBER)
			var high := Brush.capital(NUMBER) + brush.each * 4.0
			var box := Rect2(Vector2(size.x - maxf(need.x + brush.each * 4.0, high) - brush.each * 2.0, brush.each * 2.0), Vector2(maxf(need.x + brush.each * 4.0, high), high))
			brush.box(box, PlainLook.HIGHLIGHT, Brush.DARK)
			Brush.write(self, str(number), Vector2(box.get_center().x - need.x / 2.0, box.get_center().y + Brush.capital(NUMBER) / 2.0), Brush.DARK, NUMBER)


# A small button on the bar, drawn in chunky pixels. The shapes are rows of dots: # is line, o is the inside.
class NavButton extends BaseButton:
	const GAP := 3.0

	# Each dot this many times its usual size, kept to whole pixels.
	var grow := 1.0:
		set(times):
			grow = times
			if is_inside_tree():
				_fit()

	# Each is a picture drawn once: its rows, and whether it sits in a box.
	var _rows: Array[String] = []
	var _boxed := false

	func _init(rows: Array[String], boxed: bool, on_press: Callable) -> void:
		_rows = rows
		_boxed = boxed
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for changed in [mouse_entered, mouse_exited, button_down, button_up]:
			changed.connect(queue_redraw)
		pressed.connect(on_press)

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _dots() -> Vector2:
		return Vector2(_rows[0].length(), _rows.size())

	func _fit() -> void:
		var each := Brush.new(self).each
		custom_minimum_size = _dots() * _dot(each) + (Vector2(GAP * 2.0, GAP) * each if _boxed else Vector2.ZERO)
		queue_redraw()

	func _dot(each: float) -> float:
		return maxf(1.0, roundf(each * grow))

	func _make_custom_tooltip(for_text: String) -> Object:
		return Brush.tip(for_text)

	func _draw() -> void:
		var brush := Brush.new(self)
		self_modulate = ChunkyButton.CANT if disabled else Color.WHITE
		var fill := ChunkyButton.LIT if is_hovered() and not disabled else Brush.DARK
		if _boxed:
			brush.box(Rect2(Vector2.ZERO, size), fill)
		var each := _dot(brush.each)
		var corner := (size - _dots() * each) / 2.0
		for y in _rows.size():
			for x in _rows[y].length():
				var dot := _rows[y][x]
				if dot == ".":
					continue
				if dot == "o" and _boxed:
					continue
				var at := Brush.snapped_on(self, corner + Vector2(x, y) * each)
				draw_rect(Rect2(at, Vector2.ONE * each), Brush.LIGHT if dot == "#" else fill)


# The arrow that points left, always, even with the phone on its side.
class ArrowButton extends NavButton:
	func _init(on_press: Callable) -> void:
		super(["...#...", "..#....", ".#.....", "#######", ".#.....", "..#....", "...#..."], true, on_press)


# A ring.
class HomeButton extends NavButton:
	func _init(on_press: Callable) -> void:
		super(["...###...", "..#ooo#..", ".#ooooo#.", "#ooooooo#", "#ooooooo#", "#ooooooo#", ".#ooooo#.", "..#ooo#..", "...###..."], false, on_press)
