class_name Arrival
extends Control

# My first minute on new land: a ute drops me beside the highway, I walk in and look around, and then I say what the place is
# called. It plays on the real land. Space skips to the name, and there's no going on without one.

signal finished

enum {DRIVING, OUT, LOOKING, NAMING, NAMED, OVER}

const FROM := 30.0
const WAITS := 0.7
const WALKS := 2.6
# How far I'm from the ute before it goes.
const WAVES_OFF := 2.2
# The middle of the picture: how far ahead of the ute, how far into the land when I look around, and how quickly it follows.
const AHEAD := 2.5
const INTO_LAND := Vector2(-1.5, 7.5)
const FOLLOWS := 2.2
# So I stand clear above the box that asks for the name.
const UP_A_BIT := 3.4
const LOOK_SECONDS := 3.6
# Which way I look, and from when. Round the land, and last at the camera as it is at turn 0.
const LOOKS := {0.0: 0.75, 1.0: 2.3, 2.1: 1.2, 3.1: -0.785}
const NAMED_SECONDS := 3.2
const LEAVES_SECONDS := 0.5
const LONGEST_STEP := 0.1
const BARS := 0.11
const BLACK := Color("17121f")
const SAYS := {DRIVING: "Somewhere on the old highway, an hour north of Brisbane", OUT: "Nobody's stopped here in years", LOOKING: "It's all yours now"}
const SAID_IN := 0.6
const MINE := ["%s's Roadhouse", "%s's Truck Stop", "%s's Farm", "%s's Store", "%s's Place"]
const OURS := ["The Last Stop", "Two Gums Roadhouse", "The Back Road Store", "Wattle Flat Farm", "The Old Highway Stop", "Bloodwood Corner",
	"Gum Tree Farm", "The Dusty Boot", "Magpie Corner", "The Crooked Gate", "Halfway There", "Pineapple Corner"]
const FIELD := 300.0
const BIG := 40

# Where the middle of the picture is.
var eye: Vector2
var doing := NAMING

var _folks: Folks
var _highway: Highway
var _sounds: Sounds
var _ute := {}
# Where I walk to, one after another, from the ute.
var _way: Array[Vector2] = []
var _since := 0.0
var _bars := 0.0
var _panel: ChunkyPanel = null
var _edit: LineEdit = null
var _go: ChunkyButton = null


# An older save that was never named only asks for the name.
func _init(folks: Folks, highway: Highway, sounds: Sounds, is_new: bool) -> void:
	_folks = folks
	_highway = highway
	_sounds = sounds
	eye = folks.spot
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	folks.shows_ring = false
	if not is_new:
		return
	_way = way_in(folks.spot, folks.blocked())
	if _way.is_empty():
		return
	doing = DRIVING
	_bars = 1.0
	_ute = highway.add_guest("ute", _way[0].x + FROM, _way[0].x)
	folks.shows_me = false
	folks.spot = _way[0]
	folks.facing = PI / 2.0
	eye = Vector2(_ute.x - AHEAD, _way[0].y)


func _ready() -> void:
	get_window().size_changed.connect(queue_redraw)
	if doing == NAMING:
		_ask()


func _exit_tree() -> void:
	_let_go()
	_folks.shows_ring = true


# From beside the highway to here, the short way round anything solid, or [] if there isn't one.
static func way_in(here: Vector2, blocked: Obstacles) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var goals := {}
	for x in range(2, Plot.SIZE.x - 2):
		goals[Vector2i(x, -1)] = true
	var cells: Variant = Plot.way(Vector2i(here.floor()), goals, blocked)
	if cells == null or cells.is_empty():
		return out
	var all: Array[Vector2] = [here]
	for cell in cells:
		all.append(Vector2(cell) + Vector2.ONE * 0.5)
	# Straight to the furthest one that can be walked to.
	var at := 0
	out.append(here)
	while at < all.size() - 1:
		var next := all.size() - 1
		while next > at + 1 and not _is_clear(all[at], all[next], blocked):
			next -= 1
		at = next
		out.push_front(all[at])
	return out


static func _is_clear(from: Vector2, to: Vector2, blocked: Obstacles) -> bool:
	return range(PARTS).all(func(part): return is_part_clear(from, to, blocked, part))


# The same for one part of it: every eighth spot along the way, starting from this one. The first part finds most of what's in
# the way, much sooner than looking at every spot in turn.
const PARTS := 8
static func is_part_clear(from: Vector2, to: Vector2, blocked: Obstacles, part: int) -> bool:
	var steps := ceili(from.distance_to(to) / 0.1)
	for i in range(part, steps + 1, PARTS):
		if not Walking.is_free(from.lerp(to, float(i) / steps), blocked):
			return false
	return true


# Names worth a go, for someone called this.
static func ideas(name: String) -> Array:
	return (MINE.map(func(words): return words % name) + OURS).filter(func(words): return words.length() <= Homestead.PLACE_LETTERS)


# Once a frame, before anyone's drawn.
func step(seconds: float) -> void:
	seconds = minf(seconds, LONGEST_STEP)
	_since += seconds
	_bars = move_toward(_bars, 0.0 if doing == OVER else 1.0, seconds / LEAVES_SECONDS)
	var looks_at := _folks.spot
	match doing:
		DRIVING:
			_drive(seconds)
			looks_at = Vector2(_ute.x - AHEAD * _ute.speed / Traffic.CRUISE, _way[0].y)
			if _ute.doing == Traffic.PARKED and _since > WAITS:
				_folks.shows_me = true
				_begin(OUT)
		OUT:
			_walk(seconds)
			if _folks.spot.distance_to(_way[0]) > WAVES_OFF or _way.size() == 1:
				_drive_off(seconds)
			if _way.size() == 1:
				_begin(LOOKING)
		LOOKING:
			_drive_off(seconds)
			looks_at += INTO_LAND * sin(clampf(_since / LOOK_SECONDS, 0.0, 1.0) * PI)
			var towards := 0.0
			for from in LOOKS:
				if _since >= from:
					towards = _look(from)
			_folks.facing = lerp_angle(_folks.facing, towards, 1.0 - exp(-6.0 * seconds))
			if _since > LOOK_SECONDS:
				_begin(NAMING)
				_ask()
		NAMING:
			_drive_off(seconds)
			looks_at += Iso.map_direction(Vector2.DOWN) * UP_A_BIT
		NAMED:
			if _since > NAMED_SECONDS:
				_begin(OVER)
		OVER:
			if _bars <= 0.0:
				finished.emit()
	eye = eye.lerp(looks_at, 1.0 - exp(-FOLLOWS * (4.0 if doing == DRIVING else 1.0) * seconds))
	queue_redraw()


# Out of the way of the Esc menu.
func show_box(is_shown: bool) -> void:
	if _panel != null and _panel.visible != is_shown:
		_panel.visible = is_shown
		if is_shown:
			_edit.grab_focus()


func _begin(what: int) -> void:
	doing = what
	_since = 0.0


func _drive(seconds: float) -> void:
	if _ute.doing == Traffic.PARKED:
		return
	var left: float = _ute.to_x - _ute.spot
	_ute.speed = minf(Traffic.CRUISE, sqrt(2.0 * Traffic.BRAKES * maxf(left, 0.0)))
	if left < 0.06:
		_ute.speed = 0.0
		_ute.doing = Traffic.PARKED
		_since = 0.0


func _drive_off(seconds: float) -> void:
	if _ute.is_empty():
		return
	_ute.doing = Traffic.LEAVING
	_ute.speed = minf(_ute.speed + Traffic.PICKS_UP * seconds, Traffic.CRUISE)
	if _ute.x < -Traffic.BEYOND:
		_let_go()


func _walk(seconds: float) -> void:
	var left := WALKS * seconds
	while left > 0.0 and _way.size() > 1:
		var to := _way[1]
		var far := _folks.spot.distance_to(to)
		if far > 0.01:
			_folks.facing = lerp_angle(_folks.facing, (to - _folks.spot).angle(), 1.0 - exp(-9.0 * seconds))
		_folks.spot = _folks.spot.move_toward(to, left)
		left -= far
		if left >= 0.0:
			_way.pop_front()


func _let_go() -> void:
	if not _ute.is_empty():
		_highway.drop_guest()
		_ute = {}
	_folks.shows_me = true


# The land stays where it is, but the last look turns with the camera, so it's still at us.
static func _look(from: float) -> float:
	return LOOKS[from] + (Iso.angle() if from == LOOKS.keys()[-1] else 0.0)


# Straight to the name.
func skip() -> void:
	if doing in [DRIVING, OUT, LOOKING]:
		_let_go()
		_folks.spot = _way[-1]
		_folks.facing = _look(LOOKS.keys()[-1])
		eye = _folks.spot
		_begin(NAMING)
		_ask()


func _ask() -> void:
	_edit = LineEdit.new()
	_edit.max_length = Homestead.PLACE_LETTERS
	_edit.placeholder_text = ideas(Session.me)[0]
	_go = ChunkyButton.new([{"icon": "sign"}, {"words": "That's the one"}], _name_it, true)
	_go.disabled = true
	_edit.text_changed.connect(func(_text): _go.disabled = not _has_name())
	_edit.text_submitted.connect(func(_text): _name_it())
	var dice := ChunkyButton.new([{"picture": Creator.drawn(Creator.DICE)}], _suggest)
	dice.tooltip_text = "Give me an idea"
	_panel = ChunkyPanel.new([
		Chunky.label("What are you going to call it?", Chunky.TITLE),
		Chunky.paragraph("A truck stop, a store, a farm. It's whatever you plan on making it.", FIELD + 60.0, Brush.WORDS, Chunky.FAINT),
		Chunky.row([Chunky.field(_edit, FIELD), dice]), _go], 18.0, 12)
	_go.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(_panel)
	_panel.resized.connect(_place)
	_edit.grab_focus()


func _place() -> void:
	if _panel != null:
		_panel.position = Vector2((size.x - _panel.size.x) / 2.0, size.y * (1.0 - BARS) - _panel.size.y - 16.0).round()


func _has_name() -> bool:
	return Looks.tidy(_edit.text, Homestead.PLACE_LETTERS) != ""


func _suggest() -> void:
	_edit.text = ideas(Session.me).filter(func(words): return words != _edit.text).pick_random()
	_edit.caret_column = _edit.text.length()
	_go.disabled = false


func _name_it() -> void:
	if doing != NAMING or not Session.name_place(_edit.text):
		return
	_panel.queue_free()
	_panel = null
	_sounds.play("finished")
	_begin(NAMED)


func _input(event: InputEvent) -> void:
	var is_fixed: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
	if doing in [DRIVING, OUT, LOOKING] and (event.is_action_pressed("use_ahead") or is_fixed):
		get_viewport().set_input_as_handled()
		skip()


func _draw() -> void:
	var brush := Brush.new(self)
	var high := roundf(size.y * BARS * smoothstep(0.0, 1.0, _bars) / brush.each) * brush.each
	draw_rect(Rect2(0.0, 0.0, size.x, high), BLACK)
	draw_rect(Rect2(0.0, size.y - high, size.x, high), BLACK)
	var line := size.y - high / 2.0
	if SAYS.has(doing):
		brush.words(SAYS[doing], Vector2(size.x / 2.0, line), Brush.WORDS + 1, Color(Brush.LIGHT, ceilf(clampf(_since / SAID_IN, 0.0, 1.0) * 4.0) / 4.0))
		var parts := [Keys.part("use_ahead"), {"words": "Skip", "size": Brush.WORDS - 2}]
		var box := brush.line_size(parts)
		brush.line(parts, Vector2(size.x - box.x - 16.0, line - box.y / 2.0), Chunky.FAINT)
	elif doing in [NAMED, OVER]:
		_draw_name(brush)
	if _panel != null:
		_place()


# On a green sign like the ones beside the highway.
func _draw_name(brush: Brush) -> void:
	var name: String = Session.state.place_name
	var big := BIG
	while big > Brush.WORDS and Brush.words_size(name, -1.0, big).x > size.x * 0.8:
		big -= 2
	var words := Brush.words_size(name, -1.0, big)
	var board := Vector2(words.x + 56.0, Brush.capital(big) + 44.0)
	var drop := News.bounce(_since) * 1.6
	var at := Vector2((size.x - board.x) / 2.0, size.y * 0.24 - drop).round()
	if doing == OVER:
		at.y -= (1.0 - _bars) * size.y * 0.5
	brush.box(Rect2(at, board), TitleSign.GREEN, TitleSign.WHITE)
	Brush.write(self, name, at + Vector2((board.x - words.x) / 2.0, (board.y + Brush.capital(big)) / 2.0), TitleSign.WHITE, big)
