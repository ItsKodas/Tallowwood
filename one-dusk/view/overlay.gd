class_name Overlay
extends Control

# Everything written over the picture, at full size: the prompt, names, speech, the Sign and tonight's board, how far
# along people's work is, and what I've just been refused.
# The prompt always sits in the bottom right corner, over the grass past the fence, where there's nothing to use.

const PROMPT_SIZE := 20
const NAME_SIZE := 18
const SPEECH_SIZE := 17
const INK := Color("2f2848")
const PAPER := Color("fbf3e2")
const OUTLINE := Color("17131f")
const PROMPT_MARGIN := 6.0
const BOX_PAD := Vector2(12.0, 6.0)
const SPEECH_WIDTH := 230.0
# In small pixels: how long a sign's tail is when it's right above its owner, and the gap left under that.
const TAIL := 3
const UNDER_TAIL := 1
const REFUSAL_WIDTH := 380.0
const REFUSAL_LIFT := 22.0
# In small pixels.
const WORK_BAR := Vector2(17.0, 5.0)
const WORK_DONE := Color("fbb54a")

var prompt := ""
var shows_names := false
var refusals: Array = []
# Where the corner notes are. Signs and words keep off them.
var notes := Rect2()
# Where the open panel is, if there is one.
var panel := Rect2()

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
	if notes.has_area():
		_taken.append(notes)
	_draw_boards()
	_draw_work()
	var bubbles := _place.yard.bubbles()
	if prompt != "":
		_taken.append(prompt_place(prompt, _font, size))
		_draw_note(prompt, _taken.back(), PROMPT_SIZE, INK, PAPER)
	var signs := bubbles.map(_sign_for)
	var placed := SignPlaces.lay_out(signs, size, _taken)
	for one in placed:
		_draw_sign(_textures[bubbles[one.index].picture], one.rect, signs[one.index].head)
		_taken.append(one.rect)
	if shows_names:
		var places := _crew.name_places()
		for player in places:
			_draw_name(player, _screen.on_screen(places[player]))
	for one in placed:
		if bubbles[one.index].says != "":
			_draw_speech(bubbles[one.index].says, one.rect)
	if not refusals.is_empty():
		var rect := refusal_place(refusals, _screen.on_screen(_crew.above_me()), _font, size, notes, panel)
		_draw_note("\n".join(refusals), rect, SPEECH_SIZE, PAPER, INK)


# Static, so a test can check that it covers nothing.
static func prompt_place(text: String, font: Font, screen: Vector2) -> Rect2:
	var box := _words_size(text, font, PROMPT_SIZE, -1.0) + BOX_PAD * 2.0
	return Rect2(screen - box - Vector2.ONE * PROMPT_MARGIN, box)


# Above my head and above the bar that's there while I work, but beside the corner notes and the panel, not over them.
static func refusal_place(words: Array, head: Vector2, font: Font, screen: Vector2, corner: Rect2, open_panel: Rect2) -> Rect2:
	var box := _words_size("\n".join(words), font, SPEECH_SIZE, REFUSAL_WIDTH) + BOX_PAD * 2.0
	var at := head - Vector2(box.x / 2.0, box.y + REFUSAL_LIFT)
	if open_panel.has_area():
		at.x = minf(at.x, open_panel.position.x - SignPlaces.GAP - box.x)
	if at.x < corner.end.x + SignPlaces.GAP:
		at.y = maxf(at.y, corner.end.y + SignPlaces.GAP)
	return Rect2(at.clamp(Vector2.ONE * PROMPT_MARGIN, screen - box - Vector2.ONE * PROMPT_MARGIN), box)


# A little bar over everyone who's in the middle of something.
func _draw_work() -> void:
	var working := _crew.working()
	var pixel := _screen.pixel()
	for player in working:
		var rect := Rect2(_screen.on_screen(working[player].at).round() - Vector2(WORK_BAR.x / 2.0, WORK_BAR.y) * pixel, WORK_BAR * pixel)
		draw_rect(rect, INK)
		var room := rect.grow(-pixel)
		draw_rect(room, PAPER)
		draw_rect(Rect2(room.position, Vector2(roundf(room.size.x / pixel * working[player].share) * pixel, room.size.y)), WORK_DONE)
		_taken.append(rect)


func _sign_for(bubble: Dictionary) -> Dictionary:
	var sign_size: Vector2 = _textures[bubble.picture].get_size() + Vector2(0.0, TAIL - 1 + UNDER_TAIL)
	return {"head": _screen.on_screen(bubble.at).round(), "size": sign_size * _screen.pixel(), "urgent": bubble.urgent}


func _draw_sign(texture: ImageTexture, rect: Rect2, head: Vector2) -> void:
	var pixel := _screen.pixel()
	draw_texture_rect(texture, Rect2(rect.position, Vector2(texture.get_size()) * pixel), false)
	# The tail starts in the bubble's bottom edge and narrows to a point over its owner.
	var top := texture.get_height() - 1
	var owner_at := (head - rect.position) / pixel
	var from := clampf(floorf(owner_at.x), 4.0, texture.get_width() - 5.0)
	var rows := maxi(roundi(owner_at.y) - UNDER_TAIL - top, TAIL)
	for row in rows:
		var along := row / float(rows - 1)
		var middle := roundf(lerpf(from, floorf(owner_at.x), along))
		var next := roundf(lerpf(from, floorf(owner_at.x), minf((row + 1) / float(rows - 1), 1.0)))
		var half := roundf(lerpf(2.0, 0.0, along))
		var left := minf(middle, next) - half
		var width := absf(next - middle) + half * 2.0 + 1.0
		draw_rect(Rect2(rect.position + Vector2(left, top + row) * pixel, Vector2(width, 1.0) * pixel), INK)
		if half > 0.0:
			draw_rect(Rect2(rect.position + Vector2(left + 1.0, top + row) * pixel, Vector2(width - 2.0, 1.0) * pixel), Carry.CHINA)


func _draw_name(text: String, at: Vector2) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	var rect := SignPlaces.find_room(Rect2(at - Vector2(width / 2.0, NAME_SIZE + 4.0), Vector2(width, NAME_SIZE + 4.0)), _taken, size)
	_taken.append(rect)
	var line := rect.position + Vector2(0.0, NAME_SIZE)
	draw_string_outline(_font, line, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, 8, OUTLINE)
	draw_string(_font, line, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, PAPER)


# Just above the speaker's sign, or beside it near the top of the screen.
func _draw_speech(text: String, sign_rect: Rect2) -> void:
	var box := _words_size(text, _font, SPEECH_SIZE, SPEECH_WIDTH) + BOX_PAD * 2.0
	var at := Vector2(sign_rect.get_center().x - box.x / 2.0, sign_rect.position.y - box.y - SignPlaces.GAP)
	var rect := SignPlaces.nearest_free(Rect2(at, box), _taken, size)
	_taken.append(rect)
	_draw_note(text, rect, SPEECH_SIZE, PAPER, INK)


# Words in a box.
func _draw_note(text: String, rect: Rect2, font_size: int, paper: Color, ink: Color) -> void:
	draw_rect(rect.grow(2.0), ink)
	draw_rect(rect, paper)
	var start := rect.position + BOX_PAD + Vector2(0.0, _font.get_ascent(font_size))
	draw_multiline_string(_font, start, text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - BOX_PAD.x * 2.0, font_size, -1, ink)


static func _words_size(text: String, font: Font, font_size: int, most_width: float) -> Vector2:
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, most_width, font_size)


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
