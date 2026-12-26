class_name Overlay
extends Control

# Words right on the world: names, what I just got, what someone paid, what a workbench is making, who's asleep, and which
# storage holds what's in my hand.

const RISE := 34.0
const SECONDS := 1.5
# In chunky pixels, so pictures never cover each other.
const STACKED := 15.0
const ZED_SECONDS := 1.6
const NOTE_OFF := Vector2(18.0, 14.0)
const NOTE_WIDTH := 300.0
# The names of friends outside stay this far in from the edges.
const KEEPS_IN := Vector2(60.0, 24.0)
# Over a workbench.
const BAR := Vector2(46.0, 5.0)
const BENCH_HIGH := 2.0
# And the Cook's clock over a fryer.
const CLOCK_HIGH := 1.7
# Over a counter, where its order goes.
const OPEN_HIGH := 1.5
const BOARD_OPEN := Color("3f7d46")
const BOARD_CLOSED := Color("b23a34")
# In build mode, how far in from the edge the arrow to my character sits, and how big it is.
const ARROW_IN := 26.0
const ARROW_SIZE := 11.0
# Underground, which way's out: up the top in the middle, out of the way of what's being dug and dim enough to leave the dark alone.
# With how far there is to walk: a tile's a metre.
const WAY_OUT := "Way out, %d m"
const TO_LANDING := "Landing, %d m"
# With one this near there's nothing to point to.
const AT_LANDING := 4
const WAY_OUT_DOWN := 36.0
const WAY_OUT_CELLS := 15
const WAY_OUT_STAYS := deg_to_rad(36.0)
# How long it's been wrong for before it turns, so squeezing past a corner doesn't make it jump and back.
const WAY_OUT_WAITS := 0.12
const WAY_OUT_COLOUR := Color("9a8f86")
const WAY_OUT_SHINE := Color("c4b8a6")
const ON_IT := "%s's on it"
const TAG_PAD := Vector2(5.0, 3.0)
# Over storage that holds some of what's in my hand.
const STORE_HIGH := 1.8
# The "!" over the mailbox, and how long each hop takes.
const NEWS_HIGH := 1.7
const TREE_HIGH := 2.2
const NEWS_HOPS := 0.8
const STORE_EDGE := Color("8a7a5a")
# A price tag's edge, in town.
const PRICE_EDGE := Color("b59b6a")
# The ring of patience over someone queueing: red in its last quarter, drawn as this many dots of one chunky pixel, this
# many chunky pixels out from its middle (so nine across).
const RING_RED := 0.25
const RING_DOTS := 16
const RING_REACH := 4.0
const SAYS_FOR := 5.0
const SAYS_WIDTH := 220.0
const COUNTER_NEAR := 7.0
# The road sign's words, and a menu board's, on a tag over it while I'm this many tiles away or less: theirs are too small to read.
# The sign's shows before F does anything there. A board's is only as near as its hint, as boards stand where we serve.
const SIGN_NEAR := 5.5
const BOARD_NEAR := 3.2
# The fire danger sign's is read from this side of the highway.
const FIRE_NEAR := 9.5
# How high over the ground the tag's foot is, just clear of the top of each.
const BOARD_HIGH := 1.05
# How often a tag that's moved aside looks for a nearer place.
const READ_LOOKS := 1.0
const READ_PAD := Vector2(8.0, 5.0)
const READ_GAP := 2.0
const ME_HIGH := 1.7

# For beside the pointer, or "".
var note := ""
var pointer := Vector2.ZERO

var _main: Main
# How much of the way a bubble moves each frame towards where there's room for it.
const SLIDES := 0.2
# {text, icon, at, left, up}
var _floating: Array[Dictionary] = []
var _time := 0.0
# What visitors are saying: {id: {words, left, lift}}. lift is how far it's been moved up.
var _sayings := {}
# Where each order pinned at a counter was last drawn.
var _tickets: Array[Rect2] = []
# The tile to walk at to get out of the mine (see Mine.way_out), and what that was worked out for.
var _way_out := Mine.NOWHERE
var _way_out_for := []
# Which of eight ways it points, or -1, and when that was last still right.
var _way_out_shown := -1
var _way_out_since := 0.0
# Its pixels for each way it points, as GuideMarks.arrow_pixels has them.
var _way_out_arrows := {}
# Where I was and what was built when I last looked for something to read, and the sign or board that is, or 0.
var _read_from := []
var _reads := 0
# As an id, for the fire danger sign, which nobody built.
const FIRE_SIGN := -1
# What the sign's tag keeps clear of, as drawn this frame.
var _drawn: Array[Rect2] = []
# How far the tag is from its place over the sign, when it last looked for a nearer place, and how far off the one it found was.
var _read_moved := Vector2.ZERO
var _read_looked := 0.0
var _read_nearer := Vector2.INF
# Drawn after everything else is in its place, and under all of it.
var _read_tag := ReadTag.new(self)


func _init(main: Main) -> void:
	_main = main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_read_tag)


func clear() -> void:
	_floating.clear()
	_sayings.clear()


# A speech bubble over a visitor, for a few seconds.
func say_over(id: Variant, words: String, seconds := SAYS_FOR) -> void:
	_sayings[id] = {"words": words, "left": seconds}


# A friend's been renamed: what they were saying goes with the old name.
func forget(id: Variant) -> void:
	_sayings.erase(id)


# "+4" beside a picture, going up from a spot on the map. Ones from the same spot stack. step puts it that many above where
# it starts instead, for a few that start close together.
# at is a spot at the stop unless is_stop is false. What rises at the stop isn't seen from town.
# is_mine is for what I just picked up: how many I have on me now goes after it, in brackets, unless that's
# fewer than I picked up, as when some went in storage.
func float_up(icon: String, text: String, at: Vector2, step := -1, is_stop := true, is_mine := false) -> void:
	if is_stop and not _main.is_at_stop():
		return
	var same := _floating.filter(func(one): return one.at.distance_to(at) < 1.0 and one.left > SECONDS * 0.6)
	var up := step if step >= 0 else same.size()
	_floating.append({"icon": icon, "text": text, "at": at, "left": SECONDS, "up": up * STACKED * Pixels.of(self), "is_mine": is_mine, "many": text.to_int()})


# How many of it I have on me, in my hands and my backpack.
func _on_me(item: String) -> int:
	return Carry.count(Session.state.people[Session.me], item) if Session.state.get("people", {}).has(Session.me) else 0


# The same for what keeps coming, like what's made at a bench: while the last one's still going up, it's added to that.
func float_more(icon: String, many: int, at: Vector2) -> void:
	for one in _floating:
		if one.get("many", 0) > 0 and one.icon == icon and one.at == at and one.left > SECONDS * 0.2:
			one.many += many
			one.text = "+%d" % one.many
			one.left = maxf(one.left, SECONDS * 0.7)
			return
	var was := _floating.size()
	float_up(icon, "+%d" % many, at)
	if _floating.size() > was:
		_floating[-1].many = many


func _process(delta: float) -> void:
	if _main.is_held():
		delta = 0.0
	_time += delta
	for one in _floating:
		one.left -= delta
	_floating = _floating.filter(func(one): return one.left > 0.0)
	for id in _sayings.keys():
		_sayings[id].left -= delta
		if _sayings[id].left <= 0.0:
			_sayings.erase(id)
	queue_redraw()
	_look_for_words()


func _draw() -> void:
	_drawn.clear()
	if not Session.is_in():
		return
	var brush := Brush.new(self)
	# What's marked at the stop is only seen there. In town, only names, speech and the note are over the street.
	var is_at_stop: bool = _main.is_at_stop()
	# Under names, so they're never hidden.
	if is_at_stop:
		_draw_open(brush)
		_draw_news(brush)
	var places := _main.folks.name_places()
	var names := shown_names()
	for player in places:
		var at := _main.screen.on_screen(places[player])
		var person: Dictionary = Session.state.people.get(player, {})
		if person.is_empty():
			continue
		if person.asleep:
			var zeds := 1 + int(_time / ZED_SECONDS * 3.0) % 3
			brush.words("z".repeat(zeds), at - Vector2(0.0, 26.0))
		if _main.is_indoors() and player != Session.me and not _main.can_see(Vector2(places[player].x, places[player].z)):
			at = at.clamp(KEEPS_IN, Vector2(size.x, _main.hud.top_of_bar()) - KEEPS_IN)
		if player in names:
			brush.words(player, at - Vector2(0.0, 8.0), Brush.WORDS - 1, Folks.colour_of(person).lightened(0.35))
			var room := Brush.words_size(player, -1.0, Brush.WORDS - 1)
			_drawn.append(Rect2(at - Vector2(0.0, 8.0) - room / 2.0, room))
	# On a little dark tag edged in their colour, as it sits on a plan's checks.
	for tag in on_it() if is_at_stop else []:
		var at := _main.screen.on_screen(Vector3(tag.ground.x, 0.6, tag.ground.y))
		var room := Brush.words_size(tag.words, -1.0, Brush.WORDS - 1) + TAG_PAD * 2.0
		var plate := Rect2((at - room / 2.0).round(), room.round())
		brush.box(plate, Brush.DARK, tag.colour.lightened(0.2))
		brush.words(tag.words, at, Brush.WORDS - 1, tag.colour.lightened(0.35))
		_drawn.append(plate)
	var arrow: Variant = edge_arrow()
	if arrow != null:
		_draw_arrow(arrow.at, arrow.angle, _main.folks.marker_colour())
	_draw_way_out(brush)
	if not is_at_stop:
		_tickets.clear()
		_draw_price_tags(brush)
	if is_at_stop:
		_draw_benches(brush)
		_draw_clocks(brush)
		_draw_counters(brush)
		var tags: Array[Rect2] = []
		_draw_order_marks(brush, _draw_storage_marks(brush, tags), tags)
		_drawn.append_array(tags)
		_draw_rings(brush)
		_draw_notebook(brush)
	# Under what anyone says: whoever pays may have a word as the coin goes up.
	for one in _floating:
		var gone: float = 1.0 - one.left / SECONDS
		var at := _main.screen.on_screen(Vector3(one.at.x, 1.0, one.at.y)) - Vector2(0.0, RISE * (1.0 - pow(1.0 - gone, 2.0)) + one.up)
		var parts := [{"icon": one.icon}, {"words": one.text}]
		var many := _on_me(one.icon) if one.is_mine else -1
		if many >= one.many:
			parts.append({"words": "(%d)" % many, "tint": PlainLook.FAINT})
		modulate.a = 1.0
		brush.line(parts, (at - brush.line_size(parts) / 2.0).round())
	# Up over any order pinned at a counter and whatever someone else is saying, so it covers neither.
	var kept := _tickets.duplicate()
	for id in _sayings:
		var head: Variant = _main.above_speaker(id)
		if head == null:
			continue
		var tip := _main.screen.on_screen(head)
		var room := Brush.note_size(_sayings[id].words, SAYS_WIDTH)
		var bubble := Rect2((tip - Vector2(room.x / 2.0, room.y + 18.0)).round(), room)
		# It slides to where it goes, so nothing jumps as they walk past, and never off the top.
		var lift := bubble.position.y - maxf(clear_of(bubble, kept, brush.each * 4.0).position.y, minf(bubble.position.y, 0.0))
		_sayings[id].lift = lerpf(_sayings[id].get("lift", lift), lift, SLIDES)
		bubble.position.y = roundf(bubble.position.y - _sayings[id].lift)
		kept.append(bubble)
		brush.speech(_sayings[id].words, bubble, tip.x)
		_drawn.append(bubble.grow_side(SIDE_BOTTOM, brush.each * 3.0))
	if note != "":
		var room := Brush.note_size(note, NOTE_WIDTH)
		# In build mode it stays above the tray, or its second line would be under it.
		var low := size.y
		if _main.build_mode.is_on and _main.tray.visible and pointer.y < _main.tray.top():
			low = _main.tray.top()
		brush.note(note, Rect2((pointer + NOTE_OFF).min(Vector2(size.x, low) - room).round(), room))


# To the mouth, or the nearest landing if that's nearer. Follows the way I'd walk, not straight there through the rock. It points the way the keys would take me, so holding those is all it
# takes. Worked out again only when I've moved or the floor's changed.
func _draw_way_out(brush: Brush) -> void:
	if _main.folks.place != Mine.IN_MINE or _main.folks.is_riding() or _main.folks.is_out() or not Mine.is_underground(_main.folks.spot):
		_way_out = Mine.NOWHERE
		_way_out_for = []
		_way_out_shown = -1
		return
	var spot: Vector2 = _main.folks.spot
	var now := [spot, Mine.floors]
	if now != _way_out_for:
		_way_out_for = now
		_way_out = Mine.way_out(spot, _way_out)
	var here := Vector2i(spot.floor())
	# A friend who's passed out in the dark comes first, if I can get to them.
	var friend := _friend_down()
	if friend == "" and (_way_out == Mine.NOWHERE or Mine.is_by_landing(here) and Mine.steps_to_stop(here) <= AT_LANDING):
		return
	var to := _way_out if friend == "" else Mine.way_to(spot, _main.steps_round(friend))
	var way := way_shown(Vector2(to) + Vector2.ONE * 0.5 - spot, _way_out_shown)
	if way == _way_out_shown:
		_way_out_since = _time
	elif _way_out_shown < 0 or _time - _way_out_since > WAY_OUT_WAITS:
		_way_out_shown = way
	way = _way_out_shown
	if not _way_out_arrows.has(way):
		_way_out_arrows[way] = GuideMarks.arrow_pixels(way, WAY_OUT_CELLS, WAY_OUT_COLOUR, WAY_OUT_SHINE)
	var each := Pixels.of(self)
	var middle := Vector2(size.x / 2.0, WAY_OUT_DOWN)
	var corner := Brush.snapped_on(self, middle - Vector2.ONE * WAY_OUT_CELLS / 2.0 * each)
	for one in _way_out_arrows[way]:
		draw_rect(Rect2(corner + Vector2(one[0]) * each, Vector2.ONE * each), one[1])
	var words := (TO_LANDING if Mine.is_by_landing(here) else WAY_OUT) % Mine.steps_to_stop(here) if friend == "" else Gloom.FRIEND_IS_THERE % [friend, _main.steps_to_friend(friend)]
	brush.words(words, middle + Vector2(0.0, (WAY_OUT_CELLS / 2.0 + 4.0) * each), Brush.WORDS - 1, WAY_OUT_SHINE)


# The nearest friend who's passed out in the dark and isn't right here, or "".
func _friend_down() -> String:
	var best := ""
	for name: String in Session.state.people:
		if name != Session.me and Rescue.is_from_dark(Session.state.people[name]):
			var far := _main.steps_to_friend(name)
			if far > int(Gloom.WAKES_WITHIN) and far < Mine.FAR and (best == "" or far < _main.steps_to_friend(best)):
				best = name
	return best


# Which of eight ways an arrow points on the screen for a way on the ground, round from right: the one whose keys walk nearest to it. was is
# how it points now, or -1. It stays that way until it's well off, or halfway between two it would flicker as I walked.
static func way_shown(way: Vector2, was := -1) -> int:
	var on_screen := Vector2(way.dot(Iso.right()), -way.dot(Iso.up())).angle()
	if was >= 0 and absf(angle_difference(on_screen, was * PI / 4.0)) < WAY_OUT_STAYS:
		return was
	return posmod(roundi(on_screen / (PI / 4.0)), 8)


# Where the "!" goes, over the mailbox, or null: only while there's real news in the paper that I haven't read, or a present for me. Not in build mode or
# behind a panel.
func news_at() -> Variant:
	if _main.build_mode.is_on or _main.panel != null or not Paper.has_news_for(Session.state, Session.me) and not Christmas.has_one(Session.state, Session.me):
		return null
	var id := Mailbox.id_in(Session.state)
	if id == 0:
		return null
	var middle := Plot.middle_of(Session.state.builds[id])
	return Vector3(middle.x, NEWS_HIGH, middle.y) if _main.can_see(middle) else null


# And over every tree here, while there's a present under it that I can open now.
func presents_at() -> Array:
	if _main.build_mode.is_on or _main.panel != null or not _main.is_at_stop() or not Christmas.has_one(Session.state, Session.me):
		return []
	var out := []
	for build: Dictionary in Session.state.builds.values():
		if build.what == Christmas.TREE and build.left <= 0 and _main.can_see(Plot.middle_of(build)):
			var middle := Plot.middle_of(build)
			out.append(Vector3(middle.x, TREE_HIGH, middle.y))
	return out


# It hops, a chunky pixel at a time.
func _draw_news(brush: Brush) -> void:
	var mailbox: Variant = news_at()
	for at: Vector3 in ([] if mailbox == null else [mailbox]) + presents_at():
		_draw_mark(brush, at)


func _draw_mark(brush: Brush, at: Vector3) -> void:
	var room := Vector2(8.0, 13.0) * brush.each
	var hop := roundf(absf(sin(_time * PI / NEWS_HOPS)) * 3.0) * brush.each
	var plate := Rect2((_main.screen.on_screen(at) - room * Vector2(0.5, 1.0) - Vector2(0.0, hop)).round(), room)
	brush.box(plate, PlainLook.HIGHLIGHT, Brush.DARK, true)
	var corner := Brush.snapped_on(self, plate.position)
	draw_rect(Rect2(corner + Vector2(3.0, 3.0) * brush.each, Vector2(2.0, 4.0) * brush.each), Brush.LIGHT)
	draw_rect(Rect2(corner + Vector2(3.0, 8.0) * brush.each, Vector2(2.0, 2.0) * brush.each), Brush.LIGHT)
	_drawn.append(plate)


# In town, the price tags over what's on show in the shop I'm in: [{at, words, is_sold}]. None behind a panel.
func price_tags() -> Array:
	return [] if _main.panel != null else _main.price_tags()


# Each on a little dark tag, as a plan's are: the price in cream, or Sold in red.
func _draw_price_tags(brush: Brush) -> void:
	for tag in price_tags():
		var at := _main.screen.on_screen(tag.at)
		var ink: Color = PlainLook.RATINGS.poor if tag.is_sold else Brush.LIGHT
		var room := Brush.words_size(tag.words, -1.0, Brush.WORDS - 1) + TAG_PAD * 2.0
		brush.box(Rect2((at - room / 2.0).round(), room.round()), Brush.DARK, PRICE_EDGE)
		brush.words(tag.words, at, Brush.WORDS - 1, ink)


# Whose names show over them: everyone else's while anyone else is here, and mine too while N is held. N typed into the
# host's console, or any box, is only a letter.
func shown_names() -> Array:
	var asks_names := Input.is_action_pressed("show_names") and not _main.around.console.visible and not get_viewport().gui_get_focus_owner() is LineEdit
	# Anyone else here: at the stop, or in town with me.
	var others: int = Session.people_here().size() if _main.is_at_stop() else _main.folks.name_places().size()
	var shows_all := others > 1 or asks_names
	var out := []
	for player in _main.folks.name_places():
		if Session.state.people.has(player) and shows_all and (player != Session.me or asks_names):
			out.append(player)
	return out


# Over each plan a friend's character is on its way to or working at: {words, colour, ground}.
func on_it() -> Array:
	var out := []
	var state := Session.state
	var heading: Dictionary = state.get("heading", {})
	for player in heading:
		var to: Dictionary = heading[player]
		if player == Session.me or to.is_empty() or not state.people.has(player):
			continue
		var ground: Variant = null
		if to.has("at"):
			ground = Edges.middle(to.at) if to.at is Vector2i else to.at
		elif to.has("cell"):
			ground = Vector2(to.cell) + Vector2.ONE * 0.5
		elif to.has("id") and state.builds.has(to.id):
			ground = Plot.middle_of(state.builds[to.id])
		if ground != null:
			out.append({"words": ON_IT % player, "colour": Folks.colour_of(state.people[player]), "ground": ground})
	return out


# In build mode with my character off the screen: where on the edge an arrow points to them, {at, angle}, or null.
func edge_arrow() -> Variant:
	if not _main.build_mode.is_on or not _main.folks.marker_shows():
		return null
	var me := _main.screen.on_screen(Vector3(_main.folks.spot.x, 0.0, _main.folks.spot.y))
	var room := Rect2(Vector2.ZERO, Vector2(size.x, size.y - _main.tray.height())).grow(-ARROW_IN)
	# A window too small for the tray has no land showing to point across.
	if room.size.x <= 0.0 or room.size.y <= 0.0 or room.has_point(me):
		return null
	var at := out_from_under(me.clamp(room.position, room.end), room, arrow_covers(), ARROW_SIZE)
	return {"at": at, "angle": (me - at).angle()}


# An arrow never goes under the clock, the music note, the clipboard and so on: it's beside or below whichever it's under,
# whichever's nearer.
static func out_from_under(at: Vector2, room: Rect2, covers: Array[Rect2], keeps_off: float) -> Vector2:
	for i in 3:
		for cover in covers:
			cover = cover.grow(keeps_off)
			if cover.has_point(at):
				var sideways := cover.position.x if at.x - cover.position.x < cover.end.x - at.x else cover.end.x
				var beside := Vector2(sideways, at.y).clamp(room.position, room.end)
				var below := Vector2(at.x, cover.end.y)
				at = beside if not cover.has_point(beside) and at.distance_to(beside) < at.distance_to(below) else below
	return at


# Where on the screen the corners' own things are, that the arrow keeps out from under.
func arrow_covers() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for one: Control in [_main.hud.clock_box(), _main.music_button(), _main.job_sheet]:
		if one != null and one.is_visible_in_tree():
			out.append(one.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, one.size))
	return out


func _draw_arrow(at: Vector2, angle: float, colour: Color) -> void:
	var points := PackedVector2Array([Vector2(ARROW_SIZE, 0.0), Vector2(-ARROW_SIZE * 0.7, ARROW_SIZE * 0.7), Vector2(-ARROW_SIZE * 0.7, -ARROW_SIZE * 0.7)])
	var turned := PackedVector2Array()
	for point in points:
		turned.append((at + point.rotated(angle)).round())
	draw_colored_polygon(turned, colour)
	draw_polyline(turned + PackedVector2Array([turned[0]]), PlainLook.DUSK, 2.0)


# Storage that holds some of what's in my hand, as {id, item, count}: where the rest of it is. Not from the Off hand, in
# build mode or behind a panel, and only storage I can see. Goods on the ground aren't storage.
func storage_marks() -> Array:
	var holding: Variant = _main.hands.in_hand()
	if holding == null or _main.build_mode.is_on or _main.panel != null:
		return []
	var out := []
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if not Zones.is_storage(build):
			continue
		# A kitchen's fridge has no slots until something goes in.
		var count := Bag.count(build.get("slots", []), holding.item)
		if count > 0 and _main.can_see(Plot.middle_of(build)):
			out.append({"id": id, "item": holding.item, "count": count})
	return out


# Gives {id: how high the tag over it is}, so order marks go above, and adds each tag's box to drawn.
func _draw_storage_marks(brush: Brush, drawn: Array[Rect2]) -> Dictionary:
	var over := {}
	for mark in storage_marks():
		var middle := Plot.middle_of(Session.state.builds[mark.id])
		var at := _main.screen.on_screen(Vector3(middle.x, STORE_HIGH, middle.y))
		var parts := [{"icon": mark.item}, {"words": str(mark.count)}]
		var room := brush.line_size(parts) + TAG_PAD * 2.0
		var corner := (at - room * Vector2(0.5, 1.0)).round()
		brush.box(Rect2(corner, room), Brush.DARK, STORE_EDGE)
		brush.line(parts, corner + TAG_PAD)
		over[mark.id] = room.y + brush.each
		drawn.append(Rect2(corner, room))
	return over


# Where to get or make each waiting order, as order_marks_of gives them. Not in build mode or behind a panel, and only
# builds I can see.
func order_marks() -> Array:
	if _main.build_mode.is_on or _main.panel != null:
		return []
	var builds: Dictionary = Session.state.builds
	return order_marks_of(Session.state).filter(func(mark): return builds.has(mark.id) and _main.can_see(Plot.middle_of(builds[mark.id])))


# One mark per build per dish, oldest order first, as {id, dish, is_make}: a Ready order's over the fridge or hotbox its
# plate's in, and a Make it order's over the station that can make it. Nothing for Out of it, or for one being brought.
static func order_marks_of(state: Dictionary) -> Array:
	var orders: Dictionary = state.get("meal_orders", {})
	var out := []
	var seen := {}
	for id in MealOrders.in_order(orders):
		var order: Dictionary = orders[id]
		if order.by != "":
			continue
		var is_make: bool = order.state == MealOrders.MAKE
		var on: int = order.station if is_make else order.plate if order.state == MealOrders.READY else 0
		if on == 0 or seen.has([on, order.dish]):
			continue
		seen[[on, order.dish]] = true
		out.append({"id": on, "dish": order.dish, "is_make": is_make})
	return out


# As storage marks are: Ready as the dish's picture and name, Make it as Make: and its name. Several over one build stack up,
# over any storage mark there (over). One that would cover a tag already drawn (drawn), as over a fridge beside a prep table,
# goes up over it.
func _draw_order_marks(brush: Brush, over: Dictionary, drawn: Array[Rect2]) -> void:
	for mark in order_marks():
		var middle := Plot.middle_of(Session.state.builds[mark.id])
		var at := _main.screen.on_screen(Vector3(middle.x, STORE_HIGH, middle.y))
		var named := MealOrders.dish_words(mark.dish)
		var parts := [{"words": MealOrders.MAKE_TAG % named}] if mark.is_make else [{"icon": mark.dish}, {"words": named}]
		var room := brush.line_size(parts) + TAG_PAD * 2.0
		var rect := clear_of(Rect2((at - room * Vector2(0.5, 1.0) - Vector2(0.0, over.get(mark.id, 0.0))).round(), room), drawn, brush.each)
		over[mark.id] = at.y - rect.position.y + brush.each
		drawn.append(rect)
		brush.box(rect, Brush.DARK, STORE_EDGE)
		brush.line(parts, rect.position + TAG_PAD)


# Where a tag goes so it covers none of those already drawn: straight up, over each one it would cover, until it's clear.
static func clear_of(rect: Rect2, drawn: Array[Rect2], gap: float) -> Rect2:
	var is_moved := true
	while is_moved:
		is_moved = false
		for other in drawn:
			if rect.intersects(other):
				rect.position.y = other.position.y - gap - rect.size.y
				is_moved = true
	return rect


# Over everyone waiting in a queue, as {id, icon, share}: what they want and how much patience is left. Not in build mode or
# behind a panel, and with no icon over whoever's order is pinned up at their counter (the ticket says the same), but their ring stays.
func ring_marks() -> Array:
	# The queues are at the stop. From town there are none.
	if _main.build_mode.is_on or _main.panel != null or not _main.is_at_stop():
		return []
	return mark_tickets(out_of(_main.queue_rings()), Session.state)


# The marks for these rings, {id: [item, left, of]}.
static func out_of(rings: Dictionary) -> Array:
	var out := []
	for id in rings:
		var one: Array = rings[id]
		if one[0] != "" and one[2] > 0.0:
			out.append({"id": id, "icon": one[0], "share": clampf(one[1] / one[2], 0.0, 1.0)})
	return out


# The marks, each with is_ticketed: whether a counter or bell shows that person's order on its ticket.
static func mark_tickets(marks: Array, state: Dictionary) -> Array:
	var ticketed := {}
	for id in state.builds:
		var ticket: Variant = state.builds[id].get("ticket")
		if ticket != null:
			ticketed[ticket.id] = true
	return marks.map(func(mark: Dictionary) -> Dictionary: return mark.merged({"is_ticketed": ticketed.has(mark.id)}))


# Yellow, then red in the last quarter.
static func ring_color(share: float) -> Color:
	return PlainLook.RATINGS.okay if share >= RING_RED else PlainLook.RATINGS.poor


func _draw_rings(brush: Brush) -> void:
	for mark in ring_marks():
		var head: Variant = _main.above_speaker(mark.id)
		if head == null:
			continue
		var tip := _main.screen.on_screen(head)
		var icon: Texture2D = Icons.texture(mark.icon)
		var width := icon.get_size().x * brush.each
		var ring := (RING_REACH * 2.0 + 1.0) * brush.each
		var corner := (tip - Vector2(width + ring, icon.get_size().y * brush.each + 10.0)).round()
		if not mark.is_ticketed:
			brush.picture(icon, corner)
		var middle := Brush.snapped_on(self, corner + Vector2(width + brush.each + ring / 2.0, icon.get_size().y * brush.each / 2.0))
		if mark.is_ticketed:
			# No icon beside it, so the ring comes down to just over their head, clear of the ticket above the counter.
			middle = Brush.snapped_on(self, tip - Vector2(0.0, 6.0 + ring / 2.0))
		else:
			_drawn.append(Rect2(corner, icon.get_size() * brush.each))
		_drawn.append(Rect2(middle - Vector2.ONE * ring / 2.0, Vector2.ONE * ring))
		# A pixel-crisp arc, as many dots as the patience left. Each dot is a plain draw_rect on purpose: Brush.box would give
		# each dot an edge and a weave.
		for dot in ring_dots(middle, mark.share, brush.each):
			draw_rect(dot, ring_color(mark.share))


# Nadine's notebook over her head, while she's here with something I haven't heard and isn't saying anything.
func _draw_notebook(brush: Brush) -> void:
	if _main.build_mode.is_on or _main.panel != null or _main.talk != null or _sayings.has(Nadine.ID) or not Nadine.has_news_for(Session.state, Whose.id_of(Session.state, Session.me)):
		return
	var head: Variant = _main.above_speaker(Nadine.ID)
	if head == null:
		return
	var icon: Texture2D = Icons.texture("notebook")
	var room := icon.get_size() * brush.each
	var corner := (_main.screen.on_screen(head) - Vector2(room.x / 2.0, room.y + 8.0)).round()
	brush.picture(icon, corner)
	_drawn.append(Rect2(corner, room))


# The dots of a ring this full, clockwise from the top: each one chunky pixel (each) square, a whole number of chunky
# pixels from middle, so the ring keeps its hole at any size of window.
static func ring_dots(middle: Vector2, share: float, each: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in range(int(ceil(RING_DOTS * share))):
		var angle := -PI / 2.0 + TAU * i / RING_DOTS
		out.append(Rect2(middle + (Vector2.from_angle(angle) * RING_REACH).round() * each, Vector2.ONE * each))
	return out


# What each one's making and how far along it is, or what's waiting to be taken away.
# A ticket pinned at each counter with someone waiting, and a line at the top while I'm away from it.
func _draw_counters(brush: Brush) -> void:
	_tickets.clear()
	var waiting := 0
	var is_near := false
	var at_bells := true
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if not Dishes.is_serving_spot(Session.state, build) or build.get("waiting", 0) <= 0 and build.get("ticket") == null:
			continue
		var middle := Plot.middle_of(build)
		waiting += build.get("waiting", 0)
		at_bells = at_bells and build.what == "bell"
		is_near = is_near or middle.distance_to(_main.folks.spot) < COUNTER_NEAR
		var ticket: Variant = build.get("ticket")
		if ticket != null and _main.can_see(middle):
			var at := _main.screen.on_screen(Vector3(middle.x, 1.5, middle.y))
			var parts := ticket_parts(ticket)
			var room := brush.line_size(parts) + Vector2(16.0, 10.0)
			var corner := (at - room * Vector2(0.5, 1.0)).round()
			brush.box(Rect2(corner, room), Color("f4ecd8"), Color("8a6a4a"))
			brush.line(parts, corner + Vector2(8.0, 5.0), Brush.DARK)
			_drawn.append(Rect2(corner, room))
			_tickets.append(Rect2(corner, room))
	if waiting > 0 and not is_near:
		var words := [{"words": "%d waiting at the %s" % [waiting, "bell" if at_bells else "counter"]}]
		var room := brush.line_size(words) + Vector2(20.0, 12.0)
		var corner := Vector2(((size.x - room.x) / 2.0), Hud.MARGIN).round()
		brush.box(Rect2(corner, room))
		brush.line(words, corner + Vector2(10.0, 6.0))
		_drawn.append(Rect2(corner, room))


# What a ticket says: the dish or goods, and on an order ticket whose dish is Out of it there, Out of that, in the CLOSED
# board's red so it doesn't read on from the dish's name.
static func ticket_parts(ticket: Dictionary) -> Array:
	var item: String = ticket.get("dish", ticket.get("item"))
	var parts := [{"icon": item}, {"words": Things.ITEMS[item].one if Dishes.is_dish(item) else Things.some(item, ticket.many)}]
	if ticket.get("order", false) and ticket.get("out", false):
		parts.append({"words": MealOrders.OUT_OF_THAT, "ink": BOARD_CLOSED})
	return parts


# OPEN or CLOSED over each counter and bell, the same colours as the shop sign's: CLOSED too while the whole place is, or
# it has nothing on its list. If something's in the way, it's marked on the ground. CLOSED says why under it, the one nearest
# me first: one that would cover another's reason only says CLOSED till I'm nearer to it, and only one says the whole place is
# shut. Not while it shows an order.
func _draw_open(brush: Brush) -> void:
	var signs := []
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if not Dishes.is_serving_spot(Session.state, build) or build.left > 0 or build.get("ticket") != null:
			continue
		var middle := Plot.middle_of(build)
		if not _main.can_see(middle):
			continue
		var closed := Tills.closed_sign(Session.state, id)
		if closed.has("at"):
			_draw_in_the_way(closed)
		signs.append({"foot": _main.screen.on_screen(Vector3(middle.x, OPEN_HIGH, middle.y)), "far": middle.distance_to(_main.folks.spot),
			"says": closed.get("says", ""), "tells": false})
	signs.sort_custom(func(a, b): return a.far < b.far)
	var told: Array[Rect2] = []
	var is_all_told := false
	for sign: Dictionary in signs:
		# An OPEN nearer to me isn't covered either.
		if sign.says == "":
			told.append(_sign_at(brush, sign.foot, "", true))
			continue
		if sign.says == Tills.ALL_CLOSED and is_all_told:
			continue
		var room := _sign_at(brush, sign.foot, sign.says)
		if told.any(func(other): return other.intersects(room)):
			continue
		sign.tells = true
		is_all_told = is_all_told or sign.says == Tills.ALL_CLOSED
		told.append(room)
	# Those that say why go over the rest, and lower on the screen, so nearer, over higher.
	signs.sort_custom(func(a, b): return a.foot.y < b.foot.y if a.tells == b.tells else b.tells)
	for sign: Dictionary in signs:
		var why: String = sign.says if sign.tells else ""
		var room := _sign_at(brush, sign.foot, why, sign.says == "")
		var words := _sign_words(sign.says == "")
		brush.box(room, BOARD_OPEN if sign.says == "" else BOARD_CLOSED, Color("f4ecd8"))
		_drawn.append(room)
		var wide := brush.line_size(words)
		brush.line(words, room.position + Vector2(roundf((room.size.x - wide.x) / 2.0), 4.0))
		if why != "":
			var under := _why_words(why)
			brush.line(under, room.position + Vector2(roundf((room.size.x - brush.line_size(under).x) / 2.0), 7.0 + wide.y))


static func _sign_words(is_open: bool) -> Array:
	return [{"words": "OPEN" if is_open else "CLOSED"}]


static func _why_words(why: String) -> Array:
	return [{"words": why, "size": Brush.WORDS - 1}]


# Where a sign goes, standing on foot, with why under its word or "" for none.
func _sign_at(brush: Brush, foot: Vector2, why: String, is_open := false) -> Rect2:
	var size := brush.line_size(_sign_words(is_open))
	var under := brush.line_size(_why_words(why)) if why != "" else Vector2.ZERO
	var room := Vector2(maxf(size.x, under.x) + 12.0, size.y + under.y + (11.0 if why != "" else 8.0))
	return Rect2((foot - room * Vector2(0.5, 1.0)).round(), room)


# What's in the way of a till, in the CLOSED sign's red: the wall, or else the tile that has to be clear.
func _draw_in_the_way(closed: Dictionary) -> void:
	var at: Vector2 = closed.at
	var spots := [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(0.45, 0.45), Vector2(-0.45, 0.45), Vector2(-0.45, -0.45)]
	if closed.has("wall"):
		var edge: Vector2i = closed.wall
		at = Vector2(edge) / 2.0
		var long := Vector2(0.5, 0.0) if edge.x & 1 == 1 else Vector2(0.0, 0.5)
		var thick := Vector2(long.y, long.x) * 0.36
		spots = [-long - thick, long - thick, long + thick, -long + thick, -long - thick]
	var corners := PackedVector2Array()
	for off: Vector2 in spots:
		corners.append(_main.screen.on_screen(Vector3(at.x + off.x, 0.02, at.y + off.y)).round())
	draw_polyline(corners, Color("f4ecd8"), 6.0)
	draw_polyline(corners, BOARD_CLOSED, 3.0)


# How long each basket I lowered has, once I've the perk for it.
func _draw_clocks(brush: Brush) -> void:
	for clock: Dictionary in _main.cook_clocks():
		var middle: Vector2 = clock.at
		if not _main.can_see(middle):
			continue
		var parts := [{"words": clock.words, "size": Brush.WORDS - 1}]
		var room := brush.line_size(parts) + Vector2(12.0, 8.0)
		var plate := Rect2((_main.screen.on_screen(Vector3(middle.x, CLOCK_HIGH, middle.y)) - room * Vector2(0.5, 1.0)).round(), room.round())
		brush.box(plate, Brush.DARK, STORE_EDGE)
		brush.line(parts, plate.position + Vector2(6.0, 4.0))
		_drawn.append(plate)


func _draw_benches(brush: Brush) -> void:
	for who in Session.state.work:
		if not who is int or not Session.state.builds.has(who):
			continue
		var work: Dictionary = Session.state.work[who]
		var middle := Plot.middle_of(Session.state.builds[who])
		if not _main.can_see(middle):
			continue
		var at := _main.screen.on_screen(Vector3(middle.x, BENCH_HIGH, middle.y))
		var is_making := Making.has_work(Session.state, who)
		var item: String = work.jobs[0].item if is_making else work.ready.keys()[0]
		var parts := [{"icon": item}, {"words": str(work.jobs[0].many * Things.RECIPES[item].gives) if is_making else "%d ready" % work.ready[item]}]
		# With nobody at it, it's waiting for one of us.
		if is_making and not Making.is_going(Session.state, who):
			parts.append({"words": Benches.NOBODY_ON})
		brush.line(parts, (at - brush.line_size(parts) * Vector2(0.5, 1.0)).round())
		if is_making:
			WorkBar.paint(self, Rect2((at + Vector2(-BAR.x / 2.0, 3.0)).round(), BAR), Making.share(work))
		var room := brush.line_size(parts).max(Vector2(BAR.x, 0.0))
		_drawn.append(Rect2(at - room * Vector2(0.5, 1.0), room + Vector2(0.0, BAR.y + 3.0)))


# What's near enough to read, looked for again only once I've moved or something's been built. The tag's only drawn while there's
# something, and not in build mode or behind a panel, as order marks aren't. In the cab the view's still the stop's for a while.
func _look_for_words() -> void:
	var is_out: bool = not Session.is_in() or not _main.is_at_stop() or _main.folks.is_away() or _main.build_mode.is_on or _main.panel != null
	var was := _reads
	if is_out:
		_reads = 0
		_read_from = []
	else:
		var lit: Dictionary = Session.state.get("promo_lit", Promotion.NOTHING_LIT)
		var boards := Promotion.boards(Session.state)
		if _read_from.is_empty() or _read_from[0] != _main.folks.spot or not is_same(_read_from[1], boards) or not is_same(_read_from[2], lit) or _read_from[3] != FireDanger.is_on(Session.state) \
				or _read_from[4] != Session.state.day:
			_read_from = [_main.folks.spot, boards, lit, FireDanger.is_on(Session.state), Session.state.day]
			_reads = to_read(Session.state, _main.folks.spot, _main.can_see)
	if _reads != was:
		_read_moved = Vector2.ZERO
	var is_shown := _reads != 0
	if is_shown or _read_tag.visible:
		_read_tag.visible = is_shown
		_read_tag.queue_redraw()


# The road sign, the fire danger sign or the menu board near enough to someone at this spot to read, the nearest if there's more than one, or 0. Never a
# blank board: its hint says what to do.
static func to_read(state: Dictionary, spot: Vector2, can_see: Callable) -> int:
	var best := 0
	var least := INF
	var on: Dictionary = state.get("promo_lit", Promotion.NOTHING_LIT).boards
	var ids := Promotion.boards(state).map(func(one): return one.id).filter(func(id): return on.has(id))
	var sign := Promotion.sign_id(state)
	if sign != 0:
		ids.append(sign)
	for id: int in ids:
		if not state.builds.has(id):
			continue
		var far := Plot.far_from(spot, Plot.area(state.builds[id]))
		if far <= (SIGN_NEAR if id == sign else BOARD_NEAR) and far < least and can_see.call(Plot.middle_of(state.builds[id])):
			best = id
			least = far
	var from_fire := spot.distance_to(FireDanger.AT)
	if from_fire < minf(FIRE_NEAR, least) and FireDanger.is_on(state) and state.day >= Seasons.began(state):
		return FIRE_SIGN
	return best


# What the tag over a sign or a board says, a line each, as Brush.line's parts. The sign's is its top line, then what it promotes:
# bright when it's lit, or faint with why in brackets. Closed, it's all dim and CLOSED says why, as on the sign itself.
static func words_on(state: Dictionary, id: int) -> Array:
	if id == FIRE_SIGN:
		var level := FireDanger.level(state, state.day)
		if level == FireDanger.NONE:
			return [[{"words": FireDanger.NO_RATING}]]
		return [[{"words": FireDanger.TODAY, "size": Brush.WORDS - 1}], [{"words": FireDanger.NAMES[level], "tint": FireDanger.COLORS[level]}]]
	if state.builds[id].what == "menu_board":
		var on: Dictionary = state.get("promo_lit", Promotion.NOTHING_LIT).boards.get(id, {})
		return [] if on.is_empty() else [_read_line(on.meal, on.lit, Promotion.board_dim_words(state, id), on.get("by", ""))]
	var is_closed: bool = state.get("is_closed", false)
	var promotes: Array = state.get("promotes", [])
	var out := []
	var promo := 0
	for row: Dictionary in Builds.sign_rows(state):
		match row.kind:
			"promo", "promo_dim":
				var item: String = promotes[promo]
				promo += 1
				out.append(_read_line(item, row.kind == "promo", "" if is_closed else Promotion.dim_words(state, item), Promotion.sign_by(state, item)))
			"closed":
				out.append([{"words": row.text, "tint": PlainLook.RATINGS.poor}])
			"name", "open":
				out.append([{"words": row.text}])
	return out


static func _read_line(item: String, is_lit: bool, why: String, by := "") -> Array:
	var out := [{"words": Promotion.board_words(item, by), "size": Brush.WORDS - 1, "tint": Brush.LIGHT if is_lit else Chunky.FAINT.darkened(0.15)}]
	if why != "":
		out.append({"words": "(%s)" % why, "size": Brush.WORDS - 1, "tint": News.COLORS[News.WARNING]})
	return out


func _draw_words(on: CanvasItem) -> void:
	# Taken down, or friends have come in, since I last looked.
	if _reads == 0 or not Session.is_in() or _reads != FIRE_SIGN and not Session.state.builds.has(_reads):
		return
	var build: Dictionary = Session.state.builds.get(_reads, {})
	var lines := words_on(Session.state, _reads)
	var is_fire := _reads == FIRE_SIGN
	var middle := FireDanger.AT if is_fire else Plot.middle_of(build)
	var high := FireSign.HIGH + 0.2 if is_fire else Builds.sign_high(Session.state) + 0.15 if build.what == "sign" else BOARD_HIGH
	var foot := _main.screen.on_screen(Vector3(middle.x, high, middle.y))
	var brush := Brush.new(on)
	var gap := brush.each * 2.0
	var land := Rect2(Vector2.ZERO, Vector2(size.x, _main.hud.bar_room().position.y)).grow(-gap)
	# In a tiny window the hotbar can leave no land at all.
	if lines.is_empty() or land.size.x <= 0.0 or land.size.y <= 0.0 or not land.grow(gap).has_point(foot):
		return
	var sizes := lines.map(func(line): return brush.line_size(line))
	var room := Vector2.ZERO
	for one: Vector2 in sizes:
		room = Vector2(maxf(room.x, one.x), room.y + one.y + READ_GAP)
	room += READ_PAD * 2.0 - Vector2(0.0, READ_GAP)
	var covers := _drawn.duplicate()
	covers.append_array(_corners())
	covers.append(_me())
	# Nor over the very thing it's for.
	var area := Rect2(middle - Vector2(FireSign.WIDE, 0.5), Vector2(FireSign.WIDE * 2.0, 1.0)) if is_fire else Rect2(Plot.area(build))
	var from := _main.screen.on_screen(Vector3(middle.x, 0.0, middle.y))
	var wide := absf((_main.screen.on_screen(Vector3(area.end.x, 0.0, middle.y)) - from).x)
	covers.append(Rect2(from.x - wide, foot.y + gap + 1.0, wide * 2.0, from.y - foot.y))
	var home := Rect2((foot - room * Vector2(0.5, 1.0)).round(), room.round())
	home.position = home.position.clamp(land.position, (land.end - home.size).max(land.position))
	var rect := _place_words(home, land, covers, gap)
	_read_moved = rect.position - home.position
	brush.box(rect, Brush.DARK, STORE_EDGE)
	var y := rect.position.y + READ_PAD.y
	for i in lines.size():
		brush.line(lines[i], Vector2(roundf(rect.position.x + (rect.size.x - sizes[i].x) / 2.0), y))
		y += sizes[i].y + READ_GAP


# Where my character is on the screen: a tag never hides me while I walk about behind it.
func _me() -> Rect2:
	var spot: Vector2 = _main.folks.spot
	var feet := _main.screen.on_screen(Vector3(spot.x, 0.0, spot.y))
	var head := _main.screen.on_screen(Vector3(spot.x, ME_HIGH, spot.y))
	var wide := (feet.y - head.y) * 0.5
	return Rect2(feet.x - wide / 2.0, head.y, wide, feet.y - head.y)


# Everything of the screen's own round the edges that's showing now.
func _corners() -> Array[Rect2]:
	var out := arrow_covers()
	if _main._guide.box().has_area():
		out.append(_main._guide.box())
	for one: Control in [_main.guide_card, _main.orders_list, _main.people_list]:
		if one.is_visible_in_tree():
			out.append(one.get_global_rect())
	return out


# Where the tag goes this frame, home being its place over the sign. Moved aside, it stays there while that's clear, and goes back
# only to a place it's found clear twice running, or it would jump about as people walk past.
func _place_words(home: Rect2, land: Rect2, covers: Array[Rect2], gap: float) -> Rect2:
	var near := covers_near(home, covers, gap)
	var kept := Rect2(home.position + _read_moved, home.size)
	var is_kept: bool = land.grow(0.05).encloses(kept) and _is_clear(kept, near)
	if is_kept and (_read_moved == Vector2.ZERO or _time - _read_looked < READ_LOOKS):
		return kept
	_read_looked = _time
	var was := _read_nearer
	var nearest := clear_spot(home, land, near)
	_read_nearer = nearest.position - home.position
	return kept if is_kept and _read_nearer.distance_to(was) > gap else nearest


# Just touching one is clear, whichever way that's rounded.
static func _is_clear(rect: Rect2, near: Array[Rect2]) -> bool:
	var inside := rect.grow(-0.05)
	for one in near:
		if one.intersects(inside):
			return false
	return true


# Of these, what could be in the way of a tag at home or beside it, each this much bigger all round, for the space between them. What's
# further off can't matter: a tag that far from its sign is no use.
static func covers_near(home: Rect2, covers: Array[Rect2], gap: float) -> Array[Rect2]:
	var reach := home.grow_individual(home.size.x * 2.0, home.size.y * 3.0, home.size.x * 2.0, home.size.y * 3.0)
	var out: Array[Rect2] = []
	for one in covers:
		if one.grow(gap).intersects(reach):
			out.append(one.grow(gap - 0.1))
	return out


# The nearest place to home, inside land, that covers none of these. The nearest always touches a side of one of them, or is straight
# up, down or across from home. So for each such column, nearest first, it goes up and down from home past what's in that
# column, and stops once the columns are further off than the best so far. With nowhere clear it's home, under whatever's there.
static func clear_spot(home: Rect2, land: Rect2, near: Array[Rect2]) -> Rect2:
	var most := land.end - home.size
	# (how far, which way and how far), which sorts by itself, nearest first.
	var asides := PackedVector2Array([Vector2.ZERO])
	for one in near:
		for x: float in [one.position.x - home.size.x, one.end.x]:
			if x >= land.position.x and x <= most.x:
				asides.append(Vector2(absf(x - home.position.x), x - home.position.x))
	asides.sort()
	var best := home.position
	var least := INF
	for aside in asides:
		if aside.x >= least:
			break
		var x := home.position.x + aside.y
		var end := x + home.size.x
		var column: Array[Rect2] = []
		for one in near:
			if one.position.x < end and one.end.x > x:
				column.append(one)
		for way: int in [-1, 1]:
			var y := home.position.y
			# Past at least one more of them each time round.
			for i in column.size():
				var was := y
				for one in column:
					if one.position.y < y + home.size.y and one.end.y > y:
						y = one.position.y - home.size.y if way < 0 else one.end.y
				if y == was:
					break
			var far := Vector2(aside.x, y - home.position.y).length()
			if far < least and y >= land.position.y and y <= most.y:
				best = Vector2(x, y)
				least = far
	return Rect2(best, home.size)


class ReadTag extends Control:
	var _overlay: Overlay

	func _init(overlay: Overlay) -> void:
		_overlay = overlay
		show_behind_parent = true
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		_overlay._draw_words(self)
