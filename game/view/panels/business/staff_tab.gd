class_name StaffTab
extends VBoxContainer

# Y's Staff tab: who works here, what each does and when, as the phone's Business app had it.

# Click where this person on staff works.
signal pick(name: String)

const WIDTH := TillCard.WIDTH
const NOBODY := "Nobody works here yet. Put up a Help Wanted sign, or ring a contact and offer work."
const WAGES := "Staff come by car for the hours set here, and get $%d an hour from the shared money at the end of each day. Staff make way for any of us. Anyone can hire or let go, two at most."
const JOB_NAMES := {"needed": "Whatever's needed", "counter": "Counter", "prep": "Prep", "stocker": "Stocker"}

var _staff := Chunky.stack([], 14)
# {name: {job: the button for that job}}
var _jobs := {}
var _shown_staff := {}


func _init() -> void:
	add_theme_constant_override("separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_staff)
	refresh()


static func clock(hour: int) -> String:
	return "%d %s" % [12 if hour % 12 == 0 else hour % 12, "am" if hour < 12 else "pm"]


func job_button(name: String, job: String) -> ChunkyButton:
	return _jobs.get(name, {}).get(job)


func refresh() -> void:
	if not Session.is_in():
		return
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
		_staff.add_child(_words(NOBODY, Brush.WORDS, Brush.LIGHT))
		_staff.add_child(_words(WAGES % Staff.WAGE))
		return
	for name in staff:
		_staff.add_child(_person(name, staff[name]))


static func _words(text: String, size := Brush.WORDS - 1, color := Chunky.FAINT) -> PixelLabel:
	return PhonePanel.words(text, size, color, WIDTH)


func _person(name: String, one: Dictionary) -> Control:
	var face := StaffFace.new([{"picture": Faces.of(Known.look_of(Session.state, one.look, "car"))}, {"words": name}])
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var go := ChunkyButton.new([{"words": "Let go"}], func(): Session.ask("let_go", {"name": name}))
	var choices := []
	_jobs[name] = {}
	for choice: String in Staff.JOBS:
		var button := ChunkyButton.new([{"words": JOB_NAMES[choice]}], func(): _pick_job(name, choice), choice == one.job)
		_jobs[name][choice] = button
		choices.append(button)
	var job := Chunky.row(choices, 6)
	job.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var post: Dictionary = Session.state.builds.get(one.post, {})
	var where := ChunkyButton.new([{"words": "Show me where" if post.is_empty() else "Move"}], func(): pick.emit(name), post.is_empty())
	where.visible = one.job != "stocker"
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
	var paid := _words("Until %s, $%d a day" % [clock(one.end), long * Staff.WAGE])
	where.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return Chunky.stack([Chunky.row([face, go], 8), job, where, starts, lasts, paid], 6)


# Their own job is already theirs, so pressing it asks for nothing.
func _pick_job(name: String, job: String) -> void:
	if Session.state.get("staff", {}).get(name, {}).get("job") != job:
		Session.ask("staff_set", {"name": name, "fields": {"job": job}})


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
