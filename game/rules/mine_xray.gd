class_name MineXray
extends RefCounted

# Everything there is in the hill's rock, whether it shows yet or not, for the console's xray: each deposit, quartz too, and each hollow nobody's broken
# into. It's only ever on this PC, and it's off again once the game's left (see Mine.use). XrayLook shows it in the mine and MineMap on the map.
# Crumbly rock isn't here, as that's only rock.

# Deposits' own kinds, and then these.
const OLD := Deposits.KINDS
const CAVERN := OLD + 1
const COAL := CAVERN + 1
const KINDS: Array[int] = [CAVERN, OLD, Deposits.COPPER, Deposits.IRON, Deposits.EGG, Deposits.QUARTZ, COAL]
const COLOURS := {
	Deposits.COPPER: Color("ff8a2a"), Deposits.EGG: Color("ff5fb0"), Deposits.QUARTZ: Color("ffffff"), OLD: Color("ffe14a"), CAVERN: Color("4ab4ff"),
	Deposits.IRON: Color("e0342a"), COAL: Color("9a5cff"),
}
const NAMES := {
	Deposits.COPPER: "Copper, orange", Deposits.EGG: "Thunder eggs, pink", Deposits.QUARTZ: "Quartz, white", OLD: "Old tunnels and pockets, yellow",
	CAVERN: "Caverns, blue", Deposits.IRON: "Iron, red", COAL: "Coal, purple",
}

static var is_on := false
static var _found := {}
# A box round all of that.
static var _round := Rect2i()
static var _found_at := -1
static var _found_in := -1
# {block: [its rock, {kind: its tiles}]}, so a tile dug out only has its own block looked at again.
static var _blocks := {}


# {kind: {tile: true}}, in all the hill that's been made so far.
static func found() -> Dictionary:
	if _found_at == Mine.changes:
		return _found
	_found_at = Mine.changes
	if _found_in != Mine.which:
		_found_in = Mine.which
		_blocks.clear()
		_round = Rect2i()
		for kind in KINDS:
			_found[kind] = {}
	for block: Vector2i in Mine._hill:
		var rock: PackedByteArray = Mine._hill[block]
		if _blocks.has(block):
			if _blocks[block][0] == rock:
				continue
			for kind in KINDS:
				for cell in _blocks[block][1][kind]:
					_found[kind].erase(cell)
		_blocks[block] = [rock.duplicate(), _in_block(block, rock)]
		for kind in KINDS:
			for cell: Vector2i in _blocks[block][1][kind]:
				_found[kind][cell] = true
				var tile := Rect2i(cell, Vector2i.ONE)
				_round = _round.merge(tile) if _round.has_area() else tile
	return _found


static func _in_block(block: Vector2i, rock: PackedByteArray) -> Dictionary:
	var out := {Deposits.COPPER: [], Deposits.IRON: [], Deposits.EGG: [], Deposits.QUARTZ: []}
	for first in Hill.deposits_in(block, rock):
		var byte := Hill.kind_at(Mine._hill, first)
		out[Deposits.kind_of(byte)].append_array(Plot.cells(Deposits.tiles(first, byte)))
	out[OLD] = Hill.tiles_of(block, rock, Hill.HOLLOW)
	out[CAVERN] = Hill.tiles_of(block, rock, Hill.CAVERN)
	out[COAL] = Hill.tiles_of(block, rock, Hill.COAL)
	return out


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
