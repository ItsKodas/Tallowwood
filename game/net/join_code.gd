class_name JoinCode
extends RefCounted

# One code with everything a friend needs to join: the host's address, the port and the key from Door. It looks like
# 0K5G-2S0B-G60X-4QJR-7M3D. No server's needed to look it up, because it's all in there.

# No I, L, O or U, which get mixed up with others.
const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const MISREAD := {"O": "0", "I": "1", "L": "1"}
const LENGTH := 20
const GROUP := 4
const BITS := 5
# The address, the port, the key, and one to catch mistakes.
const ADDRESS_BYTES := 4
const PORT_BYTES := 2
const BYTES := ADDRESS_BYTES + PORT_BYTES + Door.KEY_BYTES + 1


# address is IPv4, and key is hex.
static func make(address: String, port: int, key: String) -> String:
	var bytes := PackedByteArray(Array(address.split(".")).map(func(part): return part.to_int()))
	bytes.append_array([port >> 8, port & 255])
	bytes.append_array(key.hex_decode())
	bytes.append(_check(bytes))
	# The code has room for 4 bits more than it needs, so it starts with 4 zeros.
	var kept := 0
	var bits := LENGTH * BITS - BYTES * 8
	var out := ""
	for byte in bytes:
		kept = kept << 8 | byte
		bits += 8
		while bits >= BITS:
			bits -= BITS
			if out.length() % (GROUP + 1) == GROUP:
				out += "-"
			out += LETTERS[kept >> bits]
			kept &= (1 << bits) - 1
	return out


# {address, port, key}, or {} if it isn't one or has a mistake in it.
static func read(code: String) -> Dictionary:
	var text := code.to_upper()
	for mark in [" ", "\t", "\r", "\n", "-", "\"", "'", "."]:
		text = text.replace(mark, "")
	if text.length() != LENGTH:
		return {}
	var bytes := PackedByteArray()
	var kept := 0
	var bits := BYTES * 8 - LENGTH * BITS
	for letter in text:
		var value := LETTERS.find(MISREAD.get(letter, letter))
		if value < 0:
			return {}
		kept = kept << BITS | value
		bits += BITS
		if bits >= 8:
			bits -= 8
			bytes.append(kept >> bits & 255)
			if kept >> bits > 255:
				return {}
			kept &= (1 << bits) - 1
	var port := bytes[ADDRESS_BYTES] << 8 | bytes[ADDRESS_BYTES + 1]
	if bytes[-1] != _check(bytes.slice(0, -1)) or port == 0:
		return {}
	return {
		"address": ".".join(Array(bytes.slice(0, ADDRESS_BYTES)).map(func(part): return str(part))), "port": port,
		"key": bytes.slice(ADDRESS_BYTES + PORT_BYTES, -1).hex_encode(),
	}


# The way in that someone typed or pasted, which is a code or "address:port", or "" if it's neither. It can be anywhere in a
# pasted message, if it's the only one there.
static func tidy(typed: String) -> String:
	if not read(typed).is_empty():
		return _neat(typed)
	# Words beside it can look like part of one, so it's tried from the start of every word.
	var search := RegEx.create_from_string("(?i)\\b[0-9a-z]{4}([- ]?[0-9a-z]{4}){4}\\b")
	var found := {}
	var hit := search.search(typed)
	while hit != null:
		if not read(hit.get_string()).is_empty():
			found[_neat(hit.get_string())] = true
		hit = search.search(typed, hit.get_start() + 1)
	return found.keys()[0] if found.size() == 1 else PcAddresses.tidy(typed)


# The same code however it was typed.
static func _neat(code: String) -> String:
	var found := read(code)
	return make(found.address, found.port, found.key)


static func _check(bytes: PackedByteArray) -> int:
	return bytes.hex_encode().sha256_buffer()[0]
