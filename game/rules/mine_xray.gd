class_name MineXray
extends RefCounted

# Everything there is in the hill's rock that nobody's been told of, for the console's xray: each deposit, quartz too, and each hollow nobody's broken
# into. It's only ever on this PC, and it's off again once the game's left (see Mine.use). XrayLook shows it in the mine and MineMap on the map.
# Crumbly rock isn't here, as that's only rock.

# Deposits' own kinds, and then these.
const OLD := Deposits.KINDS
const CAVERN := OLD + 1
const KINDS: Array[int] = [CAVERN, OLD, Deposits.COPPER, Deposits.EGG, Deposits.QUARTZ]
const COLOURS := {
	Deposits.COPPER: Color("ff8a2a"), Deposits.EGG: Color("ff5fb0"), Deposits.QUARTZ: Color("ffffff"), OLD: Color("ffe14a"), CAVERN: Color("4ab4ff"),
}
const NAMES := {
	Deposits.COPPER: "Copper, orange", Deposits.EGG: "Thunder eggs, pink", Deposits.QUARTZ: "Quartz, white", OLD: "Old tunnels and pockets, yellow",
	CAVERN: "Caverns, blue",
}

static var is_on := false
static var _found := {}
# A box round all of that.
static var _round := Rect2i()
static var _found_at := -1


# {kind: {tile: true}}, in all the hill that's been made so far.
static func found() -> Dictionary:
	if _found_at == Mine.changes:
		return _found
	_found_at = Mine.changes
	_found = {}
	for kind in KINDS:
		_found[kind] = {}
	for block: Vector2i in Mine._hill:
		var rock: PackedByteArray = Mine._hill[block]
		for first in Hill.deposits_in(block, rock):
			var byte := Hill.kind_at(Mine._hill, first)
			for cell in Plot.cells(Deposits.tiles(first, byte)):
				_found[Deposits.kind_of(byte)][cell] = true
		for cell in Hill.tiles_of(block, rock, Hill.HOLLOW):
			_found[OLD][cell] = true
		for cell in Hill.tiles_of(block, rock, Hill.CAVERN):
			_found[CAVERN][cell] = true
	_round = Rect2i()
	for kind in KINDS:
		for cell: Vector2i in _found[kind]:
			var tile := Rect2i(cell, Vector2i.ONE)
			_round = _round.merge(tile) if _round.has_area() else tile
	return _found


# How many of each there are, {kind: how many}. Tiles side by side are all one, as two of anything are never that close.
static func counts() -> Dictionary:
	var out := {}
	var all := found()
	for kind in KINDS:
		var left: Dictionary = all[kind].duplicate()
		out[kind] = 0
		while not left.is_empty():
			out[kind] += 1
			var next: Array[Vector2i] = [left.keys()[0]]
			left.erase(next[0])
			while not next.is_empty():
				var cell: Vector2i = next.pop_back()
				for way: Vector2i in Plot.SIDES:
					if left.erase(cell + way):
						next.append(cell + way)
	return out


# A box grown to have all of it inside too.
static func reach(box: Rect2i) -> Rect2i:
	found()
	return box.merge(_round) if _round.has_area() else box
