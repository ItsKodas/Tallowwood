# Making Food by Hand Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Players make food at the prep table through a three-step board in a strip along the bottom of the screen (chop, put
together, pack) instead of waiting out an 8-second bar. Staff keep their bar.

**Architecture:** The host keeps lots as now in `state.prepping`. A player's lot is "by hand": it has no timer, it finishes on
a `prep_done` request, and it ends by itself after a minute. The board runs only on the player's PC. Its rules live in a
plain class, `PrepSteps`, with no drawing. `PrepBoard` draws it and turns the mouse into its calls. `PrepStrip` holds the dish
list, the board and the buttons. Friends see the player's character chop, through the existing work movement.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`:
`godot_console --headless --path game -s tests/run.gd -- res://tests/<file>.gd`.

**Spec:** `docs/superpowers/specs/2026-12-18-hands-on-prep-design.md`

## Global Constraints

- All on-screen words are pixel letters (`Chunky.label`, `Brush.write`), in Australian English, with no smooth fonts.
- The art is chunky pixel pictures from text, like `IconPictures`, using the palette's colors (`view/palette.gd`,
  `IconPictures.COLORS`).
- Staff are unchanged: a 12-second bar (`Dishes.PREP_SECONDS * Dishes.STAFF_SLOWER`).
- Every step is one click, one hold or one drag. There's no aiming at small things, no shaking, no grades, no timers and no
  failing.
- Practised, a lot takes about 4 to 5 seconds. `Dishes.HAND_SECONDS = 2.5` is the host's floor, and
  `Dishes.HAND_LONGEST = 60.0` is when a forgotten lot ends.
- Nothing is taken from storage until the lot finishes.
- Don't touch the phone or storage code (another session is changing it). Keep edits to `Kitchen._finish` and
  `Main._place_panel` small.
- Test windows use `--position 4640,90` with an untracked `game/override.cfg` (`[display] window/size/no_focus=true`). Test
  saves set `Session.folder` to their own folder. Close any Godot you start by its process id.

## Review Focus

1. **A finish arriving after the lot was stopped:** a stopped lot, a different dish, or another table. Expected: refused
   quietly with `Homestead.NONSENSE`, and nothing is made. (Task 1 test `test_a_stale_finish_does_nothing`)
2. **The strip open while the host says no at the start** (someone else at the table, missing produce, no fridge). Expected:
   the board empties back to the list and the reason shows once. (Task 4 test `test_a_refused_start_goes_back_to_the_list`)
3. **Constant refreshes:** with ten players, `refresh()` runs many times a second. Expected: the board keeps its cuts and
   packs. (Task 4 test `test_refresh_keeps_the_board`)
4. **Keep going runs out:** after a lot, there's not enough for another. Expected: the plates go in, and the strip goes back to
   the list with no warning. (Task 1 test `test_again_stops_quietly_when_short`, and Task 4's handling of a missing job)
5. **Walking away with the strip open:** expected to stop quietly, with no "You walked away" warning, because the strip closes
   first and sends `stop_prep`. (Task 5 test `test_walking_off_closes_the_strip_quietly`)

---

### Task 1: The host side of a lot made by hand

**Files:**
- Modify: `game/rules/dishes.gd` (constants)
- Modify: `game/sim/kitchen.gd` (`prep`, `step`, new `prep_done`)
- Modify: `game/sim/homestead.gd` (request routing near `"prep":`)
- Modify: `game/tests/test_kitchen.gd` (tests that waited out a player's 8 seconds)
- Create: `game/tests/test_prep_by_hand.gd` (uses `tests/kitchen_land.gd`)

**Interfaces:**
- Produces:
  - `Dishes.HAND_SECONDS := 2.5` and `Dishes.HAND_LONGEST := 60.0`
  - A player's job: `{id: int, dish: String, by_hand: true, took: float, lot: int}`, plus `done: true` and `again: bool` once
    a finish is held
  - Staff jobs keep `{id, dish, left, of}`
  - `Kitchen.prep_done(name: String, id: int, dish: String, again: bool) -> String`
  - Request `"prep_done"` with args `{id: int, dish: String, again: bool}`
  - `lot` goes up by one each time `again` starts the next lot for the same person; a fresh `prep` starts at 1

- [ ] **Step 1: Write the failing tests** in `game/tests/test_prep_by_hand.gd` (`extends "res://tests/kitchen_land.gd"`).
  Each starts with `kitchen()`:
  - `test_a_players_lot_waits_for_them`: `prep` garden salad, `drive(20.0)`. Expect the fridge to hold 0 salads,
    `state.prepping[SAM].by_hand == true`, and `took` to be about 20.
  - `test_finishing_makes_it`: `prep`, `drive(3.0)`, then `prep_done {id: table, dish: "garden_salad", again: false}` returns
    "". Expect 5 salads in the fridge, `prepping` empty, and lettuces down from 4 to 3.
  - `test_an_early_finish_waits_for_the_floor`: `prep`, `drive(1.0)`, `prep_done` returns "", and there are still 0 in the
    fridge. After `drive(1.6)` there are 5.
  - `test_a_stale_finish_does_nothing`: with no lot, `prep_done` returns `Homestead.NONSENSE`. With a lot of garden salad,
    `prep_done` for `"fruit_cup"`, or for another table's id, also returns `NONSENSE`, and nothing is made.
  - `test_a_forgotten_lot_ends`: `prep`, `drive(61.0)`. Expect `prepping` empty, with nothing made or used.
  - `test_walking_away_loses_nothing`: `prep`, move SAM's `_spots` to `Vector2(30, 20)`, `drive(1.0)`. Expect `prepping`
    empty and lettuces still 4.
  - `test_again_starts_the_next_lot`: `prep`, `drive(3.0)`, `prep_done` with `again: true`. Expect 5 in the fridge,
    `prepping[SAM].lot == 2`, and `took` near 0.
  - `test_again_stops_quietly_when_short`: give only one of each produce, then do the same. Expect 5 in the fridge and
    `prepping` empty.
  - `test_asking_twice_is_harmless`: two `prep` requests in a row both return "", and `lot` is still 1.
  - `test_staff_still_wait_out_the_bar`: hire a prep staff member at the table, as `tests/test_staff.gd` does. Their job has
    `left` and no `by_hand`. After 12.1 s of their lot, the salads are in.
  - `test_a_player_bumps_staff`: as `test_staff.gd`'s existing bump test, but by hand. The player's lot is by hand, and the
    staff member's lot is gone.

- [ ] **Step 2: Run them and see them fail**
  Run: `godot_console --headless --path game -s tests/run.gd -- res://tests/test_prep_by_hand.gd`
  Expected: failures. `prepping` has `left`, not `by_hand`, and `prep_done` is `NONSENSE` as an unknown request.

- [ ] **Step 3: Implement**
  - `Kitchen.prep`: is_staff keeps `{left, of}`. A player gets `{id, dish, by_hand: true, took: 0.0, lot: 1}`. If the player
    already has a lot of the same dish at the same table, return "" without changing it.
  - `Kitchen.step`:
    - The distance check stays.
    - A by-hand job adds `seconds` to `took`.
    - Once `took > Dishes.HAND_LONGEST`, call `_stop(name, "")`.
    - When `job.get("done", false)` and `took >= Dishes.HAND_SECONDS`, call `_finish_by_hand(name, job)`.
    - Jobs with `left` count down as now.
  - `Kitchen.prep_done`:
    - Refuse with `NONSENSE` unless the player has a by-hand job matching `id` and `dish`.
    - If `took < HAND_SECONDS`, set `done = true` and `again` on the job (through `home.change` `prepping`, so clients see it),
      then return "".
    - Otherwise call `_finish_by_hand`.
  - `_finish_by_hand(name, job)`:
    - Calls `_finish(name, job)` unchanged.
    - If `job.again` and the person no longer has a job, calls `prep(name, job.id, job.dish)`.
    - If that returns "", it sets the new job's `lot` to `job.lot + 1`.
    - If `prep` fails, it does nothing more (quiet).
  - Route `"prep_done"` in `Homestead.request` with `_are(args, {"id": TYPE_INT, "dish": TYPE_STRING, "again": TYPE_BOOL})`.
  - In `test_kitchen.gd`, `test_making_a_salad` and anything else that waits out a player's 8 seconds now calls `prep_done`
    after `drive(3.0)`. Keep what each test checks.

- [ ] **Step 4: Run the kitchen, staff and new tests, and see them pass**
  Run them one after another: `res://tests/test_prep_by_hand.gd`, `res://tests/test_kitchen.gd` and
  `res://tests/test_staff.gd`.
  Expected: `N passed, 0 failed` for each.

- [ ] **Step 5: Commit** with the message "Kitchen: players finish a lot by hand; staff keep the bar".

### Task 2: The board's rules (`PrepSteps`)

**Files:**
- Create: `game/view/panels/prep_steps.gd` (`class_name PrepSteps extends RefCounted`)
- Create: `game/tests/test_prep_steps.gd`

**Interfaces:**
- Produces, in board coordinates from (0, 0) at top left to (1, 1) at bottom right:
  - `const CUTS := 4`
  - `const TOSS_SECONDS := 0.9`
  - `const GESTURES := {"garden_salad": "toss", "salad_sandwich": "stack", "pumpkin_wrap": "roll", "fruit_cup": "spoon"}`
  - `const LAYERS := ["bread", "lettuce", "tomato", "bread"]`
  - `const ROW_Y := 0.78`: the row of plates (and fruit cups) sits along y = 0.78, from x = 0.08 to 0.92
  - `var dish: String`, `var plates: int`, `var step: int`: 0 chop, 1 put together, 2 pack, 3 done
  - `var cuts: int`, `var together: float` (0 to 1), `var filled: Array[bool]` (spoon), `var packed: Array[bool]`
  - `func _init(for_dish: String, many: int)`
  - `func press(at: Vector2) -> Array[String]`, `func drag_to(at: Vector2) -> Array[String]`, `func release() -> void` and
    `func hold(seconds: float) -> Array[String]`. Each returns what happened, for sounds and pictures, from: `"cut"`,
    `"layer"`, `"toss"`, `"roll"`, `"fill"`, `"pack"`, `"next"` (a step finished) and `"done"`.
  - `func plate_x(i: int) -> float`: the middle of plate `i` along the row
  - `func is_done() -> bool`
  - `func words() -> String`: the line of words for the step. "Click to chop", "Hold down to toss", "Click to stack",
    "Drag up to roll", "Drag along to spoon it in", "Drag along to pack them" and "Into the fridge".

- [ ] **Step 1: Write the failing tests** in `game/tests/test_prep_steps.gd` (`extends RefCounted`, with `func test_x(t)` as in
  other test files):
  - `test_four_clicks_chop_anything`: for each of the four dishes, four `press` calls anywhere on the board leave `step == 1`.
    The fourth returns `"cut"` and `"next"`.
  - `test_toss_is_a_hold`: salad after chopping. `press` on the board then `hold(0.5)` leaves `step == 1` with `together` near
    0.55. A further `hold(0.4)` leaves `step == 2`. A `release` partway keeps `together`.
  - `test_stack_drops_layers_in_order`: sandwich. Four presses after chopping give `"layer"` each time, then `step == 2`.
  - `test_roll_is_a_drag_up`: wrap. `press(Vector2(0.5, 0.9))` then `drag_to(Vector2(0.5, 0.2))` reaches `step == 2`. A drag
    down does nothing. Stopping halfway and pressing again carries on from halfway.
  - `test_spoon_and_pack_follow_the_pointer`: fruit cup, 8 plates. Press at the left of the row and drag to the right at
    `ROW_Y`: every cup fills (`"fill"` × 8), then `step == 2`. The same drag again packs them all, then `step == 3`, with
    `is_done()` true and `"done"` returned.
  - `test_pack_a_few_at_a_time`: salad with 5 plates. Dragging over the first two packs two, a fresh drag over the rest packs
    the rest, and plates already packed don't pack again.
  - `test_presses_off_the_row_do_nothing_when_packing`: `press(Vector2(0.5, 0.1))` in the pack step packs nothing.
  - `test_words_for_every_step`: `words()` is never empty for any dish at any step.

- [ ] **Step 2: Run, and see it fail** (PrepSteps doesn't exist)
  Run: `godot_console --headless --path game -s tests/run.gd -- res://tests/test_prep_steps.gd`

- [ ] **Step 3: Implement `PrepSteps`**
  - A plate (or cup) is under the pointer when `abs(at.x - plate_x(i)) <= 0.5 / plates` and `abs(at.y - ROW_Y) <= 0.2`.
  - Roll progress is `max(together, (start_y - at.y) / 0.6)`, measured from where this drag's press began.
  - Every step changes as soon as its input lands, so the view can animate behind it and the next input already counts.

- [ ] **Step 4: Run, and see it pass**

- [ ] **Step 5: Commit** with the message "Prep board rules: chop, put together and pack for the four dishes".

### Task 3: Pictures for the board (`PrepPictures`)

**Files:**
- Create: `game/view/screen/prep_pictures.gd` (`class_name PrepPictures extends RefCounted`)
- Create: `game/tests/test_prep_pictures.gd`

**Interfaces:**
- Produces:
  - `const PICTURES := {name: text}` for every name below, drawn in `IconPictures.COLORS` letters, with `.` see-through
  - `static func texture(name: String) -> ImageTexture`, through `Icons.make` with its dark edge, kept like `Icons._kept`
- Pictures:
  - Pieces: `"pieces_lettuce"`, `"pieces_tomato"`, `"pieces_radish"`, `"pieces_pumpkin"`, `"pieces_strawberry"` and
    `"pieces_pineapple"`
  - The board: `"board"`, a 24 × 14 cutting board, and `"knife"`
  - Salad: `"bowl"`, `"bowl_full"`, `"bowl_lid"`
  - Sandwich: `"slice_bread"`, `"layer_lettuce"`, `"layer_tomato"`, `"sandwich"`, `"sandwich_paper"`
  - Wrap: `"wrap_flat"`, `"wrap_rolled"`, `"wrap_bag"`
  - Fruit cup: `"cup"`, `"cup_full"`, `"cup_lid"`
  - The end: `"fridge"` and `"docket"`
- Whole produce uses the existing `Icons.texture(item)`.

- [ ] **Step 1: Write the failing test**: `test_every_picture_is_rectangular_and_known` checks that every row of each picture
  is the same length, that every letter is a key in `IconPictures.COLORS` or `.`, and that `texture(name)` isn't null for
  each name in the list above.
- [ ] **Step 2: Run, and see it fail**
- [ ] **Step 3: Draw them.** Pieces are about 7 × 5. Plates and cups are 11 × 9, readable at 3 to 4 screen pixels a dot. Keep
  the warm dusk palette. Paper is cream (`w`) with tape (`y`). Bags are brown (`t`/`b`). Lids are pale grey (`s`).
- [ ] **Step 4: Run, and see it pass**
- [ ] **Step 5: Commit** with the message "Prep board pictures".

### Task 4: The strip (`PrepStrip` and `PrepBoard`)

**Files:**
- Create: `game/view/panels/prep_board.gd` (`class_name PrepBoard extends Control`)
- Create: `game/view/panels/prep_strip.gd` (`class_name PrepStrip extends ChunkyPanel`, `signal closed`, `var id: int`)
- Delete: `game/view/panels/prep_panel.gd` and its `.uid`
- Create: `game/tests/test_prep_strip.gd`

**Interfaces:**
- Consumes: `PrepSteps` (Task 2), `PrepPictures.texture` (Task 3), the request `"prep_done"` (Task 1) and the job's `lot`
  (Task 1)
- Produces:
  - `PrepStrip.new(build_id: int)`
  - `PrepStrip.refresh() -> void`, which is cheap and never rebuilds the board for the same `lot`
  - `PrepStrip.steps: PrepSteps` (null while choosing)
  - `PrepStrip.HIGH := 190.0`, the strip's height in screen pixels before UI scale
  - `PrepBoard.steps: PrepSteps`
  - `signal PrepBoard.happened(words: Array[String])`
  - `PrepBoard.feed_press/feed_drag/feed_release(at_pixels: Vector2)`, for tests and `_gui_input`

- [ ] **Step 1: Write the failing tests** in `game/tests/test_prep_strip.gd`. Build a `PrepStrip` on a kitchen land, as the
  `*_screen` tests set up `Session`: host, `Session.folder = "user://prep_tests/"`, a table, a fridge and produce.
  - `test_picking_a_dish_starts_the_board`: pressing the garden salad's Make button gives `steps.dish == "garden_salad"` and
    `state.prepping[me].by_hand`.
  - `test_a_whole_lot_by_hand`: drive the board with `feed_press` and `feed_drag` through chop, toss (using `steps.hold`
    through the board's `_process`) and pack. Then step the session 3 s. Expect 5 salads in the fridge, and `steps` to have
    a fresh board for `lot` 2 if there's enough, or null.
  - `test_refresh_keeps_the_board`: cut twice, call `refresh()` 50 times, and `steps.cuts` is still 2.
  - `test_a_refused_start_goes_back_to_the_list`: with the fridge removed, pressing Make leaves `steps == null` after the
    answer.
  - `test_closing_stops_the_lot`: start, then emit `closed` through the Done button. `state.prepping` is empty.
- [ ] **Step 2: Run, and see it fail**
- [ ] **Step 3: Implement**
  - The strip is a row of three parts:
    - **Left, about 26% of the width:** the dish list. Each line has the dish icon, its name and the plates it makes, a
      small line of what it takes, and a Make button. Lines are faint when `Homestead.has_of` (as `CraftPanel` counts) says
      something's short. Counts are taken when the strip opens and after each `made_dish`, not on every refresh. While a lot
      is going, the list is faint and its buttons do nothing.
    - **Middle:** the step titles "1 Chop · 2 Put together · 3 Pack" (the lit one in `PlainLook.HIGHLIGHT`), then the board,
      then the words line.
    - **Right:** the fridge picture and the plate count, with Stop and Done buttons under it.
  - `PrepBoard` draws, by `steps.step`:
    - **Chop:** whole produce with pencil ticks (`IconPictures` cream, 1 dot wide). The knife comes down for 0.12 s on each
      cut, and the pieces pile to the left.
    - **Together:** the gesture's pictures. The bowl jiggles while held. Sandwich layers drop in, with the docket clipped at
      the top right listing `LAYERS`. The wrap rolls by `together`. The cups fill.
    - **Pack:** the row of plates, each closing as it's packed, with a 1-dot sticker of the player's name under each packed
      one (`Brush.write` at a small size).
    - **Done:** the row slides right into the fridge over 0.25 s.
    - Step changes slide the old pieces aside over 0.2 s, while input already counts for the new step.
  - Mouse: left press → `press`, motion with the button held → `drag_to`, release → `release`. Every frame the button is held
    on the board in the toss step, `hold(delta)`. Pixels become board coordinates through the board's rect.
  - Sounds, through `happened` → the strip → `Main`'s sounds (`Sounds.play` as in `_sounds.play`):
    - `cut` → `chop`, quieter
    - `layer` → `put_leafy`
    - `toss` → `leaves`, while held, quiet
    - `roll` → `cloth`
    - `fill` → `put_leafy`
    - `pack` → `press` for salad and fruit cup lids, `cloth` for paper
    - `done` → `finished`
    - Pass the sound player into the strip as a `Callable` `play: Callable` so tests can stub it.
  - Talking to the host:
    - Make sends `prep {id, dish}` and sets up `steps` at once.
    - When `steps.is_done()`, send `prep_done {id, dish, again: true}` once.
    - `refresh()` reads `Session.state.prepping.get(Session.me)`:
      - A job with a new `lot` → a fresh `PrepSteps`.
      - No job, while the board is done → back to the list after the slide.
      - No job, while the board isn't done → back to the list.
    - On `Session.answered` for `"prep"` with a reason → back to the list. Main already shows the reason.
    - Stop sends `stop_prep`.
    - `closed` (Done, Esc or walking off) sends `stop_prep` if a lot is going.
- [ ] **Step 4: Run, and see it pass**
- [ ] **Step 5: Commit** with the message "Prep strip: make food by hand along the bottom of the screen".

### Task 5: The strip in the game, and the character at work

**Files:**
- Modify: `game/view/main.gd`:
  - `_open` for `prep_table` → `PrepStrip`
  - `_place_panel` gets its own early branch for `PrepStrip`
  - The `"prepping"` change and the `made_dish` refresh
  - `folks.work` while I'm prepping
- Modify: `game/net/messages.gd`: append `"knife"` to the end of `WORK`, so old indexes stay the same
- Modify: `game/view/moves.gd` (a `"knife"` swing) and `game/view/person_look.gd` (a small knife in `TOOLS` and `_make_tool`)
- Test: extend `game/tests/test_prep_strip.gd`, or add a `Main` screen test, following `test_off_hand_screen.gd`

**Interfaces:**
- Consumes: `PrepStrip` (Task 4)

- [ ] **Step 1: Write the failing tests**
  - `test_the_strip_sits_along_the_bottom`: open the prep table in `Main`. The panel is a `PrepStrip`, its bottom edge is at
    `hud.top_of_bar()` minus a margin, and it's centred.
  - `test_walking_off_closes_the_strip_quietly`: start a lot, move me 3 tiles away, and step. The panel is closed,
    `prepping` is empty, and no `MOVED_AWAY` news shows.
  - `test_im_seen_chopping`: while I have a by-hand lot, the work I send through `Session.move` is `"knife"`. Without one,
    it isn't.
- [ ] **Step 2: Run, and see it fail**
- [ ] **Step 3: Implement**
  - The strip is as wide as `min(size.x - 2 * Hud.MARGIN, 1100)`, sits at `hud.top_of_bar() - strip height - Hud.MARGIN`,
    and is centred. It closes when I'm further than `Homestead.REACH + 0.4` from the table, as panels do now.
  - `folks.work = "knife"` and `folks.pace = 0.45` each frame while `Session.state.prepping` has me and nothing else is
    working.
  - The knife swing is short chops low in front, with the left hand steadying on the board, like the hammer's left hand. It
    lands with a quiet `chop` for friends, through the same landing as other swings, at about 0.35 of the usual volume.
- [ ] **Step 4: Run the strip, kitchen, staff and screen tests, and see them pass**
- [ ] **Step 5: Commit** with the message "The prep strip in the game, and chopping at the table".

### Task 6: The whole suite, and seen in the game

- [ ] **Step 1:** Run the full suite headless: `godot_console --headless --path game -s tests/run.gd` → `0 failed`.
- [ ] **Step 2:** Try it in a window on the side monitor, with `--position 4640,90`, a temporary untracked `override.cfg`
  and a try-out script in the scratchpad that hosts a game in its own folder. The script puts down a prep table, a fridge,
  a counter and produce. Make each of the four dishes and take screenshots of each step. Fix what looks wrong.
- [ ] **Step 3:** Close the Godot you started, by its process id.
- [ ] **Step 4: Commit** any fixes.
