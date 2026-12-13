class_name ConnectStart
extends CenterContainer

# The first screen: who you are, then Host or Join.

signal host_pressed
signal join_pressed

const WIDTH := 560.0

var _name := LineEdit.new()
var _address := LineEdit.new()
var _colors := ButtonGroup.new()


func _init() -> void:
	_name.max_length = Looks.NAME_LETTERS
	_name.placeholder_text = "Type your name"
	_address.placeholder_text = "For example 26.12.34.56"
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.text_submitted.connect(func(_text): join_pressed.emit())
	var page := PlainLook.stack([
		PlainLook.title(), _who_you_are(), _host(), _join(),
		PlainLook.label("Build %s" % Session.version, PlainLook.SMALL, PlainLook.FAINT),
	], 18)
	page.custom_minimum_size.x = WIDTH
	add_child(page)


func fill_in(look: Dictionary, address: String) -> void:
	_name.text = look.name
	_address.text = address
	for swatch in _colors.get_buttons():
		swatch.button_pressed = swatch.tooltip_text.to_lower() == look.color


func look() -> Dictionary:
	return {"name": _name.text.strip_edges(), "color": _colors.get_pressed_button().tooltip_text.to_lower()}


func address() -> String:
	return _address.text


func _who_you_are() -> Control:
	var swatches := []
	for color in Looks.CHOICES.color:
		swatches.append(PlainLook.swatch(color, _colors))
	return _panel([PlainLook.label("Your name"), _name, PlainLook.label("Your color"), PlainLook.row(swatches)])


func _host() -> Control:
	var words := PlainLook.paragraph("One person hosts. The others join them.", PlainLook.SMALL, PlainLook.FAINT)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return _panel([PlainLook.row([words, _wide_button("Host", host_pressed)])])


func _join() -> Control:
	return _panel([PlainLook.label("The host's address"), PlainLook.row([_address, _wide_button("Join", join_pressed)])])


func _wide_button(text: String, pressed: Signal) -> Button:
	var out := PlainLook.button(text, pressed.emit)
	out.custom_minimum_size.x = 120
	return out


func _panel(children: Array) -> PanelContainer:
	var out := PanelContainer.new()
	out.add_child(PlainLook.stack(children, 8))
	return out
