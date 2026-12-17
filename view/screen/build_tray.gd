class_name BuildTray
extends Control

# Build mode's tray, along the bottom while it's open. One strip holds the Plan/Build switch, the categories and the tools,
# and under it a row of pictures of what's in the open category, each with what I have of its first part and what one
# takes. The edge is warm for Build and faint for Plan, so it's always plain which.

signal picked(what: String)
signal piece_picked(what: String)
signal tool_picked(tool: String)
signal side_changed(is_build: bool)
signal top_down_pressed

const BUILDINGS := "Buildings"
const TAB_ICONS := {"Buildings": "house", "Storage": "crate", "Selling": "sign", "Kitchen": "fruit_cup", "Sleeping": "bed", "Making": "hammer", "Garden": "watering_can", "Ground": "path", "Fences": "fence", "Comforts": "flame", "Parking": "parking"}
const ROOM := 8.0
const GAP := 6
const TOOLS := [BuildMode.PLACE, BuildMode.TAKE_DOWN, BuildMode.MOVE, BuildMode.ROOF]
const TOOL_WORDS := {BuildMode.PLACE: "Place", BuildMode.TAKE_DOWN: "Take down", BuildMode.MOVE: "Move", BuildMode.ROOF: "Roof"}
const TOOL_ICONS := {BuildMode.PLACE: "plus", BuildMode.TAKE_DOWN: "bin", BuildMode.MOVE: "up", BuildMode.ROOF: "house"}
const TOOL_KEYS := {BuildMode.TAKE_DOWN: "X"}
# Move and Roof only work from where my character is, so they're for Build.
const BUILD_ONLY := [BuildMode.MOVE, BuildMode.ROOF]
const SWITCH := "Switch to Build"
const ON_A_TABLE := "Switch to Build to put this on a table"
const TO_HANG := "Switch to Build to hang these"
# Icons only need a little room round them, so all the categories fit across.
const ICON_PAD := Vector2(5.0, 6.0)
const BUILD_EDGE := PlainLook.HIGHLIGHT
const PLAN_EDGE := Color("7d7088")

# The one I had open last time.
static var category: String = BUILDINGS

var _shots: Node
var _has: Callable
var _is_build := true
var _box: ChunkyPanel
var _strip := Chunky.row([], 10)
# {is_build: [with words, with only an icon]}, like the tools.
var _sides := {}
var _long_sides := Chunky.row([], 4)
var _short_sides := Chunky.row([], 4)
var _tabs := Chunky.row([], 4)
# {tool: [with words, with only an icon]}. One row or the other shows, whichever fits.
var _tools := {}
var _long_tools := Chunky.row([], 4)
var _short_tools := Chunky.row([], 4)
var _tiles := Chunky.row([], GAP)
var _scroll := ScrollContainer.new()
# Keys for what I'm placing, just above the tray: [] for none.
var hint := []:
	set(value):
		if hint != value:
			hint = value
			_hint.parts = value
			_hint.visible = not value.is_empty()
var _hint := ChunkyButton.new([])


# has says how many of something I have to build with.
func _init(shots: Node, has: Callable) -> void:
	_shots = shots
	_has = has
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for is_short in [false, true]:
		for is_build in [false, true]:
			var icon := {"icon": "hammer" if is_build else "pencil"}
			var side := ChunkyButton.new([icon] if is_short else [icon, {"words": "Build" if is_build else "Plan"}], func():
				set_side(is_build)
				side_changed.emit(is_build))
			side.tooltip_text = "%s (Tab)" % ("Build" if is_build else "Plan")
			if is_short:
				side.pad = ICON_PAD
			_sides.get_or_add(is_build, []).append(side)
			(_short_sides if is_short else _long_sides).add_child(side)
	var flip := ChunkyButton.new([{"key": "Tab"}], func():
		set_side(not _is_build)
		side_changed.emit(_is_build))
	flip.tooltip_text = "Plan or Build"
	_long_sides.add_child(flip)
	_short_sides.visible = false
	for name in names():
		var tab := ChunkyButton.new([{"icon": TAB_ICONS[name]}], open_category.bind(name))
		tab.tooltip_text = name
		tab.pad = ICON_PAD
		_tabs.add_child(tab)
	for is_short in [false, true]:
		var row := _short_tools if is_short else _long_tools
		for tool in TOOLS:
			var parts := [{"icon": TOOL_ICONS[tool]}] if is_short else [{"words": TOOL_WORDS[tool]}]
			if TOOL_KEYS.has(tool):
				parts.append({"key": TOOL_KEYS[tool]})
			var button := ChunkyButton.new(parts, func(): tool_picked.emit(tool))
			button.tooltip_text = TOOL_WORDS[tool]
			if is_short:
				button.pad = ICON_PAD
			_tools.get_or_add(tool, []).append(button)
			row.add_child(button)
		var top_down := ChunkyButton.new([{"key": "V"}] if is_short else [{"words": "Top-down"}, {"key": "V"}], func(): top_down_pressed.emit())
		top_down.tooltip_text = "Look straight down"
		if is_short:
			top_down.pad = ICON_PAD
		row.add_child(top_down)
	_short_tools.visible = false
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part in [_long_sides, _short_sides, _tabs, space, _long_tools, _short_tools]:
		_strip.add_child(part)
	_strip.minimum_size_changed.connect(_fit)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.focus_mode = Control.FOCUS_NONE
	_scroll.add_child(_tiles)
	_box = ChunkyPanel.new([_strip, _scroll], ROOM, GAP)
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_left = Hud.MARGIN
	_box.offset_right = -Hud.MARGIN
	_box.offset_bottom = -Hud.MARGIN
	add_child(_box)
	_hint.visible = false
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	set_side(true)
	open_category(category)


func _process(_delta: float) -> void:
	if _hint.visible:
		_hint.size = _hint.get_combined_minimum_size()
		_hint.position = Vector2(_box.position.x, _box.position.y - _hint.size.y - GAP).round()


static func names() -> Array:
	return [BUILDINGS] + Things.CATEGORIES


static func _whats(name: String) -> Array:
	return Things.PIECES.keys() if name == BUILDINGS else Things.builds_in(name)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit.call_deferred()


# The tools lose their words when the strip won't fit across. Only which row shows changes, so this settles at once.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport_rect().size.x - Hud.MARGIN * 2.0 - ROOM * 2.0
	var shorts := [_short_sides, _short_tools]
	var longs := [_long_sides, _long_tools]
	var others := _strip.get_combined_minimum_size().x
	for part in shorts + longs:
		if part.visible:
			others -= part.get_combined_minimum_size().x
	var is_short: bool = others + longs.reduce(func(sum, part): return sum + part.get_combined_minimum_size().x, 0.0) > room
	for part in longs:
		part.visible = not is_short
	for part in shorts:
		part.visible = is_short
	_scroll.custom_minimum_size.y = _tiles.get_combined_minimum_size().y + ChunkyScroll.BAR


func strip_width() -> float:
	return _strip.get_combined_minimum_size().x


# How much of the bottom of the screen it takes.
func height() -> float:
	return _box.get_combined_minimum_size().y + Hud.MARGIN


func covers(pointer: Vector2) -> bool:
	return visible and _box.get_global_rect().has_point(pointer)


func set_side(is_build: bool) -> void:
	_is_build = is_build
	for side in _sides:
		for button in _sides[side]:
			button.is_main = side == is_build
	for tool in BUILD_ONLY:
		for button in _tools[tool]:
			button.disabled = not is_build
			button.tooltip_text = TOOL_WORDS[tool] if is_build else SWITCH
	_box.line = BUILD_EDGE if is_build else PLAN_EDGE
	for tile in tiles():
		tile.refresh(_has, is_build)


func set_tool(tool: String) -> void:
	for one in _tools:
		for button in _tools[one]:
			button.is_main = one == tool


func open_category(name: String) -> void:
	if name != category:
		_scroll.scroll_horizontal = 0
	category = name
	for i in _tabs.get_child_count():
		_tabs.get_child(i).is_main = names()[i] == name
	for tile in _tiles.get_children():
		_tiles.remove_child(tile)
		tile.queue_free()
	for what in _whats(name):
		var tile := Tile.new(what, BuildShot.of(what, _shots), func(): (piece_picked if name == BUILDINGS else picked).emit(what))
		tile.refresh(_has, _is_build)
		_tiles.add_child(tile)
	_fit()


func tiles() -> Array:
	return _tiles.get_children()


# The one showing.
func tool_button(tool: String) -> ChunkyButton:
	return _tools[tool][1 if _short_tools.visible else 0]


func side_button(is_build: bool) -> ChunkyButton:
	return _sides[is_build][1 if _short_sides.visible else 0]


# What I have may have changed.
func show_counts(has: Callable) -> void:
	_has = has
	for tile in tiles():
		tile.refresh(_has, _is_build)


# One thing to build: its picture, with how many I could make in its corner, its name under it, and under that each thing
# it takes, a little picture and what I have out of what one takes, green with enough and red without. Pointing at it says
# everything it takes.
class Tile:
	extends BaseButton

	const PAD := 5.0
	const WORDS := Brush.WORDS - 2
	# Names wrap onto this many lines, and every tile is that tall, so the row lines up.
	const LINES := 2
	const SHORT := Color("ff8a75")
	const ENOUGH := Color("9be07a")
	const CAN_MAKE := "x%d"
	# More than this shows as this and a plus, so the row never outgrows the card.
	const MOST_SHOWN := 99
	# Between one part and the next on the row under the count.
	const PARTS_GAP := 8.0
	# Between a part's picture and its words.
	const PART_GAP := 2.0

	# Room beside the longest line, as drawn words can come out a little wider than measured.
	const SLACK := 8.0

	# How wide the widest name needs, worked out once.
	static var _names_need := -1.0

	var what: String
	var _shot: Texture2D
	var _make := ""
	var _is_short := false
	# {item, text, is_short} for each thing it takes.
	var _parts: Array = []

	func _init(build: String, shot: Texture2D, on_press: Callable) -> void:
		what = build
		_shot = shot
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for changed in [mouse_entered, mouse_exited]:
			changed.connect(queue_redraw)
		pressed.connect(on_press)

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func kind() -> Dictionary:
		return Things.PIECES[what] if Things.PIECES.has(what) else Things.BUILDS[what]

	# As wide as the picture, or as every name needs on its two lines, so no name is ever cut, or as the widest row of what
	# something takes.
	static func inner_width(each: float) -> float:
		if _names_need < 0.0:
			for name in Things.PIECES.values().map(func(kind): return kind.name) + Things.BUILDS.values().map(func(kind): return kind.name):
				_names_need = maxf(_names_need, _widest(lines_of(name)))
		var parts := 0.0
		for kind in Things.PIECES.values() + Things.BUILDS.values():
			var wide := 0.0
			for item: String in kind.get("cost", {}):
				var part := {"item": item, "text": "%d+/%d" % [MOST_SHOWN, kind.cost[item]]}
				wide += Icons.texture(item).get_size().x * each + PART_GAP + Brush.words_size(part.text, -1.0, WORDS).x + (PARTS_GAP if wide > 0.0 else 0.0)
			parts = maxf(parts, wide)
		return ceilf(maxf(maxf(BuildShot.CELLS.x * each, _names_need + SLACK), parts))

	# A name on one line, or broken at the space that leaves its longer line shortest. They're drawn as they are, never
	# wrapped again, so a name is never on three lines.
	static func lines_of(name: String) -> Array:
		var words := name.split(" ")
		var best := [name]
		for at in range(1, words.size()):
			var two := [" ".join(words.slice(0, at)), " ".join(words.slice(at))]
			if _widest(two) < _widest(best):
				best = two
		return best

	# One line when it fits across, as most do.
	func _lines() -> Array:
		var name: String = kind().name
		if Brush.words_size(name, -1.0, WORDS).x + SLACK <= inner_width(_each()):
			return [name]
		return lines_of(name)

	static func _widest(lines: Array) -> float:
		return lines.reduce(func(most, line): return maxf(most, Brush.words_size(line, -1.0, WORDS).x), 0.0)

	func _each() -> float:
		var screen := Brush.screen_scale()
		return maxf(roundf(Pixels.of(self) * screen * 0.5), 1.0) / screen

	func _fit() -> void:
		if not is_inside_tree():
			return
		var each := _each()
		var line := Brush.words_size("Ag", -1.0, WORDS).y
		custom_minimum_size = Vector2(inner_width(each) + PAD * 2.0, BuildShot.CELLS.y * each + line * LINES + _part_size({"item": "planks", "text": "0/0"}).y + PAD * 3.0).ceil()
		queue_redraw()

	func words_fit() -> bool:
		var lines := _lines()
		return lines.size() <= LINES and _widest(lines) + SLACK <= inner_width(_each())

	func make_text() -> String:
		return _make

	func parts() -> Array:
		return _parts

	# Whether the row of what it takes fits across the card.
	func parts_fit() -> bool:
		return _parts_width() <= inner_width(_each()) + PAD

	func _parts_width() -> float:
		var wide := 0.0
		for part in _parts:
			wide += _part_size(part).x + (PARTS_GAP if wide > 0.0 else 0.0)
		return wide

	# A small picture, half the size of the ones on buttons, then the words.
	func _part_size(part: Dictionary) -> Vector2:
		var icon := _icon_size(part)
		var words := Brush.words_size(part.text, -1.0, WORDS)
		return Vector2(icon.x + PART_GAP + words.x, maxf(icon.y, words.y))

	func _icon_size(part: Dictionary) -> Vector2:
		return Icons.texture(part.item).get_size() * _each()

	func _draw_part(part: Dictionary, corner: Vector2, color: Color) -> void:
		var size := _part_size(part)
		var icon := _icon_size(part)
		draw_texture_rect(Icons.texture(part.item), Rect2(Brush.snapped_on(self, corner + Vector2(0.0, (size.y - icon.y) / 2.0)), icon), false,
			Color(1.0, 1.0, 1.0, 0.5) if disabled else Color.WHITE)
		var words := Brush.words_size(part.text, -1.0, WORDS)
		Brush.write(self, part.text, Vector2(corner.x + icon.x + PART_GAP, corner.y + (size.y - words.y) / 2.0 + Brush.line_up(WORDS)), color, WORDS)

	func refresh(has: Callable, is_build: bool) -> void:
		var cost: Dictionary = kind().cost
		_parts = []
		var most := -1
		for item: String in cost:
			var got: int = has.call(item)
			var shown := "%d+" % MOST_SHOWN if got > MOST_SHOWN else str(got)
			_parts.append({"item": item, "text": "%s/%d" % [shown, cost[item]], "is_short": got < cost[item]})
			most = got / cost[item] if most < 0 else mini(most, got / cost[item])
		_make = "" if cost.is_empty() else CAN_MAKE % most
		_is_short = most == 0
		# Radios and bells go on a table, and strings hang from hooks, from where my character stands. None of them can be a plan.
		var is_hung := Strings.is_kind(what)
		disabled = not is_build and (what in Tops.RIDERS or is_hung)
		tooltip_text = (TO_HANG if is_hung else ON_A_TABLE) if disabled else "%s: %s" % [kind().name, ", ".join(cost.keys().map(func(item): return Things.some(item, cost[item])))]
		queue_redraw()

	func _make_custom_tooltip(for_text: String) -> Object:
		return Brush.tip(for_text)

	func _draw() -> void:
		var brush := Brush.new(self)
		var each := _each()
		var lit := is_hovered() and not disabled
		brush.box(Rect2(Vector2.ZERO, size), ChunkyButton.LIT if lit else PlainLook.FIELD, Brush.LIGHT if lit else PlainLook.FAINT.darkened(0.4))
		var picture := Vector2(BuildShot.CELLS) * each
		var tile := Rect2(Vector2(roundf((size.x - picture.x) / 2.0), PAD), picture)
		draw_texture_rect(_shot, Rect2(Brush.snapped_on(self, tile.position), tile.size), false, ChunkyButton.CANT if disabled else Color.WHITE)
		var below := tile.end.y + PAD
		var color := Chunky.FAINT if disabled else Brush.LIGHT
		var line := Brush.words_size("Ag", -1.0, WORDS).y
		var lines := _lines()
		for i in lines.size():
			_write_middle(lines[i], below + line * i, color)
		# How many, in the picture's top right corner, edged so it reads over the picture.
		if _make != "":
			var wide := Brush.words_size(_make, -1.0, WORDS)
			Brush.write_edged(self, _make, Vector2(size.x - PAD - wide.x - 1.0, PAD + 1.0 + Brush.line_up(WORDS)), Chunky.FAINT if disabled else SHORT if _is_short else Brush.LIGHT, WORDS)
		var x := roundf((size.x - _parts_width()) / 2.0)
		for part in _parts:
			var wide := _part_size(part)
			_draw_part(part, Vector2(x, below + line * LINES), Chunky.FAINT if disabled else SHORT if part.is_short else ENOUGH)
			x += wide.x + PARTS_GAP

	func _write_middle(text: String, top: float, color: Color) -> void:
		var x := roundf((size.x - Brush.words_size(text, -1.0, WORDS).x) / 2.0)
		Brush.write(self, text, Vector2(x, top + Brush.line_up(WORDS)), color, WORDS)
