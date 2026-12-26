class_name MorningCard
extends ChunkyPanel

# The first thing in the morning: what yesterday came to.

signal closed
# Ring Merv for a load of water, for what's dying.
signal rang
# Fill this field with this crop till its own are in season.
signal filled(id: int, crop: String)
# More for these dishes, the goods shown, or nothing more said of them: does is RunningLow.ORDER or LEAVE.
signal sorted(dishes: Array, does: String, goods: Dictionary)

const WIDTH := 380.0
const FIRST_DAY := "The highway stays quiet until someone starts the day."
const NAMING := "Waiting for the place to be named."
# No taller than this: a 16:9 window's height, in the units panels are laid out in, less a little room round the edge. A
# smaller window, or a bigger UI size, has fewer units, and then it's no taller than the window less EDGE above and below.
const MOST_HIGH := 960.0
const EDGE := 20.0
const GAP := 10
const TIGHT_GAP := 4
# Notes that always stay, however full the card is: what's dying, what gets no water, who's left, what wages came to, and the town's news.
const KEEPS := ["dying", "not_joined", "staff_left", "wages", "town_news", "at_berts"]
# The rest, in the order they go when the card is full, least useful first. Anything not here goes after these.
const DROPS := ["gathered", "built", "praised", "thrown_out", "burnt", "ripe", "rotted", "drove_on", "no_way", "no_space", "boards_sold", "sign_brought", "let_down", "stopped",
	"closed", "passed_out", "news", "stored_for", "ran_dry", "rounds"]
# What sold folds into one line past this many rows before the rows close up.
const FOLDS_TO := 3
const RAN_DRY := "The tank ran dry, so the sprinklers missed %d %s. Join more roof to it, or ring for water."
const TOMORROW := {"clear": "Tomorrow looks clear.", "showers": "Showers tomorrow.", "wet": "A wet day tomorrow.", "storm": "A storm tomorrow afternoon."}
const MORE_SOLD := "%d more things"
# What a season's first morning says of it.
const SEASON := {
	Seasons.AUTUMN: "Autumn's here. Warm days, cool nights, and a decent drop of rain now and then.",
	Seasons.WINTER: "Winter's here, and so is the dry. There won't be much rain for a good while, so keep an eye on the tank.",
	Seasons.SPRING: "Spring's here. It's warming up, with a storm some afternoons, but the tank won't fill much yet.",
	Seasons.SUMMER: "Summer's here. Hot and dry to start with, then in about ten days the rain breaks and it's the wet.",
}
# And for an old save, on the first morning there are any, which is mostly part way through one.
const SEASONS_BEGIN := "The district has seasons now. It's %s: %s"
const SEASON_NOW := {
	Seasons.AUTUMN: "warm days, cool nights, and a decent drop of rain now and then.",
	Seasons.WINTER: "the dry, so keep an eye on the tank.",
	Seasons.SPRING: "warming up, with a storm some afternoons, but the tank won't fill much yet.",
	Seasons.SUMMER: "hot and dry till the rain breaks.",
}
const IN_THE_WET := "the wet, so expect plenty of rain."
const THE_WET := "The wet's here. Expect plenty of rain from now on."
# What's new to plant this season, and the fields with nothing to grow in it.
const NEW_CROPS := "You can plant %s now."
const ONE_WAITS := "%s is waiting for %s."
const FIELDS_WAIT := "%d fields are waiting for their season."
const FILL := "Grow %s till then"
const FILLED := "Growing %s"
const NO_SEEDS := "We'll need seeds for that."
# A dish that's nearly out: see RunningLow.
const LOW := "We're nearly out of %s, and can't plant more yet."
const LOW_NONE := "We're out of %s, and can't plant more yet."
const LOW_BOTH := "We're out of %s and nearly out of %s, and can't plant more yet."
const COMES_OFF := "%s come off the menu when we run out."
const ARE_OFF := "%s are off the menu till there's some."
const ORDER_IS := "An order from Kerr's is $%d, and should bring in about $%d."
const WITHOUT := "That's without the %s, which wouldn't pay for itself."
const NOT_WORTH_IT := "Buying it in from Kerr's costs more than it makes."
const ORDER_MORE := "Order, $%d"
const LEAVE_IT := "Leave it"
const COMING := "On its way"
const SOME_COMING := "Some's on its way."
const IS_LEFT := "Righto, not this season"
# All there's room for on the short card.
const BEGIN_SHORT := "The district has seasons now. It's %s."
const SEASON_SHORT := {
	Seasons.AUTUMN: "Autumn's here.",
	Seasons.WINTER: "Winter's here, and so is the dry.",
	Seasons.SPRING: "Spring's here.",
	Seasons.SUMMER: "Summer's here. The rain's ten days off.",
}
const DYING := "%s will die by the morning after next with no water."
# Once some of them have only today left.
const DYING_NEXT := "%s need water. Some will be dead by tomorrow morning."
const RING := "Ring Merv for %d water, $%d"
const RUNG := "Merv's on his way"
const BY_CAN := " A can still fills at the tank."
const DYING_SHORT := "Some beds are close to dying."
const RING_SHORT := "Ring Merv, $%d"
const ALL_SOLD := "%d things sold"
const SIGN_BROUGHT := "The sign brought in %d %s."
const BOARDS_SOLD := "The menu boards sold %s."
const LET_DOWN := "%d %s found the sign's %s gone."

var _report := {}
var _sore_until := 0.0
var _is_named := true
var _has_rung := false
var _has_filled := false
var _ring_button: ChunkyButton = null
var _fill_button: ChunkyButton = null
var _fill_names := ""
# What was done about what's nearly out: RunningLow.ORDER, LEAVE or "".
var _did := ""
# Some was ordered, and there's still something nearly out.
var _has_ordered := false
# Going to look again at what's nearly out, and what was done last.
var _looks := false
var _done := ""
var _low_box: Control = null
# Says as little as it can: nothing about a new season but its name, nothing of what isn't joined, and both buttons in one row.
var _is_short := false
# Nor anything about fields.
var _is_shortest := false
# Start day, or null till the place has a name.
var go_button: ChunkyButton = null


# sore_until is when I stop being groggy, or sore. On the first day there's no report yet, so it just waits to start day.
# Until the host's named the place, there's no button: the day can't start yet.
func _init(report: Dictionary, sore_until := 0.0, day := 1, is_named := true) -> void:
	# A report with only news (from an old save) is still a first day: it has no "day" to be done.
	if not report.has("day"):
		var words := Chunky.paragraph(FIRST_DAY if is_named else NAMING, WIDTH, Brush.WORDS - 1, Chunky.FAINT)
		var first := [_title(Seasons.words(day), Seasons.of(day)), words]
		for line in report.get("news", []):
			first.append(Chunky.paragraph(line, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
		super(first + ([_go(day)] if is_named else []), 18.0)
		return
	_report = report
	_sore_until = sore_until
	_is_named = is_named
	super(_rows([], report.sold.size()), 18.0)


# From the start, now what's on it has changed.
func _fit_again() -> void:
	_is_short = false
	_is_shortest = false
	_show_way([], [0, _report.sold.size(), GAP])
	_ready()


# Always fits the smallest window. When it's too tall: the notes that can go, least useful first (DROPS); then what sold folds
# into one line past the first FOLDS_TO; then the rows close up; then what sold folds down to one line for the lot. The money, the notes in
# KEEPS, the sore back and the button always stay.
func _ready() -> void:
	if _report.is_empty():
		return
	var drops := droppable(_report)
	var ways := _ways_to_fit(drops.size(), _report.sold.size())
	var most := most_high(get_viewport_rect().size.y)
	if get_combined_minimum_size().y <= most:
		return
	# Each way is shorter than the one before, so the first that fits is found by halving. A stop can sell hundreds of kinds of
	# things in a day, and making the card again for each would stop the game for a while, or crash it.
	var low := 1
	var high := ways.size() - 1
	while low < high:
		var middle := floori((low + high) / 2.0)
		_show_way(drops, ways[middle])
		if get_combined_minimum_size().y > most:
			low = middle + 1
		else:
			high = middle
	_show_way(drops, ways[low])
	# Even that can be too tall on the fullest mornings. The button to start the day has to be on the screen.
	if get_combined_minimum_size().y > most:
		_is_short = true
		_show_way(drops, ways[low])
	if get_combined_minimum_size().y > most:
		_is_shortest = true
		_show_way(drops, ways[low])


# Every way the card can be shown, fullest first, as [how many notes are gone, how many of what sold have a row, the gap].
static func _ways_to_fit(notes_to_go: int, kinds: int) -> Array:
	var out := []
	for gone in notes_to_go + 1:
		out.append([gone, kinds, GAP])
	# One line for the rest takes a row itself, so there are always at least two kinds on it.
	var sold := kinds
	if kinds > FOLDS_TO + 1:
		for fewer in range(kinds - 2, FOLDS_TO - 1, -1):
			out.append([notes_to_go, fewer, GAP])
		sold = FOLDS_TO
	out.append([notes_to_go, sold, TIGHT_GAP])
	if kinds > 2:
		for fewer in range(mini(sold, kinds - 1) - 1, -1, -1):
			out.append([notes_to_go, fewer, TIGHT_GAP])
	return out


func _show_way(drops: Array, way: Array) -> void:
	var old := get_child(0)
	remove_child(old)
	old.free()
	add_child(Chunky.stack(_rows(drops.slice(0, way[0]), way[1]), way[2]))


# The most the card can be, in a window this many units high. A window always has room for UiSize.LEAST_ROOM, so less than
# that is a window that isn't on screen yet.
static func most_high(window_high: float) -> float:
	return minf(MOST_HIGH, maxf(window_high, UiSize.LEAST_ROOM.y) - EDGE * 2.0)


# Where each note that may go is in noted(), least useful first. Kinds in KEEPS never go.
static func droppable(report: Dictionary) -> Array:
	var all := noted(report)
	var out := []
	for kind in DROPS:
		for i in all.size():
			if all[i][0] == kind:
				out.append(i)
	for i in all.size():
		if not all[i][0] in KEEPS and not i in out:
			out.append(i)
	return out


# The rows, leaving out the notes at those places in noted(), with the first sold of what sold and the rest of it on one line.
func _rows(gone: Array, sold: int) -> Array:
	var report := _report
	var rows := [Chunky.label("%s is done" % Seasons.words(report.day), Chunky.TITLE)]
	if report.has("season"):
		rows = [_title(report.season.title, report.season.icon)]
		if _is_short:
			rows.append(Chunky.paragraph(report.season.short, WIDTH, Brush.WORDS - 1))
		else:
			for words: String in report.season.lines:
				rows.append(Chunky.paragraph(words, WIDTH, Brush.WORDS - 1))
		if not _is_shortest and not report.season.get("fields", []).is_empty():
			rows.append_array(_field_rows(report.season.fields))
		if not _is_short:
			rows.append(Chunky.label("%s is done" % Seasons.words(report.day), Brush.WORDS + 1))
	var items: Array = report.sold.keys()
	for item in items.slice(0, sold):
		var line: Dictionary = report.sold[item]
		rows.append(_line([{"icon": item}, {"words": sold_words(item, line.many)}], "$%d" % line.paid))
	if sold < items.size():
		var rest: Array = items.slice(sold).map(func(item): return report.sold[item])
		var many: int = rest.reduce(func(sum, line): return sum + line.many, 0)
		var paid: int = rest.reduce(func(sum, line): return sum + line.paid, 0)
		rows.append(_line([{"icon": "coin"}, {"words": (MORE_SOLD if sold > 0 else ALL_SOLD) % many}], "$%d" % paid))
	# What visitors left in donation boxes, whoever emptied them.
	if report.get("donated", 0) > 0:
		rows.append(_line([{"icon": "coin"}, {"words": "Donations"}], "$%d" % report.donated))
	# More can come back for what was called off than was spent.
	var spent: int = report.get("spent", 0)
	if spent != 0:
		rows.append(_line([{"icon": "phone"}, {"words": "Orders" if spent > 0 else "Money back from orders"}], ("-$%d" if spent > 0 else "$%d") % absi(spent)))
	# Wal's fares and what was bought in town, never in what orders cost.
	if report.get("town", 0) > 0:
		rows.append(_line([{"icon": "taxi"}, {"words": "Town"}], "-$%d" % report.town))
	if report.get("lease", 0) > 0:
		rows.append(_line([{"icon": "copper_ore"}, {"words": "Mine lease"}], "-$%d" % report.lease))
	if report.get("tank", 0) > 0:
		rows.append(_line([{"icon": "hammer"}, {"words": "Bigger tank"}], "-$%d" % report.tank))
	if report.get("care", 0) > 0:
		rows.append(_line([{"icon": "ambulance"}, {"words": "Ambulance"}], "-$%d" % report.care))
	rows.append(_line([{"icon": "coin"}, {"words": "Profit"}], ("$%d" if report.profit >= 0 else "-$%d") % absi(report.profit), Chunky.TITLE))
	var shown := []
	var all := noted(report)
	for i in all.size():
		if not i in gone and not (_is_short and all[i][0] == "not_joined"):
			shown.append(DYING_SHORT if _is_short and all[i][0] == "dying" else all[i][1])
	for note in shown + ([sore_words(_sore_until, Energy.is_on(Session.state))] if _sore_until > Day.STARTS else []):
		rows.append(Chunky.paragraph(note, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
	if report.has("low") and not _is_shortest:
		rows.append_array(_low_rows(report.low))
	var ring: ChunkyButton = _ring(report.ring) if report.get("ring", 0) > 0 else null
	var go: Control = _go(report.day + 1) if _is_named else Chunky.paragraph(NAMING, WIDTH, Brush.WORDS - 1, Chunky.FAINT)
	if ring != null and _is_short and _is_named:
		var both := HBoxContainer.new()
		both.add_child(ring)
		ring.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
		both.add_child(go)
		return rows + [both]
	if ring != null:
		rows.append(ring)
	rows.append(go)
	return rows


static func _title(words: String, icon: String) -> Control:
	return ChunkyLine.new([{"icon": icon, "size": Chunky.TITLE}, {"words": words, "size": Chunky.TITLE}])


# The fields that are waiting, on one line, with one button for something to grow in all of them till then.
func _field_rows(fields: Array) -> Array:
	var words: String = ONE_WAITS % [fields[0].name, fields[0].until] if fields.size() == 1 else FIELDS_WAIT % fields.size()
	var out := [Chunky.paragraph(words, WIDTH, Brush.WORDS - 1)]
	var crops := []
	for field: Dictionary in fields:
		if field.crop != "" and not field.crop in crops:
			crops.append(field.crop)
	# Only staff work a field, so there's nothing to choose without any.
	if crops.is_empty() or not fields[0].has_hands:
		return out
	if fields.any(func(field: Dictionary) -> bool: return field.needs_seeds) and not _is_short:
		out.append(Chunky.paragraph(NO_SEEDS, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
	_fill_names = FieldNotes.listed(crops.map(FieldNotes.name_of))
	var button := ChunkyButton.new([{"icon": crops[0]}, {"words": (FILLED if _has_filled else FILL) % _fill_names}])
	button.disabled = _has_filled
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_fill_button = button
	button.pressed.connect(func():
		for field: Dictionary in fields:
			filled.emit(field.id, field.crop))
	return out + [button]


func _low_rows(low: Dictionary) -> Array:
	var none := FieldNotes.listed(low.none.map(FieldNotes.name_of))
	var few := FieldNotes.listed(low.few.map(FieldNotes.name_of))
	var words := LOW % few if low.none.is_empty() else LOW_NONE % none if low.few.is_empty() else LOW_BOTH % [none, few]
	if _has_ordered:
		words = SOME_COMING + " " + words
	if not _is_short:
		for each: Array in [[ARE_OFF, low.off], [COMES_OFF, low.dishes.filter(func(dish: String) -> bool: return dish != RunningLow.BAKING and not dish in low.off)]]:
			if not each[1].is_empty():
				var names := FieldNotes.listed(each[1].map(FieldNotes.name_of))
				words += " " + each[0] % (names[0].to_upper() + names.substr(1))
	var is_worth_it: bool = not low.goods.is_empty()
	words += " " + (ORDER_IS % [low.price, low.makes] if is_worth_it else NOT_WORTH_IT)
	if is_worth_it and not low.without.is_empty():
		words += " " + WITHOUT % FieldNotes.listed(low.without.map(FieldNotes.name_of))
	_low_box = Chunky.row([], 8)
	if _did != "":
		_say_did()
		return [Chunky.paragraph(words, WIDTH, Brush.WORDS - 1), _low_box]
	for each: Array in ([[RunningLow.ORDER, ORDER_MORE % low.price, low.can_pay]] if is_worth_it else []) + [[RunningLow.LEAVE, LEAVE_IT, true]]:
		var button := ChunkyButton.new([{"words": each[1]}], func() -> void: sorted.emit(low.dishes, each[0], low.goods))
		button.disabled = not each[2]
		_low_box.add_child(button)
	return [Chunky.paragraph(words, WIDTH, Brush.WORDS - 1), _low_box]


func _say_did() -> void:
	for button in _low_box.get_children():
		_low_box.remove_child(button)
		button.queue_free()
	_low_box.add_child(Chunky.label(COMING if _did == RunningLow.ORDER else IS_LEFT, Brush.WORDS, Chunky.FAINT))


# Something's changed: an order, dishes left, or who's here and what they've got on them ("" for did). If none of those are nearly out any more,
# someone's sorted it, here or on their own card, so this one says so. If it's only different, the card is too.
func look_at_low(state: Dictionary, did: String) -> void:
	if _did != "" or _report.is_empty():
		return
	if did != "":
		_done = did
	# Once, for everything that changes in a frame.
	if not _looks:
		_looks = true
		_look.call_deferred(state)


func _look(state: Dictionary) -> void:
	var did := _done
	_looks = false
	_done = ""
	# The day's started since.
	if not is_inside_tree():
		return
	var low := low_note(state)
	var was: Dictionary = _report.get("low", {})
	if low == was:
		return
	if did != "" and not was.is_empty() and not was.dishes.any(func(dish: String) -> bool: return dish in low.get("dishes", [])):
		_did = did
		if _low_box != null:
			_say_did()
		return
	if low.is_empty():
		_report.erase("low")
	else:
		_has_ordered = _has_ordered or did == RunningLow.ORDER
		_report.low = low
	_fit_again()


# What's nearly out, for the report, or {}.
static func low_note(state: Dictionary) -> Dictionary:
	var low := RunningLow.find(state)
	return {} if low.is_empty() else low.merged({"can_pay": low.price <= state.money and Orders.counted(state) < Pages.MOST_ORDERS})


# Someone's filled them, here or on their own card, so this one says so.
func has_filled(state: Dictionary) -> void:
	if not _report.season.fields.all(func(field: Dictionary) -> bool: return state.fields.get(field.id, {}).get("stand_in", "-") != "-"):
		return
	_has_filled = true
	if _fill_button != null:
		_fill_button.parts = [_fill_button.parts[0], {"words": FILLED % _fill_names}]
		_fill_button.disabled = true


# Someone's rung Merv, here or on their own card, so this one says so.
func has_rung() -> void:
	_has_rung = true
	if _ring_button != null:
		_ring_button.parts = [{"icon": "water_truck"}, {"words": RUNG}]
		_ring_button.disabled = true


func _ring(many: int) -> ChunkyButton:
	var out := ChunkyButton.new([{"icon": "water_truck"}, {"words": RUNG if _has_rung else RING_SHORT % Pages.water_price(many) if _is_short else RING % [many, Pages.water_price(many)]}])
	out.disabled = _has_rung
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.pressed.connect(func() -> void: rang.emit())
	_ring_button = out
	return out


# Nothing goes on until someone presses this, and then it starts for everyone.
func _go(day: int) -> ChunkyButton:
	var go := ChunkyButton.new([{"icon": "sun"}, {"words": "Start day" if _is_short else "Start day, %s" % Seasons.words(day)}], func(): closed.emit(), true)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go_button = go
	return go


# Goods by what the sign calls them, and dishes from the counter, which have no sign, by their own name.
# One of them is for one: "1 lettuce", "1 garden salad", but "1 cut grass" and "1 firewood".
static func sold_words(item: String, many: int) -> String:
	var about: Dictionary = Things.ITEMS[item]
	if not about.has("on_sign"):
		return Things.some(item, many)
	var words: String = about.on_sign.to_lower()
	if many == 1 and not words.ends_with("ss"):
		words = about.get("one", words.trim_suffix("s"))
	return "%d %s" % [many, words]


# Whatever else is worth knowing, most useful first.
static func notes(report: Dictionary) -> Array:
	return noted(report).map(func(note): return note[1])


# For a season's first morning, and the first there are any on an old save: {icon, title, lines, short, fields}, with fields the ones that are
# waiting, as {id, name, until, crop, has_hands, needs_seeds}, crop being what could fill it or "". {} for any other, and any before that.
static func season_note(state: Dictionary) -> Dictionary:
	var day := int(state.day)
	var is_start := day == Seasons.began(state) and day > 1
	if day <= 1 or day < Seasons.began(state) or not is_start and not Seasons.is_first(day):
		return {}
	var season := Seasons.of(day)
	var lines := [SEASONS_BEGIN % [Seasons.words(day), IN_THE_WET if Seasons.is_the_wet(day) else SEASON_NOW[season]] if is_start and not Seasons.is_first(day) else SEASON[season]]
	# On an old save everything could be planted yesterday, so nothing's new.
	var fresh := FieldNotes.open_crops(state).filter(func(crop: String) -> bool: return Seasons.can_plant(crop, day) and not Seasons.can_plant(crop, day - 1))
	if not is_start and not fresh.is_empty():
		lines.append(NEW_CROPS % FieldNotes.listed(fresh.map(FieldNotes.name_of)))
	# On an old save, the first morning there are seasons can be well into it.
	if (is_start or Seasons.is_first(day) and season == Seasons.SPRING) and FireDanger.level(state, day) != FireDanger.NONE:
		lines.append(FireDanger.SPRING_LINE)
	var last_year := Christmas.year_lines(state)
	lines.append_array(last_year + Christmas.late_lines(state))
	var fields := []
	var stand_ins := Paddocks.stand_ins_for(state)
	var seeds := Planting.seeds_in(state)
	var has_hands: bool = state.get("staff", {}).values().any(func(one: Dictionary) -> bool: return one.job == "farmhand")
	for id: int in state.get("fields", {}):
		var field: Dictionary = state.fields[id]
		if field.cells.is_empty() or not Paddocks.is_out_of_season(state, field) or not Paddocks.growing(state, field).is_empty():
			continue
		# Spread over a few crops, so they don't all come in as the one.
		var crop: String = stand_ins[fields.size() % stand_ins.size()] if not stand_ins.is_empty() else ""
		fields.append({"id": id, "name": field.name, "until": Seasons.NAMES[Seasons.next_for(field.crops, day)], "crop": crop, "has_hands": has_hands,
			"needs_seeds": crop != "" and not state.get("orders_seeds", false) and seeds.get(Things.CROPS[crop].seed, 0) <= 0})
	var short: String = SEASON_SHORT[season] if Seasons.is_first(day) else BEGIN_SHORT % ("the wet" if Seasons.is_the_wet(day) else Seasons.NAMES[season])
	if not last_year.is_empty():
		short += " " + last_year.back()
	return {"icon": season, "title": Seasons.in_full(day), "lines": lines, "short": short, "fields": fields}


# How much water to offer to ring for: enough for everything the sprinklers missed, as far as the tank and our money go. 0 for none. From
# the first dry morning, as a crop that waits till it's nearly dead has already lost days, and isn't as good.
static func water_to_ring(state: Dictionary, report: Dictionary) -> int:
	if report.get("ran_dry", 0) <= 0 or Pages.water_order(state) != 0:
		return 0
	var can_pay: int = maxi(state.money, 0) / Pages.water_price(Pages.BY) * Pages.BY
	return mini(ceili(report.ran_dry / float(Pages.BY)) * Pages.BY, mini(Pages.most_water(state), can_pay))


# What Perks.ROUNDS adds to the morning's report for whoever has it: what went dry last night, what's ripe tomorrow, and tomorrow's weather.
static func rounds(state: Dictionary, report: Dictionary) -> Array:
	var day := int(state.day)
	var dry: Dictionary = report.get("went_dry", {})
	var ripe := ripe_tomorrow(state)
	var out := []
	if not dry.is_empty() and report.get("dying", {}).is_empty():
		out.append("No water yesterday: %s." % Garden.on_tiles(dry))
	if not ripe.is_empty():
		out.append("Ripe tomorrow if they're watered: %s." % Garden.on_tiles(ripe))
	out.append(TOMORROW[Weather.on(state, day + 1).kind])
	return out


# {crop: how many tiles} of what'll be ready in the morning, if it's watered.
static func ripe_tomorrow(state: Dictionary) -> Dictionary:
	var day := int(state.day)
	return Garden.count(state, func(_cell, soil): return Garden.is_growing(soil, day) and soil.ready == day + 1)


# The notes as [kind, words], in the order they're shown. The kind says which can go when the card is full: see KEEPS and DROPS.
static func noted(report: Dictionary) -> Array:
	var out: Array = report.get("news", []).map(func(line): return ["news", line])
	if report.get("the_wet", false):
		out.append(["the_wet", THE_WET])
	var ripe: Dictionary = report.get("ripe", {})
	if not ripe.is_empty():
		out.append(["ripe", "Ready to pick: %s." % Garden.on_tiles(ripe)])
	for line: String in report.get("rounds", []):
		out.append(["rounds", line])
	var dying: Dictionary = report.get("dying", {})
	if not dying.is_empty():
		var tiles := Garden.on_tiles(dying, 1)
		out.append(["dying", (DYING_NEXT if report.get("dies_next", false) else DYING) % (tiles.left(1).to_upper() + tiles.substr(1)) + (BY_CAN if report.get("by_can", false) else "")])
	var not_joined: Array = report.get("not_joined", [])
	if not not_joined.is_empty():
		out.append(["not_joined", not_joined_words(not_joined)])
	# What's dying says it already.
	if report.get("ran_dry", 0) > 0 and dying.is_empty():
		out.append(["ran_dry", RAN_DRY % [report.ran_dry, "tile" if report.ran_dry == 1 else "tiles"]])
	if report.get("is_closed", false):
		out.append(["closed", "We're closed, so nobody will buy. Click CLOSED in Business."])
	if report.stopped == 0 and report.get("is_closed", false):
		pass
	elif report.stopped == 0:
		out.append(["stopped", "Nobody stopped. Drivers need a road sign, a till, and goods in a crate near it."])
	else:
		out.append(["stopped", "%d %s stopped." % [report.stopped, "driver" if report.stopped == 1 else "drivers"]])
	# Town news comes after the store's own state, so a closed store is said first.
	if report.get("town_news", false):
		out.append(["town_news", TownWords.town_news()])
	if not report.get("at_berts", []).is_empty():
		out.append(["at_berts", TownWords.at_berts(report.at_berts)])
	if report.no_space > 0:
		out.append(["no_space", "%d wanted to, but there was nowhere left to park." % report.no_space])
	if report.no_way > 0:
		out.append(["no_way", "%d couldn't get to the storage. Clear its green side, or turn it around." % report.no_way])
	# What the road sign promotes brought in, and who came for some of it and found none.
	var brought: int = report.get("sign_brought", 0)
	if brought > 0:
		out.append(["sign_brought", SIGN_BROUGHT % [brought, "driver" if brought == 1 else "drivers"]])
	var by_boards: Dictionary = report.get("boards_sold", {})
	if not by_boards.is_empty():
		out.append(["boards_sold", BOARDS_SOLD % Things.names(Promotion.counted(by_boards))])
	var let_down: Dictionary = report.get("let_down", {})
	if not let_down.is_empty():
		var many: int = let_down.values().reduce(func(sum, one): return sum + one, 0)
		# Two pies can be called the same on the sign.
		var gone := {}
		for item in let_down:
			gone[Promotion.said_words(item)] = true
		out.append(["let_down", LET_DOWN % [many, "driver" if many == 1 else "drivers", Things.names(gone.keys())]])
	if report.get("drove_on", 0) > 0:
		out.append(["drove_on", "%d hungry %s drove on because it was too busy." % [report.drove_on, "driver" if report.drove_on == 1 else "drivers"]])
	if report.get("wages", 0) > 0:
		out.append(["wages", "Wages came to $%d." % report.wages])
	for line in report.get("staff_left", []):
		out.append(["staff_left", line])
	if report.get("rotted", 0) > 0:
		out.append(["rotted", "%d %s went rotten." % [report.rotted, "thing" if report.rotted == 1 else "things"]])
	# A report from before food went rotten.
	elif not report.has("rotted") and report.get("spoiled", 0) > 0:
		out.append(["rotted", "%d %s went off overnight and got thrown out." % [report.spoiled, "dish" if report.spoiled == 1 else "dishes"]])
	if report.get("burnt", 0) > 0:
		out.append(["burnt", "%d %s burnt." % [report.burnt, "thing" if report.burnt == 1 else "things"]])
	if report.get("thrown_out", 0) > 0:
		out.append(["thrown_out", "%d thrown out." % report.thrown_out])
	var praised: Dictionary = report.get("praised", {})
	if not praised.is_empty():
		out.append(["praised", "Travellers had nice things to say about what %s built." % Things.names(praised.keys())])
	var gathered: Array = report.gathered.keys().map(func(item): return "%d %s" % [report.gathered[item], Things.ITEMS[item].name.to_lower()])
	if not gathered.is_empty():
		out.append(["gathered", "Gathered %s." % ", ".join(gathered)])
	var built: Dictionary = report.get("built", {})
	if not built.is_empty():
		out.append(["built", "Built %d parts of buildings: %s." % [built.values().reduce(func(sum, many): return sum + many, 0), Things.names(built.keys())]])
	if not report.passed_out.is_empty() or not report.get("found", []).is_empty():
		out.append(["passed_out", FoundWords.on_card(report)])
	if not report.get("stored_for", []).is_empty():
		out.append(["stored_for", "%s went home. Everything left behind is in storage." % " and ".join(report.stored_for)])
	return out


# what is each of them, as in Things.BUILDS.
static func not_joined_words(what: Array) -> String:
	var taps := what.count(Pipes.TAP)
	var sinks := what.count(Pipes.SINK)
	var parts: Array[String] = []
	for each: Array in [["sprinkler", what.size() - taps - sinks], ["tap", taps], ["sink", sinks]]:
		if each[1] > 0:
			parts.append("%d %s%s" % [each[1], each[0], "" if each[1] == 1 else "s"])
	return "%s %s joined to the tank. Join up with Pipes in build mode." % [FieldNotes.listed(parts), "isn't" if what.size() == 1 else "aren't"]


# How the night's left me. is_tiring is whether anyone gets tired here (see Energy). Without it, it's only a sore back.
static func sore_words(until: float, is_tiring := true) -> String:
	if is_tiring:
		return "You're groggy till %s, with less energy today. Breakfast, a drink or a proper bed helps." % Day.words(until)
	if until >= Day.SORE_ALL_DAY:
		return "Your back's sore all day, so your tools are slower."
	return "Your back's sore until %s, so your tools are slower. A bed fixes that." % Day.words(until)


static func _line(parts: Array, amount: String, size_of_words := Brush.WORDS) -> Control:
	for part in parts:
		part.size = size_of_words
	var left := ChunkyLine.new(parts)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var out := Chunky.row([left, Chunky.label(amount, size_of_words)])
	out.custom_minimum_size.x = WIDTH
	return out
