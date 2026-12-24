class_name SlotDrag
extends Control

# A stack being dragged between my hotbar, my backpack, my backpack's slot and open storage. It follows the mouse, and once it's let go it
# glides into the slot it was dropped on and stays drawn there until the host says how it went: then the slots show what's
# really there, or it glides home if the host said no. Shift or Ctrl + click makes a stack fly across the same way. One at a time: a new
# one can't start until the last has settled.

# Where it was dropped, and what was in that slot when it was picked up.
signal dropped(from_list: String, from: int, to_list: String, to: int, item: String)
# No answer came at all, as when the host drops requests sent too fast: it's gone, and nothing's waited on any more.
signal gave_up

const GLIDE := 0.1
# Lifted off the slot a little, in chunky pixels.
const LIFT := 2.0
# The host said yes but nothing came, as when nothing changed: the slots are right anyway, so it settles.
const WAIT := 1.0
const GIVE_UP := 5.0

# {"list", "row": SlotRow}, {"list": "back", "slot": WearSlot}, or for storage {"list": "store", "area": its panel, "lands": what
# shows what's in it}: wherever it can go. Rows come before an area they're in.
var targets: Array = []
# "" when there's nothing, or "dragging", "gliding" or "held".
var state := ""
# The host said yes, and it's waiting for the change that shows it.
var waits := false

var _list := ""
var _row: SlotRow
var _slot := -1
var _item := ""
var _count := 0
var _texture: Texture2D
# Its middle, on the screen.
var _at := Vector2.ZERO
var _tween: Tween
var _picked := 0
# Where it's going, when that's a row: the slot there is faded while it glides in on the host, whose slots already show it.
var _to_row: SlotRow
var _to_slot := -1
var _settles_on_landing := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 100


func start(list: String, row: SlotRow, slot: int) -> void:
	if _pick(list, row, slot):
		_at = get_global_mouse_position()
		state = "dragging"
		queue_redraw()


# Shift or Ctrl + click: it flies to where it's going, and waits there like a drop.
func send(list: String, row: SlotRow, slot: int, to_row: SlotRow, to_slot: int) -> void:
	if _pick(list, row, slot):
		_at = row.global_rect_of(slot).get_center()
		_to_row = to_row
		_to_slot = to_slot
		_glide(to_row.global_rect_of(to_slot).get_center(), "held", GLIDE * 1.5)
		_give_up_later()


func _pick(list: String, row: SlotRow, slot: int) -> bool:
	var stack: Variant = row.slots[slot] if slot >= 0 and slot < row.slots.size() else null
	if state != "" or stack == null:
		return false
	_picked += 1
	_to_row = null
	_to_slot = -1
	_settles_on_landing = false
	_list = list
	_row = row
	_slot = slot
	_item = stack.item
	_count = stack.count
	_texture = Icons.texture(_item)
	_row.faded = slot
	return true


# How many are in the stack being dragged.
func many() -> int:
	return _count


func is_busy() -> bool:
	return state != ""


func _input(event: InputEvent) -> void:
	if state != "dragging":
		return
	if event is InputEventMouseMotion:
		_at = event.position
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		get_viewport().set_input_as_handled()
		let_go(event.position)


# Released here.
func let_go(at: Vector2) -> void:
	_at = at
	var target := target_at(at)
	if target.is_empty() or target.list == _list and target.slot == _slot:
		_glide_home()
		return
	_to_row = target.get("row")
	_to_slot = target.slot
	_glide(target.rect.get_center(), "held")
	_give_up_later()
	dropped.emit(_list, _slot, target.list, target.slot, _item)


# {"list", "slot", "rect"} for the slot under the mouse, or nothing.
func target_at(at: Vector2) -> Dictionary:
	for one in targets:
		if one.has("row"):
			var row: SlotRow = one.row
			if not is_instance_valid(row) or not row.is_visible_in_tree():
				continue
			var slot := row.slot_at(row.get_global_transform().affine_inverse() * at)
			# Not the dark spare slots past the end of a smaller backpack.
			if slot != -1 and (row.usable < 0 or slot < row.usable):
				return {"list": one.list, "slot": slot, "rect": row.global_rect_of(slot), "row": row}
			# Between its slots, or on a dark one, isn't the panel behind it either.
			if row.get_global_rect().has_point(at):
				return {}
		# Anywhere on the panel goes in, where the host finds room. Storage doesn't take from itself, nor from the Off hand.
		elif one.has("area"):
			if _list in ["bar", "pack"] and is_instance_valid(one.area) and one.area.is_visible_in_tree() and one.area.get_global_rect().has_point(at):
				return {"list": one.list, "slot": 0, "rect": one.lands.get_global_rect()}
		elif is_instance_valid(one.slot) and one.slot.is_visible_in_tree() and one.slot.get_global_rect().has_point(at) and _item in Things.PACKS:
			return {"list": one.list, "slot": 0, "rect": one.slot.get_global_rect()}
	return {}


# The host said yes, and the slots show it now.
func settle() -> void:
	if _tween != null:
		_tween.kill()
	if is_instance_valid(_row):
		_row.faded = -1
	if is_instance_valid(_to_row):
		_to_row.faded = -1
	_row = null
	_to_row = null
	state = ""
	waits = false
	queue_redraw()


# The host said yes, and its slots already show it: it lands, then goes. Meanwhile the slot it's landing in is faded, not the one
# it came from, so it's never drawn twice.
func settle_after_glide() -> void:
	if state != "gliding":
		settle()
		return
	_settles_on_landing = true
	if is_instance_valid(_row):
		_row.faded = -1
	if is_instance_valid(_to_row):
		_to_row.faded = _to_slot


func _give_up_later() -> void:
	var picked := _picked
	get_tree().create_timer(GIVE_UP).timeout.connect(func():
		if picked == _picked and state != "":
			settle()
			gave_up.emit())


# The host said yes: it goes when my things change.
func wait_for_change() -> void:
	waits = true
	var picked := _picked
	get_tree().create_timer(WAIT).timeout.connect(func():
		if waits and picked == _picked:
			settle())


# The host said no.
func refuse() -> void:
	if state != "":
		_glide_home()


func _glide_home() -> void:
	if is_instance_valid(_row) and _row.is_inside_tree():
		_glide(_row.global_rect_of(_slot).get_center(), "")
	else:
		settle()


func _glide(to: Vector2, then: String, seconds := GLIDE) -> void:
	state = "gliding"
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_method(func(at): _at = at; queue_redraw(), _at, to, seconds)
	_tween.tween_callback(func():
		if then == "held" and not _settles_on_landing:
			state = "held"
		else:
			settle())


func _draw() -> void:
	var brush := Brush.new(self)
	var local := get_global_transform().affine_inverse()
	if state == "" or _texture == null:
		return
	var corner := local * _at - _texture.get_size() * brush.each / 2.0
	if state == "dragging":
		# The slot it would go in, and a shadow under it, so it looks held.
		var target := target_at(_at)
		if not target.is_empty():
			var rect: Rect2 = target.rect
			draw_rect(Rect2(local * rect.position, rect.size).grow(-brush.each), PlainLook.HIGHLIGHT, false, brush.each)
		brush.picture(_texture, corner + Vector2.ONE * brush.each, Color(0.0, 0.0, 0.0, 0.35))
		corner.y -= LIFT * brush.each
	brush.picture(_texture, corner)
	if Bag.stack_of(_item) > 1 and _item != Things.HAMMER:
		var text := str(_count)
		var bottom := corner + _texture.get_size() * brush.each
		brush.words(text, bottom + Vector2(brush.each * 2.0 - Brush.words_size(text).x / 2.0, -brush.each))
