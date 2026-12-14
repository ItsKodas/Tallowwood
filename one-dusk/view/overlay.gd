class_name Overlay
extends Control

# Everything over the picture that's about other people and the place: names, signs, speech, the Sign and tonight's board,
# and how far along people's work is. What's only for me is in Guide.

const NAME_SIZE := Brush.WORDS
const INK := Color("2f2848")
const PAPER := Color("fbf3e2")
const SPEECH_WIDTH := 230.0
# In small pixels: how long a sign's tail is when it's right above its owner, and the gap left under that.
const TAIL := 3
const UNDER_TAIL := 1
# Parts of one unit of the map, to write on boards in.
const UNIT := 100.0
# In small pixels.
const WORK_BAR := Vector2(17.0, 5.0)
const WORK_DONE := Color("fbb54a")

var shows_names := false
# What signs and words keep off: the corner, the music button and an open strip of choices.
var keep_clear: Array = []
# Where everything is, once it's drawn, so whatever draws next can keep off it.
var taken: Array[Rect2] = []

var _screen: PixelScreen
var _place: Place
var _crew: Crew
var _textures := {}


func _init(screen: PixelScreen, place: Place, crew: Crew) -> void:
	_screen = screen
	_place = place
	_crew = crew
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for picture in DinerSigns.PICTURES:
		_textures[picture] = DinerSigns.texture(picture)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _place.view.is_empty():
		return
	taken.assign(keep_clear)
	_draw_boards()
	_draw_work()
	var bubbles := _place.yard.bubbles()
	var signs := bubbles.map(_sign_for)
	var placed := SignPlaces.lay_out(signs, size, taken)
	for one in placed:
		_draw_sign(_textures[bubbles[one.index].picture], one.rect, signs[one.index].head)
		taken.append(one.rect)
	if shows_names:
		var places := _crew.name_places()
		for player in places:
			_draw_name(player, _screen.on_screen(places[player]))
	for one in placed:
		if bubbles[one.index].says != "":
			_draw_speech(bubbles[one.index].says, one.rect)


# A little bar over everyone who's in the middle of something.
func _draw_work() -> void:
	var working := _crew.working()
	var pixel := Pixels.of(self)
	for player in working:
		var rect := Rect2(_screen.on_screen(working[player].at).round() - Vector2(WORK_BAR.x / 2.0, WORK_BAR.y) * pixel, WORK_BAR * pixel)
		draw_rect(rect, INK)
		var room := rect.grow(-pixel)
		draw_rect(room, PAPER)
		draw_rect(Rect2(room.position, Vector2(roundf(room.size.x / pixel * working[player].share) * pixel, room.size.y)), WORK_DONE)
		taken.append(rect)


func _sign_for(bubble: Dictionary) -> Dictionary:
	var sign_size: Vector2 = _textures[bubble.picture].get_size() + Vector2(0.0, TAIL - 1 + UNDER_TAIL)
	return {"head": _screen.on_screen(bubble.at).round(), "size": sign_size * Pixels.of(self), "urgent": bubble.urgent}


func _draw_sign(texture: ImageTexture, rect: Rect2, head: Vector2) -> void:
	var pixel := Pixels.of(self)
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
	var box := Brush.words_size(text, -1.0, NAME_SIZE)
	var rect := SignPlaces.find_room(Rect2(at - Vector2(box.x / 2.0, box.y), box), taken, size)
	taken.append(rect)
	Brush.write_edged(self, text, rect.position + Vector2(0.0, Brush.line_up(NAME_SIZE)), PAPER, NAME_SIZE)


# Just above the speaker's sign, or beside it near the top of the screen.
func _draw_speech(text: String, sign_rect: Rect2) -> void:
	var box := Brush.note_size(text, SPEECH_WIDTH)
	var at := Vector2(sign_rect.get_center().x - box.x / 2.0, sign_rect.position.y - box.y - SignPlaces.GAP)
	var rect := SignPlaces.nearest_free(Rect2(at, box), taken, size)
	taken.append(rect)
	Brush.new(self).note(text, rect, PAPER, INK, INK)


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
	draw_set_transform_matrix(Transform2D(across / UNIT, down / UNIT, _screen.on_screen(middle)))
	var font := Brush.font()
	var high := minf(letter_height, board.y * 0.84 / lines.size()) * UNIT
	for i in lines.size():
		var width := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.DOTS).x
		var letters := int(minf(high * PixelFont.DOTS / PixelFont.UP, board.x * 0.92 * UNIT * PixelFont.DOTS / width))
		var y := (i - (lines.size() - 1) / 2.0) * high * 1.08 + letters * PixelFont.TALL / PixelFont.DOTS / 2.0
		draw_string(font, Vector2(-board.x * UNIT / 2.0, y), lines[i], HORIZONTAL_ALIGNMENT_CENTER, board.x * UNIT, letters, color)
	draw_set_transform_matrix(Transform2D.IDENTITY)
