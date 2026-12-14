class_name YardWords
extends RefCounted

# What vehicles and the people in them are called. Two that look the same are told apart by the Sign, which stands
# past the high end of the row.

const SEATS := ["driver", "passenger"]


# "the blue ute"
static func vehicle(vehicle: Dictionary, view: Dictionary) -> String:
	return "Col's semi" if vehicle.col else "the " + _look(vehicle) + _which(vehicle, view)


# "the driver of the blue ute". Col is just Col.
static func who(diner: Dictionary, view: Dictionary) -> String:
	var theirs := vehicle_of(diner, view)
	if theirs.col:
		return "Col"
	return "the %s %s %s" % [seat(diner, view), "of" if seat(diner, view) == SEATS[0] else "in", vehicle(theirs, view)]


# "Blue ute, driver", for the top of a ticket. The seat only matters if there are two.
static func heading(diner: Dictionary, view: Dictionary) -> String:
	var out := vehicle(vehicle_of(diner, view), view).trim_prefix("the ")
	if together(diner.vehicle, view).size() > 1:
		out += ", " + seat(diner, view)
	return out.left(1).to_upper() + out.substr(1)


static func seat(diner: Dictionary, view: Dictionary) -> String:
	return SEATS[mini(together(diner.vehicle, view).find_custom(func(other): return other.id == diner.id), SEATS.size() - 1)]


# Their own words, and anything anyone could see. Never what's behind the words.
static func order(diner: Dictionary) -> String:
	var out := PackedStringArray(["The bell's holding their order." if diner.says == "" else "“%s”" % diner.says])
	if diner.bench:
		out.append("Sitting at a bench.")
	if diner.patience < DinerSigns.SOON_SECONDS:
		out.append("Getting fed up.")
	return " ".join(out)


static func together(vehicle_id: int, view: Dictionary) -> Array:
	return view.yard.diners.filter(func(diner): return diner.vehicle == vehicle_id)


static func vehicle_of(diner: Dictionary, view: Dictionary) -> Dictionary:
	return find(view.yard.vehicles, diner.vehicle)


static func find(things: Array, id: int) -> Variant:
	var found := things.filter(func(thing): return thing.id == id)
	return null if found.is_empty() else found[0]


static func _look(vehicle: Dictionary) -> String:
	return "%s %s" % [VehicleLook.CAB_NAMES[vehicle.id % VehicleLook.CAB_NAMES.size()], vehicle.kind]


static func _which(vehicle: Dictionary, view: Dictionary) -> String:
	var twins: Array = view.yard.vehicles.filter(func(other): return other.id != vehicle.id and not other.col and _look(other) == _look(vehicle))
	if twins.is_empty() or vehicle.square == 0:
		return ""
	return " nearer the Sign" if twins.all(func(other): return other.square < vehicle.square) else " further from the Sign"
