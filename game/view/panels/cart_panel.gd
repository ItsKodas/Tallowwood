class_name CartPanel
extends ChunkyPanel

# Where to, for whoever's getting in the ore cart when there's more than the one other place it goes (see Landings), or when they've something to
# send up in it.

signal closed
signal picked(to: Vector2i)
signal sent

const ASK := "Ore cart: where to?"
const STEPS := "%d m in, %s"
const OUT := "Back out to the yard"
const SEND := "Send it up"
const MOST_HIGH := 330.0

var from: Vector2i


func _init(at: Vector2i) -> void:
	from = at
	var state := Session.state
	var rows := GridContainer.new()
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 14)
	rows.add_theme_constant_override("v_separation", 6)
	for stop in Landings.stops(state):
		if stop == from:
			continue
		var name := Landings.called(state, stop)
		var steps := OUT if stop == Landings.MOUTH else STEPS % [Landings.steps_in(state, stop), Layers.NAMES[Mine.layer(stop)]]
		var go := ChunkyButton.new([{"words": name.left(1).to_upper() + name.substr(1)}], func(): picked.emit(stop))
		go.size_flags_horizontal = Control.SIZE_FILL
		rows.add_child(go)
		rows.add_child(Chunky.label(steps, Brush.WORDS, Chunky.FAINT))
	# What I'm carrying goes up without me (Perks.SEND_UP).
	if can_send(state, from):
		var goods := Miners.to_send(state.people[Session.me])
		var send := ChunkyButton.new([{"words": SEND}], func(): sent.emit())
		send.size_flags_horizontal = Control.SIZE_FILL
		rows.add_child(send)
		rows.add_child(Chunky.label(", ".join(goods.keys().map(func(item: String) -> String: return "%d %s" % [goods[item], Things.ITEMS[item].name.to_lower()])) + ", once a day", Brush.WORDS, Chunky.FAINT))
	var list := ChunkyScroll.new(rows)
	list.at_most = MOST_HIGH
	var no := ChunkyButton.new([{"words": "Stay here"}, {"key": "Esc"}], func(): closed.emit())
	super([Chunky.label(ASK, Chunky.TITLE), list, no])


# Whether I've ore on me to send up from here.
static func can_send(state: Dictionary, at: Vector2i) -> bool:
	return Miners.can_send(state, Session.me, at) and not Miners.to_send(state.people[Session.me]).is_empty()
