class_name PcAddresses
extends RefCounted

# The addresses friends type, like 203.0.113.5:24680, and this PC's own ones at home.

const LOWEST_PORT := 1024
const HIGHEST_PORT := 65535


# Networks that only exist inside this PC, or aren't the house's.
const NOT_THE_HOUSE := ["vethernet", "virtual", "vmware", "hyper-v", "wsl", "docker", "loopback", "zerotier"]


# The ones that work for someone in the same house.
static func at_home() -> Array:
	var out := []
	for network in IP.get_local_interfaces():
		var name: String = network.friendly.to_lower()
		if not NOT_THE_HOUSE.any(func(word): return name.contains(word)):
			out.append_array(Array(network.addresses).filter(is_at_home))
	return out


static func is_at_home(address: String) -> bool:
	if not is_ipv4(address):
		return false
	var first := address.get_slice(".", 0).to_int()
	var second := address.get_slice(".", 1).to_int()
	return first == 10 or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168)


static func is_ipv4(address: String) -> bool:
	return address.is_valid_ip_address() and not address.contains(":")


# What to give a friend.
static func full(address: String, port: int) -> String:
	return "%s:%d" % [address, port]


# What someone typed or pasted as "address:port", or "" if it isn't one. It can be anywhere in a pasted message, if it's
# the only one there. Without a port it's the usual one. Only numbers are allowed, because looking up a mistyped name
# freezes the window.
static func tidy(typed: String) -> String:
	var whole := _tidy_one(typed)
	var inside := Array(typed.replace("\n", " ").split(" ", false)).map(_tidy_one).filter(func(address): return address != "")
	return whole if whole != "" or inside.size() != 1 else inside[0]


# {address, port} of one that's tidy.
static func parts(tidied: String) -> Dictionary:
	return {"address": tidied.get_slice(":", 0), "port": tidied.get_slice(":", 1).to_int()}


# What someone typed as a port to host on, or 0 if it can't be one. Nothing typed means the usual one.
static func port_from(typed: String) -> int:
	var text := typed.strip_edges()
	if text == "":
		return Session.PORT
	var port := text.to_int() if text.is_valid_int() else 0
	return port if port >= LOWEST_PORT and port <= HIGHEST_PORT else 0


static func _tidy_one(typed: String) -> String:
	var text := typed
	for mark in [" ", "\t", "\r", "\n", "\"", "'"]:
		text = text.replace(mark, "")
	text = text.rstrip(".,").replace(",", ".")
	var address := text.get_slice(":", 0)
	var port := text.get_slice(":", 1) if text.contains(":") else str(Session.PORT)
	if not is_ipv4(address) or text.count(":") > 1 or not port.is_valid_int() or port.to_int() < 1 or port.to_int() > HIGHEST_PORT:
		return ""
	return full(address, port.to_int())
