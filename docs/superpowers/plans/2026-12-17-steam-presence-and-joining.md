# Steam Presence and Joining Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show what each player is doing in Steam, and let Steam friends join or invite each other through Valve's relays,
with no router or code, while the game still runs without Steam.

**Architecture:**
- `net/steam_wire.gd` holds the pure parts: the presence keys, the connect string and the localisation tokens.
- `net/steam_app.gd` is the only script that touches GodotSteam. It finds the `Steam` singleton at run time, keeps the
  presence, hears Join, and offers a small socket API.
- `Link` is split into routes:
  - `EnetRoute` is today's ENet code, moved.
  - `SteamRoute` uses `SteamApp`'s sockets.
  - Peer numbers are shared, so `Session` can't tell the routes apart.
- `Session` gets a Steam door: the party plus friendship, or friends of friends, or a returning token.
- `Around`, the Esc menu and the Invite page get the Steam join flow and buttons.

**Tech Stack:** Godot 4.8 GDScript; GodotSteam GDExtension 4.24 (Steamworks SDK 1.65); Steam Networking Sockets (P2P
over Valve's relays); Steam Rich Presence.

**Spec:** `docs/superpowers/specs/2026-12-17-steam-presence-and-joining-design.md`

## Global Constraints

- **App and add-on:** Steam app ID `5902640`. The add-on is `godotsteam-4.24-gdextension-plugin-4.4.zip` (27.4 MB) from
  `https://codeberg.org/godotsteam/godotsteam/releases/download/v4.24-gde/godotsteam-4.24-gdextension-plugin-4.4.zip`.
  Download it only after the owner says yes.
- **No script may name GodotSteam's `Steam` class.**
  - The singleton is reached only in `net/steam_app.gd`, through `Engine.has_singleton("Steam")` and
    `Engine.get_singleton("Steam")`.
  - No new `class_name` may be `Steam`.
- **Steam starts only in exported builds** (`OS.has_feature("template")`), like Discord. Tests and editor runs never
  start it.
- **Tests never talk to the real Steam.** They use `tests/fake_steam.gd`.
- **No `restartAppIfNecessary`.** If Steam fails to start, nothing Steam shows, and nothing errors.
- **The connect string carries only the host's Steam ID and the party ID.** It never carries an IP address.
- **Ten players at most** (`Session.MOST_PLAYERS`). At ten here, nobody's presence has `connect`.
- **Saves are untouched.** Only the `welcome` message changes: it gains `steam_host: String`.
- **Words:**
  - pixel text;
  - fits a 1090×617 window;
  - no he/she/they/them for a person.
- **Test windows:** on the side monitor with `--position 4640,90`, never taking keyboard focus. Test saves go in their
  own folder (set `Session.folder`).
- **The owner's accounts:**
  - Never enter the owner's Steam login or Steam Guard codes.
  - Never change or publish Steamworks settings without the owner's OK. That includes uploading the localisation file
    and making beta branches.
  - Never upload a build without the owner's OK.
- **Merging:** nothing is merged or pushed until the owner says so.

## Review Focus

1. **Steam isn't there.** That covers Steam closed, the DLLs deleted, and an account that doesn't own the game. The game
   starts, there are no errors, and no Steam rows or buttons show. Pinned in Task 1 (by hand) and Task 9 (Esc menu with
   no `SteamApp`).
2. **A Steam joiner's welcome is bigger than one Steam message (512 KB).** It arrives whole. A peer that sends a split
   message past the size limit is cut, not kept in memory. Pinned in Task 6.
3. **A Join or invite from an earlier opening (stale party).** The joiner is told it has run out, and nobody waits
   forever. Pinned in Task 7.
4. **Steam goes away mid-game.** Steam peers close as not-on-purpose, code joiners stay, and nothing errors. Pinned in
   Task 6.
5. **An eleventh Steam joiner.** They're told there's no room, and presence at 10 of 10 has no `connect`. Pinned in
   Tasks 2 and 7.

---

### Task 1: GodotSteam in the project, Steam starts quietly

**Files:**
- Create: `game/addons/godotsteam/`. Keep only the `.gdextension` file (trimmed to Windows x86_64 debug and release),
  the two Windows x86_64 GodotSteam libraries, `steam_api64.dll`, and the plug-in's licence.
- Create: `game/net/steam_app.gd` (`class_name SteamApp`, extends `Node`)
- Modify: `game/view/main.gd:84-85` (next to `uses_discord`)
- Modify: `game/tools/make_license.gd` (append GodotSteam's MIT licence, and a line that `steam_api64.dll` is
  Valve's Steamworks API, redistributed under the Steamworks SDK licence)
- Test: `game/tests/test_steam_app.gd`

**Interfaces:**
- **Produces:**
  - `SteamApp.start(api: Variant = null) -> bool`
    - `api` is the singleton, or a fake.
    - With null, it uses `Engine.get_singleton("Steam")` if `Engine.has_singleton("Steam")`, otherwise it stays off.
    - It calls the init with app ID 5902640 and treats any non-OK status as off.
  - `is_on() -> bool`
  - `my_id() -> int`, which is 0 when off.
  - `Main.uses_steam := OS.has_feature("template")` and `Main.steam: SteamApp`, which is null when not used or not on.
  - While on, `_process` runs Steam's callbacks.

- [ ] **Step 1: Ask the owner before downloading.** Name the file, the source and the size (27.4 MB). Wait for yes.
- [ ] **Step 2: Unpack and trim.**
  - Download to the scratchpad, and unzip into a fresh empty folder there.
  - Copy only the files listed above into `game/addons/godotsteam/`.
  - Read the `.gdextension` file and the shipped docs (the XML class reference or `README`). Write the exact names and
    signatures used later into a comment at the top of `steam_app.gd`:
    - the init call;
    - `run_callbacks`;
    - `getSteamID`;
    - `setRichPresence`;
    - `getFriendRelationship`;
    - `activateGameOverlayInviteDialogConnectString`;
    - the join-request signal;
    - the networking-sockets calls: `initRelayNetworkAccess`, `createListenSocketP2P`, `connectP2P`,
      `acceptConnection`, `closeConnection`, `closeListenSocket`, `sendMessageToConnection`,
      `receiveMessagesOnConnection`, `getConnectionInfo`, and the connection-status signal;
    - the send-flag constants.
  - If the plug-in has a project setting that starts Steam on its own, leave it off.
- [ ] **Step 3: Write the failing tests** in `tests/test_steam_app.gd`:
  - `test_off_without_steam`: `SteamApp.new().start(null)` in tests gives false; `is_on()` false; `my_id()` 0.
  - `test_off_when_init_fails`: a fake `api` whose init returns a failing status gives false.
  - `test_on_with_a_working_steam`: a fake `api` that returns OK and `getSteamID() == 76561198000000001` gives true,
    and `my_id()` is that number.
- [ ] **Step 4: Run** `godot --headless --path . -s tests/run.gd`. Expect the three tests to fail.
- [ ] **Step 5: Implement `SteamApp.start`, `is_on` and `my_id`, and in `Main` create `SteamApp` beside `Discord`.**
  Keep it only if `start()` returns true.
- [ ] **Step 6: Run the tests.** All pass, and the rest of the suite is unchanged.
- [ ] **Step 7: See it in an export.**
  - Run `godot --headless --path . -s tools/make_license.gd`, then
    `godot --headless --path . --export-release "Tallowwood" "dist/Tallowwood.exe"`.
  - Confirm `dist/` holds the GodotSteam DLL and `steam_api64.dll`.
  - Run `dist/Tallowwood.exe --position 4640,90` three ways, and see the title screen with no error dialog each time:
    1. with Steam running: `is_on()` is true (print it once);
    2. with Steam closed;
    3. with the two DLLs moved out of `dist/`.
  - Close each by its process ID.
- [ ] **Step 8: Commit.** `git add game/addons game/net/steam_app.gd game/view/main.gd game/tools/make_license.gd game/tests/test_steam_app.gd`,
  then `git commit -m "Steam: GodotSteam 4.24 in the game, starting quietly only when Steam's there"`

### Task 2: What Steam shows, as plain data

**Files:**
- Create: `game/net/steam_wire.gd` (`class_name SteamWire`)
- Create: `game/tools/steam_rich_presence.vdf` (Steam's localisation file, for the owner to upload)
- Test: `game/tests/test_steam_wire.gd`

**Interfaces:**
- **Consumes:** `DiscordWire.TITLE/SOLO/FRIENDS` and `DiscordWire.where_for(...)`. The `now` dictionary is the one
  `Around.discord_now()` builds, plus `steam_host: String`, which is "" when there's no Steam host.
- **Produces:**
  - Constants:
    - `APP_ID := 5902640`;
    - `MOST := 10`;
    - `VIRTUAL_PORT := 7`;
    - `JOIN_FLAG := "+tallowwood_join"`;
    - `TOKENS := {DiscordWire.TITLE: "#Title", DiscordWire.SOLO: "#Solo", DiscordWire.FRIENDS: "#Friends"}`;
    - `KEYS := ["steam_display", "day", "here", "steam_player_group", "steam_player_group_size", "connect"]`.
  - `static func presence_for(now: Dictionary) -> Dictionary`. It always has every key in `KEYS`, using "" for unset,
    so a key that's gone is cleared.
  - `static func connect_for(host_id: String, party: String) -> String`, giving `"+tallowwood_join <host_id>:<party>"`.
  - `static func read_connect(text: String) -> Dictionary`, giving `{host: int, party: String}` or `{}`.
    - It accepts the string with or without the flag.
    - The host must be all digits and greater than 0.
    - The party must be 16 hex characters.
  - `static func connect_from_args(args: PackedStringArray) -> String`, giving the `"<id>:<party>"` after `JOIN_FLAG`,
    or "".

- [ ] **Step 1: Write the failing tests.**
  - `test_title`: `presence_for({"where": "title"})` has `steam_display == "#Title"`, and `day`, `here`, `connect` and
    `steam_player_group` all "".
  - `test_solo`: `{"where": "solo", "day": 3}` gives `"#Solo"`, `day == "3"` and no `connect`.
  - `test_friends`: `{"where": "friends", "day": 4, "here": 3, "party": "0123456789abcdef", "steam_host": "76561198000000001"}`
    gives:
    - `"#Friends"`, `here == "3"`;
    - `steam_player_group == "0123456789abcdef"`, `steam_player_group_size == "3"`;
    - `connect == "+tallowwood_join 76561198000000001:0123456789abcdef"`.
  - `test_no_join_when_full`: the same with `here: 10` gives `connect == ""`.
  - `test_no_join_without_a_steam_host`: `steam_host: ""` gives `connect == ""`.
  - `test_connect_never_has_an_address`: for the friends case, `connect` matches `^\+tallowwood_join \d+:[0-9a-f]{16}$`.
  - `test_read_connect`:
    - the round trip `read_connect(connect_for("76561198000000001", "0123456789abcdef"))` gives
      `{host: 76561198000000001, party: "0123456789abcdef"}`;
    - `"76561198000000001:0123456789abcdef"` (no flag) reads the same;
    - `"1.2.3.4:5"`, `"abc:0123456789abcdef"`, `"7656:xyz"` and `""` each give `{}`.
  - `test_connect_from_args`:
    - `["--position", "1,1", "+tallowwood_join", "765:0123456789abcdef"]` gives `"765:0123456789abcdef"`;
    - with no flag, it gives "".
  - `test_tokens_match_the_file`: parse `res://tools/steam_rich_presence.vdf` as text. Every value of `TOKENS` appears
    as a token, and `#Friends` uses `%day%` and `%here%`.
  - `test_most_is_sessions`: `SteamWire.MOST == Session.MOST_PLAYERS`.
- [ ] **Step 2: Run** the suite, and expect these to fail.
- [ ] **Step 3: Implement `SteamWire`, and write the localisation file exactly:**

```
"lang"
{
	"english"
	{
		"tokens"
		{
			"#Title"	"On the title screen"
			"#Solo"	"Playing solo · Day %day%"
			"#Friends"	"Playing with friends · Day %day% · %here% of 10"
		}
	}
}
```

- [ ] **Step 4: Run** the suite. Everything passes.
- [ ] **Step 5: Commit.** `git commit -m "Steam: what friends see, as plain data, and the wording file for Steamworks"`

### Task 3: SteamApp keeps the presence and hears Join

**Files:**
- Modify: `game/net/steam_app.gd`
- Create: `game/tests/fake_steam.gd`. In this task it's only the singleton fake. Task 6 adds the networking.
- Test: `game/tests/test_steam_app.gd`

**Interfaces:**
- **Consumes:** `SteamWire.KEYS`, `SteamWire.connect_from_args`.
- **Produces:**
  - `signal join_asked(connect: String)`.
  - `show_now(presence: Dictionary) -> void`. It sends only the keys whose value changed since the last call. The
    first call sends every key.
  - `is_friend(id: int) -> bool`. True only when the relationship is "friend" (Steamworks value 3).
  - `invite(connect: String) -> void`. It opens the overlay's invite dialog with the connect string. It does nothing
    when off.
  - `launch_connect() -> String`. This is `SteamWire.connect_from_args(OS.get_cmdline_args())`, worked out once at
    `start()`.
  - When the singleton's join-request signal fires, `join_asked` is emitted with its connect string.

- [ ] **Step 1: Write the failing tests.**
  - `test_presence_sends_only_changes`: two `show_now` calls with only `day` different. The fake has 6 calls, then 1
    more, for `day`.
  - `test_presence_off_does_nothing`: an app that isn't on makes no calls and raises no error.
  - `test_friends`: the fake says 3 for one ID and 0 for another, giving `is_friend` true and false.
  - `test_join_request_becomes_join_asked`: the fake emits its join signal with `"+tallowwood_join 765:0123456789abcdef"`,
    and `join_asked` carries that string.
  - `test_invite_opens_the_dialog`: `invite("x")` gives the fake one call with "x".
- [ ] **Step 2: Run** and see them fail.
- [ ] **Step 3: Implement** them with the exact GodotSteam names recorded in Task 1. The fake mirrors those names.
- [ ] **Step 4: Run.** Everything passes.
- [ ] **Step 5: Commit.** `git commit -m "Steam: keep the status up to date, and hear Join"`

### Task 4: The game tells Steam what you're doing

**Files:**
- Modify: `game/view/around/around.gd:212-222` (`_process`) and `:507-523` (`discord_now`)
- Modify: `game/net/session.gd`: add `steam_host() -> String`, plus the `welcome` field. Task 7 does the door. Here
  the host's own ID is enough.
- Modify: `game/net/messages.gd`: add `"steam_host": TYPE_STRING` to `welcome`'s fields.
- Test: `game/tests/test_session.gd` and `game/tests/test_discord_join.gd` (or a new `test_steam_join.gd` reusing its
  `_begin`)

**Interfaces:**
- **Consumes:**
  - `SteamWire.presence_for`;
  - `SteamApp.show_now`, `my_id`;
  - `Session.party()`.
- **Produces:**
  - `Session.steam: SteamApp` (null unless on). `Main` sets it in this task, right after starting `SteamApp`.
  - `Session.steam_host() -> String`:
    - for the host: `str(steam.my_id())` when Steam's on and the game is open;
    - for a joiner: what `welcome` carried;
    - otherwise "".
  - `Around.steam_now() -> Dictionary`, which is `discord_now()` plus `steam_host`.
  - Every `DISCORD_SECONDS`, `Around` also calls `_main.steam.show_now(SteamWire.presence_for(steam_now()))` when
    `_main.steam != null`.

- [ ] **Step 1: Write the failing tests.**
  - In `test_session.gd`, `test_joiners_learn_the_steam_host`:
    - the host session has a fake `steam` with `my_id() == 765`;
    - after `joining("Jo")`, `jo.steam_host() == "765"`;
    - a host without Steam gives `""`.
  - In the Around test, `test_steam_now_for_a_joiner`: with `Session.steam_host()` set, `steam_now()` has the same
    `where`, `party` and `here` as `discord_now()`, plus that `steam_host`.
- [ ] **Step 2: Run** and see them fail.
- [ ] **Step 3: Implement.** Include `steam_host` in the host's `welcome`, and keep it on the joiner.
- [ ] **Step 4: Run** the full suite. Everything passes, including the existing `test_everyone_shares_a_party_for_discord`.
- [ ] **Step 5: See it on the owner's PC.**
  - Export, and run the exe with Steam running.
  - Log once what `SteamApp` read back for its own keys. Use `getFriendRichPresence(my_id, "steam_display")` if the
    plug-in has it; otherwise log what was set.
  - Do this on the title screen, playing solo, and with the game opened by Invite friends.
  - Take a screenshot of the owner's Steam friends list showing "Tallowwood".
    - The wording only shows after the localisation file is uploaded, which waits for the owner's OK.
    - Note in the hand-over which of these were seen.
- [ ] **Step 6: Commit.** `git commit -m "Steam: show what you're doing, from the same states as Discord"`

### Task 5: Link carries its connection in a route, with nothing changed

**Files:**
- Create: `game/net/enet_route.gd` (`class_name EnetRoute`). Today's ENet code from `link.gd` moves here.
- Modify: `game/net/link.gd` (all of it)
- Test: the existing `game/tests/test_session.gd` and `test_rescue.gd`, unchanged

**Interfaces:**
- **Produces:** the route shape every route has, with `handle` meaning `ENetPacketPeer` here and a connection `int` on
  Steam:
  - `poll() -> Array`, with every event since the last call, each one of:
    - `["opened", handle]`
    - `["closed", handle, on_purpose: bool]`
    - `["arrived", handle, bytes: PackedByteArray]`
  - `send(handle, bytes: PackedByteArray, latest_only: bool) -> void`
  - `drop(handle) -> void`, which closes at once without an event
  - `house_of(handle) -> String`
  - `take_bytes_sent() -> int`
  - `flush() -> void`
  - `close() -> void`, which tells every open handle it's leaving
- **`Link` keeps its public API and signals as they are, and adds:**
  - `routes() -> Array`
  - `steam_id_of(peer: int) -> int`, which is 0 for a non-Steam peer and becomes real in Task 6
  - `has_enet() -> bool`
- **Peer numbers:**
  - The host's peer is still `Link.HOST`.
  - Each new connection on any route gets `_last_number + 1`.
  - `_peers[number]` holds `{route, handle, quiet, since, counts, total}`.

- [ ] **Step 1: Run** the suite, and write down the pass count.
- [ ] **Step 2: Move the ENet code into `EnetRoute`, keeping the same behaviour:**
  - the timeouts;
  - `MOST_EVENTS_PER_STEP`;
  - the failure count;
  - `LEAVING`;
  - the channels;
  - the address-to-house rule.

  Then make `Link` loop over its routes.
- [ ] **Step 3: Run** the suite. Same pass count, no new failures.
- [ ] **Step 4: Run the existing two-PC test by hand.** That's `godot --path . -s tools/net_check.gd`, if it exists (see
  `game/tools`), or two exported copies on 127.0.0.1. A friend joins and walks about.
- [ ] **Step 5: Commit.** `git commit -m "Link: the connection lives in a route, so another can sit beside it"`

### Task 6: The Steam route

**Files:**
- Create: `game/net/steam_route.gd` (`class_name SteamRoute`)
- Modify: `game/net/steam_app.gd` (the socket API)
- Modify: `game/net/link.gd` (`host_steam`, `join_steam`, `steam_id_of`)
- Modify: `game/tests/fake_steam.gd` (a `FakeSteamNet` that wires fake `SteamApp`s together by ID)
- Test: `game/tests/test_steam_route.gd`

**Interfaces:**
- **Consumes:** the route shape from Task 5; `SteamWire.VIRTUAL_PORT`.
- **Produces, on `SteamApp` (the fake has the same):**
  - `listen() -> int`, the listen socket, or -1
  - `stop_listening(socket: int) -> void`
  - `connect_to(id: int) -> int`, the connection, or -1
  - `accept(conn: int) -> bool`
  - `close(conn: int, on_purpose: bool) -> void`
    - The end reason is 1001 for on purpose and 1000 otherwise. 1000 is Steamworks' `k_ESteamNetConnectionEnd_App_Min`.
  - `send(conn: int, bytes: PackedByteArray, reliable: bool) -> bool`
    - Reliable is Steam's reliable flag.
    - Latest-only is unreliable, with no Nagle delay.
  - `receive(conn: int) -> Array[PackedByteArray]`
  - `take_changes() -> Array[Dictionary]`, each `{conn: int, id: int, socket: int, state: String, on_purpose: bool}`
    - `state` is one of `"asking"`, `"open"`, `"closed"`.
    - It comes from the connection-status signal, which is queued.
  - `start()` also calls `initRelayNetworkAccess()`.
- **Produces, on `SteamRoute`:**
  - `SteamRoute.listening(app) -> SteamRoute` or null, and `SteamRoute.joining(app, host_id: int) -> SteamRoute` or null.
  - It accepts every `"asking"` connection on its socket. The door decides who stays.
  - `house_of(conn)` gives `"steam:%d" % id`.
  - **Splitting:** every message starts with one byte.
    - `0` means whole. `1` means a part with more to come. `2` means the last part.
    - Parts are at most `PART_BYTES := 500000` of payload.
    - Parts only go reliable. Steam keeps reliable messages in order on one connection.
    - A peer whose rejoined message passes `MOST_JOINED_BYTES := 2097152` is dropped, with a `closed` event marked
      not on purpose.
- **Produces, on `Link`:**
  - `host_steam(app: SteamApp) -> Error`. Adds a listening route. Works with or without ENet.
  - `join_steam(app: SteamApp, host_id: int) -> Error`.
  - `steam_id_of(peer) -> int`.
  - `is_open()` is true while any route is open.

- [ ] **Step 1: Write the failing tests** in `test_steam_route.gd`, using `FakeSteamNet` with apps 765 (host) and 766:
  - `test_join_and_talk`:
    - the host's `Link.host_steam`, and 766's `Link.join_steam(765)`;
    - step both for 1 s;
    - the host sees `opened(2)`, and 766 sees `opened(Link.HOST)`;
    - one `send` each way arrives;
    - `steam_id_of(2) == 766` on the host.
  - `test_big_message_arrives_whole`: a 1,200,000-byte message (random bytes) from host to joiner arrives once, equal to
    what was sent.
  - `test_too_big_is_cut`: the joiner sends 5 parts of 500,000 bytes and never a last part. The host gets
    `closed(2, false)` and has no peer 2.
  - `test_leaving_is_on_purpose`: the joiner's `Link.close()` gives the host `closed(2, true)`.
  - `test_steam_goes_away`: `FakeSteamNet.vanish(765)` closes every connection. The joiner gets `closed(Link.HOST, false)`.
  - `test_both_routes_at_once`:
    - the host has `host(port)` and `host_steam`;
    - one ENet joiner on 127.0.0.1 and one Steam joiner;
    - both are `opened` with different numbers;
    - `vanish` drops only the Steam one;
    - the ENet peer still gets messages.
  - `test_latest_only_goes_unreliable`: a `places` message is sent with reliable false. The fake records the flag.
- [ ] **Step 2: Run** and see them fail.
- [ ] **Step 3: Implement** the fake, the `SteamApp` socket API on GodotSteam's real calls (as recorded in Task 1),
  `SteamRoute`, and the `Link` additions.
- [ ] **Step 4: Run** the suite. Everything passes.
- [ ] **Step 5: Commit.** `git commit -m "Link: a Steam route through Valve's relays, beside ENet"`

### Task 7: The Steam door

**Files:**
- Modify: `game/net/session.gd`: `host`, `open_up`, `join_steam`, `_hear_knock`, the constants, and `has_codes`
- Modify: `game/net/door.gd`: `const STEAM := "steam"`. `Door.proof(STEAM, party, salt)` hashes like the other kinds.
- Modify: `game/view/connect_words.gd`: `advice` for the new reasons, and Steam's "can't reach"
- Test: `game/tests/test_session.gd`

**Interfaces:**
- **Consumes:** `Link.host_steam`, `Link.join_steam`, `Link.steam_id_of`, `Link.has_enet`; `SteamApp.is_friend`.
- **Produces:**
  - `Session.friends_of_friends := false`, which `Main` sets from settings.
  - `Session.join_steam(host_id: int, look: Dictionary, party: String) -> Error`. It knocks with kind `Door.STEAM`,
    secret `party`.
  - `Session.has_codes() -> bool`: is host, and `_link.has_enet()`.
  - `Session.host(...)` and `open_up()`:
    - if `steam != null`, also `host_steam`;
    - the game is open if either route opened;
    - the ENet error is returned only when Steam didn't open either.
  - **A knock of kind `Door.STEAM` is let in only if all of these hold:**
    1. it came over the Steam route (`steam_id_of(peer) != 0`);
    2. the proof matches the current `_party`, otherwise `STALE`;
    3. one of:
       - `friends_of_friends`;
       - the hello's token is already in `_tokens`, meaning a returning player;
       - `steam.is_friend(steam_id_of(peer))`.

       Otherwise `NOT_FRIEND`.
  - All the existing checks still apply: version, same PC, full, and too big.
  - Constants, as exact copy:
    - `const NOT_FRIEND := "Only the host's Steam friends can join this game."`
    - `const STALE := "That invite has run out. Ask for a new one."`
  - `ConnectWords.advice`:
    - `NOT_FRIEND` gives "Only the host's Steam friends can join this game. Ask the host to add you as a Steam friend, or to let friends of friends join."
    - `STALE` gives "That invite has run out, because the host's game has closed or opened again since. Ask for a new one."
    - `CANT_REACH` for a Steam join gives "Can't reach the host through Steam. Check that the host is still playing, then press Try again."

- [ ] **Step 1: Write the failing tests.** Use a helper `steam_hosting()` and `steam_joining(owner, id)`, with
  `FakeSteamNet`. The host's ID is 765.
  - `test_a_steam_friend_comes_in`: friend 766 joins with the right party and gets `welcome`.
  - `test_not_a_friend_is_turned_away`: 767 isn't a friend, and gets `NOT_FRIEND`.
  - `test_friends_of_friends_lets_them_in`: with `sam.friends_of_friends = true`, 767 gets in.
  - `test_a_returning_player_gets_back_in`:
    - 767 first joins by code (ENet), then leaves;
    - 767 joins by Steam, with friends of friends off;
    - 767 gets in, under the same player name.
  - `test_an_old_invite_has_run_out`:
    - the party from before `leave()` and `host()` again;
    - the joiner gets `STALE`;
    - `could_not_join` fires within 5 seconds of steps.
  - `test_a_steam_knock_over_enet_is_wrong`: an ENet joiner sending kind `steam` is refused.
  - `test_eleventh_steam_joiner`: with 10 people here, a Steam friend gets `FULL`.
  - `test_steam_only_when_the_port_is_busy`:
    - something else holds the port;
    - the host has Steam on, so `host()` gives `OK`;
    - `is_open()` is true, `has_codes()` is false;
    - a Steam friend gets in.
  - `test_no_steam_no_change`: with `steam == null`, a busy port still fails as today.
- [ ] **Step 2: Run** and see them fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the suite. Everything passes.
- [ ] **Step 5: Commit.** `git commit -m "Session: Steam friends come in with no code, friends of friends if the host says so, and anyone who's been before"`

### Task 8: Join from Steam, in the game

**Files:**
- Modify: `game/view/around/around.gd`: the held join, `_act_on_join`, `_try_to_join`, `_join_typed_address`, and
  `_host` / `_start`'s port check
- Modify: `game/view/main.gd`:
  - set `Session.friends_of_friends` (`Session.steam` is set in Task 4);
  - connect `steam.join_asked` to `around.on_steam_join`;
  - pass `steam.launch_connect()` to `around.on_steam_join` once the title screen is up
- Test: `game/tests/test_steam_join.gd` (built like `test_discord_join.gd`, with `uses_steam = false` and the fake
  injected)

**Interfaces:**
- **Consumes:**
  - `SteamWire.read_connect`;
  - `Session.join_steam`;
  - the existing `notice`, `LEAVE_TO_JOIN`, `CLOSES_FOR_ALL` and `NAME_FIRST`.
- **Produces:**
  - `Around.on_steam_join(connect: String) -> void`.
  - The held join becomes `{from: "discord" | "steam", text: String}`. The Discord behaviour is unchanged.
  - `Around._steam_way: Dictionary`, holding `{host, party}` or `{}`.
    - `_try_to_join` uses it when it's set.
    - `_join_typed_address` uses it when the address box is empty and a Steam join is waiting.
  - The port check in `_host` only stops hosting when `Session.steam == null`.
  - `router.want(...)` and `discord_now()`'s `code` use `Session.has_codes()`, not `is_open()`.
  - New copy: `const BAD_STEAM_JOIN := "That Steam invite didn't say which game. Ask for a new one."`

- [ ] **Step 1: Write the failing tests.**
  - `test_steam_join_from_the_title`: on the title screen with a remembered look named "Jo", `on_steam_join(valid)`
    calls `Session.join_steam` with that host and party. Use a stub, or check `_steam_way` and that loading started.
  - `test_steam_join_asks_before_leaving`: in a game, the notice shows `LEAVE_TO_JOIN`. As a host with friends, it adds
    `CLOSES_FOR_ALL`.
  - `test_steam_join_waits_for_loading`: while loading is visible, nothing happens. Once it's hidden, the join goes ahead.
  - `test_steam_join_needs_a_name_first`: with no remembered name, it opens the Co-op screen with `NAME_FIRST`. Then,
    with a name typed and the address box empty, `_join_typed_address()` joins by Steam.
  - `test_bad_steam_join`: `on_steam_join("rubbish")` shows `BAD_STEAM_JOIN`.
  - `test_try_again_after_steam`: after `could_not_join(CANT_REACH)` on a Steam join, Try again joins by Steam again.
- [ ] **Step 2: Run** and see them fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the full suite. Everything passes, including `test_discord_join.gd`, unchanged.
- [ ] **Step 5: Commit.** `git commit -m "Join from Steam: the same way in as Discord, held while busy, and from a cold start"`

### Task 9: Buttons and words

**Files:**
- Modify: `game/view/around/esc_menu.gd`:
  - the Friends of friends row, for the host, only when Steam is on;
  - Invite Steam friends, for joiners, only when Steam is on and `Session.steam_host() != ""`
- Modify: `game/view/around/invite.gd`: the Invite Steam friends button, and `_rows_for` when there's no ENet
- Modify: `game/view/around/around.gd:486-493` (`_on_router_changed`)
- Modify: `game/view/view_settings.gd`: `load_friends_of_friends(path) -> bool` (default false) and
  `save_friends_of_friends(on, path)`, key `"friends_of_friends"`
- Modify: `game/view/connect_words.gd`
- Test: `game/tests/test_steam_buttons.gd`, and the existing Esc-menu and Invite tests

**Interfaces:**
- **Consumes:**
  - `SteamApp.invite`;
  - `SteamWire.connect_for(Session.steam_host(), Session.party())`;
  - `Session.has_codes()`.
- **Produces, as exact copy:**
  - Esc row: label "Friends of friends". The switch words are "Can join" and "Can't join". The tooltip is "Whether
    people who aren't your Steam friends can join through someone here."
  - Button: "Invite Steam friends".
  - `ConnectWords.STEAM_ONLY := "Only Steam friends can join for now. This PC's port is busy, so codes won't work."`
  - `ConnectWords.STEAM_BUT_ROUTER := "Steam friends can join. Codes won't work until the router lets friends in."`
    - When Steam is on, it replaces `NOT_LET_IN` in `_on_router_changed`.

- [ ] **Step 1: Write the failing tests.**
  - `test_no_steam_rows_without_steam`: with `steam == null`, the Esc menu has no "Friends of friends" or "Invite Steam
    friends" text, for the host or for a joiner.
  - `test_friends_of_friends_switch`:
    - pressing it flips `Session.friends_of_friends`;
    - it's saved in `user://test_view.cfg`;
    - a new menu reads it back.
  - `test_joiner_invite_button`: as a joiner with a fake steam and `steam_host`, pressing the button gives the fake's
    invite the right connect string.
  - `test_invite_page_steam_only`: with `has_codes()` false, `_rows_for` starts with `STEAM_ONLY` and shows no code.
  - `test_router_news_with_steam`: router CLOSED with Steam on gives news `STEAM_BUT_ROUTER`, not `NOT_LET_IN`.
  - `test_menu_fits_the_smallest_window`: at 1090×617, with every Steam row and the Discord row showing, the menu's
    rect lies inside the window.
- [ ] **Step 2: Run** and see them fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the full suite. Everything passes.
- [ ] **Step 5: Look at it.** Take a screenshot of the Esc menu and the Invite page at 1090×617, as host and as joiner,
  from a test run on the side monitor. Save them to the shared notes folder under `steam-shots/`.
- [ ] **Step 6: Commit.** `git commit -m "Steam: Friends of friends switch, Invite Steam friends, and words for a Steam-only game"`

### Task 10: Seen working, and ready to release

**Files:**
- Create: `game/tools/steam_check.gd`
  - Run it with `godot --path . -s tools/steam_check.gd`, with Steam running.
  - It starts `SteamApp` with the real singleton and sets and reads back presence for the title, solo and friends
    states.
  - It makes a real socket pair (the plug-in's `createSocketPair`), if the plug-in has it. Through two `SteamRoute`s on
    it, it sends a 1,200,000-byte message and a `places` message, and checks both arrive.
  - It prints PASS or FAIL for each, and quits.
- Modify: `game/CHANGELOG.md`:
  - a new entry;
  - the release steps: the dist folder now has the two DLLs, and the zip takes everything in `dist`.
- Modify, outside git and only with the owner's OK: `D:\Projects\Plan Ahead\steam\app_build_5902640.template.vdf`. Add
  `FileMapping`s for the GodotSteam DLL and `steam_api64.dll`.

- [ ] **Step 1: Write and run `steam_check.gd`.** Every line says PASS. Paste the output into the hand-over.
- [ ] **Step 2: Export,** and run the exe with Steam running and with it closed. Go title, solo, Invite friends, and
  back, with no errors.
  - With Steam running, press Invite Steam friends and see whether the overlay's friend picker opens. Take a screenshot.
  - Don't send an invite unless the owner asks.
  - If the overlay doesn't show, note it. The friends list's "Invite to game" still works.
- [ ] **Step 3: Write the changelog entry.** Say plainly that a Join between two PCs hasn't been seen yet.
- [ ] **Step 4: Ask the owner** for the vdf change and the localisation upload. Do each only on a yes.
- [ ] **Step 5: Commit.** `git commit -m "Steam: a check against the real thing, and the release steps"`
