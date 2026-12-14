class_name ConnectWords
extends RefCounted

# Everything said about connecting: what went wrong and what to try, and what to send friends.

const PORT_IN_USE := "This PC can't host yet. Another copy of the game is probably still open. Close it, then try again. If that doesn't help, restart the PC."
const NOT_OPEN := "Friends can't join yet. Another copy of the game is probably still open on this PC. Close it, and this will sort itself out."
const BAD_ADDRESS := "That doesn't look like an address. It should be four numbers with dots between them, like 26.12.34.56. Ask the host to press Copy and send it to you."
const NO_ADDRESS := "Type the address the host gave you first. It's four numbers with dots between them, like 26.12.34.56."
const NO_NAME := "Type your name first, so the others know who you are."
const LOST_HOST := "Lost the connection to the host. Wait a few seconds, then press Try again. If their game closed, ask them to press Load and carry on first."
const HOST_FINISHED := "The host has closed the game. Thanks for playing!"
const NO_VPN := "Turn on your VPN (Radmin VPN or Tailscale) and the address will show up here. Until then, friends in other houses can't join."
const TRYING := "Trying %s. This can take up to 10 seconds."
const CANT_CARRY_ON := "That one won't open on this PC. Pick another, or go back and start a new one."
# The part of the guide for a host nobody can reach.
const FIREWALL_HELP := "If you missed the firewall question"
const NOBODY_YET := "Friends can't reach you? See \"%s\" in the guide." % FIREWALL_HELP
const IN_THE_HOUSE := "Only for someone in the same house: %s"
const INVITATION := "Come and help on the land. Turn on %s, open Plan Ahead, press Co-op, paste %s beside Join, and press Join."



# What the Copy button copies, for a friend. address is one of PcAddresses.sorted().
static func invitation(address: Dictionary) -> String:
	return INVITATION % [address.from if address.from in [PcAddresses.RADMIN, PcAddresses.TAILSCALE] else "your VPN", address.address]


# What went wrong and what to try. Anything unknown is shown as it came.
static func advice(why: String, address: String) -> String:
	match why:
		Session.CANT_REACH:
			return "Can't reach %s. Check that the host's game is open and waiting for you. If nobody has got in yet, ask the host to do \"%s\" in the guide. If others are in, check that your VPN (Radmin VPN or Tailscale) is on and shows the same network as the host's, and that the address is right." % [address, FIREWALL_HELP]
		Session.OLD_VERSION:
			return "You and the host have different versions. Ask the host for the zip they're using, unzip it, and open that one instead."
		Session.FULL:
			return "There's no room, because ten is the most. Once someone leaves, press Try again."
		Session.SAME_PC:
			return "This PC is already hosting, so you're in from the other window. Use that one, or join from a different PC."
	return why
