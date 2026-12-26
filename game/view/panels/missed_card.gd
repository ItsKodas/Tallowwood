class_name MissedCard
extends ChunkyPanel

# When I join: how many people had something of mine while I was away, any level I got to, and the last few things said about me.

signal closed

const WIDTH := 380.0
const TITLE := "While you were away"
const MANY := "%d %s had something of yours."
const SAID := "\"%s\""


# missed is {many, said: [{who, words}], up: {trade: level}, book: what Nadine has to say}, from state.missed, and to_pick says there's a perk to pick (Perks.pick_words).
func _init(missed: Dictionary, to_pick := "") -> void:
	var rows: Array = [Chunky.label(TITLE, Chunky.TITLE)]
	if missed.many > 0:
		rows.append(Chunky.paragraph(MANY % [missed.many, "person" if missed.many == 1 else "people"], WIDTH, Brush.WORDS))
	for trade: String in missed.get("up", {}):
		rows.append(Chunky.paragraph(Trades.up_words(trade, missed.up[trade]), WIDTH, Brush.WORDS))
	if to_pick != "":
		rows.append(Chunky.paragraph(to_pick, WIDTH, Brush.WORDS))
	var said: Array = missed.said.duplicate()
	if missed.has("book"):
		said.push_front({"who": Nadine.NAME, "words": missed.book})
	for one: Dictionary in said:
		rows.append(Chunky.stack([Chunky.paragraph(SAID % one.words, WIDTH, Brush.WORDS - 1), Chunky.paragraph(one.who, WIDTH, Brush.WORDS - 1, Chunky.FAINT)], 2))
	var done := ChunkyButton.new([{"words": "Righto"}, {"key": "Esc"}], func() -> void: closed.emit())
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.append(done)
	super(rows, 18.0)


# What I've missed, or {} if there's nothing to tell.
static func mine(state: Dictionary, me: String) -> Dictionary:
	return state.get("missed", {}).get(Whose.id_of(state, me), {})
