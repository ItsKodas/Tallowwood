class_name SignTab
extends VBoxContainer

# Y's Sign tab: what the road sign shows, and where the whole stop is opened and closed. The name is the place's own,
# renamed where it always is; REST AREA shows by itself whenever there's a free seat at a good spot. Between them is what the
# sign promotes (Promotion), a tile each: its name, whether it's lit or why it's dim, and who put it up. With no sign up, what
# goes on the next one can still be picked, and nothing shows as lit.

const LETTERS := "Lettering"
const NO_SEAT := "No free seat at a good spot"
const REST := "REST AREA"
const SAYS := "On the road sign"
const NO_SIGN := "No road sign up. Build one by the highway to bring drivers in."
const TO_CLOSE := "OPEN at the top right is for the whole stop. Click it to close every shop."
const PROMOTE := "+ Promote"
const TAKE_OFF := "Take %s off the sign"
const NOTHING_ON := "Nothing on it yet. Pick up to three things to bring drivers in."
const NOTHING_SOLD := "Nothing's for sale yet."
const WHAT_FOR := "Lit ones bring drivers in. Dim ones don't."
const LIT := "Lit"
const NOT_UP := "no road sign up"
# Round what's on a tile, and between its icon, words and x.
const TILE_ROOM := 8.0
const TILE_GAP := 8
# A name goes onto a second line past the room there is, and never sooner than this.
const NAME_WIDE := 300.0
const TO_OPEN := "The whole stop is closed. Click CLOSED at the top right to open it."

var says_words := Chunky.paragraph("", TillCard.WIDTH, TillCard.WORDS, Chunky.FAINT)
# The sign's top line: the place's name, or with none OPEN or CLOSED, as the sign itself has it (Builds.sign_rows).
var name_words := Chunky.label("", Brush.WORDS + 2)
var rest_words := Chunky.label("")
# {style: ChunkyButton}, how the name's painted, each in its own letters.
var letter_buttons := {}
var letter_words := Chunky.label(LETTERS)
var open_words := Chunky.paragraph("", TillCard.WIDTH, TillCard.WORDS, Chunky.FAINT)
# {item: ChunkyPanel}, a tile for each promoted thing, and {item: TillCard.Off}, the x on each.
var tiles := {}
var offs := {}
var promote_button := ChunkyButton.new([{"words": PROMOTE}], _open_grid)
# What there is to promote, while it's open.
var grid: PickGrid = null
# What being lit does, or that there's nothing on the sign, or nothing to put on it.
var about_words := Chunky.label("", TillCard.WORDS, Chunky.FAINT)

var _tiles := Chunky.stack([], 4)
var _picking := Chunky.stack([], 6)
# What the tiles were drawn from. A sale refreshes this tab, and stock can go lit and dim every second: neither may take away an
# x I'm pressing, so what's on a tile changes in place.
var _drawn := []
# {item: {icon: ChunkyLine, name: PixelLabel, why: PixelLabel}}, what changes on each tile.
var _on_tiles := {}


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The place's name is at the top of the screen too, so this says why it's here.
	add_child(says_words)
	add_child(name_words)
	for style: String in SignLettering.STYLES:
		letter_buttons[style] = ChunkyButton.new([], func() -> void: Session.ask("sign_letters", {"style": style}))
	add_child(letter_words)
	var rows: Array = letter_buttons.values()
	add_child(Chunky.stack([Chunky.row(rows.slice(0, 3), 6), Chunky.row(rows.slice(3), 6)], 6))
	promote_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for part: Control in [_tiles, about_words, promote_button, _picking]:
		add_child(part)
	add_child(rest_words)
	add_child(open_words)
	refresh()


func refresh() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	var has_sign := Promotion.sign_id(state) != 0
	says_words.text = SAYS if has_sign else NO_SIGN
	name_words.text = Builds.sign_rows(state)[0].text
	name_words.color = Brush.LIGHT if has_sign else Chunky.FAINT
	_light_letters(SignLettering.of(state))
	var has_rest: bool = state.get("rest_open", false)
	rest_words.text = REST if has_rest else NO_SEAT
	rest_words.color = Brush.LIGHT if has_rest and has_sign else Chunky.FAINT
	open_words.text = TO_OPEN if state.get("is_closed", false) else TO_CLOSE
	var now := [state.get("promotes", []), state.get("promoted_by", {})]
	if now != _drawn:
		_drawn = now.duplicate(true)
		_draw_tiles(state)
	for item: String in _on_tiles:
		_light(state, item, has_sign)
	_say_about()


# The one it's in now is lit.
func _light_letters(now: String) -> void:
	for style: String in letter_buttons:
		var button: ChunkyButton = letter_buttons[style]
		if button.parts.is_empty() or button.is_main != (style == now):
			button.is_main = style == now
			button.parts = [{"picture": _letters_in(style, button.is_main)}]


# The style's name in its own letters. Sunset keeps its colors, unless the button's lit, as they'd be lost on that.
static func _letters_in(style: String, is_lit: bool) -> Texture2D:
	return Blocks.keep("letters %s %s" % [style, is_lit], func() -> Texture2D:
		var is_sunset := style == "sunset" and not is_lit
		return ImageTexture.create_from_image(SignPainter.picture([SignLettering.STYLES[style]], style, style, null if is_sunset else Brush.DARK if is_lit else Brush.LIGHT)))


func _draw_tiles(state: Dictionary) -> void:
	ShopPicker._empty(_tiles)
	tiles = {}
	offs = {}
	_on_tiles = {}
	var promotes: Array = state.get("promotes", [])
	for item: String in promotes:
		_tiles.add_child(_tile(state, item))
	_tiles.visible = not promotes.is_empty()
	promote_button.visible = promotes.size() < Promotion.MOST
	if not promote_button.visible:
		_close_grid()
	elif grid != null:
		grid.light(promotes)


# One thing on the sign.
func _tile(state: Dictionary, item: String) -> ChunkyPanel:
	var off := TillCard.Off.new([{"words": "x", "size": TillCard.WORDS}], func(): Session.ask("promote", {"what": item, "is_on": false}))
	off.pad = TillCard.X_PAD
	off.tooltip_text = TAKE_OFF % Things.ITEMS[item].name
	var icon := ChunkyLine.new([])
	# In full, as the sign shortens a pastry's name.
	var called := Chunky.paragraph(Things.ITEMS[item].name, NAME_WIDE)
	var why := Chunky.label("", TillCard.WORDS)
	_on_tiles[item] = {"icon": icon, "name": called, "why": why}
	var lines: Array = [called, why]
	var by: String = state.get("promoted_by", {}).get(item, "")
	if by != "":
		lines.append(Chunky.label(Promotion.UP_BY % by, TillCard.WORDS, Chunky.FAINT))
	var words := Chunky.stack(lines, 3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [icon, words, off]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tile := ChunkyPanel.new([Chunky.row([icon, words, off], TILE_GAP)], TILE_ROOM)
	tile.line = TillCard.EDGE
	# The list behind it still scrolls.
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tiles[item] = tile
	offs[item] = off
	return tile


# A tile as it is on the sign now. Its name's bright while it's lit there. Dim, it's faint, and says why once the host has worked
# it out. It says so when it's lit too, so nothing under it moves.
func _light(state: Dictionary, item: String, has_sign: bool) -> void:
	var on: Dictionary = _on_tiles[item]
	var is_lit: bool = has_sign and item in state.get("promo_lit", Promotion.NOTHING_LIT).things
	var why := Promotion.dim_words(state, item) if has_sign else NOT_UP
	on.icon.parts = [{"icon": item} if is_lit else {"picture": Icons.faded(item)}]
	on.name.color = Brush.LIGHT if is_lit else Chunky.FAINT
	on.why.text = LIT if is_lit else Promotion.DIM % why if why != "" else ""
	on.why.color = Chunky.FAINT if is_lit else News.COLORS[News.WARNING]


# The button opens what there is to pick from, and closes it again.
func _open_grid() -> void:
	if grid != null:
		_close_grid()
	else:
		grid = PickGrid.new(Promotion.promotable(Session.state), Session.state.get("promotes", []), _pick)
		grid.looks = func() -> Array: return Promotion.promotable(Session.state)
		grid.child_entered_tree.connect(func(_part): _say_about.call_deferred())
		_picking.add_child(grid)
		grid.scroll_to()
	promote_button.is_main = grid != null
	_say_about()


func _close_grid() -> void:
	ShopPicker._empty(_picking)
	grid = null
	promote_button.is_main = false


# Up on the sign, or off it if it's up already, as everything else that lights when it's picked.
func _pick(item: String) -> void:
	Session.ask("promote", {"what": item, "is_on": not item in Session.state.get("promotes", [])})


# With no sign, its own words are all there is to say.
func _say_about() -> void:
	var is_empty: bool = Session.state.get("promotes", []).is_empty()
	about_words.text = NOTHING_SOLD if grid != null and grid.picks.is_empty() \
		else "" if Promotion.sign_id(Session.state) == 0 else NOTHING_ON if is_empty else WHAT_FOR
	about_words.visible = about_words.text != ""
