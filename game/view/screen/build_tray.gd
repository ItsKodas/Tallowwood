class_name BuildTray
extends Control

# Build mode's tray, along the bottom while it's open. One strip holds the categories, Roof and Pipes,
# and under it a row of pictures of what's in the open category, each with what I have of its first part and what one
# takes.

signal picked(what: String)
signal piece_picked(what: String)
# A kind chip was clicked, for the piece it names. Not said when Next kind picks it.
signal kind_chosen(piece: String)
# Roof or Pipes was pressed: BuildMode.ROOF or PIPES to pick it, or BuildMode.PLACE to put it away again.
signal tool_picked(tool: String)
signal top_down_pressed
# Clear plans was pressed.
signal clear_asked
# Join it up, for these sprinklers and taps, or for everything there is with none.
signal join_asked(ids: Array)
# Place or Remove was picked, for Pipes.
signal pipes_do(does: String)
# Follow me was switched, on or off.
signal follow_toggled(on: bool)
# A "Research:" card was clicked: the node that opens what's on it.
signal tree_asked(node: String)

const BUILDINGS := "Building"
const TAB_ICONS := {"Building": "house", "Land": "path", "Storage": "crate", "Making": "hammer", "Garden": "watering_can", "Shopfront": "sign", "Kitchen": "fruit_cup", "Seats": "camp_chair", "Looks": "flowers", "Parking": "parking", "Sleep": "bed"}
const ROOM := 8.0
const GAP := 6
const TOOLS := [BuildMode.ROOF, BuildMode.PIPES]
const TOOL_WORDS := {BuildMode.ROOF: "Roof", BuildMode.PIPES: "Pipes"}
const TOOL_ICONS := {BuildMode.ROOF: "house", BuildMode.PIPES: "pipe"}
const CLEAR_PLANS := "Clear plans (%d)"
const JOIN_UP := "Join it to the tank"
const JOIN_UP_ALL := "Join %d to the tank"
# Icons only need a little room round them, so all the categories fit across.
const ICON_PAD := Vector2(5.0, 6.0)

# The one I had open last time.
static var category: String = BUILDINGS
# Tabs with something newly open that nobody's looked at here, {tab: true}. Kept on this PC and never saved, and only for
# unlocks heard while playing, so joiners don't see every tab dotted.
static var dots := {}

# Set when the locked cards' deeds may have changed, so they're worked out again with the counts.
var _deeds_old := false

var _shots: Node
var _has: Callable
var _box: ChunkyPanel
var _strip := Chunky.row([], 10)
var _tabs := Chunky.row([], 4)
# {tool: [with words, with only an icon]} for Roof and Pipes. One row or the other shows, whichever fits.
var _tools := {}
# The tool that's picked, so pressing it again puts it away.
var _tool := BuildMode.PLACE
var _long_tools := Chunky.row([], 4)
var _short_tools := Chunky.row([], 4)
var _tiles := Chunky.row([], GAP)
var _scroll := ScrollContainer.new()
# The holding card, just above the tray, says what I've picked and how many I can build.
var _card := HoldingCard.new()
# In the same corner, what's picked out with nothing from the tray in hand, and its one button. Main says what it shows.
var selection_card := SelectionCard.new()
# Set when what's held or the keys changed, so the card is made again once in _process, not on every assignment.
var _card_is_old := false
# The keys I had when the caps and tooltips here were made.
var _keys_were := -1
var _top_downs: Array = []
# Clear plans, just above the tray on the right, only while something's planned. It says how many.
var _clear := ChunkyButton.new([])
var _to_clear := 0
# Beside it, only while a sprinkler or a tap, planned or built, isn't joined to the tank. While Pipes is picked, its own card says so,
# and while a roof's being chosen, that card needs the room.
var _join := ChunkyButton.new([])
var _pipe_card := PipeCard.new()
# In the same place, while a building's roof is being chosen, or null.
var roof_card: RoofCard
# What isn't joined, and how many roofs, and what they were counted from.
var _unjoined := []
var _dry_roofs := 0
var _joins_from := []
var _joins_shown := -1
# Whether Pipes draws or rubs out.
var pipes_does := PipeTool.DRAW
# Where the job sheet is, or nothing: it can reach down to the tray, and Clear plans moves over for it.
var beside := Rect2()
# Follow me, with words and with only an icon. Switches: lit while the camera stays on me.
var _follows: Array = []
# Keys for what I'm placing, shown on the card: [] for none.
var hint := []:
	set(value):
		if hint != value:
			hint = value
			_card_is_old = true
# Whether the card says how many I can build. Not while moving something I've already built, as that count is no use to me.
var is_counted := true:
	set(value):
		if is_counted != value:
			is_counted = value
			_card_is_old = true
# What I'm holding: a piece or build id, or "" for nothing.
var holding := "":
	set(value):
		if holding != value:
			holding = value
			_card_is_old = true


# has says how many of something I have to build with.
func _init(shots: Node, has: Callable) -> void:
	_shots = shots
	_has = has
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for name in names():
		var tab := ChunkyButton.new([{"icon": TAB_ICONS[name]}], open_category.bind(name))
		tab.has_dot = dots.has(name)
		tab.tooltip_text = name
		tab.pad = ICON_PAD
		_tabs.add_child(tab)
	for is_short in [false, true]:
		var row := _short_tools if is_short else _long_tools
		for tool in TOOLS:
			var parts := [{"icon": TOOL_ICONS[tool]}] if is_short else [{"words": TOOL_WORDS[tool]}]
			var button := ChunkyButton.new(parts, func(): tool_picked.emit(BuildMode.PLACE if _tool == tool else tool))
			button.tooltip_text = TOOL_WORDS[tool]
			if is_short:
				button.pad = ICON_PAD
			_tools.get_or_add(tool, []).append(button)
			row.add_child(button)
		var top_down := ChunkyButton.new([Keys.part("top_down")] if is_short else [{"words": "Top-down"}, Keys.part("top_down")], func(): top_down_pressed.emit())
		top_down.tooltip_text = "Look straight down"
		if is_short:
			top_down.pad = ICON_PAD
		_top_downs.append(top_down)
		row.add_child(top_down)
		var follow := ChunkyButton.new([{"icon": "follow"}] if is_short else [{"words": "Follow me"}])
		follow.toggle_mode = true
		follow.toggled.connect(func(on: bool): follow_toggled.emit(on))
		follow.tooltip_text = "Keep the view on me as I walk"
		if is_short:
			follow.pad = ICON_PAD
		_follows.append(follow)
		row.add_child(follow)
	_short_tools.visible = false
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part in [_tabs, space, _long_tools, _short_tools]:
		_strip.add_child(part)
	_strip.minimum_size_changed.connect(_fit)
	# A card's size can change after the row is rebuilt, so the strip follows the row as well.
	_tiles.minimum_size_changed.connect(_fit)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.focus_mode = Control.FOCUS_NONE
	_scroll.add_child(_tiles)
	_box = ChunkyPanel.new([_strip, _scroll], ROOM, GAP)
	_box.line = PlainLook.HIGHLIGHT
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_left = Hud.MARGIN
	_box.offset_right = -Hud.MARGIN
	_box.offset_bottom = -Hud.MARGIN
	add_child(_box)
	add_child(_card)
	add_child(selection_card)
	_clear.visible = false
	_clear.pressed.connect(func(): clear_asked.emit())
	add_child(_clear)
	_join.visible = false
	_join.pressed.connect(func(): join_asked.emit(_unjoined.slice(0, Pipes.MOST_AT_ONCE)))
	add_child(_join)
	_pipe_card.picked.connect(func(does: String): pipes_do.emit(does))
	_pipe_card.join_asked.connect(func(): join_asked.emit([]))
	add_child(_pipe_card)
	open_category(category)
	_keys_were = Keys.version


func _process(_delta: float) -> void:
	if _keys_were != Keys.version:
		_remake_caps()
	if _card_is_old:
		_card_is_old = false
		_card.show_holding(holding, hint, _has, is_counted)
	if _card.visible:
		_stand(_card)
	if roof_card != null:
		_stand(roof_card)
	if selection_card.visible:
		selection_card.position = Vector2(_box.position.x, _box.position.y - selection_card.size.y - GAP).round()
	if is_visible_in_tree():
		_show_clear()
		_show_joins()


# A card goes just above the tray, at its left.
func _stand(card: Control) -> void:
	card.size = card.get_combined_minimum_size()
	card.position = Vector2(_box.position.x, _box.position.y - card.size.y - GAP).round()


# Puts this up instead of the one that's there, or nothing with null.
func show_roof_card(card: RoofCard) -> void:
	if roof_card != null:
		roof_card.visible = false
		roof_card.queue_free()
	roof_card = card
	if card != null:
		add_child(card)


# What isn't joined to the tank: counted again when a pipe, a roof or something built that matters changes, or the plans do.
func _show_joins() -> void:
	var state := Session.state
	var from := [Pipes.version, state.get("wanted", {}).keys()]
	if from != _joins_from:
		_joins_from = from
		_unjoined = [] if Water.tank_in(state) == 0 else Pipes.left_out(state, true) + Pipes.planned_left_out(state)
		_dry_roofs = 0 if Water.tank_in(state) == 0 else Pipes.net(state).roofs.filter(func(roof: Dictionary) -> bool: return not roof.is_joined).size()
	var is_piping := _tool == BuildMode.PIPES
	_pipe_card.visible = is_piping
	if is_piping:
		_pipe_card.show_for(pipes_does, _unjoined.size() + _dry_roofs, Unlocks.is_open(state, "sprinkler"))
		_stand(_pipe_card)
	_join.visible = not is_piping and roof_card == null and not _unjoined.is_empty()
	if not _join.visible:
		return
	if _joins_shown != _unjoined.size():
		_joins_shown = _unjoined.size()
		_join.parts = [{"icon": "pipe"}, {"words": JOIN_UP if _joins_shown == 1 else JOIN_UP_ALL % _joins_shown}]
	_join.size = _join.get_combined_minimum_size()
	# Left of Clear plans, or where that would be.
	var right := _clear.position.x - GAP if _clear.visible else _box.position.x + _box.size.x
	_join.position = Vector2(right - _join.size.x, _box.position.y - _join.size.y - GAP).round()
	if beside.has_area() and beside.grow(GAP).intersects(_join.get_global_rect()):
		_join.position.x = roundf(beside.position.x - global_position.x - _join.size.x - GAP)


func _show_clear() -> void:
	var many := 0
	for field in ["plans", "wanted", "moves"]:
		many += Session.state.get(field, {}).size()
	_clear.visible = many > 0
	if many == 0:
		return
	if many != _to_clear:
		_to_clear = many
		_clear.parts = [{"words": CLEAR_PLANS % many}]
	_clear.size = _clear.get_combined_minimum_size()
	_clear.position = Vector2(_box.position.x + _box.size.x - _clear.size.x, _box.position.y - _clear.size.y - GAP).round()
	if beside.has_area() and beside.grow(GAP).intersects(_clear.get_global_rect()):
		_clear.position.x = roundf(beside.position.x - global_position.x - _clear.size.x - GAP)


# Lights Follow me, or not, without saying it was switched.
func show_follow(on: bool) -> void:
	for button in _follows:
		button.set_pressed_no_signal(on)
		button.queue_redraw()


# The caps and tooltips that name keys, again, for the keys I have now.
func _remake_caps() -> void:
	_keys_were = Keys.version
	for i in _top_downs.size():
		_top_downs[i].parts = [Keys.part("top_down")] if i == 1 else [{"words": "Top-down"}, Keys.part("top_down")]


static func names() -> Array:
	return [BUILDINGS] + Things.CATEGORIES


static func _whats(name: String) -> Array:
	if name == BUILDINGS:
		return range(PieceKinds.SHAPES.size()).map(PieceKinds.picked)
	return Things.builds_in(name)


# [what, Unlocks.OPEN, NEXT or LATER] for each card a tab shows. Roads that are open share one.
static func listed(name: String) -> Array:
	var out := Unlocks.listed(Session.state, _whats(name))
	var roads := PieceKinds.open_roads()
	if roads.size() > 1:
		out = out.filter(func(card): return not card[0] in roads.slice(1))
		for card in out:
			if card[0] == roads[0]:
				card[0] = PieceKinds.picked_road()
	return out


# The tab something's in.
static func tab_of(what: String) -> String:
	return Things.BUILDS[what].get("tab", "") if Things.BUILDS.has(what) else BUILDINGS


# What locked cards say needs working out again: deeds, builds or what's open changed.
func deeds_changed() -> void:
	_deeds_old = true


# What opens each locked card.
func _show_deeds() -> void:
	_deeds_old = false
	var locked := tiles().filter(func(tile): return tile.lock != Unlocks.OPEN)
	if locked.is_empty():
		return
	for tile in locked:
		tile.show_deed()


# Things opened: their tabs get a dot, unless it's the tab I'm looking at, and the cards are made again.
func heard_unlock(news: Array) -> void:
	for what: String in news:
		# What's made and not built is in no tab.
		if not Things.BUILDS.has(what) and not Things.PIECES.has(what):
			continue
		var tab := tab_of(what)
		if tab != category or not is_visible_in_tree():
			dots[tab] = true
	open_category(category)


func _notification(what: int) -> void:
	# The land may have changed while it was put away: another game, or what's open.
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible and _tabs.get_child_count() > 0:
		open_category(category)


# A tab with nothing to show yet is left out, and a dot says something in it is newly open.
func _show_tabs() -> void:
	for i in _tabs.get_child_count():
		var name: String = names()[i]
		var tab: ChunkyButton = _tabs.get_child(i)
		tab.visible = name == BUILDINGS or not listed(name).is_empty()
		tab.has_dot = dots.has(name)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit.call_deferred()


# The tools lose their words when the strip won't fit across. Only which row shows changes, so this settles at once.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport_rect().size.x - Hud.MARGIN * 2.0 - ROOM * 2.0
	var others := _strip.get_combined_minimum_size().x
	for part in [_short_tools, _long_tools]:
		if part.visible:
			others -= part.get_combined_minimum_size().x
	var is_short: bool = others + _long_tools.get_combined_minimum_size().x > room
	_long_tools.visible = not is_short
	_short_tools.visible = is_short
	_scroll.custom_minimum_size.y = _tiles.get_combined_minimum_size().y + ChunkyScroll.BAR


func strip_width() -> float:
	return _strip.get_combined_minimum_size().x


# How much of the bottom of the screen it takes.
func height() -> float:
	return _box.get_combined_minimum_size().y + Hud.MARGIN


# Where the tray's box starts, on the screen: what sits over the tray, as Wal's strip does in build mode, goes above this.
func top() -> float:
	return _box.get_global_rect().position.y


# The tray, or whatever's just above it.
func covers(pointer: Vector2) -> bool:
	if not visible:
		return false
	return [_box, selection_card, _clear, _join, _pipe_card, roof_card].any(func(part): return part != null and part.visible and part.get_global_rect().has_point(pointer))


func set_tool(tool: String) -> void:
	_tool = tool
	for one in _tools:
		for button in _tools[one]:
			button.is_main = one == tool


func open_category(name: String) -> void:
	if name != BUILDINGS and listed(name).is_empty():
		name = BUILDINGS
	if name != category:
		_scroll.scroll_horizontal = 0
	category = name
	# Only once someone's looked.
	if is_visible_in_tree():
		dots.erase(name)
	_show_tabs()
	for i in _tabs.get_child_count():
		_tabs.get_child(i).is_main = names()[i] == name
	for tile in _tiles.get_children():
		_tiles.remove_child(tile)
		tile.queue_free()
	for shown: Array in listed(name):
		var what: String = shown[0]
		var tile: Tile
		if name == BUILDINGS:
			tile = Tile.new(what, BuildShot.of(what, _shots), piece_picked.emit, PieceKinds.kinds_of(what), _chip_clicked, func(kind: String): return BuildShot.of(kind, _shots))
		else:
			var kinds := PieceKinds.kinds_of(what)
			tile = Tile.new(what, BuildShot.of(what, _shots), picked.emit, kinds if kinds.size() > 1 else [], _chip_clicked, func(kind: String): return BuildShot.of(kind, _shots))
		tile.lock = shown[1]
		tile.on_tree = tree_asked.emit
		tile.refresh(_has)
		_tiles.add_child(tile)
	_show_deeds()
	_fit()


# Remembers a kind for its shape and shows it on the shape's card. It doesn't start drawing.
func choose_kind(piece: String) -> void:
	PieceKinds.remember(piece)
	for tile in tiles():
		if tile.kinds.has(piece) and tile.what != piece:
			tile.set_kind(piece)
			tile.refresh(_has)


# A click on a chip: the card shows it, and what I'm drawing of that shape follows.
func _chip_clicked(piece: String) -> void:
	choose_kind(piece)
	kind_chosen.emit(piece)


func card() -> HoldingCard:
	return _card


func tiles() -> Array:
	return _tiles.get_children()


func tab_button(name: String) -> ChunkyButton:
	return _tabs.get_child(names().find(name))


# Where the cards show. Any past its ends are scrolled off.
func cards_room() -> Rect2:
	return _scroll.get_global_rect()


# The Roof or Pipes button showing.
func tool_button(tool: String) -> ChunkyButton:
	return _tools[tool][1 if _short_tools.visible else 0]


func join_button() -> ChunkyButton:
	return _join


func pipe_card() -> PipeCard:
	return _pipe_card


func clear_button() -> ChunkyButton:
	return _clear


# What I have may have changed.
func show_counts(has: Callable) -> void:
	_has = has
	for tile in tiles():
		tile.refresh(_has)
	if _deeds_old:
		_show_deeds()
	_card_is_old = false
	_card.show_holding(holding, hint, _has, is_counted)
	if roof_card != null:
		roof_card.refresh()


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
	# Between one chip and the next.
	const CHIP_GAP := 3.0
	const TIMBER := Color("b07a45")
	const STONE := Color("9a9aa0")
	const PANE := Color("a8dcf0")
	const ROADS := {Parking.DRIVEWAY: BuildLook.ROAD_GRAVEL, Parking.ASPHALT: BuildLook.ROAD_TAR}
	const SEE_TREE := " Click to see it in Research."
	const LATER_TIP := "Something for later in this chapter"
	# What's not open yet is drawn this dark.
	const SHADOW := Color(0.16, 0.15, 0.2)
	const UNKNOWN := "?"

	# Room beside the longest line, as drawn words can come out a little wider than measured.
	const SLACK := 8.0

	# How wide the widest name needs, worked out again when the screen's scale changes.
	static var _names_need := -1.0
	static var _names_scale := -1.0

	var what: String
	# The kinds of the card's shape, [] for a card that isn't a shape. With two or more, chips show along its bottom.
	var kinds: Array = []
	var _on_kind: Callable
	var _shot_of: Callable
	var _shot: Texture2D
	var _make := ""
	var _is_short := false
	# Unlocks.OPEN, NEXT (darkened, with the node of the tree that opens it) or LATER (blacked out, with a question mark).
	var lock := Unlocks.OPEN
	# For NEXT: the node that opens it and its cost, and what's in it.
	var _deed := ""
	var _progress := ""
	# Told the node when a next card in the tree is clicked.
	var on_tree := Callable()
	# {item, text, is_short} for each thing it takes.
	var _parts: Array = []

	func _init(build: String, shot: Texture2D, on_press: Callable, shape_kinds: Array = [], on_kind := Callable(), shot_of := Callable()) -> void:
		what = build
		_shot = shot
		kinds = shape_kinds
		_on_kind = on_kind
		_shot_of = shot_of
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for changed in [mouse_entered, mouse_exited]:
			changed.connect(queue_redraw)
		pressed.connect(func():
			if lock == Unlocks.OPEN:
				on_press.call(what)
			elif on_tree.is_valid():
				on_tree.call(Unlocks.node_for(Session.state, what)))

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	# What the card is called: its shape, or the one thing it builds.
	func title() -> String:
		return PieceKinds.card_name(what) if not kinds.is_empty() else kind().name

	func set_kind(piece: String) -> void:
		what = piece
		_shot = _shot_of.call(piece)
		_fit()

	# Every card of a shape reserves the row for chips, so the cards in the row line up.
	static func chip_side() -> float:
		return ceilf(Brush.words_size("Ag", -1.0, WORDS).y * 0.7)

	# How many I could make of something that takes this, or -1 for something that takes nothing.
	static func can_make(cost: Dictionary, has: Callable) -> int:
		var most := -1
		for item: String in cost:
			var each: int = has.call(item) / cost[item]
			most = each if most < 0 else mini(most, each)
		return most

	# A shape's name is short, so its card gives it one line and leaves the room to the chips.
	func _name_rows() -> int:
		return 1 if not kinds.is_empty() else LINES

	func _chips_height() -> float:
		return chip_side() + 2.0 if not kinds.is_empty() else 0.0

	# Where chip i is drawn, in the card's own space.
	func chip_rect(i: int) -> Rect2:
		var side := chip_side()
		var wide := side * kinds.size() + CHIP_GAP * (kinds.size() - 1)
		var line := Brush.words_size("Ag", -1.0, WORDS).y
		var top := BuildShot.CELLS.y * _each() + PAD * 2.0 + line * _name_rows() + 1.0
		return Rect2(Vector2(roundf((size.x - wide) / 2.0) + (side + CHIP_GAP) * i, top), Vector2(side, side))

	func _chip_at(at: Vector2) -> int:
		if kinds.size() < 2 or lock != Unlocks.OPEN:
			return -1
		for i in kinds.size():
			if chip_rect(i).has_point(at):
				return i
		return -1

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var chip := _chip_at(event.position)
			# Taking the press here keeps the card from also being pressed when the button is let go.
			if chip >= 0:
				accept_event()
				if _on_kind.is_valid():
					_on_kind.call(kinds[chip])

	func kind() -> Dictionary:
		return Things.PIECES[what] if Things.PIECES.has(what) else Things.BUILDS[what]

	# As wide as the picture, or as every name needs on its two lines, so no name is ever cut, or as the widest row of what
	# something takes.
	static func inner_width(each: float) -> float:
		if _names_need < 0.0 or _names_scale != Brush.screen_scale():
			_names_need = 0.0
			_names_scale = Brush.screen_scale()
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

	# One line when it fits across, as most do. A next card's name is on one line, with its deed under it, and a later one has
	# none.
	func _lines() -> Array:
		if lock == Unlocks.LATER:
			return []
		var name := title()
		if lock == Unlocks.NEXT:
			return [name]
		if Brush.words_size(name, -1.0, WORDS).x + SLACK <= inner_width(_each()):
			return [name]
		return lines_of(name)

	static func _widest(lines: Array) -> float:
		return lines.reduce(func(most, line): return maxf(most, Brush.words_size(line, -1.0, WORDS).x), 0.0)

	func _each() -> float:
		return each_of(self)

	# How big one pixel of a picture is on this screen.
	static func each_of(node: Control) -> float:
		var screen := Brush.screen_scale()
		return maxf(roundf(Pixels.of(node) * screen * 0.5), 1.0) / screen

	func _fit() -> void:
		if not is_inside_tree():
			return
		var each := _each()
		var line := Brush.words_size("Ag", -1.0, WORDS).y
		# A shape's card swaps a name line for its chips, and every card is as tall as the taller way, so switching tabs
		# never moves the tray.
		var under := maxf(line * LINES, line + chip_side() + 2.0)
		var wide := inner_width(each)
		# A next card is as wide as its name and deed need, each on one line.
		if lock == Unlocks.NEXT:
			wide = maxf(wide, maxf(Brush.words_size(title(), -1.0, WORDS).x, Brush.words_size(_deed, -1.0, WORDS).x) + SLACK)
		custom_minimum_size = Vector2(wide + PAD * 2.0, BuildShot.CELLS.y * each + under + _part_size({"item": "planks", "text": "0/0"}).y + PAD * 3.0).ceil()
		queue_redraw()

	func words_fit() -> bool:
		var lines := _lines()
		return lines.size() <= _name_rows() and _widest(lines) + SLACK <= inner_width(_each())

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

	func refresh(has: Callable) -> void:
		if lock != Unlocks.OPEN:
			_show_locked()
			return
		var cost: Dictionary = kind().cost
		_parts = []
		for item: String in cost:
			var got: int = has.call(item)
			var shown := "%d+" % MOST_SHOWN if got > MOST_SHOWN else str(got)
			_parts.append({"item": item, "text": "%s/%d" % [shown, cost[item]], "is_short": got < cost[item]})
		var most := can_make(cost, has)
		_make = "" if cost.is_empty() else CAN_MAKE % most
		_is_short = most == 0
		disabled = false
		tooltip_text = "%s: %s" % [kind().name, ", ".join(cost.keys().map(func(item): return Things.some(item, cost[item])))]
		queue_redraw()

	# Nothing to pick, but one in the tree can be clicked to see its node.
	func _show_locked() -> void:
		_parts = []
		_make = ""
		disabled = lock == Unlocks.LATER or not _is_in_tree()
		queue_redraw()

	# Whether a next card's node is what opens it, and not the guide.
	func _is_in_tree() -> bool:
		var it: Dictionary = Unlocks.THINGS.get(what, {})
		return it.has("node") and not (Tutorial.is_on(Session.state) and it.has("guide"))

	# What opens it, or only that it's for later.
	func show_deed() -> void:
		var deed := _deed
		if lock == Unlocks.NEXT:
			var near := Unlocks.tree_line(Session.state, what)
			_deed = near.words
			_progress = near.progress
			tooltip_text = "%s\n%s%s" % [title(), near.tip, SEE_TREE if _is_in_tree() else ""]
			disabled = not _is_in_tree()
		else:
			tooltip_text = LATER_TIP
		if _deed != deed:
			_fit()
		queue_redraw()

	# Over a chip it names that kind; anywhere else it's the card's own.
	func _get_tooltip(at_position: Vector2) -> String:
		var chip := _chip_at(at_position)
		if chip >= 0:
			return Unlocks.thing_name(kinds[chip])
		return tooltip_text

	func _make_custom_tooltip(for_text: String) -> Object:
		return Brush.tip(for_text)

	func _draw() -> void:
		var brush := Brush.new(self)
		var each := _each()
		var lit := is_hovered() and not disabled
		brush.box(Rect2(Vector2.ZERO, size), ChunkyButton.LIT if lit else PlainLook.FIELD if lock == Unlocks.OPEN else Brush.DARK, Brush.LIGHT if lit else PlainLook.FAINT.darkened(0.4))
		var picture := Vector2(BuildShot.CELLS) * each
		var tile := Rect2(Vector2(roundf((size.x - picture.x) / 2.0), PAD), picture)
		if lock == Unlocks.LATER:
			var big := Brush.WORDS * 2
			var mark := Brush.words_size(UNKNOWN, -1.0, big)
			Brush.write(self, UNKNOWN, (tile.get_center() - mark / 2.0).round() + Vector2(0.0, Brush.line_up(big)), Chunky.FAINT, big)
			return
		draw_texture_rect(_shot, Rect2(Brush.snapped_on(self, tile.position), tile.size), false, SHADOW if lock == Unlocks.NEXT else ChunkyButton.CANT if disabled else Color.WHITE)
		var below := tile.end.y + PAD
		var color := Chunky.FAINT if disabled or lock != Unlocks.OPEN else Brush.LIGHT
		var line := Brush.words_size("Ag", -1.0, WORDS).y
		var lines := _lines()
		for i in lines.size():
			_write_middle(lines[i], below + line * i, color)
		if lock == Unlocks.NEXT:
			_write_middle(_deed, below + line, Brush.LIGHT)
			_write_middle(_progress, below + line * LINES, ENOUGH)
			return
		if kinds.size() > 1:
			for i in kinds.size():
				_draw_chip(i)
		# How many, in the picture's top right corner, edged so it reads over the picture.
		if _make != "":
			var wide := Brush.words_size(_make, -1.0, WORDS)
			Brush.write_edged(self, _make, Vector2(size.x - PAD - wide.x - 1.0, PAD + 1.0 + Brush.line_up(WORDS)), Chunky.FAINT if disabled else SHORT if _is_short else Brush.LIGHT, WORDS)
		var x := roundf((size.x - _parts_width()) / 2.0)
		for part in _parts:
			var wide := _part_size(part)
			_draw_part(part, Vector2(x, below + line * _name_rows() + _chips_height()), Chunky.FAINT if disabled else SHORT if part.is_short else ENOUGH)
			x += wide.x + PARTS_GAP

	# A swatch of what the kind is made of or looks like, with a pane of glass in it for the glass ones. The picked one has a bright edge.
	func _draw_chip(i: int) -> void:
		Tile.draw_chip(self, chip_rect(i), kinds[i], kinds[i] == what, disabled)

	# Also drawn on the holding card.
	static func draw_chip(canvas: Control, box: Rect2, kind: String, is_picked: bool, is_dim: bool) -> void:
		var fill: Color = ROADS.get(kind, STONE if kind.begins_with("stone") else TIMBER)
		Brush.new(canvas).box(box, fill.darkened(0.5) if is_dim else fill, Brush.LIGHT if is_picked else PlainLook.FAINT.darkened(0.4))
		if kind.contains("glass"):
			var pane := PANE.darkened(0.5) if is_dim else PANE
			canvas.draw_rect(box.grow(-roundf(box.size.x / 3.0)), pane)

	func _write_middle(text: String, top: float, color: Color) -> void:
		var x := roundf((size.x - Brush.words_size(text, -1.0, WORDS).x) / 2.0)
		Brush.write(self, text, Vector2(x, top + Brush.line_up(WORDS)), color, WORDS)
