class_name SeedList
extends HBoxContainer

# The Farming app's list of seeds that are running low (SeedOrders): how many there are of each and how long they'll last, with about a
# week's worth picked to order, which I can change. How they come, what it costs and the tick for staff to do it are beside it. Nothing's
# paid until it's ordered.

# Ordered, or left for today: the list's done with.
signal done

const TITLE := "Seeds running low"
const PLENTY := "No seeds are running low"
const HOW := "Your phone buzzes when a field's seeds are down to two days' worth. Pick them here and Dot's brings them."
const LASTS := "%d here, %s"
const NOT_TODAY := "Not today"
const ORDER := "Order from Dot's"
const STAFF := "Let staff order without asking"
const STAFF_HOW := "About a week's worth of what they plant. Never tonight's wages, or more than half of what's left."
const STAFF_WAIT := "They won't order more till their last pallet's empty."
const BOX := ["wwwwwwwww", "w.......w", "w.......w", "w.......w", "w.......w", "w.......w", "w.......w", "w.......w", "wwwwwwwww"]
const TICKED := ["wwwwwwwww", "w......gw", "w.....ggw", "w....gg.w", "wg..gg..w", "wgggg...w", "w.gg....w", "w.......w", "wwwwwwwww"]
const WORDS := StorageApp.WORDS
const INNER := StorageApp.INNER
const NOTE_SECONDS := 4.0
const ANY_MONEY := 1 << 40

var way := Pages.STANDARD
# {seed: KeepBox}
var boxes := {}
var way_buttons := {}
var order_button := ChunkyButton.new([{"words": ORDER}], _order, true)
var not_today_button := ChunkyButton.new([{"words": NOT_TODAY}], _not_today)
var staff_button := ChunkyButton.new([], _flip_staff)
# How it asks the host.
var ask := func(action: String, args: Dictionary) -> void: Session.ask(action, args)

var _title := Chunky.label(PLENTY)
var _how := PhonePanel.words(HOW, WORDS)
var _rows := Chunky.stack([], 8)
var _sum := Chunky.label(" ")
var _why := PhonePanel.words(" ", WORDS, Chunky.FAINT, INNER)
var _staff_how := PhonePanel.words(STAFF_HOW, WORDS, Chunky.FAINT, INNER)
var _buying := Chunky.stack([], 8)
# Between them and the tick for staff, while there's something to buy.
var _room := Control.new()
# {seed: what says how long it'll last}
var _lasts := {}
var _is_ticked: Variant = null
# I've ordered, and haven't heard back.
var _has_asked := false
# Why the host wouldn't, and how much longer it shows.
var _refusal := ""
var _refusal_left := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ChunkyScroll.new(_rows)
	scroll.at_most = 0.0
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := Chunky.stack([_title, _how, scroll], 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(left)
	for how: String in [Pages.STANDARD, Pages.EXPRESS]:
		var button := ChunkyButton.new([], func(): way = how)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		way_buttons[how] = button
		_buying.add_child(button)
	for part in [_sum, _why, order_button, not_today_button]:
		_buying.add_child(part)
	var staff := Chunky.stack([staff_button, _staff_how], 6)
	_room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := ChunkyPanel.new([_buying, _room, staff], StorageApp.PAD, 8)
	side.custom_minimum_size.x = StorageApp.WIDE
	side.line = PhonePanel.EDGE
	add_child(side)


func _ready() -> void:
	Session.answered.connect(_hear_answer)


func _exit_tree() -> void:
	Session.answered.disconnect(_hear_answer)


func _process(delta: float) -> void:
	_refusal_left = maxf(_refusal_left - delta, 0.0)


static func low() -> Dictionary:
	return Session.state.get("seeds_low", {}) if Session.is_in() else {}


# "about a day's worth", for some that's low.
static func lasts(one: Dictionary) -> String:
	var days: float = one.have / one.a_day if one.a_day > 0.0 else 0.0
	return "less than a day's worth" if days < 1.0 else "about a day's worth" if days < 1.5 else "nearly 2 days' worth"


# Each frame it's up.
func refresh() -> void:
	var state := Session.state
	var now := low()
	_match_rows(now)
	var title := TITLE if not now.is_empty() else PLENTY
	if _title.text != title:
		_title.text = title
	_how.visible = now.is_empty()
	_buying.visible = not now.is_empty()
	_room.visible = not now.is_empty()
	for seed: String in now:
		var words: String = LASTS % [now[seed].have, lasts(now[seed])] if now[seed].have > 0 else "None left"
		if _lasts[seed].text != words:
			_lasts[seed].text = words
	_show_staff(state)
	if not now.is_empty():
		_show_sum(state)


# A row for each that's low. One that's been changed keeps its number.
func _match_rows(now: Dictionary) -> void:
	for seed: String in boxes.keys():
		if not now.has(seed):
			var row: Control = boxes[seed].get_parent()
			_rows.remove_child(row)
			row.queue_free()
			boxes.erase(seed)
			_lasts.erase(seed)
	var fresh := now.keys().filter(func(seed: String) -> bool: return not boxes.has(seed))
	if fresh.is_empty():
		return
	var picked := _to_start_with(now)
	for seed: String in fresh:
		_add_row(seed, picked.get(seed, 0))


# As much of a week's worth as there's money for, after tonight's wages. With money for none of it, all of it, so what's wrong shows.
func _to_start_with(now: Dictionary) -> Dictionary:
	var state := Session.state
	var goods := SeedOrders.suggest(now, state.money - Staff.day_cost(state) - Pages.fee("seeds", Pages.STANDARD))
	return goods if not goods.is_empty() else SeedOrders.suggest(now, ANY_MONEY)


func _add_row(seed: String, many: int) -> void:
	var box := KeepBox.new()
	box.most = Bag.stack_of(seed) * Pages.STACKS
	box.is_shared = false
	box.hide_tips()
	box.show_many(many)
	boxes[seed] = box
	_lasts[seed] = Chunky.label(" ", WORDS, Chunky.FAINT)
	var named := Chunky.stack([Chunky.label(Things.ITEMS[seed].name), _lasts[seed]], 0)
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var each := Chunky.label(DeliveryApp.each(seed, Pages.BUSINESSES.seeds.sells[seed]), WORDS, Chunky.FAINT)
	var icon := ChunkyLine.new([{"icon": seed}])
	for part in [icon, named, each, box]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rows.add_child(Chunky.row([icon, named, each, box], 10))


func goods() -> Dictionary:
	var out := {}
	for seed: String in boxes:
		if boxes[seed].many > 0:
			out[seed] = boxes[seed].many
	return out


func _show_sum(state: Dictionary) -> void:
	for how: String in way_buttons:
		var words := "%s, $%d" % [DeliveryApp._upper(Pages.when(state, Pages.due(state, "seeds", how)).replace("about ", "")), Pages.fee("seeds", how)]
		var button: ChunkyButton = way_buttons[how]
		if button.parts != [{"words": words, "size": WORDS}]:
			button.parts = [{"words": words, "size": WORDS}]
		if button.is_main != (how == way):
			button.is_main = how == way
	var wants := goods()
	var total := Pages.price("seeds", wants) + Pages.fee("seeds", way)
	var why := _refusal if _refusal_left > 0.0 else DeliveryApp.why_not(state, wants, total)
	var sum := "Total $%d" % total if not wants.is_empty() else "Nothing picked yet"
	var says := why if why != "" else "We have $%d." % state.money
	if _sum.text != sum:
		_sum.text = sum
	if _why.text != says:
		_why.text = says
		_why.color = PlainLook.RATINGS.poor if why != "" else Chunky.FAINT
	var cant := _has_asked or wants.is_empty() or DeliveryApp.why_not(state, wants, total) != ""
	if order_button.disabled != cant:
		order_button.disabled = cant
		order_button.queue_redraw()


func _show_staff(state: Dictionary) -> void:
	var is_on: bool = state.get("orders_seeds", false)
	var how := STAFF_WAIT if is_on and state.builds.values().any(Deliveries.is_staffs) else STAFF_HOW
	if _staff_how.text != how:
		_staff_how.text = how
	if _is_ticked != is_on:
		_is_ticked = is_on
		staff_button.parts = [{"picture": Icons.make(PackedStringArray(TICKED if is_on else BOX))}, {"words": STAFF, "size": WORDS}]


func _order() -> void:
	_has_asked = true
	_refusal_left = 0.0
	ask.call("seed_list", {"goods": goods(), "way": way})


func _hear_answer(action: String, why: String) -> void:
	if action != "seed_list" or not _has_asked:
		return
	_has_asked = false
	if why == "":
		done.emit()
	else:
		_refusal = why
		_refusal_left = NOTE_SECONDS


func _not_today() -> void:
	if PhonePanel.alerts != null:
		PhonePanel.alerts.not_today(Session.state)
	done.emit()


func _flip_staff() -> void:
	ask.call("seed_orders", {"is_on": not Session.state.get("orders_seeds", false)})
