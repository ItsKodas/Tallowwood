# Discord presence and joining

Status: draft for the owner's approval, 17 December 2026.

## Why

The owner wants friends to see in Discord that Dusk One is being played, and to join with one click instead of being
sent a join code. A game holds at most 10 players.

## What the owner decided

- **Joining from Discord drops the friend straight into the game, like typing the code.** The host doesn't approve
  each join.
- **Until the host opens the game to friends** (Esc, then Invite friends), Discord says they're playing solo, with no
  Join button.
- **Approach A:** the game talks to the Discord app on the same PC directly, over Discord's local connection. There's
  no add-on and nothing extra to ship. The official Social SDK, through a community add-on, stays as the fallback if
  joining turns out not to work this way.
- **The Discord app is "Dusk One"**, with Application ID `1582848824068804670`, made by the owner. This ID is public and
  goes in the game.

## What the throwaway test showed (17 December)

- Godot can open Discord's local connection as `\\?\pipe\discord-ipc-0`. The usual `\\.\pipe\...` spelling fails in
  Godot's FileAccess. Frames are an op number, a length, then JSON.
- With the real Application ID:
  - Discord accepted a status with a party (1 of 10) and a join secret, and switched on joining (`flags: 2`).
  - It also accepted subscribing to `ACTIVITY_JOIN`.
  - The owner saw "Playing Dusk One" on their profile, and "Invite to play Dusk One" in a DM.
- **Not yet seen:** a friend's click on Join reaching the friend's game. That only happens on a second PC.

## Goals

- **Everyone playing shows in Discord:** "Playing Dusk One", how long for, and what they're doing:

  | Where | Top line | Second line |
  |---|---|---|
  | Title screen or making a character | On the title screen | |
  | Playing alone, game not open | Playing solo | Day N |
  | Host, game open to friends | Playing with friends | Day N, with a party of people here out of 10 |
  | Joined someone else's game | Playing with friends | Day N, with the same party size |

- **The host's status carries a Join button** once the game is open to friends.
  - The join secret is the game's join code, the same one Invite friends shows (the public one, through the router).
  - "Invite to play Dusk One" in a Discord DM sends the same thing.
- **A friend who clicks Join, or accepts an invite, gets into the game the same way as typing that code:**
  - **On the title screen:** straight in, with the character they last played. Someone with no character yet makes one
    first, then goes in.
  - **Already playing elsewhere:** a notice asks whether to leave this game to join. Saying yes saves and leaves first.
  - **The game isn't open:** Discord opens it, as long as it has been opened on that PC before. Each time it starts,
    the game tells Discord where its exe is.
- **10 players at most.**
  - The game already turns away an eleventh person: "There's no room. Ten is the most."
  - The party shows N of 10. At 10 of 10, Discord stops offering Join.
- **A "Show in Discord" switch in the Esc menu, on by default.** Off clears the status and stops joins through
  Discord. It's kept per PC.
- **No Discord running, or Discord closes mid-game:** the game carries on quietly. It tries again every 30 seconds, and
  never shows an error.

## Non-goals

- Discord accounts, friend lists, voice or chat inside the game.
- Mac or Linux. The build is Windows only.
- Showing a joiner's own Join button. Only the host's status has one, so the code isn't spread to friends of friends.
- Lobby or matchmaking with strangers.

## Anti-goals

- **The join code must never be visible to people who weren't invited or able to click Join** (it has the host's
  public address inside). So:
  - It is never put in the status's visible text or in the party ID.
  - The party ID is a random ID made each time the game is opened up.
- **No surprise windows or errors** for players who don't use Discord.
- **Nothing on the host's side may wait on Discord.** Reading from the connection happens off the main thread.

## Constraints

- Godot 4.8, GDScript only. No native add-on.
- Text in the Esc menu switch and the leave-to-join notice follows the owner's rules:
  - pixel text;
  - fits the smallest window, 1090x617;
  - no he/she/they/them for a person.
- Telling Discord where the game is means writing `HKCU\Software\Classes\discord-<app id>` in the registry. This is what
  Discord's own libraries do. It's done with `reg.exe`, and only in exported builds, never in tests or from the editor.
- Old saves are untouched. The switch lives in the existing settings file.

## The how, as far as decided

- **A new node, `net/discord.gd`,** owned by `Main`, does three things:
  - keeps the connection open, with a reader thread;
  - turns game state into a status every few seconds, sending only when it changes;
  - signals `join_asked(secret)` when Discord says someone clicked Join.
- **Pure functions, which tests can reach:**
  - framing (`frame(op, body)` and reading a frame back);
  - `activity_for(...)`, from the session state to the status dictionary.
- **`Around`** handles `join_asked` with the same path as a typed code: `join(code, look)`, or the leave-first notice.
- **Pictures:** the status uses a large image key, `dusk_one`, which the owner uploads under Rich Presence, then Art
  Assets, in the Discord app. Until then, Discord shows no picture.

## Calls made after the builder check (Claude's, for the owner to check)

1. **"Open to friends" means `Session.is_open()`.**
   - A host who starts from Co-op is open from the first moment, so they show "Playing with friends" with Join straight
     away.
   - A host who starts from Solo shows "Playing solo" until they press Invite friends.
2. **Join appears only once the public join code exists,** meaning the router has found the address.
   - Until then, an open game shows "Playing with friends" with no Join button.
   - If the code changes, the status follows it.
   - `Around`, which owns the router, gives the code to the Discord node.
3. **The party ID reaches joiners in the `welcome` message**, so everyone in one game shows as one party. That's a
   message change, not a save change. Everyone needs the same version anyway.
4. **The secret is the same code Invite friends shows.**
   - It works for as long as the host keeps that code, exactly like a code sent by hand.
   - Changing the password makes a new key, so old codes and old Discord invites stop working. The Invite page can say
     so.
5. **The joiner comes as the character they last played**, from `Remembered.read().look`.
   - Someone who has never made a character gets the Co-op screen with the code already filled in. They make their
     character and press Join.
6. **Join clicks while busy:**
   - A join that arrives while loading, during arrival or the morning card, or before the title screen is ready (Discord
     opening the game cold) is held, then handled once the game is ready.
   - A host with friends in the game who clicks someone else's Join is warned "This closes the game for everyone here".

## Left to the builder

- How often to refresh the status (a few seconds is fine), and the exact Day text.
- Where the switch sits in the Esc menu.
- How the reader thread hands events to the main thread (call_deferred or a queue).
- Tests use a fake connection object. There are no tests against the real Discord.

## Still to try with a friend

- A friend's Join click reaching their game, both with the game open and with it closed (Discord opening it).
- A join-code join, through Discord, to a host whose router port isn't open. This should fail the same way a typed code
  does.
