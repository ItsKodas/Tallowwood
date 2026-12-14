class_name MoodWheel
extends Control

# Up while the middle mouse button's held: me, pulling each face. Whichever the mouse is towards when it's let go is picked.

signal picked(mood: String)
signal pointed(mood: String)

const ACROSS := Vector2(244.0, 184.0)
const CELL := Vector2(104.0, 108.0)
# This near the middle picks nothing.
const NOTHING_WITHIN := 46.0
const BIGGER := 1.16
const SHADE := Color(0.09, 0.075, 0.12, 0.4)

var chosen := ""

var _shots := {}
var _middle := Vector2.ZERO


func _init(look: Dictionary) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for mood in Moods.WHEEL:
		var shot := LookShot.new("face", 2)
		_shots[mood] = shot
		add_child(shot)
		shot.show_look(look, mood)


func _process(_delta: float) -> void:
	_middle = (size / 2.0 - Vector2(0.0, 20.0)).round()
	queue_redraw()


func point(at: Vector2) -> void:
	var off := (at - (size / 2.0 - Vector2(0.0, 20.0))) / ACROSS * ACROSS.y
	var before := chosen
	chosen = "" if off.length() < NOTHING_WITHIN else Moods.WHEEL[posmod(roundi((off.angle() + PI / 2.0) / TAU * Moods.WHEEL.size()), Moods.WHEEL.size())]
	if chosen != before and chosen != "":
		pointed.emit(chosen)


func let_go() -> void:
	if chosen != "":
		picked.emit(chosen)


func _draw() -> void:
	var brush := Brush.new(self)
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	for i in Moods.WHEEL.size():
		var mood: String = Moods.WHEEL[i]
		var is_chosen := mood == chosen
		var middle := _middle + Vector2.from_angle(TAU * i / Moods.WHEEL.size() - PI / 2.0) * ACROSS
		var cell := CELL * (BIGGER if is_chosen else 1.0)
		var rect := Rect2(middle - cell / 2.0, cell)
		brush.box(rect, PlainLook.HIGHLIGHT if is_chosen else Brush.DARK, Brush.DARK if is_chosen else Brush.LIGHT)
		var texture: Texture2D = _shots[mood].get_texture()
		var each := maxf(floorf((cell.y - 26.0) * Brush.screen_scale() / texture.get_height()), 1.0) / Brush.screen_scale()
		var seen := texture.get_size() * each
		draw_texture_rect(texture, Rect2(Brush.snapped_on(self, Vector2(middle.x - seen.x / 2.0, rect.position.y + 6.0)), seen), false)
		brush.words(Moods.ALL[mood].name, Vector2(middle.x, rect.end.y - 12.0), Brush.WORDS - 1, Brush.DARK if is_chosen else Brush.LIGHT)
	if chosen == "":
		brush.words("Let go to close", _middle)
