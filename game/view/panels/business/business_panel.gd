class_name BusinessPanel
extends ChunkyPanel

# The Y screen: running the business, in tabs. Counters has a card for each till in one zone: it opens on the zone I'm
# standing in, or the nearest, and the arrows go through the rest. The other tabs are about the whole place, so they have its
# name there instead: Staff is who works here, Sign what the road sign shows, and Money what each day made. OPEN at the top
# is the whole stop's, every zone at once, and a click closes or opens the lot. Everything in it works from anywhere.
# Closing it tells everyone else which tills I changed, once each.

signal closed
# The tills to outline on the land: the card under the pointer's, or [] for none.
signal outline(ids: Array)
# The Staff tab wants me to click where someone on staff works.
signal pick(name: String)
# A pencil: I'd like to call a till, or the shop, something.
signal rename_till(till: int)
signal rename_zone(zone: int)
# A till's Edit: I'd like to change what it sells.
signal edit_till(till: int)

const COUNTERS := "Counters"
const STAFF := "Staff"
const SIGN := "Sign"
const MONEY := "Money"
const TABS := [COUNTERS, STAFF, SIGN, MONEY]
const ZONE_OF := "zone %d of %d"
# At the top of the other tabs, when the place has no name yet.
const NO_NAME := "The truck stop"
const OPEN := "OPEN"
const CLOSED := "CLOSED"
const TO_CLOSE := "The whole stop is open. Click to close every shop. Drivers can still stop for a rest."
const TO_OPEN := "The whole stop is closed. Click to open it."
# How often the zone's note is worked out again, as working it out takes a few milliseconds.
const NOTE_EVERY := 0.5
# The list is never shorter than this, however little room there is.
const LEAST_LIST := 60.0
# The Money tab is always this tall if there's room, whatever sold, so the graph stays put as I pick days along it.
const MONEY_HIGH := 760.0

var tab := ""
var zone := 0
# The tills I've asked to change while it's been open, {id: true}.
var changed := {}
# Under the cards: the zone has no till, or has goods that are only in a stockpile. "" otherwise.
var note := Chunky.paragraph("", TillCard.WIDTH, TillCard.WORDS, News.COLORS[News.WARNING])
# Where it may go, from main, or INF for the whole window.
var room := Vector2.INF

var _back := ChunkyButton.new([{"words": "<"}])
var _next := ChunkyButton.new([{"words": ">"}])
var _name := Chunky.label("", Brush.WORDS + 2)
var _rename := IconButton.new("pencil")
var _of := Chunky.label("", TillCard.WORDS, Chunky.FAINT)
# The place's name, on every tab but Counters.
var _place := Chunky.label("", Brush.WORDS + 2)
var _gap := Control.new()
var _head: HBoxContainer
var open_button := OpenButton.new([{"words": OPEN}])
var _money := ChunkyLine.new([])
# {tab: its button}
var _tabs := {}
var staff_tab := StaffTab.new()
var sign_tab := SignTab.new()
var money_tab := MoneyTab.new()
var _list := Chunky.stack([], 8)
# The cards and the other tabs, only the open one showing.
var _body := Chunky.stack([_list, staff_tab, sign_tab, money_tab], 0)
var _scroll := ChunkyScroll.new(_body)
# {till: TillCard}, lowest id first.
var _cards := {}
# The tills the cards were drawn for, and every menu board and its till as they were then (Promotion.boards, which makes a new one
# whenever something's built, moved, finished or taken down).
var _shown := []
var _boards_shown := []
var _hover := 0
var _note_left := 0.0


func _init(open_tab: String, open_zone: int) -> void:
	var ids := _zone_ids()
	zone = open_zone if open_zone in ids else ids[0] if not ids.is_empty() else 0
	tab = open_tab if open_tab in TABS else COUNTERS if zone != 0 else SIGN
	_back.pressed.connect(step_zone.bind(-1))
	_next.pressed.connect(step_zone.bind(1))
	_rename.tooltip_text = "Rename this shop"
	_rename.pressed.connect(func(): rename_zone.emit(zone))
	# Sets the stop to the other of what's shown, so two friends pressing it together agree.
	open_button.pressed.connect(func(): Session.ask("open_up", {"is_closed": not open_button.is_closed}))
	for part in [_back, _next, _name, _rename, _of, _place, open_button, _money]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place.can_trim = true
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head = Chunky.row([_back, _name, _rename, _next, _of, _place, _gap, open_button, _money], 8)
	var tabs := Chunky.row([], 4)
	for name in TABS:
		_tabs[name] = ChunkyButton.new([{"words": name}], show_tab.bind(name))
		tabs.add_child(_tabs[name])
	var room_between := Control.new()
	room_between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_child(room_between)
	tabs.add_child(ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit()))
	note.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	staff_tab.pick.connect(func(name: String): pick.emit(name))
	staff_tab.turned.connect(func(): _scroll.scroll_vertical = 0)
	money_tab.turned.connect(func(): _scroll.scroll_vertical = 0)
	# As wide as a card on every tab, so going between them doesn't jump.
	_body.custom_minimum_size.x = TillCard.WIDTH
	_scroll.at_most = LEAST_LIST
	super([_head, tabs, money_tab.pinned, _scroll, note], 14.0, 10)
	show_tab(tab)


# The zone I'm standing in, or else the one with a tile nearest me (the lower id on a tie), or 0 with no zones.
static func zone_for(state: Dictionary, spot: Vector2) -> int:
	var zones: Dictionary = state.get("zones", {})
	var here := Zones.zone_at(state, Vector2i(spot.floor()))
	if here != 0:
		return here
	var ids := zones.keys()
	ids.sort()
	var best := 0
	var least := INF
	for id in ids:
		for cell: Vector2i in zones[id].cells:
			var far := Plot.far_from(spot, Rect2i(cell, Vector2i.ONE))
			if far < least:
				best = id
				least = far
	return best


func cards() -> Array:
	return _cards.values()


func card_of(till: int) -> TillCard:
	return _cards.get(till)


# Scrolled so this till's card shows, for coming back to it. It waits for the cards to be laid out.
func go_to(till: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree() and _cards.has(till):
		_scroll.ensure_control_visible(_cards[till])


func show_tab(name: String) -> void:
	if not name in TABS:
		return
	if tab != name:
		_scroll.scroll_vertical = 0
	tab = name
	_scroll.fills = tab == MONEY
	_scroll.keeps_room = tab == MONEY
	for one in _tabs:
		_tabs[one].is_main = one == tab
	_list.visible = tab == COUNTERS
	staff_tab.visible = tab == STAFF
	sign_tab.visible = tab == SIGN
	money_tab.visible = tab == MONEY
	money_tab.pinned.visible = tab == MONEY
	# Staff opens on everyone's cards, and a click on it goes back to them.
	staff_tab.edit("")
	for each: Control in [staff_tab, sign_tab, money_tab]:
		if each.visible:
			each.refresh()
	_draw_head()
	_draw_body()


# The arrows: on through the zones, lowest id first, and round again.
func step_zone(way: int) -> void:
	var ids := _zone_ids()
	if ids.is_empty():
		return
	zone = ids[posmod(maxi(ids.find(zone), 0) + way, ids.size())]
	_draw_head()
	_draw_body()


# Only what's about this zone's tills, the staff, the whole place or the zones redraws anything, so a busy plot doesn't
# make it flicker. A queue getting longer or shorter only changes its card's count.
func refresh_for(change: Dictionary) -> void:
	match change.get("do", ""):
		"build":
			var id: int = change.get("id", 0)
			# The road sign may have gone up, or been taken down.
			if tab == SIGN:
				sign_tab.refresh()
			var is_board: bool = change.build != null and change.build.what == "menu_board" or _cards.values().any(func(card): return card.has_board(id))
			if tab == COUNTERS and _tills() != _shown:
				_draw_body()
			elif is_board or tab == COUNTERS and not is_same(Promotion.boards(Session.state), _boards_shown):
				_redraw_old()
			elif _cards.has(change.get("id", 0)):
				var card: TillCard = _cards[change.id]
				if card.is_old():
					card.redraw()
				else:
					card.show_waiting()
		"shop", "money":
			_draw_head()
			sign_tab.refresh()
			_refresh_money()
		"sale", "donated", "wasted", "eaten":
			_refresh_money()
		# A new day, with yesterday put with the others. Main closes Y at the morning card, but it's right either way.
		"morning":
			_refresh_money()
			sign_tab.refresh()
		"rest_open", "called":
			_draw_head()
			sign_tab.refresh()
		"promotes", "renamed", "sign_letters":
			sign_tab.refresh()
		# A meal may be off its till's list, or back on it, with nothing done to its board.
		"promo_lit":
			sign_tab.refresh()
			_redraw_old()
		"keep":
			for card: TillCard in _cards.values():
				card.show_keep()
		"staff":
			staff_tab.refresh()
			_refresh_money()
		"staff_skill", "showed", "unpaid":
			staff_tab.refresh()
		# A new chapter has room for more staff.
		"unlock":
			staff_tab.refresh()
		# The hour moves who's on shift, which is what the Staff tab's "already works this" follows, and what they've cost so far.
		"clock":
			staff_tab.refresh()
			_refresh_money()
		"zone", "zone_name", "zone_cells", "kept_out":
			staff_tab.refresh()
			if not zone in _zone_ids():
				var ids := _zone_ids()
				zone = ids[0] if not ids.is_empty() else 0
			_draw_head()
			# With no zones left, as it opens with none.
			if zone == 0 and tab == COUNTERS:
				show_tab(SIGN)
			elif tab == COUNTERS and _tills() != _shown:
				_draw_body()


# Only while it's showing, as things sell all day.
func _refresh_money() -> void:
	if tab == MONEY:
		money_tab.refresh()


func _redraw_old() -> void:
	_boards_shown = Promotion.boards(Session.state)
	for card: TillCard in _cards.values():
		if card.is_old():
			card.redraw()
		else:
			card.show_waiting()


func _zone_ids() -> Array:
	var ids: Array = Session.state.get("zones", {}).keys()
	ids.sort()
	return ids


func _tills() -> Array:
	return Tills.in_zone(Session.state, zone) if zone != 0 else []


# < Cafe > zone 2 of 3 on Counters, or the place's name on the rest, and whether we're open, and the money.
func _draw_head() -> void:
	var state := Session.state
	var ids := _zone_ids()
	var has_zone := zone != 0 and tab == COUNTERS
	_name.text = state.zones[zone].name if has_zone else ""
	_of.text = ZONE_OF % [ids.find(zone) + 1, ids.size()] if has_zone else ""
	_rename.visible = has_zone
	for part in [_name, _of, _gap]:
		part.visible = has_zone
	_place.visible = not has_zone
	_place.text = state.place_name if state.get("place_name", "") != "" else NO_NAME
	for arrow in [_back, _next]:
		arrow.visible = has_zone
		arrow.disabled = ids.size() < 2
	var is_closed: bool = state.get("is_closed", false)
	open_button.show_closed(is_closed)
	_money.parts = [{"icon": "coin"}, {"words": "$%d" % state.get("money", 0)}]


func _draw_body() -> void:
	# A Keep back number everyone hasn't heard yet stays when a friend's till finishing draws them again.
	var kept := {}
	for id in _cards:
		kept[id] = {"keep_boxes": _cards[id].keep_boxes, "open_boards": _cards[id].open_boards}
	for part in _list.get_children():
		_list.remove_child(part)
		part.queue_free()
	_cards = {}
	_shown = _tills() if tab == COUNTERS else []
	_boards_shown = Promotion.boards(Session.state)
	for id in _shown:
		var card := TillCard.new(id, kept.get(id, {}))
		card.hovered.connect(_hovered)
		card.rename.connect(rename_till.emit)
		card.edit.connect(edit_till.emit)
		card.touched.connect(func(till: int): changed[till] = true)
		_cards[id] = card
		_list.add_child(card)
	if _hover != 0 and not _cards.has(_hover):
		_hovered(_hover, false)
	_say()


func _hovered(till: int, is_in: bool) -> void:
	if is_in:
		_hover = till
		outline.emit([till])
	elif _hover == till:
		_hover = 0
		outline.emit([])


# Said only when it's that nothing here sells, or that goods are only in a stockpile: the rest is for the Storage app.
func _say() -> void:
	_note_left = NOTE_EVERY
	var words := Stocking.note(Session.state, zone) if tab == COUNTERS and zone != 0 else ""
	if words != Stocking.NO_TILL and not words.ends_with(Stocking.ONLY_IN_PILE.trim_prefix("%s")):
		words = ""
	if note.text != words:
		note.text = words
		note.color = Stocking.ink_for(words)
	note.visible = words != ""


func _process(delta: float) -> void:
	_fit()
	_note_left -= delta
	if _note_left <= 0.0:
		_say()


# As tall as it can be in the room it has, and no taller: the cards scroll past that.
func _fit() -> void:
	# As tall with the place's name as with the arrows and pencil, so the tabs under it stay put.
	_head.custom_minimum_size.y = _head.get_children().reduce(func(most, part): return maxf(most, part.get_combined_minimum_size().y), 0.0)
	var within := room if room.is_finite() else get_viewport_rect().size - Vector2.ONE * Hud.MARGIN * 2.0
	if tab == MONEY:
		within.y = minf(within.y, MONEY_HIGH)
	var others := get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	# Rounded down, as a size is rounded up and a part of a pixel would overflow the room.
	var most := maxf(floorf(within.y - others), LEAST_LIST)
	if not is_equal_approx(_scroll.at_most, most):
		_scroll.at_most = most
		reset_size()


# However it closes, everyone else hears once which tills I changed.
func _exit_tree() -> void:
	if changed.is_empty():
		return
	var ids := changed.keys()
	ids.sort()
	changed = {}
	Session.ask("till_news", {"ids": ids})


# The whole stop's switch: OPEN on green or CLOSED on red, the colours of the boards over the tills. A click sets the other.
class OpenButton extends ChunkyButton:
	var is_closed := false

	func show_closed(value: bool) -> void:
		is_closed = value
		tooltip_text = TO_OPEN if value else TO_CLOSE
		parts = [{"words": CLOSED if value else OPEN}]

	# As wide for either word, so nothing beside it moves.
	func _fit() -> void:
		super()
		if is_inside_tree():
			custom_minimum_size.x = ceilf(Brush.words_size(CLOSED).x + pad.x * 2.0)

	func _draw() -> void:
		var brush := Brush.new(self)
		var fill := Overlay.BOARD_CLOSED if is_closed else Overlay.BOARD_OPEN
		brush.box(Rect2(Vector2.ZERO, size), fill.lightened(0.15) if is_hovered() else fill, Brush.LIGHT, true)
		brush.line(parts, ((size - brush.line_size(parts)) / 2.0).round(), Brush.LIGHT)
