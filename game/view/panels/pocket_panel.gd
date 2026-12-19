class_name PocketPanel
extends Control

# What Tab and P open: me and my backpack in a narrow column, and my phone upright on its right. When an app turns the
# phone sideways, the column steps aside and the phone has the room; it comes back once the phone's upright and still.
# Both are placed by hand, never by a Container, which would undo the phone's turn.

signal closed
# Business wants me to click where someone on staff works.
signal pick(name: String)

# Between the column and the phone.
const GAP := 16.0

var column: CharacterPanel
var phone: PhonePanel


func _init(folks: Folks, open_on: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	column = CharacterPanel.new(folks)
	phone = PhonePanel.new(open_on)
	phone.closed.connect(func(): closed.emit())
	phone.pick.connect(func(name): pick.emit(name))
	column.visible = pack_shows()
	add_child(column)
	add_child(phone)


func is_sideways() -> bool:
	return phone.is_sideways


# The column shows only once the phone's upright and still, so it never pops in beside a phone that's turning.
func pack_shows() -> bool:
	return not phone.is_sideways and phone._turned >= 1.0


# Upright: the column and the phone side by side, tops level, the pair in the middle of room, but never over clear_of (the
# clock in the corner): it moves right of it, or below it if there's no room to the right. Sideways: the phone alone, in the
# middle of what's below sideways_top, as the sideways phone has always been. Then I'm as big as what shows, so my rect is
# what's on screen.
func place(room: Rect2, sideways_top: float, clear_of := Rect2()) -> void:
	column.visible = pack_shows()
	var spare := room.size - Vector2.ONE * Hud.MARGIN
	column.room = spare
	column.reset_size()
	var column_at := room.position
	var phone_at: Vector2
	if phone.is_sideways:
		var under := Rect2(room.position.x, sideways_top, room.size.x, room.end.y - sideways_top)
		phone.room = under.size - Vector2.ONE * Hud.MARGIN
		phone.reset_size()
		phone_at = under.position + ((under.size - phone.size) / 2.0).round().max(Vector2.ZERO)
	else:
		phone.room = spare
		phone.reset_size()
		var both := Vector2(column.size.x + GAP + phone.size.x, maxf(column.size.y, phone.size.y))
		column_at = room.position + ((room.size - both) / 2.0).round().max(Vector2.ZERO)
		if clear_of.has_area() and Rect2(column_at, both).intersects(clear_of.grow(Guide.GAP)):
			var right := ceilf(clear_of.end.x + Guide.GAP)
			if right + both.x <= room.end.x:
				column_at.x = right
			else:
				column_at.y = maxf(column_at.y, ceilf(clear_of.end.y + Guide.GAP))
		phone_at = column_at + Vector2(column.size.x + GAP, 0.0)
	var shown := Rect2(phone_at, phone.size)
	if column.visible:
		shown = shown.merge(Rect2(column_at, column.size))
	position = shown.position
	size = shown.size
	column.position = column_at - shown.position
	phone.position = phone_at - shown.position


# What's on screen: the phone, and the column while it shows.
func shown_rect() -> Rect2:
	var out := phone.get_global_rect()
	if column.visible:
		out = out.merge(column.get_global_rect())
	return out


func refresh() -> void:
	column.refresh()
	phone.refresh()
