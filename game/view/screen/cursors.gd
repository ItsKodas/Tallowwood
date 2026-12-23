class_name Cursors
extends Node

# The mouse's own pictures, as chunky as everything else. On the land it changes with what's under it: see Hands.cursor.

const ARROW := "arrow"
# After one of them when it can't be done from here, or without the right tool in hand.
const OFF := " off"
const FADED := 0.5
# A shape no one else uses, shown as nothing: for where something on screen is drawn as the pointer instead, like the prep
# board's knife. A control asks for it with mouse_default_cursor_shape, and leaving the control brings the arrow back.
const NONE := Control.CURSOR_CROSS
const PICTURES := {
	"arrow": """
w..........
ww.........
www........
wwww.......
wwwww......
wwwwww.....
wwwwwww....
wwwwwwww...
wwwwwc.....
wwcww......
wc.wwc.....
....ww.....
....wc.....""",
	"point": """
...ww......
...wc......
...wc......
...wc......
...wcww....
...wcwcww..
ww.wcwcwcw.
wwwwwwwwwc.
.wwwwwwwwc.
..wwwwwwwc.
..wwwwwwc..
...wwwwwc..""",
	"hand": """
.....w.....
...w.wcw...
...wcwcwc..
...wcwcwcw.
...wcwcwcw.
w..wcwcwcw.
ww.wwwwwwc.
wwwwwwwwwc.
.wwwwwwwwc.
..wwwwwwwc.
...wwwwwc..
...wwwwwc..""",
	"fist": """
...w.w.w...
..wcwcwcw..
..wcwcwcwc.
.wwwwwwwwc.
wwwwwwwwwc.
wwwwwwwwwc.
.wwwwwwwc..
..wwwwwwc..
..wwwwwc...""",
}
# Which pixel of each does the pointing. Tools point with their heads, or with their middle if they aren't here.
const TIPS := {"arrow": Vector2(1, 1), "point": Vector2(4, 1), "hand": Vector2(6, 6), "fist": Vector2(6, 5), "axe": Vector2(3, 5), "pickaxe": Vector2(3, 2), "scythe": Vector2(6, 1), "hoe": Vector2(7, 2), "hammer": Vector2(2, 4), "pencil": Vector2(1, 9)}

var _shown := []


func _ready() -> void:
	get_window().size_changed.connect(_refresh)
	show_one(ARROW)


# One of PICTURES, or of Icons, with OFF after it or not.
func show_one(kind: String) -> void:
	var each := maxi(roundi(get_window().size.y / 450.0), 1)
	if [kind, each] == _shown:
		return
	if _shown.is_empty() or _shown[1] != each:
		Input.set_custom_mouse_cursor(picture("point", each), Input.CURSOR_POINTING_HAND, tip("point", each))
		Input.set_custom_mouse_cursor(_nothing(), Input.CURSOR_CROSS)
	_shown = [kind, each]
	Input.set_custom_mouse_cursor(picture(kind, each), Input.CURSOR_ARROW, tip(kind, each))


func _refresh() -> void:
	show_one(_shown[0])


static func _nothing() -> ImageTexture:
	if not Icons.kept.has("cursor nothing"):
		Icons.kept["cursor nothing"] = ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_RGBA8))
	return Icons.kept["cursor nothing"]


static func picture(kind: String, each: int) -> ImageTexture:
	var key := "cursor %s %d" % [kind, each]
	if not Icons.kept.has(key):
		Icons.kept[key] = _make(kind, each)
	return Icons.kept[key]


static func _make(kind: String, each: int) -> ImageTexture:
	var name := kind.trim_suffix(OFF)
	var small := Icons.make(PICTURES[name].strip_edges().split("\n")) if PICTURES.has(name) else Icons.texture(name)
	var image := small.get_image()
	if kind.ends_with(OFF):
		for y in image.get_height():
			for x in image.get_width():
				var color := image.get_pixel(x, y)
				image.set_pixel(x, y, Color(color.lerp(Color("8d8494"), 0.5), color.a * FADED))
	image.resize(image.get_width() * each, image.get_height() * each, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


static func tip(kind: String, each: int) -> Vector2:
	var name := kind.trim_suffix(OFF)
	return TIPS.get(Things.kind_of(name), Vector2(6, 6)) * each
