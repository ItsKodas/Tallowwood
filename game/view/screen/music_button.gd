class_name MusicButton
extends VBoxContainer

# A small note in the top right corner of the menus. It opens the volumes and how big everything is. Only the mouse works
# it, so it never takes WASD, Tab or E, and never the keyboard focus. In a game Esc has these instead.

const MARGIN := 6

var _music: Music
var _open := IconButton.new("note")
var _row: ChunkyPanel


func _init(music: Music, sounds: Sounds, radio: RadioVolume, ui: UiSize) -> void:
	_music = music
	_row = ChunkyPanel.new([Chunky.row([SizeRow.named("Music"), MusicRow.new(music)], 12), Chunky.row([SizeRow.named("Sounds"), MusicRow.new(sounds)], 12),
		Chunky.row([SizeRow.named("Radio"), MusicRow.new(radio)], 12), Chunky.row([SizeRow.named("UI size"), SizeRow.new(ui)], 12)], 12.0)
	_row.visible = false
	_open.tooltip_text = "Music, sounds, radio and UI size"
	_open.size_flags_horizontal = Control.SIZE_SHRINK_END
	_open.pressed.connect(_toggle)
	for child in [_open, _row]:
		add_child(child)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	size_flags_horizontal = Control.SIZE_SHRINK_END


# The saved settings are read by the time this is in the tree.
func _ready() -> void:
	_music.changed.connect(_show_muted)
	_show_muted()


# Shown on the menus, hidden in a game; it comes back shut.
func showing(is_up: bool) -> void:
	if visible != is_up:
		visible = is_up
		_row.visible = false


func _toggle() -> void:
	_row.visible = not _row.visible


# The note in the corner says so too, with the slider shut.
func _show_muted() -> void:
	_open.picture = "note_off" if _music.muted else "note"
