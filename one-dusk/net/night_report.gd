class_name NightReport
extends RefCounted

# The owner's page about an evening, made from a NightLog file. Signs come first, then what they're based on.
# What people wrote is shown without saying who wrote it.

const MAIN_QUESTION := "THE MAIN QUESTION: not counted yet. Did people talk about each other's work without being asked? The mark is 5 remarks from 3 people."
const TOO_FEW := "%s answers are too few to prove anything. Use them to decide what to ask people."
const HOW_FEW := {3: "Three", 4: "Four", 5: "Five"}
const HOST_NAMED := "You were hosting and already know the game, so that may be why. Read what they wrote."
const BAD := "BAD SIGN    "
const COUNT := "COUNT       "
const ASK := "ASK THEM    "
const UNSURE := "CAN'T TELL  "
const ENOUGH_ANSWERS := 3
const TOO_MUCH_WAITING := 0.5
const JOBS := {"grower": "Grower", "cook": "Cook", "fire": "Fire", "builder": "Builder", "yard_boss": "Yard Boss"}
# Everything besides carrying, plating and serving. It's chores as well as decisions, so more isn't better.
const JOB_ACTIONS := {
	"pick": "picked", "chop": "chopped", "open_crock": "opened the crock", "set_board": "set the board", "bell": "rang the bell",
	"load_pot": "filled a pot", "pull_pot": "emptied a pot", "lid": "lid on or off", "stir": "stirred",
	"lay_fire": "laid a fire", "light": "lit a fire", "feed": "fed a fire", "build": "built", "buy": "bought planks", "patch": "patched a tray",
	"answer_radio": "answered the radio", "set_sign": "set the Sign", "park": "parked", "take_order": "took an order",
}
const NOT_COUNTED := "Someone had dropped out by then. A vote from anyone who wasn't there at the end isn't counted, even a yes."
const NOT_WORK := ["ready"]


# {lines, cut_off}. Only whole lines count, and cut_off says if the file ends partway through one.
static func read(path: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	# A power cut can leave the end of a file full of zeros.
	var zeros := bytes.find(0)
	if zeros >= 0:
		bytes = bytes.slice(0, zeros)
	var whole := bytes.rfind("\n".unicode_at(0)) + 1
	var lines := []
	for text in bytes.slice(0, whole).get_string_from_utf8().split("\n", false):
		var json := JSON.new()
		if json.parse(text) == OK and json.data is Dictionary and json.data.has_all(["type", "day"]):
			lines.append(json.data)
	return {"lines": lines, "cut_off": whole < bytes.size() or zeros >= 0}


static func page(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "That file couldn't be opened: %s" % path
	var file := read(path)
	var evening := _gather(file.lines)
	if evening.is_empty():
		return "That file isn't an evening of One Dusk: %s" % path
	evening.cut_off = file.cut_off
	var out: Array[String] = []
	for part in [_heading, _signs, _named, _wrote, _waiting_answers, _vote, _players, _yard_boss, _takings, _owners_own]:
		var lines: Array = part.call(evening)
		if not lines.is_empty():
			out.append("\n".join(lines))
	return "\n\n".join(out) + "\n"


# Everything the page needs, or {} if it isn't an evening. Days that never finished are left out.
static func _gather(lines: Array) -> Dictionary:
	var starts := _of(lines, ["started", "carried_on"])
	if starts.is_empty():
		return {}
	var finished := _of(lines, ["day"])
	var days := finished.map(func(line): return int(line.day))
	var begun := _of(lines, ["did", "idle"]).filter(func(line): return line.get("phase", "prep") in NightLog.PLAYING)
	var evening := {
		"first": starts.front(), "owner": starts.back().owner, "players": {}, "finished": finished, "days": days,
		"unfinished": _unique(begun.map(func(line): return int(line.day)).filter(func(day): return not days.has(day))),
		"carried_on": _of(lines, ["carried_on"]).map(func(line): return int(line.day)),
		"plates": _of(lines, ["served"]).filter(func(line): return days.has(int(line.day))),
		"answers": {}, "vote": {},
	}
	for player in starts.back().players:
		evening.players[player] = {"badge": starts.back().players[player], "actions": {}, "idle": 0.0, "here": 0.0, "left": 0, "plates": 0}
	for line in finished:
		for player in line.here:
			evening.players[player].here += line.here[player]
	for line in lines:
		var who: Dictionary = evening.players.get(line.get("player", ""), {})
		if line.type == "answers":
			evening.answers[line.player] = line
		elif line.type == "vote":
			evening.vote = line
		elif who.is_empty() or not days.has(int(line.day)):
			continue
		elif line.type == "idle":
			who.idle += line.seconds
		elif line.type == "left":
			who.left += 1
		elif line.type == "did" and not line.action in NOT_WORK:
			who.actions[line.action] = who.actions.get(line.action, 0) + 1
	for plate in evening.plates:
		for player in plate.parts_by:
			evening.players[player].plates += 1
	evening.others = evening.answers.values().filter(func(line): return not line.owner)
	return evening


static func _of(lines: Array, types: Array) -> Array:
	return lines.filter(func(line): return line.type in types)


static func _unique(items: Array) -> Array:
	var out := []
	for item in items:
		if not out.has(item):
			out.append(item)
	return out


# The parts of the page, in order. Each returns its lines, or [] to be left out.

static func _heading(evening: Dictionary) -> Array:
	var days: int = evening.days.size()
	var out := [
		"ONE DUSK, EVENING %d" % evening.first.evening,
		"%s. %s, %s finished." % [evening.first.date, _many(evening.players.size(), "player"), _many(days, "day")],
	]
	for day in evening.carried_on:
		out.append("The game was closed and carried on from the start of day %d." % day)
	for day in range(1, evening.first.day):
		out.append("Day %d isn't in this file, so it isn't counted." % day)
	for day in evening.unfinished:
		out.append("Day %d wasn't finished, so it isn't counted." % day)
	if evening.cut_off:
		out.append("The last line of the file was cut off, so the game probably crashed. Everything before it is here.")
	return out


static func _signs(evening: Dictionary) -> Array:
	var out := [MAIN_QUESTION, "", "THE SIGNS (your own answers aren't counted)"]
	var answers: int = evening.others.size()
	if answers < ENOUGH_ANSWERS:
		out.append(UNSURE + "Who tonight depended on. That needs %d answers besides yours, and there %s." % [ENOUGH_ANSWERS, "was 1" if answers == 1 else "were %d" % answers])
	else:
		out.append_array(_name_signs(_count_names(evening), answers, evening.owner))
	out.append_array(_waiting_signs(evening))
	if not evening.vote.is_empty() and evening.players.size() > 1:
		out.append(COUNT + "%d of the other %d wanted another day." % [evening.vote.others_yes, evening.vote.others_yes + evening.vote.others_no])
	if evening.first.evening > 1:
		out.append(UNSURE + "Whether the missing job was felt. Look for it in what people wrote and said.")
	if HOW_FEW.has(answers):
		out.append(TOO_FEW % HOW_FEW[answers])
	return out


# Only the strongest signs count for anything with this few answers. Names at random would look like a good spread.
static func _name_signs(counts: Dictionary, answers: int, owner: String) -> Array:
	var nobody: int = answers - counts.values().reduce(func(a, b): return a + b, 0)
	var said := counts.keys().map(func(name): return "%s %d" % [name, counts[name]]) + (["Nobody %d" % nobody] if nobody > 0 else [])
	var out := [COUNT + "Named: %s." % ", ".join(said)]
	if counts.values().has(answers):
		out.append(BAD + "Everyone named %s." % counts.keys()[0])
	elif nobody * 2 > answers:
		out.append(BAD + "Most people said Nobody.")
	if counts.has(owner) and counts[owner] == counts.values().max():
		out.append(" ".repeat(COUNT.length()) + HOST_NAMED)
	return out


static func _waiting_signs(evening: Dictionary) -> Array:
	var out := []
	if not evening.others.is_empty():
		out.append(COUNT + "Nothing to do: %s." % ", ".join(PrivateAnswers.NOTHING_TO_DO.slice(1).map(func(choice): return "%s %d" % [choice, _how_many_said(evening, choice)])))
	# Only a hint: someone busy talking or chopping has gaps too.
	var waiting: Array = evening.players.keys().filter(func(player): return player != evening.owner and _share_waiting(evening.players[player]) > TOO_MUCH_WAITING)
	if not waiting.is_empty():
		out.append(ASK + "Long gaps for more than half the time: %s. Did it feel like waiting?" % ", ".join(waiting))
		out.append(" ".repeat(ASK.length()) + "Expect nearly everyone to be named here, so it isn't about anyone in particular.")
	return out


static func _share_waiting(who: Dictionary) -> float:
	return who.idle / who.here if who.here > 0.0 else 0.0


# {name: how many of the others named them}, most first. Nobody isn't in it.
static func _count_names(evening: Dictionary) -> Dictionary:
	var counts := {}
	for line in evening.others:
		if line.depended_on != "":
			counts[line.depended_on] = counts.get(line.depended_on, 0) + 1
	var names := counts.keys()
	names.sort_custom(func(a, b): return counts[a] > counts[b] or (counts[a] == counts[b] and a < b))
	var out := {}
	for name in names:
		out[name] = counts[name]
	return out


static func _named(evening: Dictionary) -> Array:
	var out := ["WHO TONIGHT DEPENDED ON, and what they did"]
	var counts := _count_names(evening)
	for name in counts:
		out.append("  %s: %d" % [name, counts[name]])
		out.append_array(_quotes(evening.others.filter(func(line): return line.depended_on == name), "what_they_did", "    "))
	var nobody: Array = evening.others.filter(func(line): return line.depended_on == "")
	if not nobody.is_empty():
		out.append("  Nobody: %d" % nobody.size())
		out.append_array(_quotes(nobody, "what_they_did", "    "))
	var silent: Array = evening.players.keys().filter(func(player): return not evening.answers.has(player))
	if not silent.is_empty():
		out.append("  Didn't answer: %s" % ", ".join(silent))
	return out


# In order of the alphabet, so it doesn't give away who answered first.
static func _quotes(answers: Array, question: String, indent: String) -> Array:
	var wrote := answers.map(func(line): return line[question]).filter(func(text): return text != "")
	wrote.sort()
	return wrote.map(func(text): return "%s\"%s\"" % [indent, text])


static func _wrote(evening: Dictionary) -> Array:
	var quotes := _quotes(evening.others, "remember", "  ")
	return [] if quotes.is_empty() else ["WHAT THEY REMEMBER"] + quotes


static func _waiting_answers(evening: Dictionary) -> Array:
	if evening.others.is_empty():
		return []
	var tally := PrivateAnswers.NOTHING_TO_DO.map(func(choice): return "%s: %d" % [choice, _how_many_said(evening, choice)])
	return ["DID THEY SPEND TIME WITH NOTHING TO DO?", "  " + ", ".join(tally)]


static func _how_many_said(evening: Dictionary, choice: String) -> int:
	return evening.others.filter(func(line): return line.nothing_to_do == choice).size()


static func _vote(evening: Dictionary) -> Array:
	if evening.vote.is_empty():
		return []
	return ["ANOTHER DAY?", "  %d of the other %d said yes. %s" % [
		evening.vote.others_yes, evening.vote.others_yes + evening.vote.others_no,
		"You played one more." if evening.vote.another_day else "It took more than half of everyone, so you stopped there."]
	] + ([] if evening.vote.others_yes + evening.vote.others_no + 1 >= evening.players.size() else ["  " + NOT_COUNTED])


static func _players(evening: Dictionary) -> Array:
	var out := ["WHAT EVERYONE DID", "  " + _row("", "Job", "Waiting", "Job actions", "Hands", "Plates")]
	for player in evening.players:
		var who: Dictionary = evening.players[player]
		var for_the_job: Dictionary = who.actions.duplicate()
		for action in who.actions:
			if not JOB_ACTIONS.has(action):
				for_the_job.erase(action)
		var how_many: int = for_the_job.values().reduce(func(a, b): return a + b, 0)
		var all: int = who.actions.values().reduce(func(a, b): return a + b, 0)
		var name: String = player + (" (you)" if player == evening.owner else "")
		var waiting := "%.1f min, %d%%" % [who.idle / 60.0, roundi(100.0 * _share_waiting(who))]
		out.append("  " + _row(name, _job(who.badge), waiting, str(how_many), str(all - how_many), str(who.plates)))
		out.append("      " + (", ".join(_most_first(for_the_job).map(func(action): return "%s x%d" % [JOB_ACTIONS[action], for_the_job[action]])) if how_many > 0 else "nothing for their job"))
		if who.left > 0:
			out.append("      dropped out %s" % ("once" if who.left == 1 else "%d times" % who.left))
	out.append("  Waiting is every gap of %d seconds or more between things done in the prep and at dusk. Planning out" % Tuning.IDLE_SECONDS)
	out.append("  loud and slow work look the same as waiting, so check it against what people said. Hands is")
	out.append("  carrying, plating and serving. Job actions is everything else, chores and all, and some jobs have")
	out.append("  many more of those, so don't compare people by it. Plates is how many served plates they had a hand in, of %d." % evening.plates.size())
	return out


static func _row(name: String, job: String, waiting: String, for_the_job: String, hands: String, plates: String) -> String:
	return "%s %s %s %s %s %s" % [name.rpad(Looks.NAME_LETTERS + 6), job.rpad(22), waiting.rpad(14), for_the_job.lpad(11), hands.lpad(6), plates.lpad(7)]


static func _job(badge: String) -> String:
	return ", ".join(Array(badge.split("+")).map(func(job): return JOBS.get(job, job)))


static func _most_first(tally: Dictionary) -> Array:
	var names := tally.keys()
	names.sort_custom(func(a, b): return tally[a] > tally[b] or (tally[a] == tally[b] and a < b))
	return names


# They park, talk and plan, so counting plates would make a busy Yard Boss look spare.
static func _yard_boss(evening: Dictionary) -> Array:
	var out := []
	for player in evening.players:
		if evening.players[player].badge == "yard_boss":
			var named: int = _count_names(evening).get(player, 0)
			out.append("WATCH THE YARD BOSS")
			out.append("  %s was the Yard Boss. That job rarely touches a plate, so a low number there isn't a bad sign." % player)
			out.append("  Go by what they did, their waiting, and whether anyone named them: %s." % ("nobody did" if named == 0 else "%s did" % _many(named, "person", "people")))
	return out


static func _takings(evening: Dictionary) -> Array:
	if evening.days.is_empty():
		return []
	var out := ["TAKINGS"]
	for line in evening.finished:
		var plates: Array = evening.plates.filter(func(plate): return plate.day == line.day)
		var right: int = plates.filter(func(plate): return plate.result == "hit").size()
		var patched := "" if line.patches == 0 else " %s patched." % _many(line.patches, "tray")
		out.append("  Day %d: $%d. %s, %d just right.%s %d went hungry and %d drove on." % [
			line.day, line.takings, _many(plates.size(), "plate"), right, patched, line.hungry, line.drove_on])
	out.append("  Each day's crowd is different and everyone gets better as they go, so takings going up or down")
	out.append("  can't tell you whether anyone was missed.")
	return out


static func _owners_own(evening: Dictionary) -> Array:
	var mine: Dictionary = evening.answers.get(evening.owner, {})
	var said: String = evening.vote.get("owner_said", "")
	if mine.is_empty() and said == "":
		return []
	var out := ["YOUR OWN ANSWERS (not counted above)"]
	if not mine.is_empty():
		out.append("  You depended on: %s" % ("nobody" if mine.depended_on == "" else mine.depended_on))
		out.append_array(_quotes([mine], "what_they_did", "    "))
		out.append("  Nothing to do: %s" % mine.nothing_to_do)
		if mine.remember != "":
			out.append("  You remember: \"%s\"" % mine.remember)
	if said != "":
		out.append("  Another day: %s" % said)
	return out


static func _many(number: int, one: String, more := "") -> String:
	return "%d %s" % [number, one if number == 1 else (more if more != "" else one + "s")]
