class_name NadinesPage
extends ChunkyPanel

# This place's page in Nadine's book of good feeds: a line for everyone who plays here. What it says is in Nadine and NadineLines. Hers is in blue
# pen, and whatever Wilf wrote is in red capitals.

signal closed

const PAPER := Color("f5ead0")
const EDGE := Color("8f2a36")
const RULED := Color("c3d3dd")
const HERS := Color("2c4f96")
const WILFS := Color("a02f36")
const WIDTH := 520.0
const GAP := 10
# A longer name ends in dots.
const NAME_MOST := 170.0
const HEADLINE := 30
const SMALL := Brush.WORDS
const LIST_MOST := 300.0
const NOWHERE := "The stop on the highway"

var _list := Chunky.stack([], 0)


# It stays as it was when it opened, so nothing moves under whoever's reading.
func _init() -> void:
	var name: String = Session.state.get("place_name", "")
	var lines := Nadine.page_lines(Session.state)
	var widest := 0.0
	for one: Dictionary in lines:
		widest = maxf(widest, Brush.words_size(_said(one.name + ".", one.wilf), -1.0, SMALL).x)
	widest = minf(ceilf(widest), NAME_MOST)
	for one: Dictionary in lines:
		_list.add_child(Line.new(_said(one.name + ".", one.wilf), widest, _said(one.words, one.wilf), WILFS if one.wilf else HERS))
	var scroll := ChunkyScroll.new(_list)
	scroll.at_most = LIST_MOST
	# Its own colours are for a dark panel.
	for part: Array in [["scroll", RULED], ["grabber", HERS], ["grabber_highlight", PlainLook.HIGHLIGHT], ["grabber_pressed", PlainLook.HIGHLIGHT]]:
		var look: StyleBoxFlat = scroll.get_v_scroll_bar().get_theme_stylebox(part[0]).duplicate()
		look.bg_color = part[1]
		scroll.get_v_scroll_bar().add_theme_stylebox_override(part[0], look)
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func() -> void: closed.emit())
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([Chunky.stack([Hand.new(name if name != "" else NOWHERE, HERS, HEADLINE, WIDTH), Hand.new(NadineLines.PLACE_LINE, HERS, SMALL, WIDTH), scroll,
		Chunky.paragraph(_said(NadineLines.FROM_WILF, true), WIDTH, SMALL, WILFS), done], 12)], 22.0)
	fill = PAPER
	line = EDGE
	solid = true


static func _said(words: String, by_wilf: bool) -> String:
	return words.to_upper() if by_wilf else words


# One of us: their name, and what she wrote about them, on a ruled line.
class Line extends MarginContainer:
	func _init(name: String, wide: float, words: String, ink: Color) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side: String in ["margin_top", "margin_bottom"]:
			add_theme_constant_override(side, 4)
		# Hers wanders about, and Wilf prints.
		var kind: GDScript = Hand if ink == HERS else PixelLabel
		var who: PixelLabel = kind.new(name, ink, SMALL)
		who.at_least = wide
		who.can_trim = true
		who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		add_child(Chunky.row([who, kind.new(words, ink, SMALL, WIDTH - wide - GAP - ChunkyScroll.ROOM * 2.0)], GAP))
		resized.connect(queue_redraw)


	func _draw() -> void:
		var each := Pixels.of(self)
		draw_rect(Rect2(Brush.snapped_on(self, Vector2(0.0, size.y - each)), Vector2(size.x, each)), RULED)


# Written by hand: each letter sits a dot high or low of the line, always the same way for the same words.
class Hand extends PixelLabel:
	const SITS := [0, 0, -1, 0, 1, 0, -1]


	func _draw() -> void:
		var each := Brush.dot(font_size) / Brush.screen_scale()
		var all := _lines()
		var high := size.y / all.size()
		var so_far := 0
		for i in all.size():
			for n in all[i].length():
				var sits: float = SITS[(so_far * 5 + all[i].unicode_at(n)) % SITS.size()] * each
				Brush.write(self, all[i][n], Vector2(Brush.words_size(all[i].left(n), -1.0, font_size).x, high * i + sits + Brush.line_up(font_size)), color, font_size)
				so_far += 1


	# As many as there's room for on each line, going by whole words, or cut short if it can be.
	func _lines() -> Array[String]:
		if wraps_at <= 0.0:
			return [Brush.trimmed(text, size.x, font_size) if can_trim else text]
		var out: Array[String] = [""]
		for word: String in text.split(" "):
			var longer := word if out[-1] == "" else out[-1] + " " + word
			if out[-1] != "" and Brush.words_size(longer, -1.0, font_size).x > maxf(size.x, wraps_at):
				out.append(word)
			else:
				out[-1] = longer
		return out
