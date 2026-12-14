class_name KeysPicture
extends Control

# The keys, and what each is for. Letters take more room next to everything else in a small window, so it's all measured.

const KEY := 30.0
const GAP := 4.0
const ROW_GAP := 8.0
const WORDS_AT := 124.0
const WIDTH := 400.0
const WALK := "Walk, or use the arrow keys"
# Under WASD, which is two rows high.
const REST := [
	[["E"], "Use what's in front of you"], [["1", "2", "3"], "Pick an icon. Clicking works too"], [["R"], "An icon's second use"],
	[["Tab"], "See everyone's names"], [["Enter"], "I'm ready"], [["Esc"], "Stop, or open this menu"],
]

var _high := KEY
var _words_at := WORDS_AT


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	_high = maxf(KEY, Brush.words_size("W").y + 2.0)
	_words_at = WORDS_AT
	for row in [[["A", "S", "D"], WALK]] + REST:
		_words_at = maxf(_words_at, row[0].reduce(func(wide, key): return wide + _wide(key) + GAP, 0.0) + ROW_GAP)
	var widest: float = REST.reduce(func(wide, row): return maxf(wide, Brush.words_size(row[1]).x), Brush.words_size(WALK).x)
	custom_minimum_size = Vector2(maxf(WIDTH, _words_at + widest), _walk_high() + REST.size() * (_high + ROW_GAP)).ceil()
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	_key(brush, "W", Vector2(_wide("A") + GAP, 0.0))
	var x := 0.0
	for key in "ASD":
		x += _key(brush, key, Vector2(x, _high + GAP)) + GAP
	_words(WALK, _high + GAP / 2.0)
	var y := _walk_high()
	for row in REST:
		x = 0.0
		for key in row[0]:
			x += _key(brush, key, Vector2(x, y + ROW_GAP / 2.0)) + GAP
		_words(row[1], y + (_high + ROW_GAP) / 2.0)
		y += _high + ROW_GAP


func _walk_high() -> float:
	return _high * 2.0 + GAP + 10.0


func _wide(key: String) -> float:
	return maxf(_high, Brush.words_size(key).x + Brush.KEY_PAD)


func _key(brush: Brush, key: String, at: Vector2) -> float:
	var wide := _wide(key)
	brush.box(Rect2(at, Vector2(wide, _high)), Brush.LIGHT, Chunky.FAINT)
	Brush.write(self, key, at + Vector2(wide - Brush.words_size(key).x, _high + Brush.capital()) / 2.0, Brush.DARK)
	return wide


func _words(text: String, middle: float) -> void:
	Brush.write(self, text, Vector2(_words_at, middle + Brush.capital() / 2.0), Brush.LIGHT)
