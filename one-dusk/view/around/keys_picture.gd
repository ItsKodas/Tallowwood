class_name KeysPicture
extends Control

# The keys, and what each is for.

const KEY := 30.0
const GAP := 4.0
const ROW := 38.0
const WORDS_AT := 124.0
const WIDTH := 400.0
# Under WASD, which is two rows high.
const REST := [
	[["E"], "Use what's in front of you"], [["1", "2", "3"], "Pick an icon. Clicking works too"], [["R"], "An icon's second use, if it has one"],
	[["Tab"], "See everyone's names"], [["Enter"], "I'm ready"], [["Esc"], "Stop, or open this menu"],
]


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, KEY * 2.0 + GAP + 10.0 + REST.size() * ROW)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var brush := Brush.new(self)
	_key(brush, "W", Vector2(KEY + GAP, 0.0))
	for i in 3:
		_key(brush, "ASD"[i], Vector2(i * (KEY + GAP), KEY + GAP))
	_words("Walk, or use the arrow keys", KEY + GAP / 2.0)
	var y := KEY * 2.0 + GAP + 10.0
	for row in REST:
		var x := 0.0
		for key in row[0]:
			x += _key(brush, key, Vector2(x, y + (ROW - KEY) / 2.0)) + GAP
		_words(row[1], y + ROW / 2.0)
		y += ROW


func _key(brush: Brush, key: String, at: Vector2) -> float:
	var wide := maxf(KEY, Brush.words_size(key).x + Brush.KEY_PAD)
	brush.box(Rect2(at, Vector2(wide, KEY)), Brush.LIGHT, Chunky.FAINT)
	var ink := Brush.words_size(key)
	draw_string(Brush.font(), (at + Vector2((wide - ink.x) / 2.0, KEY / 2.0 + 5.0)).round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, Brush.WORDS, Brush.DARK)
	return wide


func _words(text: String, middle: float) -> void:
	draw_string(Brush.font(), Vector2(WORDS_AT, middle + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, Brush.WORDS, Brush.LIGHT)
