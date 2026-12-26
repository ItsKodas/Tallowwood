class_name StaffTab
extends VBoxContainer

# Y's Staff tab: a small card for everyone who works here (StaffCard), two side by side, or after a click on one's Edit, that
# person's controls: where they work, their job, their hours and firing them. Only one person's show at a time.

# Click where this person on staff works.
signal pick(name: String)
# Someone's controls have opened, or the cards are back, so the list goes to its top.
signal turned

const WIDTH := TillCard.WIDTH
const NOBODY := "Nobody works here yet. Put up a Help Wanted sign, or ring a contact and offer work."
const WAGES := "Staff come by car for the hours set here, and get $%d an hour from the shared money at the end of each day. Staff make way for any of us. Anyone can hire or fire."
const JOB_NAMES := {"needed": "Whatever's needed", "counter": "Counter", "prep": "Prep", "stocker": "Stocker", "farmhand": "Farmhand"}
const JOB_IS := {
	"needed": "Serves anyone waiting, then restocks, preps, works at the benches and does the garden.",
	"counter": "Serves at one till, and helps restock when quiet.",
	"prep": "Makes food at one prep table, and helps restock when quiet.",
	"stocker": "Brings goods in from the back store and tidies up, then works at the benches.",
	"farmhand": "Plants, waters and picks, and works every field.",
}
const WORKS_IN := "Works in"
const ANYWHERE := "Anywhere"
const JOB := "Job"
const SKILLS := "Skills"
# As a bar's pointed at.
const SKILL_IS := {
	Skills.COUNTER: "Goes up as they serve. They're quicker to serve whoever's next.",
	Skills.KITCHEN: "Goes up as they prep food. They're quicker over each lot, and an Old hand makes Good food of anything one of you has made Good.",
	Skills.STOCK: "Goes up as they restock and tidy. They walk faster while they do.",
	Skills.GARDEN: "Goes up as they work the garden. They walk faster while they do.",
}
# Of an Old hand in the kitchen.
const MAKES_GOOD := "Makes Good %s."
const MAKES_NONE := "Once one of you makes a dish Good, they can too."
# Under the cards.
const NOTE := "$%d an hour, paid each night." % Staff.WAGE
# How many work here, of how many there's room for (Staff.most).
const ROOM := "%d of %d staff."
const ROOM_LATER := "%d of %d staff. The next chapter makes room for another."
const TOO_MANY := "%d staff, and this chapter has room for %d. They can stay as long as they're paid, but you can't hire anyone else yet."
const MOVED := "Works in %s now, to match the post."
const NO_PAY := "There isn't the money to pay them yet. If there still isn't at bedtime, they'll leave."
const UNTIL := "Until %s, $%d a day"
const NO_PAY_YET := ". There isn't the money yet."
const NO_PARK := "Can't find a park. Clear a spot by the highway."
const TAKEN := "%s has this %s. Helping out instead."
# A Counter or Prep hand nobody's shown where to work.
const NO_POST := {"counter": "Needs a counter to work at.", "prep": "Needs a prep table to work at."}
const WORKS_AT := "Works at %s"
const BACK := "All staff"
const FIRE := "Fire"
const SURE := "Fire %s?"
const SURE_SAYS := "They'll drop what they're doing and leave straight away."
const SURE_OFF := "They won't come in any more."
# With more staff than there's room for, from before the limit.
# With anything they've learnt here.
const SURE_SKILL := "What they've learnt goes with them: %s."
const SURE_LAST := "You can't hire anyone in their place yet: this chapter only has room for %d."
# After No, how many seconds before their controls take a press, as they come back under the mouse.
const SETTLES := 0.4
const YES := "Yes, fire them"
const NO := "No, keep them"

# Whose controls are showing, or "" for the cards.
var editing := ""
# I've pressed Fire, and it's asking whether I'm sure instead of showing their controls.
var _is_sure := false
# How tall their controls were as it asked, so the window stays the size it was.
var _was_tall := 0.0
# When their controls take presses again, in Time's ticks.
var _settled_at := 0
var _staff := Chunky.stack([], 10)
# {name: StaffCard}
var _cards := {}
# {name: {job: the button for that job}}, for whoever's controls are showing.
var _jobs := {}
# {name: {zone id: the button for that zone}}
var _zones := {}
var _shown_staff := {}
# The SkillBars of whoever's controls are showing.
var _bars := []
# When they finish and what it costs, and whether there's the money.
var _until: PixelLabel


func _init() -> void:
	add_theme_constant_override("separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_staff)
	refresh()


static func clock(hour: int) -> String:
	return "%d %s" % [12 if hour % 12 == 0 else hour % 12, "am" if hour < 12 else "pm"]


# Someone's controls instead of the cards, or with "" the cards again.
func edit(name: String) -> void:
	editing = name
	_is_sure = false
	refresh()
	turned.emit()


func card_of(name: String) -> StaffCard:
	return _cards.get(name)


# Null unless that person's controls are showing.
func job_button(name: String, job: String) -> ChunkyButton:
	return _jobs.get(name, {}).get(job)


# The zone's chip for this person: a zone's id, or Staff.ANYWHERE. Null unless their controls are showing.
func zone_button(name: String, zone: int) -> ChunkyButton:
	return _zones.get(name, {}).get(zone)


# What the tab shows: the staff, the zones and their names, who's on shift (the TAKEN line follows shifts), and whose
# controls are open.
func _shown() -> Dictionary:
	var state: Dictionary = Session.state
	var staff: Dictionary = state.get("staff", {}).duplicate(true)
	var on := {}
	# Where each is shown working, and whether their post is still there: zone cells moving under a post change the first,
	# and a post taken down the second, with no change to the staff.
	var where := {}
	for name in staff:
		# These two change all day on the host, and nothing here shows them.
		staff[name].erase("worked")
		staff[name].erase("made")
		# Their hours go up all day. A bar follows them by itself, and only a new step draws the rest again.
		staff[name].skill = Skills.AREAS.map(func(area): return Skills.step(state.staff[name], area)) if editing in ["", name] else []
		on[name] = Staff.is_on(state.staff[name], state.hour)
		where[name] = [Staff.zone_shown(state, state.staff[name]), state.builds.has(state.staff[name].get("post", 0))]
	var zones := {}
	for id in state.get("zones", {}):
		zones[id] = state.zones[id].name
	return {"staff": staff, "zones": zones, "on": on, "where": where, "editing": editing, "is_sure": _is_sure, "most": Staff.most(state), "showed": state.get("showed", {}).keys(), "unpaid": state.get("unpaid", []) if editing == "" else []}


func refresh() -> void:
	if not Session.is_in():
		return
	# A friend's let them go while I was at it.
	if editing != "" and not Session.state.get("staff", {}).has(editing):
		editing = ""
		_is_sure = false
	var shown := _shown()
	if shown == _shown_staff and _staff.get_child_count() > 0:
		for bar in _bars:
			bar.show_for(Session.state.staff[editing])
		_say_until()
		return
	_bars = []
	_until = null
	_shown_staff = shown
	var staff: Dictionary = shown.staff
	_cards = {}
	_jobs = {}
	_zones = {}
	for part in _staff.get_children():
		_staff.remove_child(part)
		part.queue_free()
	if staff.is_empty():
		_staff.add_child(_words(NOBODY, Brush.WORDS, Brush.LIGHT))
		_staff.add_child(_words(WAGES % Staff.WAGE))
		_staff.add_child(_words(room_words(Session.state)))
		return
	if editing != "":
		_staff.add_child(_person(editing, Session.state.staff[editing]))
		return
	for name in staff:
		_cards[name] = StaffCard.new(name, Session.state.staff[name])
		_cards[name].edit.connect(edit)
	# Above the cards, so it shows without scrolling.
	_staff.add_child(_words(room_words(Session.state)))
	_staff.add_child(_flow(_cards.values(), StaffCard.GAP))
	_staff.add_child(_words(NOTE))


static func room_words(state: Dictionary) -> String:
	var here: int = state.get("staff", {}).size()
	var most := Staff.most(state)
	if here > most:
		return TOO_MANY % [here, most]
	return (ROOM if most == Staff.MOST else ROOM_LATER) % [here, most]


static func _words(text: String, size := Brush.WORDS - 1, color := Chunky.FAINT) -> PixelLabel:
	return PhonePanel.words(text, size, color, WIDTH)


static func face_of(name: String, one: Dictionary, width := INF) -> StaffFace:
	return StaffFace.new(Faces.of(Known.look_of(Session.state, one.look, "car")), name, width)


# A Counter or Prep hand with nowhere to work: never picked, or gone.
static func wants_post(one: Dictionary) -> bool:
	return NO_POST.has(one.job) and not Session.state.builds.has(one.get("post", 0))


# What needs seeing to, or has just changed, a line each. Beside their controls the money's said by their hours instead, as it comes and goes and
# mustn't move anything under the mouse.
static func warnings(name: String, one: Dictionary, with_pay := true) -> Array:
	var state: Dictionary = Session.state
	var out := []
	var is_on := Staff.is_on(one, state.hour)
	if with_pay and name in state.get("unpaid", []):
		out.append(NO_PAY)
	if one.get("no_park", false) and is_on:
		out.append(NO_PARK)
	if wants_post(one):
		out.append(NO_POST[one.job])
	var keeper := Staff.shares_post(state, name)
	if keeper != "" and is_on:
		out.append(TAKEN % [keeper, "bell" if state.builds[one.post].what == "bell" else "counter"])
	var moved: int = one.get("moved_to", 0)
	if moved != 0 and state.zones.has(moved):
		out.append(MOVED % state.zones[moved].name)
	return out


# One person's controls.
func _person(name: String, one: Dictionary) -> Control:
	var state: Dictionary = Session.state
	_jobs[name] = {}
	_zones[name] = {}
	var back := ChunkyButton.new([{"words": "<"}, {"words": BACK}], edit.bind(""))
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _is_sure:
		var asks := Chunky.stack([Chunky.row([back, face_of(name, one)], 12)] + _asks_if_sure(name), 12)
		asks.custom_minimum_size.y = _was_tall
		return asks
	# Beside their name: away from Done, their hours and everything else that's pressed often.
	var fire := RedButton.new([{"words": FIRE}], _ask_if_sure.bind(true))
	fire.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var parts := [Chunky.row([back, face_of(name, one), _gap(12.0), fire], 12)]
	for warning: String in warnings(name, one, false):
		parts.append(_words(warning, TillCard.WORDS, News.COLORS[News.WARNING]))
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
	var where := ChunkyButton.new([{"words": "Show me where" if wants_post(one) else "Move"}], func(): pick.emit(name), wants_post(one))
	var till := Dishes.spot_for(state, one.post) if one.job == "counter" else 0
	var post := Chunky.label(WORKS_AT % (Tills.name_of(state, till) if till != 0 else "a prep table"))
	post.visible = not wants_post(one)
	post.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var at := Chunky.row([post, where], 10)
	at.visible = one.job in ["counter", "prep"]
	var long := Staff.hours_of(one)
	# Earlier or later moves the whole shift, and shorter or longer moves when it ends.
	var hours := Chunky.row([
		Chunky.label("From"), _nudge("-", name, one.start - 1, one.end - 1), Chunky.label(clock(one.start)), _nudge("+", name, one.start + 1, one.end + 1),
		_gap(14.0),
		Chunky.label("For"), _nudge("-", name, one.start, one.start + maxi(long - 1, 1)), Chunky.label("%d %s" % [long, "hour" if long == 1 else "hours"]),
		_nudge("+", name, one.start, one.start + mini(long + 1, Staff.LONGEST)),
	], 8)
	for part in hours.get_children():
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_until = _words(" ")
	_say_until()
	parts.append_array([Chunky.stack([_words(WORKS_IN), _flow(zone_chips)], 4), Chunky.stack([_words(JOB), _flow(job_chips), _words(JOB_IS.get(one.job, "")), at], 4),
		Chunky.stack([hours, _until], 4)])
	_bars = Skills.AREAS.map(func(area): return SkillBar.new(one, area))
	var skills := [_words(SKILLS), _flow(_bars, SkillBar.GAP)]
	if Skills.step(one, Skills.KITCHEN) == Skills.OLD_HAND:
		var goods := Skills.makes(state)
		skills.append(_words(MAKES_GOOD % Things.names(goods) if not goods.is_empty() else MAKES_NONE))
	parts.append(Chunky.stack(skills, 4))
	return Chunky.stack(parts, 12)


func _say_until() -> void:
	if _until == null:
		return
	var one: Dictionary = Session.state.staff[editing]
	var is_unpaid: bool = editing in Session.state.get("unpaid", [])
	var says := UNTIL % [clock(one.end), Staff.hours_of(one) * Staff.WAGE] + (NO_PAY_YET if is_unpaid else "")
	if _until.text != says:
		_until.text = says
		_until.color = News.COLORS[News.WARNING] if is_unpaid else Chunky.FAINT


static func _gap(wide: float) -> Control:
	var out := Control.new()
	out.custom_minimum_size.x = wide
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


# Firing someone takes two presses. The question takes the place of all their controls, so it can't be missed. The window doesn't
# move and nothing's where Fire was, so pressing twice by accident does nothing. No
# has their controls come back under it, so those wait a moment. See SETTLES.
func _asks_if_sure(name: String) -> Array:
	var state: Dictionary = Session.state
	var most := Staff.most(state)
	var says := SURE_SAYS if Staff.is_on(state.staff[name], state.hour) else SURE_OFF
	var knows := Skills.AREAS.filter(func(area): return Skills.step(state.staff[name], area) > 0)
	if not knows.is_empty():
		says += " " + SURE_SKILL % ", ".join(knows.map(func(area): return Skills.in_words(state.staff[name], area)))
	if state.staff.size() > most:
		says += " " + SURE_LAST % most
	return [_words(SURE % name, Chunky.TITLE, Brush.LIGHT), _words(says),
		Chunky.row([ChunkyButton.new([{"words": NO}], _ask_if_sure.bind(false), true), _gap(12.0),
			RedButton.new([{"words": YES}], func(): Session.ask("let_go", {"name": name}))], 8)]


func _ask_if_sure(is_sure: bool) -> void:
	if is_sure and not _is_settled():
		return
	if not is_sure:
		_settled_at = Time.get_ticks_msec() + int(SETTLES * 1000.0)
	_was_tall = _staff.size.y
	_is_sure = is_sure
	refresh()


func _is_settled() -> bool:
	return Time.get_ticks_msec() >= _settled_at


# Asks for a change to someone, unless it's the second press of a double click on No.
func _set_up(name: String, fields: Dictionary) -> void:
	if _is_settled():
		Session.ask("staff_set", {"name": name, "fields": fields})


# Chips that wrap onto more rows rather than past the tab's edge.
func _flow(chips: Array, gap := 6) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", gap)
	flow.add_theme_constant_override("v_separation", gap)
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
	_set_up(name, {"works_in": zone})


# Their own job is already theirs, so pressing it asks for nothing.
func _pick_job(name: String, job: String) -> void:
	if Session.state.get("staff", {}).get(name, {}).get("job") != job:
		_set_up(name, {"job": job})


func _nudge(sign: String, name: String, start: int, end: int) -> ChunkyButton:
	return ChunkyButton.new([{"words": sign}], func(): _set_up(name, {"start": posmod(start, 24), "end": posmod(end, 24)}))


# Red, as nothing else here is: for firing someone.
class RedButton extends ChunkyButton:
	func _draw() -> void:
		var brush := Brush.new(self)
		var fill := Overlay.BOARD_CLOSED
		brush.box(Rect2(Vector2.ZERO, size), fill.lightened(0.15) if is_hovered() else fill, Brush.LIGHT, true)
		brush.line(parts, ((size - brush.line_size(parts)) / 2.0).round(), Brush.LIGHT)


# A face and a name, which isn't a button. A name too long for the room it has ends in dots.
class StaffFace extends Control:
	var parts: Array
	var _face: Texture2D
	var _name: String
	var _width: float

	func _init(face: Texture2D, name: String, width: float) -> void:
		_face = face
		_name = name
		_width = width
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _fit() -> void:
		if not is_inside_tree():
			return
		var brush := Brush.new(self)
		parts = [{"picture": _face}, {"words": _name}]
		if brush.line_size(parts).x > _width:
			var room := _width - brush.line_size([{"picture": _face}, {"words": ""}]).x
			parts[1].words = Brush.trimmed(_name, room)
		custom_minimum_size = brush.line_size(parts)
		queue_redraw()

	func _draw() -> void:
		var brush := Brush.new(self)
		brush.line(parts, Vector2(0.0, (size.y - brush.line_size(parts).y) / 2.0).round())


# One of their skills: what it is, how far through the step they are, and the step. Two fit side by side.
class SkillBar extends Control:
	const GAP := 14
	const HIGH := 6.0
	# A bar's this many bits, so it only moves now and then.
	const BITS := 10
	var _area: String
	var _step := ""
	var _filled := 0


	func _init(one: Dictionary, area: String) -> void:
		_area = area
		show_for(one)
		tooltip_text = StaffTab.SKILL_IS[area]
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = Vector2((StaffTab.WIDTH - GAP) / 2.0, Brush.capital(TillCard.WORDS) + HIGH + 10.0)


	func show_for(one: Dictionary) -> void:
		_step = Skills.STEPS[Skills.step(one, _area)]
		_filled = floori(Skills.progress(one, _area) * BITS)
		queue_redraw()


	func _make_custom_tooltip(for_text: String) -> Object:
		return PixelLabel.new(for_text, Brush.LIGHT, Brush.WORDS, StaffTab.WIDTH * 0.7)


	func _draw() -> void:
		var base := Brush.capital(TillCard.WORDS) + 2.0
		Brush.write(self, Skills.NAMES[_area], Vector2(0.0, base), Chunky.FAINT, TillCard.WORDS)
		Brush.write(self, _step, Vector2(size.x - Brush.words_size(_step, -1.0, TillCard.WORDS).x, base), Brush.LIGHT, TillCard.WORDS)
		var box := Rect2(0.0, roundf(base + 5.0), roundf(size.x), HIGH)
		draw_rect(box, Brush.DARK.darkened(0.5))
		draw_rect(Rect2(box.position, Vector2(roundf(box.size.x * _filled / BITS), HIGH)), PlainLook.HIGHLIGHT)
		draw_rect(box, PlainLook.FAINT.darkened(0.35), false, 2.0)
