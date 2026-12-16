class_name Overlay
extends Control

# Words right on the world: names, what I just got, what someone paid, what a workbench is making, and who's asleep.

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
# Over a counter, where its order goes.
const OPEN_HIGH := 1.5
const BOARD_OPEN := Color("3f7d46")
const BOARD_CLOSED := Color("b23a34")

# For beside the pointer, or "".
var note := ""
var pointer := Vector2.ZERO

var _main: Main
# {text, icon, at, left, up}
var _floating: Array[Dictionary] = []
var _time := 0.0
# What visitors are saying: {id: {words, left}}.
var _sayings := {}
const SAYS_FOR := 5.0
const SAYS_WIDTH := 220.0
const COUNTER_NEAR := 7.0


func _init(main: Main) -> void:
	_main = main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func clear() -> void:
	_floating.clear()
	_sayings.clear()


# A speech bubble over a visitor, for a few seconds.
func say_over(id: Variant, words: String) -> void:
	_sayings[id] = {"words": words, "left": SAYS_FOR}


# "+4" beside a picture, going up from a spot on the map.
func float_up(icon: String, text: String, at: Vector2) -> void:
	var same := _floating.filter(func(one): return one.at.distance_to(at) < 1.0 and one.left > SECONDS * 0.6)
	_floating.append({"icon": icon, "text": text, "at": at, "left": SECONDS, "up": same.size() * STACKED * Pixels.of(self)})


func _process(delta: float) -> void:
	_time += delta
	for one in _floating:
		one.left -= delta
	_floating = _floating.filter(func(one): return one.left > 0.0)
	for id in _sayings.keys():
		_sayings[id].left -= delta
		if _sayings[id].left <= 0.0:
			_sayings.erase(id)
	queue_redraw()


func _draw() -> void:
	if not Session.is_in():
		return
	var brush := Brush.new(self)
	# Under names, so they're never hidden.
	_draw_open(brush)
	var places := _main.folks.name_places()
	# N typed into the host's console, or any box, is only a letter.
	var asks_names := Input.is_action_pressed("show_names") and not _main.around.console.visible and not get_viewport().gui_get_focus_owner() is LineEdit
	var shows_all := Session.people_here().size() > 1 or asks_names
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
		if shows_all and (player != Session.me or asks_names):
			brush.words(player, at - Vector2(0.0, 8.0), Brush.WORDS - 1, PlainLook.PEOPLE[person.look.color].lightened(0.35))
	_draw_benches(brush)
	_draw_counters(brush)
	for id in _sayings:
		var head: Variant = _main.above_speaker(id)
		if head == null:
			continue
		var tip := _main.screen.on_screen(head)
		var room := Brush.note_size(_sayings[id].words, SAYS_WIDTH)
		brush.speech(_sayings[id].words, Rect2((tip - Vector2(room.x / 2.0, room.y + 18.0)).round(), room), tip.x)
	for one in _floating:
		var gone: float = 1.0 - one.left / SECONDS
		var at := _main.screen.on_screen(Vector3(one.at.x, 1.0, one.at.y)) - Vector2(0.0, RISE * (1.0 - pow(1.0 - gone, 2.0)) + one.up)
		var parts := [{"icon": one.icon}, {"words": one.text}]
		modulate.a = 1.0
		brush.line(parts, (at - brush.line_size(parts) / 2.0).round())
	if note != "":
		var room := Brush.note_size(note, NOTE_WIDTH)
		brush.note(note, Rect2((pointer + NOTE_OFF).min(size - room).round(), room))


# What each one's making and how far along it is, or what's waiting to be taken away.
# A ticket pinned at each counter with someone waiting, and a line at the top while I'm away from it.
func _draw_counters(brush: Brush) -> void:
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
			var parts := [{"icon": ticket.dish}, {"words": Things.ITEMS[ticket.dish].one}]
			var room := brush.line_size(parts) + Vector2(16.0, 10.0)
			var corner := (at - room * Vector2(0.5, 1.0)).round()
			brush.box(Rect2(corner, room), Color("f4ecd8"), Color("8a6a4a"))
			brush.line(parts, corner + Vector2(8.0, 5.0), Brush.DARK)
	if waiting > 0 and not is_near:
		var words := [{"words": "%d waiting at the %s" % [waiting, "bell" if at_bells else "counter"]}]
		var room := brush.line_size(words) + Vector2(20.0, 12.0)
		var corner := Vector2(((size.x - room.x) / 2.0), Hud.MARGIN).round()
		brush.box(Rect2(corner, room))
		brush.line(words, corner + Vector2(10.0, 6.0))


# OPEN or CLOSED over each counter and bell, the same colours as the shop sign's. Not while it shows an order.
func _draw_open(brush: Brush) -> void:
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if not Dishes.is_serving_spot(Session.state, build) or build.left > 0 or build.get("ticket") != null:
			continue
		var middle := Plot.middle_of(build)
		if not _main.can_see(middle):
			continue
		var is_open := Dishes.why_counter_closed(Session.state, id) == ""
		var words := [{"words": "OPEN" if is_open else "CLOSED"}]
		var room := brush.line_size(words) + Vector2(12.0, 8.0)
		var corner := (_main.screen.on_screen(Vector3(middle.x, OPEN_HIGH, middle.y)) - room * Vector2(0.5, 1.0)).round()
		brush.box(Rect2(corner, room), BOARD_OPEN if is_open else BOARD_CLOSED, Color("f4ecd8"))
		brush.line(words, corner + Vector2(6.0, 4.0))


func _draw_benches(brush: Brush) -> void:
	for who in Session.state.work:
		if not who is int or not Session.state.builds.has(who):
			continue
		var work: Dictionary = Session.state.work[who]
		var middle := Plot.middle_of(Session.state.builds[who])
		if not _main.can_see(middle):
			continue
		var at := _main.screen.on_screen(Vector3(middle.x, BENCH_HIGH, middle.y))
		var is_going := Making.is_going(Session.state, who)
		var item: String = work.jobs[0].item if is_going else work.ready.keys()[0]
		var parts := [{"icon": item}, {"words": str(work.jobs[0].many * Things.RECIPES[item].gives) if is_going else "%d ready" % work.ready[item]}]
		brush.line(parts, (at - brush.line_size(parts) * Vector2(0.5, 1.0)).round())
		if is_going:
			WorkBar.paint(self, Rect2((at + Vector2(-BAR.x / 2.0, 3.0)).round(), BAR), Making.share(work))
