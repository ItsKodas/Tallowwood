# Build tray kinds Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Buildings tab shows one card per shape, and C cycles a shape's kind. Place and Take down become one switch on X. A "holding" card in the bottom-left corner shows what's picked.

**Architecture:**
- A new static helper, `PieceKinds`, knows which pieces are kinds of one shape and remembers the last pick per shape.
- `BuildTray` builds its Buildings cards from those shapes, swaps the Place and Take down buttons for a `PlaceSwitch`, and replaces its key-hint row with a `HoldingCard`.
- `BuildMode` handles C. `Main` tells the tray each frame what's held.

**Tech Stack:** Godot 4.8, GDScript, and the project's own test runner (`tests/run.gd`).

**Spec:** `docs/superpowers/specs/2026-12-18-build-tray-kinds-design.md`

## Global Constraints

- Shapes, in tray order and with their kinds in cycle order:
  - Floor = `timber_floor`, `stone_floor`.
  - Wall = `timber_wall`, `stone_wall`.
  - Window = `timber_window`, `stone_window`, `timber_glass_window`, `stone_glass_window`.
  - Door = `door`.
  - Serving window = `serving_window`.
- Shape names on the cards: "Floor", "Wall", "Window", "Door", "Serving window".
- `Things.PIECES` ids, costs and names don't change. Nothing new goes over the network or into saves.
- C does something only in build mode, while drawing a piece whose shape has more than one kind. Outside build mode, C still opens crafting.
- The pick per shape is a `static var`, as `BuildTray.category` is. It isn't saved.
- All words are pixel text, drawn with `Brush`/`Chunky` in the existing style. Never use a Godot `Label`.
- Test command, run from `game/`: `godot_console --headless --path . -s tests/run.gd`. Expected: the last line reports 0 failed.
- Test windows open with `--position 4640,90` and never take keyboard focus. Test saves go in their own folder. Close any Godot you start by its process id.

## Review Focus

1. **C pressed in the middle of a drag** (a wall line half drawn): the line in progress becomes the new kind, nothing is lost, and nothing is placed by the press. Task 2 tests this.
2. **The tray and the holding card disagree after C:** the tray card's lit chip, picture, count and cost must match what's in hand. Task 2 tests this.
3. **Move or Roof is on when X is pressed or the switch is clicked:** it goes to Take down, as X does now. Neither half of the switch is lit while Move or Roof is on. Task 3 tests this.
4. **The smallest window at every UI size:** the strip with the switch still fits across, and the holding card stays on screen above the tray without covering it. Tasks 3 and 4 extend `test_tray_fits_at_every_ui_size`.
5. **Plan side:** kinds, C and the holding card work in Plan as in Build. The card's count is the same "x N" the tray shows. Task 4 tests this.

---

### Task 1: PieceKinds and one card per shape

**Files:**
- Create: `game/view/screen/piece_kinds.gd`
- Modify: `game/view/screen/build_tray.gd` (`_whats`, `open_category`, `Tile`)
- Test: `game/tests/test_build_tray.gd`

**Interfaces:**
- Produces: `class_name PieceKinds`, all static:
  - `const SHAPES: Array`: `[{"name": "Floor", "kinds": [...]}, ...]`, in the Global Constraints order.
  - `static func kinds_of(piece: String) -> Array`: the kinds of its shape, or `[piece]` if it has no shape.
  - `static func shape_name(piece: String) -> String`
  - `static func next(piece: String) -> String`: the next kind in cycle order, wrapping round.
  - `static func picked(shape_index: int) -> String`: the remembered kind, the first kind by default.
  - `static func remember(piece: String) -> void`
- Produces on `BuildTray`:
  - `func choose_kind(piece: String) -> void`: remembers it and refreshes that shape's card. It doesn't emit `piece_picked`.
  - `Tile.what` is the card's picked kind. `Tile.kinds: Array` holds the kinds.
  - `Tile.chip_rect(i: int) -> Rect2` gives where chip `i` is drawn, for clicks and tests.

- [ ] **Step 1: Write the failing tests** in `test_build_tray.gd`:
  - `test_buildings_has_one_card_per_shape`:
    - The Buildings tab's `tiles().map(what)` is `["timber_floor", "timber_wall", "timber_window", "door", "serving_window"]` (after resetting the `PieceKinds` memory).
    - The Window card's `kinds.size()` is 4. The Door card's is 1.
  - `test_choosing_a_kind_changes_the_card`:
    - With `{"bricks": 5, "glass": 0}`, `tray.choose_kind("stone_glass_window")` leaves the Window card's `what` as `"stone_glass_window"`.
    - Its `parts()` equals `[{"item": "bricks", "text": "5/2", "is_short": false}, {"item": "glass", "text": "0/1", "is_short": true}]`.
    - Its `tooltip_text` contains "Stone glass window".
    - No `piece_picked` was emitted.
    - Reopening the tab keeps it.
  - `test_clicking_a_chip_picks_not_draws`:
    - A left click inside the Wall card's `chip_rect(1)` makes its `what` `"stone_wall"` and emits no `piece_picked`.
    - A click on the card's picture emits `piece_picked("stone_wall")`.
  - `test_piece_kinds_cycle`:
    - `PieceKinds.next("stone_glass_window") == "timber_window"`.
    - `next("door") == "door"`.
    - `kinds_of("crate") == ["crate"]`.
  - Update `test_counts_show_have_and_need` only if it breaks on the Buildings card order. It reads `timber_wall`, which is still the Wall card's default.
- [ ] **Step 2: Run the suite.** Expected: the new tests FAIL, because `PieceKinds` isn't declared.
- [ ] **Step 3: Implement `PieceKinds`, the shape cards and the chips.**
  - `_whats(BUILDINGS)` returns `PieceKinds.SHAPES.map(picked)`.
  - A card's drawn name is `shape_name`. Its tooltip keeps today's "%s: %s" with the kind's full name.
  - The chips sit in one row between the name and the cost row, one small square per kind, with the picked one lit (`Brush.LIGHT` edge). A card with one kind draws no chips and keeps its current height. Every Buildings card is the same height, so the row lines up.
  - A press inside a chip calls `choose_kind`. Anywhere else, the card emits as now.
  - Calling `PieceKinds.remember` and `refresh` is enough. Don't rebuild the row.
- [ ] **Step 4: Run the suite.** Expected: 0 failed, including `test_tray_fits_at_every_ui_size`.
- [ ] **Step 5: Commit** with the message "Build tray: one card per shape, with kind chips".

### Task 2: C cycles the kind in build mode

**Files:**
- Modify: `game/view/build_mode.gd` (`hear_key`)
- Modify: `game/view/hands.gd` (add `swap_piece`)
- Test: `game/tests/test_build_mode.gd`

**Interfaces:**
- Consumes: `PieceKinds.next`, `PieceKinds.kinds_of`, `BuildTray.choose_kind` (Task 1).
- Produces: `Hands.swap_piece(piece: String) -> void`. It sets `what` while `mode == DRAWING` and keeps the drag and the drafting shape as they are, unlike `start_drawing`, which calls `stop()`. Check that whatever the drafting preview caches about the piece (cost, look) is refreshed.

- [ ] **Step 1: Write the failing tests** in `test_build_mode.gd`:
  - `test_c_cycles_the_kind`:
    - In build mode, `pick("timber_wall", true)`, then `press(KEY_C)`: `hands.what == "stone_wall"`, `hands.mode == DRAWING`, and the tray's Wall card `what == "stone_wall"`.
    - `press(KEY_C)` again: `"timber_wall"`.
    - With `pick("timber_window", true)`, four presses come back to `"timber_window"` through the three others, in order.
  - `test_c_mid_drag_keeps_the_line`:
    - Start a wall drag as `test_build_clicks.gd` does (press without release).
    - `press(KEY_C)`, then release: the planned or built pieces are `stone_wall`, and there are as many as without the C.
  - `test_c_does_nothing_else`:
    - With `pick("door", true)`, C leaves `"door"`.
    - With a crate placing, C leaves it.
    - In Take down, C does nothing.
    - With nothing in hand, C doesn't open crafting (`main.panel == null`).
    - Outside build mode, C still opens crafting as before.
  - Change `test_turning_a_door`'s comment and keep its "R doesn't swap the wall for stone" check.
- [ ] **Step 2: Run the suite.** Expected: the new tests FAIL.
- [ ] **Step 3: Implement it.** In `hear_key`, `KEY_C`: if `_main.hands.mode == Hands.DRAWING` and `PieceKinds.kinds_of(_main.hands.what).size() > 1`, take the next kind, call `_main.hands.swap_piece(next)` and `_main.tray.choose_kind(next)`. Picking from the tray (`pick`) also calls `PieceKinds.remember`.
- [ ] **Step 4: Run the suite.** Expected: 0 failed.
- [ ] **Step 5: Commit** with the message "Build mode: C cycles a piece's kind, even mid-drag".

### Task 3: The Place/Take down switch

**Files:**
- Create: `game/view/screen/place_switch.gd`
- Modify: `game/view/screen/build_tray.gd` (tool rows, `set_tool`, `set_side`, `tool_button`, `_fit`)
- Test: `game/tests/test_build_tray.gd`

**Interfaces:**
- Produces:
  - `class_name PlaceSwitch extends BaseButton`, with:
    - `var on: String`: `BuildMode.PLACE`, `BuildMode.TAKE_DOWN` or `""`;
    - `var is_short: bool`, which shows icons instead of words;
    - `func flipped() -> String`: `PLACE` if `on == TAKE_DOWN`, else `TAKE_DOWN`, matching X.
  - It draws two halves with a knob on the lit half and an X key cap, in the ChunkyButton style.
  - On `BuildTray`: `func place_switch() -> PlaceSwitch` returns the one showing. `tool_button(tool)` is kept for `MOVE` and `ROOF` only.

- [ ] **Step 1: Write the failing tests** in `test_build_tray.gd`:
  - `test_place_switch`:
    - `tray.set_tool(BuildMode.PLACE)`: `place_switch().on == PLACE`.
    - A `pressed` emits `tool_picked(TAKE_DOWN)`.
    - `set_tool(TAKE_DOWN)`: `on == TAKE_DOWN`, and a press emits `PLACE`.
    - `set_tool(MOVE)`: `on == ""`, and a press emits `TAKE_DOWN`.
  - `test_plan_greys_move_roof_and_table_tops`: replace the `tool_button(TAKE_DOWN)` line with `not tray.place_switch().disabled`.
  - `test_tray_fits_at_every_ui_size` already covers the strip width. Leave it unchanged and make it pass.
  - In `test_build_mode.gd`, `test_x_flips_the_switch`: in build mode, X moves `place_switch().on` from PLACE to TAKE_DOWN and back.
- [ ] **Step 2: Run the suite.** Expected: the new tests FAIL.
- [ ] **Step 3: Implement `PlaceSwitch`.** Swap it into both tool rows, with a long version and a short version as now. Hook its press to `tool_picked.emit(flipped())`, and drop `TOOL_KEYS`.
- [ ] **Step 4: Run the suite.** Expected: 0 failed.
- [ ] **Step 5: Commit** with the message "Build tray: Place and Take down are one switch on X".

### Task 4: The holding card

**Files:**
- Create: `game/view/screen/holding_card.gd`
- Modify: `game/view/screen/build_tray.gd` (replace `_hint` with the card; keep `hint` as the keys array)
- Modify: `game/view/main.gd` (line ~324 and `_placing_keys`)
- Test: `game/tests/test_build_tray.gd`, `game/tests/test_build_mode.gd`

**Interfaces:**
- Consumes: `PieceKinds` (Task 1). The tray's `Tile` count rule: move it into `static func can_make(cost: Dictionary, has: Callable) -> int` on `BuildTray.Tile` and use it in both places.
- Produces:
  - `class_name HoldingCard extends Control`, with `func show_holding(what: String, keys: Array, has: Callable) -> void`. `what` is a piece id, a build id, `BuildMode.TAKE_DOWN`, or `""` for hidden.
  - Getters for tests: `name_text() -> String` and `make_text() -> String`.
  - `BuildTray.holding: String`, a setter that calls the card's `show_holding` with the current `hint` and `_has`.
  - `BuildTray.card() -> HoldingCard`.
- The card shows:
  - the picture (`BuildShot.of`, or the bin icon for Take down);
  - the full name (`Things.PIECES`/`Things.BUILDS` `.name`, or "Take down");
  - "x N", red at 0 and none for Take down;
  - then a row with the kind chips (when there's more than one kind) and the `hint` keys.
- It sits where `_hint` sits now: above the box, left edge on the box.
- `Main` sets `tray.holding` each frame: `hands.what` when `hands.mode` is DRAWING, PLACING, HANGING or MOVING; `TAKE_DOWN` when `build_mode.tool == TAKE_DOWN`; else `""`. For MOVING, use the moved build's `what`, whatever `hands` holds for it.
- `_placing_keys` adds `[{"key": "C"}, {"words": "Kind"}]` when drawing a piece with more than one kind.

- [ ] **Step 1: Write the failing tests:**
  - `test_holding_card` in `test_build_tray.gd`, with `{"bricks": 4}`:
    - `tray.holding = "stone_wall"`: the card is visible, `name_text() == "Stone wall"` and `make_text() == "x2"`.
    - `holding = "crate"`: "Crate", with the crate's count.
    - `holding = BuildMode.TAKE_DOWN`: "Take down" and `make_text() == ""`.
    - `holding = ""`: hidden.
    - Add a check to `test_tray_fits_at_every_ui_size`: with `holding = "stone_glass_window"`, the card's rect is inside the window and above the box.
  - In `test_build_mode.gd`, `test_turning_and_placing_freely`: change "no turning hint for a wall" to expect `hint_words() == "C Kind"`. After B closes, `hint == []` and the card is hidden.
  - `test_holding_follows_c`:
    - `pick("timber_wall", true)`, C, then a frame: the card's `name_text() == "Stone wall"`.
    - In Plan (`set_side(false)`), the same.
- [ ] **Step 2: Run the suite.** Expected: the new tests FAIL.
- [ ] **Step 3: Implement the card and wire `Main`.**
- [ ] **Step 4: Run the suite.** Expected: 0 failed.
- [ ] **Step 5: See it in the game.**
  - Launch from the worktree on the side monitor with a test save folder.
  - In build mode, check:
    - the 5 cards;
    - a chip click;
    - C while drawing walls and windows;
    - X and clicks on the switch;
    - the holding card for a wall, a crate and Take down.
  - Take a screenshot.
- [ ] **Step 6: Add a line to `game/CHANGELOG.md` under the version in progress, then commit** with the message "Build mode: a holding card shows what's picked and how many I can build".
