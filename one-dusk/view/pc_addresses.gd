class_name PcAddresses
extends RefCounted

# Which of this PC's addresses to give friends. Radmin VPN gives out 26.x.x.x and Tailscale 100.64.0.0/10.

const RADMIN := "Radmin VPN"
const TAILSCALE := "Tailscale"
const OTHER := "Other"
const SAME_HOUSE := "Same house only"
const BEST_FIRST := [RADMIN, TAILSCALE, OTHER, SAME_HOUSE]


static func mine() -> Array[Dictionary]:
	return sorted(IP.get_local_addresses())


# [{address, from}], best first. Leaves out the ones that never work from another PC.
static func sorted(addresses: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for best in BEST_FIRST:
		for address in addresses:
			if _is_ipv4(address) and _where_from(address) == best:
				out.append({"address": address, "from": best})
	return out


# Plain text, for the ones that only work at home.
static func in_the_house(found: Array[Dictionary]) -> String:
	return ", ".join(found.filter(func(f): return f.from == SAME_HOUSE).map(func(f): return f.address))


static func has_vpn(found: Array[Dictionary]) -> bool:
	return found.any(func(f): return f.from in [RADMIN, TAILSCALE])


# What someone typed or pasted as a plain address, or "" if it isn't one. It can be anywhere in a pasted message, if
# it's the only one there. Only numbers are allowed, because looking up a mistyped name freezes the window.
static func tidy(typed: String) -> String:
	var whole := _tidy_one(typed)
	var inside := Array(typed.replace("\n", " ").split(" ", false)).map(_tidy_one).filter(func(address): return address != "")
	return whole if whole != "" or inside.size() != 1 else inside[0]


static func _tidy_one(typed: String) -> String:
	var address := typed
	for mark in [" ", "\t", "\r", "\n", "\"", "'"]:
		address = address.replace(mark, "")
	address = address.trim_suffix(":%d" % Session.PORT).rstrip(".,").replace(",", ".")
	return address if _is_ipv4(address) else ""


static func _where_from(address: String) -> String:
	var parts := address.split(".")
	var first := parts[0].to_int()
	var second := parts[1].to_int()
	if first == 26:
		return RADMIN
	if first == 100 and second >= 64 and second <= 127:
		return TAILSCALE
	if first == 10 or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168):
		return SAME_HOUSE
	if first in [0, 127] or (first == 169 and second == 254):
		return "nowhere"
	return OTHER


static func _is_ipv4(address: String) -> bool:
	return address.is_valid_ip_address() and not address.contains(":")
