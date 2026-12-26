class_name TownWords
extends RefCounted

# Everything the stop hears about Tallowwood: who rang Wal, who went to town, what came back, what's new at Bert's, and who
# found what. Each line is worked out here, so it can be checked without a window. Where each shows is Main's (_on_changed),
# the morning card's and the selection card's.

# Where Wal goes from the stop, in a sentence.
const THERE := {Town.IN_TOWN: "town", Mine.IN_MINE: "the mine"}
const COMING := "%s rang Wal's Cabs for %s. The cab's on its way."
const LEAVING := "Wal's leaving for %s in 10 seconds."
const LEFT := "%s went to %s."
const WAL := "Wal: %s"
# What Wal says to each of us once, on the way to town.
const OF_MINE := "Wal: There's an old mine out at Hollow Hill. First run out there's on me."
const BACK := "%s's back from town"
const ALL_BACK := "%s are back from town."
const BACK_FROM_MINE := "%s's back from the mine."
const ALL_BACK_FROM_MINE := "%s are back from the mine."
# A cab home names what this many riders bought; anyone else is in one line with the rest.
const MOST_BUYERS := 3
const AT_BERTS := "Bert's got %s in."
const TOWN_NEWS := "Wal's Cabs runs to Tallowwood now. Ring him from your phone."
const FOUND_BY := "Found by %s"
const PALLET := "From town: %s"
# Who's in town or at the mine, for someone who's just joined.
const JOIN := "%s %s. Ring Wal's Cabs on your phone to %s."
const JOIN_WAITING := "%s %s. Wal's cab is waiting by the highway."
const JOIN_LATE := "%s %s. It's too late to ring for a cab there today."
const AT := {Town.IN_TOWN: "in town", Mine.IN_MINE: "at the mine"}
# For whoever's in bed: who's keeping the night from going faster, all in one place or not. And for them: that the rest are in bed.
const STILL := "%s still %s."
const STILL_OUT := "%s still out."
const IN_BED := "%s gone to bed."
# A list of things names this many kinds, then how many more.
const MOST_THINGS := 2
# What Ray, Col or Dot remember, said as their hello: to whoever placed the order, and to anyone else.
const YOU_GOT := "You got %s off me. All good with it?"
const MATE_GOT := "Your mate %s got %s off me."


# Up to three names, then how many others: "Sam", "Sam and Jo", "Sam, Jo and Kim", "Sam, Jo, Kim and 7 others".
static func names(list: Array) -> String:
	if list.is_empty():
		return ""
	if list.size() == 1:
		return list[0]
	if list.size() <= 3:
		return "%s and %s" % [", ".join(list.slice(0, -1)), list[-1]]
	var others := list.size() - 3
	return "%s and %d %s" % [", ".join(list.slice(0, 3)), others, "other" if others == 1 else "others"]


# Who's still out, and where, or "" if nobody is.
static func still_out(in_state: Dictionary) -> String:
	var who := Homestead.still_out(in_state)
	if who.is_empty():
		return ""
	var where := Homestead.where_of(in_state, who[0])
	var are := names(who) + ("'s" if who.size() == 1 else " are")
	if AT.has(where) and who.all(func(name): return Homestead.where_of(in_state, name) == where):
		return STILL % [are, AT[where]]
	return STILL_OUT % are


# Everyone at the stop has gone to bed.
static func in_bed(who: Array) -> String:
	return IN_BED % (names(who) + ("'s" if who.size() == 1 else " have"))


# What a taxi change says to me, where I am, or "" when it's not for me. Lines go to the players each is about: the cab coming
# and leaving to everyone at the stop who isn't in it, and who went where to everyone but them. Wal's cab pulling up, getting to
# town and getting home have no line here: the strip and the ride say them, and getting home has home_lines().
static func taxi(change: Dictionary, me: String, where := Town.STOP) -> String:
	var riders: Array = change.get("riders", [])
	var is_out: bool = change.get("cab", "") == "out"
	var there: String = THERE.get(change.get("to", ""), THERE[Town.IN_TOWN])
	match change.get("what", ""):
		"coming":
			return COMING % [change.by, there] if where == Town.STOP and change.get("by", "") != me else ""
		"leaving":
			return LEAVING % there if is_out and where == Town.STOP and not me in riders else ""
		"left":
			return LEFT % [names(riders), there] if is_out and not riders.is_empty() and not me in riders else ""
	return ""


# What someone's brought home, said to friends at the stop as they get out of the cab. trip is {carried, coming}, each
# {item: count}: what came home in their bag, and what's on tomorrow's town pallet.
static func back(name: String, trip: Dictionary) -> String:
	var carried: Dictionary = trip.get("carried", {})
	var coming: Dictionary = trip.get("coming", {})
	var out := BACK % name
	# With more than MOST_THINGS kinds coming too, a kind left over in the bag is counted, not named, so the line fits News.
	if not carried.is_empty():
		out += " with " + things(carried, coming.size() <= MOST_THINGS)
	out += "."
	if not coming.is_empty():
		var some := things(coming, false)
		var many: bool = coming.values().reduce(func(sum, count): return sum + count, 0) > 1 or TownStock.is_plural(coming.keys()[0])
		out += " %s%s coming tomorrow." % [some.left(1).to_upper() + some.substr(1), " are" if many else "'s"]
	return out


# Everything said as a cab gets home, at most four lines, as News shows no more: a back() line for each of the first
# MOST_BUYERS riders who bought something, then one line for everyone else, by name. trips is {name: {carried, coming}}.
# from is {name: where they were}: anyone from the mine has a line of their own, in place of the last buyer's.
static func home_lines(all: Array, trips: Dictionary, from := {}) -> Array:
	var miners := all.filter(func(name): return from.get(name, "") == Mine.IN_MINE)
	var riders := all.filter(func(name): return not name in miners)
	var buyers := riders.filter(func(name): return not trips.get(name, {}).get("carried", {}).is_empty() or not trips.get(name, {}).get("coming", {}).is_empty())
	var told := buyers.slice(0, MOST_BUYERS if miners.is_empty() else MOST_BUYERS - 1)
	var out := told.map(func(name): return back(name, trips[name]))
	var rest := riders.filter(func(name): return not name in told)
	if rest.size() == 1:
		out.append(back(rest[0], {}))
	elif rest.size() > 1:
		out.append(ALL_BACK % names(rest))
	if not miners.is_empty():
		out.append((ALL_BACK_FROM_MINE if miners.size() > 1 else BACK_FROM_MINE) % names(miners))
	return out


# Things in the order they came, each kind once with how many, from {item: count}: "a neon star", "2 neon stars and some
# tomato seeds", "an old bowser, a cream can and 3 more things". A plural kind counts once among the more things. With
# names_one_left, one kind left over is named instead: "a radio, a day pack and some tomato seeds". back() names it only in
# what's carried, so a line with three kinds each way still fits News.
static func things(counts: Dictionary, names_one_left := true) -> String:
	var kinds: Array = counts.keys()
	var parts: Array = kinds.slice(0, MOST_THINGS).map(func(item): return _some(item, counts[item]))
	var rest: Array = kinds.slice(MOST_THINGS)
	if rest.size() == 1 and names_one_left:
		parts.append(_some(rest[0], counts[rest[0]]))
	elif not rest.is_empty():
		var more: int = rest.reduce(func(sum, item): return sum + (1 if TownStock.is_plural(item) else counts[item]), 0)
		parts.append("%d more %s" % [more, "thing" if more == 1 else "things"])
	if parts.size() == 1:
		return parts[0]
	return "%s and %s" % [", ".join(parts.slice(0, -1)), parts[-1]]


# "a neon star", or "2 neon stars". A plural kind is "some tomato seeds" however many.
static func _some(item: String, many: int) -> String:
	if many == 1 or TownStock.is_plural(item):
		return TownStock.a(item)
	var words := TownStock.the(item).trim_prefix("the ")
	if words.ends_with("leaf"):
		words = words.trim_suffix("leaf") + "leaves"
	elif words.ends_with("ch") or words.ends_with("sh") or words.ends_with("s") or words.ends_with("x"):
		words += "es"
	else:
		words += "s"
	return "%d %s" % [many, words]


# Under a find's name on its card: who bought it in town. "" for anything that isn't a find, or one nobody's found.
static func found_by(in_state: Dictionary, item: String) -> String:
	if not TownStock.is_find(item):
		return ""
	var by: String = in_state.get("town", {}).get("found", {}).get(item, {}).get("by", "")
	return FOUND_BY % by if by != "" else ""


# On a town pallet's card: who bought what's on it.
static func pallet(buyers: Array) -> String:
	return PALLET % names(buyers) if not buyers.is_empty() else Pages.BUSINESSES[TownTrade.FROM].name


# The morning card's line when Bert's put new finds out: how many, not what, so there's still something to find in town.
static func at_berts(items: Array) -> String:
	return AT_BERTS % ("a new thing" if items.size() == 1 else "%d new things" % items.size())


# What a keeper remembers, said to me: the last order from their shop, who placed it and its dearest thing. "" with nothing
# remembered, when they're not one of us now, or when it was more than TownStock.REMEMBERS days ago.
static func remembers(in_state: Dictionary, shop: String, me: String) -> String:
	var one: Variant = in_state.get("town", {}).get("remembers", {}).get(shop)
	if not one is Dictionary or not in_state.get("people", {}).has(one.by) or in_state.day - one.day > TownStock.REMEMBERS:
		return ""
	if one.by == me:
		return YOU_GOT % TownStock.the(one.item)
	return MATE_GOT % [one.by, TownStock.the(one.item)]


# The morning card's line, once, the first morning there's a town to go to.
static func town_news() -> String:
	return TOWN_NEWS


# For someone who's just joined while friends are away somewhere: how to join them, that Wal's cab is waiting already (and can't be
# rung), or that he's stopped going there today.
static func join_note(friends: Array, hour: float, cab_waits := false, place := Town.IN_TOWN) -> String:
	if friends.is_empty():
		return ""
	var who := names(friends) + (" are" if friends.size() > 1 else "'s")
	if cab_waits:
		return JOIN_WAITING % [who, AT[place]]
	if hour >= Taxi.RANKS[place].rings_until:
		return JOIN_LATE % [who, AT[place]]
	return JOIN % [who, AT[place], "join them" if friends.size() > 1 else "go too"]
