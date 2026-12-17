class_name StorageApp
extends VBoxContainer

# Where everything's kept: the plot from above, and what each storage takes. The phone turns sideways for it.

signal back

# The storage picked, by id.
var picked_ids: Array = []
# The rest of the screen, under the title: the map and the side panel go in it.
var body := Control.new()
var map := StorageMap.new()
# Everyone here and every staff walker, on the ground. Main says how to find them, as it does for the M map.
var spots_from := func() -> Array: return []


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(PhonePanel.head("Storage", func(): back.emit()))
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.picked.connect(pick)
	body.add_child(map)


func pick(ids: Array) -> void:
	picked_ids = ids.duplicate()
	map.picked_ids = picked_ids.duplicate()
	map.queue_redraw()


# Each frame the phone's open.
func refresh() -> void:
	map.spots = spots_from.call()
