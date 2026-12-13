class_name KnownMisses
extends RefCounted

# What's wrong with a list of known misses, if anything. Each maps a missed target's name to what it measured.
# A new miss is wrong, so is a worse one, and so is one that's been fixed: take it off the list.
static func surprises(missed: Dictionary, known: Dictionary, less_is_worse := false) -> Array:
	var out := []
	for name in missed:
		if not known.has(name):
			out.append("new: %s at %s" % [name, missed[name]])
		elif (known[name] - missed[name] if less_is_worse else missed[name] - known[name]) > Tuning.TOLERANCE:
			out.append("worse: %s at %s, was %s" % [name, missed[name], known[name]])
	for name in known:
		if not missed.has(name):
			out.append("fixed: " + name)
	return out
