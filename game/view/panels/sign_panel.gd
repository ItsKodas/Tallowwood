class_name SignPanel
extends ChunkyPanel

# Choosing what the road sign says, and how many of each thing drivers have to leave for us. Each shows its price and how
# many are in storage in the sign's shop, its zone.

signal closed

const WIDTH := 540.0
const ABOUT := "Pick up to three. Drivers stop for what's on the sign and in storage in its shop. Drivers never take what you keep."
# For a sign in no zone, which sells nothing. With eight zones already, it can only have one once there's room. One
# that's been rubbed out of its zone stays out, so making room wouldn't help.
const NOT_IN_A_SHOP := "Not in a shop"
const MAKE_ROOM := "Not in a shop. 8 shops is the most."

var id: int
var _rows := {}
var _list: ChunkyScroll
var _keeps := {}
# Whether we're open, at the top right.
var _open := Chunky.label("")
var _switch := ChunkyButton.new([])
var _rest := ChunkyButton.new([])
var _rest_words := Chunky.label("")
# Not in a shop, or what the shop is short of. It's worked out when the panel opens and the zone changes, and then every
# NOTE_EVERY seconds, as working it out takes a few milliseconds.
const NOTE_EVERY := 0.5
var _where := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, News.COLORS[News.WARNING])
var _key: Variant = null
var _left := 0.0
var _tall := 0.0


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	_list = ChunkyScroll.new(list)
	for item in Things.GOODS:
		_rows[item] = GoodsRow.new(item, _toggle.bind(item))
		_keeps[item] = KeepBox.new()
		_keeps[item].changed.connect(func(many): Session.ask("keep", {"id": id, "item": item, "many": many}))
		var words := Chunky.label("Keep")
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		list.add_child(Chunky.row([_rows[item], words, _keeps[item]], 8))
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_switch.pressed.connect(func(): Session.ask("open_up", {"id": id, "is_closed": not Session.state.is_closed}))
	_rest.pressed.connect(func(): Session.ask("rest_board", {"id": id, "is_up": not Session.state.builds[id].get("rests", false)}))
	_rest_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rest_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Chunky.label("What are we selling?", Chunky.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_where.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	super([Chunky.row([title, _open, _switch], 10), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), _where, _list, Chunky.row([_rest_words, _rest], 10), close])
	refresh()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_say()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit.call_deferred()


# There's more to sell than fits in a small window.
func _fit() -> void:
	_list.at_most = maxf(get_viewport_rect().size.y - Hud.MARGIN * 2.0 - (get_combined_minimum_size().y - _list.get_combined_minimum_size().y), 100.0)


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	var state := Session.state
	_open.text = "We're closed" if state.is_closed else "We're open"
	var rests: bool = state.builds[id].get("rests", false)
	_rest_words.text = ("REST AREA is up. It shows while there's a free seat somewhere nice." if state.get("rest_open", false) else "REST AREA is up, but nobody's stopping. Make somewhere nice to sit.") if rests else "Hang a REST AREA board, and drivers stop to sit by your fire."
	_rest.parts = [{"words": "Take it down" if rests else "Hang it up"}]
	_switch.parts = [{"words": "Open up" if state.is_closed else "Close up"}]
	_switch.is_main = state.is_closed
	_say()
	for item in _rows:
		_rows[item].stock = Homestead.stock_near(state, state.builds[id], item)
		_rows[item].kept = state.keeps.get(item, 0)
		_keeps[item].show_many(_rows[item].kept)
		_rows[item].is_on = item in state.builds[id].sells
		_rows[item].queue_redraw()


# Where the sign's shop is, or what it's short of, at once if the zone's changed and otherwise only when it's due.
func _say() -> void:
	if not Session.state.builds.has(id):
		return
	var state := Session.state
	var away := not_in_a_shop(state, state.builds[id])
	var zone := Zones.zone_of(state, id)
	var key := [away, zone]
	if key != _key or _left <= 0.0:
		_key = key
		_left = NOTE_EVERY
		_where.text = away if away != "" else Stocking.note(state, zone)
		_where.color = ink_for(_where.text)
	_where.visible = _where.text != ""
	var tall := _where.custom_minimum_size.y if _where.visible else 0.0
	# The list makes room for it.
	if tall != _tall:
		_tall = tall
		if is_inside_tree():
			_fit.call_deferred()


# The colour for a note: a warning, unless the shop has all it needs.
static func ink_for(words: String) -> Color:
	return Chunky.FAINT if words.ends_with(Stocking.ALL_IT_NEEDS.trim_prefix("%s")) else News.COLORS[News.WARNING]


# What a sign, counter or bell in no zone says, or "" for one in a zone. A menu board says it for its counter or bell.
static func not_in_a_shop(state: Dictionary, build: Dictionary) -> String:
	var own := Zones.cell_of(state, build)
	if Zones.zone_at(state, own) != 0:
		return ""
	return MAKE_ROOM if state.get("zones", {}).size() >= Zones.MOST and not state.get("kept_out", {}).has(own) else NOT_IN_A_SHOP


func _toggle(item: String) -> void:
	var sells: Array = Session.state.builds[id].sells.duplicate()
	if item in sells:
		sells.erase(item)
	else:
		sells.append(item)
		# The one that's been up the longest makes room.
		sells = sells.slice(-Homestead.MOST_GOODS)
	Session.ask("paint", {"id": id, "sells": sells})
