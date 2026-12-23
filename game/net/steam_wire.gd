class_name SteamWire

# What Steam shows friends, and the string it hands whoever clicks Join or accepts an invite. Plain data, so tests reach
# it without Steam. The words themselves live in Steamworks, from tools/steam_rich_presence.vdf: Steam only shows wording
# that's been uploaded there, and swaps %day% and %here% for the keys of the same name.

const APP_ID := 5902640
# The same as Session.MOST_PLAYERS, which a test checks.
const MOST := 10
# Which of the host's Steam connections is the game's. Any number, as long as everyone uses the same one.
const VIRTUAL_PORT := 7
# Steam puts the connect string on the command line when it starts the game for a Join, so it starts with this.
const JOIN_FLAG := "+tallowwood_join"
const TOKENS := {DiscordWire.TITLE: "#Title", DiscordWire.SOLO: "#Solo", DiscordWire.FRIENDS: "#Friends"}
const KEYS := ["steam_display", "day", "here", "steam_player_group", "steam_player_group_size", "connect"]
const PARTY_LENGTH := 16


# now is what DiscordWire.activity_for takes, plus steam_host: the host's Steam ID, or "" if the host isn't on Steam.
# Every key is there, with "" for one that isn't wanted, so it's cleared. Invite only, there's no connect, so friends get
# no Join button; invites hand over the connect string themselves.
static func presence_for(now: Dictionary) -> Dictionary:
	var where: String = now.get("where", DiscordWire.TITLE)
	var out := {}
	for key in KEYS:
		out[key] = ""
	out.steam_display = TOKENS[where]
	if where == DiscordWire.TITLE:
		return out
	out.day = str(now.get("day", 1))
	if where != DiscordWire.FRIENDS:
		return out
	var here: int = clampi(now.get("here", 1), 1, MOST)
	out.here = str(here)
	var party: String = now.get("party", "")
	if party != "":
		out.steam_player_group = party
		out.steam_player_group_size = str(here)
	if party != "" and now.get("steam_host", "") != "" and here < MOST and not now.get("invite_only", false):
		out.connect = connect_for(now.steam_host, party)
	return out


# Only the host's Steam ID and the party: no address, because the game goes through Steam's relays.
static func connect_for(host_id: String, party: String) -> String:
	return "%s %s:%s" % [JOIN_FLAG, host_id, party]


# {host, party}, or {} if it isn't one. With or without the flag in front.
static func read_connect(text: String) -> Dictionary:
	var bare := text.strip_edges().trim_prefix(JOIN_FLAG).strip_edges()
	var parts := bare.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or parts[0].begins_with("-") or parts[0].begins_with("+"):
		return {}
	var host := parts[0].to_int()
	var party := parts[1]
	if host <= 0 or party.length() != PARTY_LENGTH or not party.is_valid_hex_number() or party != party.to_lower():
		return {}
	return {"host": host, "party": party}


# What came after the flag when Steam started the game for a Join, or "".
static func connect_from_args(args: PackedStringArray) -> String:
	var at := args.find(JOIN_FLAG)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else ""
