# Steam presence and joining

Status: draft for the owner's approval, 17 December 2026.

## Why

Tallowwood is on Steam (app 5902640, depot 5902641, Early Access, not yet released). The owner wants:

- friends to see in Steam what you're doing, as they already can in Discord;
- friends to get in with Steam's own **Join game** and **Invite to game**, instead of passing a join code around.

Today every way in goes through the host's router. The game asks the router to open a port (UPnP), and the join code
holds the host's public address. That fails when the router says no, or when the internet plan shares one public
address between homes, which several Australian providers do by default. When it fails, nobody gets in. Steam can
carry the game through Valve's relays instead, which needs no router and hides the host's address. Of all the things
that could stop a night with friends, a closed router is the most likely, and the relays fix it.

## What the owner decided

- **Steam joins go through Steam's relays (approach B),** not by passing the join code.
- **The status wording reuses Discord's.**
- **Everyone in the game shows Join, not only the host.**
  - Anyone who is a Steam friend of the host can come in through any player's Join button, or an invite from any player.
  - **The host decides in settings whether friends of friends can join.** With that on, anyone who reached a Join
    button or an invite can come in. With it off, someone who isn't the host's Steam friend is turned away.
- **Build order:** the status first, then Join and Invite over the relays, so the first half can be tested sooner.
- **No tester yet (17 December).** Both halves get built and go in together as one change. Everything that can be
  checked on the owner's PC is checked there. The owner tries a real Steam Join with a friend when that's possible,
  which may not be until Steam has reviewed the game. Until then, the hand-over and the changelog say plainly that a
  Join between two PCs hasn't been seen yet.

## Approaches considered

| | How a Steam join connects | Trade-off |
|---|---|---|
| **A** | Steam only passes the existing join code, like Discord does | Small. Still fails whenever the router does, and every Steam friend can read the host's address |
| **B (chosen)** | Steam carries the game through Valve's relays (Steam Networking Sockets), next to today's connection | Bigger: a second route inside `Link`. Works with no router setup, and hides the host's address |

For the add-on there was one sensible choice: **GodotSteam's GDExtension plug-in**, version 4.24, MIT licence, built on
Steamworks SDK 1.65, for Godot 4.4 and newer. It ships as `godotsteam-4.24-gdextension-plugin-4.4.zip` (27.4 MB) from
`codeberg.org/godotsteam/godotsteam`, release `v4.24-gde`. It's downloaded only after the owner says yes.

- The other GodotSteam builds need custom export templates (around 330 MB) and a custom editor.
- GodotSteam's separate MultiplayerPeer add-on was ruled out. `Link` doesn't use Godot's MultiplayerPeer, and that
  add-on's latest release targets Godot 4.5.1 and Steamworks 1.62.

## Goals

### 1. Status in Steam

Everyone on Steam shows "Tallowwood", then a line of status, using the same states as Discord:

| Where | What friends see |
|---|---|
| Title screen or making a character | On the title screen |
| Playing alone, game not open | Playing solo · Day N |
| Host with the game open, or joined someone's game | Playing with friends · Day N · H of 10 |

- Everyone in one game is grouped together in Steam's friends list.
- At 10 of 10, nobody shows Join.
- Steam only shows wording from a localisation file uploaded in Steamworks (Rich Presence). The builder writes the
  file in the repo. The owner uploads it, or gives the OK for it to be uploaded. Until then friends see only
  "Tallowwood", and nothing breaks.

### 2. Join and Invite over Steam's relays

- **Join game** shows on everyone in an open game, as long as there's room.
- **Invite to game** in Steam's friends list works the same way.
- **An Invite Steam friends button** goes on the Invite friends page (Esc, then Invite friends). It opens Steam's own
  friend picker, which sends the same invite. It's only there when Steam is running.
- **A friend who clicks Join or accepts an invite** gets in the same way as with Discord:
  - **On the title screen:** straight in, as the character they last played. Someone who has never made a character
    makes one first.
  - **Already playing:** a notice asks whether to leave this game to join. A host with friends in the game is warned
    that it closes the game for everyone there.
  - **Busy** (loading, arriving, the morning card): the join waits until the game is ready.
  - **Tallowwood closed:** Steam opens it, and it carries on into the game.
- **Steam joiners need no code and no password.** Steam vouches for who they are.
- **Who gets in:**
  - Friends of friends off (the default): the joiner must be the host's Steam friend.
  - Friends of friends on: anyone who reached a Join button or an invite for this game.
  - Either way, someone who already has a character on this land gets back in, because the host let them in once
    already. The host recognises them by the token in their hello, the same way it does for code joiners.
  - Turned away: "Only the host's Steam friends can join this game." The joiner gets Back.
- **An old Join or invite stops working once the host closes the game or opens it again.** It carries that opening's
  party ID, which is made new each time.
- **Everything else is unchanged:** the ten-player limit, old versions turned away, the same PC turned away, and the
  quiet and too-fast limits.

### 3. The Friends of friends setting

- **"Friends of friends can join"** goes in the Esc menu, below Show in Discord. It's only shown when Steam is running.
- It's off by default and kept per PC, in the existing settings file, like the Discord switch.
- It only matters while this PC hosts, and a change applies to the next person who knocks.

### 4. Without Steam, nothing changes

- **Zip players:** the GitHub zip ships the same files. If Steam isn't running, isn't installed, or this Steam account
  doesn't own Tallowwood, the game carries on quietly with no Steam status and no Steam route. There are no errors and
  no surprise windows.
- **Join codes, typed addresses, passwords and the router** stay exactly as they are, for zip players and anyone not on
  Steam.
- **One game can hold both kinds of player.** A host on Steam takes Steam joiners and code joiners at the same time.
- **Discord presence and Discord Join** are untouched.

## Non-goals

- Lobbies, matchmaking or a server browser for strangers.
- Steam achievements, cloud saves, the workshop, stats or overlay purchases.
- Mac or Linux. The build is Windows 64-bit only.
- Moving Discord Join onto the relays.
- Steam voice or chat inside the game.
- Using Steam accounts as in-game identity. Players are still recognised by their per-PC token, so saves and old
  characters are untouched.

## Anti-goals

- **The game must never fail to start, or show an error, because Steam is missing.** That covers Steam not running, the
  Steam DLLs missing, and the account not owning the game. No script may name GodotSteam's `Steam` class directly. Every
  call goes through one wrapper that finds the singleton at run time (`Engine.has_singleton("Steam")`), so scripts
  still compile without the add-on.
- **The host's public address is never sent through Steam.** The relay route doesn't need it.
- **Nothing on the host's side may wait on Steam.** No blocking calls on the main thread beyond Steam's own
  non-blocking API.
- **Tests never talk to the real Steam.** They use a fake, as the Discord tests do.
- **No `SteamAPI_RestartAppIfNecessary`.** The zip must keep running when it's started outside Steam.

## Constraints

- **Engine:** Godot 4.8, GDScript, renderer `gl_compatibility`, Windows 64-bit.
- **Shipped files:** GodotSteam adds two DLLs that ship next to `Tallowwood.exe`: the GodotSteam library
  (`libgodotsteam.windows.template_release.x86_64.dll` or similar, depending on how the zip names it) and
  `steam_api64.dll`.
  - They go in the Steam build script, `steam/app_build_5902640.template.vdf`, which today maps only the exe and the
    Godot licence. `steam/` lives in the main checkout and isn't in git.
  - They go in the release steps in `game/CHANGELOG.md` and in the GitHub zip.
  - GodotSteam's MIT licence goes beside `GODOT-LICENSE.txt`.
  - Steam still needs no redistributables installed. These DLLs ship as part of the game.
- **Saves:** old saves are untouched. Nothing new goes in a save.
- **Messages between PCs:** `welcome` gains the host's Steam ID, so joiners can point their Join at the host. Everyone
  needs the same version anyway, and `hello` already turns old versions away.
- **Words:** every new line of text follows the owner's rules:
  - pixel text;
  - fits the smallest window, 1090×617;
  - no he/she/they/them for a person.
- **Test runs:** windows go on the owner's side monitor (`--position 4640,90`) and never take keyboard focus. Test saves
  use their own folder (`Session.folder`).
- **The owner's accounts:** never enter the owner's Steam login or Steam Guard codes. Never publish Steamworks settings
  without the owner's OK.

## The how, as far as decided

- **`net/steam.gd`: one wrapper node owned by `Main`, next to `Discord`.**
  - It finds the `Steam` singleton at run time and starts it with app ID 5902640.
  - If that fails, it stays off for the rest of the run.
  - It runs Steam's callbacks each frame.
  - It exposes:
    - `is_on()`;
    - `my_id()`;
    - `show_now(now)`, taking the same `now` dictionary `Around.discord_now()` builds, plus the host's Steam ID;
    - `is_friend(id)`;
    - `invite()`, which opens the friend picker with the current connect string;
    - the signal `join_asked(connect)`.
- **Pure functions that tests can reach** (a `SteamWire`, like `DiscordWire`):
  - the presence keys for a state (`steam_display`, the day, the head count, `steam_player_group`,
    `steam_player_group_size`, `connect`);
  - making and reading the connect string, which carries the host's Steam ID and the party ID and nothing else;
  - reading a connect string from the command line, for when Steam starts the game cold.
- **Route: `Link` gains a Steam route beside ENet.**
  - The host listens on both at once. The Steam route uses a P2P listen socket on a fixed virtual port.
  - A Steam joiner connects only by Steam.
  - Peer numbers are shared across both routes, so `Session` never knows which route a peer came by.
  - The route keeps every behaviour `Session` relies on: `opened`, `closed` (with on-purpose), `arrived`, the reliable
    and latest-only channels, `here` heartbeats, the quiet and flood limits, `cut`, and `take_bytes_on_the_wire`.
  - `house_of(peer)` gives the Steam ID for a Steam peer, so the per-house limits still work.
- **The door:**
  - A Steam joiner knocks with a new kind, `Door.STEAM`, carrying the party ID.
  - The host checks that the party matches. Then, unless friends of friends is on or the hello's token already has a
    character on this land, it checks that the connection's Steam ID, as Steam itself reports it, is the host's
    Steam friend.
  - The rest of the hello, door, knock and welcome flow is unchanged.
- **`Around`** gets Steam's `join_asked` and goes down the same path as a Discord join: held while busy, the leave-first
  notice, the last character or making one first.
  - Starting with Tallowwood closed is handled by reading the connect string from the command line once the title
    screen is ready.
- **Router news:** while the Steam route is open, a router that's closed or shared mustn't say "friends can't get in".
  It says that only Steam friends can, and that codes won't work until the port is open.

## Calls made in writing this (Claude's, for the owner to check)

1. **The add-on is GodotSteam GDExtension 4.24.** It's downloaded only after the owner's yes.
2. **There's no "Show in Steam" switch.** Steam's own Invisible setting covers it, and Join only appears once the game is
   open.
3. **The connect string carries the party ID,** so a Join or invite stops working once that opening ends, and someone
   who only knows the host's Steam ID can't just connect.
4. **The Friends of friends setting** sits in the Esc menu, is kept per PC and is off by default.
5. **The relay route sits inside `Link`,** so `Session`'s rules (limits, door, welcome) apply to both routes without
   being written twice.
6. **Steam alone is enough to open a game.**
   - If this PC can't use its port but Steam is on, the game opens over Steam only.
   - Codes and the typed address don't work then, and the Invite friends page says so.
   - Today "port in use" stops Co-op hosting. With Steam on, it no longer does.
7. **Joiners get an Invite Steam friends button too,** in their Esc menu when Steam is on. It only opens Steam's friend
   picker: there are no codes or password, and it opens nothing. The host's button stays on the Invite friends page.
8. **Steam is only switched on in exported builds,** as Discord is. Tests and editor runs never start it.
9. **The add-on's files are committed under `game/addons/`,** so an export (and the GitHub repo) has everything it
   needs.
10. **Big messages are split on the Steam route.** Steam takes at most 512 KB per message, but `welcome` can be far
    bigger, so the route splits and rejoins them, and `Session` never sees the difference.
11. **Returning players get back in over Steam** even when they aren't the host's Steam friend, as long as they
    already have a character on this land. The owner didn't answer this one, so it's Claude's pick, for the owner to
    check.
12. **A held Steam join survives "make a character first".** The join is kept, not typed into the address box, and
    carries on once the character's made.

## Left to the builder

- The exact presence key names and localisation tokens, and how often to refresh (a few seconds is fine).
- The virtual port number and the socket options.
- How the Steam route maps Steam's send flags onto the two channels.
- Where the Invite Steam friends button sits on the Invite friends page.
- The exact text of the connect string, as long as it is only the host's Steam ID and the party ID.

## Risks to check first

- **Godot 4.8:** GodotSteam says "4.4 and newer" and has Godot 4.8 builds of its other editions, but the plug-in hasn't
  been seen running here. The first build step loads it in an exported build and checks that Steam starts. It also
  checks that the game still starts with Steam closed and with the DLLs removed.
- **The overlay:** Steam's friend picker needs the Steam overlay, and the overlay hasn't been tried with Tallowwood's
  OpenGL renderer. If it doesn't show, the button is dropped, and "Invite to game" in the friends list stays.
- **Testing on one PC:** the status can be checked on the owner's PC. A real Join over the relays needs a second Steam
  account on a second PC, so it needs a friend and the owner's time.

## Still to try with a friend

There's no tester yet. The owner will try these when they can.


- A Join click and an invite reaching a friend's game, with the game open and with it closed.
- A friend of a friend turned away with the setting off, and let in with it on.
- A game with both a Steam joiner and a code joiner in it.
