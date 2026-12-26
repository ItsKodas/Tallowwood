class_name PaperPanel
extends ChunkyPanel

# The paper from the mailbox, opened out. What's on it is all from Paper: this only lays it out, on newsprint instead of dusk.

signal closed
# To what's waiting for me from Christmas.
signal presents

const NEWSPRINT := Color("ecdcb4")
const INK := Color("3a2638")
const FADED := Color("7b5a55")
const WIDTH := 660.0
const COLUMN := 312.0
const GAP := 14
const MASTHEAD := 52
const HEADLINE := 30
const SMALL := Brush.WORDS - 1
# How many times bigger than on a button the front page's picture is.
const ENLARGED := 3.0

const PRICE := "Free to every mailbox"
const LATE := "WHILE YOU WERE AWAY"
const BEFORE_YOU := "BEFORE YOU GOT HERE"
const YOUR_STOP := "AROUND YOUR STOP"
const NOTICES := "NOTICES"

# The mailbox it's from. Main shuts the paper when I walk off.
var id: int
# What it was showing when it opened, so it doesn't change under whoever's reading.
var page := {}


func _init(mailbox: int) -> void:
	id = mailbox
	page = Paper.page_for(Session.state, Session.me)
	super(_nothing_yet() if page.is_empty() else [_laid_out()], 18.0, 12)
	fill = NEWSPRINT
	line = INK
	solid = true


# Session's asked once it's up, as what I've read changes what's on the page.
func _ready() -> void:
	if not page.is_empty():
		Session.ask("read_paper")


func _nothing_yet() -> Array:
	return [_words(Paper.NAME, Chunky.TITLE), _paragraph(Paper.NONE_YET, COLUMN), _done()]


func _laid_out() -> Control:
	# What was missed matters more than a notice, and there isn't room for both.
	var right := _section(NOTICES, [page.notice]) if page.late.is_empty() else _section(BEFORE_YOU if page.is_new else LATE, page.late)
	var columns := Chunky.row([_section(YOUR_STOP, page.moments), _divider(), right], GAP)
	return Chunky.stack([_masthead(), _rule(2), _dates(), _rule(1), _front(), _rule(2), columns, _done()], 7)


func _masthead() -> Control:
	var name := _words(Paper.NAME, MASTHEAD)
	name.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return name


func _dates() -> Control:
	var left := _words(Seasons.in_full(page.day), SMALL, FADED)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Chunky.row([left, _words(PRICE, SMALL, FADED)])


func _front() -> Control:
	var picture := Picture.new(Icons.texture(page.pic))
	var width := WIDTH - picture.custom_minimum_size.x - GAP
	return Chunky.row([picture, Chunky.stack([_paragraph(page.head, width, HEADLINE), _paragraph(page.words, width)], 8)], GAP)


func _section(title: String, lines: Array) -> Control:
	var out := Chunky.stack([_words(title)] + lines.map(func(one: String) -> Control: return _paragraph(one, COLUMN, SMALL)), 6)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return out


# With a present to open, a button for it: with no tree up, the mailbox is where it waits.
func _done() -> Control:
	if Christmas.has_one(Session.state, Session.me):
		var both := Chunky.row([ChunkyButton.new([{"icon": "present"}, {"words": "Open your present"}], func() -> void: presents.emit()), _close()])
		both.size_flags_horizontal = Control.SIZE_SHRINK_END
		return both
	return _close()


func _close() -> Control:
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func() -> void: closed.emit())
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	return done


static func _words(text: String, size_of_words := Brush.WORDS, ink := INK) -> PixelLabel:
	return Chunky.label(text, size_of_words, ink)


static func _paragraph(text: String, width: float, size_of_words := Brush.WORDS) -> PixelLabel:
	return Chunky.paragraph(text, width, size_of_words, INK)


static func _rule(dots: int) -> Control:
	return Rule.new(Vector2(0.0, dots))


static func _divider() -> Control:
	return Rule.new(Vector2(1.0, 0.0))


# A printed line, this many chunky pixels thick one way and as long as there's room for the other.
class Rule extends Control:
	var _dots: Vector2


	func _init(dots: Vector2) -> void:
		_dots = dots
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_FILL
		resized.connect(queue_redraw)


	func _ready() -> void:
		custom_minimum_size = _dots * Pixels.of(self)


	func _draw() -> void:
		draw_rect(Rect2(Brush.snapped_on(self, Vector2.ZERO), size), INK)


# The front page's picture, in a printed frame.
class Picture extends Control:
	const ROOM := 6.0
	var _texture: Texture2D


	func _init(texture: Texture2D) -> void:
		_texture = texture
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		custom_minimum_size = Vector2.ONE * 112.0
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN


	func _draw() -> void:
		var brush := Brush.new(self)
		brush.box(Rect2(Vector2.ZERO, size), Color("d6bd8a"), INK, true)
		var big := _texture.get_size() * brush.each * ENLARGED
		var most := size - Vector2.ONE * ROOM * 2.0
		# A wide or tall one goes down a step at a time, so its pixels are still all the same.
		var times := ENLARGED
		while times > 1.0 and (big.x > most.x or big.y > most.y):
			times -= 1.0
			big = _texture.get_size() * brush.each * times
		draw_texture_rect(_texture, Rect2(Brush.snapped_on(self, (size - big) / 2.0), big), false)
