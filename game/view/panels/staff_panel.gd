class_name StaffPanel
extends ChunkyPanel

# Who works here: each one's job, where they do it and their hours, and letting them go.

signal closed
signal pick(name: String)

const WIDTH := 600.0
const ABOUT := "Staff come by car for the hours set here, and get $%d an hour from the shared money at the end of each day. Staff make way for any of us. Anyone can hire or let go, two at most."
const NOBODY := "Nobody works here yet. While this sign's up, now and then someone who stops asks for work. Click whoever's asking to have a talk."
const JOB_NAMES := {"counter": "Serving at a counter", "prep": "Making food at a prep table"}

var _list := Chunky.stack([], 14)
var _shown := {}


func _init() -> void:
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "E"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([Chunky.label("Who works here", Chunky.TITLE), Chunky.paragraph(ABOUT % Staff.WAGE, WIDTH, Brush.WORDS - 1, Chunky.FAINT), _list, close])
	refresh()


static func clock(hour: int) -> String:
	return "%d %s" % [12 if hour % 12 == 0 else hour % 12, "am" if hour < 12 else "pm"]


func refresh() -> void:
	var staff: Dictionary = Session.state.get("staff", {}).duplicate(true)
	for one in staff.values():
		one.erase("worked")
	if staff == _shown and _list.get_child_count() > 0:
		return
	_shown = staff
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if staff.is_empty():
		_list.add_child(Chunky.paragraph(NOBODY, WIDTH))
		return
	for name in staff:
		_list.add_child(_row(name, staff[name]))


func _row(name: String, one: Dictionary) -> Control:
	var face := PartsLabel.new([{"picture": Faces.of(RestTalk.look_of(one.look))}, {"words": name}])
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var other: String = "prep" if one.job == "counter" else "counter"
	var job := ChunkyButton.new([{"words": JOB_NAMES[one.job]}], func(): Session.ask("staff_set", {"name": name, "fields": {"job": other}}))
	var post: Dictionary = Session.state.builds.get(one.post, {})
	var where := ChunkyButton.new([{"words": "Show me where" if post.is_empty() else "Move"}], func(): pick.emit(name), post.is_empty())
	var go := ChunkyButton.new([{"words": "Let go"}], func(): Session.ask("let_go", {"name": name}))
	var long := Staff.hours_of(one)
	# Earlier or later moves the whole shift, and shorter or longer moves when it ends.
	var hours := Chunky.row([
		Chunky.label("From"),
		_nudge("-", name, one.start - 1, one.end - 1), Chunky.label(clock(one.start)), _nudge("+", name, one.start + 1, one.end + 1),
		Chunky.label("for"),
		_nudge("-", name, one.start, one.start + maxi(long - 1, 1)), Chunky.label("%d %s" % [long, "hour" if long == 1 else "hours"]), _nudge("+", name, one.start, one.start + mini(long + 1, Staff.LONGEST)),
		Chunky.label("until %s, $%d a day" % [clock(one.end), long * Staff.WAGE], Brush.WORDS - 1, Chunky.FAINT),
	], 8)
	for label in hours.get_children():
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.stack([Chunky.row([face, job, where, go], 8), hours], 6)


func _nudge(sign: String, name: String, start: int, end: int) -> ChunkyButton:
	return ChunkyButton.new([{"words": sign}], func(): Session.ask("staff_set", {"name": name, "fields": {"start": posmod(start, 24), "end": posmod(end, 24)}}))


# A line of words and pictures that isn't a button.
class PartsLabel extends Control:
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
