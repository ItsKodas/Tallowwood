class_name RideView
extends Control

# The ride as the riders see it: the cab drives off with them in it, the view fades to black, and it fades back in as the cab
# pulls up where they're going. While it's black, who's in the cab and where it's going show in the game's letters, and fade
# with it. It's over the HUD and the cab's strip; news stays on top. Only the riders see it: everyone else just sees the cab
# come and go.
#
# A ride is Taxi.RIDE long: since is the real seconds since the cab left, and left the real seconds until it gets there.

const NEXT_STOP := "Wal's Cabs. Next stop: %s."
const HOME := "Wal's Cabs. Back to the stop."
# In real seconds: driving off in sight, fading out, and pulling in, with the fade back in before it. The dark is what's left
# between, 2.4 s.
const DRIVES_OFF := 3.0
const FADES := 0.8
const CART_FADES := 0.45
const PULLS_IN := 3.0
# However late a ride sets off, the black lasts at least this long, so its words are read.
const DARK_AT_LEAST := 0.6
const WORDS_SIZE := Brush.WORDS + 1
const NAMES_SIZE := Brush.WORDS - 1
const LINE_GAP := 10.0

# Which cab I'm riding in, as last shown: one of Taxi.CABS.
var key := ""
# How black it is, from 0 to 1. The words come in as it's nearly black, and go first.
var dark := 0.0
var _words := Words.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	visible = false


# The cab I'm riding in while it's on the road, or "": "out" from the stop, any other back to it.
static func cab_of(in_state: Dictionary, me: String) -> String:
	if Homestead.where_of(in_state, me) != Town.RIDING:
		return ""
	for one in Taxi.CABS:
		var cab := Taxi.cab_of(in_state, one)
		if cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab) and me in cab.get("riders", []):
			return one
	return ""


# since is from when the cab drove off. One that waited for the cab pulling in to the rank, which it is, has less of the ride
# left, and is seen driving off for less, down to none.
static func phase(since: float, left: float) -> String:
	var off := drives_off(since, left)
	if since < off:
		return "off"
	if since < off + FADES:
		return "fading_out"
	if left < PULLS_IN:
		return "pulling_in"
	if left < PULLS_IN + FADES:
		return "fading_in"
	return "dark"


# How black it is: none while the cab's in sight, all of it in the dark between, and eased in and out.
static func darkness(since: float, left: float) -> float:
	match phase(since, left):
		"fading_out":
			return smoothstep(0.0, 1.0, (since - drives_off(since, left)) / FADES)
		"fading_in":
			return smoothstep(0.0, 1.0, (left - PULLS_IN) / FADES)
		"dark":
			return 1.0
	return 0.0


# How long the cab's seen driving off: DRIVES_OFF, or less if the ride's too short for that, both fades, DARK_AT_LEAST of black
# for its words, and the pull-in.
static func drives_off(since: float, left: float) -> float:
	return clampf(since + left - 2.0 * FADES - DARK_AT_LEAST - PULLS_IN, 0.0, DRIVES_OFF)


# to is where it's going.
static func words(riders: Array, to: String) -> Array[String]:
	var out: Array[String] = [NEXT_STOP % Taxi.RANKS[to].name if Taxi.RANKS.has(to) else HOME]
	if not riders.is_empty():
		out.append("In the cab: %s" % TownWords.names(riders))
	return out


# Once a frame while I'm on the road: this dark, with the words for my cab.
func show_ride(cab_key: String, riders: Array, how_dark: float, to: String) -> void:
	var lines := words(riders, to)
	key = cab_key
	if lines != _words.lines:
		_words.lines = lines
		_words.queue_redraw()
	_show(how_dark)


# Once a frame while the ore cart in the mine's off with me in it: going black, with where to. See Landings.
func show_cart(seconds: float, to: String) -> void:
	var line: Array[String] = [Landings.NEXT_STOP % to]
	if line != _words.lines:
		_words.lines = line
		_words.queue_redraw()
	_show(move_toward(dark, 1.0, seconds / CART_FADES))


# Off the road, what black there is fades away, however I got out: the host may have sent me home before the cab got there.
func ease_out(seconds: float) -> void:
	key = ""
	if dark > 0.0:
		_show(move_toward(dark, 0.0, seconds / FADES))


# Gone at once, as when the game ends.
func put_away() -> void:
	key = ""
	_show(0.0)


func _show(how_dark: float) -> void:
	if how_dark != dark:
		dark = how_dark
		queue_redraw()
	_words.modulate.a = smoothstep(0.5, 1.0, dark)
	visible = dark > 0.0


# The lines of words, as {text, size}.
func lines() -> Array:
	return _words.shown()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Brush.DARK, dark))


# The words, in the middle of the screen, on their own so they can fade on their own.
class Words extends Control:
	var lines: Array[String] = []

	func shown() -> Array:
		var out := []
		for i in lines.size():
			out.append({"text": lines[i], "size": WORDS_SIZE if i == 0 else NAMES_SIZE})
		return out

	func _draw() -> void:
		var all := shown()
		var high := 0.0
		for line in all:
			high += Brush.words_size(line.text, -1.0, line["size"]).y
		high += LINE_GAP * maxf(all.size() - 1, 0.0)
		var top := (size.y - high) / 2.0
		for i in all.size():
			var line: Dictionary = all[i]
			var wide := Brush.words_size(line.text, -1.0, line["size"])
			Brush.write_edged(self, line.text, Vector2((size.x - wide.x) / 2.0, top + Brush.line_up(line["size"])), Brush.LIGHT if i == 0 else Chunky.FAINT, line["size"])
			top += wide.y + LINE_GAP
