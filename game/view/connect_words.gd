class_name ConnectWords
extends RefCounted

# Everything said about connecting: what went wrong and what to try, and what to send friends.

const PORT_IN_USE := "This PC can't host yet. Another copy of the game is probably still open. Close it, then try again. If that doesn't help, restart the PC."
const NOT_OPEN := "Friends can't join yet. Another copy of the game is probably still open on this PC. Close it and friends can."
const OPEN_NOW := "Friends can join now."
const BAD_WAY_IN := "That doesn't look like a join code or an IP address. Ask the host to press Copy and send it to you."
const NO_WAY_IN := "Paste the join code the host gave you first."
const ASK_PASSWORD := "What's the host's password? It's on the host's Invite friends page, under the IP address."
const SHORT_PASSWORD := "Use at least %d letters or numbers." % Door.SHORTEST
const PASSWORD_IS_FOR := "The password is for joining by IP address. If you change it, old join codes stop working too."
const PASSWORD_CHANGED := "Done. Old join codes don't work any more, so send the new one."
const PRESS_CHANGE := "Press Change to use this password."
const BAD_PORT := "The port has to be a number from %d to %d. Leave it empty for the usual one, %d." % [PcAddresses.LOWEST_PORT, PcAddresses.HIGHEST_PORT, Session.PORT]
const NO_NAME := "Make your character first: press Change."
# After NOT_FRIEND, when this PC has more than one character. The host lets in anyone who's been there before.
const ANOTHER_CHARACTER := "You might be known there as another of your characters."
const LOST_HOST := "Lost the connection to the host. Wait a few seconds, then press Try again. If the host's game closed, ask the host to press Load and carry on first."
const HOST_FINISHED := "The host has closed the game. Thanks for playing!"
# Once the router has answered, while playing.
const CAN_JOIN := "Friends can join. Press Esc, then Invite friends."
const NOT_LET_IN := "Couldn't open your port. Press Esc, then Invite friends."
const ASKING_ROUTER := "Asking your router to let friends in..."
const ROUTER_OPEN := "Your router's letting friends in."
# For a router that didn't. The port, then where to send it.
const ROUTER_CLOSED := "Couldn't open your router by itself. On its settings page, turn on UPnP, or forward port %d (UDP) to %s. If you've already forwarded it, you're set."
const THIS_PC := "this PC"
# With Open it on my router off. The port, then where to send it.
const BY_HAND := "Open port %d (UDP) on your router to this PC, %s."
const ROUTER_SHARED := "Friends in other houses probably can't join. Your internet provider shares this address between homes, or you have two routers. Ask your provider for a public IP address, or forward the port on both routers."
const NO_PUBLIC_ADDRESS := "Can't find your public IP address. Check the internet's working."
# With Steam, friends can come in through Steam whatever the port and router do.
const STEAM_ONLY := "Only Steam friends can join for now. This PC's port is busy, so codes won't work."
const STEAM_BUT_ROUTER := "Steam friends can join. Codes won't work until the router lets friends in."
const TRYING := "Trying to join. This can take up to 10 seconds."
const FIREWALL_HELP := "search Windows for \"Allow an app through Windows Firewall\" and tick both boxes beside %s" % Brand.NAME
# Under Invite only on the Invite friends page.
const INVITE_ONLY_ON := "Friends can't click Join on you. Send a Steam invite or a code."
const INVITE_ONLY_OFF := "Steam and Discord friends can click Join on you."
const SEND_CODE := "Send friends this join code:"
const BY_ADDRESS := "Or your IP address and port, with the password:"
const IN_THE_HOUSE := "In the same house? Send this one:"


# How it went with the router, for the host.
static func about(router: Router) -> String:
	match router.how:
		Router.OPEN:
			return ROUTER_OPEN
		Router.CLOSED:
			return ROUTER_CLOSED % [router.port, router.here if router.here != "" else THIS_PC]
		Router.SHARED:
			return ROUTER_SHARED
		Router.BY_HAND:
			var at_home := PcAddresses.at_home()
			return BY_HAND % [router.port, router.here if router.here != "" else at_home[0] if not at_home.is_empty() else THIS_PC]
	return ASKING_ROUTER


# What went wrong and what to try. way_in is what I joined with. Anything unknown is shown as it came.
# by_steam is for a Join or invite through Steam, where there's no address or code to check.
static func advice(why: String, way_in: String, by_steam := false) -> String:
	var is_code := not JoinCode.read(way_in).is_empty()
	match why:
		Session.CANT_REACH when by_steam:
			return "Can't reach the host through Steam. Check that the host is still playing, then press Try again."
		Session.NOT_FRIEND:
			return "Only the host's Steam friends can join this game. Ask the host to add you as a Steam friend, or to let friends of friends join."
		Session.STALE:
			return "That invite has run out, because the host's game has closed or opened again since. Ask for a new one."
		Session.CANT_REACH:
			return "Can't reach %s. Check %s, and that the host is playing. Ask the host to press Esc, then Invite friends, and see whether the host's router is letting friends in. If it is and nobody can join, ask the host to %s. In the same house, use the other code it shows." % ["the host" if is_code else way_in, "it's the host's newest code" if is_code else "the address", FIREWALL_HELP]
		Session.TOO_BIG:
			return "This land has grown too big to send. Ask the host to take down some walls, floors or full crates."
		Session.OLD_VERSION:
			return "You and the host have different versions. Ask the host for the zip the host is using, unzip it, and open that one instead."
		Session.FULL:
			return "There's no room, because ten is the most. Once someone leaves, press Try again."
		Session.WRONG:
			return "That join code doesn't work any more. Ask the host for a new one." if is_code else "That isn't the host's password. Check it with the host, or ask for a join code instead."
		Session.TOO_MANY:
			return "Too many wrong tries. Wait a minute, then press Try again."
		Session.SAME_PC:
			return "This PC is already hosting, so you're in from the other window. Use that one, or join from a different PC."
	return why
