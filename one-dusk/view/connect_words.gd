class_name ConnectWords
extends RefCounted

# Everything said about connecting: what went wrong and what to try, how good each connection is, and what to send friends.

const GOOD_BELOW_MSEC := 100
const OKAY_BELOW_MSEC := 200
const PORT_IN_USE := "This PC can't host yet. Another copy of the game is probably still open. Close it, then try again. If that doesn't help, restart the PC."
const BAD_ADDRESS := "That doesn't look like an address. It should be four numbers with dots between them, like 26.12.34.56. Ask the host to press Copy and send it to you."
const NO_ADDRESS := "Type the address the host gave you first. It's four numbers with dots between them, like 26.12.34.56."
const NO_NAME := "Type your name first, so the others know who you are."
const LOST_HOST := "Lost the connection to the host. Wait a few seconds, then press Try again. If their game closed, ask them to press Load and pick the latest day first."
const HOST_FINISHED := "The host has closed the game. Thanks for playing!"
const NO_VPN := "Turn on your VPN (Radmin VPN or Tailscale) and the address will show up here. Until then, friends in other houses can't join."
const TRYING := "Trying %s. This can take up to 10 seconds."
const CANT_CARRY_ON := "That day won't open on this PC. Pick another, or go back and press Co-op, then Host, to start fresh."
# The part of the guide for a host nobody can reach.
const FIREWALL_HELP := "If you missed the firewall question"
const NOBODY_YET := "Friends can't reach you? See \"%s\" in the guide." % FIREWALL_HELP
const IN_THE_HOUSE := "Only for someone in the same house: %s"
# What the game keeps, said before anyone plays. %s is whoever reads it: "I'll", "you'll" or "Sam will".
const EARLY_TEST := "This is an early test. The game notes what each of us does and when, and asks a few questions at the end. Only %s read it."
const INVITATION := "We're at the truck stop. Turn on %s, open One Dusk, press Co-op, paste %s beside Join, and press Join. %s"


static func rating(delay_msec: int) -> String:
	if delay_msec < GOOD_BELOW_MSEC:
		return "good"
	return "okay" if delay_msec < OKAY_BELOW_MSEC else "poor"


static func length(seconds: int) -> String:
	return "%d s" % seconds if seconds < 60 else "%d min %d s" % [seconds / 60, seconds % 60]


# What the Copy button copies, for a friend. address is one of PcAddresses.sorted().
static func invitation(address: Dictionary) -> String:
	return INVITATION % [address.from if address.from in [PcAddresses.RADMIN, PcAddresses.TAILSCALE] else "your VPN", address.address, EARLY_TEST % "I'll"]


# What went wrong and what to try. Anything unknown is shown as it came.
static func advice(why: String, address: String) -> String:
	match why:
		Session.CANT_REACH:
			return "Can't reach %s. Check that the host's game is open and waiting for you. If nobody has got in yet, ask the host to do \"%s\" in the guide. If others are in, check that your VPN (Radmin VPN or Tailscale) is on and shows the same network as the host's, and that the address is right." % [address, FIREWALL_HELP]
		Session.OLD_VERSION:
			return "You and the host have different versions. Ask the host for the zip they're using, unzip it, and open that one instead."
		Session.ALREADY_STARTED:
			return "They've already started, so nobody new can join. Ask the host to stop, host again and wait for you."
		Session.FULL:
			return "There's no room, because six is the most. Once someone leaves, press Try again."
		Session.SAME_PC:
			return "This PC is already hosting, so you're in from the other window. Use that one, or join from a different PC."
	return why


# For the host to paste to whoever is keeping track.
static func results(conditions: Dictionary, host: String, build: String, when: String) -> String:
	var lines := ["One Dusk connections, build %s, %s" % [build, when]]
	for player in conditions:
		var theirs: Dictionary = conditions[player]
		var lasted := "connected for " + length(theirs.seconds)
		if player == host:
			lines.append("%s (host): %d frames per second, %s" % [player, theirs.fps, lasted])
		elif theirs.here:
			lines.append("%s: %s, %d frames per second, %s, %s" % [player, _delay(theirs.delay), theirs.fps, lasted, _drops(theirs.drops)])
		else:
			lines.append("%s: not connected now, %s, was %s, %s" % [player, _last_delay(theirs.delay), lasted, _drops(theirs.drops)])
	return "\n".join(lines)


static func _delay(msec: int) -> String:
	return "delay not known yet" if msec == Attendance.NOT_MEASURED else "%d ms delay (%s)" % [msec, rating(msec)]


static func _last_delay(msec: int) -> String:
	return "delay never measured" if msec == Attendance.NOT_MEASURED else "last delay %d ms (%s)" % [msec, rating(msec)]


static func _drops(times: int) -> String:
	if times == 0:
		return "never dropped"
	return "dropped 1 time" if times == 1 else "dropped %d times" % times
