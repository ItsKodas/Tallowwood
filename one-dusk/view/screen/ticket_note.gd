class_name TicketNote
extends Control

# The order ticket I've picked up, small, under the corner: whose it is and what they said.

const GAP := 10.0
const WIDEST_WORDS := 250.0
const PAD := Vector2(9.0, 6.0)

var _hud: Hud
var _parts := []
var _says := ""


func _init(hud: Hud) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	hide()


# diner is whose ticket I've picked up, or 0.
func show_ticket(view: Dictionary, diner: int) -> void:
	var theirs: Variant = YardWords.find(view.yard.diners, diner) if view.has("yard") else null
	visible = theirs != null
	if not visible:
		return
	_parts = [{"icon": Icons.for_vehicle(YardWords.vehicle_of(theirs, view))}, {"words": YardWords.heading(theirs, view)}]
	_says = YardWords.order(theirs)
	queue_redraw()


func covers() -> Rect2:
	if not visible:
		return Rect2()
	var heading := Brush.new(self).line_size(_parts)
	var says := Brush.words_size(_says, WIDEST_WORDS)
	var corner := _hud.covers()
	return Rect2(Vector2(Hud.CORNER.x, corner.end.y + GAP), (Vector2(maxf(heading.x, WIDEST_WORDS), heading.y + says.y) + PAD * 2.0).ceil())


func _draw() -> void:
	var brush := Brush.new(self)
	var rect := covers()
	brush.box(rect)
	brush.line(_parts, rect.position + PAD)
	brush.note_words(_says, Rect2(rect.position + Vector2(0.0, PAD.y + brush.line_size(_parts).y - Brush.PAD.y), Vector2(rect.size.x, 0.0)), Brush.LIGHT, HORIZONTAL_ALIGNMENT_LEFT)
