class_name ConnectWords
extends RefCounted

# Everything said about connecting: what went wrong and what to try, and what to send friends.

const PORT_IN_USE := "This PC can't host yet. Another copy of the game is probably still open. Close it, then try again. If that doesn't help, restart the PC."
const NOT_OPEN := "Friends can't join yet. Another copy of the game is probably still open on this PC. Close it and they can."
const OPEN_NOW := "Friends can join now."
const BAD_ADDRESS := "That doesn't look like an address. It should look like 203.0.113.5:24680. Ask the host to press Copy and send it to you."
const NO_ADDRESS := "Type the address the host gave you first. It looks like 203.0.113.5:24680."
const BAD_PORT := "The port has to be a number from %d to %d. Leave it empty for the usual one, %d." % [PcAddresses.LOWEST_PORT, PcAddresses.HIGHEST_PORT, Session.PORT]
const NO_NAME := "Type your name first, so the others know who you are."
const LOST_HOST := "Lost the connection to the host. Wait a few seconds, then press Try again. If their game closed, ask them to press Load and carry on first."
const HOST_FINISHED := "The host has closed the game. Thanks for playing!"
# Once the router has answered, while playing. The first is the address.
const JOIN_AT := "Friends can join at %s"
const NOT_LET_IN := "Couldn't open your port. Press Esc, then Invite friends."
const ASKING_ROUTER := "Asking your router to let friends in..."
const ROUTER_OPEN := "Your router's letting friends in."
# For a router that didn't. The port, then where to send it.
const ROUTER_CLOSED := "Couldn't open your router by itself. On its settings page, turn on UPnP, or forward port %d (UDP) to %s. If you've already forwarded it, you're set."
const THIS_PC := "this PC"
const ROUTER_SHARED := "Friends in other houses probably can't join. Your internet provider shares this address between homes, or you have two routers. Ask your provider for a public IP address, or forward the port on both routers."
const NO_PUBLIC_ADDRESS := "Can't find your public IP address. Check the internet's working."
const TRYING := "Trying %s. This can take up to 10 seconds."
# For a host nobody can reach.
const FIREWALL_HELP := "search Windows for \"Allow an app through Windows Firewall\" and tick both boxes beside %s" % Brand.NAME
const NOBODY_YET := "Friends can't reach you? On this PC, %s." % FIREWALL_HELP
const IN_THE_HOUSE := "In the same house? Use %s"
const INVITATION := "Come and help on the land. Open " + Brand.NAME + ", press Co-op, paste %s beside Join, and press Join."


# How it went with the router, for the host.
static func about(router: Router) -> String:
	match router.how:
		Router.OPEN:
			return ROUTER_OPEN
		Router.CLOSED:
			return ROUTER_CLOSED % [router.port, router.here if router.here != "" else THIS_PC]
		Router.SHARED:
			return ROUTER_SHARED
	return ASKING_ROUTER


# What went wrong and what to try. Anything unknown is shown as it came.
static func advice(why: String, address: String) -> String:
	match why:
		Session.CANT_REACH:
			return "Can't reach %s. Check the address, and that the host is playing. Ask them to press Esc, then Invite friends, and see whether their router's letting friends in. If it is and nobody can join, ask them to %s. In the same house, use the other address it shows." % [address, FIREWALL_HELP]
		Session.OLD_VERSION:
			return "You and the host have different versions. Ask the host for the zip they're using, unzip it, and open that one instead."
		Session.FULL:
			return "There's no room, because ten is the most. Once someone leaves, press Try again."
		Session.SAME_PC:
			return "This PC is already hosting, so you're in from the other window. Use that one, or join from a different PC."
	return why
