class_name DeedsCard
extends ChunkyPanel

# The deeds nearest paying points, in the top left where the first-days guide was, once that's done or skipped. They're the
# same ones as the phone's Points page (TreeApp.nearest), the closest first. The list stays as it is all day unless one of
# them's done, so it doesn't jump about: that one's ticked for a moment, then the next takes its place. A new day picks again.
#
# Hide shrinks it to a button on this PC, and it's kept with the other settings.

const MOST := 4
const WIDTH := 270.0
const GAP := 8.0
const ROOM := 12.0
const ROW_GAP := 6
# Counting what stands goes through everything built, so not every frame.
const LOOKS_EVERY := 0.5
# With nothing left to do, how often it looks for something new.
const LOOKS_AGAIN := 5.0
# How long one that's done stays up, ticked.
const DONE_SECONDS := 4.0
# How far down the window it can go, as a share of it.
const LOWEST := 0.6
const TITLE := "Next points"
const TO_SPEND := "You've got %d to spend in Research."
const LINE := "%s, %s, pays %d point%s"
const DONE_LINE := "%s, %d point%s"
const SHOW := "Show points"

# Hide was pressed. See main for where it's kept.
var is_put_away := false
# Called when that changes.
var changed := func() -> void: pass
var _title := Chunky.label(TITLE, Brush.WORDS + 1, Brush.LIGHT)
var _top := HBoxContainer.new()
var _list := Chunky.stack([], 4)
var _purse := KeyWords.new(WIDTH, Brush.WORDS - 2, PlainLook.RATINGS.good)
var _hide: ChunkyButton
var _show: ChunkyButton
# What's on the list: [{"deed": [key, how many], "tier", "pays", "words", "done_at"}], done_at only once it is.
var _shown: Array = []
var _looked_at := -INF
# The day they were picked.
var _day := -1
# How wide its words go (see GuideCard.WIDTH).
var _across := WIDTH


func _init() -> void:
	_hide = ChunkyButton.new([{"words": "Hide"}], _put_away.bind(true))
	_show = ChunkyButton.new([{"words": SHOW}], _put_away.bind(false))
	for button: ChunkyButton in [_hide, _show]:
		button.pad = Vector2(8.0, 4.0)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.custom_minimum_size.x = WIDTH
	_top.add_child(_title)
	_top.add_child(_hide)
	super([_top, _list, _purse, _show], ROOM, ROW_GAP)
	visible = false
	# Only the buttons take clicks: the rest of it never gets in the way of the land under it.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# The button to bring it back has a box of its own.
func _draw() -> void:
	if not is_put_away:
		super()


# A new game.
func forget() -> void:
	_shown = []
	_looked_at = -INF


func _put_away(away: bool) -> void:
	is_put_away = away
	_looked_at = -INF
	changed.call()


# Whether there's anything to show. The guide says what to do until it's over.
func wants(state: Dictionary) -> bool:
	if Tutorial.is_on(state):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if _shown.is_empty() and now - _looked_at > LOOKS_AGAIN:
		var has_some := not TreeApp.nearest(state, Unlocks.standing(state)).is_empty()
		_looked_at = -INF if has_some else now
		return has_some
	return not _shown.is_empty()


# corner is what it goes under.
func show_state(state: Dictionary, me: String, corner: Rect2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var top := corner.end.y + GAP
	if now - _looked_at > LOOKS_EVERY:
		_looked_at = now
		_look(state, me, now)
		_squeeze(get_viewport_rect().size.y * LOWEST - top)
	reset_size()
	position = Vector2(corner.position.x, top).round()


func _look(state: Dictionary, me: String, now: float) -> void:
	var stand := Unlocks.standing(state)
	if state.day != _day:
		_day = state.day
		_shown = _shown.filter(func(one: Dictionary) -> bool: return one.has("done_at"))
	_pick(state, stand, now)
	_across = clampf(WIDTH * Pixels.of(self) / Pixels.UNITS, WIDTH, maxf(get_viewport_rect().size.x * GuideCard.MOST_ACROSS, WIDTH))
	_top.custom_minimum_size.x = _across
	_purse.wide = _across
	get_theme_stylebox("panel").set_content_margin_all(0.0 if is_put_away else ROOM)
	queue_redraw()
	for part: Control in [_top, _list, _purse]:
		part.visible = not is_put_away
	_show.visible = is_put_away
	if is_put_away:
		return
	for i in _shown.size():
		var one: Dictionary = _shown[i]
		var row: GuideCard.TaskRow = _list.get_child(i)
		var is_done: bool = one.has("done_at")
		var s := "" if one.pays == 1 else "s"
		row.visible = true
		row.say(DONE_LINE % [one.words, one.pays, s] if is_done else LINE % [one.words, Unlocks.progress(state, one.deed, stand), one.pays, s])
		row.show_as(is_done, not is_done, true)
		row.widen(_across)
	var purse := TreeApp.balance_of(state, Unlocks.player_of(state, me))
	_purse.text = TO_SPEND % purse
	_purse.keep_up()
	_purse.visible = purse > 0


# Ticks what's been done since, and fills the places of the ones that have been up long enough.
func _pick(state: Dictionary, stand: Dictionary, now: float) -> void:
	for one: Dictionary in _shown:
		if not one.has("done_at") and (int(state.get("tiers", {}).get(one.deed[0], 0)) > one.tier or Unlocks.is_done(state, [one.deed], stand)):
			one.done_at = now
	var was := _shown
	_shown = _shown.filter(func(one: Dictionary) -> bool: return now - one.get("done_at", now) < DONE_SECONDS)
	var up := _shown.map(func(one: Dictionary) -> String: return one.deed[0])
	for one: Dictionary in TreeApp.nearest(state, stand):
		if _shown.size() >= MOST:
			break
		if not one.deed[0] in up:
			_shown.append(one)
	if _shown == was and _list.get_child_count() == _shown.size():
		return
	for row in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	for one: Dictionary in _shown:
		_list.add_child(GuideCard.TaskRow.new({"words": one.words}))


# In a small window the last ones go.
func _squeeze(room: float) -> void:
	var rows := _list.get_children()
	rows.reverse()
	for row: Control in rows.slice(0, maxi(rows.size() - 1, 0)):
		if is_put_away or get_combined_minimum_size().y <= room:
			return
		row.visible = false
