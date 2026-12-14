class_name Creator
extends Control

# MOCKUP of the character screen. Every choice on it works, but nothing's saved, and Start and Back do nothing yet.

const MARGIN := 26.0
const LABEL := 92.0
const NAMES := {
	"male": "Male", "female": "Female", "none": "None", "buzz": "Buzz cut", "short": "Short", "curly": "Curly", "ponytail": "Ponytail",
	"long": "Long", "bun": "Bun", "stubble": "Stubble", "mustache": "Moustache", "full": "Full beard", "cap": "Cap", "beanie": "Beanie",
	"bucket": "Bucket hat", "straw": "Straw hat",
	"work": "Work shirt", "tee": "T-shirt", "singlet": "Singlet", "flannel": "Flannel", "hivis": "Hi-vis", "hoodie": "Hoodie",
	"jeans": "Jeans", "shorts": "Shorts", "cargo": "Cargo pants", "track": "Trackies", "overalls": "Overalls",
}
# The hair each starts with, until I pick some.
const FIRST_HAIR := {"male": "short", "female": "ponytail"}
const MALE := """
......WWWWW
........WWW
.......WWWW
..WWWWWW.WW
.WW..WWW..W
WW....WW...
WW....WW...
WW....WW...
.WW..WW....
..WWWW....."""
const FEMALE := """
..WWWWW..
.WW...WW.
.WW...WW.
.WW...WW.
.WW...WW.
..WWWWW..
...WWW...
.WWWWWWW.
...WWW...
...WWW..."""
const FACE := """
..WWWWW..
.WWWWWWW.
.W.....W.
.W.W.W.W.
.W.....W.
.W.WWW.W.
..W...W..
...WWW...
.WWWWWWW.
WWWWWWWWW"""
const ARROW := """
....WW.
...WWW.
..WWWW.
.WWWWW.
..WWWW.
...WWW.
....WW."""
const DICE := """
WWWWWWWWW
W.......W
W.W...W.W
W.......W
W...W...W
W.......W
W.W...W.W
W.......W
WWWWWWWWW"""
const GLASS := """
..WWWW...
.W....W..
W......W.
W......W.
W......W.
.W....W..
..WWWWWW.
.......WW
........W"""

var look := {"gender": "female", "skin": 1, "hair": "ponytail", "hair_color": 3, "beard": "none", "hat": "none", "top": "work", "shirt": "green", "pants": "jeans", "pants_color": 0}

var _stage := Stage.new()
var _name := LineEdit.new()
var _name_room := Control.new()
# {field: {choice: its button}}.
var _buttons := {}
var _pages := {}
var _tabs := {}
# As big as the biggest page, so nothing jumps about between them.
var _holder := MarginContainer.new()
var _has_picked_hair := false
# Each is {picture, part, page, always, shown}: what it always has on, and what it had on when it was last drawn.
var _shots: Array[Dictionary] = []


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = PlainLook.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Brush.pixel_font = PixelFont.make()
	add_child(_stage)
	_name.placeholder_text = "Your name"
	_name.max_length = Looks.NAME_LETTERS
	_name.add_theme_font_override("font", Brush.pixel_font)
	for state in ["normal", "focus", "read_only"]:
		_name.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_name_room.add_child(_name)
	_name_room.resized.connect(_fit_name)
	var name_box := ChunkyPanel.new([_name_room], 8.0)
	name_box.fill = PlainLook.FIELD
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.focus_entered.connect(func(): name_box.line = Strip.HIGHLIGHT)
	_name.focus_exited.connect(func(): name_box.line = Brush.LIGHT)
	var ends := [
		ChunkyButton.new([{"icon": "flame"}, {"words": "Start"}], Callable(), true),
		ChunkyButton.new([{"picture": _drawn(DICE)}, {"words": "Surprise me"}], surprise),
		ChunkyButton.new([{"words": "Back"}]),
	]
	_pages = {
		"Body": Chunky.stack([
			_row("Skin", _pick("skin", func(i): return _swatch(Figure.SKINS[i]))),
			_row("Hair", _pick_shots("hair", "head", {"hat": "none"})),
			_row("", _pick("hair_color", func(i): return _swatch(Figure.HAIR_COLORS[i]))),
			_row("Beard", _pick_shots("beard", "head", {"hat": "none"})),
		], 8),
		"Clothes": Chunky.stack([
			_row("Hat", _pick_shots("hat", "head", {})),
			_row("Shirt", _pick_shots("top", "top", {"pants": "jeans"})),
			_row("", _pick("shirt", func(color): return _swatch(PlainLook.PEOPLE[color]))),
			_row("Pants", _pick_shots("pants", "pants", {})),
			_row("", _pick("pants_color", func(i): return _swatch(Figure.PANTS_COLORS[i]))),
		], 8),
	}
	for page in _pages.values():
		_holder.add_child(page)
	var tabs := ButtonGroup.new()
	var tab_buttons := []
	for page in _pages:
		var tab := PickButton.new(_drawn(FACE) if page == "Body" else Faces.shirt("white"), "", tabs, page)
		tab.pressed.connect(show_page.bind(page))
		_tabs[page] = tab
		tab_buttons.append(tab)
	var rows := [
		_row("Name", name_box),
		_row("", _pick("gender", func(gender): return _drawn(MALE if gender == "male" else FEMALE), true)),
		_row("", Chunky.row(tab_buttons, 5)),
		_holder,
		_row("", Chunky.row(ends)),
	]
	var panel := ChunkyPanel.new([Chunky.stack(rows, 14)], 16.0)
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_right = -MARGIN
	panel.offset_left = -MARGIN
	add_child(panel)
	add_child(_turn_buttons())
	show_page("Body")
	show_look()


func _ready() -> void:
	get_window().size_changed.connect(_fit_words)
	_fit_words()


func _exit_tree() -> void:
	Brush.pixel_font = null


func _fit_words() -> void:
	Brush.new(self)
	for one in find_children("*", "PixelLabel", true, false):
		one.fit()
	_name_room.custom_minimum_size.y = Brush.words_size("A").y
	_fit_name()
	await get_tree().process_frame
	_holder.custom_minimum_size = Vector2.ZERO
	for page in _pages.values():
		_holder.custom_minimum_size = _holder.custom_minimum_size.max(page.get_combined_minimum_size())
	await get_tree().process_frame
	_fit_name()


# It's laid out in screen pixels, so what's typed lands on whole ones like every other word.
func _fit_name() -> void:
	var screen := get_window().size.y / get_viewport_rect().size.y
	_name.add_theme_font_size_override("font_size", Brush.pixel_size())
	_name.scale = Vector2.ONE / screen
	_name.size = (_name_room.size * screen).round()
	# The font leaves more room over its letters than under them.
	_name.position = Brush.snapped_on(_name_room, Vector2(0.0, -Pixels.of(self)))


func show_page(wanted: String) -> void:
	for page in _pages:
		_pages[page].visible = page == wanted
		_tabs[page].set_pressed_no_signal(page == wanted)
		_tabs[page].queue_redraw()
	_draw_shots()


func show_look() -> void:
	_stage.figure.wear(look)
	for field in _buttons:
		for choice in _buttons[field]:
			_buttons[field][choice].set_pressed_no_signal(choice == look[field])
			_buttons[field][choice].queue_redraw()
	_draw_shots()


# Only the ones on the page that's open, and only if they'd look different from last time.
func _draw_shots() -> void:
	for shot in _shots:
		if not _pages[shot.page].visible:
			continue
		var mine := {"gender": look.gender}
		for field in LookShot.VIEWS[shot.part].needs:
			mine[field] = shot.always.get(field, look[field])
		if mine != shot.shown:
			shot.shown = mine
			shot.picture.show_look(look.merged(mine, true))


func _choose(field: String, choice: Variant) -> void:
	look[field] = choice
	if field == "hair":
		_has_picked_hair = true
	elif field == "gender" and not _has_picked_hair:
		look.hair = FIRST_HAIR[choice]
	show_look()


# Everything but the gender.
func surprise() -> void:
	_has_picked_hair = true
	for field in Figure.CHOICES:
		if field != "gender":
			look[field] = Figure.CHOICES[field].pick_random()
	if randf() < 0.5:
		look.hat = "none"
	if look.gender == "female":
		look.beard = "none"
	show_look()


func _turn_buttons() -> Control:
	var buttons := []
	for way in [-1.0, 1.0]:
		var button := ChunkyButton.new([{"picture": _drawn(ARROW, way > 0.0)}])
		button.tooltip_text = "Turn around. You can drag them too"
		button.button_down.connect(func(): _stage.turning = way)
		button.button_up.connect(func(): _stage.turning = 0.0)
		buttons.append(button)
	var closer := ChunkyButton.new([{"picture": _drawn(GLASS)}], func(): _stage.is_close = not _stage.is_close)
	closer.tooltip_text = "Closer, or all of them"
	buttons.insert(1, closer)
	var out := Chunky.row(buttons, 10)
	out.anchor_left = Stage.ACROSS
	out.anchor_right = Stage.ACROSS
	out.anchor_top = 1.0
	out.anchor_bottom = 1.0
	out.grow_horizontal = Control.GROW_DIRECTION_BOTH
	out.grow_vertical = Control.GROW_DIRECTION_BEGIN
	out.offset_bottom = -18.0
	out.offset_top = -18.0
	return out


func _row(words: String, choices: Control) -> Control:
	var label := PixelLabel.new(words, Chunky.FAINT)
	var room := MarginContainer.new()
	room.custom_minimum_size.x = LABEL
	room.add_child(label)
	return Chunky.row([room, choices], 0)


func _pick(field: String, shows: Callable, has_words := false) -> Control:
	var group := ButtonGroup.new()
	_buttons[field] = {}
	for choice in Figure.CHOICES[field]:
		var tip: String = NAMES.get(choice, "") if choice is String else ""
		var button := PickButton.new(shows.call(choice), "" if has_words else tip, group, tip if has_words else "")
		button.pressed.connect(func():
			_choose(field, choice))
		_buttons[field][choice] = button
	return Chunky.row(_buttons[field].values(), 5)


# Each one is me with that on.
func _pick_shots(field: String, part: String, always: Dictionary) -> Control:
	return _pick(field, func(choice):
		var shot := LookShot.new(part)
		_shots.append({"picture": shot, "part": part, "page": "Body" if field in ["hair", "beard"] else "Clothes", "always": always.merged({field: choice}, true), "shown": {}})
		add_child(shot)
		return shot.get_texture())


static func _swatch(color: Color) -> Texture2D:
	var out := Image.create_empty(11, 9, false, Image.FORMAT_RGBA8)
	out.fill(color)
	out.fill_rect(Rect2i(0, 7, 11, 2), color.darkened(0.18))
	return ImageTexture.create_from_image(out)


static func _drawn(text: String, is_mirrored := false) -> Texture2D:
	var lines := text.strip_edges().split("\n")
	var out := Image.create_empty(lines[0].length(), lines.size(), false, Image.FORMAT_RGBA8)
	for y in lines.size():
		for x in lines[y].length():
			if lines[y][x] == "W":
				out.set_pixel(x, y, PlainLook.CREAM)
	if is_mirrored:
		out.flip_x()
	return ImageTexture.create_from_image(out)
