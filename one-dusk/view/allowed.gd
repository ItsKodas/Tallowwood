class_name Allowed
extends RefCounted

# Whether the rules allow an action in this part of the day at all. It reads the rules' own tables, so it can't disagree.

static var _phases := {}


static func now(action: String, view: Dictionary) -> bool:
	if _phases.is_empty():
		for table: Dictionary in [World._actions(), Kitchen.actions(), Yard.actions(), Building.actions()]:
			for name in table:
				_phases[name] = table[name].phases
	return not view.over and view.phase in _phases[action]


# Crates, pots, fires and building.
static func work(view: Dictionary) -> bool:
	return not view.over and view.phase in World.WORKING
