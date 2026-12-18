# Cut quality trial Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Each chop on the prep board is rated Spot on, Near enough or Bit off by how close it lands to a pencil tick, and
feeds a fake Cook level bar that lasts until the game closes, only in copies run from the project folder.

**Architecture:** PrepSteps (rules, no drawing) learns each food's marks and span from the board, records where each cut
landed and says a rating word beside "cut". A new CookTrial file holds the static XP, the level sums, whether the trial is
on, and the bar Control. PrepBoard draws the bigger foods, ticks, real gaps and pop-ups. PrepStrip puts the bar in the title
row and feeds rating words to CookTrial.

**Tech Stack:** Godot 4.8 GDScript; tests run from `game/` with
`godot_console --headless --path . -s tests/run.gd -- res://tests/<file>.gd`.

**Spec:** `docs/superpowers/specs/2026-12-18-cut-quality-design.md`

## Global Constraints

- Rating words and XP: "spot_on" 10, "near_enough" 7, "bit_off" 4. Shown as "Spot on", "Near enough", "Bit off".
- Spot on: within a quarter of the gap between marks; Near enough: within half; otherwise Bit off.
- Rated against the nearest mark of that food not yet cut. A cut is never refused; its x is kept on the food's span.
- Levels start at 1; level 2 at 50 XP; each level after takes 25 more than the last (50, 75, 100 ...).
- Level-up line: "Cook N" and "Getting the hang of it", about 1 second. No "!", no "+XP" numbers, no new sounds.
- XP is a static: outlives the strip, never saved, never sent to the host. Tests reset it.
- On only when not an exported build: `not OS.has_feature("template")`, with a static override for tests.
- When the trial is off, the board and strip look and behave exactly as on main today.
- Whole foods drawn twice as big while waiting to be chopped (trial on). Strip stays 190 high.
- All words on screen are pixel letters (Brush). Test windows: side monitor, never focused.

## Review Focus

- A cut past the food's edge, or in its slot but off the picture: kept on the span, rated Bit off, gap drawn on the food.
- Halving a food first: rated against the nearest unused mark, so the middle cut can be Spot on.
- Two cuts closest to the same mark: the second rates against the next nearest unused mark, never the used one.
- The strip closed and opened again mid-session: the bar shows the same XP and level.
- The trial off: no ticks, pop-ups, bar or bigger foods; gaps at the old even spots.

---

### Task 1: Rules rate each cut

**Files:**
- Modify: `game/view/panels/prep_steps.gd`
- Create: `game/tests/test_cut_quality.gd`

**Interfaces:**
- Produces: `PrepSteps.SPOT_ON := 0.25`, `NEAR_ENOUGH := 0.5`; `var marks: Array` (per food, an Array[float] of CUTS board
  x's, set by the board; when empty, defaults evenly across `food_x(i) ± 0.05`); `var spans: Array` (per food, Vector2(left,
  right) board x; default `food_x(i) ± 0.05`); `var cut_spots: Array` (per food, Array[float] of where each cut landed);
  `var last_cut := -1`; `func marks_of(i: int) -> Array`; `func span_of(i: int) -> Vector2`; `func rate(i: int, x: float)
  -> String` (pure, doesn't mark anything used). `press` in CHOP appends "cut" then the rating word. `cuts` stays a count.

- [ ] **Step 1: Write the failing tests** in `test_cut_quality.gd` (reset nothing here; rules only):
  `test_a_cut_on_its_mark_is_spot_on` (press at `marks_of(0)[0]` → said has "cut" and "spot_on"; `cut_spots[0] == [that x]`),
  `test_ratings_by_distance` (gap g = marks[1]-marks[0]; offsets 0.2g → spot_on, 0.4g → near_enough, 0.7g past the outer
  mark → bit_off), `test_halving_first_is_spot_on` (first press at the middle mark → spot_on),
  `test_a_used_mark_is_not_aimed_at_again` (two presses on mark 0 → second rates against mark 1 → not spot_on),
  `test_a_cut_off_the_food_is_kept_on_it` (press inside the slot but past `span_of(0).y` → bit_off, cut spot == span.y),
  `test_cuts_still_count` (`cuts == [CUTS, 0, ...]` after three presses on food 0, as before),
  `test_board_marks_are_used` (set `marks[0] = [0.1, 0.12, 0.14]`, press 0.12 → spot_on).
- [ ] **Step 2: Run** `godot_console --headless --path . -s tests/run.gd -- res://tests/test_cut_quality.gd`.
  Expected: FAIL (no `marks_of`).
- [ ] **Step 3: Implement** in `prep_steps.gd`: `_used: Array` of per-food bools; `press` CHOP branch clamps x to the span,
  finds the nearest unused mark, rates, marks it used, appends to `cut_spots`, sets `last_cut`. Update the file's header
  comment with the new words.
- [ ] **Step 4: Run** the new file, then `test_prep_steps.gd` and `test_prep_strip.gd`. Expected: all pass.
- [ ] **Step 5: Commit** "Prep board rules: each cut lands where it's clicked and is rated against the nearest mark".

### Task 2: CookTrial keeps the fake XP and draws the bar

**Files:**
- Create: `game/view/panels/cook_trial.gd` (`class_name CookTrial extends Control`)
- Modify: `game/tests/test_cut_quality.gd`

**Interfaces:**
- Produces: `const XP := {"spot_on": 10, "near_enough": 7, "bit_off": 4}`, `const FIRST := 50`, `const MORE := 25`,
  `const WORDS := {"spot_on": "Spot on", "near_enough": "Near enough", "bit_off": "Bit off"}`; `static var xp := 0`;
  `static var forced := -1` (-1 follows the build, 0 off, 1 on); `static func is_on() -> bool`; `static func level() -> int`;
  `static func level_at(total: int) -> int`; `static func into_level() -> int`; `static func needed() -> int`;
  `static func add(word: String) -> bool` (true when the level went up); `static func reset() -> void`;
  instance `func shout() -> void` (shows "Cook N  Getting the hang of it" for `SHOUT := 1.0` s); the instance draws
  "Cook N", a pencil-outlined bar filled `into_level()/needed()`, and a faint "trial", fitting the title row's height.

- [ ] **Step 1: Failing tests:** `test_levels` (`level_at(0)==1, level_at(49)==1, level_at(50)==2, level_at(124)==2,
  level_at(125)==3, level_at(225)==4`), `test_add_says_when_the_level_goes_up` (reset; five spot_on → false x4, then true on
  the fifth; `xp == 50`), `test_xp_outlives_a_bar` (reset; add; free a CookTrial instance; new instance; `xp` unchanged),
  `test_the_trial_is_on_from_the_project` (`forced = -1` → `is_on()` true when tests run from the project; `forced = 0` →
  false; restore).
- [ ] **Step 2: Run** the file. Expected: FAIL (no CookTrial).
- [ ] **Step 3: Implement** `cook_trial.gd`. Unknown words in `add` give 0 XP and false.
- [ ] **Step 4: Run** the file. Expected: PASS.
- [ ] **Step 5: Commit** "Cook trial: fake XP and a level bar that last until the game closes".

### Task 3: The board draws the trial

**Files:**
- Modify: `game/view/panels/prep_board.gd`
- Modify: `game/tests/test_cut_quality.gd`

**Interfaces:**
- Consumes: Task 1's `marks`, `spans`, `cut_spots`, `last_cut`, rating words; Task 2's `CookTrial.is_on()`, `WORDS`.
- Produces: `const FOOD_BIG := 2.0`, `const POP := 0.5`; `var popups := {}` (food index → `{word, t}`); `func
  measure_food() -> void` (fills `steps.marks` and `steps.spans` from each food icon's visible columns at the drawn size,
  each mark on a whole column; called from `feed_press` before `steps.press`, next to setting `shape`).

- [ ] **Step 1: Failing tests** (board not in a tree, so `_dot()` is 6.0; set `board.size = Vector2(420, 112) * 3`):
  `test_marks_sit_on_the_food` (after `measure_food`, every mark of every food is inside its span, the span is inside the
  food's slot, and marks are increasing), `test_a_rated_cut_pops_up_over_its_food` (feed_press on a mark → `popups` has
  that food with "spot_on"; a second cut on the same food replaces it), `test_popups_fade` (`_process(POP + 0.01)` →
  `popups` empty), `test_nothing_when_the_trial_is_off` (`CookTrial.forced = 0`; feed_press → `popups` empty; restore).
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement:** when on, whole foods in CHOP draw at `FOOD_BIG` (add a scale to `_texture`), ticks in `PENCIL`
  at the top and bottom edges at each mark (they stay after the cut), gaps at `cut_spots` snapped to whole columns, the
  knife clamped to the span with its blade column at the mouse, pop-ups in Brush pixel letters above the food (yellow,
  white, soft grey), rising and fading over `POP`, kept inside the board. When off, draw exactly as on main.
- [ ] **Step 4: Run** the new file and `test_prep_steps.gd`. Expected: PASS.
- [ ] **Step 5: Commit** "Prep board: bigger foods with pencil ticks, gaps where you cut, and how each cut went".

### Task 4: The strip shows the Cook bar

**Files:**
- Modify: `game/view/panels/prep_strip.gd`
- Modify: `game/tests/test_prep_strip.gd`

**Interfaces:**
- Consumes: Task 2's CookTrial (`add`, `shout`, `is_on`); rating words from the board's `happened` signal.
- Produces: `var cook: CookTrial` (null when off), placed at the right end of the title row after an expanding spacer.

- [ ] **Step 1: Failing tests** in `test_prep_strip.gd`: `test_a_rated_cut_fills_the_cook_bar` (reset; pick salad; feed a
  press on a mark → `CookTrial.xp` grew by that rating's XP), `test_the_cook_bar_keeps_its_xp_across_visits` (xp after
  closing and making a new strip is the same, and the new strip's `cook` shows that level), `test_chopping_asks_the_host_
  nothing_new` (after chopping every food, `kitchen.land.take_changes()` has nothing that wasn't there before the trial:
  compare with the trial forced off), `test_no_bar_when_the_trial_is_off`. Reset `CookTrial` in `_end`.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement:** add the bar when on; in `_heard`, for a rating word call `CookTrial.add` and `cook.shout()` on a
  level-up. No new sounds.
- [ ] **Step 4: Run** `test_prep_strip.gd` and `test_prep_strip_screen.gd` (the strip still sits where it did, 190 high).
  Expected: PASS.
- [ ] **Step 5: Commit** "Prep strip: a Cook trial bar that fills as you chop".

### Task 5: See it, then the whole suite

- [ ] **Step 1:** In `docs/brainstorm/hands-on-prep-demo/prep_demo_setup.gd`, the watch run chops at each food's marks
  (`board.measure_food()` then `steps.marks_of(i)`), with one deliberate off cut on the first dish, and takes a shot just
  after a cut and one after a level-up. Copy both demo scripts into `game/tools/`, run
  `godot --path . --position 4640,90 --resolution 1600x900 -s res://tools/prep_demo.gd -- watch clicks` with the temporary
  `override.cfg`, look at the shots, then delete the copies and `override.cfg`.
- [ ] **Step 2:** Full suite: `godot_console --headless --path . -s tests/run.gd`. Expected: all pass (car-park timing
  tests can flake under load; rerun them alone).
- [ ] **Step 3: Commit** the demo change: "docs: the prep demo aims its cuts at the marks".
