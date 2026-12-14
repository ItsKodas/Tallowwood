class_name PauseCard
extends ChunkyPanel

# A small card beside the stop each night: what we took, how it went, and who's coming tomorrow. The next day is got
# ready in the world, so it can be closed and forgotten. After the last day it leads on to the vote or the questions.

const WIDTH := 300.0

# Whether that was the last day, as this card has it.
var is_last := false


func _init(view: Dictionary, on_close: Callable) -> void:
	is_last = view.over
	var night: Dictionary = view.last_night
	var heading := Chunky.row([_picture("coin"), Chunky.label("$%d tonight" % night.takings, Chunky.TITLE)])
	var rows := [heading]
	for line in PauseWords.lines(night):
		rows.append(Chunky.paragraph(line, WIDTH))
	var tomorrow := PauseWords.tomorrow(view)
	if tomorrow != "":
		rows.append(Chunky.paragraph(tomorrow, WIDTH, Brush.WORDS, PlainLook.RATINGS.okay))
	var button := ChunkyButton.new([{"words": "Next" if view.over else "Righto"}], on_close, true)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	rows.append(button)
	super(rows, 14.0, 7)


static func _picture(icon: String) -> TextureRect:
	var out := TextureRect.new()
	out.texture = Icons.texture(icon)
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.custom_minimum_size = out.texture.get_size() * 2.0
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return out
