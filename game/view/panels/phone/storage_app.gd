class_name StorageApp
extends VBoxContainer

# Where everything's kept: the plot from above, and what each storage takes. The phone turns sideways for it.

signal back

# The storage picked, by id. Kept until there's a map to pick it on.
var picked_ids: Array = []
# The rest of the screen, under the title: the map and the side panel go in it.
var body := Control.new()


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


func pick(ids: Array) -> void:
	picked_ids = ids.duplicate()
