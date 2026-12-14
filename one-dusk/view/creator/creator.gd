class_name Creator
extends ChunkyPanel

# Everything about me that can be chosen, beside the Stage where it shows. Whoever makes this adds the way on, along
# the bottom.

# How wide the words down the left are, and in chunky pixels when those are big.
const LABEL := 92.0
const LABEL_CELLS := 28.0
const BODY := "Body"
const CLOTHES := "Clothes"
# What each choice is called under the mouse. Skins speak for themselves.
const NAMES := {
	"gender": {"male": "Male", "female": "Female"},
	"hair": {"none": "No hair", "buzz": "Buzz cut", "short": "Short", "curly": "Curly", "ponytail": "Ponytail", "long": "Long", "bun": "Bun"},
	"hair_color": {"black": "Black hair", "dark_brown": "Dark brown hair", "brown": "Brown hair", "red": "Red hair", "blonde": "Blonde hair",
		"grey": "Grey hair", "pink": "Pink hair"},
	"beard": {"none": "No beard", "stubble": "Stubble", "mustache": "Moustache", "full": "Full beard"},
	"hat": {"none": "No hat", "cap": "Cap", "beanie": "Beanie", "bucket": "Bucket hat", "straw": "Straw hat"},
	"top": {"work": "Work shirt", "tee": "T-shirt", "singlet": "Singlet", "flannel": "Flannel", "hivis": "Hi-vis", "hoodie": "Hoodie"},
	"color": {"red": "Red", "orange": "Orange", "yellow": "Yellow", "green": "Green", "blue": "Blue", "purple": "Purple", "pink": "Pink", "white": "White"},
	"pants": {"jeans": "Jeans", "shorts": "Shorts", "cargo": "Cargo pants", "track": "Trackies", "overalls": "Overalls"},
	"pants_color": {"navy": "Navy pants", "blue": "Blue pants", "khaki": "Khaki pants", "olive": "Olive pants", "brown": "Brown pants", "charcoal": "Charcoal pants"},
}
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

# As in Looks, without the name.
var look: Dictionary

var _figure: Figure
# {field: {choice: its button}}.
var _buttons := {}
var _pages := {}
var _labels: Array[Control] = []
var _tabs := {}
# As big as the biggest page, so nothing jumps about between them.
var _holder := MarginContainer.new()
var _has_picked_hair := false
var _has_picked_beard := false
# Each is {picture, part, page, always, shown}: what it always has on, and what it had on when it was last drawn.
var _shots: Array[Dictionary] = []


# figure is who it shows on, starts_as a whole look and is_new whether nobody has picked any of it yet. ends go along the
# bottom.
func _init(figure: Figure, name_field: LineEdit, starts_as: Dictionary, is_new: bool, ends: Control) -> void:
	_figure = figure
	_has_picked_hair = not is_new
	_has_picked_beard = not is_new
	look = starts_as.duplicate()
	look.erase("name")
	_pages = {
		BODY: Chunky.stack([
			_row("Skin", _pick("skin", func(skin): return _swatch(PlainLook.SKINS[skin]))),
			_row("Hair", _pick_shots("hair", "head", {"hat": "none"})),
			_row("", _pick("hair_color", func(color): return _swatch(PlainLook.HAIR[color]))),
			_row("Beard", _pick_shots("beard", "head", {"hat": "none"})),
		], 8),
		CLOTHES: Chunky.stack([
			_row("Hat", _pick_shots("hat", "head", {})),
			_row("Shirt", _pick_shots("top", "top", {"pants": "jeans"})),
			_row("", _pick("color", func(color): return _swatch(PlainLook.PEOPLE[color]))),
			_row("Pants", _pick_shots("pants", "pants", {})),
			_row("", _pick("pants_color", func(color): return _swatch(PlainLook.PANTS[color]))),
		], 8),
	}
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for page in _pages.values():
		_holder.add_child(page)
	var tabs := ButtonGroup.new()
	for page in _pages:
		_tabs[page] = PickButton.new(drawn(FACE) if page == BODY else Faces.shirt("white"), "", tabs, page)
		_tabs[page].pressed.connect(show_page.bind(page))
	var dice := ChunkyButton.new([{"picture": drawn(DICE)}, words("Surprise me")], surprise)
	var name_box := Chunky.field(name_field, 0.0, Brush.AS_ICONS)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	super([Chunky.stack([
		_row("Name", name_box),
		_row("", _pick("gender", func(gender): return drawn(MALE if gender == "male" else FEMALE), true)),
		_row("", Chunky.row(_tabs.values() + [dice], 5)),
		_holder,
		ends,
	], 12)], 16.0)
	show_page(BODY)
	show_look()


func _ready() -> void:
	get_window().size_changed.connect(_fit_pages)
	_fit_pages()


# Words as big as the pictures, for a button on here.
static func words(text: String) -> Dictionary:
	return {"words": text, "size": Brush.AS_ICONS}


# Once the buttons have had their turn.
func _fit_pages() -> void:
	for room in _labels:
		room.custom_minimum_size.x = maxf(LABEL, LABEL_CELLS * Pixels.of(self))
	await get_tree().process_frame
	_holder.custom_minimum_size = Vector2.ZERO
	for page in _pages.values():
		_holder.custom_minimum_size = _holder.custom_minimum_size.max(page.get_combined_minimum_size())


func show_page(wanted: String) -> void:
	for page in _pages:
		_pages[page].visible = page == wanted
		_tabs[page].set_pressed_no_signal(page == wanted)
		_tabs[page].queue_redraw()
	_draw_shots()


func show_look() -> void:
	_figure.wear(look)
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


func _choose(field: String, choice: String) -> void:
	look[field] = choice
	match field:
		"hair":
			_has_picked_hair = true
		"beard":
			_has_picked_beard = true
		"gender":
			if not _has_picked_hair:
				look.hair = Looks.FIRST_HAIR[choice]
			if not _has_picked_beard:
				look.beard = "none"
	show_look()


# Everything but the gender.
func surprise() -> void:
	_has_picked_hair = true
	_has_picked_beard = true
	look = Looks.surprise(look.gender)
	show_look()


func _row(text: String, choices: Control) -> Control:
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.append(room)
	room.add_child(Chunky.label(text, Brush.AS_ICONS, Chunky.FAINT))
	return Chunky.row([room, choices], 0)


func _pick(field: String, shows: Callable, has_words := false) -> Control:
	var group := ButtonGroup.new()
	_buttons[field] = {}
	# In the order they look best in, which isn't the order Looks needs.
	var names: Dictionary = NAMES.get(field, {})
	for choice in PlainLook.SKINS if field == "skin" else names:
		var called: String = names.get(choice, "")
		var button := PickButton.new(shows.call(choice), "" if has_words else called, group, called if has_words else "")
		button.pressed.connect(_choose.bind(field, choice))
		_buttons[field][choice] = button
	return Chunky.row(_buttons[field].values(), 5)


# Each one is me with that on.
func _pick_shots(field: String, part: String, always: Dictionary) -> Control:
	return _pick(field, func(choice):
		var shot := LookShot.new(part)
		_shots.append({"picture": shot, "part": part, "page": BODY if field in ["hair", "beard"] else CLOTHES, "always": always.merged({field: choice}, true), "shown": {}})
		add_child(shot)
		return shot.get_texture())


static func _swatch(color: Color) -> Texture2D:
	var out := Image.create_empty(9, 7, false, Image.FORMAT_RGBA8)
	out.fill(color)
	out.fill_rect(Rect2i(0, 5, 9, 2), color.darkened(0.18))
	return ImageTexture.create_from_image(out)


static func drawn(text: String, is_mirrored := false) -> Texture2D:
	var lines := text.strip_edges().split("\n")
	var out := Image.create_empty(lines[0].length(), lines.size(), false, Image.FORMAT_RGBA8)
	for y in lines.size():
		for x in lines[y].length():
			if lines[y][x] == "W":
				out.set_pixel(x, y, PlainLook.CREAM)
	if is_mirrored:
		out.flip_x()
	return ImageTexture.create_from_image(out)
