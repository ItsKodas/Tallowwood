class_name ReadyNote
extends PanelContainer

# The corner where everyone says they're ready, in the pause and once the cooking's done: who is, who isn't, and my button.

const MARGIN := 8.0
const FOR := {"pause": "I'm ready", "prep": "Ready for dusk"}

var _words := PlainLook.label("", PlainLook.SMALL, Overlay.INK)
var _button: Button
var _deed := {}


# pressed(deed) does it.
func _init(pressed: Callable) -> void:
	add_theme_stylebox_override("panel", NoteLook.box(Overlay.PAPER, Overlay.INK))
	_button = PlainLook.button("", func(): pressed.call(_deed), PlainLook.SMALL)
	_button.focus_mode = Control.FOCUS_NONE
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(PlainLook.stack([_words, _button], 6))
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	hide()


func show_view(view: Dictionary, me: String) -> void:
	visible = Allowed.now("ready", view) and view.players.has(me)
	if not visible:
		return
	_deed = deed(view, me)
	_words.text = words(view, me)
	_words.visible = _words.text != ""
	_button.visible = not _deed.is_empty()
	_button.text = FOR[view.phase]
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(MARGIN))


# {} if I can't say it, or already have.
static func deed(view: Dictionary, me: String) -> Dictionary:
	return {"ask": "ready", "args": {"phase": view.phase}} if Allowed.now("ready", view) and not view.players[me].ready else {}


# Nothing if there's nobody else to wait for.
static func words(view: Dictionary, me: String) -> String:
	var here: Array = view.players.keys().filter(func(player): return view.players[player].connected)
	if here == [me]:
		return ""
	var ready := here.filter(func(player): return view.players[player].ready)
	var not_yet := here.filter(func(player): return not view.players[player].ready)
	if ready.is_empty():
		return "Nobody's ready yet."
	return "Ready: %s" % ", ".join(ready) + ("" if not_yet.is_empty() else "\nNot yet: %s" % ", ".join(not_yet))
