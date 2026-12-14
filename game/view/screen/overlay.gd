class_name Overlay
extends Control

# Words right on the world: names, what I just got, what someone paid, and who's asleep.

const RISE := 34.0
const SECONDS := 1.5
# In chunky pixels, so pictures never cover each other.
const STACKED := 15.0
const ZED_SECONDS := 1.6
const NOTE_OFF := Vector2(18.0, 14.0)
const NOTE_WIDTH := 300.0

# For beside the pointer, or "".
var note := ""
var pointer := Vector2.ZERO

var _main: Main
# {text, icon, at, left, up}
var _floating: Array[Dictionary] = []
var _time := 0.0


func _init(main: Main) -> void:
	_main = main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func clear() -> void:
	_floating.clear()


# "+4" beside a picture, going up from a spot on the map.
func float_up(icon: String, text: String, at: Vector2) -> void:
	var same := _floating.filter(func(one): return one.at.distance_to(at) < 1.0 and one.left > SECONDS * 0.6)
	_floating.append({"icon": icon, "text": text, "at": at, "left": SECONDS, "up": same.size() * STACKED * Pixels.of(self)})


func _process(delta: float) -> void:
	_time += delta
	for one in _floating:
		one.left -= delta
	_floating = _floating.filter(func(one): return one.left > 0.0)
	queue_redraw()


func _draw() -> void:
	if not Session.is_in():
		return
	var brush := Brush.new(self)
	var places := _main.folks.name_places()
	var shows_all := Session.people_here().size() > 1 or Input.is_action_pressed("show_names")
	for player in places:
		var at := _main.screen.on_screen(places[player])
		var person: Dictionary = Session.state.people.get(player, {})
		if person.is_empty():
			continue
		if person.asleep:
			var zeds := 1 + int(_time / ZED_SECONDS * 3.0) % 3
			brush.words("z".repeat(zeds), at - Vector2(0.0, 26.0))
		if shows_all and (player != Session.me or Input.is_action_pressed("show_names")):
			brush.words(player, at - Vector2(0.0, 8.0), Brush.WORDS - 1, PlainLook.PEOPLE[person.look.color].lightened(0.35))
	for one in _floating:
		var gone: float = 1.0 - one.left / SECONDS
		var at := _main.screen.on_screen(Vector3(one.at.x, 1.0, one.at.y)) - Vector2(0.0, RISE * (1.0 - pow(1.0 - gone, 2.0)) + one.up)
		var parts := [{"icon": one.icon}, {"words": one.text}]
		modulate.a = 1.0
		brush.line(parts, (at - brush.line_size(parts) / 2.0).round())
	if note != "":
		var room := Brush.note_size(note, NOTE_WIDTH)
		brush.note(note, Rect2((pointer + NOTE_OFF).min(size - room).round(), room))
