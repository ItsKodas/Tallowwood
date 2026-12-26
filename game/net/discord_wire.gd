class_name DiscordWire

# What goes to and from the Discord app on this PC, and the status it shows. Everything here is plain data, so tests
# reach it without Discord.

const APP_ID := "1582848824068804670"
const PICTURE := "dusk_one"
const HANDSHAKE := 0
const FRAME := 1
const CLOSE := 2
const PING := 3
const PONG := 4
const TITLE := "title"
const SOLO := "solo"
const FRIENDS := "friends"
# The same as Session.MOST_PLAYERS, which a test checks. Not taken from there, so this works before the game has started.
const MOST := 10
const SAYS := {TITLE: "On the title screen", SOLO: "Playing solo", FRIENDS: "Playing with friends"}


# The op, the length, then the JSON.
static func frame(op: int, body: Dictionary) -> PackedByteArray:
	var json := JSON.stringify(body).to_utf8_buffer()
	var out := PackedByteArray()
	out.resize(8)
	out.encode_s32(0, op)
	out.encode_s32(4, json.size())
	return out + json


# now is {where: TITLE, SOLO or FRIENDS, day, here, party, code, since, invite_only}. The code is the join code, and only
# the host with room left passes one. It goes only in the secret, which Discord hands to whoever joins, never in what's
# shown. Invite only, there's no secret, so friends get no Join button.
static func activity_for(now: Dictionary) -> Dictionary:
	var where: String = now.get("where", TITLE)
	var out := {
		"details": SAYS[where],
		"timestamps": {"start": now.get("since", 0)},
		"assets": {"large_image": PICTURE, "large_text": Brand.NAME},
		"instance": false,
	}
	if where != TITLE:
		out.state = Seasons.in_full(now.get("day", 1))
	if where == FRIENDS and now.get("party", "") != "":
		var here: int = clampi(now.get("here", 1), 1, MOST)
		out.party = {"id": now.party, "size": [here, MOST]}
		if now.get("code", "") != "" and here < MOST and not now.get("invite_only", false):
			out.secrets = {"join": now.code}
	return out


# TITLE, SOLO or FRIENDS. A game that isn't open is solo, and anyone who joined someone is with friends.
static func where_for(is_in: bool, on_menus: bool, is_host: bool, is_open: bool) -> String:
	if not is_in or on_menus:
		return TITLE
	return FRIENDS if is_open or not is_host else SOLO


# The join code from Discord saying someone here clicked Join, or "".
static func join_secret_from(said: Dictionary) -> String:
	if said.get("cmd") != "DISPATCH" or said.get("evt") != "ACTIVITY_JOIN":
		return ""
	var data: Variant = said.get("data")
	return str(data.get("secret", "")) if data is Dictionary else ""
