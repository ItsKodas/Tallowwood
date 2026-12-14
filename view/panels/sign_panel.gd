class_name SignPanel
extends ChunkyPanel

# Choosing what the road sign says. Each thing shows its price and how many are in storage near enough to sell.

signal closed

const WIDTH := 400.0
const ABOUT := "Pick up to three. Drivers only stop for what's on the sign and in storage near it."

var id: int
var _rows := {}


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	for item in Things.GOODS:
		_rows[item] = GoodsRow.new(item, _toggle.bind(item))
		list.add_child(_rows[item])
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "F"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([Chunky.label("What are we selling?", Chunky.TITLE), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), list, close])
	refresh()


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	var state := Session.state
	var near := Homestead.storage_near(state, Plot.middle(Plot.area(state.builds[id])), Homestead.SELLS_WITHIN)
	for item in _rows:
		var stock: int = near.reduce(func(sum, one): return sum + Bag.count(state.builds[one].slots, item), 0)
		_rows[item].stock = stock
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
