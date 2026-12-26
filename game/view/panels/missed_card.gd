class_name MissedCard
extends ChunkyPanel

# When I join: what season it is and what we've got growing, how many people had something of mine while I was away, any level I got to, and the last few things said about me.

signal closed

const WIDTH := 380.0
const TITLE := "While you were away"
const SEASON := "It's %s."
const GROWING := "We've got %s growing."
# Any more than this are "and more".
const MOST_CROPS := 4
const MANY := "%d %s had something of yours."
const SAID := "\"%s\""


# missed is {many, said: [{who, words}], up: {trade: level}, book: what Nadine has to say}, from state.missed, and to_pick says there's a perk to pick (Perks.pick_words). season is from season_words.
# has_present is whether there's a present waiting for me to open.
func _init(missed: Dictionary, to_pick := "", season := "", has_present := false) -> void:
	var rows: Array = [Chunky.label(TITLE, Chunky.TITLE)]
	if season != "":
		rows.append(Chunky.paragraph(season, WIDTH, Brush.WORDS))
	if has_present:
		rows.append(Chunky.paragraph(Christmas.WAITING, WIDTH, Brush.WORDS))
	if missed.get("many", 0) > 0:
		rows.append(Chunky.paragraph(MANY % [missed.many, "person" if missed.many == 1 else "people"], WIDTH, Brush.WORDS))
	for trade: String in missed.get("up", {}):
		rows.append(Chunky.paragraph(Trades.up_words(trade, missed.up[trade]), WIDTH, Brush.WORDS))
	if to_pick != "":
		rows.append(Chunky.paragraph(to_pick, WIDTH, Brush.WORDS))
	var said: Array = missed.get("said", []).duplicate()
	if missed.has("book"):
		said.push_front({"who": Nadine.NAME, "words": missed.book})
	for one: Dictionary in said:
		rows.append(Chunky.stack([Chunky.paragraph(SAID % one.words, WIDTH, Brush.WORDS - 1), Chunky.paragraph(one.who, WIDTH, Brush.WORDS - 1, Chunky.FAINT)], 2))
	var done := ChunkyButton.new([{"words": "Righto"}, {"key": "Esc"}], func() -> void: closed.emit())
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.append(done)
	super(rows, 18.0)


# "It's Winter 5. We've got beetroot and radishes growing."
static func season_words(state: Dictionary) -> String:
	var day := int(state.day)
	var growing: Array = Garden.count(state, func(_cell: Vector2i, soil: Dictionary) -> bool: return Garden.is_planted(soil) and not Garden.is_dead(soil)).keys().map(FieldNotes.name_of)
	if growing.size() > MOST_CROPS:
		growing = growing.slice(0, MOST_CROPS - 1) + ["more"]
	var out := SEASON % Seasons.words(day)
	return out if growing.is_empty() else out + " " + GROWING % FieldNotes.listed(growing)


# What I've missed, or {} if there's nothing to tell.
static func mine(state: Dictionary, me: String) -> Dictionary:
	return state.get("missed", {}).get(Whose.id_of(state, me), {})
