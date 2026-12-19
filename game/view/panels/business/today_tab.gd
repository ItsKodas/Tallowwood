class_name TodayTab
extends VBoxContainer

# Y's Today tab: the money, what's been taken today, yesterday's profit and what today's staff cost for their hours.

var _rows := Chunky.stack([], 4)
var _shown := []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)
	refresh()


# What's been taken today. Sales from another day don't count.
static func taken_today(state: Dictionary) -> int:
	var takings: Dictionary = state.get("takings", {})
	return takings.get("paid", 0) if takings.get("day", -1) == state.get("day", 0) else 0


static func _dollars(much: int) -> String:
	return ("$%d" if much >= 0 else "-$%d") % absi(much)


# [label, value] for each line, top first. Yesterday's profit only once there's been a yesterday.
func rows() -> Array:
	var state := Session.state
	var out := [["Money", _dollars(state.get("money", 0))], ["Taken today", _dollars(taken_today(state))]]
	var report: Dictionary = state.get("report", {})
	if report.has("profit"):
		out.append(["Yesterday's profit", _dollars(report.profit)])
	out.append(["Staff today", _dollars(Staff.day_cost(state))])
	return out


func refresh() -> void:
	if not Session.is_in():
		return
	var now := rows()
	if now == _shown:
		return
	_shown = now
	for part in _rows.get_children():
		_rows.remove_child(part)
		part.queue_free()
	for row: Array in now:
		var words := Chunky.label(row[0], Brush.WORDS, Chunky.FAINT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_child(Chunky.row([words, Chunky.label(row[1])], 8))
