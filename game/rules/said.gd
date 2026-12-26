class_name Said
extends RefCounted

# What people have said lately, so nobody hears the same line again for a good while. state.said is {a line's number: when it was
# last said}, in hours since the first day. It's the crew's, kept in the save. A line's number comes from its words before any
# names are put in, so the same one with another name in it still counts.

# Said longer ago than this, it's as good as new.
const LATELY := 25.0 * 24.0
# How often something about right now is said over something that could come up any time, while there's both.
const ABOUT_NOW := 0.5
# With nothing new left, it's one of this share of them, from longest ago.
const OLDEST := 0.34
# And with other lines to turn to by then, how often it's one of those.
const TURNS_ELSEWHERE := 0.5


static func now(state: Dictionary) -> float:
	return state.day * 24.0 + state.hour


# One line, or null when nothing fits. lines is {what has to be true: [lines]}, an Array of lines that are always true, or an Array
# of pieces with what has to be true in when. Each has to be true of every one of these facts (TrueNow.facts): a talk that goes on
# for a while is given now's and a little later's. A line's a string, or anything key_of knows. or_else is more lines, to mix in
# once all of these have been said lately.
static func choose(said: Dictionary, at: float, lines: Variant, facts: Array, luck: RandomNumberGenerator, or_else: Variant = null) -> Variant:
	var fitting := []
	var fresh := []
	var fresh_now := []
	for one: Array in _with_when(lines):
		if not facts.all(func(are: Dictionary) -> bool: return TrueNow.fits(one[0], are)):
			continue
		fitting.append(one[1])
		if at - said.get(key_of(one[1]), -INF) >= LATELY:
			(fresh_now if TrueNow.is_about_now(one[0]) else fresh).append(one[1])
	if not fresh_now.is_empty() and (fresh.is_empty() or luck.randf() < ABOUT_NOW):
		fresh = fresh_now
	if fresh.is_empty() and or_else != null and (fitting.is_empty() or luck.randf() < TURNS_ELSEWHERE):
		return choose(said, at, or_else, facts, luck)
	if fresh.is_empty():
		fitting.sort_custom(func(a, b): return said.get(key_of(a), -INF) < said.get(key_of(b), -INF))
		fresh = fitting.slice(0, ceili(fitting.size() * OLDEST))
	return null if fresh.is_empty() else fresh[luck.randi() % fresh.size()]


# [[what has to be true, line]] for every line.
static func _with_when(lines: Variant) -> Array:
	if lines is Array:
		return lines.map(func(line): return [line.get("when", "") if line is Dictionary else "", line])
	var out := []
	for when: String in lines:
		for line: Variant in lines[when]:
			out.append([when, line])
	return out


# A string goes by its words, a piece of a talk by its id, and a few lines said back and forth by the first.
static func key_of(line: Variant) -> int:
	return hash(line.id if line is Dictionary else line[0] if line is Array else line)


# On every PC. What was said too long ago to matter goes, so it only ever holds LATELY's worth.
static func apply(to: Dictionary, keys: Array, at: float) -> void:
	var said: Dictionary = to.get_or_add("said", {})
	for key: int in keys:
		said[key] = at
	for key: int in said.keys():
		if at - said[key] >= LATELY:
			said.erase(key)


# A save from before this has said nothing yet, and a broken one's is mended.
static func drop_bad(state: Dictionary) -> void:
	var was: Variant = state.get("said")
	state.said = {}
	if was is Dictionary:
		for key in was:
			if key is int and was[key] is float and was[key] <= now(state):
				state.said[key] = was[key]
