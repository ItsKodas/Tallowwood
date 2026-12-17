class_name Door
extends RefCounted

# Who may come in. Each host has a password for friends who type the address, and a key that's inside every join code, so a
# code needs no password. Neither is ever sent: the host sends some salt, and whoever's coming in sends back proof that
# only works with that salt.

const FILE := "door"
const PASSWORD := "password"
const CODE := "code"
# Through Steam, where the secret is the party from the invite or Join, and Steam itself says who it is.
const STEAM := "steam"
const KEY_BYTES := 5
const SALT_BYTES := 16
# Without spaces and dashes.
const SHORTEST := 6
const LONGEST := 24
# For the password it starts with, so it's easy to say out loud.
const FIRST := [
	"wattle", "gum", "billy", "magpie", "possum", "wombat", "galah", "emu", "bush", "creek", "paddock", "ridge", "dusty", "golden", "sunny", "rusty",
	"lazy", "happy", "misty", "sandy", "lucky", "hungry", "sleepy", "dizzy", "cheeky", "muddy", "breezy", "salty", "smoky", "windy", "toasty", "grumpy",
]
const SECOND := [
	"ute", "truck", "road", "stop", "pie", "lamington", "kettle", "camp", "boots", "gate", "fence", "shed", "sign", "track", "dusk", "jetty",
	"esky", "snag", "swag", "tyre", "wagon", "bridge", "possum", "kookaburra", "mango", "pineapple", "cricket", "banana", "engine", "trailer", "campfire", "billabong",
]


# This PC's {password, key}, made the first time and the same for every land.
static func read(folder: String) -> Dictionary:
	var saved := Saves.read(folder + FILE)
	if is_long_enough(str(saved.get("password", ""))) and _is_key(saved.get("key")):
		return {"password": saved.password, "key": saved.key}
	return change(folder, "%s-%s-%d" % [_one_of(FIRST), _one_of(SECOND), 100 + _number() % 900])


# A new password means a new key, so codes from before stop working too.
static func change(folder: String, password: String) -> Dictionary:
	var out := {"password": password.strip_edges().left(LONGEST), "key": Crypto.new().generate_random_bytes(KEY_BYTES).hex_encode()}
	var error := Saves.write(folder + FILE, out)
	if error != OK:
		push_warning("Couldn't save the password: %s" % error_string(error))
	return out


static func is_long_enough(password: String) -> bool:
	return _plain(password.left(LONGEST)).length() >= SHORTEST


static func salt() -> String:
	return Crypto.new().generate_random_bytes(SALT_BYTES).hex_encode()


# kind is PASSWORD, CODE or STEAM, and secret is what I typed, the key from the code, or the party from Steam.
static func proof(kind: String, secret: String, with_salt: String) -> String:
	var words := _plain(secret) if kind == PASSWORD else secret
	if words == "":
		return ""
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, words.to_utf8_buffer(), (kind + with_salt).to_utf8_buffer()).hex_encode()


# Only for an invite or Join through Steam, which carries the party that was open then.
static func is_this_party(party: String, given: String, with_salt: String) -> bool:
	var right := proof(STEAM, party, with_salt)
	return right != "" and Crypto.new().constant_time_compare(right.to_utf8_buffer(), given.to_utf8_buffer())


static func lets_in(door: Dictionary, kind: String, given: String, with_salt: String) -> bool:
	if not kind in [PASSWORD, CODE]:
		return false
	var right := proof(kind, door.password if kind == PASSWORD else door.key, with_salt)
	return Crypto.new().constant_time_compare(right.to_utf8_buffer(), given.to_utf8_buffer())


# Capitals, spaces and dashes don't matter, because they get lost when it's said out loud.
static func _plain(password: String) -> String:
	return password.to_lower().replace(" ", "").replace("-", "")


static func _is_key(value: Variant) -> bool:
	return value is String and value.length() == KEY_BYTES * 2 and value.is_valid_hex_number()


static func _one_of(words: Array) -> String:
	return words[_number() % words.size()]


static func _number() -> int:
	return Crypto.new().generate_random_bytes(4).decode_u32(0)
