class_name BuyCard
extends ChunkyPanel

# A closer look at what's on a display in town, to buy it: its picture, its name, where Bert's things came from, the price,
# whether it fits in your bag or comes on tomorrow's town pallet, what you've got and tonight's wages, then Buy or Leave it.
# With no room in your bag, Buy becomes Put it on the pallet. Whatever else the host says no with shows in red.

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


func _init(display_id: int) -> void:
	display = display_id
	item = TownFolk.ware_of(Session.state, display)
	var picture := _BigIcon.new(Icons.texture(item))
	# The name and the price beside the picture, and the rest under it, Bert's line in grey.
	var lines := lines_for(item)
	var price := "$%d" % TownStock.price(item)
	var story: String = TownStock.ABOUT[item].line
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
	buy_button = ChunkyButton.new([{"words": BUY}], func(): wants.emit(display, deliver))
	buy_button.is_main = true
	leave_button = ChunkyButton.new([{"words": LEAVE}, {"key": "Esc"}], func(): closed.emit())
	parts.append(Chunky.row([buy_button, leave_button], 10))
	super(parts)
	refresh()


# The card's lines, top first: its name, Bert's line for his things, the price, where it goes, and for a find, that there's
# no other.
static func lines_for(thing: String) -> Array:
	var out := [Things.ITEMS[thing].name]
	var about: Dictionary = TownStock.ABOUT[thing]
	if about.line != "":
		out.append(about.line)
	out.append("$%d" % about.price)
	out.append(ON_PALLET if TownStock.is_big(thing) else IN_BAG)
	if TownStock.is_find(thing):
		out.append(ONE_OFF)
	return out


static func money_line(money: int, wages: int) -> String:
	return MONEY % [money, wages]


# What Buy says after the host's answer.
static func button_after(why: String) -> String:
	return TO_PALLET if why == TownTrade.FULL else BUY


# The money and wages as they are now, and if someone else bought it while I was looking, that it's sold. When it's me, the
# host's answer closes the card, which can come just after.
func refresh() -> void:
	_money.text = money_line(Session.state.get("money", 0), Staff.day_cost(Session.state))
	var found: Dictionary = Session.state.get("town", {}).get("found", {}).get(item, {})
	if TownFolk.ware_of(Session.state, display) != item and found.get("by", "") != Session.me:
		say(TownTrade.SOLD)
		buy_button.disabled = true


# The host's answer to Buy. Bought, it closes. No room in the bag, it offers the pallet. Anything else shows in red.
func hear(why: String) -> void:
	if why == "":
		closed.emit()
		return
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
