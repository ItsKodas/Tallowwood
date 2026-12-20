class_name PastryStrip
extends ChunkyPanel

# Pies, pasties and sausage rolls at a prep table, in a strip along the bottom like the prep table's own. Make dough on the
# left, then pick a shape and its fillings in the middle: the name and what each one's worth show before anything's used, so
# friends can call out ideas. Make tray asks the host for a tray of them raw, into my hands, for the oven (see Pastries).
# The pairings anyone's found on this land are on the right, for everyone.

signal closed
# Back to the prep table's salads and the rest.
signal back

const WIDE := 1000.0
const HIGH := 190.0
const SMALL := Vector2(6.0, 3.0)
const SHAPE_WORDS := {"roll": "Sausage roll", "pasty": "Pasty", "pie": "Pie"}
const FOUND_MOST := 5
const PICK_WORDS := "Pick up to %d fillings, in any order. Click one again below to take it out"

var id: int
var _play: Callable
var _shape := "pie"
var _fillings: Array = []
var _crust := Pastries.BUTTER
# Whether I've picked the crust myself, so having no butter dough doesn't swap it back.
var _crust_picked := false
var _counts := {}
var _shape_buttons := {}
var _filling_buttons := {}
var _chosen := Chunky.row([], 3)
var _name := Chunky.label("", Brush.WORDS)
var _worth := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _takes := Chunky.paragraph("", 520.0, Brush.WORDS - 2, Chunky.FAINT)
var _words := Chunky.paragraph("", 210.0, Brush.WORDS - 2, Chunky.FAINT)
var _have := Chunky.paragraph("", 220.0, Brush.WORDS - 2, Chunky.FAINT)
var _found := Chunky.paragraph("", 210.0, Brush.WORDS - 2, Chunky.FAINT)
var _crust_button: ChunkyButton
var _make: ChunkyButton
var _said_for := 0.0


func _init(build_id: int, play := Callable()) -> void:
	id = build_id
	_play = play
	var doughs := Chunky.row([], 4)
	for kind in Pastries.DOUGHS:
		var is_butter: bool = kind == Pastries.BUTTER
		var button := ChunkyButton.new([{"icon": kind}, {"words": "Butter" if is_butter else "Plain", "size": Brush.WORDS - 1}], _make_dough.bind(kind))
		button.pad = SMALL
		button.tooltip_text = "A ball of %s, for one tray: %s%s" % [Things.ITEMS[kind].name.to_lower(), _list(Pastries.DOUGHS[kind]),
			"" if is_butter else " and water. Its pastries are worth a little less"]
		doughs.add_child(button)
	var salads := ChunkyButton.new([{"words": "Salads", "size": Brush.WORDS - 1}], func(): back.emit())
	salads.pad = SMALL
	salads.tooltip_text = "Back to salads, sandwiches, wraps and the rest"
	var left := Chunky.stack([Chunky.row([Chunky.label("Pastry"), salads], 10), Chunky.label("Make dough", Brush.WORDS - 1, Chunky.FAINT), doughs, _have], 5)
	left.custom_minimum_size.x = 230.0
	var shapes := Chunky.row([], 4)
	for shape in Pastries.SHAPES:
		var kind: Dictionary = Pastries.SHAPES[shape]
		var button := ChunkyButton.new([{"words": SHAPE_WORDS[shape], "size": Brush.WORDS - 1}], _pick_shape.bind(shape))
		button.pad = SMALL
		button.tooltip_text = "%d on a tray, with %s" % [kind.tray, "one filling" if kind.most == 1 else "1 to %d fillings" % kind.most]
		_shape_buttons[shape] = button
		shapes.add_child(button)
	_crust_button = ChunkyButton.new([{"words": ""}], _swap_crust)
	_crust_button.pad = SMALL
	_crust_button.tooltip_text = "Which dough it's made with. Plain crust is worth a little less"
	var fillings := Chunky.row([], 3)
	for filling in Pastries.FILLINGS:
		var button := ChunkyButton.new([{"icon": filling}], _add.bind(filling))
		button.pad = Vector2(3.0, 3.0)
		_filling_buttons[filling] = button
		fillings.add_child(button)
	var middle := Chunky.stack([Chunky.row([shapes, _crust_button], 12), fillings, Chunky.row([_chosen, _name], 8), _worth, _takes], 4)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_make = ChunkyButton.new([{"words": "Make tray"}], _make_tray)
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([_make, _words, _found, done], 6)
	right.custom_minimum_size.x = 210.0
	super([Chunky.row([left, middle, right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)


static func _big(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


static func _list(goods: Dictionary) -> String:
	return ", ".join(goods.keys().map(func(item): return Things.some(item, goods[item])))


# Main calls this on changes anywhere: what's to hand, and what's been found.
func refresh() -> void:
	if not Session.state.get("builds", {}).has(id) or not Session.state.get("people", {}).has(Session.me):
		return
	# Counted from the storage the host makes the tray from (Kitchen.cooks_from), so what's lit is what will work.
	var stores: Array = Kitchen.cooks_from(Session.state, Session.state.builds[id])
	_counts.clear()
	for item in ["flour", "butter"] + Pastries.DOUGHS.keys() + Pastries.FILLINGS.keys():
		_counts[item] = stores.reduce(func(sum, store): return sum + Bag.count(Session.state.builds[store].slots, item),
			Carry.count(Session.state.people[Session.me], item))
	_have.text = "To hand: %d flour, %d butter. Dough: %d butter, %d plain" % [_counts.flour, _counts.butter,
		_counts.butter_dough, _counts.plain_dough]
	if not _crust_picked:
		_crust = "plain_dough" if _counts.butter_dough == 0 and _counts.plain_dough > 0 else Pastries.BUTTER
	var found: Array = Session.state.get("pastries_found", [])
	var named: Array = found.slice(maxi(found.size() - FOUND_MOST, 0)).map(func(item): return _big(Things.ITEMS[item].one) if Things.ITEMS.has(item) else item)
	_found.text = "Found: nothing yet. Classic and loved pairings go here, for everyone" if found.is_empty() \
		else "Found: %s%s" % [", ".join(named), " and %d more" % (found.size() - FOUND_MOST) if found.size() > FOUND_MOST else ""]
	_show()


# The live preview: what it'd be called, what each is worth and what a tray takes, before anything's used.
func _show() -> void:
	for shape in _shape_buttons:
		_shape_buttons[shape].is_main = shape == _shape
	for child in _chosen.get_children():
		child.queue_free()
	for i in _fillings.size():
		var button := ChunkyButton.new([{"icon": _fillings[i]}], _take_out.bind(i))
		button.pad = Vector2(2.0, 2.0)
		button.tooltip_text = "Take the %s out" % Pastries.FILLINGS[_fillings[i]].word
		_chosen.add_child(button)
	var most: int = Pastries.SHAPES[_shape].most
	for filling in _filling_buttons:
		var button: ChunkyButton = _filling_buttons[filling]
		button.disabled = _fillings.size() >= most
		button.tooltip_text = "%s: %d to hand" % [Things.ITEMS[filling].name, _counts.get(filling, 0)]
	_crust_button.parts = [{"words": "Butter crust" if _crust == Pastries.BUTTER else "Plain crust", "size": Brush.WORDS - 1}]
	if _fillings.is_empty():
		_name.text = PICK_WORDS % most if most > 1 else "Pick its filling"
		_worth.text = ""
		_takes.text = ""
		_make.is_main = false
		return
	var plain := _crust != Pastries.BUTTER
	var made := Pastries.id_of(_shape, _fillings, plain)
	var pair := Pastries.pairing(_shape, _fillings)
	_name.text = _big(Things.ITEMS[made].one)
	_worth.text = "$%d each, %d on a tray%s" % [Things.ITEMS[made].price, Pastries.SHAPES[_shape].tray,
		". Loved: +$%d each" % pair if pair == Pastries.LOVED else ". A classic: +$%d each" % pair if pair > 0 else ""]
	var takes := Pastries.takes(_shape, _fillings, _crust)
	_takes.text = "Takes %s" % _list(takes)
	_make.is_main = takes.keys().all(func(item): return _counts.get(item, 0) >= takes[item])


func _pick_shape(shape: String) -> void:
	_shape = shape
	_fillings = _fillings.slice(0, Pastries.SHAPES[shape].most)
	_sound("tick", 0.3)
	_show()


func _add(filling: String) -> void:
	if _fillings.size() >= Pastries.SHAPES[_shape].most:
		_say(Pastries.TOO_MANY)
		return
	_fillings.append(filling)
	_sound("tick", 0.3)
	_show()


func _take_out(i: int) -> void:
	if i < _fillings.size():
		_fillings.remove_at(i)
	_show()


func _swap_crust() -> void:
	_crust = "plain_dough" if _crust == Pastries.BUTTER else Pastries.BUTTER
	_crust_picked = true
	_show()


func _make_dough(kind: String) -> void:
	Session.ask("dough", {"id": id, "kind": kind})


func _make_tray() -> void:
	if _fillings.is_empty():
		_say(Pastries.PICK_FILLING)
		return
	Session.ask("shape", {"id": id, "shape": _shape, "fillings": _fillings.duplicate(), "dough": _crust})


# Main tells me the host made something here for me.
func made(item: String, many: int) -> void:
	_say("Into your hands: %s%s" % [Things.some(item, many), ". Bake it in an oven" if Pastries.is_raw(item) else ""])
	_sound("put_leafy", 0.45)
	refresh()


func _hear_answer(action: String, why: String) -> void:
	if action in ["dough", "shape"] and why != "":
		_say(why)
		_sound("cant", 0.3)


func _say(words: String) -> void:
	_words.text = words
	_said_for = 0.0


func _process(delta: float) -> void:
	_said_for += delta
	if _said_for > 5.0 and _words.text != "":
		_words.text = ""


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
