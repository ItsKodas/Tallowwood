class_name StaffTab
extends VBoxContainer

# Y's Staff tab: who works here, what each does and when, as the phone's Business app had it.

# Click where this person on staff works.
signal pick(name: String)

const WIDTH := TillCard.WIDTH
const NOBODY := "Nobody works here yet. Put up a Help Wanted sign, or ring a contact and offer work."
const WAGES := "Staff come by car for the hours set here, and get $%d an hour from the shared money at the end of each day. Staff make way for any of us. Anyone can hire or let go, four at most."
const JOB_NAMES := {"needed": "Whatever's needed", "counter": "Counter", "prep": "Prep", "stocker": "Stocker", "farmhand": "Farmhand"}
const WORKS_IN := "Works in"
const ANYWHERE := "Anywhere"
const JOB := "Job"
const NOTE := "Whatever's needed serves anyone waiting, then restocks, then preps, then waters and picks. Counter and Prep help out when it's quiet. A Farmhand only waters and picks."
const MOVED := "Works in %s now, to match the post."
const NO_PARK := "Can't find a park. Clear a spot by the road."
const TAKEN := "%s already works this %s. Helping out instead."

var _staff := Chunky.stack([], 14)
# {name: {job: the button for that job}}
var _jobs := {}
# {name: {zone id: the button for that zone}}
var _zones := {}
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


# The zone's chip for this person: a zone's id, or Staff.ANYWHERE.
func zone_button(name: String, zone: int) -> ChunkyButton:
	return _zones.get(name, {}).get(zone)


# What the tab shows: the staff, the zones and their names, and who's on shift (the TAKEN line follows shifts).
func _shown() -> Dictionary:
	var state: Dictionary = Session.state
	var staff: Dictionary = state.get("staff", {}).duplicate(true)
	var on := {}
	# Where each is shown working, and whether their post is still there: zone cells moving under a post change the first,
	# and a post taken down the second, with no change to the staff.
	var where := {}
	for name in staff:
		staff[name].erase("worked")
		on[name] = Staff.is_on(state.staff[name], state.hour)
		where[name] = [Staff.zone_shown(state, state.staff[name]), state.builds.has(state.staff[name].get("post", 0))]
	var zones := {}
	for id in state.get("zones", {}):
		zones[id] = state.zones[id].name
	return {"staff": staff, "zones": zones, "on": on, "where": where}


func refresh() -> void:
	if not Session.is_in():
		return
	var shown := _shown()
	if shown == _shown_staff and _staff.get_child_count() > 0:
		return
	_shown_staff = shown
	var staff: Dictionary = shown.staff
	_jobs = {}
	_zones = {}
	for part in _staff.get_children():
		_staff.remove_child(part)
		part.queue_free()
	if staff.is_empty():
		_staff.add_child(_words(NOBODY, Brush.WORDS, Brush.LIGHT))
		_staff.add_child(_words(WAGES % Staff.WAGE))
		return
	for name in staff:
		_staff.add_child(_person(name, Session.state.staff[name]))
	_staff.add_child(_words(NOTE))


static func _words(text: String, size := Brush.WORDS - 1, color := Chunky.FAINT) -> PixelLabel:
	return PhonePanel.words(text, size, color, WIDTH)


func _person(name: String, one: Dictionary) -> Control:
	var face := StaffFace.new([{"picture": Faces.of(Known.look_of(Session.state, one.look, "car"))}, {"words": name}])
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var go := ChunkyButton.new([{"words": "Let go"}], func(): Session.ask("let_go", {"name": name}))
	var state: Dictionary = Session.state
	_jobs[name] = {}
	_zones[name] = {}
	var shown := Staff.zone_shown(state, one)
	var zone_ids: Array = state.zones.keys()
	zone_ids.sort()
	zone_ids.append(Staff.ANYWHERE)
	var zone_chips := []
	for zone: int in zone_ids:
		var chip := ChunkyButton.new([{"words": ANYWHERE if zone == Staff.ANYWHERE else state.zones[zone].name}], func(): _pick_zone(name, zone), zone == shown)
		_zones[name][zone] = chip
		zone_chips.append(chip)
	var job_chips := []
	for choice: String in Staff.JOBS:
		var button := ChunkyButton.new([{"words": JOB_NAMES[choice]}], func(): _pick_job(name, choice), choice == one.job)
		_jobs[name][choice] = button
		job_chips.append(button)
	var post: Dictionary = state.builds.get(one.post, {})
	var where := ChunkyButton.new([{"words": "Show me where" if post.is_empty() else "Move"}], func(): pick.emit(name), post.is_empty())
	where.visible = one.job in ["counter", "prep"]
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
	var parts := [Chunky.row([face, go], 8), _words(WORKS_IN), _flow(zone_chips), _words(JOB), _flow(job_chips), where]
	var moved: int = one.get("moved_to", 0)
	if moved != 0 and state.zones.has(moved):
		parts.append(_words(MOVED % state.zones[moved].name))
	var keeper := Staff.shares_post(state, name)
	if keeper != "" and Staff.is_on(one, state.hour):
		parts.append(_words(TAKEN % [keeper, "bell" if post.get("what", "") == "bell" else "counter"]))
	if one.get("no_park", false) and Staff.is_on(one, state.hour):
		parts.append(_words(NO_PARK, Brush.WORDS - 1, Brush.LIGHT))
	parts.append_array([starts, lasts, paid])
	return Chunky.stack(parts, 6)


# Chips that wrap onto more rows rather than past the tab's edge.
func _flow(chips: Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.custom_minimum_size.x = WIDTH
	for chip in chips:
		flow.add_child(chip)
	return flow


# The lit chip is already where they work, so pressing it asks for nothing.
func _pick_zone(name: String, zone: int) -> void:
	var one: Dictionary = Session.state.get("staff", {}).get(name, {})
	if one.is_empty() or Staff.zone_shown(Session.state, one) == zone:
		return
	Session.ask("staff_set", {"name": name, "fields": {"works_in": zone}})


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
