class_name NoteLook
extends RefCounted

# The look of everything written in a box over the game: flat color, a hard edge and square corners, like the prompt.

const EDGE := 2


static func box(paper: Color, ink: Color, sides := 12.0, top_and_bottom := 6.0) -> StyleBoxFlat:
	var out := StyleBoxFlat.new()
	out.bg_color = paper
	out.border_color = ink
	out.set_border_width_all(EDGE)
	out.content_margin_left = sides
	out.content_margin_right = sides
	out.content_margin_top = top_and_bottom
	out.content_margin_bottom = top_and_bottom
	return out
