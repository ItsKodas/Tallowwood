class_name MorningCard
extends ChunkyPanel

# The first thing in the morning: what yesterday came to.

signal closed

const WIDTH := 380.0
const FIRST_DAY := "The highway stays quiet until someone starts the day."
const NAMING := "Waiting for the place to be named."
# No taller than this: a 16:9 window's height, in the units panels are laid out in, less a little room round the edge.
const MOST_HIGH := 680.0
const GAP := 10
const TIGHT_GAP := 4
# The first notes are the most useful, so they're the last to go.
const KEEPS_NOTES := 2
const MORE_SOLD := "%d more things"

var _report := {}
var _sore_until := 0.0
var _is_named := true


# sore_until is when my back stops hurting. On the first day there's no report yet, so it just waits to start day.
# Until the host's named the place, there's no button: the day can't start yet.
func _init(report: Dictionary, sore_until := 0.0, day := 1, is_named := true) -> void:
	# A report with only news (from an old save) is still a first day: it has no "day" to be done.
	if not report.has("day"):
		var words := Chunky.paragraph(FIRST_DAY if is_named else NAMING, WIDTH, Brush.WORDS - 1, Chunky.FAINT)
		var first := [Chunky.label("Day %d" % day, Chunky.TITLE), words]
		for line in report.get("news", []):
			first.append(Chunky.paragraph(line, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
		super(first + ([_go(day)] if is_named else []), 18.0)
		return
	_report = report
	_sore_until = sore_until
	_is_named = is_named
	super(_rows(notes(report).size(), report.sold.size()), 18.0)


# Always fits the smallest window. When it's too tall the rows close up, then the least useful notes go, last first, down to
# the first KEEPS_NOTES; then what sold folds into one line for everything past the first few; and only then the rest of the notes.
func _ready() -> void:
	if _report.is_empty():
		return
	var kept := notes(_report).size()
	var sold: int = _report.sold.size()
	var gap := GAP
	while get_combined_minimum_size().y > MOST_HIGH:
		if gap > TIGHT_GAP:
			gap = TIGHT_GAP
		elif kept > KEEPS_NOTES:
			kept -= 1
		elif sold > 1 and _report.sold.size() > 2:
			sold = mini(sold, _report.sold.size() - 1) - 1
		elif kept > 0:
			kept -= 1
		else:
			break
		var old := get_child(0)
		remove_child(old)
		old.free()
		add_child(Chunky.stack(_rows(kept, sold), gap))


# The rows, with the first kept of the notes, and the first sold of what sold, the rest of it on one line.
func _rows(kept: int, sold: int) -> Array:
	var report := _report
	var rows := [Chunky.label("Day %d is done" % report.day, Chunky.TITLE)]
	var items: Array = report.sold.keys()
	for item in items.slice(0, sold):
		var line: Dictionary = report.sold[item]
		rows.append(_line([{"icon": item}, {"words": sold_words(item, line.many)}], "$%d" % line.paid))
	if sold < items.size():
		var rest: Array = items.slice(sold).map(func(item): return report.sold[item])
		var many: int = rest.reduce(func(sum, line): return sum + line.many, 0)
		var paid: int = rest.reduce(func(sum, line): return sum + line.paid, 0)
		rows.append(_line([{"icon": "coin"}, {"words": MORE_SOLD % many}], "$%d" % paid))
	# More can come back for what was called off than was spent.
	var spent: int = report.get("spent", 0)
	if spent != 0:
		rows.append(_line([{"icon": "phone"}, {"words": "Orders" if spent > 0 else "Orders cancelled"}], ("-$%d" if spent > 0 else "$%d") % absi(spent)))
	# Wal's fares and what was bought in town, never in what orders cost.
	if report.get("town", 0) > 0:
		rows.append(_line([{"icon": "taxi"}, {"words": "Town"}], "-$%d" % report.town))
	if report.get("care", 0) > 0:
		rows.append(_line([{"icon": "ambulance"}, {"words": "Ambulance"}], "-$%d" % report.care))
	rows.append(_line([{"icon": "coin"}, {"words": "Profit"}], ("$%d" if report.profit >= 0 else "-$%d") % absi(report.profit), Chunky.TITLE))
	for note in notes(report).slice(0, kept) + ([sore_words(_sore_until)] if _sore_until > Day.STARTS else []):
		rows.append(Chunky.paragraph(note, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
	rows.append(_go(report.day + 1) if _is_named else Chunky.paragraph(NAMING, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
	return rows


# Nothing goes on until someone presses this, and then it starts for everyone.
func _go(day: int) -> ChunkyButton:
	var go := ChunkyButton.new([{"icon": "sun"}, {"words": "Start day %d" % day}], func(): closed.emit(), true)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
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
	var out: Array = report.get("news", []).duplicate()
	if report.get("town_news", false):
		out.append(TownWords.town_news())
	if not report.get("at_berts", []).is_empty():
		out.append(TownWords.at_berts(report.at_berts))
	var ripe: Dictionary = report.get("ripe", {})
	if not ripe.is_empty():
		out.append("Ready to pick: %s." % ", ".join(ripe.keys().map(func(what): return "%s on %d %s" % [Things.ITEMS[what].name.to_lower(), ripe[what], "tile" if ripe[what] == 1 else "tiles"])))
	if report.get("is_closed", false):
		out.append("The store's closed, so nobody will stop. Open up in Business.")
	if report.stopped == 0 and report.get("is_closed", false):
		pass
	elif report.stopped == 0:
		out.append("Nobody stopped. Drivers need a road sign, a till, and goods in a crate near it.")
	else:
		out.append("%d %s stopped." % [report.stopped, "driver" if report.stopped == 1 else "drivers"])
	if report.no_space > 0:
		out.append("%d wanted to, but there was nowhere left to park." % report.no_space)
	if report.no_way > 0:
		out.append("%d couldn't get to the storage. Clear its green side, or turn it around." % report.no_way)
	if report.get("drove_on", 0) > 0:
		out.append("%d hungry %s drove on because the counter was too busy." % [report.drove_on, "driver" if report.drove_on == 1 else "drivers"])
	if report.get("wages", 0) > 0:
		out.append("Wages came to $%d." % report.wages)
	for line in report.get("staff_left", []):
		out.append(line)
	if report.get("rotted", 0) > 0:
		out.append("%d %s went rotten." % [report.rotted, "thing" if report.rotted == 1 else "things"])
	# A report from before food went rotten.
	elif not report.has("rotted") and report.get("spoiled", 0) > 0:
		out.append("%d %s went off overnight and got thrown out." % [report.spoiled, "dish" if report.spoiled == 1 else "dishes"])
	if report.get("burnt", 0) > 0:
		out.append("%d %s burnt." % [report.burnt, "thing" if report.burnt == 1 else "things"])
	if report.get("thrown_out", 0) > 0:
		out.append("%d thrown out." % report.thrown_out)
	var praised: Dictionary = report.get("praised", {})
	if not praised.is_empty():
		out.append("Travellers had nice things to say about what %s built." % Things.names(praised.keys()))
	var gathered: Array = report.gathered.keys().map(func(item): return "%d %s" % [report.gathered[item], Things.ITEMS[item].name.to_lower()])
	if not gathered.is_empty():
		out.append("Gathered %s." % ", ".join(gathered))
	var built: Dictionary = report.get("built", {})
	if not built.is_empty():
		out.append("Built %d parts of buildings: %s." % [built.values().reduce(func(sum, many): return sum + many, 0), Things.names(built.keys())])
	if not report.passed_out.is_empty():
		out.append("%s stayed up too late and passed out." % " and ".join(report.passed_out))
	if not report.get("stored_for", []).is_empty():
		out.append("%s went home. Everything left behind is in storage." % " and ".join(report.stored_for))
	return out


static func sore_words(until: float) -> String:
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
