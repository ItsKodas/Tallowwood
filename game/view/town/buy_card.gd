class_name BuyCard
extends ChunkyPanel

# A closer look at what's on a display in town, to buy it: its picture, its name, where Bert's things came from or what Lorna's
# do, the price, whether it fits in your bag or comes on tomorrow's town pallet, what you've got and tonight's wages, then Buy
# or Leave it. The money goes red when buying it would leave less than the wages, though Buy still works. With no room in your
# bag, Buy becomes Put it on the pallet. Whatever else the host says no with shows in red. Buy asks once, and waits for the
# host's answer before it can be pressed again.

signal closed
# Buy, or Put it on the pallet: deliver is whether it's to go on the pallet.
signal wants(display: int, deliver: bool)

const WIDTH := 330.0
# The picture's this many of the icon's own pixels to each of a panel's chunky pixels.
const BIG := 3.0
# Room for the name beside the picture: an icon's 11 pixels, BIG, and the gap.
const NAME_WIDTH := WIDTH - 90.0
const IN_BAG := "Fits in your bag"
const ON_PALLET := "Comes on tomorrow's town pallet, free"
const ONE_OFF := "One of a kind. Bert won't see another."
const MONEY := "You've got $%d. Tonight's wages: $%d."
const MONEY_ALONE := "You've got $%d."
const BUY := "Buy"
const TO_PALLET := "Put it on the pallet"
const LEAVE := "Leave it"

# Which display, and what was on it when the card opened.
var display: int
var item: String
# Whether Buy asks for it on the pallet.
var deliver := false
var buy_button: ChunkyButton
var leave_button: ChunkyButton
var _money: PixelLabel
var _why: PixelLabel
# Buy's been pressed and the host hasn't answered yet.
var is_asking := false
# Which side of the screen it sits on, away from me: 1 right, -1 left, or 0 until Main's placed it.
var side := 0


func _init(display_id: int) -> void:
	display = display_id
	item = TownFolk.ware_of(Session.state, display)
	var picture := _BigIcon.new(Icons.texture(item))
	# The name and the price beside the picture, and the rest under it, Bert's line in grey.
	var lines := lines_for(item)
	var price := "$%d" % TownStock.price(item)
	var story := story_of(item)
	var head := Chunky.row([picture, Chunky.stack([Chunky.paragraph(lines[0], NAME_WIDTH, Chunky.TITLE),
		Chunky.label(price, Brush.WORDS + 2, PlainLook.HIGHLIGHT)], 8)], 14)
	var parts: Array = [head]
	for line: String in lines.slice(1):
		if line != price:
			parts.append(Chunky.paragraph(line, WIDTH, Brush.WORDS - 1 if line == story else Brush.WORDS, Chunky.FAINT if line == story else Brush.LIGHT))
	_money = Chunky.paragraph("", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
	parts.append(_money)
	_why = Chunky.paragraph("", WIDTH, Brush.WORDS - 1, PlainLook.RATINGS.poor)
	_why.visible = false
	parts.append(_why)
	buy_button = ChunkyButton.new([{"words": BUY}], _ask)
	buy_button.is_main = true
	leave_button = ChunkyButton.new([{"words": LEAVE}, {"key": "Esc"}], func(): closed.emit())
	parts.append(Chunky.row([buy_button, leave_button], 10))
	super(parts)
	refresh()


# The card's lines, top first: its name, Bert's line for his things or what Lorna's do, the price, where it goes, and for a
# find, that there's no other.
static func lines_for(thing: String) -> Array:
	var out := [Things.ITEMS[thing].name]
	var about: Dictionary = TownStock.ABOUT[thing]
	if story_of(thing) != "":
		out.append(story_of(thing))
	out.append("$%d" % about.price)
	out.append(ON_PALLET if TownStock.is_big(thing) else IN_BAG)
	if TownStock.is_find(thing):
		out.append(ONE_OFF)
	return out


# Bert's line for where it came from, or for Lorna's, what it does once it's set down (its build's about), so a neon that's
# dark by day isn't taken for broken.
static func story_of(thing: String) -> String:
	var line: String = TownStock.ABOUT[thing].line
	return line if line != "" else Things.BUILDS.get(thing, {}).get("about", "")


# With no wages tonight, only the money.
static func money_line(money: int, wages: int) -> String:
	return MONEY % [money, wages] if wages > 0 else MONEY_ALONE % money


# Whether buying it would leave less than tonight's wages.
static func is_short(money: int, price: int, wages: int) -> bool:
	return money - price < wages


# What Buy says after the host's answer.
static func button_after(why: String) -> String:
	return TO_PALLET if why == TownTrade.FULL else BUY


# The money and wages as they are now, and if someone else bought it while I was looking, that it's sold. When it's me, the
# host's answer closes the card, which can come just after. Once there's money enough, it's no longer too dear.
func refresh() -> void:
	var money: int = Session.state.get("money", 0)
	var wages := Staff.day_cost(Session.state)
	_money.text = money_line(money, wages)
	_money.color = PlainLook.RATINGS.poor if is_short(money, TownStock.price(item), wages) else Chunky.FAINT
	if says() == Orders.TOO_DEAR and money >= TownStock.price(item):
		say("")
	var found: Dictionary = Session.state.get("town", {}).get("found", {}).get(item, {})
	if TownFolk.ware_of(Session.state, display) != item and found.get("by", "") != Session.me:
		say(TownTrade.SOLD)
		buy_button.disabled = true


# Buy, or Put it on the pallet: asked once, until the host answers.
func _ask() -> void:
	if is_asking:
		return
	is_asking = true
	buy_button.disabled = true
	wants.emit(display, deliver)


# The host's answer to Buy. Bought, it closes. No room in the bag, it offers the pallet. Anything else shows in red, and Buy
# can be pressed again, unless it's sold.
func hear(why: String) -> void:
	if why == "":
		closed.emit()
		return
	is_asking = false
	buy_button.disabled = why == TownTrade.SOLD
	if why == TownTrade.FULL:
		deliver = true
		buy_button.parts = [{"words": button_after(why)}]
	say(why)


func say(why: String) -> void:
	_why.text = why
	_why.visible = why != ""


func says() -> String:
	return _why.text if _why.visible else ""


# The ware's icon, BIG to each chunky pixel, kept whole so it stays crisp.
class _BigIcon:
	extends Control

	var _texture: Texture2D

	func _init(texture: Texture2D) -> void:
		_texture = texture
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _fit() -> void:
		custom_minimum_size = _texture.get_size() * Pixels.of(self) * BIG
		queue_redraw()

	func _draw() -> void:
		draw_texture_rect(_texture, Rect2(Vector2.ZERO, custom_minimum_size), false)
