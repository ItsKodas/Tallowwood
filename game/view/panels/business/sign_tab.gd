class_name SignTab
extends VBoxContainer

# Y's Sign tab: what the road sign shows, and where the whole stop is opened and closed. The name is the place's own,
# renamed where it always is; REST AREA shows by itself whenever there's a free seat at a good spot. Between them is what the
# sign promotes (Promotion), a tile each: its name, why it's dim if it is, and who put it up.

const NO_SEAT := "No free seat at a good spot"
const REST := "REST AREA"
const SAYS := "On the road sign"
const TO_CLOSE := "OPEN at the top right is for the whole stop. Click it to close every shop."
const PROMOTE := "+ Promote"
const TAKE_OFF := "Take %s off the sign"
const NOTHING_ON := "Nothing on it yet. Pick up to three things for sale."
const NOTHING_SOLD := "Nothing's for sale yet."
# Round what's on a tile, and between its icon, words and x.
const TILE_ROOM := 8.0
const TILE_GAP := 8
# A name goes onto a second line past the room there is, and never sooner than this.
const NAME_WIDE := 300.0
const TO_OPEN := "The whole stop is closed. Click CLOSED at the top right to open it."

# The sign's top line: the place's name, or with none OPEN or CLOSED, as the sign itself has it (Builds.sign_rows).
var name_words := Chunky.label("", Brush.WORDS + 2)
var rest_words := Chunky.label("")
var open_words := Chunky.paragraph("", TillCard.WIDTH, TillCard.WORDS, Chunky.FAINT)
# {item: ChunkyPanel}, a tile for each promoted thing, and {item: TillCard.Off}, the x on each.
var tiles := {}
var offs := {}
var promote_button := ChunkyButton.new([{"words": PROMOTE}], _open_grid)
# What there is to promote, while it's open.
var grid: PickGrid = null
# Nothing on the sign, or nothing to put on it.
var nothing_words := Chunky.label("", TillCard.WORDS, Chunky.FAINT)

var _tiles := Chunky.stack([], 4)
var _picking := Chunky.stack([], 6)
# What the tiles were drawn from. Every sale refreshes this tab, and one mustn't take away an x I'm pressing.
var _drawn := []


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The place's name is at the top of the screen too, so this says why it's here.
	add_child(Chunky.label(SAYS, TillCard.WORDS, Chunky.FAINT))
	add_child(name_words)
	promote_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for part: Control in [_tiles, nothing_words, promote_button, _picking]:
		add_child(part)
	add_child(rest_words)
	add_child(open_words)
	refresh()


func refresh() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	name_words.text = Builds.sign_rows(state)[0].text
	var has_rest: bool = state.get("rest_open", false)
	rest_words.text = REST if has_rest else NO_SEAT
	rest_words.color = Brush.LIGHT if has_rest else Chunky.FAINT
	open_words.text = TO_OPEN if state.get("is_closed", false) else TO_CLOSE
	var lit: Dictionary = state.get("promo_lit", Promotion.NOTHING_LIT)
	var now := [state.get("promotes", []), state.get("promoted_by", {}), lit.things, lit.dim]
	if now != _drawn:
		_drawn = now.duplicate(true)
		_draw_tiles(state)


func _draw_tiles(state: Dictionary) -> void:
	ShopPicker._empty(_tiles)
	tiles = {}
	offs = {}
	var promotes: Array = state.get("promotes", [])
	for item: String in promotes:
		_tiles.add_child(_tile(state, item))
	_tiles.visible = not promotes.is_empty()
	promote_button.visible = promotes.size() < Promotion.MOST
	if not promote_button.visible:
		_close_grid()
	elif grid != null:
		grid.light(promotes)
	_say_nothing()


# One thing on the sign. Its name's bright while it's lit there. Dim, it's faint, and says why once the host has worked it out.
func _tile(state: Dictionary, item: String) -> ChunkyPanel:
	var is_lit := item in Promotion.lit_goods(state) + Promotion.lit_dishes(state)
	var off := TillCard.Off.new([{"words": "x", "size": TillCard.WORDS}], func(): Session.ask("promote", {"what": item, "is_on": false}))
	off.pad = TillCard.X_PAD
	off.tooltip_text = TAKE_OFF % Things.ITEMS[item].name
	var icon := ChunkyLine.new([{"icon": item} if is_lit else {"picture": Icons.faded(item)}])
	# In full, as the sign shortens a pastry's name.
	var lines: Array = [Chunky.paragraph(Things.ITEMS[item].name, NAME_WIDE, Brush.WORDS, Brush.LIGHT if is_lit else Chunky.FAINT)]
	var why := Promotion.dim_words(state, item)
	if why != "":
		lines.append(Chunky.label(why, TillCard.WORDS, News.COLORS[News.WARNING]))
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


# The button opens what there is to pick from, and closes it again.
func _open_grid() -> void:
	if grid != null:
		_close_grid()
	else:
		grid = PickGrid.new(Promotion.promotable(Session.state), Session.state.get("promotes", []), _pick)
		grid.looks = func() -> Array: return Promotion.promotable(Session.state)
		grid.child_entered_tree.connect(func(_part): _say_nothing.call_deferred())
		_picking.add_child(grid)
		grid.scroll_to()
	promote_button.is_main = grid != null
	_say_nothing()


func _close_grid() -> void:
	ShopPicker._empty(_picking)
	grid = null
	promote_button.is_main = false


# Up on the sign, or off it if it's up already, as everything else that lights when it's picked.
func _pick(item: String) -> void:
	Session.ask("promote", {"what": item, "is_on": not item in Session.state.get("promotes", [])})


func _say_nothing() -> void:
	var is_empty: bool = Session.state.get("promotes", []).is_empty()
	nothing_words.text = NOTHING_SOLD if grid != null and grid.picks.is_empty() else NOTHING_ON if is_empty else ""
	nothing_words.visible = nothing_words.text != ""
