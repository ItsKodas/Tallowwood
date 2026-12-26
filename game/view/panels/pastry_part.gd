class_name PastryPart
extends VBoxContainer

# Dough, pies, pasties and sausage rolls, in the middle of the prep table's strip where the board goes (see PrepStrip). The
# row picked on the strip's list says which: a dough, or a shape whose fillings are picked here. The name and what each one's
# worth show before anything's used, so friends can call out ideas. Make tray asks the host for a tray of them raw, into my
# hands, for the oven (see Pastries). The pairings anyone's found on this land are shown for everyone.
# It never asks for more room than the board has: the strip clips it, so the strip stays the same size whatever's picked.

const SMALL := Vector2(6.0, 3.0)
const SHAPE_WORDS := {"roll": "Sausage roll", "pasty": "Pasty", "pie": "Pie"}
const FOUND_MOST := 5
const MINCE_TRAY := "%d on a tray, from a jar of fruit mince and a ball of dough. Bake them in an oven"
const PICK_WORDS := "Pick up to %d fillings, in any order. Click a picked one to take it out"

# What I last made a tray of, for making it again (Perks.AGAIN), for as long as this game's open: {shape, fillings, dough}.
static var last := {}

var id: int
var _play: Callable
# What the strip's list has picked: a dough (Pastries.DOUGHS) or a shape (Pastries.SHAPES).
var kind := "pie"
var _shape := "pie"
var _fillings: Array = []
var _crust := Pastries.BUTTER
# Whether I've picked the crust myself, so having no butter dough doesn't swap it back.
var _crust_picked := false
var _counts := {}
var _filling_buttons := {}
# Two rows of four, so they never need more room than the board has.
var _fillings_grid := GridContainer.new()
var _chosen := Chunky.row([], 3)
var _name := Chunky.label("", Brush.WORDS)
var _worth := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _takes := Chunky.label("", Brush.WORDS - 2, Chunky.FAINT)
var _found := Chunky.label("", Brush.WORDS - 2, Chunky.FAINT)
var _words := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _crust_button: ChunkyButton
var _make: ChunkyButton
var again: ChunkyButton
# What's been asked for, till the host's answered: {shape, fillings, dough}.
var _asked := {}
# How I'm going as a Baker.
var baker := TradeBar.new(Trades.BAKER)
var _said_for := 0.0
var _said := ""


func _init(build_id: int, play := Callable()) -> void:
	id = build_id
	_play = play
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Lines that could be long end in dots rather than ask for room.
	for words in [_name, _worth, _takes, _found, _words]:
		words.can_trim = true
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_found.mouse_filter = Control.MOUSE_FILTER_PASS
	_crust_button = ChunkyButton.new([{"words": ""}], _swap_crust)
	_crust_button.pad = SMALL
	_crust_button.tooltip_text = "Which dough it's made with. Plain crust is worth a little less"
	_make = ChunkyButton.new([{"words": "Make tray", "size": Brush.WORDS - 1}], _make_it)
	_make.pad = SMALL
	again = ChunkyButton.new([{"icon": "same_again"}], make_again)
	again.pad = Vector2(3.0, 3.0)
	_fillings_grid.columns = 4
	_fillings_grid.add_theme_constant_override("h_separation", 3)
	_fillings_grid.add_theme_constant_override("v_separation", 3)
	_fillings_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for filling in Pastries.FILLINGS:
		var button := ChunkyButton.new([{"icon": filling}], _add.bind(filling))
		button.pad = Vector2(3.0, 3.0)
		_filling_buttons[filling] = button
		_fillings_grid.add_child(button)
	# Beside the fillings: the ones picked, then what it's worth and takes.
	var about := Chunky.stack([_chosen, _worth, _takes], 3)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The Make button is on the top line, so it's always in the room.
	add_child(Chunky.row([_name, _crust_button, again, _make], 8))
	add_child(Chunky.row([_fillings_grid, about], 10))
	_found.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(Chunky.row([_found, baker], 8))
	add_child(_words)


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	refresh()


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)


static func _big(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


static func _list(goods: Dictionary) -> String:
	return ", ".join(goods.keys().map(func(item): return Things.some(item, goods[item])))


# The strip's list picked a dough or a shape.
func show_for(picked: String) -> void:
	kind = picked
	if Pastries.SHAPES.has(picked):
		_shape = picked
		_fillings = _fillings.slice(0, Pastries.SHAPES[picked].most)
	_said = ""
	refresh()


func is_dough() -> bool:
	return Pastries.DOUGHS.has(kind)


# Whether there's enough to hand to make one of these now: what a ball of dough takes, or any dough for a tray.
func can_make(picked: String) -> bool:
	if Pastries.DOUGHS.has(picked):
		var takes: Dictionary = Pastries.DOUGHS[picked]
		return takes.keys().all(func(item): return _counts.get(item, 0) >= takes[item])
	return Pastries.DOUGHS.keys().any(func(dough): return _counts.get(dough, 0) > 0) and (picked != Pastries.MINCE or _counts.get(Pastries.FRUIT, 0) > 0)


# Whether mince pies are worth a row: in season, or with some fruit mince to hand.
func has_mince() -> bool:
	return Pages.has_in(Session.state, Pastries.FRUIT) or _counts.get(Pastries.FRUIT, 0) > 0


# The strip calls this on changes anywhere: what's to hand, and what's been found.
func refresh() -> void:
	if not Session.state.get("builds", {}).has(id) or not Session.state.get("people", {}).has(Session.me):
		return
	# Counted from the storage the host makes the tray from (Kitchen.cooks_from), so what's lit is what will work.
	var stores: Array = Kitchen.cooks_from(Session.state, Session.state.builds[id])
	_counts.clear()
	for item in ["flour", "butter", Pastries.FRUIT] + Pastries.DOUGHS.keys() + Pastries.FILLINGS.keys():
		_counts[item] = stores.reduce(func(sum, store): return sum + Bag.count(Session.state.builds[store].slots, item),
			Carry.count(Session.state.people[Session.me], item))
	if not _crust_picked:
		_crust = "plain_dough" if _counts.butter_dough == 0 and _counts.plain_dough > 0 else Pastries.BUTTER
	var found: Array = Session.state.get("pastries_found", [])
	var named: Array = found.map(func(item): return _big(Things.ITEMS[item].one) if Things.ITEMS.has(item) else item)
	_found.text = "Found: nothing yet" if found.is_empty() \
		else "Found: %s%s" % [", ".join(named.slice(maxi(named.size() - FOUND_MOST, 0))), " and %d more" % (found.size() - FOUND_MOST) if found.size() > FOUND_MOST else ""]
	_found.tooltip_text = "Classic and loved pairings go here, for everyone" if found.is_empty() else "Found on this land:\n%s" % "\n".join(named)
	_show()


# The live preview: what it'd be called, what each is worth and what a tray takes, before anything's used.
func _show() -> void:
	var dough := is_dough()
	var is_shape := Pastries.SHAPES.has(kind)
	_fillings_grid.visible = is_shape
	_chosen.visible = is_shape
	_crust_button.visible = is_shape
	_found.visible = is_shape
	var me := Whose.id_of(Session.state, Session.me)
	baker.visible = Perks.is_open(Session.state, Trades.BAKER)
	baker.refresh()
	again.visible = Perks.has(Session.state, me, Trades.BAKER, Perks.AGAIN)
	again.disabled = last.is_empty()
	again.tooltip_text = "Same again: %s, dough and all" % _big(Things.ITEMS[Pastries.id_of(last.shape, last.fillings, last.dough != Pastries.BUTTER)].many) \
		if not last.is_empty() else "Same again: make a tray first"
	_make.parts = [{"words": "Make dough" if dough else "Make tray", "size": Brush.WORDS - 1}]
	if dough:
		_show_dough()
		return
	if kind == Pastries.MINCE:
		_show_mince()
		return
	for child in _chosen.get_children():
		child.queue_free()
	for i in _fillings.size():
		var button := ChunkyButton.new([{"icon": _fillings[i]}], _take_out.bind(i))
		button.pad = Vector2(3.0, 3.0)
		button.tooltip_text = "Take the %s out" % Pastries.FILLINGS[_fillings[i]].word
		_chosen.add_child(button)
	var most: int = Pastries.SHAPES[_shape].most
	for filling in _filling_buttons:
		var button: ChunkyButton = _filling_buttons[filling]
		button.disabled = _fillings.size() >= most
		button.tooltip_text = "%s: %d to hand" % [Things.ITEMS[filling].name, _counts.get(filling, 0)]
	_crust_button.parts = [{"words": "Butter crust" if _crust == Pastries.BUTTER else "Plain crust", "size": Brush.WORDS - 1}]
	_crust_button.tooltip_text = "Which dough it's made with. Plain crust is worth a little less. Dough to hand: %d butter, %d plain" \
		% [_counts.get("butter_dough", 0), _counts.get("plain_dough", 0)]
	var kind_of: Dictionary = Pastries.SHAPES[_shape]
	_make.tooltip_text = "%d on a tray, raw, into your hands for the oven" % kind_of.tray
	_words.text = _said if _said != "" else PICK_WORDS % most if most > 1 else "Pick its filling. Click it again to take it out"
	if _fillings.is_empty():
		_name.text = SHAPE_WORDS[_shape]
		_worth.text = "%d on a tray, with %s" % [kind_of.tray, "one filling" if most == 1 else "1 to %d fillings" % most]
		_takes.text = "Takes a ball of dough, and %d of each filling" % kind_of.uses
		_make.is_main = false
		return
	var plain := _crust != Pastries.BUTTER
	var made := Pastries.id_of(_shape, _fillings, plain)
	var pair := Pastries.pairing(_shape, _fillings)
	_name.text = _big(Things.ITEMS[made].one)
	_worth.text = "$%d each, %d on a tray%s" % [Things.ITEMS[made].price, kind_of.tray,
		". Loved: +$%d each" % pair if pair == Pastries.LOVED else ". A classic: +$%d each" % pair if pair > 0 else ""]
	var takes := Pastries.takes(_shape, _fillings, _crust)
	_takes.text = "Takes %s" % _list(takes)
	_make.is_main = takes.keys().all(func(item): return _counts.get(item, 0) >= takes[item])


func _show_dough() -> void:
	var is_butter := kind == Pastries.BUTTER
	_name.text = Things.ITEMS[kind].name
	_worth.text = "A ball makes one tray. Takes %s%s" % [_list(Pastries.DOUGHS[kind]), "" if is_butter else " and water. Its pastries are worth a little less"]
	_takes.text = "To hand: %d flour, %d butter. Dough: %d butter, %d plain" % [_counts.get("flour", 0), _counts.get("butter", 0),
		_counts.get("butter_dough", 0), _counts.get("plain_dough", 0)]
	_make.tooltip_text = "A ball of %s, into your hands" % Things.ITEMS[kind].name.to_lower()
	_make.is_main = can_make(kind)
	_words.text = _said if _said != "" else "Then pick a pie, pasty or sausage roll on the list"


func _show_mince() -> void:
	_name.text = Things.ITEMS[Pastries.MINCE].name
	_worth.text = "$%d each, %d on a tray" % [Things.ITEMS[Pastries.MINCE].price, Pastries.MINCE_TRAY]
	_takes.text = "Takes a ball of either dough and a jar of fruit mince. To hand: %d dough, %d fruit mince" \
		% [Pastries.DOUGHS.keys().reduce(func(sum, dough): return sum + _counts.get(dough, 0), 0), _counts.get(Pastries.FRUIT, 0)]
	_make.tooltip_text = "%d on a tray, raw, into your hands for the oven" % Pastries.MINCE_TRAY
	_make.is_main = can_make(kind)
	_words.text = _said if _said != "" else "Kerr's sells fruit mince in Summer, and it keeps"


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


func _make_it() -> void:
	if is_dough():
		Session.ask("dough", {"id": id, "kind": kind})
		return
	if kind == Pastries.MINCE:
		# Plain first: they're worth the same either way, and other pastries aren't.
		Session.ask("mince", {"id": id, "dough": "plain_dough" if _counts.get("plain_dough", 0) > 0 else Pastries.BUTTER})
		return
	if _fillings.is_empty():
		_say(Pastries.PICK_FILLING)
		return
	_ask({"shape": _shape, "fillings": _fillings.duplicate(), "dough": _crust})


func _ask(tray: Dictionary, action := "shape") -> void:
	_asked = tray
	Session.ask(action, {"id": id}.merged(tray))


# The last tray I made, over again, dough and all.
func make_again() -> void:
	if last.is_empty():
		return
	_ask(last, "same_again")


# The strip tells me the host made something here for me.
func made(item: String, many: int) -> void:
	if not _asked.is_empty() and item == Pastries.raw_of(Pastries.id_of(_asked.shape, _asked.fillings, _asked.dough != Pastries.BUTTER)):
		last = _asked.duplicate(true)
	_say("Into your hands: %s%s" % [Things.some(item, many), ". Bake it in an oven" if Pastries.is_raw(item) or item == Pastries.RAW_MINCE else ""])
	_sound("put_leafy", 0.45)
	refresh()


func _hear_answer(action: String, why: String) -> void:
	if action in ["dough", "shape", "same_again", "mince"] and why != "":
		_say(why)
		_sound("cant", 0.3)


func _say(words: String) -> void:
	_said = words
	_said_for = 0.0
	_show()


func _process(delta: float) -> void:
	_said_for += delta
	if _said_for > 5.0 and _said != "":
		_said = ""
		_show()


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
