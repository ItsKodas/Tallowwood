class_name TradeBar
extends Control

# How far I am in one of my trades (Trades), in a line: its name and my level, a bar of how far through the level I am, and what I'm
# making will be once that's settled, if it's better than plain. Only mine: nobody's shown anyone else's.

# It takes whatever's spare on its line, and no more than this has to be: a strip has to fit the smallest window (UiSize.LEAST_ROOM).
const LEAST := 124.0
# With less room than this for the bar itself, there's only the words.
const LEAST_BAR := 12.0
const SIZE := Brush.WORDS - 2
const TIP := "%d of %d to level %d. You learn when people buy meals you've made."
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
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(LEAST, Brush.capital(SIZE) + 6.0)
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
	# A dark groove, filled as far as this level's gone.
	if to - from >= LEAST_BAR:
		var high := roundf(Brush.capital(SIZE))
		var box := Rect2(Vector2(roundf(from), roundf(base - high)), Vector2(roundf(to - from), high))
		draw_rect(box, Brush.DARK.darkened(0.5))
		draw_rect(Rect2(box.position, Vector2(roundf(box.size.x * share()), box.size.y)), PlainLook.HIGHLIGHT)
		draw_rect(box, PlainLook.FAINT.darkened(0.35), false, 2.0)
	if lot > Trades.PLAIN:
		Brush.write(self, Trades.WORDS[lot], Vector2(size.x - room, base), PlainLook.HIGHLIGHT, SIZE)
