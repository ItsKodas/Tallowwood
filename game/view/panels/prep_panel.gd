class_name PrepPanel
extends ChunkyPanel

# Making food at a prep table: pick a dish, and stand here while it's made. It goes in the fridge.

signal closed

const WIDTH := 560.0
const ABOUT := "One lot at a time, while you stand here. It goes in the fridge nearby, and keeps there till tomorrow night."

var id: int
var _bar := WorkBar.new()
var _doing := Chunky.label("")
var _stop := ChunkyButton.new([{"words": "Stop"}], func(): Session.ask("stop_prep"))
# Counted down here between the host's messages.
var _left := 0.0
var _of := 1.0
var _job := {}


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	for dish in Dishes.ALL:
		var recipe: Dictionary = Dishes.RECIPES[dish]
		var takes := ", ".join(recipe.takes.keys().map(func(item): return Things.ITEMS[item].get("one", Things.ITEMS[item].name.to_lower()) if recipe.takes[item] == 1 else "%d %s" % [recipe.takes[item], Things.ITEMS[item].name.to_lower()]))
		var name := Chunky.label("%d %s, $%d each" % [recipe.gives, Things.ITEMS[dish].name.to_lower(), Dishes.price(dish)])
		var needs := Chunky.label(takes, Brush.WORDS - 1, Chunky.FAINT)
		var words := Chunky.stack([name, needs], 2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var make := ChunkyButton.new([{"icon": dish}, {"words": "Make"}], func(): Session.ask("prep", {"id": id, "dish": dish}))
		make.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		list.add_child(Chunky.row([words, make], 12))
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_bar.custom_minimum_size = Vector2(WIDTH * 0.5, 18.0)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_doing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_doing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	super([Chunky.label("What shall we make?", Chunky.TITLE), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), list, Chunky.row([_doing, _bar, _stop], 10), close])
	refresh()


func refresh() -> void:
	var job: Dictionary = Session.state.get("prepping", {}).get(Session.me, {})
	if job != _job:
		_job = job
		_left = job.get("left", 0.0)
		_of = job.get("of", 1.0)
	_doing.text = "Making %s..." % Things.ITEMS[job.dish].name.to_lower() if not job.is_empty() else "Stay close while it's made."
	_bar.visible = not job.is_empty()
	_stop.visible = not job.is_empty()


func _process(delta: float) -> void:
	if not _job.is_empty():
		_left = maxf(_left - delta, 0.0)
		_bar.share = 1.0 - _left / _of
