class_name KeyWords
extends Control

# A sentence with key caps in it, going onto new lines where it has to. {action id} is the key I have for that action now (see
# Keys.ACTIONS), {walk_keys} the four I walk with, {tool:axe} the hotbar key for wherever my axe is, and any other name in
# brackets is that key as it is, like {Ctrl}. One with no key is left out.

const PAD := 4.0

var text := "":
	set(value):
		if text != value:
			text = value
			_lay_out()
var color := Brush.LIGHT:
	set(value):
		if color != value:
			color = value
			queue_redraw()

# How wide it can go before a new line.
var wide: float:
	set(value):
		if wide != value:
			wide = value
			_lay_out()

var _size: int
# [{at, wide, words} or {at, wide, key}], as laid out.
var _parts := []
var _line := 0.0
# What the caps were made from, so they're made again when a key or where my tools are changes.
var _made_for := []


func _init(width: float, font_size: int, ink := Brush.LIGHT) -> void:
	wide = width
	_size = font_size
	color = ink
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)


func _ready() -> void:
	get_window().size_changed.connect(_lay_out)
	_lay_out()


# Looked at now and then by whoever shows it: keys and tools can move.
func keep_up() -> void:
	if "{" in text and _made_for != _made_from():
		_lay_out()


# How tall one line of it is.
func line_high() -> float:
	return _line


func _made_from() -> Array:
	var tools := []
	if "{tool:" in text and Session.is_in():
		tools = Session.my_bar().map(func(slot): return "" if slot == null else slot.item)
	return [Keys.version, tools]


# The key for a name in brackets, or "".
static func cap_of(name: String) -> String:
	if name == "walk_keys":
		return Keys.walk_caps()
	if name.begins_with("tool:"):
		var bar: Array = Session.my_bar() if Session.is_in() else []
		var tool := name.trim_prefix("tool:")
		for i in bar.size():
			# A bronze axe does for the axe, and a copper can for the watering can.
			if bar[i] != null and (Things.kind_of(bar[i].item) == tool or tool in Things.CANS and bar[i].item in Things.CANS):
				return Keys.cap("hotbar_%d" % (i + 1))
		return ""
	return Keys.cap(name) if InputMap.has_action(name) else name


func _lay_out() -> void:
	if not is_inside_tree():
		return
	_made_for = _made_from()
	_parts = []
	_line = ceilf(Brush.words_size("Ag", -1.0, _size).y + (4.0 if "{" in text else 0.0))
	var space := Brush.words_size("a a", -1.0, _size).x - Brush.words_size("aa", -1.0, _size).x
	var x := 0.0
	var y := 0.0
	for word in text.split(" ", false):
		# A cap and the comma after it stay together.
		var bits := []
		for bit in word.replace("{", "\n{").replace("}", "}\n").split("\n", false):
			if bit.begins_with("{"):
				var key := cap_of(bit.trim_prefix("{").trim_suffix("}"))
				if key != "":
					bits.append({"key": key, "wide": ceilf(maxf(Brush.words_size(key, -1.0, _size).x + PAD * 2.0, _line - 2.0))})
			else:
				bits.append({"words": bit, "wide": Brush.words_size(bit, -1.0, _size).x})
		if bits.is_empty():
			continue
		var long: float = bits.reduce(func(sum, bit): return sum + bit.wide, 0.0)
		if x > 0.0 and x + long > wide:
			x = 0.0
			y += _line
		for bit in bits:
			bit.at = Vector2(x, y)
			x += bit.wide
			_parts.append(bit)
		x += space
	custom_minimum_size = Vector2(wide, y + _line if text != "" else 0.0)
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var stands := (_line + Brush.capital(_size)) / 2.0
	for part in _parts:
		if part.has("key"):
			brush.box(Rect2(part.at + Vector2(0.0, 1.0), Vector2(part.wide, _line - 2.0)), color, Brush.DARK)
			var long := Brush.words_size(part.key, -1.0, _size).x
			Brush.write(self, part.key, part.at + Vector2((part.wide - long) / 2.0, stands), Brush.DARK, _size)
		else:
			Brush.write(self, part.words, part.at + Vector2(0.0, stands), color, _size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
