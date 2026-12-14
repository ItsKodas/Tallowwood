class_name MorningCard
extends ChunkyPanel

# The first thing in the morning: what yesterday came to.

signal closed

const WIDTH := 380.0


func _init(report: Dictionary) -> void:
	var rows := [Chunky.label("Day %d is done" % report.day, Chunky.TITLE)]
	for item in report.sold:
		var line: Dictionary = report.sold[item]
		rows.append(_line([{"icon": item}, {"words": "%d %s" % [line.many, Things.ITEMS[item].on_sign.to_lower()]}], "$%d" % line.paid))
	rows.append(_line([{"icon": "coin"}, {"words": "Profit"}], "$%d" % report.profit, Chunky.TITLE))
	for note in notes(report):
		rows.append(Chunky.paragraph(note, WIDTH, Brush.WORDS - 1, Chunky.FAINT))
	var go := ChunkyButton.new([{"icon": "sun"}, {"words": "Start day %d" % (report.day + 1)}], func(): closed.emit(), true)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	rows.append(go)
	super(rows, 18.0)


# Whatever else is worth knowing, most useful first.
static func notes(report: Dictionary) -> Array:
	var out := []
	if report.stopped == 0:
		out.append("Nobody stopped. Drivers need a sign by the highway, and what's on it in storage nearby.")
	else:
		out.append("%d %s stopped." % [report.stopped, "driver" if report.stopped == 1 else "drivers"])
	if report.no_space > 0:
		out.append("%d wanted to, but there was nowhere left to park." % report.no_space)
	if report.no_way > 0:
		out.append("%d couldn't get to the storage. Clear them a way in." % report.no_way)
	var gathered: Array = report.gathered.keys().map(func(item): return "%d %s" % [report.gathered[item], Things.ITEMS[item].name.to_lower()])
	if not gathered.is_empty():
		out.append("Gathered %s." % ", ".join(gathered))
	if not report.passed_out.is_empty():
		out.append("%s stayed up too late and passed out. Sore backs work slower today." % " and ".join(report.passed_out))
	if not report.get("stored_for", []).is_empty():
		out.append("%s went home, so what they carried is in storage." % " and ".join(report.stored_for))
	return out


static func _line(parts: Array, amount: String, size_of_words := Brush.WORDS) -> Control:
	for part in parts:
		part.size = size_of_words
	var left := ChunkyLine.new(parts)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var out := Chunky.row([left, Chunky.label(amount, size_of_words)])
	out.custom_minimum_size.x = WIDTH
	return out
