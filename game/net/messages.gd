class_name Messages
extends RefCounted

# Every message between PCs, with its limits: one byte for the kind, then its fields.
# hello and refused must stay first and keep "version" and "why", so an old build can be told it's old.

const FROM_HOST := "host"
const FROM_PLAYER := "player"
const MOST_DEPTH := 8
# What someone can be seen doing.
const THINKS := "thinks"
# Sent as where they are in this list, so new ones only ever go on the end.
const WORK := ["", "axe", "pickaxe", "scythe", "hammer", THINKS, "hoe", "knife", "mill", "mill_back", "spanner", "bellows", "mallet", "saw"]
# Taking scrap apart, working a furnace, tapping at an anvil and making things at a bench, which are heard as well as seen.
const METAL := ["spanner", "bellows", "mallet", "saw"]
# Turning a hand mill's handle, which every PC shows by turning its top stone: clockwise seen from above, or the other way.
const MILLING := ["mill", "mill_back"]
# A whole land floored, roofed and walled all over unpacks to about 3.3 MB, and a full crate on every tile to about
# 4.2 MB. Squeezed, they're under 64 KB. A land of mixed crates everywhere squeezes less well, to about 200 KB, so the
# welcome can be up to 1 MB squeezed. The host won't send a welcome that's more than either (see is_too_big). The mine's hill can grow far
# past that, so all but the way in comes after it, in "hill" messages.
const MOST_UNSQUEEZED_BYTES := 16777216
const SQUEEZED_HEADER_BYTES := 5
# What the welcome carries besides the land.
const WELCOME_ROOM := 4096
const KINDS := {
	"hello": {"from": [FROM_PLAYER], "fields": {"version": TYPE_STRING}, "most_bytes": 1024, "per_second": 2},
	"refused": {"from": [FROM_HOST], "fields": {"why": TYPE_STRING}, "most_bytes": 512},
	"here": {"from": [FROM_PLAYER, FROM_HOST], "fields": {}, "most_bytes": 16, "per_second": 10},
	"request": {"from": [FROM_PLAYER], "fields": {"action": TYPE_STRING, "args": TYPE_DICTIONARY}, "most_bytes": 2048, "per_second": 30},
	"place": {"from": [FROM_PLAYER], "fields": {"position": TYPE_VECTOR2, "facing": TYPE_FLOAT, "held": TYPE_STRING, "work": TYPE_STRING, "moves": TYPE_INT}, "most_bytes": 192, "per_second": 60, "latest_only": true},
	"welcome": {"from": [FROM_HOST], "fields": {"player": TYPE_STRING, "position": TYPE_VECTOR2, "facing": TYPE_FLOAT, "state": TYPE_DICTIONARY, "party": TYPE_STRING, "steam_host": TYPE_STRING, "is_new": TYPE_BOOL}, "most_bytes": 1048576, "squeezed": true},
	"changes": {"from": [FROM_HOST], "fields": {"changes": TYPE_ARRAY}, "most_bytes": 131072, "squeezed": true},
	"answer": {"from": [FROM_HOST], "fields": {"action": TYPE_STRING, "why": TYPE_STRING}, "most_bytes": 1024},
	"places": {"from": [FROM_HOST], "fields": {"places": TYPE_PACKED_FLOAT32_ARRAY}, "most_bytes": 4096, "latest_only": true},
	"traffic": {"from": [FROM_HOST], "fields": {"vehicles": TYPE_PACKED_FLOAT32_ARRAY, "people": TYPE_PACKED_FLOAT32_ARRAY, "grills": TYPE_PACKED_FLOAT32_ARRAY, "rings": TYPE_PACKED_FLOAT32_ARRAY, "doors": TYPE_PACKED_FLOAT32_ARRAY}, "most_bytes": 16384, "latest_only": true},
	# What's said at the door. See Door.
	"door": {"from": [FROM_HOST], "fields": {"salt": TYPE_STRING}, "most_bytes": 128},
	"knock": {"from": [FROM_PLAYER], "fields": {"kind": TYPE_STRING, "proof": TYPE_STRING}, "most_bytes": 256, "per_second": 2},
	# Whether the host's game is invite only. See Session.is_invite_only.
	"invite_only": {"from": [FROM_HOST], "fields": {"on": TYPE_BOOL}, "most_bytes": 64},
	# How long a message takes there and back: the host asks with a number, and it comes straight back. Then everyone hears
	# {player: thousandths of a second} and who the host is. See Session.latency_of.
	"ping": {"from": [FROM_HOST], "fields": {"id": TYPE_INT}, "most_bytes": 64},
	"pong": {"from": [FROM_PLAYER], "fields": {"id": TYPE_INT}, "most_bytes": 64, "per_second": 5},
	"latencies": {"from": [FROM_HOST], "fields": {"host": TYPE_STRING, "of": TYPE_DICTIONARY}, "most_bytes": 1024},
	# The host's taken them out of the game. See Session.kick.
	"kicked": {"from": [FROM_HOST], "fields": {}, "most_bytes": 16},
	# {name: what they're doing} for the staff who are on. See Doings.
	"doings": {"from": [FROM_HOST], "fields": {"of": TYPE_DICTIONARY}, "most_bytes": 1024, "latest_only": true},
	# Some more of the mine's hill for whoever's just come in, which layers it's in, and what's in its old shafts, with whether that's the last of it. They say
	# they've got each. See Session._send_hills.
	"hill": {"from": [FROM_HOST], "fields": {"hill": TYPE_DICTIONARY, "layers": TYPE_DICTIONARY, "old": TYPE_DICTIONARY, "deposits": TYPE_DICTIONARY, "is_last": TYPE_BOOL}, "most_bytes": 262144, "squeezed": true},
	"got_hill": {"from": [FROM_PLAYER], "fields": {}, "most_bytes": 16, "per_second": 60},
}
# A planned move's box is a Rect2i, and the builds it saw a PackedInt32Array, so 400 of them fit in one request.
const PLAIN_TYPES := [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_RECT2I, TYPE_PACKED_INT32_ARRAY]


static func pack(kind: String, body: Dictionary) -> PackedByteArray:
	var bytes := PackedByteArray([KINDS.keys().find(kind)])
	var fields := var_to_bytes(body)
	if KINDS[kind].get("squeezed", false):
		bytes.resize(SQUEEZED_HEADER_BYTES)
		bytes.encode_u32(1, fields.size())
		fields = fields.compress(FileAccess.COMPRESSION_ZSTD)
	bytes.append_array(fields)
	return bytes


# Whether this, with up to WELCOME_ROOM more, is more than whoever it's sent to would open.
static func is_too_big(kind: String, body: Dictionary) -> bool:
	var bytes := pack(kind, body)
	var is_squeezed: bool = KINDS[kind].get("squeezed", false)
	return bytes.size() > KINDS[kind].most_bytes - WELCOME_ROOM or (
		is_squeezed and bytes.decode_u32(1) > MOST_UNSQUEEZED_BYTES - WELCOME_ROOM)


# True if the host would accept it, so an honest mistake is caught before it's sent.
static func fits(kind: String, body: Dictionary) -> bool:
	return _is_whole(kind, body) and _is_plain(body, MOST_DEPTH) and pack(kind, body).size() <= KINDS[kind].most_bytes


# "" for anything this sender may not send, or that's too long to open.
static func kind_of(bytes: PackedByteArray, from: String) -> String:
	if bytes.is_empty() or bytes[0] >= KINDS.size():
		return ""
	var kind: String = KINDS.keys()[bytes[0]]
	return kind if from in KINDS[kind].from and bytes.size() <= KINDS[kind].most_bytes else ""


# The message's fields, or null if anything about it is wrong. Players' messages are checked all the way
# down. bytes_to_var never makes real objects, whoever sent it.
static func open(bytes: PackedByteArray, from: String) -> Variant:
	var kind := kind_of(bytes, from)
	if kind == "":
		return null
	var is_squeezed: bool = KINDS[kind].get("squeezed", false)
	var fields := _unsqueeze(bytes) if is_squeezed else bytes.slice(1)
	var body: Variant = bytes_to_var(fields) if not fields.is_empty() else null
	if not _is_whole(kind, body) or (from == FROM_PLAYER and not _is_plain(body, MOST_DEPTH)):
		return null
	return body


static func _unsqueeze(bytes: PackedByteArray) -> PackedByteArray:
	if bytes.size() <= SQUEEZED_HEADER_BYTES or bytes.decode_u32(1) > MOST_UNSQUEEZED_BYTES:
		return PackedByteArray()
	return bytes.slice(SQUEEZED_HEADER_BYTES).decompress(bytes.decode_u32(1), FileAccess.COMPRESSION_ZSTD)


static func _is_whole(kind: String, body: Variant) -> bool:
	if typeof(body) != TYPE_DICTIONARY or body.is_typed():
		return false
	var fields: Dictionary = KINDS[kind].fields
	return fields.keys().all(func(field): return typeof(body.get(field)) == fields[field])


# No objects, and no typed dictionaries, because asking those about another type logs an engine error.
static func _is_plain(value: Variant, depth: int) -> bool:
	if typeof(value) == TYPE_DICTIONARY:
		return depth > 0 and not value.is_typed() and _are_plain(value.keys(), depth) and _are_plain(value.values(), depth)
	if typeof(value) == TYPE_ARRAY:
		return depth > 0 and _are_plain(value, depth)
	return typeof(value) in PLAIN_TYPES


static func _are_plain(values: Array, depth: int) -> bool:
	for value in values:
		if not _is_plain(value, depth - 1):
			return false
	return true
