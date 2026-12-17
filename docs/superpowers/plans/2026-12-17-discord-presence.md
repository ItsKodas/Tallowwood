# Discord Presence and Joining Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show Dusk One in Discord (title, solo, or with friends N of 10), and let a friend click Join and go straight into
the host's game, as if they'd typed the join code.

**Architecture:**
- A pure static helper, `net/discord_wire.gd`, frames messages and builds the status. Tests reach it directly.
- A `Discord` node, `net/discord.gd`, owns one worker thread that alone touches the pipe:
  - it writes queued frames, then reads exactly one reply per frame;
  - every second, with nothing queued, it sends a ping (op 3, answered by op 4), so reads never block for long and join
    events get picked up;
  - main thread and worker share only a mutex-guarded queue in, and a queue out.
- `Main` owns the node. `Around` feeds it what's happening and handles its `join_asked`.

**Tech Stack:** Godot 4.8 GDScript, Discord's local connection at `\\?\pipe\discord-ipc-0` to `-9`.

**Spec:** `docs/superpowers/specs/2026-12-17-discord-presence-design.md`

## Global Constraints

- App ID `1582848824068804670`. Large image key `dusk_one`, with large text "Dusk One".
- Party size is `[people here, 10]`. 10 is `Session.MOST_PLAYERS`.
- The join code goes only in `secrets.join`, never in details, state or the party ID. The party ID is random hex, made
  when the game is opened to friends.
- Only the host's status has a join secret, and only when the game is open, the public code exists and fewer than 10
  are here.
- Status text:
  - "On the title screen";
  - "Playing solo", then "Day N";
  - "Playing with friends", then "Day N".
- No errors are shown when Discord is missing. A dropped connection is tried again every 30 seconds.
- Registry launch command (`reg.exe`, HKCU) only in exported builds (`OS.has_feature("template")`).
- The "Show in Discord" setting, on by default, is kept in `user://view.cfg`.
- Pixel text, fits at 1090x617, no he/she/they/them for a person.
- Tests never open the real pipe. They inject a fake.

## Review Focus

- **Discord quits mid-game.** The worker sees a short read or EOF, drops the pipe and tries again 30 seconds later.
  Nothing hangs, and quitting the game stays fast.
- **A join arrives during loading, arrival, or before the title screen exists.** It's held and handled once Around
  shows the title or the player is in.
- **A join arrives while in a game.** A notice asks first. A host with friends gets the "closes the game for everyone
  here" wording.
- **The switch is turned off mid-game.** The status clears at once and joins are ignored.
- **10 of 10.** No join secret is sent.

---

### Task 1: Wire format and status

**Files:**
- Create: `game/net/discord_wire.gd` (`class_name DiscordWire`)
- Test: `game/tests/test_discord.gd`

**Interfaces:**
- **Produces:**
  - `static func frame(op: int, body: Dictionary) -> PackedByteArray`: 4 bytes op, LE int32; 4 bytes length; then UTF-8
    JSON.
  - `static func activity_for(now: Dictionary) -> Dictionary`.
    - `now` holds `{where: "title"|"solo"|"friends", day: int, here: int, party: String, code: String, since: int}`.
    - It returns a Discord activity dictionary: details, state, timestamps.start = since, assets, optional party and
      secrets.
  - `static func join_secret_from(dispatch: Dictionary) -> String`: "" unless `cmd == "DISPATCH"` and
    `evt == "ACTIVITY_JOIN"`.
- **Tests:**
  - framing round-trips;
  - each `where` gives the right text;
  - party only for friends with a party ID;
  - secrets only when code != "" and here < 10;
  - `JSON.stringify` of the activity minus `secrets` never contains the code.

### Task 2: The Discord node

**Files:**
- Create: `game/net/discord.gd` (`class_name Discord extends Node`)
- Test: `game/tests/test_discord.gd`

**Interfaces:**
- **Produces:**
  - `signal join_asked(secret: String)`
  - `var opener: Callable`: returns an object with `store_buffer`, `get_buffer`, `flush` and `close`, or null. It
    defaults to trying the pipe paths. Tests set a fake.
  - `func show_now(now: Dictionary) -> void`: queues SET_ACTIVITY when the activity differs from the last one sent.
  - `func set_on(on: bool) -> void`: off queues SET_ACTIVITY with no activity, and stops emitting joins.
  - `func stop() -> void`: on `_exit_tree`, sends op 2 and joins the thread.
- **Behaviour:**
  - The handshake is `{v: 1, client_id}`.
  - After the READY reply, it subscribes to ACTIVITY_JOIN.
  - The worker loop is: write one queued frame or a ping, then read frames until the matching reply. Each extra
    DISPATCH it meets is put on the out-queue.
  - `_process` drains the out-queue and emits `join_asked`.
  - `register_launch()` runs once, in exported builds.
- **Tests, with a fake pipe that scripts Discord's replies:**
  - it does the handshake and subscribe;
  - the same status twice sends once;
  - a DISPATCH ACTIVITY_JOIN emits `join_asked`;
  - a short read means it drops the pipe and tries again after `RETRY_SECONDS`;
  - when off, it sends a clear and ignores joins.

### Task 3: Feeding it and joining

**Files:**
- Modify: `game/view/main.gd`, which makes the node.
- Modify: `game/view/around/around.gd`:
  - a `discord_now() -> Dictionary` built from Session, router and showing;
  - `_on_discord_join(secret)`, with a held join;
  - the leave-first notice.
- Modify: `game/net/session.gd`:
  - `party` in `welcome`, from `open_up` and host-when-open;
  - `party()` getter.
- Modify: `game/net/messages.gd`: `welcome` gets `party: TYPE_STRING`.
- Test: `game/tests/test_discord_join.gd`

**Behaviour:**
- **Joins:**
  - **Title or opening screen:** join with `Remembered.read(Session.folder).look` if it has a name. Otherwise open the
    Co-op way with the code filled in.
  - **In a game:** notice "Leave to join a friend?". Add "This closes the game for everyone here." for a host with
    others here. Yes runs the normal leave, then the join.
  - **While loading, arriving or not ready:** keep the secret in `_held_join`, and handle it when showing becomes
    title or opening, or the player is in.
- **Tests:**
  - `discord_now` for title, solo host, open host with and without a code, a joiner (gets the host's party, no
    code), and 10 here;
  - a held join is handled later;
  - the notice text for a host with friends.

### Task 4: Show in Discord switch

**Files:**
- Modify: `game/view/view_settings.gd`: `load_discord` and `save_discord`.
- Modify: `game/view/around/esc_menu.gd`: a row with an On/Off button.
- Test: `game/tests/test_discord.gd`, plus whatever Esc menu fit test exists.
- The changelog gets a line under 0.4.1.

### Task 5: Check it

- Run the full suite.
- Run the game with the real Discord. Check the status changes from title, to solo, to Invite friends ("with
  friends", Join).
- Get a fresh reviewer on the whole branch.
- Build a test zip for the owner and a friend.
