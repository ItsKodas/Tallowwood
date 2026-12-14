class_name Connections
extends VBoxContainer

# Everyone's connection to the host, for when something feels slow, and the results for the host to copy.

const WIDTH := 400.0

var _rows := Chunky.stack([], 6)


func _init() -> void:
	add_theme_constant_override("separation", 12)
	custom_minimum_size.x = WIDTH
	add_child(_rows)
	if Session.is_host():
		var copy := Invite.copy_button("Copy results", results)
		copy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_child(copy)
	Session.conditions_changed.connect(func(_conditions): _show())
	_show()


static func results() -> String:
	return ConnectWords.results(Session.conditions, Session.me, Session.version, Time.get_datetime_string_from_system(false, true).left(16))


# {text, color} for one player.
static func delay(player: String) -> Dictionary:
	if player == Session.host_name():
		return {"text": "host", "color": Chunky.FAINT}
	var theirs: Dictionary = Session.conditions.get(player, {})
	if not theirs.get("here", true):
		return {"text": "dropped out", "color": Chunky.FAINT}
	if theirs.get("delay", Attendance.NOT_MEASURED) == Attendance.NOT_MEASURED:
		return {"text": "measuring", "color": Chunky.FAINT}
	var rating := ConnectWords.rating(theirs.delay)
	return {"text": "%d ms, %s" % [theirs.delay, rating], "color": PlainLook.RATINGS[rating]}


func _show() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for player in Session.looks:
		var name := Chunky.label(player + (" (you)" if player == Session.me else ""))
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		var how := delay(player)
		_rows.add_child(Chunky.row([name, Chunky.label(how.text, Brush.WORDS, how.color)]))
