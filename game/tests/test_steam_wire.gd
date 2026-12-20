extends "res://tests/helper.gd"

# Steam: what friends see, and the string Steam hands whoever clicks Join.

const PARTY := "0123456789abcdef"
const HOST := "76561198000000001"


func _friends(here: int, steam_host := HOST) -> Dictionary:
	return SteamWire.presence_for({"where": "friends", "day": 4, "here": here, "party": PARTY, "steam_host": steam_host})


func test_title(t) -> void:
	var out := SteamWire.presence_for({"where": "title"})
	t.eq(out.steam_display, "#Title")
	t.eq([out.day, out.here, out.connect, out.steam_player_group, out.steam_player_group_size], ["", "", "", "", ""])
	t.eq(out.keys().size(), SteamWire.KEYS.size(), "every key, so one that's gone is cleared")


func test_solo(t) -> void:
	var out := SteamWire.presence_for({"where": "solo", "day": 3, "party": "", "here": 1, "steam_host": HOST})
	t.eq([out.steam_display, out.day, out.connect, out.steam_player_group], ["#Solo", "3", "", ""])


func test_friends(t) -> void:
	var out := _friends(3)
	t.eq([out.steam_display, out.day, out.here], ["#Friends", "4", "3"])
	t.eq([out.steam_player_group, out.steam_player_group_size], [PARTY, "3"])
	t.eq(out.connect, "+tallowwood_join 76561198000000001:0123456789abcdef")


func test_no_join_when_full(t) -> void:
	t.eq(_friends(10).connect, "")
	t.eq(_friends(10).steam_player_group_size, "10")


func test_no_join_without_a_steam_host(t) -> void:
	t.eq(_friends(3, "").connect, "")


# Invite only: no Join button for friends, but the party and how many are here still show, and invites still work.
func test_invite_only_gives_no_join(t) -> void:
	var now := {"where": "friends", "day": 4, "here": 3, "party": PARTY, "steam_host": HOST, "invite_only": true}
	var out := SteamWire.presence_for(now)
	t.eq(out.connect, "", "no Join button")
	t.eq([out.steam_display, out.day, out.here, out.steam_player_group, out.steam_player_group_size], ["#Friends", "4", "3", PARTY, "3"])
	t.eq(out.keys().size(), SteamWire.KEYS.size(), "connect's still there to clear one shown before")
	now.invite_only = false
	t.eq(SteamWire.presence_for(now).connect, SteamWire.connect_for(HOST, PARTY), "off, Join's as it was")


func test_connect_never_has_an_address(t) -> void:
	t.ok(RegEx.create_from_string("^\\+tallowwood_join \\d+:[0-9a-f]{16}$").search(_friends(3).connect) != null)


func test_read_connect(t) -> void:
	var want := {"host": 76561198000000001, "party": PARTY}
	t.eq(SteamWire.read_connect(SteamWire.connect_for(HOST, PARTY)), want)
	t.eq(SteamWire.read_connect("76561198000000001:0123456789abcdef"), want, "without the flag")
	for bad in ["1.2.3.4:5", "abc:0123456789abcdef", "7656:xyz", "", "0:0123456789abcdef", "765:0123456789ABCDEFG"]:
		t.eq(SteamWire.read_connect(bad), {}, bad)


func test_connect_from_args(t) -> void:
	t.eq(SteamWire.connect_from_args(PackedStringArray(["--position", "1,1", "+tallowwood_join", "765:0123456789abcdef"])), "765:0123456789abcdef")
	t.eq(SteamWire.connect_from_args(PackedStringArray(["--position", "1,1"])), "")
	t.eq(SteamWire.connect_from_args(PackedStringArray(["+tallowwood_join"])), "")


func test_tokens_match_the_file(t) -> void:
	var file := FileAccess.get_file_as_string("res://tools/steam_rich_presence.vdf")
	for token in SteamWire.TOKENS.values():
		t.ok(file.contains("\"%s\"" % token), token)
	var friends := file.substr(file.find("\"#Friends\""))
	t.ok(friends.get_slice("\n", 0).contains("%day%") and friends.get_slice("\n", 0).contains("%here%"))


func test_most_is_sessions(t) -> void:
	t.eq(SteamWire.MOST, Session.MOST_PLAYERS)
