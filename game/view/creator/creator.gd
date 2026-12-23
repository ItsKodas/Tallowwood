class_name Creator
extends ChunkyPanel

# Everything about me that can be chosen, beside the Stage where it shows. Whoever makes this adds the way on, along
# the bottom.

# How wide the words down the left are, and in chunky pixels when those are big.
const LABEL := 92.0
const LABEL_CELLS := 28.0
const BODY := "Body"
const FACE_PAGE := "Face"
# The tab's word for the clothes page: they're the outfit worn the first time at each save.
const CLOTHES := "Outfit"
const OUTFIT_LINE := "What you wear the first time you visit a save. Each save keeps its own after that."
# Which page each choice is on. Male and Female, and the name, are above the pages.
const PAGE_OF := {
	"skin": BODY, "build": BODY, "height": BODY, "hair": BODY, "hair_color": BODY,
	"eyes": FACE_PAGE, "nose": FACE_PAGE, "mouth": FACE_PAGE, "beard": FACE_PAGE,
	"glasses": FACE_PAGE, "hat": CLOTHES, "top": CLOTHES, "color": CLOTHES, "pants": CLOTHES, "pants_color": CLOTHES,
	"shoes": CLOTHES, "shoe_color": CLOTHES,
}
# Picture rows longer than this go onto two lines.
const PER_LINE := 6
# Narrow pictures that fit more to a line.
const LONGER_LINES := {"pants": 10}
# What each choice is called under the mouse. Skins speak for themselves.
const NAMES := {
	"gender": {"male": "Male", "female": "Female"},
	"build": {"regular": "Medium build", "larger": "Larger build"},
	"height": {"short": "Short", "middle": "Medium height", "tall": "Tall"},
	"hair": {"none": "No hair", "buzz": "Buzz cut", "thinning": "Thinning", "short": "Short", "short_curly": "Short curly", "curly": "Curly",
		"mullet": "Mullet", "bob": "Bob", "shoulder": "Shoulder length", "long": "Long", "wavy": "Long wavy", "ponytail": "Ponytail",
		"pigtails": "Pigtails", "plait": "Plait", "bun": "Bun"},
	"hair_color": {"black": "Black hair", "dark_brown": "Dark brown hair", "brown": "Brown hair", "red": "Red hair", "blonde": "Blonde hair",
		"grey": "Grey hair", "white": "White hair", "pink": "Pink hair"},
	"eyes": {"plain": "Almond eyes", "round": "Round eyes", "hooded": "Hooded eyes"},
	"nose": {"plain": "Straight nose", "broad": "Broad nose", "long": "Long nose"},
	"mouth": {"plain": "Medium lips", "full": "Full lips", "thin": "Thin lips"},
	"beard": {"none": "No beard", "stubble": "Stubble", "mustache": "Moustache", "full": "Full beard"},
	"hat": {"none": "No hat", "cap": "Cap", "beanie": "Beanie", "bucket": "Bucket hat", "straw": "Straw hat", "widebrim": "Wide-brim hat"},
	"glasses": {"none": "No glasses", "plain": "Glasses", "sunnies": "Sunnies"},
	"top": {"work": "Work shirt", "longsleeve": "Long-sleeve work shirt", "button": "Button shirt", "polo": "Polo", "tee": "T-shirt",
		"singlet": "Singlet", "flannel": "Flannel", "cardigan": "Cardigan", "hoodie": "Hoodie", "hivis": "Hi-vis", "hivis_polo": "Hi-vis polo"},
	"color": {"red": "Red", "orange": "Orange", "yellow": "Yellow", "green": "Green", "blue": "Blue", "purple": "Purple", "pink": "Pink", "white": "White"},
	"pants": {"jeans": "Jeans", "chinos": "Chinos", "cargo": "Cargo pants", "track": "Trackies", "overalls": "Overalls", "shorts": "Shorts",
		"stubbies": "Stubbies", "boardies": "Boardies", "skirt": "Skirt", "long_skirt": "Long skirt"},
	"pants_color": {"navy": "Navy pants", "blue": "Blue pants", "khaki": "Khaki pants", "olive": "Olive pants", "brown": "Brown pants", "charcoal": "Charcoal pants"},
	"shoes": {"boots": "Work boots", "sneakers": "Sneakers", "thongs": "Thongs"},
	"shoe_color": {"tan": "Tan shoes", "brown": "Brown shoes", "black": "Black shoes", "white": "White shoes", "red": "Red shoes",
		"blue": "Blue shoes"},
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
# The Body tab: someone with their arms out.
const ARMS_OUT := """
...WWW...
W..WWW..W
.W..W..W.
..WWWWW..
...WWW...
...WWW...
...W.W...
...W.W...
..WW.WW.."""
# A medium build and a larger one, then three heights, standing on the same ground.
const BUILT := {
	"regular": """
..WWW..
..WWW..
.WWWWW.
W.WWW.W
W.WWW.W
..WWW..
..W.W..
..W.W..
..W.W..""",
	"larger": """
...WWW...
...WWW...
.WWWWWWW.
WW.WWW.WW
WW.WWW.WW
..WWWWW..
..WW.WW..
..WW.WW..
..WW.WW..""",
}
const TALL := {
	"short": """
.......
.......
..WWW..
..WWW..
.WWWWW.
W.WWW.W
W.WWW.W
..WWW..
..W.W..
..W.W..""",
	"middle": """
.......
..WWW..
..WWW..
.WWWWW.
W.WWW.W
W.WWW.W
..WWW..
..W.W..
..W.W..
..W.W..""",
	"tall": """
..WWW..
..WWW..
.WWWWW.
W.WWW.W
W.WWW.W
..WWW..
..WWW..
..W.W..
..W.W..
..W.W..""",
}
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
# Wraps to the width of the rest of its page, so it never makes the creator wider.
var _outfit_line := Chunky.paragraph(OUTFIT_LINE, 1.0, Brush.WORDS - 3, Chunky.FAINT)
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
	# Anyone from before the newer choices starts on the first of each.
	look = Looks.clean(starts_as)
	look.erase("name")
	var face := {"hat": "none"}
	_pages = {
		BODY: Chunky.stack([
			_row("Skin", _pick("skin", func(skin): return _swatch(PlainLook.SKINS[skin]))),
			_row("Build", _pick("build", func(build): return drawn(BUILT[build]))),
			_row("Height", _pick("height", func(tall): return drawn(TALL[tall]))),
			_row("Hair", _pick_shots("hair", "head", {"hat": "none"})),
			_row("", _pick("hair_color", func(color): return _swatch(PlainLook.HAIR[color]))),
		], 8),
		FACE_PAGE: Chunky.stack([
			_row("Eyes", _pick_shots("eyes", "face", face.merged({"glasses": "none"}))),
			_row("Nose", _pick_shots("nose", "face", face)),
			_row("Mouth", _pick_shots("mouth", "face", face)),
			_row("Beard", _pick_shots("beard", "face", face)),
			_row("Glasses", _pick_shots("glasses", "face", face)),
		], 8),
		CLOTHES: Chunky.stack([
			_outfit_line,
			_row("Hat", _pick_shots("hat", "head", {})),
			_row("Shirt", _pick_shots("top", "top", {"pants": "jeans"})),
			_row("", _pick("color", func(color): return _swatch(PlainLook.PEOPLE[color]))),
			_row("Pants", _pick_shots("pants", "legs", {})),
			_row("", _pick("pants_color", func(color): return _swatch(PlainLook.PANTS[color]))),
			_row("Shoes", Chunky.row([_pick_shots("shoes", "feet", {}), _pick("shoe_color", func(color): return _swatch(PlainLook.SHOES[color]))], 10)),
		], 2),
	}
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for page in _pages.values():
		_holder.add_child(page)
	var tabs := ButtonGroup.new()
	for page in _pages:
		var icon: Texture2D = {BODY: drawn(ARMS_OUT), FACE_PAGE: drawn(FACE)}.get(page, Faces.shirt("white"))
		_tabs[page] = PickButton.new(icon, "", tabs, page)
		_tabs[page].pressed.connect(show_page.bind(page))
	# Only the dice, with its words under the mouse, so three pages' tabs fit beside it.
	var dice := ChunkyButton.new([{"picture": drawn(DICE)}], surprise)
	dice.tooltip_text = "Surprise me"
	var name_box := Chunky.field(name_field, 0.0, Brush.AS_ICONS)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	super([Chunky.stack([
		_row("Name", _filling(Chunky.row([name_box, _pick("gender", func(gender): return drawn(MALE if gender == "male" else FEMALE), true)], 10))),
		_row("", Chunky.row(_tabs.values() + [dice], 5)),
		_holder,
		ends,
	], 8)], 12.0)
	show_page(BODY)
	show_look()


func _ready() -> void:
	get_window().size_changed.connect(_fit_pages)
	_fit_pages()


# Whether anything is typed that someone can see.
static func has_name(field: LineEdit) -> bool:
	return Looks.tidy(field.text, Looks.NAME_LETTERS) != ""


# Words as big as the pictures, for a button on here.
static func words(text: String) -> Dictionary:
	return {"words": text, "size": Brush.AS_ICONS}


# Once the buttons have had their turn. Not once I've been taken away, which can be in the same frame the window changes.
func _fit_pages() -> void:
	if not is_inside_tree():
		return
	for room in _labels:
		room.custom_minimum_size.x = maxf(LABEL, LABEL_CELLS * Pixels.of(self))
	# Forgotten if I'm freed first.
	if not get_tree().process_frame.is_connected(_fit_holder):
		get_tree().process_frame.connect(_fit_holder, CONNECT_ONE_SHOT)


func _fit_holder() -> void:
	if not is_inside_tree():
		return
	_outfit_line.visible = false
	_outfit_line.wraps_at = _pages[CLOTHES].get_combined_minimum_size().x
	_outfit_line.visible = true
	_outfit_line.fit()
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


# Across the whole width, so the name box beside Male and Female gets what's left over.
static func _filling(control: Control) -> Control:
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return control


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
	var buttons: Array = _buttons[field].values()
	var per: int = LONGER_LINES.get(field, PER_LINE)
	if buttons.size() <= per or field in ["skin", "hair_color", "color", "pants_color", "shoe_color"]:
		return Chunky.row(buttons, 5)
	var lines := []
	for from in range(0, buttons.size(), per):
		lines.append(Chunky.row(buttons.slice(from, from + per), 5))
	return Chunky.stack(lines, 5)


# Each one is me with that on.
func _pick_shots(field: String, part: String, always: Dictionary) -> Control:
	return _pick(field, func(choice):
		var shot := LookShot.new(part)
		_shots.append({"picture": shot, "part": part, "page": PAGE_OF[field], "always": always.merged({field: choice}, true), "shown": {}})
		add_child(shot)
		return shot.get_texture())


# Flat, so the outfit's three rows of them leave room for everything else.
static func _swatch(color: Color) -> Texture2D:
	var out := Image.create_empty(9, PickButton.SWATCH, false, Image.FORMAT_RGBA8)
	out.fill(color)
	out.fill_rect(Rect2i(0, PickButton.SWATCH - 1, 9, 1), color.darkened(0.18))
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
