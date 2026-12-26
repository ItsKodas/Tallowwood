class_name TradeBar
extends Control

# How far I am in one of my trades (Trades), in a line: its name and my level, a bar of how far through the level I am, and what I'm
# making will be once that's settled, if it's better than plain. Only mine: nobody's shown anyone else's.

const WIDE := 270.0
const SIZE := Brush.WORDS - 2
const PAPER := Color("f7ead7")
const PENCIL := Color("5c3524")
const TIP := "%d of %d to level %d. You learn when people buy what you've made."
const TOP := "As good as it gets."

var trade: String
# How good what I'm making will be, or 0 for nothing to say.
var lot := 0:
	set(value):
		if lot != value:
			lot = value
			queue_redraw()
var _learnt := -1.0


func _init(for_trade: String) -> void:
	trade = for_trade
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(WIDE, Brush.capital(SIZE) + 6.0)
	refresh()


func refresh() -> void:
	var now := Trades.learnt(Session.state, Whose.id_of(Session.state, Session.me), trade)
	if now == _learnt:
		return
	_learnt = now
	var level := Trades.level_at(now)
	tooltip_text = TOP if level == Trades.MOST else TIP % [floori(now - Trades.to_reach(level)), roundi(Trades.to_reach(level + 1) - Trades.to_reach(level)), level + 1]
	queue_redraw()


# How far through my level I am, from 0 to 1.
func share() -> float:
	var level := Trades.level_at(_learnt)
	if level == Trades.MOST:
		return 1.0
	return (_learnt - Trades.to_reach(level)) / (Trades.to_reach(level + 1) - Trades.to_reach(level))


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _draw() -> void:
	var base := size.y - 3.0
	var name := "%s %d" % [Trades.NAMES[trade], Trades.level_at(_learnt)]
	Brush.write(self, name, Vector2(0.0, base), Chunky.FAINT, SIZE)
	# As wide whatever the words are, so the bar never moves.
	var room: float = Trades.WORDS.values().reduce(func(most, words): return maxf(most, Brush.words_size(words, -1.0, SIZE).x), 0.0)
	var from := Brush.words_size(name, -1.0, SIZE).x + 8.0
	var to := size.x - room - 8.0
	# A pencilled box on paper, filled as far as this level's gone.
	var high := roundf(Brush.capital(SIZE))
	var box := Rect2(Vector2(roundf(from), roundf(base - high)), Vector2(roundf(maxf(to - from, 10.0)), high))
	draw_rect(box, PAPER)
	draw_rect(Rect2(box.position, Vector2(roundf(box.size.x * share()), box.size.y)), PlainLook.HIGHLIGHT)
	draw_rect(box, PENCIL, false, 2.0)
	if lot > Trades.PLAIN:
		Brush.write(self, Trades.WORDS[lot], Vector2(size.x - room, base), PlainLook.HIGHLIGHT, SIZE)
