class_name SleepPanel
extends ChunkyPanel

# Making sure before lying down for the night, since it's easy to press Z or click a bed by mistake. By day it asks when to
# wake up: at a time I pick, up to the evening, when a delivery's due, or in the morning.

signal closed
# wake is the hour to get up today, or 0 for in the morning.
signal sure(bed: int, wake: float)
signal taken

const WIDTH := 300.0
const TOGETHER := "Once half of everyone here is asleep, and nobody's still out, the night goes faster. Once everyone is, it's morning. You can get up again with Z."
const ALONE := "Morning comes once you're asleep."
const WHEN := "When would you like to wake up?"
const EARLY_TOGETHER := "Time goes by fast once everyone here is asleep. You can get up again with {sleep}."
const EARLY_ALONE := "Time goes by fast while you're asleep. You can get up again with {sleep}."
const GROUND := " Sleeping on the ground leaves you {how}."
const EARLY_GROUND := " A whole night on the ground leaves you {how}."
const GROGGY := "groggy until %s, and with less energy for the day"
const SORE := "sore until %s"
# What a nap costs: traffic keeps its own time, and wages go by the clock.
const QUIET := " Few drivers stop in that time."
const QUIET_PAID := " Few drivers stop in that time, and staff are still paid."
const NO_PAY := " There isn't enough money for wages yet. If there still isn't by morning, %s will leave."
const DELIVERY := "When the delivery's due, %s"
const WAKE := "Wake me at %s"
# As tall as the buttons with a picture on.
const WAKE_PAD := Vector2(10.0, 14.0)

# Which bed, or 0 for the ground where I am.
var bed: int
# A bed I'd walk over to, and where I was when I asked.
var is_over_there := false
var asked_at := Vector2.ZERO
# Asked by day, about today.
var is_early := false

var _body := Chunky.stack([], 8)
var _about: PixelLabel
# By day only.
var _picker: WakePicker
var _wake: ChunkyButton
var _delivery: ChunkyButton
# The hour the next delivery's due today, or -1.
var _due := -1.0


func _init(bed_id: int, walks_from: Variant = null) -> void:
	bed = bed_id
	is_over_there = walks_from != null
	asked_at = walks_from if is_over_there else Vector2.ZERO
	super([_body])
	_fill()


# Asks about the night once the evening's here. Nothing else moves while the time's being wound.
func _process(_delta: float) -> void:
	if not Session.is_in():
		return
	if is_early != _has_time_to_nap():
		_fill()
	elif not is_early or not _picker.is_held():
		_keep_up()


static func _has_time_to_nap() -> bool:
	return Day.soonest_wake(Session.state.hour) <= Day.CAN_SLEEP_FROM


func _fill() -> void:
	for part in _body.get_children():
		_body.remove_child(part)
		part.queue_free()
	is_early = _has_time_to_nap()
	var yes := ChunkyButton.new([{"icon": "bed"}, {"words": "In the morning" if is_early else "Sleep"}, Keys.part("sleep")], func(): sure.emit(bed, 0.0))
	yes.is_main = not is_early
	var no := ChunkyButton.new([{"words": "Not yet"}, {"key": "Esc"}], func(): closed.emit())
	var title := WHEN if is_early else "Sleep in that bed?" if is_over_there else "Go to sleep in this bed?" if bed != 0 else "Go to sleep here?"
	_about = Chunky.paragraph(_about_words(), WIDTH, Brush.WORDS - 1, Chunky.FAINT)
	_body.add_child(Chunky.label(title, Chunky.TITLE))
	_body.add_child(_about)
	if is_early:
		_add_times()
	_body.add_child(Chunky.row([yes, no], 10))
	_keep_up()
	reset_size()


func _about_words() -> String:
	var is_alone: bool = Session.state.people.values().filter(func(person): return person.here).size() <= 1
	var about := (EARLY_ALONE if is_early and is_alone else EARLY_TOGETHER if is_early else ALONE if is_alone else TOGETHER)
	if is_early:
		about += QUIET if Session.state.get("staff", {}).is_empty() else QUIET_PAID
	if bed == 0:
		var how := GROGGY % Day.words(Energy.NIGHTS.ground.until) if Energy.is_on(Session.state) else SORE % Day.words(Energy.SORE.ground)
		about += (EARLY_GROUND if is_early else GROUND).replace("{how}", how)
	var leaving: Array = Session.state.get("unpaid", [])
	if not leaving.is_empty():
		about += NO_PAY % Things.names(leaving.map(func(name): return Names.first_of(name)))
	return about.replace("{sleep}", Keys.cap("sleep"))


# When to get up today: at the time I pick, or when the next delivery's due.
func _add_times() -> void:
	_picker = WakePicker.new()
	_wake = ChunkyButton.new([], _wake_then, true)
	_wake.pad = WAKE_PAD
	_picker.changed.connect(_name_wake)
	_name_wake()
	_delivery = ChunkyButton.new([], func(): sure.emit(bed, _due))
	_due = -1.0
	_delivery.hide()
	for part in [_picker, _wake, _delivery]:
		_body.add_child(part)


func _name_wake() -> void:
	_wake.parts = [{"words": WAKE % Day.words(_picker.hour)}, {"key": "Enter"}]


func _wake_then() -> void:
	sure.emit(bed, _picker.hour)


# Friends come and go, staff are taken on, and deliveries are ordered and go by.
func _keep_up() -> void:
	var about := _about_words()
	if about != _about.text:
		_about.text = about
	if not is_early:
		return
	var due := Pages.next_today(Session.state)
	if due == _due:
		return
	_due = due
	_delivery.visible = due > 0.0
	_delivery.parts = [{"icon": "crate"}, {"words": DELIVERY % Day.words(due)}]


# By day, the arrow keys wind the time and Enter takes it. True when the key was for that.
func hear_key(event: InputEvent) -> bool:
	if not is_early:
		return false
	if event is InputEventKey and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not event.echo:
			_wake_then()
		return true
	return _picker.hear_key(event)


# Nothing to ask once I'm asleep, or the bed's gone or someone else is in it.
func refresh() -> void:
	var state := Session.state
	var is_gone: bool = bed != 0 and (not state.builds.has(bed) or state.people.keys().any(func(one): return one != Session.me and state.people[one].get("bed", 0) == bed))
	if state.people[Session.me].asleep or is_gone:
		if is_gone and state.builds.has(bed):
			taken.emit()
		closed.emit()
