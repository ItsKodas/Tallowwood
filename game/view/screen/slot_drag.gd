class_name SlotDrag
extends Control

# A stack being dragged between my hotbar, my backpack and my backpack's slot. It follows the mouse, and once it's let go it
# glides into the slot it was dropped on and stays drawn there until the host says how it went: then the slots show what's
# really there, or it glides home if the host said no. Ctrl + click makes a stack fly across the same way.

# Where it was dropped, and what was in that slot when it was picked up.
signal dropped(from_list: String, from: int, to_list: String, to: int, item: String)

const GLIDE := 0.1
# Lifted off the slot a little, in chunky pixels.
const LIFT := 2.0

# {"list", "row": SlotRow} or {"list": "back", "slot": WearSlot}: wherever it can go.
var targets: Array = []
# "" when there's nothing, or "dragging", "gliding" or "held".
var state := ""

var _list := ""
var _row: SlotRow
var _slot := -1
var _item := ""
var _texture: Texture2D
# Its middle, on the screen.
var _at := Vector2.ZERO
var _tween: Tween
# {texture, at}, for Ctrl + click.
var _flying: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 100


func start(list: String, row: SlotRow, slot: int) -> void:
	if state != "":
		settle()
	var stack: Variant = row.slots[slot] if slot >= 0 and slot < row.slots.size() else null
	if stack == null:
		return
	_list = list
	_row = row
	_slot = slot
	_item = stack.item
	_texture = Icons.texture(_item)
	_at = get_global_mouse_position()
	_row.faded = slot
	state = "dragging"
	queue_redraw()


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
	_glide(target.rect.get_center(), "held")
	dropped.emit(_list, _slot, target.list, target.slot, _item)


# {"list", "slot", "rect"} for the slot under the mouse, or nothing.
func target_at(at: Vector2) -> Dictionary:
	for one in targets:
		if one.has("row"):
			var row: SlotRow = one.row
			if not is_instance_valid(row) or not row.is_visible_in_tree():
				continue
			var slot := row.slot_at(row.get_global_transform().affine_inverse() * at)
			if slot != -1:
				return {"list": one.list, "slot": slot, "rect": row.global_rect_of(slot)}
		elif is_instance_valid(one.slot) and one.slot.is_visible_in_tree() and one.slot.get_global_rect().has_point(at) and _item in Things.PACKS:
			return {"list": one.list, "slot": 0, "rect": one.slot.get_global_rect()}
	return {}


# The host said yes, and the slots show it now.
func settle() -> void:
	if _tween != null:
		_tween.kill()
	if is_instance_valid(_row):
		_row.faded = -1
	_row = null
	state = ""
	queue_redraw()


# The host said no.
func refuse() -> void:
	if state != "":
		_glide_home()


func _glide_home() -> void:
	if is_instance_valid(_row) and _row.is_inside_tree():
		_glide(_row.global_rect_of(_slot).get_center(), "")
	else:
		settle()


func _glide(to: Vector2, then: String) -> void:
	state = "gliding"
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_method(func(at): _at = at; queue_redraw(), _at, to, GLIDE)
	_tween.tween_callback(func():
		if then == "held":
			state = "held"
		else:
			settle())


# Ctrl + click: a picture that goes from one slot to another on its own.
func fly(from: Rect2, to: Rect2, item: String) -> void:
	var one := {"texture": Icons.texture(item), "at": from.get_center()}
	_flying.append(one)
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_method(func(at): one.at = at; queue_redraw(), one.at, to.get_center(), GLIDE * 1.5)
	tween.tween_callback(func(): _flying.erase(one); queue_redraw())


func _draw() -> void:
	var brush := Brush.new(self)
	var local := get_global_transform().affine_inverse()
	for one in _flying:
		brush.picture(one.texture, local * one.at - one.texture.get_size() * brush.each / 2.0)
	if state == "" or _texture == null:
		return
	var lift := Vector2(0.0, -LIFT * brush.each) if state == "dragging" else Vector2.ZERO
	brush.picture(_texture, local * _at - _texture.get_size() * brush.each / 2.0 + lift)
