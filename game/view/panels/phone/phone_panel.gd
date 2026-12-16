class_name PhonePanel
extends ChunkyPanel

# The phone in my pocket: a home screen of apps, and whichever one I've got open. P brings it back where I left it.

signal closed
# Business wants me to click where someone on staff works.
signal pick(name: String)

const HOME := ""
const DELIVERY := "delivery"
const BUSINESS := "business"
const CONTACTS := "contacts"
const PARKING := "parking"
# In the order they're on the home screen.
const APPS := {
	DELIVERY: {"name": "Delivery", "icon": "truck"},
	BUSINESS: {"name": "Business", "icon": "shop"},
	CONTACTS: {"name": "Contacts", "icon": "contacts"},
	PARKING: {"name": "Parking", "icon": "parking"},
}
const SCREEN_WIDTH := 330.0
# How tall the glass gets when there's room.
const TALLEST := 460.0
const BODY := Color("26222e")
const EDGE := Color("6b6178")
const GLASS := Color("1e2a3a")

# Where it was last left, while the game's open.
static var last_app := HOME

var app := HOME
var _clock := Chunky.label("")
var _money := Chunky.label("")
var _holder := Chunky.stack([], 0)
var _scroll := ChunkyScroll.new(_holder)
var _shown: Control = null
# What room there is on screen, which Main says. Otherwise the whole window.
var room := Vector2.INF


func _init(open_on := HOME) -> void:
	var slot := Slot.new()
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var screen := ChunkyPanel.new([Chunky.stack([Chunky.row([_clock, _money], 8), _scroll], 10)], 10.0)
	screen.fill = GLASS
	screen.line = EDGE
	_holder.custom_minimum_size.x = SCREEN_WIDTH
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "P"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	super([slot, screen, close], 12.0, 10)
	fill = BODY
	line = EDGE
	show_app(open_on)


# Opens an app, or the home screen.
func show_app(which: String) -> void:
	app = which if APPS.has(which) else HOME
	last_app = app
	if _shown != null:
		_holder.remove_child(_shown)
		_shown.queue_free()
	match app:
		DELIVERY:
			_shown = DeliveryApp.new()
		CONTACTS:
			_shown = ContactsApp.new()
		PARKING:
			_shown = ParkingApp.new()
		BUSINESS:
			var business := BusinessApp.new()
			business.pick.connect(func(name): pick.emit(name))
			_shown = business
		_:
			_shown = _home_screen()
	if _shown.has_signal("back"):
		_shown.back.connect(show_app.bind(HOME))
	_holder.add_child(_shown)
	_scroll.scroll_vertical = 0
	refresh()


func delivery() -> DeliveryApp:
	return _shown as DeliveryApp


func business() -> BusinessApp:
	return _shown as BusinessApp


func contacts() -> ContactsApp:
	return _shown as ContactsApp


func parking() -> ParkingApp:
	return _shown as ParkingApp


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
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return Chunky.stack([grid], 0)


# A title, with a way back, at the top of every app.
static func head(title: String, on_back: Callable) -> Control:
	var words := Chunky.label(title, Chunky.TITLE)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([ChunkyButton.new([{"words": "Back"}], on_back), words], 10)


# Lines of words as wide as the screen. They don't stretch with what's beside them, so nothing that's once been wider
# holds the screen wide.
static func words(text: String, size := Brush.WORDS - 1, color := Chunky.FAINT, width := SCREEN_WIDTH) -> PixelLabel:
	var out := Chunky.paragraph(text, width, size, color)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return out


# How wide what's on the screen wants to be. Never more than SCREEN_WIDTH, if it all fits.
func screen_width() -> float:
	return _holder.get_combined_minimum_size().x


# As tall as it can be in room, and no taller: the screen scrolls past that.
func fit(within: Vector2) -> void:
	var others := get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	# The glass is the same height on every app, so it's always an upright handset.
	_scroll.fills = true
	_scroll.at_most = clampf(within.y - others, 80.0, TALLEST)


func _process(_delta: float) -> void:
	if not Session.is_in():
		return
	fit(room if room.is_finite() else get_viewport_rect().size - Vector2.ONE * Hud.MARGIN * 2.0)
	refresh()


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


# The earpiece, at the top.
class Slot extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(56.0, 8.0)

	func _draw() -> void:
		Brush.new(self).box(Rect2(Vector2.ZERO, size), PhonePanel.EDGE, PhonePanel.EDGE)


# One app on the home screen: a big icon with its name under it.
class AppTile extends BaseButton:
	const WIDE := 100.0
	const PAD := 10.0
	const ICON_SCALE := 2.0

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
