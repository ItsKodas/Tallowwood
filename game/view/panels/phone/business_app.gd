class_name BusinessApp
extends VBoxContainer

# Running the place: how today's going, who works here and what they do, and later where people may park.

signal back
# Click where this person on staff works.
signal pick(name: String)

const WIDTH := PhonePanel.SCREEN_WIDTH
const NOBODY := "Nobody works here yet. Put up a Help Wanted sign, or ring a contact and offer work."
const WAGES := "Staff come by car for the hours set here, and get $%d an hour from the shared money at the end of each day. Staff make way for any of us. Anyone can hire or let go, two at most."
const JOB_NAMES := {"counter": "Serving at a counter", "prep": "Making food at a prep table"}

var _today := Chunky.stack([], 4)
var _staff := Chunky.stack([], 14)
# {name: the button that swaps their job}
var _jobs := {}
var _shown_today := []
var _shown_staff := {}


func _init() -> void:
	add_theme_constant_override("separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(PhonePanel.head("Business", func(): back.emit()))
	add_child(_today)
	add_child(Chunky.label("Staff", Brush.WORDS + 2))
	add_child(_staff)
	var parking := Chunky.row([Chunky.label("Parking", Brush.WORDS + 2), Chunky.label("Coming soon", Brush.WORDS - 1, Chunky.FAINT)], 10)
	for part in parking.get_children():
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(parking)
	refresh()


static func clock(hour: int) -> String:
	return "%d %s" % [12 if hour % 12 == 0 else hour % 12, "am" if hour < 12 else "pm"]


# What's been taken today. Sales from another day don't count.
static func taken_today(state: Dictionary) -> int:
	var takings: Dictionary = state.get("takings", {})
	return takings.get("paid", 0) if takings.get("day", -1) == state.day else 0


func job_button(name: String) -> ChunkyButton:
	return _jobs.get(name)


func refresh() -> void:
	if not Session.is_in():
		return
	_show_today()
	_show_staff()


func _show_today() -> void:
	var state := Session.state
	var report: Dictionary = state.get("report", {})
	var now := [state.money, state.is_closed, taken_today(state), report.get("profit")]
	if now == _shown_today:
		return
	_shown_today = now
	for part in _today.get_children():
		_today.remove_child(part)
		part.queue_free()
	_today.add_child(_line("Money", "$%d" % state.money))
	_today.add_child(_line("The shop", "Closed" if state.is_closed else "Open"))
	_today.add_child(_line("Taken today", "$%d" % taken_today(state)))
	if report.has("profit"):
		var profit: int = report.profit
		_today.add_child(_line("Yesterday's profit", ("$%d" if profit >= 0 else "-$%d") % absi(profit)))


static func _line(what: String, much: String) -> Control:
	var words := Chunky.label(what, Brush.WORDS, Chunky.FAINT)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Chunky.row([words, Chunky.label(much)], 8)


func _show_staff() -> void:
	var staff: Dictionary = Session.state.get("staff", {}).duplicate(true)
	for one in staff.values():
		one.erase("worked")
	if staff == _shown_staff and _staff.get_child_count() > 0:
		return
	_shown_staff = staff
	_jobs = {}
	for part in _staff.get_children():
		_staff.remove_child(part)
		part.queue_free()
	if staff.is_empty():
		_staff.add_child(PhonePanel.words(NOBODY, Brush.WORDS, Brush.LIGHT))
		_staff.add_child(PhonePanel.words(WAGES % Staff.WAGE))
		return
	for name in staff:
		_staff.add_child(_person(name, staff[name]))


func _person(name: String, one: Dictionary) -> Control:
	var face := StaffFace.new([{"picture": Faces.of(RestTalk.look_of(one.look))}, {"words": name}])
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var go := ChunkyButton.new([{"words": "Let go"}], func(): Session.ask("let_go", {"name": name}))
	var other: String = "prep" if one.job == "counter" else "counter"
	var job := ChunkyButton.new([{"words": JOB_NAMES[one.job]}], func(): Session.ask("staff_set", {"name": name, "fields": {"job": other}}))
	job.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_jobs[name] = job
	var post: Dictionary = Session.state.builds.get(one.post, {})
	var where := ChunkyButton.new([{"words": "Show me where" if post.is_empty() else "Move"}], func(): pick.emit(name), post.is_empty())
	var long := Staff.hours_of(one)
	# Earlier or later moves the whole shift, and shorter or longer moves when it ends.
	var starts := Chunky.row([
		Chunky.label("From"), _nudge("-", name, one.start - 1, one.end - 1), Chunky.label(clock(one.start)), _nudge("+", name, one.start + 1, one.end + 1),
	], 8)
	var lasts := Chunky.row([
		Chunky.label("For"), _nudge("-", name, one.start, one.start + maxi(long - 1, 1)), Chunky.label("%d %s" % [long, "hour" if long == 1 else "hours"]),
		_nudge("+", name, one.start, one.start + mini(long + 1, Staff.LONGEST)),
	], 8)
	for line in [starts, lasts]:
		for part in line.get_children():
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var paid := PhonePanel.words("Until %s, $%d a day" % [clock(one.end), long * Staff.WAGE])
	where.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return Chunky.stack([Chunky.row([face, go], 8), job, where, starts, lasts, paid], 6)


func _nudge(sign: String, name: String, start: int, end: int) -> ChunkyButton:
	return ChunkyButton.new([{"words": sign}], func(): Session.ask("staff_set", {"name": name, "fields": {"start": posmod(start, 24), "end": posmod(end, 24)}}))


# A face and a name, which isn't a button.
class StaffFace extends Control:
	var parts: Array

	func _init(with: Array) -> void:
		parts = with
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _ready() -> void:
		custom_minimum_size = Brush.new(self).line_size(parts)

	func _draw() -> void:
		var brush := Brush.new(self)
		brush.line(parts, Vector2(0.0, (size.y - brush.line_size(parts).y) / 2.0).round())
