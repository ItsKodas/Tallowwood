extends "res://tests/helper.gd"

# Discord: the status it shows, and joining through it.


func test_frames_are_op_length_then_json(t) -> void:
	var bytes := DiscordWire.frame(DiscordWire.FRAME, {"cmd": "SUBSCRIBE"})
	t.eq(bytes.decode_s32(0), 1)
	t.eq(bytes.decode_s32(4), bytes.size() - 8)
	t.eq(JSON.parse_string(bytes.slice(8).get_string_from_utf8()), {"cmd": "SUBSCRIBE"})


func test_what_the_status_says(t) -> void:
	var title := DiscordWire.activity_for({"where": "title", "since": 5})
	t.eq([title.details, title.has("state"), title.has("party"), title.timestamps.start], ["On the title screen", false, false, 5])
	var solo := DiscordWire.activity_for({"where": "solo", "day": 4, "party": "abc", "code": "SECRET-CODE"})
	t.eq([solo.details, solo.state, solo.has("party"), solo.has("secrets")], ["Playing solo", "Year 1, Autumn 4", false, false], "solo never has a party or a way in")
	var open := DiscordWire.activity_for({"where": "friends", "day": 2, "here": 3, "party": "abc", "code": "SECRET-CODE"})
	t.eq([open.details, open.state, open.party, open.secrets], ["Playing with friends", "Year 1, Autumn 2", {"id": "abc", "size": [3, 10]}, {"join": "SECRET-CODE"}])
	t.eq(open.assets.large_image, "dusk_one")


func test_the_code_is_only_ever_the_secret(t) -> void:
	var open := DiscordWire.activity_for({"where": "friends", "day": 2, "here": 3, "party": "abc", "code": "SECRET-CODE"})
	open.erase("secrets")
	t.ok(not JSON.stringify(open).contains("SECRET-CODE"))


func test_no_way_in_without_a_code_or_room(t) -> void:
	t.eq(DiscordWire.MOST, Session.MOST_PLAYERS)
	var waiting := DiscordWire.activity_for({"where": "friends", "day": 1, "here": 2, "party": "abc", "code": ""})
	t.eq([waiting.has("party"), waiting.has("secrets")], [true, false], "open, but the router hasn't found the address yet")
	var full := DiscordWire.activity_for({"where": "friends", "day": 1, "here": 10, "party": "abc", "code": "SECRET-CODE"})
	t.eq([full.party.size, full.has("secrets")], [[10, 10], false], "ten is the most")
	var joiner := DiscordWire.activity_for({"where": "friends", "day": 1, "here": 4, "party": "abc"})
	t.eq([joiner.party.size, joiner.has("secrets")], [[4, 10], false], "only the host hands out the code")


# Invite only: no Join button for friends, but the party and its size still show.
func test_invite_only_gives_no_join_secret(t) -> void:
	var now := {"where": "friends", "day": 2, "here": 3, "party": "abc", "code": "SECRET-CODE", "invite_only": true}
	var shut := DiscordWire.activity_for(now)
	t.eq([shut.details, shut.state, shut.party, shut.has("secrets")], ["Playing with friends", "Year 1, Autumn 2", {"id": "abc", "size": [3, 10]}, false])
	t.ok(not JSON.stringify(shut).contains("SECRET-CODE"), "the code's nowhere in it")
	now.invite_only = false
	t.eq(DiscordWire.activity_for(now).secrets, {"join": "SECRET-CODE"}, "off, Join's as it was")


func test_reads_a_join(t) -> void:
	t.eq(DiscordWire.join_secret_from({"cmd": "DISPATCH", "evt": "ACTIVITY_JOIN", "data": {"secret": "CODE"}}), "CODE")
	t.eq(DiscordWire.join_secret_from({"cmd": "DISPATCH", "evt": "READY", "data": {}}), "")
	t.eq(DiscordWire.join_secret_from({"cmd": "SET_ACTIVITY", "evt": null}), "")
	t.eq(DiscordWire.join_secret_from({"cmd": "DISPATCH", "evt": "ACTIVITY_JOIN", "data": null}), "")


func _wait(seconds: float) -> void:
	await Engine.get_main_loop().create_timer(seconds).timeout


func _discord(fake: Variant) -> Discord:
	var discord := Discord.new()
	discord.opener = func(): return fake
	Engine.get_main_loop().root.add_child(discord)
	return discord


func test_says_hello_then_shows_what_changes(t) -> void:
	var fake := preload("res://tests/fake_discord.gd").new()
	var discord := _discord(fake)
	discord.show_now({"where": "solo", "day": 3, "since": 1})
	await _wait(0.4)
	t.eq(fake.sent[0].op, DiscordWire.HANDSHAKE)
	t.eq(fake.sent[0].body.client_id, DiscordWire.APP_ID)
	t.eq(fake.commands(), ["SUBSCRIBE", "SET_ACTIVITY"])
	t.eq(fake.last_activity().details, "Playing solo")
	discord.show_now({"where": "solo", "day": 3, "since": 1})
	await _wait(0.3)
	t.eq(fake.commands().count("SET_ACTIVITY"), 1, "the same again isn't sent")
	discord.show_now({"where": "solo", "day": 4, "since": 1})
	await _wait(0.3)
	t.eq(fake.last_activity().state, "Year 1, Autumn 4")
	discord.queue_free()
	await _wait(0.1)


func test_join_reaches_the_game(t) -> void:
	var fake := preload("res://tests/fake_discord.gd").new()
	var discord := _discord(fake)
	var heard := []
	discord.join_asked.connect(func(secret): heard.append(secret))
	await _wait(0.3)
	fake.events.append({"cmd": "DISPATCH", "evt": "ACTIVITY_JOIN", "data": {"secret": "CODE-1"}})
	await _wait(Discord.PING_SECONDS + 0.5)
	t.eq(heard, ["CODE-1"], "picked up with the next ping")
	discord.queue_free()
	await _wait(0.1)


func test_off_clears_it_and_ignores_joins(t) -> void:
	var fake := preload("res://tests/fake_discord.gd").new()
	var discord := _discord(fake)
	var heard := []
	discord.join_asked.connect(func(secret): heard.append(secret))
	discord.show_now({"where": "solo", "day": 1})
	await _wait(0.3)
	discord.set_on(false)
	discord.show_now({"where": "solo", "day": 2})
	await _wait(0.3)
	t.eq(fake.last_activity(), null, "nothing shown")
	fake.events.append({"cmd": "DISPATCH", "evt": "ACTIVITY_JOIN", "data": {"secret": "CODE-1"}})
	await _wait(Discord.PING_SECONDS + 0.5)
	t.eq(heard, [])
	discord.queue_free()
	await _wait(0.1)


func test_without_discord_it_waits_quietly(t) -> void:
	var tries := [0]
	var discord := Discord.new()
	discord.opener = func():
		tries[0] += 1
		return null
	Engine.get_main_loop().root.add_child(discord)
	discord.show_now({"where": "title"})
	await _wait(0.5)
	t.eq(tries[0], 1, "once, then not again for half a minute")
	var left := Discord._left_running.size()
	discord.queue_free()
	await _wait(0.1)
	t.eq(Discord._left_running.size(), left, "and it stops straight away")


func test_discord_going_away_is_tried_again_later(t) -> void:
	var fake := preload("res://tests/fake_discord.gd").new()
	var opened := [0]
	var discord := Discord.new()
	discord.opener = func():
		opened[0] += 1
		return fake
	Engine.get_main_loop().root.add_child(discord)
	await _wait(0.3)
	fake.is_gone = true
	await _wait(Discord.PING_SECONDS + 0.5)
	t.eq(opened[0], 1, "not straight back")
	discord.queue_free()
	await _wait(0.1)


func test_solo_until_its_open(t) -> void:
	t.eq(DiscordWire.where_for(false, false, false, false), "title")
	t.eq(DiscordWire.where_for(true, true, true, true), "title", "still on the menus")
	t.eq(DiscordWire.where_for(true, false, true, false), "solo", "hosting, not open to friends yet")
	t.eq(DiscordWire.where_for(true, false, true, true), "friends", "open")
	t.eq(DiscordWire.where_for(true, false, false, false), "friends", "joined someone")


func test_discord_can_start_the_game_from_a_folder_with_spaces(t) -> void:
	var entry := Discord.launch_entry("C:/Games/Dusk One (test)/Dusk One.exe")
	t.ok(entry.begins_with("Windows Registry Editor Version 5.00"))
	t.ok(entry.contains("[HKEY_CURRENT_USER\\Software\\Classes\\discord-%s\\shell\\open\\command]" % DiscordWire.APP_ID))
	t.ok(entry.contains("@=\"\\\"C:\\\\Games\\\\Dusk One (test)\\\\Dusk One.exe\\\"\""), "the exe in quotes, its slashes doubled")
	t.ok(entry.contains("\"URL Protocol\"=\"\""))


func test_discord_shows_the_games_name(t) -> void:
	var activity := DiscordWire.activity_for({"where": DiscordWire.TITLE})
	t.eq(activity.assets.large_text, Brand.NAME)
