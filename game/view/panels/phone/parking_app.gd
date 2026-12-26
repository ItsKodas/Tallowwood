class_name ParkingApp
extends VBoxContainer

# Where people park: the road and the front of the land from above, with the bays, who each is for, and the roadside marked
# No parking. Anyone here can change them, the same as at the bay itself. The phone turns sideways for it: the map fills
# the left, with what's under the pointer on a line below it, and the panel beside it has the count, the warnings, and
# how it works or the picked bay's buttons.

const HOW := "Click a bay to choose who parks there. Drag along the highway to mark No parking. Drag over a mark to clear it. Nobody parks across a path or road to the highway. The wheel slides along the highway."
const NO_PARKING_YET := "No parking yet. Lay a road and car spaces from the Parking tab of the build menu."
const NOWHERE := "%s: nowhere to stop"
# One line under the map, never wider than the screen, even with the longest name.
const MARKED_BY := "Marked by %s"
const ROADSIDE := "Drag to mark No parking"
const PATH_END := "Path to the highway, kept clear"
const DRIVEWAY_END := "Road, kept clear"
const CAR_SPACE := "Car space"
# Who the count can't tell you about, when they've nowhere at all.
const ALSO := {"truck": "Delivery truck", "semi": "Big rigs"}
# What can change how many park, or the room for a pallet.
const COUNTS_AFTER := ["build", "no_parking", "parking", "wild", "piece", "soil", "garden", "plans", "wanted", "roof", "unroof"]
# The side panel, and the room round what's in it, as Storage has it.
const WIDE := 300.0
const PAD := 8.0
# What's in the panel is this wide, leaving room for the scroll bar.
const INNER := WIDE - PAD * 2.0 - ChunkyScroll.ROOM - ChunkyScroll.BAR
const WORDS := Brush.WORDS - 1

var map := ParkingMap.new()
# The side panel, beside the map.
var panel: ChunkyPanel
var _count := Chunky.label("")
var _warnings := Chunky.stack([], 4)
var _pointing := Chunky.label(" ", WORDS, Chunky.FAINT)
# Whether there's any bay or car space at all.
var _has_bays := false
var _below := Chunky.stack([], 6)
# {setting: its button}, for the picked bay.
var _settings := {}
var _is_stale := true
# Where paths meet the road, and whether the picked bay has room for a pallet, worked out with the count.
var _path_ends := {}
var _has_pallet_room := true
var _shown_bay := []


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(PhonePanel.head("Parking"))
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The longest name trims rather than widening the phone.
	_pointing.can_trim = true
	_pointing.at_least = PhonePanel.SCREEN_WIDTH
	_pointing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := Chunky.stack([map, _pointing], 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll := ChunkyScroll.new(Chunky.stack([_count, _warnings, _below], 10))
	# As tall as the panel, whatever's in it: the wheel moves the rest.
	scroll.at_most = 0.0
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel = ChunkyPanel.new([scroll], PAD, 8)
	panel.line = PhonePanel.EDGE
	panel.custom_minimum_size.x = WIDE
	var body := Chunky.row([left, panel], 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	map.picked.connect(pick)
	map.marked.connect(func(from: int, to: int, is_on: bool): Session.ask("no_parking", {"from": from, "to": to, "is_on": is_on}))
	refresh()


func _ready() -> void:
	Session.changed.connect(func(change: Dictionary):
		if change.do in COUNTS_AFTER:
			_is_stale = true)


# The bay that's picked, for the phone to come back to.
func where() -> Variant:
	return map.picked_id


# Back to a bay, if it's still one. Otherwise nothing's picked.
func go_to(page: Variant) -> void:
	if page is int and Parking.is_bay(Session.state.builds.get(page, {}).get("what", "")):
		pick(page)


func pick(id: int) -> void:
	map.picked_id = id
	map.queue_redraw()
	_shown_bay = []
	_is_stale = true
	refresh()


func setting_button(setting: String) -> ChunkyButton:
	return _settings.get(setting)


# Time goes by while it's open, so it looks every frame. Counting only happens when something's changed.
func refresh() -> void:
	if not Session.is_in():
		return
	if _is_stale:
		_is_stale = false
		_recount()
	_show_bay()
	var words := _pointing_words()
	if _pointing.text != words:
		_pointing.text = words


func _recount() -> void:
	var state := Session.state
	_count.text = "Parks %d tonight" % Parking.tonight(state)
	_path_ends = Parking.path_ends(state)
	map.path_ends = _path_ends
	map.driveway_ends = Parking.driveway_ends(state)
	_has_bays = state.builds.values().any(func(build: Dictionary) -> bool: return Parking.is_bay(build.what) or build.what == Parking.SPACE)
	var bay: Dictionary = state.builds.get(map.picked_id, {})
	_has_pallet_room = bay.is_empty() or Parking.setting(bay) != "deliveries" or Orders.has_pallet_room(state, bay)
	for part in _warnings.get_children():
		_warnings.remove_child(part)
		part.queue_free()
	for kind in ALSO:
		if not Parking.has_room_for(state, kind):
			var words := Parking.BIG_RIGS_NOWHERE if kind == "semi" else NOWHERE % ALSO[kind]
			_warnings.add_child(PhonePanel.words(words, WORDS, News.COLORS[News.WARNING], INNER))
	for words in CarParkRoute.unused_words(LaneMap.of(state)):
		_warnings.add_child(PhonePanel.words(words, WORDS, News.COLORS[News.WARNING], INNER))
	_warnings.visible = _warnings.get_child_count() > 0


func _pointing_words() -> String:
	var state := Session.state
	if not map.hover.is_finite() or map.is_dragging():
		return " "
	var bay := ParkingMap.bay_at(state, map.hover)
	if bay != 0:
		return "%s: %s" % [Things.BUILDS[state.builds[bay].what].name, Parking.NAMES[Parking.setting(state.builds[bay])]]
	if map.hover.y >= 0.0:
		return _car_park_words(state, Vector2i(map.hover.floor()))
	var marks: Dictionary = state.get("no_parking", {})
	var x := ParkingMap.column(map.hover.x)
	if marks.has(x):
		return MARKED_BY % marks[x]
	if map.driveway_ends.has(x):
		return DRIVEWAY_END
	return PATH_END if _path_ends.has(x) else ROADSIDE


# Over a car space, what it is or why cars won't use it; over driveway they can't drive, why not.
static func _car_park_words(state: Dictionary, cell: Vector2i) -> String:
	var lanes := LaneMap.of(state)
	for build: Dictionary in state.builds.values():
		if build.what == Parking.SPACE and build.get("left", 0) <= 0 and Plot.area(build).has_point(cell):
			var unused := CarParkRoute.why_not(lanes, Vector2i(build.cell))
			return CAR_SPACE if unused == "" else unused
	var why: String = lanes.why_at.get(cell, "")
	return why if why != "" else " "


# Who the picked bay is for, or how it works when none is picked.
func _show_bay() -> void:
	var state := Session.state
	var bay: Dictionary = state.builds.get(map.picked_id, {})
	if bay.is_empty():
		map.picked_id = 0
	var now := [map.picked_id, Parking.setting(bay) if not bay.is_empty() else "", _has_bays, _has_pallet_room]
	if now == _shown_bay:
		return
	_shown_bay = now
	_settings = {}
	for part in _below.get_children():
		_below.remove_child(part)
		part.queue_free()
	if bay.is_empty():
		_below.add_child(PhonePanel.words(HOW, WORDS, Brush.LIGHT, INNER))
		if not _has_bays:
			_below.add_child(PhonePanel.words(NO_PARKING_YET, WORDS, Chunky.FAINT, INNER))
		return
	_below.add_child(PhonePanel.words("%s. %s" % [Things.BUILDS[bay.what].name, Parking.kind_words(bay)], Brush.WORDS, Brush.LIGHT, INNER))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.custom_minimum_size.x = INNER
	for setting in Parking.SETTINGS:
		if setting == "big_rigs" and bay.what != "long_bay":
			continue
		var id := map.picked_id
		var button := ChunkyButton.new([{"words": Parking.NAMES[setting]}], func(): Session.ask("parking", {"id": id, "parks": setting}), Parking.setting(bay) == setting)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_settings[setting] = button
		grid.add_child(button)
	_below.add_child(grid)
	if not _has_pallet_room:
		_below.add_child(PhonePanel.words(Parking.NO_PALLET, WORDS, News.COLORS[News.WARNING], INNER))
