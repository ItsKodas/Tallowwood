class_name BuyCard
extends ChunkyPanel

# A closer look at what's on a display in town, to buy it: its picture, its name, where Bert's things came from or what Lorna's
# do, the price, whether it fits in your bag or comes on tomorrow's town pallet, what you've got and tonight's wages, then Buy
# or Leave it. The money goes red when buying it would leave less than the wages, though Buy still works. With no room in your
# bag, Buy becomes Put it on the pallet, though never for Ray's, Col's or Dot's phone stock, which only ever goes home in the
# bag. Seeds and anything else that stacks have a count beside the price, up to a stack or what fits, and Buy says how many
# for how much. Whatever else the host says no with shows in red.
#
# Each Buy carries an ask, made fresh as the card opens and after each answer. Buy asks once and waits: with no answer after
# ANSWER_WAIT it can be pressed again, and sends the same ask, so the host answers it once and nobody's charged twice.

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
const BUY_MANY := "Buy %d for $%d"
const PHONE_STOCK := "Carry it home, no delivery fee"
const ANSWER_WAIT := 5.0
const NO_ANSWER := "No answer yet. Try again?"
const TO_PALLET := "Put it on the pallet"
const LEAVE := "Leave it"

# Which display, and what was on it when the card opened.
var display: int
var item: String
# Whether Buy asks for it on the pallet.
var deliver := false
var buy_button: ChunkyButton
var leave_button: ChunkyButton
# How many to buy, for phone stock that stacks. null for anything else.
var count_box: KeepBox
var many: int:
	get:
		return count_box.many if count_box != null else 1
# This Buy's id for the host. The same until the host answers it.
var ask := 0
# Buy's been pressed and the host hasn't answered yet. Only waiting lasts past ANSWER_WAIT, so the ask stays the same.
var waiting := false
# Buy's been pressed, and can't be again until the host answers or ANSWER_WAIT has gone by.
var is_asking := false
# What it cost as Buy was pressed, for as many as the count said: buying a mould can change what the next one costs.
var paid := 0
var _price: PixelLabel
var _money: PixelLabel
var _why: PixelLabel
var _asked_for := 0.0
# Which side of the screen it sits on, away from me: 1 right, -1 left, or 0 until Main's placed it.
var side := 0


func _init(display_id: int) -> void:
	display = display_id
	item = TownFolk.ware_of(Session.state, display)
	ask = _new_ask()
	var picture := _BigIcon.new(Icons.texture(item))
	# The name and the price beside the picture, with the count if there is one, and the rest under it, Bert's line in grey.
	var lines := lines_for(item, TownTrade.price(Session.state, item))
	var price: String = lines.filter(func(line: String): return line.begins_with("$"))[0]
	var story := story_of(item)
	_price = Chunky.label(price, Brush.WORDS + 2, PlainLook.HIGHLIGHT)
	var price_row: Array = [_price]
	if TownStock.is_phone_stock(item) and Bag.stack_of(item) > 1:
		count_box = KeepBox.new()
		count_box.least = 1
		count_box.most = clampi(Carry.room_for(Session.state.people[Session.me], item), 1, Bag.stack_of(item))
		count_box.many = 1
		count_box.is_shared = false
		count_box.hide_tips()
		count_box.stepped.connect(func(_many: int):
			_write_buy()
			refresh())
		price_row[0].size_flags_vertical = Control.SIZE_SHRINK_CENTER
		price_row.append(count_box)
	var head := Chunky.row([picture, Chunky.stack([Chunky.paragraph(lines[0], NAME_WIDTH, Chunky.TITLE),
		Chunky.row(price_row, 12)], 8)], 14)
	var parts: Array = [head]
	for line: String in lines.slice(1):
		if line != price:
			parts.append(Chunky.paragraph(line, WIDTH, Brush.WORDS - 1 if line == story else Brush.WORDS, Chunky.FAINT if line == story else Brush.LIGHT))
	_money = Chunky.paragraph("", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
	parts.append(_money)
	_why = Chunky.paragraph("", WIDTH, Brush.WORDS - 1, PlainLook.RATINGS.poor)
	_why.visible = false
	parts.append(_why)
	buy_button = ChunkyButton.new([{"words": buy_words(item, many)}], _ask)
	buy_button.is_main = true
	leave_button = ChunkyButton.new([{"words": LEAVE}, {"key": "Esc"}], func(): closed.emit())
	parts.append(Chunky.row([buy_button, leave_button], 10))
	super(parts)
	refresh()


# The card's lines, top first: its name, Bert's line for his things or what Lorna's do, the price, where it goes, and for a
# find, that there's no other. Phone stock has its name, its price, each if it stacks, what it's for (see ItemWords), and that it
# goes home in the bag.
static func lines_for(thing: String, costs := -1) -> Array:
	var out := [Things.ITEMS[thing].name]
	if costs < 0:
		costs = TownStock.price(thing)
	if TownStock.is_phone_stock(thing):
		out.append(("$%d each" if Bag.stack_of(thing) > 1 else "$%d") % TownStock.price(thing))
		if ItemWords.about(thing, Session.state) != "":
			out.append(ItemWords.in_a_line(thing, Session.state))
		out.append(PHONE_STOCK)
		return out
	if story_of(thing) != "":
		out.append(story_of(thing))
	out.append("$%d" % costs)
	if thing in Things.MOULDS:
		out.append(Bronze.goes_in(thing) if Unlocks.is_open(Session.state, "furnace") else ItemWords.NOT_YET)
	out.append(ON_PALLET if TownStock.is_big(thing) else IN_BAG)
	if TownStock.is_find(thing):
		out.append(ONE_OFF)
	return out


# Bert's line for where it came from, or for Lorna's, what it does once it's set down (its build's about), so a neon that's
# dark by day isn't taken for broken.
static func story_of(thing: String) -> String:
	var line: String = Bronze.STORIES.get(thing, TownStock.ABOUT.get(thing, {}).get("line", ""))
	return line if line != "" else Things.BUILDS.get(thing, {}).get("about", "")


# With no wages tonight, only the money.
static func money_line(money: int, wages: int) -> String:
	return MONEY % [money, wages] if wages > 0 else MONEY_ALONE % money


# Whether buying it would leave less than tonight's wages.
static func is_short(money: int, price: int, wages: int) -> bool:
	return money - price < wages


# What Buy says for many: how many for how much, for phone stock that stacks.
static func buy_words(thing: String, count: int) -> String:
	if TownStock.is_phone_stock(thing) and Bag.stack_of(thing) > 1:
		return BUY_MANY % [count, TownStock.price(thing) * count]
	return BUY


# The price of as many as the count says.
func cost() -> int:
	return TownTrade.price(Session.state, item) * many


# The money and wages as they are now, and if someone else bought it while I was looking, that it's sold. When it's me, the
# host's answer closes the card, which can come just after. Once there's money enough, it's no longer too dear.
func refresh() -> void:
	var money: int = Session.state.get("money", 0)
	if item in Things.MOULDS:
		_price.text = "$%d" % cost()
	var wages := Staff.day_cost(Session.state)
	_money.text = money_line(money, wages)
	_money.color = PlainLook.RATINGS.poor if is_short(money, cost(), wages) else Chunky.FAINT
	if says() == Orders.TOO_DEAR and money >= cost():
		say("")
	var found: Dictionary = Session.state.get("town", {}).get("found", {}).get(item, {})
	if TownFolk.ware_of(Session.state, display) != item and found.get("by", "") != Session.me:
		say(TownTrade.SOLD)
		buy_button.disabled = true


# Buy, or Put it on the pallet: asked once, until the host answers or ANSWER_WAIT goes by. Asked again while waiting, it's
# the same ask, for as many and to the same place, so the host answers it once.
func _ask() -> void:
	if is_asking:
		return
	is_asking = true
	waiting = true
	_asked_for = 0.0
	paid = cost()
	buy_button.disabled = true
	if count_box != null:
		count_box.is_locked = true
	wants.emit(display, deliver)


# With no answer after ANSWER_WAIT, Buy can be pressed again, still waiting on the same ask.
func _process(delta: float) -> void:
	if not is_asking:
		return
	_asked_for += delta
	if _asked_for >= ANSWER_WAIT:
		is_asking = false
		if says() != TownTrade.SOLD:
			buy_button.disabled = false
			say(NO_ANSWER)


# The ask's answered, or never got sent: the next Buy is a new ask, and the count can change again.
func stop_waiting() -> void:
	waiting = false
	ask = _new_ask()
	if count_box != null:
		count_box.is_locked = false


# The host's answer to Buy, however late. Bought, it closes. No room in the bag, it offers the pallet, though phone stock
# only says so. Anything else shows in red, and Buy can be pressed again, unless it's sold.
func hear(why: String) -> void:
	if why == "":
		closed.emit()
		return
	stop_waiting()
	is_asking = false
	buy_button.disabled = why == TownTrade.SOLD
	if why == TownTrade.FULL and not TownStock.is_phone_stock(item):
		deliver = true
	_write_buy()
	say(why)


func _write_buy() -> void:
	buy_button.parts = [{"words": TO_PALLET if deliver else buy_words(item, many)}]


static func _new_ask() -> int:
	return randi() & 0x3fffffff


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
