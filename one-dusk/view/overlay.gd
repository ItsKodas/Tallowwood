class_name Overlay
extends Control

# Everything written over the picture, at full size: the prompt, names, speech, the Sign and tonight's board.
# The prompt always sits at the bottom, where it can't cover the thing it's about.

const PROMPT_SIZE := 20
const NAME_SIZE := 18
const SPEECH_SIZE := 17
const INK := Color("2f2848")
const PAPER := Color("fbf3e2")
const OUTLINE := Color("17131f")
const MARGIN := 10.0
const PROMPT_FROM_BOTTOM := 36.0
const BOX_PAD := Vector2(12.0, 6.0)
const SPEECH_WIDTH := 230.0

var prompt := ""
var shows_names := false

var _screen: PixelScreen
var _place: Place
var _crew: Crew
var _font: Font
var _bold := FontVariation.new()
var _textures := {}
var _taken: Array[Rect2] = []


func _init(screen: PixelScreen, place: Place, crew: Crew) -> void:
	_screen = screen
	_place = place
	_crew = crew
	_font = ThemeDB.fallback_font
	_bold.base_font = _font
	_bold.variation_embolden = 0.8
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for picture in DinerSigns.PICTURES:
		_textures[picture] = DinerSigns.texture(picture)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _place.view.is_empty():
		return
	_taken.clear()
	_draw_boards()
	var bubbles := _place.yard.bubbles()
	for bubble in bubbles:
		_draw_picture(bubble)
	if prompt != "":
		_draw_prompt()
	if shows_names:
		var places := _crew.name_places()
		for player in places:
			_draw_name(player, _screen.on_screen(places[player]))
	for bubble in bubbles:
		if bubble.says != "":
			_draw_speech(bubble.says, _screen.on_screen(bubble.at) - Vector2(0.0, 15.0 * _screen.pixel()))


func _draw_picture(bubble: Dictionary) -> void:
	var texture: ImageTexture = _textures[bubble.picture]
	var size_shown := Vector2(texture.get_size()) * _screen.pixel()
	var at := _screen.on_screen(bubble.at) - Vector2(size_shown.x / 2.0, size_shown.y)
	draw_texture_rect(texture, Rect2(at.round(), size_shown), false)


func _draw_name(text: String, at: Vector2) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	var rect := _find_room(Rect2(at - Vector2(width / 2.0, NAME_SIZE + 4.0), Vector2(width, NAME_SIZE + 4.0)))
	var line := rect.position + Vector2(0.0, NAME_SIZE)
	draw_string_outline(_font, line, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, 8, OUTLINE)
	draw_string(_font, line, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, PAPER)


func _draw_speech(text: String, at: Vector2) -> void:
	_draw_note(text, at, SPEECH_SIZE, SPEECH_WIDTH, PAPER, INK)


func _draw_prompt() -> void:
	_draw_note(prompt, Vector2(size.x / 2.0, size.y - PROMPT_FROM_BOTTOM), PROMPT_SIZE, -1.0, INK, PAPER)


# Words in a box, with the middle of its bottom edge here.
func _draw_note(text: String, at: Vector2, font_size: int, most_width: float, paper: Color, ink: Color) -> void:
	var words := _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, most_width, font_size)
	var box := words + BOX_PAD * 2.0
	var rect := _find_room(Rect2(at - Vector2(box.x / 2.0, box.y), box))
	draw_rect(rect.grow(2.0), ink)
	draw_rect(rect, paper)
	draw_multiline_string(_font, rect.position + BOX_PAD + Vector2(0.0, _font.get_ascent(font_size)), text, HORIZONTAL_ALIGNMENT_CENTER, words.x, font_size, -1, ink)


# Keeps words on the screen and off each other, by moving up past whatever is there already.
func _find_room(rect: Rect2) -> Rect2:
	rect.position = rect.position.clamp(Vector2.ONE * MARGIN, (size - rect.size - Vector2.ONE * MARGIN).max(Vector2.ONE * MARGIN))
	for other in _taken.size():
		var hit := _taken.find_custom(func(taken): return taken.intersects(rect))
		if hit < 0:
			break
		rect.position.y = _taken[hit].position.y - rect.size.y - 4.0
	_taken.append(rect)
	return rect


# The Sign and tonight's board, written in line with the boards they're on.

func _draw_boards() -> void:
	var line: String = _place.view.yard.sign.line
	if line != "":
		_write_on(line.split(" "), Roadside.SIGN_MIDDLE, Roadside.SIGN_SIZE, Color("8f2a36") if _place.view.yard.sign.lit else INK, 0.5)
	var dishes := PackedStringArray(_place.view.board.map(func(dish): return dish.to_upper()))
	_write_on(dishes, Stores.MENU_MIDDLE, Stores.MENU_SIZE, PAPER, 0.4)


# The boards face away from the road, so on the screen their lines climb to the right.
func _write_on(lines: PackedStringArray, middle: Vector3, board: Vector2, color: Color, letter_height: float) -> void:
	var across := _screen.on_screen(middle + Vector3.LEFT) - _screen.on_screen(middle)
	var down := _screen.on_screen(middle + Vector3.DOWN) - _screen.on_screen(middle)
	var unit := 100.0
	draw_set_transform_matrix(Transform2D(across / unit, down / unit, _screen.on_screen(middle)))
	var font_size := int(minf(letter_height, board.y * 0.84 / lines.size()) * unit)
	for i in lines.size():
		var width := _bold.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var fits := minf(font_size, font_size * board.x * 0.92 * unit / width)
		var y := (i - (lines.size() - 1) / 2.0) * font_size * 1.08 + fits * 0.36
		draw_string(_bold, Vector2(-board.x * unit / 2.0, y), lines[i], HORIZONTAL_ALIGNMENT_CENTER, board.x * unit, int(fits), color)
	draw_set_transform_matrix(Transform2D.IDENTITY)
