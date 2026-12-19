# Characters on the title screen: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** characters live on the title screen, up to 6 of them, and each is the same person in every save: name and body
come with them, while clothes, hotbar and backpack stay with each save. Renaming one renames them everywhere.

**Architecture:** a `Characters` file in `Session.folder` holds each character's name, look and its own token. Slot 1
keeps this PC's existing token, so old saves know it. `Session` takes the character's token and whole look when hosting
or joining. The host's `_let_in` takes the body from what's brought and the clothes from the save, and renames by a new
`renamed` change that every PC applies through `People.rename`. The save format stays 4.

**Tech stack:** Godot 4.8, GDScript, the project's own test runner (`tests/run.gd`).

**Spec:** `docs/superpowers/specs/2026-12-19-characters-design.md`. Read it before any task. It is the authority on
wording, the field lists and the reasons. This plan only says how the work is split and what proves each part.

## Global constraints

- All words in the game are pixel text through `Chunky`, `Brush` and `SignLetters`. Male and Female are the creator's
  `MALE` and `FEMALE` icons. Never "they" in game text: use he/she from the character's gender where a pronoun is needed.
- Only the host changes `state`, through `Homestead.change()`. Every change is applied on every PC by `Homestead.apply()`.
- No save format bump: `Session.SAVE_FORMAT` stays 4.
- Tokens are 16 random bytes as 32 hex characters (`Saves.TOKEN_BYTES`, `Saves.is_token`).
- `Characters.MOST := 6`. The characters file has `"format": 1`.
- Comments and names follow the code's own style: plain words, a comment above each function saying what it is for.
- Tests never touch the owner's `user://`: anything that writes uses a folder of its own (`Session.folder`, or
  `user://test_<name>_<pid>/`) and removes it after. Test runs use a temporary, uncommitted `game/override.cfg` that sets
  `[application] config/use_custom_user_dir=true`, `config/custom_user_dir_name="Plan Ahead Tests"`, and
  `[debug] file_logging/enable_file_logging=false`. Delete it after the run.
- Run tests from `game/`, always under `timeout`:
  `timeout 900 godot_console --headless --path . -s tests/run.gd -- res://tests/<file>.gd`.
  After adding a `class_name`, first run `timeout 300 godot_console --headless --path . --import`.
- Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Leave `view/panels/character_panel.gd` (the Tab panel) alone.

## Review focus

The input classes most likely to bite, with the task whose tests pin them:

1. An older build writing over a newer characters file, or dropping a character over a look choice it doesn't know.
   Task 2 tests a hair value that isn't in `Looks.CHOICES` and a `format: 2` file.
2. A reconnect while the old connection still looks alive, combined with a rename. Task 9 tests that the renamed
   player's `state` equals the host's, with no ghost key.
3. Two of this PC's own characters in one save, then loading it alone: it must stay closed and keep pausing. Task 3
   tests the helper, and Task 8 tests `_start` and `_on_joined`.
4. A Discord or Steam Join with no characters, or while on the Characters screen. Task 8.
5. The smallest window (740×620) at every UI size, for the title row and the Characters screen. Tasks 4 and 6.

---

### Task 1: Looks split, new tokens, and `Remembered` keeps the old look

**Files:**
- Modify: `game/net/looks.gd`, `game/net/saves.gd`, `game/view/around/remembered.gd`, `game/view/around/around.gd`
  (the three `Remembered.save` calls only)
- Test: `game/tests/test_looks.gd`, `game/tests/test_router.gd` (its `Remembered.save` call)

**Interfaces:**
- Produces:
  - `Looks.BODY: Array[String]` = `["gender", "skin", "build", "height", "hair", "hair_color", "eyes", "nose", "mouth", "beard", "glasses"]`
  - `Looks.CLOTHES: Array[String]` = `["hat", "top", "color", "pants", "pants_color"]`
  - `Saves.new_token() -> String` (what `Saves.token()` uses to make one)
  - `Remembered.save(folder: String, address: String, password: String, port: String) -> void`: loads the file that's
    there and sets only those three, so the look and name in it never change.

- [ ] **Step 1: Write the failing tests** in `test_looks.gd`:
  - `test_body_and_clothes_split_every_choice`: `Looks.BODY + Looks.CLOTHES`, sorted, equals `Looks.CHOICES.keys()`,
    sorted, and no field is in both.
  - `test_remembered_keeps_the_old_look`: write a cfg with name "Koda" and `hair = "bun"` (as `test_an_old_character_keeps_todays_look`
    does), call `Remembered.save(FOLDER, "203.0.113.5:30000", "pies", "30001")`, then `Remembered.read(FOLDER)` has
    `look.name == "Koda"`, `look.hair == "bun"` and the new address, password and port.
  - `test_new_tokens_are_tokens`: `Saves.is_token(Saves.new_token())` and two calls differ.
- [ ] **Step 2: Run** `test_looks.gd` and see them fail.
- [ ] **Step 3: Implement** the constants, `Saves.new_token()`, and the new `Remembered.save`. Update the three callers in
  `around.gd` (`_keep_typed`, `_ask_password`, `_remember`) and `test_router.gd` to the new signature.
- [ ] **Step 4: Run** `test_looks.gd` and `test_router.gd`: all pass.
- [ ] **Step 5: Commit** "Looks: body and clothes; Remembered only keeps the way in".

### Task 2: The characters file

**Files:**
- Create: `game/view/around/characters.gd` (`class_name Characters`, `extends RefCounted`, static functions)
- Modify: `game/tools/trailer/stage.gd` (`clean_up` also removes `characters`, `characters.old`, `characters.new`)
- Test: `game/tests/test_characters.gd`

**Interfaces:**
- Consumes: `Saves.new_token()`, `Saves.token(folder)`, `Saves.read/write/keep_only_copy`, `Remembered.read`,
  `Looks.clean`.
- Produces (all `folder` is `Session.folder`-style, ending in `/`):
  - `const FILE := "characters"`, `const MOST := 6`, `const FORMAT := 1`
  - `static func read(folder: String, find_saves := Callable()) -> Dictionary` returning
    `{"characters": Array[Dictionary], "playing": String, "retired": Array, "is_newer": bool, "lost": bool}`. Each
    character is `{"id", "token", "name", "look"}` as stored. `find_saves` is `Session.saves`-like (returns saves with
    `tokens` and `state`), only called when migrating from a save (spec, "This PC's token goes to the first character",
    step 2). Unknown fields in the file are kept in what's returned and written back.
    - A rebuild (no file) is only **written** when `find_saves` was given; without it, `read` returns the rebuild
      without writing. `Around` calls `Characters.read(Session.folder, Session.saves)` before it makes any screen,
      so the full rebuild always happens first.
    - When `characters` is damaged and `characters.old` is read instead, `.old` is written straight back as
      `characters`, so the next launch doesn't think the file is missing.
  - `static func playing(data: Dictionary) -> Dictionary`: the character played as, or `{}`.
  - `static func look_of(character: Dictionary) -> Dictionary`: `Looks.clean(look)` with `name` set: the whole look to
    send.
  - `static func tokens(data: Dictionary) -> Array`: every live and retired token.
  - `static func add(folder: String, name: String, look: Dictionary) -> Dictionary`: the new character, or `{}` if
    there are already `MOST`, the name is empty after `Looks.tidy`, or the file is newer. The token is
    `Saves.token(folder)` if nothing live or retired holds it, otherwise `Saves.new_token()`. It's played as if nothing
    was.
  - `static func change(folder: String, id: String, name: String, look: Dictionary) -> Error`
  - `static func remove(folder: String, id: String) -> Error`: its token goes into `retired`; if it was played as,
    the first left is.
  - `static func play_as(folder: String, id: String) -> Error`: for a newer file, kept in memory only (a static
    dictionary keyed by folder) and `OK`.
- Every write goes through one private `_write(folder, data)` that copies the current file to `characters.old`
  first, and refuses (returns `ERR_UNAUTHORIZED`) when `is_newer`.

- [ ] **Step 1: Write the failing tests** in `test_characters.gd`, each in its own folder
  `user://test_characters_<pid>_<n>/`, removed after:
  - `test_nothing_there_means_nobody`: empty folder, no cfg → `characters == []`, `playing == ""`.
  - `test_slot_one_from_last_time`: a cfg with name "Koda" and a look → one character "Koda" with
    `token == Saves.token(folder)`, played as, and the file now exists.
  - `test_slot_one_from_a_save_when_no_name`: cfg without a name, and `find_saves` returning one save whose `tokens`
    has `{"Koda": Saves.token(folder)}` and whose `state.people.Koda.look` has `hair = "bun"` → one character "Koda"
    with that look and this PC's token.
  - `test_first_made_gets_this_pcs_token`: empty folder, `add(folder, "Mia", look)` → token is `Saves.token(folder)`;
    a second `add` gets a different token that `Saves.is_token` accepts.
  - `test_at_most_six`: six adds succeed, the seventh returns `{}`; a file written by hand with seven is read with all
    seven.
  - `test_empty_names_are_never_saved`: `add(folder, "   ", look)` returns `{}`.
  - `test_deleting`: delete the one played as → the first left is played as, and its token is in `retired`; delete the
    last → `characters == []`; a new `add` then doesn't get the retired PC token.
  - `test_damaged_file_is_kept_aside`: write garbage to `characters` and a good `characters.old` → read gives
    `.old`'s characters, `characters_unopened` holds the garbage, `lost` is false; read again → the same characters,
    with no rebuild from the cfg; a second garbage file goes to `characters_unopened_2`. Both `characters` and
    `.old` garbage → `lost` is true.
  - `test_reading_without_saves_doesnt_write`: no file, cfg without a name, `read(folder)` with no `find_saves` → no
    `characters` file is written.
  - `test_crash_mid_write_loses_nothing`: only `characters.new` exists (whole) → its characters come back, no
    migration.
  - `test_unknown_choices_are_kept`: a character whose stored look has `hair = "mohawk"` → still there, the stored
    look still says "mohawk", and `look_of` gives a clean hair.
  - `test_newer_file_is_read_not_written`: `format: 2` → `is_newer`, `add` returns `{}`, `play_as` returns `OK` and
    the file bytes are unchanged.
  - `test_bad_tokens_are_dropped`: a character with token `"abc"` isn't read.
  - `test_copies_are_separate`: two folders give two independent lists.
- [ ] **Step 2: Run** `timeout 300 godot_console --headless --path . --import`, then `test_characters.gd`, and see
  them fail.
- [ ] **Step 3: Implement** `characters.gd` to the interface, following the spec's "The characters file" section,
  and the trailer's `clean_up`.
- [ ] **Step 4: Run** `test_characters.gd`: all pass.
- [ ] **Step 5: Commit** "Characters: a file of up to six, slot 1 keeps this PC's token".

### Task 3: Session takes a character, and the body comes with you

**Files:**
- Modify: `game/net/session.gd`, `game/net/messages.gd` (`welcome` gets `"is_new": TYPE_BOOL`), `game/net/looks.gd`
  (`unused_name` unchanged; callers pass more names)
- Test: `game/tests/test_session.gd`

**Interfaces:**
- Consumes: `Looks.BODY`, `Looks.CLOTHES`, `Saves.token`.
- Produces:
  - `Session.host(look: Dictionary, save := {}, port := PORT, is_open := true, token := "") -> Error`
  - `Session.join(address: String, look: Dictionary, port: int, kind: String, secret: String, token := "") -> Error`
  - `Session.join_steam(host_id: int, look: Dictionary, party: String, token := "") -> Error`
  - In all three, `token == ""` means `Saves.token(folder)` (tests and anything that doesn't say).
  - `var my_token := ""`: the character played as, for `stored_look_in`/`look_in`; `""` means `Saves.token(folder)`.
  - `var is_new_here := false`: from the welcome's `is_new`, on the joiner (true on the host when `_let_in` made a new
    person for the host).
  - `static func friends_in(tokens: Dictionary, mine: Array) -> Array`: names in `tokens` (`{name: token}`) whose
    token isn't in `mine`.
  - `func tokens() -> Dictionary`: a copy of `_tokens` (host).

- [ ] **Step 1: Write the failing tests** in `test_session.gd`, using `hosting`/`joining`/`let_in` (add a `token`
  argument to `let_in` and `joining`, default `""`):
  - `test_whoever_comes_back_brings_their_body`: replaces `test_whoever_comes_back_looks_the_same`. Jo leaves and
    joins again with a different `skin`, `hair` and `glasses` and a different `hat` and `top` → the save has the new
    skin, hair and glasses, the old hat and top, the same `color`, and Jo is `here`.
  - `test_later_rejoins_bring_their_glasses`: replaces `test_later_rejoins_keep_the_world_look`: glasses follow what's
    brought every time.
  - `test_first_rejoin_takes_new_choices` stays as it is (clothes fields an old save lacks come from what's brought).
  - `test_someone_new_wears_their_first_outfit`: a joiner's whole look, clothes included, is what they brought.
  - `test_another_character_is_someone_else`: Jo joins with token A, leaves, joins from the same PC with token B and
    name "Jo" → a new person "Jo 2", and "Jo" is still there, away, with the same `bar`.
  - `test_a_new_name_keeps_the_old_one_for_now`: Jo comes back with the name "Joanne" → still "Jo" (Task 9 changes
    this).
  - `test_back_on_a_new_connection_is_sent_away_first`: Jo's old connection is still open when Jo joins again →
    the save never shows two of Jo, and between the cut and the welcome Jo's `carrying` and `heading` are cleared
    (call `world.go_away` before anything else in `_let_in` when `_peer_of` has them).
  - `test_welcome_says_who_is_new`: the first join gives `is_new_here == true` on the joiner; the second gives false.
  - `test_new_names_avoid_staff`: with a staff member "Kim" in `state.staff`, a newcomer named "Kim" becomes "Kim 2";
    someone already called "Kim" in `people` who comes back as "Kim" stays "Kim".
  - `test_friends_are_from_other_pcs`: `Session.friends_in({"Sam": a, "Mia": b, "Jo": c}, [a, b]) == ["Jo"]`.
  - `test_the_host_plays_as_a_character`: `host(look, {}, _port, false, token_b)` → `_tokens[me] == token_b`, and a
    save hosted again with `token_b` finds the same person.
  - `test_every_save_keeps_its_own_me`: update so `look_in` uses `my_token`.
- [ ] **Step 2: Run** `test_session.gd` and see the new ones fail.
- [ ] **Step 3: Implement.** In `_let_in`: when someone's back, `Looks.BODY` fields come from what's brought,
  `Looks.CLOTHES` fields from the save (falling back to what's brought for a field the save never had); colour as
  today; a new person's name avoids `state.people`, `state.staff` keys and `state.applicant.name`. In `_hear_knock`,
  after `_let_in` and before sending the welcome, send every waiting change to everyone but the new peer and emit
  `changed` for them on the host (as `_tell_changes` does): the welcome's `state` already has them. Add `is_new` to the
  welcome. Keep the token passed to `host`/`join`/`join_steam` in a private var and use it for the `hello` in
  `_on_opened` and for the host's own `_let_in`.
- [ ] **Step 4: Run** `test_session.gd`, `test_steam_join.gd`, `test_discord_join.gd`: all pass.
- [ ] **Step 5: Commit** "Joining: a character's token and body come with them, clothes stay with the save".

### Task 4: The title's fourth sign

**Files:**
- Modify: `game/view/title/sign_letters.gd` (an `R` in both sizes), `game/view/title/sign_button.gd` (signs can be
  narrower: pass `cells` and letter sizes per sign), `game/view/title/title_screen.gd`, `game/view/around/around.gd`
  (`"title"` connects the new sign), `game/view/around/opening.gd` only if `Opening.CHARACTERS` is the way's name
- Test: `game/tests/test_title.gd`

**Interfaces:**
- Produces: `TitleScreen.characters_pressed` (a signal of its own, not `chosen`, which goes to `Around.open_way`).
  Tooltip "Make and change your characters". Task 7 connects it; until then `Around` leaves it unconnected.

- [ ] **Step 1: Write the failing tests** in `test_title.gd`:
  - `test_every_sign_can_be_written`: add "CHARACTERS", in both `SignButton.BIG` and `SignButton.SMALL` letters.
  - `test_the_signs_fit_every_window`: build a `TitleView` and a `TitleScreen` at 740×620, 1280×720, 1920×1080 and
    3840×2160 (each at every UI size the creator test uses), with a newer-version button shown, and check that no two of
    the four signs, Exit, the newer-version button, the music button and its open drop-down (`MusicButton` at top
    right, opened), the credit and the version (when shown) overlap, and that every sign is inside the window.
  - `test_characters_sign_says_where_it_goes`: pressing it emits `characters_pressed`, and not `chosen`.
- [ ] **Step 2: Run** `test_title.gd` and see them fail.
- [ ] **Step 3: Implement** the layout from the spec's "The title screen": New, Load and Co-op about 75 wide with big
  letters; CHARACTERS with the small letters on a big-height board about 96 wide; the row centred with about 5 between;
  Exit top left; the newer-version button just under Exit. Adjust the numbers until the test passes.
- [ ] **Step 4: Run** `test_title.gd`: all pass.
- [ ] **Step 5: Commit** "Title: a Characters sign in the row, Exit in the top left corner".

### Task 5: The maker for a character

**Files:**
- Modify: `game/view/creator/creator.gd`
- Test: `game/tests/test_creator.gd`

**Interfaces:**
- Produces: `Creator` unchanged in its constructor. `const CLOTHES := "Outfit"` (the tab's word), and the top of that
  page has a faint `Chunky.paragraph`, "What you wear the first time you visit a save. Each save keeps its own after
  that." `static func has_name(field: LineEdit) -> bool` (true when `Looks.tidy(field.text, Looks.NAME_LETTERS) != ""`).

- [ ] **Step 1: Write the failing tests**: in `test_creator.gd`, the existing fit tests still pass with the new page
  (they cover every page), plus `test_outfit_page_says_what_it_is` (the tab word is "Outfit" and the line is on that
  page) and `test_a_blank_name_is_no_name` (`has_name` false for "", "   " and an invisible character, true for "Jo").
- [ ] **Step 2: Run** `test_creator.gd` and see the new ones fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `test_creator.gd`: all pass at the smallest window.
- [ ] **Step 5: Commit** "Creator: the clothes page is the first outfit".

### Task 6: The Characters screen

**Files:**
- Create: `game/view/around/characters_screen.gd` (`class_name CharactersScreen`, `extends Control`)
- Test: `game/tests/test_characters_screen.gd`

**Interfaces:**
- Consumes: `Characters` (Task 2), `Creator` (Task 5), `Stage` (its `figure` and `stand_beside`), `Faces.of(look)`,
  `Creator.MALE`/`FEMALE`, `Creator.drawn`, `Notice`-style asking through a `Callable` passed in.
- Produces:
  - `CharactersScreen.new(stage: Stage, folder: String, makes_first: bool, done_words: String, ask: Callable)`.
    `makes_first` opens straight into the maker for a new character (no characters yet, or a join waiting);
    `done_words` is "Done" or "Join" for that maker; `ask` is `notice.say` (words, `{button: Callable}`) so deleting
    can ask first.
  - `signal left(played: bool)`: Play as (true) or Back (false).
  - `signal made`: the maker in `makes_first` mode finished with a character saved and played as.
  - `signal cancelled`: the maker in `makes_first` mode was cancelled.
  - Esc: Cancel in the maker, Back in the list (in `_input`, as `Opening` does).

- [ ] **Step 1: Write the failing tests** in `test_characters_screen.gd`, with its own folder:
  - `test_fits_every_window`: with 6 characters and in the maker, the panel is inside the window at 740×620 at every
    UI size (as `test_creator.gd` checks).
  - `test_rows_say_who_is_played`: two characters, the played one's row says "Playing as"; pointing at the other puts
    them on the stage (`stage.figure` wears their look).
  - `test_new_character_is_saved_on_done`: + New character, type "Mia", Done → `Characters.read` has Mia; with 6, the
    + New row isn't shown.
  - `test_done_needs_a_name`: Done with "  " keeps the maker open and asks "Choose a name first".
  - `test_change_and_cancel`: Change, pick another hair, Cancel → unchanged on disk; Change, Done → changed.
  - `test_delete_asks_first`: Delete calls `ask` with "Delete Mia? Mia stays in the saves she's played, but you can't
    play her there again."; pressing its Delete removes her; for a male character the words say "he's".
  - `test_makes_first_mode`: `makes_first` with `done_words = "Join"` shows the maker with a Join button; Done
    emits `made`, Cancel emits `cancelled`.
  - `test_newer_file_only_plays`: a `format: 2` file shows the "These characters were made by a newer version." line
    and no New, Change or Delete.
  - `test_lost_characters_are_said_once`: with `lost` true from `Characters.read`, the screen shows "Some characters
    couldn't be read." the first time it's made, and not the second (a static flag per folder).
- [ ] **Step 2: Run** the import, then the test, and see it fail.
- [ ] **Step 3: Implement** to the spec's "The Characters screen" and "Making or changing a character".
- [ ] **Step 4: Run** `test_characters_screen.gd` and `test_creator.gd`: all pass.
- [ ] **Step 5: Commit** "Characters screen: make, change, delete and pick who you play as".

### Task 7: New, Co-op and Load play as a character

**Files:**
- Modify: `game/view/around/opening.gd`, `game/view/around/around.gd`, `game/view/around/save_button.gd`,
  (in `_swap`, `_main.show_stage(...)` is also true for `"characters"`)
- Test: `game/tests/test_opening.gd` (new), `game/tests/test_steam_join.gd`, `game/tests/test_discord_join.gd`

**Interfaces:**
- Consumes: Tasks 2, 3, 6.
- Produces:
  - `Opening.new(stage: Stage, way: String, last_time: Dictionary, saves: Array, skipped: int, character: Dictionary,
    mine: Array)`: `character` is the one played as (from `Characters`), `mine` this PC's tokens. The name box and
    `Creator` are gone; a "Playing as" row with `Faces.of`, the name, the Male/Female icon and **Change** sits above
    the way in. `signal change_pressed`. `look()` returns `Characters.look_of(character)`.
  - `Opening.look_in(save)` uses the character's token; `SaveButton` gets the about line starting "New here" for a
    save the character isn't in, "New here. Sam's in this one." when another of `mine` is.
  - `Around`: `showing` can be `"characters"`. `TitleScreen.characters_pressed` opens it with its own handler;
    `_way` is never `"characters"`. `_back_from_characters` is `"title"` or the way to go back to.
  - `_typed := {"address": "", "port": ""}` holds the raw text only while on the Characters screen after Change: it's
    filled when Change is pressed, passed back in through `last_time` when the Opening is made again, then cleared.
    `open()` and `_back_to_title` clear it, so the title still drops a half-typed address as `_keep_typed` does.
  - `_asked_token` sits beside `_asked_look` and is passed on every `host`, `join`, `join_steam`, including "Try
    again" and after a lost host. Every one passes `Characters.look_of(playing)` and its token. `_host(save)` never
    sends `look_in(save)`.
  - `Characters.read(Session.folder, Session.saves)` runs before any screen is made, and `Session.my_token` is set
    from the character played as.
  - Tests that build a whole `Main` set `Session.folder` to a folder of their own and put it back after, including
    the updated `test_steam_join.gd` and `test_discord_join.gd`, so no characters file lands in the shared folder.

- [ ] **Step 1: Write the failing tests** in `test_opening.gd` (whole `Main`, as `test_steam_join.gd` builds it, with
  `Session.folder` set to a test folder and put back):
  - `test_no_characters_makes_one_first`: with an empty folder, New, Load and Co-op each open the Characters screen in
    maker mode; Done goes on to that way's screen; Cancel goes to the title.
  - `test_change_keeps_what_was_typed`: on Co-op, type a half address "12.3" and port "999999", press Change, then Play
    as another character → back on Co-op with "12.3" and "999999" still there, and the stage wearing the new one.
  - `test_deleting_the_last_goes_to_the_title`: from Co-op, Change, delete the only character, Back → the title.
  - `test_load_shows_who_youd_be`: a save holding character A, played as B → the button's line starts "New here" and
    says "A's in this one"; played as A → no "New here", and pointing at it wears A's body with the save's hat.
  - `test_hosting_sends_the_character`: Start on New, then call `around._start(look, {})` yourself (loading never
    finishes in tests; see `_loaded()` in `test_steam_join.gd`) → `Session.state.people[Session.me].look` has the
    character's body and first outfit, and `Session.tokens()[Session.me]` is the character's token.
  - `test_solo_save_with_two_of_mine_stays_closed`: a save holding A and B (both this PC's), loaded as A → hosted
    closed, and after `Around._on_joined` no NOT_OPEN news and `_is_stuck` false. The same with B deleted (its token
    in `retired`).
  - `test_back_to_the_title_forgets_half_typing`: type "12.3", Back to the title, Co-op again → the box has what was
    there before, not "12.3".
  - Update `test_steam_join.gd` and `test_discord_join.gd`: they set a character in the test folder instead of typing
    into `Opening._name`; `test_steam_join_needs_a_name_first` becomes the Task 8 test.
- [ ] **Step 2: Run** them and see them fail.
- [ ] **Step 3: Implement** to the spec's "New, Co-op and Load", "Hosting and joining" and "Playing alone with more
  than one character".
- [ ] **Step 4: Run** `test_opening.gd`, `test_steam_join.gd`, `test_discord_join.gd`, `test_session.gd`: all pass.
- [ ] **Step 5: Commit** "New, Co-op and Load: Playing as, with Change to the Characters screen".

### Task 8: Joining with or without a character

**Files:**
- Modify: `game/view/around/around.gd`, `game/view/connect_words.gd`
- Test: `game/tests/test_opening.gd`, `game/tests/test_steam_join.gd`, `game/tests/test_discord_join.gd`

**Interfaces:**
- Consumes: Tasks 3, 6, 7.
- Produces: `Around._waiting_join: Dictionary` (`{}` or `{"from": "discord"|"steam", "code": tidy code, "way":
  steam way}`), held in `Around` itself. `Around.NAME_FIRST := "Make your character, then press Join."`.

- [ ] **Step 1: Write the failing tests:**
  - `test_steam_join_with_no_character` (in `test_steam_join.gd`): empty folder, `on_steam_join` from the title →
    Characters screen in maker mode with a Join button and the NAME_FIRST notice; Done → loading "Finding your
    friends" by Steam, and `around._asked_token` is the made character's token (with no Steam in tests, `join_steam`
    itself returns early, so check `Around`).
  - `test_discord_join_with_no_character` (in `test_discord_join.gd`): the same by Discord, with the code kept.
  - `test_join_waits_on_the_characters_screen`: a Discord Join while in the list waits; Play as → it joins.
  - `test_cancel_drops_the_waiting_join`: maker mode for a join, Cancel → the title, and `_waiting_join == {}`.
  - `test_first_time_here_is_said`: with two characters, `_on_joined` with `Session.is_new_here` true says "First time
    here as Mia."; with one character it says nothing about it.
  - `test_not_friend_hints_at_other_characters`: with two characters, the NOT_FRIEND advice ends "You might be known
    there as another of your characters."
- [ ] **Step 2: Run** them and see them fail.
- [ ] **Step 3: Implement** to the spec's "Joining" section. Remove "You look how you did last time you were here."
  and `_looks_different`.
- [ ] **Step 4: Run** the three files: all pass.
- [ ] **Step 5: Commit** "Joining: a Join with no character makes one, then goes straight in".

### Task 9: Renaming everywhere

**Files:**
- Create: `game/rules/people.gd` (`class_name People`, static)
- Modify: `game/sim/homestead.gd` (`apply` case `"renamed"`; `rename_person(from, to)`), `game/net/session.gd`
  (`_let_in` renames; moves `_tokens`, `_places`, `_peer_of`), the host-only holders the spec lists (`Rescue`, `Crowd`,
  `Traffic`), `game/view/folks.gd`, `game/view/hiding.gd`, `game/view/land_sounds.gd`, `game/view/screen/overlay.gd`,
  `game/view/talk/talk.gd` (forget the old name on `renamed`), `game/view/around/around.gd` (the news)
- Test: `game/tests/test_rename.gd` (new), `game/tests/test_session.gd`

**Interfaces:**
- Produces:
  - `static func People.rename(state: Dictionary, from: String, to: String) -> void`: does nothing unless `from` is in
    `state.people` and `to` isn't. Rebuilds `people` in the same key order. Skips `prepping` and `served_by` when
    `from` is also a key of `state.staff`.
  - `Homestead.rename_person(from: String, to: String) -> void` (host): `change({"do": "renamed", "from": from,
    "to": to})` plus `today` and the host-only holders.
  - `Session._let_in`: when someone's back and the brought name isn't their name here, `wanted =
    Looks.unused_name(brought, other people + staff + applicant)`; if `wanted` differs, rename before `arrive()`.
  - News "%s is %s now." on every PC but the renamed player's.
  - `Opening.look_in(save)` and the save button show the name the character will have there: the character's own
    name, unless it's taken by someone else in that save (then `Looks.unused_name` of it, as the host would).
    Test `test_load_shows_the_name_youll_have` in `test_opening.gd`.

- [ ] **Step 1: Write the failing tests** in `test_rename.gd`:
  - `test_every_field_moves`: a `state` built by hand with "Zed" in every field the spec's list names (people, look
    name, contacts, phone swapped/rang/callers, heard, work key and `work[bench].jobs[].by`, heading, carrying,
    prepping, every `.by`, tuned_by, served_by, floors and walls drew/built, no_parking, regulars heard_by, report)
    → after `People.rename(state, "Zed", "Quill")` a deep search finds no "Zed" as a whole key or whole string value,
    and finds "Quill" in each place.
  - `test_twice_does_nothing`: applying the same rename again leaves `state` equal.
  - `test_key_order_is_kept`: `people.keys()` is `["Sam", "Quill", "Jo"]` after renaming the middle one.
  - `test_staff_with_the_same_name_is_left_alone`: a staff member "Zed" and a player "Zed": the staff member's
    `prepping` entry and `served_by` stay.
  - `test_whole_game_sweep` (with `hosting`/`joining` from a shared helper, or built in `test_session.gd`): three
    players plan, mark, hang lights, order, craft at a bench and by hand, hire, take a contact, carry, prep, sleep in
    a bed and sit, every one of these done through the real code (`world.request(...)`, `Session.ask`, or the
    Homestead and helper functions the game calls), never by writing names into `state` by hand, since the point is to
    find fields the list doesn't know; save; one leaves and comes back with a new name "Quill" → no "Zed" anywhere in the saved state,
    `today`, `tokens`, `places`, the host's `_spots`, `_swung`, `_came_late`, Crowd and Traffic; the save still passes
    `_is_usable`; the renamed player's crafting is still in `work` after hosting the save again.
  - In `test_session.gd`: `test_a_new_name_renames_everywhere` (replaces Task 3's keep-the-old-one test);
    `test_sam_2_stays_while_sam_is_taken`; `test_two_arrivals_in_one_step` (Sam renamed Samuel, then a friend arriving
    as "Sam" in the same step: call the host's `_hear_knock` for both before one host `step()`, or deliver both knocks
    before it steps → every PC's `state.people` equal to the host's); `test_reconnect_and_rename_leaves_no_ghost`;
    `test_a_late_joiner_gets_the_renamed_state`.
- [ ] **Step 2: Run** them and see them fail.
- [ ] **Step 3: Implement.** Re-check the spec's list against the code at the time of building (search for `"by"`,
  `by:` and `state.people` keys) and add anything new.
- [ ] **Step 4: Run** `test_rename.gd`, `test_session.gd`, then the full suite.
- [ ] **Step 5: Commit** "Renaming: a character renamed in the menu is renamed in every save it comes back to".

### Task 10: Docs, and seeing it in a game window

**Files:**
- Modify: `docs/code-map.md` (the characters file, tokens per character, `People.rename` and the rule that a new
  player-name field must be added to it), `docs/game-plan.md` Part 2 line "You make your character before you arrive,
  and can change anything later at a mirror." → characters on the title screen, clothes per save (Part 2 only; Part 1
  stays), `game/CHANGELOG.md` "Next version" (characters, the sign, renaming, and that old names and looks are brought
  in line the first time you come back).

- [ ] **Step 1: Write the docs.**
- [ ] **Step 2: In a game window** (side monitor, `--position 4640,90`, temporary `override.cfg` with
  `window/size/no_focus=true` and the test user dir): make two characters; New as one, play a little, quit; Load as the
  other (New here); rename the first, Load as it again; then two copies (`-- --copy=2`) joining one game, with one
  renamed in between and a third copy in the game. Screenshot each step into the notes folder.
- [ ] **Step 3: Commit** "Docs: characters".
