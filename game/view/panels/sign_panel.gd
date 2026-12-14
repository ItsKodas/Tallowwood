class_name SignPanel
extends ChunkyPanel

# Choosing what the road sign says, and how many of each thing drivers have to leave for us. Each shows its price and how
# many are in storage near enough to sell.

signal closed

const WIDTH := 540.0
const ABOUT := "Pick up to three. Drivers only stop for what's on the sign and in storage near it. They never take what you keep, which is the same at every sign."

var id: int
var _rows := {}
var _keeps := {}


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	for item in Things.GOODS:
		_rows[item] = GoodsRow.new(item, _toggle.bind(item))
		_keeps[item] = KeepBox.new()
		_keeps[item].changed.connect(func(many): Session.ask("keep", {"id": id, "item": item, "many": many}))
		var words := Chunky.label("Keep")
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		list.add_child(Chunky.row([_rows[item], words, _keeps[item]], 8))
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "E"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([Chunky.label("What are we selling?", Chunky.TITLE), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), list, close])
	refresh()


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	var state := Session.state
	for item in _rows:
		_rows[item].stock = Homestead.stock_near(state, state.builds[id], item)
		_rows[item].is_private = Homestead.stock_near(state, state.builds[id], item, true) > 0
		_rows[item].kept = state.keeps.get(item, 0)
		_keeps[item].show_many(_rows[item].kept)
		_rows[item].is_on = item in state.builds[id].sells
		_rows[item].queue_redraw()


func _toggle(item: String) -> void:
	var sells: Array = Session.state.builds[id].sells.duplicate()
	if item in sells:
		sells.erase(item)
	else:
		sells.append(item)
		# The one that's been up the longest makes room.
		sells = sells.slice(-Homestead.MOST_GOODS)
	Session.ask("paint", {"id": id, "sells": sells})
