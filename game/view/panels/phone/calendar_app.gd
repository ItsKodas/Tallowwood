class_name CalendarApp
extends VBoxContainer

# The year on the phone, a season at a time: its days (CalendarGrid) with what's on them, and down the side a line about each thing on the
# one that's picked, then what can be planted that season and the next. What's on every year is in Happenings. Tomorrow's weather
# and what'll be ripe are only for a Grower with Paddock rounds, and nothing here says so to anyone else.

const HEADING := "Year %d, %s"
const PLANT_IN := "Plant in %s"
const NEXT := "Then in %s"
const NO_CROPS := "Nothing yet."
const NOTHING_ON := "Nothing on."
const TODAY := "today"
const TOMORROW := "tomorrow"
const YESTERDAY := "yesterday"
const IN_DAYS := "in %d days"
const DAYS_AGO := "%d days ago"
const RIPE := "Ripe if they're watered: %s."
const DELIVERY := "%s, %s: %s."
const FROM_TOWN := "From town"
const FOR_TANK := "%d water for the tank"
const ON_THE_ROAD := "on the road now"
const ANY_MINUTE := "any minute now"
const FIRST_THING := "first thing"
const ABOUT := "about %s"
const OTHERS := "%d more"
# For a Christmas on another day, when somebody missed it.
const CALL := "Late Christmas this day"
const MOVE := "Move it to this day"
const CALL_OFF := "Call it off"
const CALL_TIP := "For anyone who was away: the tree, the lights and the fireworks again, for a night. Bert has trees in till then, and they come the morning after."
# How many kinds of goods a delivery's line names.
const MOST_KINDS := 3
# How far ahead the arrows go: the same season next year.
const AHEAD := Seasons.YEAR
# What can change it, apart from the day turning. The second lot only matters to someone who's told what'll be ripe.
const HEARS := ["order", "unlock", "tiers", "perks", "late_christmas"]
const HEARS_OF_CROPS := ["soil", "garden", "build", "piece"]
const WORDS := Brush.WORDS - 1

var grid := CalendarGrid.new()
var before_button := ChunkyButton.new([{"icon": "left"}], func(): turn(-1))
var after_button := ChunkyButton.new([{"icon": "right"}], func(): turn(1))
# The first day of the season it shows, or 0 for the one it is now. The day that's picked, or 0 for today. So left alone, both
# move on as the days do.
var _first := 0
var _picked := 0
var _heading := ChunkyLine.new([])
var _title := Chunky.label("", Chunky.TITLE)
var _day := Chunky.label("", Brush.WORDS + 1)
var _when := Chunky.label("", WORDS, Chunky.FAINT)
var _lines := Chunky.stack([], 2)
var _crops := Chunky.stack([], 12)
var late_button := ChunkyButton.new([{"icon": "wreath"}, {"words": CALL}], _call_late)
var _side_scroll := ChunkyScroll.new(Chunky.stack([Chunky.stack([_day, _when, _lines], 2), late_button, _crops], 14))
var _is_stale := true
# The day it last showed, and when a delivery's line next reads differently, as Pages.now counts.
var _today := 0
var _until := INF
var _shown_lines := []
var _shown_side := []


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(Chunky.row([before_button, after_button, _heading, _title], 8))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.picked.connect(pick)
	late_button.tooltip_text = CALL_TIP
	late_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# As tall as the panel, whatever's in it: the wheel moves the rest.
	_side_scroll.at_most = 0.0
	_side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel := ChunkyPanel.new([_side_scroll], ParkingApp.PAD, 8)
	panel.line = PhonePanel.EDGE
	panel.custom_minimum_size.x = ParkingApp.WIDE
	var body := Chunky.row([grid, panel], 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)


func _ready() -> void:
	Session.changed.connect(func(change: Dictionary):
		if change.do in HEARS or change.do in HEARS_OF_CROPS and does_rounds(Session.state, Whose.id_of(Session.state, Session.me)):
			_is_stale = true)
	refresh()


# The season and the day I'm looking at, for the phone to come back to.
func where() -> Variant:
	return {"first": _first, "picked": _picked}


func go_to(page: Variant) -> void:
	if page is Dictionary and page.get("first") is int and page.get("picked") is int and Session.is_in():
		_first = page.first
		_picked = page.picked
		_is_stale = true
		refresh()


# The first day of the season that's showing, and the day that's picked.
func first() -> int:
	return _first if _first != 0 else first_of(Session.state.day)


func picked() -> int:
	return _picked if _picked != 0 else int(Session.state.day)


# A season on, or back.
func turn(by: int) -> void:
	var to := first() + by * Seasons.LONG
	if can_show(Session.state.day, to):
		_first = to
		_picked = 0
		_is_stale = true
		refresh()


func pick(day: int) -> void:
	_picked = day
	_is_stale = true
	refresh()


static func first_of(day: int) -> int:
	return day - Seasons.day_in(day) + 1


# Whether the season that starts that day can be looked at: from the very first one to a year from now.
static func can_show(today: int, from: int) -> bool:
	return from >= 1 and Seasons.is_first(from) and from <= first_of(today) + AHEAD


# Looks every frame, but only works anything out when something's changed.
func refresh() -> void:
	if not Session.is_in() or not is_inside_tree():
		return
	var state := Session.state
	if not _is_stale and state.day == _today and Pages.now(state) < _until:
		return
	_is_stale = false
	_today = state.day
	_until = changes_at(state)
	_settle()
	var from := first()
	var season := Seasons.of(from)
	var what := happening(state, Whose.id_of(state, Session.me), from)
	var icons := {}
	for day: int in what:
		icons[day] = []
		for one: Dictionary in what[day]:
			if not one.icon in icons[day]:
				icons[day].append(one.icon)
	grid.show_days(from, _today, picked(), icons)
	_heading.parts = [{"icon": season}]
	_title.text = HEADING % [Seasons.year(from), Seasons.NAMES[season]]
	before_button.disabled = not can_show(_today, from - Seasons.LONG)
	after_button.disabled = not can_show(_today, from + Seasons.LONG)
	_day.text = Seasons.words(picked())
	_when.text = when(_today, picked())
	_show_lines(what.get(picked(), []))
	_show_late(state)
	_show_side(crops(state, season), season)


# Back to following the date once what I'm on is this season or today, and never on a day that isn't in the season that's showing.
func _settle() -> void:
	if _first == first_of(_today) or not can_show(_today, _first):
		_first = 0
	var from := first()
	if _picked < from or _picked >= from + Seasons.LONG or _picked == _today:
		_picked = 0 if _first == 0 else from


static func when(today: int, day: int) -> String:
	match day - today:
		0:
			return TODAY
		1:
			return TOMORROW
		-1:
			return YESTERDAY
	return IN_DAYS % (day - today) if day > today else DAYS_AGO % (today - day)


# The button for a late Christmas, on days it can be.
func _show_late(state: Dictionary) -> void:
	var is_it := Christmas.is_late(state, picked())
	late_button.visible = Christmas.why_not_late(state, 0 if is_it else picked()) == ""
	late_button.parts = [{"icon": "wreath"}, {"words": CALL_OFF if is_it else MOVE if state.christmas.late != 0 else CALL}]


func _call_late() -> void:
	Session.ask("late_christmas", {"day": 0 if Christmas.is_late(Session.state, picked()) else picked()})


# Whether they're told tomorrow's weather and what'll be ripe.
static func does_rounds(state: Dictionary, me: String) -> bool:
	return Perks.has(state, me, Trades.GROWER, Perks.ROUNDS)


# {day: [{icon, words}]} for the season that starts on from, only for days with something on.
static func happening(state: Dictionary, me: String, from: int) -> Dictionary:
	var out := {}
	for day in range(from, from + Seasons.LONG):
		for one: Dictionary in Happenings.on(state, day):
			out.get_or_add(day, []).append({"icon": one.icon, "words": one.words})
	var late: int = Christmas.of(state).get("late", 0)
	if late >= from and late < from + Seasons.LONG:
		out.get_or_add(late, []).append({"icon": "wreath", "words": Christmas.LATE_WORDS})
	var orders: Array = state.get("orders", {}).values()
	orders.sort_custom(func(a, b): return a.due < b.due)
	for order: Dictionary in orders:
		var day := day_of(state, order)
		if day >= from and day < from + Seasons.LONG:
			out.get_or_add(day, []).append({"icon": "water_truck" if order.from == Pages.WATER else "truck", "words": delivery_words(state, order)})
	var next := int(state.day) + 1
	if next >= from and next < from + Seasons.LONG and does_rounds(state, me):
		var ripe := MorningCard.ripe_tomorrow(state)
		if not ripe.is_empty():
			out.get_or_add(next, []).append({"icon": ripe.keys()[0], "words": RIPE % Garden.on_tiles(ripe)})
		var kind: String = Weather.on(state, next).kind
		out.get_or_add(next, []).append({"icon": {"clear": "sun", "storm": "storm"}.get(kind, "rain"), "words": MorningCard.TOMORROW[kind]})
	return out


# The day an order comes: never one that's gone, and tomorrow once the trucks have stopped for the night.
static func day_of(state: Dictionary, order: Dictionary) -> int:
	var due := floori(order.due / 24.0)
	return due if due > state.day else int(state.day) + int(state.hour >= Pages.SHUTS and not order.is_out)


static func delivery_words(state: Dictionary, order: Dictionary) -> String:
	var time := ABOUT % Day.words(fposmod(order.due, 24.0))
	if order.is_out:
		time = ON_THE_ROAD
	elif Pages.now(state) >= order.due:
		time = ANY_MINUTE if day_of(state, order) == state.day else FIRST_THING
	return DELIVERY % [FROM_TOWN if order.from == TownTrade.FROM else Pages.BUSINESSES[order.from].short, time, _goods(order)]


static func _goods(order: Dictionary) -> String:
	if order.from == Pages.WATER:
		return FOR_TANK % order.water
	var parts: Array = order.goods.keys().map(func(item): return Things.some(item, order.goods[item]))
	return FieldNotes.listed(parts if parts.size() <= MOST_KINDS else parts.slice(0, MOST_KINDS) + [OTHERS % (parts.size() - MOST_KINDS)])


# When a delivery's day or its words next change with nothing but the clock.
static func changes_at(state: Dictionary) -> float:
	var out := INF
	for order: Dictionary in state.get("orders", {}).values():
		for at: float in [order.due, state.day * 24.0 + Pages.SHUTS]:
			if at > Pages.now(state):
				out = minf(out, at)
	return out


# What can go in that season, then in the one after, of what we can get seeds for. Never a word of what's still to come.
static func crops(state: Dictionary, season: String) -> Array:
	var open := FieldNotes.open_crops(state)
	return [season, Seasons.after(season)].map(func(one: String) -> Array: return Seasons.crops_in(one).filter(func(crop: String) -> bool: return crop in open))


func _show_lines(lines: Array) -> void:
	if lines == _shown_lines and _lines.get_child_count() > 0:
		return
	_shown_lines = lines
	_side_scroll.scroll_vertical = 0
	_empty(_lines)
	if lines.is_empty():
		_lines.add_child(_words(NOTHING_ON, Chunky.FAINT))
	for line: Dictionary in lines:
		_lines.add_child(_row(line.icon, line.words))


func _show_side(both: Array, season: String) -> void:
	if [both, season] == _shown_side:
		return
	_shown_side = [both, season]
	_empty(_crops)
	var heads := [PLANT_IN % Seasons.NAMES[season], NEXT % Seasons.NAMES[Seasons.after(season)]]
	for i in 2:
		var list := Chunky.stack([_words(heads[i], Brush.LIGHT, Brush.WORDS + 1)], 0)
		if both[i].is_empty():
			list.add_child(_words(NO_CROPS, Chunky.FAINT))
		for crop: String in both[i]:
			list.add_child(_row(crop, Things.ITEMS[crop].name))
		_crops.add_child(list)


func _row(icon: String, text: String) -> Control:
	var picture := ChunkyLine.new([{"icon": icon}])
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([picture, _words(text)], 8)


# As wide as there's room for, and onto new lines past that.
func _words(text: String, color := Brush.LIGHT, size_of_words := WORDS) -> PixelLabel:
	var out := Chunky.paragraph(text, 1.0, size_of_words, color)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return out


func _empty(box: Control) -> void:
	for part in box.get_children():
		box.remove_child(part)
		part.queue_free()
