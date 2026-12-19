# Esc menu settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A short Esc panel plus a tabbed Settings panel (Sound, Game, Controls, Online), every key rebindable with a main and a spare, and every key cap showing the player's own key.

**Architecture:** A new static `Keys` class owns every action (id, group, names, defaults, where it's heard), registers them in Godot's `InputMap`, keeps the player's changes in `user://keys.cfg`, and gives key-cap text. All game code asks actions instead of `KEY_*`. A new `SettingsPanel` holds four tabs; `ControlsPage` is its rebinding tab. Router "by hand" mode and a port setting extend `Router`, `Remembered` and `ViewSettings`.

**Tech Stack:** Godot 4.8 GDScript. Tests: `godot_console --headless --path . -s tests/run.gd` from `game/` (one file: add `-- res://tests/test_x.gd`).

**Spec:** `docs/superpowers/specs/2026-12-19-esc-menu-settings-design.md` (approved by the owner 19 December 2026). Read it; this plan argues from it.

## Global Constraints

- Every word on screen is pixel text through `Chunky` / `Brush` (`Chunky.label`, `Chunky.paragraph`, `ChunkyButton` parts). No plain Godot `Label`/`Button` text.
- Tests never touch the owner's files: `main.settings_path = "user://test_view.cfg"` as `tests/build_main.gd` does; new static paths (`Keys.kept_in`, `AllVolume.kept_in`) are pointed at test files in `tests/run.gd`, as `UiSize.kept_in` is. Tests never turn the camera.
- Keys are read by position: every stored or registered key event has only `physical_keycode` set (no `keycode`, no modifiers). Mouse bindings have only `button_index`.
- Bindable mouse buttons: `MOUSE_BUTTON_MIDDLE` (3), `MOUSE_BUTTON_XBUTTON1` (8), `MOUSE_BUTTON_XBUTTON2` (9). Refused: 1, 2, 4–7.
- Fixed, never bindable, refused at capture: Esc, Enter, keypad Enter, \` (`KEY_QUOTELEFT`), Ctrl, Alt, Meta. F11 and Alt+Enter never reach capture (`FullScreen` hears input first).
- Action ids never change once released.
- Comments in the code's own voice (first person "I"/"me" for the player, plain sentences), as the codebase does.
- Commit after each task with a message in the repo's style (`Area: what changed, in a plain sentence`), ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Test windows (when seeing it in the game): `--position 4640,90`, a temporary uncommitted `override.cfg` with `[display] window/size/no_focus=true`, close Godot by its process id.

## Review Focus

1. **A key pressed to set a binding leaks**: Esc, Enter, Tab or a mouse side button pressed at "Press a key" must not close the menu, press Keep playing, move focus or reach the game. (Task 8: `test_capture_swallows_esc_enter_tab_and_mouse`.)
2. **AZERTY**: caps show printed letters and the number row shows digits; with the headless fallback the US name. (Task 4: `test_number_row_shows_digits`, `test_label_falls_back_to_us_name_for_letters_the_font_lacks`.)
3. **A damaged or older `keys.cfg`** (a string where an array belongs, an unknown action, a mouse button 1, a missing version) loads as defaults for the bad entries, keeps unknown entries on save, and never errors. (Task 7: `test_load_bad_entries_falls_back_and_keeps_unknown`.)
4. **A mouse-bound action works where keys do**: Map on Mouse 4 closes the open map; Craft on Mouse 4 with the pointer over an open panel opens crafting. (Task 5: `test_mouse4_map_closes_map`, `test_mouse4_craft_over_panel`.)
5. **The host flips "Open it on my router" off mid-game**: nothing changes until the next host; the invite page still shows the codes. (Task 2: `test_router_switch_waits_for_next_host`.)

---

## Step 1 of 3: the panels

### Task 1: All volume, Full screen signal, router and port settings storage

**Files:**
- Create: `game/view/all_volume.gd`
- Modify: `game/view/full_screen.gd` (add signal), `game/view/view_settings.gd`, `game/view/around/remembered.gd`, `game/view/main.gd:190-222` (make `AllVolume`, keep `full_screen` and `all_volume` vars), `game/tests/run.gd` (`AllVolume.kept_in`)
- Test: `game/tests/test_settings_storage.gd`

**Interfaces:**
- Produces: `class_name AllVolume extends Volume` with `static var kept_in := "user://all.json"`, `SETTINGS_FILE` same; `_apply()` sets `AudioServer.set_bus_volume_db(0, linear_to_db(gain()))` and `AudioServer.set_bus_mute(0, gain() == 0.0)`, then `changed.emit()`.
- Produces: `FullScreen.changed` signal (emitted at the end of `switch()` and whenever `_note` changes `_full`), `FullScreen.is_full() -> bool` (returns `_full`).
- Produces: `ViewSettings.load_open_router(path := SETTINGS_FILE) -> bool` (true unless saved `false`), `ViewSettings.save_open_router(on: bool, path := SETTINGS_FILE)`, key `"open_router"`.
- Produces: `Remembered.save_port(folder: String, port: String) -> void` — loads the file, sets only `[last_time] port`, saves.
- Produces: `Main.all_volume: AllVolume`, `Main.full_screen: FullScreen`.

- [ ] **Step 1: Write the failing tests** in `game/tests/test_settings_storage.gd`:
  - `test_all_volume_sets_master_bus_and_restores`: make an `AllVolume` with `settings_path` a test file, `set_volume(0.5)` → `AudioServer.get_bus_volume_db(0)` near `linear_to_db(0.25)`; `set_muted(true)` → `AudioServer.is_bus_mute(0) == true`; finally put bus 0 back to 0 dB unmuted and check it.
  - `test_all_volume_saves_and_loads`: save at 0.3 muted, a new one loads `[0.3, true]`.
  - `test_open_router_defaults_on_and_saves`: missing file → `true`; save `false` → `false`; other keys in the file untouched (`save_discord(false)` first, still `false` after).
  - `test_save_port_keeps_the_rest`: `Remembered.save(folder, look, "1.2.3.4", "pw", "24680")`, then `save_port(folder, "24700")`, `read(folder)` → port `"24700"`, address `"1.2.3.4"`, password `"pw"`, look name unchanged.
  - `test_full_screen_says_when_it_switches`: a `FullScreen` in the tree (as main makes it, `reads_command_line` false), connect `changed`, call `switch()` → signal seen once and `is_full()` flipped.
- [ ] **Step 2: Run** `godot_console --headless --path . -s tests/run.gd -- res://tests/test_settings_storage.gd` — expect failures (unknown `AllVolume`, missing functions).
- [ ] **Step 3: Implement** the interfaces above. `AllVolume` is made in `Main` beside `Music` and added as a layer like `night`; `run.gd` sets `AllVolume.kept_in = "user://test_all.json"` and deletes it, as it does `UiSize`. `FullScreen` made into `full_screen` before the layer list.
- [ ] **Step 4: Run** the file again — PASS. Run `godot_console --headless --path . --import` first if Godot can't find `AllVolume`.
- [ ] **Step 5: Commit** `Settings: an All volume for the master bus, a signal when full screen switches, and room to keep the router switch and port`.

### Task 2: Router "by hand" mode

**Files:**
- Modify: `game/net/router.gd`, `game/view/connect_words.gd` (`about()` and a new line), `game/view/around/around.gd` (`host()` and `_host` read the switch), `game/view/around/invite.gd` (nothing if `about()` covers it)
- Test: `game/tests/test_router_by_hand.gd`

**Interfaces:**
- Consumes: `ViewSettings.load_open_router` (Task 1).
- Produces: `Router.asks_router: bool = true`; `Router.BY_HAND := "by_hand"` (a `how`). With `asks_router` false, `_ask` never starts the UPnP thread: it says `BY_HAND`, asks the web for the address (`_ask_web`), and gives `_wanted` as `port`; `want(0)` clears it as now. Nothing ever calls `delete_port_mapping` for a port it didn't open.
- Produces: `ConnectWords.BY_HAND := "Open port %d (UDP) on your router to this PC, %s."` used by `about(router)` when `router.how == Router.BY_HAND`, with `router.port` and `router.here` if known else the first of `PcAddresses.at_home()` (or "this PC" if none).
- `around.gd`: the switch is read once when hosting starts (in `host()` before `Session.host`, and in `_host`), setting `router.asks_router = ViewSettings.load_open_router(_main.settings_path)`. Changing the setting mid-game does nothing until the next host.

- [ ] **Step 1: Failing tests:**
  - `test_by_hand_never_asks_the_router`: a `Router` whose `find` records calls and returns a fake gate; `asks_router = false`; `want(24680)`; process frames → `find` never called, `how == Router.BY_HAND`, `port == 24680`.
  - `test_by_hand_still_finds_the_address`: `web` pointed at a stub (as existing router tests do — read `tests/test_router*.gd` or wherever `Router.web` is set in tests) → `address` filled.
  - `test_by_hand_words_name_port_and_home`: `ConnectWords.about(router)` with `how = BY_HAND, port = 24680, here = "192.168.1.20"` equals `"Open port 24680 (UDP) on your router to this PC, 192.168.1.20."`.
  - `test_router_switch_waits_for_next_host` (Review Focus 5): host with the switch on (`uses_router` true via a test router with a fake gate), save the switch off, run frames → `router.asks_router` still `true` and the invite rows still include a join code; leave and host again → `asks_router == false`.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS; also run the existing router and invite tests (`grep -l Router tests/*.gd`).
- [ ] **Step 5: Commit** `Online: with Open it on my router off, the game leaves the router alone and says which port to open`.

### Task 3: The slim Esc panel and the Settings panel (Sound, Game, Online), on the title screen too

**Files:**
- Create: `game/view/around/settings_panel.gd` (`SettingsPanel`)
- Modify: `game/view/around/esc_menu.gd` (slim), `game/view/around/around.gd` (open/close Settings, Esc steps back, title screen), `game/view/title/title_screen.gd` (Settings sign), `game/view/main.gd` (pass `all_volume`, `full_screen`)
- Test: `game/tests/test_settings_panel.gd`; update `game/tests/test_steam_buttons.gd` and any test building `EscMenu.new(...)` (`grep -l "EscMenu.new" tests`) to the new shape.

**Interfaces:**
- Consumes: `AllVolume`, `FullScreen.changed/is_full/switch`, `ViewSettings.load/save_open_router`, `Remembered.save_port/read` (Task 1).
- Produces: `EscMenu.new(router: Router, steam: SteamApp = null)` with signals `closed`, `left`, `settings_pressed`. Rows: place name, "Paused", **Keep playing**, **Settings**, invite button as today, **Save and leave**/**Leave**. `EscMenu.hears_enter: bool = true` (around sets it false while Settings is open; `_unhandled_input` checks it).
- Produces: `class_name SettingsPanel extends ChunkyPanel`, `SettingsPanel.new(parts: Dictionary)` where `parts` has `music, sounds, radio, all: Volume`, `night: NightBrightness`, `ui: UiSize`, `full_screen: FullScreen` (may be null in tests), `discord: Discord` (may be null), `steam: SteamApp` (may be null), `settings_path: String`, `folder: String` (for `Remembered`). Signal `closed`. `const TABS := ["Sound", "Game", "Controls", "Online"]`; `static var last_tab := "Sound"`; `show_tab(name: String)`; `help(words: String)` sets the help strip; `func back() -> bool` — returns true if it handled Esc by stepping back inside itself (used by Task 8 to cancel capture), else false. Until Task 8 the Controls tab shows the old "How to play" key list (moved from `EscMenu._keys()` into `SettingsPanel`).
- Rows, words and tips exactly as the spec's Sound, Game and Online sections. Online Port: `LineEdit` in `Chunky.field`, `max_length` 5, starting at `Remembered.read(folder).port` or `str(Session.PORT)` if empty; on `text_submitted` or focus lost, `PcAddresses.port_from(text)`; 0 → put back the last good text; else `Remembered.save_port(folder, text)`. **Default** sets `str(Session.PORT)` and saves. Friends of friends shows for anyone with Steam (not only the host).
- `around.gd`: `var _settings: SettingsPanel = null`; `open_settings()` makes it centred (`PRESET_CENTER`), adds it above the Esc menu, sets `_menu.hears_enter = false` and fades `_menu` (`modulate.a = 0.5`), `folks.keys.take(_settings)`. `has_menu()` is true while either is open. `press_esc()`: Settings open → if not `_settings.back()`, close Settings (Esc panel back to full); else as now. Title screen: `TitleScreen.settings_pressed` → `open_settings()` (no Esc menu behind; `_main.folks.keys` as for screens). Closing Settings from the title returns to the title.
- `TitleScreen`: a small `SignButton.new("Settings", settings_pressed.emit, SignButton.SMALL)` put left of Exit (`_put` with `_exit`'s across minus its width minus `BETWEEN`), tooltip "Sound, keys and online".

- [ ] **Step 1: Failing tests** (use `build_main.gd`'s `open_main()`; read words with a `_words(node)` helper like `test_steam_buttons.gd`'s):
  - `test_esc_panel_is_short`: press Esc → menu words are exactly `[place name if any], "Keep playing", "Settings", "Invite friends", "Save and leave"` (host, no Steam).
  - `test_settings_tabs_and_rows`: press Settings → `TABS` shown; Sound has "All", "Music", "Sounds", "Radio"; Game has "UI size", "Night", "Full screen"; Online has "Port", "Open it on my router", and no "Discord" (null) and no "Friends of friends" (no Steam).
  - `test_settings_fits_smallest_window_at_both_ui_sizes`: window content at 1090×617; for the smallest and largest `UiSize` step, each tab's panel rect is inside the viewport rect.
  - `test_esc_steps_back`: Esc (menu) → Settings → Esc closes Settings only (menu still open, `hears_enter` true again) → Esc closes the menu.
  - `test_enter_doesnt_close_menu_while_settings_open`: Settings open, send Enter to the Esc menu's `_unhandled_input` → `closed` not emitted.
  - `test_router_switch_saves`: press the switch → `ViewSettings.load_open_router(main.settings_path) == false`, words read "Off".
  - `test_port_box_refuses_bad_and_keeps_good`: type `"99"` + submit → box back to the old value, file unchanged; type `"24700"` + submit → `Remembered.read(Session.folder).port == "24700"`. Set `Session.folder` to a test folder first, as the memory rule says.
  - `test_title_screen_opens_settings`: from `around.open()`, press the title's Settings sign → a `SettingsPanel` is shown; Esc closes it back to the title.
  - `test_all_slider_moves_master`: drag the All slider value to 0.5 (`set_value`) → bus 0 near `linear_to_db(0.25)`; restore.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.** Reuse `MusicRow`, `SizeRow`, `NightRow`; a small switch helper `SettingsPanel._switch(words_on: String, words_off: String, is_on: Callable, flip: Callable) -> ChunkyButton`. The help strip is a `Chunky.paragraph` one line high at the panel's bottom; rows set it on `mouse_entered` with their tip.
- [ ] **Step 4: Run** the new file, `test_steam_buttons.gd`, `test_discord_join.gd`, `test_build_mode.gd`, `test_radios.gd`, `test_watering_look.gd` — PASS.
- [ ] **Step 5: Commit** `Esc: a short menu, and Settings with Sound, Game and Online tabs, also on the title screen`.

## Step 2 of 3: keys underneath

### Task 4: `Keys`: every action in the input map, and key-cap text

**Files:**
- Create: `game/view/keys.gd` (`Keys`)
- Modify: `game/project.godot` (remove the `[input]` section), `game/view/main.gd` (`Keys.start()` first thing in `_ready`), `game/tests/run.gd` (`Keys.kept_in = "user://test_keys.cfg"`, delete it, `Keys.start()` before the tests)
- Test: `game/tests/test_keys.gd`

**Interfaces:**
- Produces (all static):
  - `const ON_FOOT := "on foot"`, `BUILD := "build"`, `MAP := "map"`; `const GROUPS := ["Moving", "Hands", "Panels", "Camera", "Build mode"]`.
  - `const ACTIONS: Array` of `{"id", "group", "name", "tip", "keys": [binding, ...], "heard": [...]}` in the spec's table order. A binding is `{"key": Key}` or `{"mouse": MouseButton}`. Ids: `move_up, move_left, move_down, move_right, walk, use_ahead, use_facing, turn, place_freely, stop, flashlight, private_seat, expressions, undo_string, hotbar_1 … hotbar_9, backpack, craft, phone, map, build_mode, sleep, turn_left, turn_right, zoom_out, zoom_in, show_names, back_to_me, plan_build, take_down, top_down, next_kind, delete_picked`. Defaults and "heard" exactly as the spec's table (zoom_out `[KEY_MINUS, KEY_KP_SUBTRACT]`, zoom_in `[KEY_EQUAL, KEY_KP_ADD]`, backpack `[KEY_TAB, KEY_I]`, expressions `[{"mouse": MOUSE_BUTTON_MIDDLE}]`). `tip` is the matching line from today's `EscMenu.KEYS`.
  - `static var kept_in := "user://keys.cfg"`.
  - `start(path := kept_in) -> void`: for every action, `InputMap.add_action(id)` if missing, `action_erase_events`, then add events from the current bindings (defaults for now; Task 7 adds loading).
  - `bindings(id: String) -> Array`, `event_for(binding: Dictionary) -> InputEvent` (fresh event, only `physical_keycode` or `button_index`).
  - `label(binding: Dictionary) -> String`: mouse 3/8/9 → "Middle"/"Mouse 4"/"Mouse 5"; named keys → "Space", "Tab", "Shift", "Backspace", "Del", "Num+", "Num-", "Up", "Down", "Left", "Right" (or pixel arrows if the builder adds glyphs), `KEY_MINUS` "-", `KEY_EQUAL` "="; the number row `KEY_0`…`KEY_9` → the digit always; otherwise, if `DisplayServer.get_name() != "headless"`, `OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(key))` when every character is one `PixelFont` draws, else `OS.get_keycode_string(key)` (the US name).
  - `cap(id: String) -> String` (label of the main), `part(id: String, hold := false) -> Dictionary` → `{"key": cap}` or `{"key": "Hold " + cap}`, `walk_caps() -> String` (the four walk caps joined when each is one character, else joined with " ").
  - `action_for(event: InputEvent, places: Array) -> String`: the first action heard in any of `places` that `event` matches (`event.is_action(id)`), or "".
- [ ] **Step 1: Failing tests:**
  - `test_every_action_is_in_the_input_map_with_its_defaults`: for each `ACTIONS` entry, `InputMap.has_action(id)` and its events' `physical_keycode`/`button_index` equal the defaults, and every key event has `keycode == 0`.
  - `test_walk_matches_by_position_with_shift_held`: an `InputEventKey` with `physical_keycode = KEY_SHIFT, shift_pressed = true` `is_action("walk")`; `physical_keycode = KEY_C, ctrl_pressed = true` `is_action("craft")`.
  - `test_number_row_shows_digits` (Review Focus 2): `label({"key": KEY_2}) == "2"`.
  - `test_label_falls_back_to_us_name_for_letters_the_font_lacks` (Review Focus 2): headless → `label({"key": KEY_Q}) == "Q"`; and a unit helper `Keys._printable("ß") == false`, `Keys._printable("Q") == true`.
  - `test_mouse_labels`: Middle, Mouse 4, Mouse 5.
  - `test_parts`: `part("use_facing", true) == {"key": "Hold F"}`, `walk_caps() == "WASD"`.
  - `test_action_for_respects_places`: KEY_C on foot → "craft"; in build → "next_kind"; KEY_TAB in build → "plan_build".
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.** Remove `[input]` from `project.godot` only after `Keys.start()` is wired in `main.gd` and `run.gd`.
- [ ] **Step 4: Run** `test_keys.gd`, then the **whole suite** (walking and names now come from `Keys`) — PASS.
- [ ] **Step 5: Commit** `Keys: every action in one list, in the input map, with key caps as printed on this keyboard`.

### Task 5: Every key check asks an action

**Files:**
- Modify: `game/view/main.gd` (`_input` 1516-1529, `_unhandled_input` 1541-1583, `_hear_mouse` MIDDLE branch, `_hear_key` 1637-1720, `_hear_map_key` 1723-1734), `game/view/build_mode.gd` (`hear_key`), `game/view/hands.gd:1009,2057` (Space held → `Input.is_action_pressed("use_ahead")`), `game/view/talk/talk.gd:244-252`, `game/view/arrival/arrival.gd:280-283`
- Test: `game/tests/test_key_actions.gd`, plus the scan `test_no_hard_coded_keys`

**Interfaces:**
- Consumes: `Keys.action_for`, `Keys.bindings`, `Keys.event_for`, `InputMap` actions (Task 4).
- `_hear_key(event: InputEvent)`, `_hear_map_key(event: InputEvent)`, `BuildMode.hear_key(event: InputEvent)` take any `InputEvent` and branch on `event.is_action_pressed(id)` in the same order as today's `match`. Hotbar: `hotbar_1`…`hotbar_9` → `pick_slot(n - 1)`.
- Key-up: `_input` stops spinning on `event.is_action_released("turn")` and lets go on `is_action_released("use_facing")`; Expressions closes on `is_action_released("expressions")` (replacing the MIDDLE release).
- Mouse-bound actions: in `main._input`, an `InputEventMouseButton` whose `button_index` is 3, 8 or 9 and that matches an action heard in the current place (`Keys.action_for`) is marked handled and sent through the same route as a key (`_route(event)`, factored out of `_unhandled_input`'s key branch so both use it; it must check the same `Session.is_in()`, `around.has_menu()`, `notice.visible`, `folks.keys.are_free*` guards). Except: while `map.visible` or the storage map is open, button 3 is left to them. The old `MOUSE_BUTTON_MIDDLE` branch of `_hear_mouse` goes.
- **Ctrl+Z first**: at the top of `_hear_key`, `event is InputEventKey and event.ctrl_pressed and event.keycode == KEY_Z` → undo a string if hanging, and return either way.
- `is_looking`: `event is InputEventKey and (event.physical_keycode in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META] or Keys.action_for(event, ["camera"]) != "")` — implement as a `Keys.is_camera(event) -> bool` over the Camera group, so an unbound key still stops going to bed.
- Delete selection in build: `is_action_pressed("delete_picked")`.
- Talk: `_unhandled_input`; `use_ahead` or `use_facing` (key or mouse) → `go_on()`; `ui_cancel` as now. Arrival: `use_ahead` pressed (key or mouse), or Enter / keypad Enter / Esc keys → `skip()`.
- Ctrl and Shift modifiers in `clicks.gd`, `drafting.gd`, `hands.gd:222,1081` stay as they are.

- [ ] **Step 1: Failing tests** (`build_main.gd`; to rebind in a test, call `InputMap.action_erase_events(id)` + `action_add_event(id, Keys.event_for(...))`, and `Keys.start()` afterwards to put defaults back):
  - `test_defaults_still_work`: C opens crafting, Tab the backpack, B build mode, M the map, P the phone, 3 picks slot 2, Q turns −1 (check `_wanted_turn` without saving: stub `turn_camera` is not allowed to save — use a test settings path as `build_main.gd` does), Z with Ctrl held doesn't sleep.
  - `test_rebound_craft_on_k`: Craft on K → K opens crafting and C does nothing on foot.
  - `test_rebound_turn_release_stops_spinning`: Turn on T; T held then released stops spinning (`hands.stop_spinning` called — check `hands` state as existing spin tests do).
  - `test_ctrl_z_never_fires_what_is_on_z`: Craft rebound to Z; Ctrl+Z → crafting stays closed.
  - `test_mouse4_map_closes_map` (Review Focus 4): Map on Mouse 4; open the map; send a Mouse 4 press through `main._input` → map closed.
  - `test_mouse4_craft_over_panel` (Review Focus 4): Craft on Mouse 4; open the backpack panel; pointer over it; Mouse 4 press via `_input` → crafting open.
  - `test_mouse4_use_facing_moves_chat_on`: Use facing on Mouse 4; a `Talk` showing two lines; Mouse 4 → second line.
  - `test_middle_still_opens_expressions_and_map_keeps_middle_drag`: middle press opens the wheel, release closes it; with the map open, middle press leaves the wheel shut.
  - `test_unbound_key_stops_going_to_bed`: walking to bed, press K (unbound) → `_to_bed == null`; press Q → still going.
  - `test_build_keys_by_action`: in build mode C swaps kind when drawing a piece with kinds, X toggles Take down, Delete deletes the selection.
  - `test_no_hard_coded_keys`: read every `.gd` under `res://view` (recursively), collect `KEY_[A-Z0-9_]+` matches, and fail on any not in `["KEY_ESCAPE", "KEY_ENTER", "KEY_KP_ENTER", "KEY_F11", "KEY_CTRL", "KEY_SHIFT", "KEY_ALT", "KEY_META", "KEY_Z", "KEY_QUOTELEFT", "KEY_TAB", "KEY_UP", "KEY_DOWN"]` (Z only for Ctrl+Z; Tab/Up/Down only in `console.gd` and `notice.gd`; constants named `KEY_WORDS`, `KEY_HIGH`, `KEY_PAD` are not keys — match `\bKEY_[A-Z0-9_]+\b` and skip names declared with `const KEY_`). `view/keys.gd` itself is exempt.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the new file and the **whole suite** — PASS (many tests press keys through `build_main.gd`'s `press()`; they must still pass unchanged).
- [ ] **Step 5: Commit** `Keys: the game asks for actions, not keys, and mouse buttons can do any of them`.

### Task 6: Key caps and words name my own key; no key names in the sim

**Files:**
- Modify: `game/view/main.gd:1270-1405` (hint parts), `game/view/panels/character_panel.gd:28,30`, `craft_panel.gd:77`, `phone/phone_panel.gd:73`, `roof_panel.gd:23`, `sleep_panel.gd:28`, `storage_panel.gd:65,81`, `game/view/screen/build_tray.gd:90,95,120`, `place_switch.gd:17` (`KEY` const → `static func key() -> Array`), `guide.gd:36,47,50,66,69`, `map_view.gd:15` (`KEY` const → `static func key() -> String`), `tiredness.gd:13` (the Z warning built when it's said), `game/view/talk/talk.gd:154`, `game/view/arrival/arrival.gd:294`, `game/view/hands.gd:82,1565`, `game/sim/farming.gd:10-11`
- Test: `game/tests/test_key_caps.gd`, scan `test_no_key_names_in_sim`

**Interfaces:**
- Consumes: `Keys.part`, `Keys.cap`, `Keys.walk_caps` (Task 4).
- Every `{"key": X}` naming a rebindable action becomes `Keys.part(id)` (or `Keys.part(id, true)` for "Hold F"). `{"key": "Esc"}`, `{"key": "Ctrl"}` (string "same start"), `{"key": "Backspace"}` → `Keys.part("undo_string")`. The guide's `"WASD"` → `{"key": Keys.walk_caps()}`. Prose: `"press %s, then Take down" % Keys.cap("build_mode")`; tiredness `"Press %s to sleep" % Keys.cap("sleep")`; map words `"%s or Esc to close\n%s for build mode\nWheel to zoom\n%s to look around"`; build tray tooltip `"%s (%s)" % [side, Keys.cap("plan_build")]`.
- Sim: `Farming.DEAD := "It's dead."`; `CLEAR_DEAD` moves to `Hands` as `static func clear_dead() -> String`. The refusal shown to me when the host says `Farming.DEAD` gets the hint added by my own view: wherever the client shows a refusal (`main.gd`'s answer handling — find where `"why"` is shown), if `why == Farming.DEAD` show `why + " " + Hands.clear_dead() + "."`.

- [ ] **Step 1: Failing tests:**
  - `test_caps_follow_a_rebind`: rebind Craft to K → the walk-to-get-up hint parts (main's hint for asleep-in-chair case, or whichever `main` hint shows `Craft`) contain `{"key": "K"}`; the character panel's Crafting button parts contain `{"key": "K"}`; `PlaceSwitch.key() == [{"key": "K"}]` after binding Take down to K.
  - `test_hold_f_follows`: Use facing on G → storage panel's put-matching button has `{"key": "Hold G"}`.
  - `test_prose_follows`: Build mode on K → `Hands.clear_dead()` contains `"press K"`; Sleep on L → the tiredness warning at 26.5 says `"Press L to sleep"`; `MapView.key()` starts `"M or Esc"` by default.
  - `test_friend_reads_own_key_for_dead_crop`: the client's refusal text for `Farming.DEAD` with Build mode on K ends `"press K, then Take down."`.
  - `test_no_key_names_in_sim`: scan `res://sim` and `res://net` `.gd` files for string literals matching `\b(press|hold|Press|Hold) [A-Z]\b` or `{"key"` → none.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the file and the **whole suite** — PASS. Default caps read exactly as before, so existing tests asserting `{"key": "C"}` etc. pass unchanged.
- [ ] **Step 5: Commit** `Keys: every key cap and hint names my own key, and the host's sim never names one`.

## Step 3 of 3: Controls

### Task 7: Changing keys: give, swap or mark, reset, and `keys.cfg`

**Files:**
- Modify: `game/view/keys.gd`
- Test: `game/tests/test_keys_changing.gd`

**Interfaces:**
- Produces (static):
  - `const SHARED := [["walk", "place_freely"]]`; `heard_together(a: String, b: String) -> bool` — their `heard` lists meet and the pair isn't in `SHARED`.
  - `binding_from(event: InputEvent) -> Dictionary` — `{}` for anything not bindable (fixed keys, echo, release, mouse 1/2/4–7, any other event); else a fresh binding (only the physical key or button).
  - `refusal(event: InputEvent) -> String` — `"That key's fixed"` for the fixed keys and refused buttons, else "".
  - `give(id: String, slot: int, binding: Dictionary) -> Dictionary` — returns `{"moved": Array[String], "clashing": Array[String]}`. Rules, in order (spec "Clashes"): for each other action heard together that has `binding`: in its spare → spare emptied, id added to `moved`; in its main → if this action's old key in `slot` is non-empty and clashes with nothing heard together with the other action, swap (other's main = old key; `moved`); else leave it (`clashing` gets both). Slot 0 can never become empty. Then re-register both in `InputMap` and `save()`.
  - `clear_spare(id: String) -> void`.
  - `clashes() -> Array` — pairs `[a, b]` heard together sharing any key.
  - `reset(ids: Array) -> void`, `reset_all() -> void` — defaults back for those ids only; never moves others.
  - `load_from(path) -> void` called by `start()`: `[keys]` entries for known ids that are arrays of 1–2 valid bindings replace defaults; anything else is skipped; unknown entries remembered in `_unknown` and written back by `save()`. `save(path := kept_in)` writes `version = 1` and only ids whose bindings differ from their defaults, plus `_unknown`.
  - `build_swap: bool` and `load_build_swap_from_view(settings_path: String) -> void` — reserved for the build-mode fold-in (see Task 9); `build_swap` saved in `keys.cfg` `[keys] build_swap`.
- [ ] **Step 1: Failing tests** (each test starts with `Keys.kept_in` = a fresh test path and `Keys.start()`):
  - `test_take_from_a_spare`: give `move_up` slot 0 `I` → backpack's spare empty, `moved == ["backpack"]`, backpack main still Tab.
  - `test_swap_mains_when_clean`: give craft slot 0 `P` → phone's main is C, craft's is P, `moved == ["phone"]`.
  - `test_swap_that_would_clash_marks_instead`: give craft slot 0 `Q` → turn_left's main stays Q (C would clash with next_kind in build), craft's main Q, `clashing` has both; `clashes()` has `["craft", "turn_left"]`.
  - `test_shared_pair_doesnt_clash`: defaults → `clashes() == []`.
  - `test_reset_never_moves_others`: after the swap test's state, `reset(["craft"])` → craft C, phone still C → `clashes()` has `["craft", "phone"]`.
  - `test_main_never_empty`: `clear_spare` on an action with no spare does nothing; no `give` leaves any slot-0 empty.
  - `test_binding_from_rebuilds_and_refuses`: Shift+K pressed with `keycode` set → `{"key": KEY_K}` only; Esc, Enter, keypad Enter, `KEY_QUOTELEFT`, Ctrl, Alt, Meta, left, right, wheel → `{}` and `refusal` says "That key's fixed"; middle, 8, 9 → mouse bindings; Backspace → `{"key": KEY_BACKSPACE}`.
  - `test_saves_only_changes_and_loads_them`: change craft → file has only `craft` and `version`; a fresh `start()` reads it back.
  - `test_load_bad_entries_falls_back_and_keeps_unknown` (Review Focus 3): file with `craft = "C"`, `phone = [{"mouse": 1}]`, `old_thing = [{"key": 75}]`, no version → craft and phone defaults, no error logged, and after any `save()` the file still has `old_thing`.
  - `test_loaded_clash_is_marked_not_moved`: a file with `zoom_in = [{"key": KEY_C}]` (as a later build's new default might collide with a saved key) → after load, `clashes()` contains `["craft", "zoom_in"]`, craft still C, zoom_in still C.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS, and `test_keys.gd`.
- [ ] **Step 5: Commit** `Keys: changing a key takes it from a spare, swaps mains when that's clean, and otherwise marks the clash`.

### Task 8: The Controls page

**Files:**
- Create: `game/view/around/controls_page.gd` (`ControlsPage`)
- Modify: `game/view/around/settings_panel.gd` (Controls tab, `back()`), `game/view/around/esc_menu.gd` (drop `KEYS`/`_keys()` if Task 3 moved them; their tips now live in `Keys.ACTIONS`)
- Test: `game/tests/test_controls_page.gd`

**Interfaces:**
- Consumes: everything in `Keys` (Tasks 4, 7); `SettingsPanel.help()`.
- Produces: `class_name ControlsPage extends VBoxContainer`, `ControlsPage.new(help: Callable)`. `is_waiting() -> bool`; `cancel() -> void`. Rows per group in `Keys.GROUPS` order, two columns when the panel is wide enough (`Brush`/`UiSize` decide; one column at the largest UI size if two don't fit), inside a `ChunkyScroll`. Hotbar: one row "Hotbar" with nine small caps, main only. Each cap is a `ChunkyButton` with `[{"key": label}]` (empty spare: `[{"words": "+"}]`, dashed look). Clashing caps tinted (builder's colour; red from `PlainLook.RATINGS.poor`). A row moved by another lights (`ChunkyButton.LIT` background) for 3 seconds. Group titles with a small **Reset**; bottom row **Reset all** (first press: words "Sure?" for 3 seconds; second press resets) beside the panel's Back. A **Fixed** group last, greyed, read-only rows: "Esc — this menu, and stopping things", "F11 / Alt+Enter — full screen", "Left click — use what's in your hand", "Right click — put it away", "Wheel — the hotbar; Ctrl + wheel zooms", "Ctrl / Shift + click — 10, 100, or both for 1,000", "Shift + drag — a line; Ctrl + Shift an area", "Shift + click a stack — send it across", "Ctrl + Z — undo", "Enter — yes".
- Capture: clicking a cap sets `_waiting = {id, slot}` and shows "Press a key" on it; `_input(event)`: while waiting, every `InputEventKey` press and `InputEventMouseButton` press is marked handled (`get_viewport().set_input_as_handled()`); Esc → `cancel()`; left click anywhere → `cancel()` (and don't let it press a button); right click on a spare cap → `Keys.clear_spare`; otherwise `Keys.binding_from(event)`: `{}` → `help(Keys.refusal(event))` and keep waiting; else `Keys.give`, rebuild rows, light `moved`, and `help("C is also Turn view left")` for the first new clash. Right click on a spare cap when not waiting empties it too.
- Hover a row → `help(tip + ("  Default: " + default label if changed else ""))`.
- `SettingsPanel.back()` returns true and calls `cancel()` when the Controls page `is_waiting()`.

- [ ] **Step 1: Failing tests** (`build_main.gd`, Esc → Settings → Controls; `Keys.kept_in` a test path):
  - `test_rows_and_groups`: words include every group name, "Fixed", "Walk up", "Craft", "Hotbar", "Reset all"; nine hotbar caps "1"…"9".
  - `test_click_cap_then_key_rebinds`: click Craft's main cap, send K press through the viewport (`Input.parse_input_event` or the page's `_input`) → `Keys.cap("craft") == "K"`, cap shows "K", and the hint parts in main now show K.
  - `test_capture_swallows_esc_enter_tab_and_mouse` (Review Focus 1): waiting; Esc → still in Settings, menu still open, not waiting; waiting again; Enter → refused message, menu not closed; Tab → bound (Tab is bindable) and no focus change in the panel; waiting; Mouse 4 → bound to Mouse 4, no button under the pointer pressed.
  - `test_refused_key_says_why`: waiting; Ctrl → help strip "That key's fixed", still waiting.
  - `test_swap_lights_the_other_row`: Craft → P → Phone row lit, Phone's cap "C".
  - `test_clash_is_marked_and_said`: Craft → Q → both rows marked, help strip "Q is also Turn view left".
  - `test_right_click_empties_spare`: Backpack's spare cap right-clicked → spare "+", `Keys.bindings("backpack").size() == 1`.
  - `test_reset_all_needs_two_clicks`: change Craft; Reset all once → still K and button says "Sure?"; again → C.
  - `test_esc_cancels_capture_then_closes_settings`: waiting; Esc → not waiting, Settings open; Esc → Settings closed.
  - `test_fits_at_largest_ui_size`: Controls tab at 1090×617 at the largest UI size: the panel is inside the viewport and the scroll reaches the Fixed group.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the file, `test_settings_panel.gd`, and the **whole suite** — PASS.
- [ ] **Step 5: Commit** `Controls: rebind any key or mouse button, with swaps, marked clashes and resets`.

### Task 9: The build-mode fold-in (only if "select in build mode" has landed in local main)

Check first: `git log --oneline main -- game/view/build_mode.gd` for that session's merge, and `grep -n "camera_keys\|Camera keys" game/view/*.gd game/view/*/*.gd` on main.

- **If it has landed:** merge local main into this branch (expect conflicts in `esc_menu.gd`, `main.gd`, `build_mode.gd`; keep both sides' behaviour, with every new key as a `Keys` action). Add actions `pan_up/left/down/right` (Build mode group, arrows, heard build) and the **Swap with walking** switch at the top of the Build mode group, `Keys.build_swap`; `build_mode.gd` reads pan from `pan_*` and walk from `move_*`, swapped when `build_swap`. Its "Camera keys" row in Settings goes; `load_build_swap_from_view` copies its `view.cfg` value once if `keys.cfg` has no `build_swap`. Tests: `test_build_swap_moves_only_build_mode`, `test_camera_keys_copied_once`, and that session's own tests still pass.
- **If it hasn't:** leave a hand-over note in the shared notes folder (`…/side-session-notes/local_38005434-…/esc-menu-keys-handover.md`) saying how to add its keys as `Keys` actions and its switch as `Keys.build_swap`, and skip this task.

### Task 10: See it in the game, and finish

- [ ] Merge the latest local main into this branch; run `godot_console --headless --path . --import` then the **whole suite** — all pass.
- [ ] Launch a game window on the side monitor (`--position 4640,90`, temporary `override.cfg` with no_focus, Session.folder / settings in a test folder — never the owner's): Esc → Settings → each tab; rebind Craft to a letter and to Mouse 4 and see the C caps change and use it over a panel; a clash marked; Reset all. Screenshot each to the shared notes folder. Close Godot by process id; delete `override.cfg`.
- [ ] Final whole-branch review by a fresh reviewer; fix; merge into local main only (never push); `--import` in the main checkout if new `class_name`s landed (`Keys`, `AllVolume`, `SettingsPanel`, `ControlsPage`); remove the worktree.
