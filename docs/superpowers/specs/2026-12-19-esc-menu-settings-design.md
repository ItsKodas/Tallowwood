# The Esc menu's settings: Sound, Game, Controls and Online

Status: **draft, brainstormed with the owner on 19 December 2026**, then read by a builder check and three reviewers
(multiplayer, old files and scope; fit with the code and Godot; other games and who's left behind). Their findings are
folded in and listed at the end. Not yet approved.

The owner's request, 19 December 2026:

> Could we overhaul the Esc menu? add dedicated areas for things like controls (setting your own keybinds + reset to
> default) and sound settings, game settings like online settings

## Why

In the owner's words: "the menu's getting crowded and friends want their own keys."

Today Esc opens one left-hand panel that holds everything: Keep playing, five sliders (Music, Sounds, Radio, UI size,
Night), Discord, Friends of friends, a "How to play" page listing the keys, Invite friends, and Save and leave. Each new
setting makes it longer. No key can be changed: only six go through Godot's input map (WASD, Shift to walk, N for
names), and about thirty more are written into the code as `KEY_*` in `view/main.gd`, `view/build_mode.gd`,
`view/hands.gd` and elsewhere. About 45 key caps on screen are fixed text. Keys are read by where they sit on the
keyboard, so on a French keyboard ZQSD walks but the game says "WASD".

## What the owner decided (19 December 2026)

- Every key can be changed, except a few kept fixed; reset to defaults.
- Mouse buttons can be keys too (middle and the two side buttons); left and right click stay fixed.
- Layout B: the Esc panel shrinks to a few buttons, and **Settings** opens a wider panel in the middle with tabs
  **Sound, Game, Controls, Online**.
- Online gets a **port** setting and a switch for whether the game **opens the port on the router**.
- "Looks good" to the Sound, Game and Online tabs as mocked up, and to Settings on the title screen.
- A key that's already used: swap if clean, otherwise mark the clash (below).
- Q and E stay for turning the view; Tab and I for the backpack. The game plan's 16 December line, which said E, is
  corrected.

The rest below is the builder's proposal unless marked.

## Goals

- Esc opens a short panel: Keep playing, Settings, Invite friends, Save and leave (Leave for friends).
- Settings: four tabs, Sound, Game, Controls, Online. The same panel opens from the title screen.
- **Controls:** every action's key can be changed, with a main key and a spare. Reset per group and Reset all.
- Every key cap and every hint that names a key shows **this player's** key, as printed on their keyboard.
- **Sound:** All, Music, Sounds, Radio. **Game:** UI size, Night, Full screen. **Online:** Discord, Friends of friends,
  Port, Open it on my router.

## Non-goals

- No controller support (nothing here should make it harder later).
- Left and right click, the mouse wheel, Esc, Enter, F11 and Alt+Enter, the console key, and Ctrl and Shift held with
  clicks (10, 100, 1,000 at once; lines and areas; "same start"; Shift+click sends a stack across) don't change.
- No key combos as bindings. A binding is one key or one mouse button.
- No per-save or shared keys. Keys belong to the PC, like the volume.

## Anti-goals

- A friend locks themselves out, or loses a key with no way to see what happened.
- A rebind that works in one place and not another, or a key cap that says one thing while a different key works.
- Words made on the host naming the host's keys on a friend's screen.
- Tests touching the owner's settings or saves.

## Approaches

1. **Every action becomes a named action in Godot's input map** (picked; the builder's call, stated to the owner). Code
   asks `event.is_action_pressed("craft")` instead of checking `KEY_C`. Walking already works this way. Mouse buttons
   fit in as `InputEventMouseButton` events. Key caps ask the map. Cost: reworking about 35 key checks. The code
   reviewer confirmed in a headless Godot 4.8 run that actions built from `physical_keycode` alone match by position,
   ignore extra modifiers as today's checks do, and that `is_action_released` and `Input.is_action_pressed` behave as
   needed.
2. A table of our own beside the input map: the same rework plus a second system. Dropped.
3. Translating the player's key into the default before the game sees it: breaks where one key does two jobs, held keys
   wouldn't follow, and caps would still need changing. Dropped.

## The design

### The Esc panel

Stays on the left and shrinks to:

- the place's name and "Paused", as now;
- **Keep playing** (orange; Enter presses it, as now, but not while Settings is open);
- **Settings**;
- **Invite friends** (host) or **Invite Steam friends** (a friend joined through Steam), as now;
- **Save and leave** (host) or **Leave** (friend).

The "How to play" page goes; its lines move into Controls. The day carries on behind Esc and Settings exactly as it
does behind Esc now.

### The Settings panel

A wider `ChunkyPanel` in the middle of the screen, the Esc panel faded behind it. Tabs across the top: Sound, Game,
Controls, Online. It opens on the tab last used this run (Sound the first time). **Back**, bottom right, returns to
the Esc panel. Esc steps back one level at a time: cancel a key being set, then close Settings, then close the Esc
panel. It fits the smallest window (1090×617) at the largest UI size; what doesn't fit scrolls (`ChunkyScroll`). Its
sliders and switches are worked by the mouse only, as now.

A **help strip** along the bottom of the panel (one line, faint) says what the row under the pointer does, and carries
any message (a refused key, a clash, "Click again to reset everything").

### Sound

Each row is a name, a slider and a mute, as `MusicRow` does now.

- **All**: new. A `Volume` like the others, in its own small file like the others, setting Godot's `Master` bus.
- **Music**, **Sounds**, **Radio**: as now.

### Game

- **UI size**: the `SizeRow` -/+ as now.
- **Night**: the `NightRow` slider as now.
- **Full screen**: On/Off, with "F11" faint beside it. `FullScreen` gains a `changed` signal from `switch()` so the
  switch follows F11 and Alt+Enter while the panel is open. Saved as the window is now.

### Online

- **Discord**: Shown/Hidden, as now. Only there when Discord is.
- **Friends of friends**: Can join/Can't join, as now, with "Through Steam, while you host" under it. Only there with
  Steam. Friends see it too now (it's their setting for when they host).
- **Port**: a number box, 1024–65535, with a **Default** button (24680, `Session.PORT`), and "Used from the next time
  you host" under it. It is the same value as the port box beside Host on the title screen. Opened from the title
  screen, it edits that box directly (`Opening`'s port field), so pressing Host uses it and `_remember` keeps it.
  Opened in a game, it writes only the port into `connection_test.cfg`, through a new `Remembered.save_port` that keeps
  the rest of the file as it is (`Remembered.save` rewrites the whole file and can make up a new look for a new player).
  A value that isn't a whole number in range isn't kept: the box goes back to the last good one when it loses focus.
- **Open it on my router**: On/Off, On to start with, with "Used from the next time you host" under it. Saved in
  `view.cfg` as `open_router`. Off: the `Router` is still made, but never asks the router (no UPnP, and the per-frame
  `router.want(...)` in `around.gd` asks for nothing). It still looks up the public address from the web (ipify, as its
  fallback does now) and gives this PC's port as the outside port, so the invite page still shows the join code, the
  address and the in-house codes. In place of whether the router let friends in, the invite page says: "Open port
  24680 (UDP) on your router to this PC, 192.168.1.20" (`PcAddresses.at_home()`). Switching it off while hosting
  changes nothing until the next host, so friends already in are never cut off. Steam joins need neither.

### Controls

#### What's on the page

Actions in groups, two columns where they fit. Each row: the action's short name, its main key cap and its spare key
cap (an empty dashed cap reads "+"). The **hotbar** is one row of nine small caps with no spares. Pointing at a row puts
its longer line (from today's "How to play") in the help strip, followed by "Default: F" when the key isn't the default,
so a friend told "press F" over voice can find out which key that is for them. Each group's title has a small **Reset**;
**Reset all** sits bottom left beside Back and needs a second click ("Sure?").

Setting a key: click a cap. It reads "Press a key". The next key press, or the middle or a side mouse button, becomes
that key. Esc or clicking anywhere else cancels. **Right-clicking a spare cap empties it** (right click is fixed, so
nothing else wants it). Backspace is an ordinary key here, so it can be bound.

Capture happens in `_input`, which marks the event handled, so nothing reaches the game, the GUI, `ui_cancel` or the
Esc panel's Enter. F11 and Alt+Enter never arrive (`FullScreen` sees input first), so they can't be captured. Refused,
with "That key's fixed" in the help strip: Esc, Enter, keypad Enter, the console key (\`), Ctrl, Alt, Meta. A captured
key is stored rebuilt as a fresh `InputEventKey` with only `physical_keycode` set (no modifiers, no `keycode`), or a
fresh `InputEventMouseButton` with only `button_index` set; anything else wouldn't match by position, or wouldn't match
at all with a modifier held.

Mouse buttons that can be bound: `MOUSE_BUTTON_MIDDLE` (shown "Middle"), `MOUSE_BUTTON_XBUTTON1` and `XBUTTON2` (shown
"Mouse 4" and "Mouse 5"; Godot numbers them 8 and 9, as 4 to 7 are the wheel). Left, right and the wheel are refused.

Below the groups, a **Fixed** group lists, greyed, the keys that can't change and what they do, so nothing in today's
"How to play" is lost: Esc, F11 and Alt+Enter, left and right click, the wheel (hotbar, or zoom with Ctrl), Ctrl and
Shift with clicks, Ctrl+Z, Enter.

#### The actions and their defaults

"Heard" is where an action works: **on foot** (playing normally, panels open or not), **build** (build mode), **map**
(the big map open). Action ids never change once released; a renamed action gets a one-line migration in `Keys`.

| Group | Action | Default | Spare | Heard |
|---|---|---|---|---|
| Moving | Walk up / left / down / right | W / A / S / D | | on foot, build, map (looks around it) |
| Moving | Walk slowly (hold) | Shift | | on foot, build |
| Hands | Use ahead (hold) | Space | | on foot |
| Hands | Use facing: open, sit, serve, talk on (hold: put in, take all) | F | | on foot |
| Hands | Turn (hold and slide: spin) | R | | on foot, build |
| Hands | Place freely | Shift | | on foot, build |
| Hands | Stop | X | | on foot |
| Hands | Flashlight | H | | on foot |
| Hands | Let visitors sit here | G | | on foot |
| Hands | Expressions (hold) | Middle | | on foot, build |
| Hands | Undo a string | Backspace | | on foot |
| Hands | Hotbar 1 … 9 (one row, no spares) | 1 … 9 | | on foot, map |
| Panels | Backpack | Tab | I | on foot |
| Panels | Craft | C | | on foot |
| Panels | Phone | P | | on foot |
| Panels | Map | M | | on foot, map |
| Panels | Build mode | B | | on foot, build, map |
| Panels | Sleep / get up | Z | | on foot |
| Camera | Turn view left / right | Q / E | | on foot, build |
| Camera | Zoom out / in | - / = | Num- / Num+ | on foot, build |
| Camera | Show names (hold) | N | | on foot, build |
| Build mode | Back to me | Space | | build |
| Build mode | Plan / Build | Tab | | build |
| Build mode | Take down | X | | build |
| Build mode | Top-down | V | | build |
| Build mode | Next kind | C | | build |
| Build mode | Take down what's picked | Delete | | build |

Today WASD pans the camera in build mode (`build_mode.gd` reads the walk actions). That stays until the build-mode work
lands (see *Order with the build-mode work*).

Use ahead also skips the arrival drive (with Enter and Esc, fixed), and Use ahead and Use facing move a chat on, as
Space and F do today.

#### Clashes

Two actions **clash** when they share a key and are heard in the same place. Pairs that share a key on purpose don't
clash: Walk slowly / Place freely (Shift), and every pair whose places don't meet (C for Craft on foot and Next kind
in build, and so on). That list lives in one place and is tested.

The builder check showed that a plain swap can cascade: give Craft Q, Turn view left takes C, and in build mode C is
already Next kind; a group Reset can do the same. The owner chose (19 December 2026) "swap if clean, else mark":

- Giving an action a key **takes it from another action's spare**: that spare is emptied.
- **From another action's main**: the two swap mains, **if** the swapped key clashes with nothing for the other
  action. Otherwise both keep the key and both rows are marked as clashing (a red cap and "C is also Turn view left" in
  the help strip) until the player changes one.
- Resets, and new or changed defaults in a later build, never move other actions' keys: anything they make clash is
  marked the same way.
- A row that just changed because of another lights up for a few seconds with its name, so the player sees what moved.
- A main key is never empty.

#### Where the keys are kept

`user://keys.cfg`, beside `view.cfg`. Steam's Auto-Cloud already syncs that folder, so keys follow the player between
their PCs as `view.cfg` does. Tests point it elsewhere, as every settings path does. A `ConfigFile`: `[keys]` holds
one entry per action **the player has changed**, an array of up to two bindings, each `{"key": physical_keycode}` or
`{"mouse": button_index}`; plus `version = 1`. Unknown entries are kept on save.

Loading: defaults first, then each saved action that exists and holds sensible bindings replaces its defaults. Bad
entries or a broken file are ignored. Unchanged actions aren't stored, so a later build's new defaults reach them;
anything that then clashes is marked, never silently moved. Reset removes those actions from the file. A save never
includes keys, and nothing about keys goes over the network.

#### How the code hears keys

- One new `Keys` class holds every action: id, group, short name, long line, defaults, where it's heard. It registers
  them in the input map at start and replaces the six entries in `project.godot` (same ids: `move_left`, `move_right`,
  `move_up`, `move_down`, `walk`, `show_names`).
- `match event.physical_keycode` blocks in `main.gd` (`_hear_key`, `_hear_map_key`) and `build_mode.hear_key` become
  `if event.is_action_pressed(...)` chains, in the same order. Key-up checks (R stops spinning, F lets go) use
  `is_action_released`; held checks use `Input.is_action_pressed`. Delete (`event.keycode == KEY_DELETE` today) becomes
  its action.
- **Mouse buttons bound to actions** are heard in `main._input`, which sees them before any panel or the GUI does, and
  are sent through the same chains as keys (press and release), so Map on Mouse 4 closes the map and Craft on Mouse 4
  works with the pointer over a panel. The exception: while the big map or the storage map is open, the middle button
  stays theirs for dragging.
- `talk.gd` moves from `_unhandled_key_input` to `_unhandled_input` with action checks, and `arrival.gd` drops its
  `InputEventKey` test, so mouse-bound Use ahead and Use facing work there too.
- **Ctrl+Z** is checked first, before any action, every time: it undoes a string when hanging and otherwise does nothing,
  so whatever action ends up on Z never fires with Ctrl held. It checks the logical `keycode`, so it's the key printed
  Z on any keyboard.
- "Any key but looking stops me going to bed" becomes "any key except the Camera actions' keys and Ctrl, Shift, Alt or
  Meta alone": an unbound key still stops it, as now.
- Ctrl and Shift as held modifiers (`clicks.gd`, `drafting.gd`, `hands.gd`) stay `KEY_CTRL` / `KEY_SHIFT`.
- A test scans `view/` for `KEY_[A-Z0-9_]+` and fails on any outside a short allow-list (the fixed keys), so hard-coded
  keys can't creep back.

#### Key caps and words that name keys

- A key cap part becomes `{"action": "craft"}` (or `{"action": "use_facing", "hold": true}` for "Hold F"). `Brush` draws
  it with the action's main key. Fixed keys stay `{"key": "Esc"}`.
- The cap's text is the key **as printed on this keyboard** (`DisplayServer.keyboard_get_label_from_physical`), with
  "Middle", "Mouse 4", "Mouse 5" for mouse buttons and short names for the rest (Space, Tab, Shift, Num+, Del, pixel
  arrows). The number row always shows digits (on AZERTY it's printed "&é\"'…"). A label with a letter the pixel font
  doesn't draw falls back to the US name, so caps are always pixel text. Headless (tests), where that call isn't
  supported and would log an error, it uses the US name, as `full_screen.gd` already checks for headless.
- Every place that names a key changes (found by the reviewers): the main.gd hint parts; panel buttons (character,
  craft, phone, roof, sleep, storage); `build_tray.gd` caps and its "(Tab)" tooltip; `place_switch.gd`'s `KEY` constant
  (becomes a function); `guide.gd` ("WASD", F, C, B); `talk.gd`'s F; `arrival.gd`'s Space; `map_view.gd`'s `KEY` words;
  the tiredness "Press Z to sleep"; the digging and dead-crop hints ("press B, then Take down"). "WASD" becomes the four
  walking caps' text joined when each is one letter, or four caps otherwise.
- **No key names in `sim/`.** `Farming.DEAD` today includes "press B, then Take down", and the host sends it to a
  friend as a refusal (`sim/farming.gd:77`, `net/session.gd:830`), so a friend would read the host's key. The sim
  returns "It's dead." only, and the friend's own view adds the hint with their key, as `hands.gd` already does for
  pointing at a dead crop. A test scans `sim/` and `net/` for rebindable key names.
- Panels already open when a key changes show the new key next time they open; hints redraw every frame and follow at
  once.

### The title screen

A **Settings** button on the title screen's first page opens the same Settings panel (all four tabs; Online's Port
edits the box beside Host).

### Old settings files

- `view.cfg` keeps every key it has; new: `open_router`. Older builds ignore it (their loaders default missing keys).
- The volume files keep their format; All gets its own file like the others.
- `connection_test.cfg` keeps its format; only its `port` changes from Settings.
- No `keys.cfg` means today's keys: nobody notices anything until they change one.

### Order with the build-mode work

The "select in build mode" session will add, in build mode: right-drag and arrow-key panning, WASD walking, and a
"Camera keys: Arrows / WASD" switch saved in `view.cfg`. Whichever lands second folds in:

- **Pan up / left / down / right** become Build mode actions (arrows by default). In build mode the Walk actions walk
  and the Pan actions pan; on foot nothing changes.
- The Camera keys switch becomes a **Swap with walking** switch at the top of the Build mode group, saved in `keys.cfg`.
  It swaps which actions walk and which pan **in build mode only**, without changing any key, so walking on foot and
  the big map are untouched (as that session's design says). Clash checks treat Walk and Pan as both heard in build.
- If that session's switch already exists in a player's `view.cfg` and they have no `keys.cfg` setting for it, it's
  copied over once.
- If this lands first, that session adds its keys as actions in `Keys` and its switch as this one, not as an Esc row.

### Multiplayer, joining midway, old saves

All of this is per PC. Nothing is in a save and nothing about keys goes over the network; joining midway and old saves
are untouched; everyone in a game already runs the same build (the version handshake). Words naming keys are only made
on the viewer's side (above). The port and router settings only matter to whoever hosts, and only from their next host.

## Building it in steps

One piece of work, built and reviewed in three steps, merged together:

1. **The panels:** the short Esc panel and the tabbed Settings panel with Sound, Game and Online (including All, Full
   screen, Port, the router switch), and Settings on the title screen.
2. **Keys underneath:** `Keys`, every action in the input map, every key check and cap moved over, the sim fix, the
   `KEY_*` and key-name scans. Nothing looks different at default keys, so it can be tested hard.
3. **Controls:** the page, capture, swaps and clashes, reset, mouse buttons, `keys.cfg`, the build-mode fold-in.

## Tests

- `Keys`: defaults; load (missing, broken, unknown actions kept, bad entries); save only what changed; reset a group and
  all; taking from a spare; swapping mains; a swap that would clash marks instead; reset and new defaults mark instead
  of moving; the shared Shift pair; mouse middle, 8 and 9 accepted, 1, 2 and 4–7 refused; refused keys; captured
  events rebuilt without modifiers; the build-mode switch and its one-time copy.
- Key checks by action, at default keys and after a rebind: Craft, Turn's spin release, F hold and let go, Use ahead
  held, hotbar, Map closing the map, build Next kind, Expressions on Mouse 4, Use facing on Mouse 4 moving a chat on,
  Ctrl+Z never firing what's on Z.
- Caps: an `{"action": ...}` part draws the rebound key; the number row shows digits; headless falls back; prose hints
  name the rebound key; a friend's dead-crop refusal names the friend's key.
- Esc panel rows; Enter doesn't close the menu while Settings is open; Settings tabs and rows (with and without Discord
  and Steam, host and friend); fits 1090×617 at the smallest and largest UI size; the title screen opens it.
- Port: bad values refused; title-screen Settings edits the box beside Host; in-game Settings keeps the rest of
  `connection_test.cfg`. Router off: no UPnP asked, the address still found, the invite page names the port and this
  PC's home address; switching off while hosting changes nothing until the next host.
- All sets `Master` and tests put it back. Full screen switch follows `FullScreen.changed`.
- The `KEY_*` scan and the key-names scan.
- Seen in a game window: Esc → Settings → each tab; rebind Craft to a letter and to Mouse 4, see the C caps change, use
  it over a panel; a clash marked; reset.

## Left to the builder

- Short action names and pixel arrows for arrow keys.
- How "lit" and "clashing" look (the button's `LIT` colour is there).
- Exact column split of Controls at each UI size.
- Where Settings sits on the title screen's first page.

## What the reviewers found, and what changed

- **Builder check:** swaps can cascade, and a Reset can leave a clash (→ the clash rule, which the owner chose). Walking in build
  mode can't be the same keys as on foot if the swap moves keys (→ the swap is a build-only switch, moving no keys).
  Backspace couldn't be bound and fixed keys weren't refused (→ right-click empties a spare; refused list). Router Off
  mid-host (→ from the next host). The dead-crop words do reach friends (→ sim fix).
- **Multiplayer, old files, scope:** the dead-crop words (same); the Settings port box would go stale against the title
  screen's box and `Remembered.save` rewrites the whole file (→ edit the box directly, `save_port`); router Off needs the
  Router still made, the address still found, and the home address named (→ done); a main key "falling back to
  nothing" contradicted itself (→ marked clash instead); keep unknown entries; ids never change. It advised splitting
  the work (→ three steps) and deferring the port, router switch, All volume, Full screen and hover lines. **Not taken**
  for the port and router: the owner asked for them. All and Full screen are small and stay.
- **Fit with the code:** mouse-bound actions were never heard by the key code, and the GUI swallows mouse buttons (→
  heard in `main._input`); "Mouse 4/5" are Godot's 8 and 9; the cap label call fails headless (→ fallback); captured
  events must be rebuilt; capture must be in `_input`; Enter on the faded Esc panel would close everything; Ctrl+Z could
  fire what's on Z; Expressions works in build mode today; `is_looking` must still count unbound keys; seven more places
  name keys; WASD pans in build mode today and Delete already exists; `FullScreen` has no signal; tests must restore
  `Master`.
- **Other games and who's left behind:** standard settings-screen conventions (Minecraft, Stardew Valley, Factorio,
  Terraria), nothing copied; ours swaps rather than only flagging, and uses the game's own action names ("Let visitors
  sit here", "Back to me") — keep those. Backspace, refused keys, Reset all needing a confirm, "press F" over voice
  (→ "Default: F" in the help strip), AZERTY labels the pixel font may not draw (→ digits and US-name fallback), hover
  tips too slow for a new friend (→ the help strip), a swap stealing a spare surprises people (→ take from spares),
  the refusal message won't fit on a cap (→ help strip), the page is long (→ hotbar as one row), router Off timing.
  Not taken: a separate **Keys** button on the Esc panel (Settings remembers the last tab; four buttons was the owner's
  pick).
- **Aside:** `docs/game-plan.md` Part 1 (16 December) said E shows your character and backpack; the game uses Tab and
  I, and E turns the view. The owner kept Q and E for turning, and the plan is corrected.
