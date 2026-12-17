# The map and turning the camera: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** M opens a flat map of the whole place that you can place plans on, and the left and right arrows turn the camera
in quarter steps.

**Architecture:**
- A static turn (0 to 3) in `Iso` replaces the fixed direction. Everything that assumed one direction asks `Iso` for it, and
  the shaders get it as a global uniform.
- The map is a full-window `Control` that draws from `Session.state`.
- Building on the map reuses `Hands`: the map hands it the ground spot under the mouse in place of
  `PixelScreen.on_ground`, and forces plans.
- One sim change: `Carpentry.want` loses its reach check.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. The tests use the project's own runner (`tests/run.gd`, `bash prun/t.sh <names>`).

**Spec:** `docs/superpowers/specs/2026-12-15-map-and-camera-design.md`

## Global Constraints

- All words are pixel text (`Brush`, `Chunky`). Nothing may overflow at 1090x617.
- No he, she, they, them or their for a person in game text. Male and Female are shown as icons only.
- The map and the camera are each player's own. Nothing new is sent between PCs except plans, through the existing
  `Session.ask("want" | "plan" | "unwant" | "unplan", ...)`.
- Old saves load unchanged. The turn is saved in `user://view.cfg`, never in the world.
- Quarter turns only. While turning, the picture holds still. No smooth turning.
- The sun stays put in the world. The fill light from beside the camera turns with the camera.
- The map never turns: the highway is along the bottom, and map x grows to the left (see `Iso.RIGHT`/`UP` at turn 0).
- Things placed from the map are always plans. Taking down, moving, roofs and using things don't work on the map, and they
  say "Walk over to do that".
- The arrow keys no longer walk you around. WASD walks.
- Don't touch One Dusk. Don't publish or push. Commit with `bash prun/keep.sh "message"`.

## Review Focus

1. **After a turn, the 3D view still assumes the old direction.** Examples: walls that don't fade indoors, trees that don't
   go see-through, the wrong wall picked under the mouse, or the fill light still from the old side. Each turn must look and
   behave like turn 0 does now. Test: Task 2's `test_every_turn_hides_like_the_first`.
2. **A plan placed on the map lands on the wrong cell**, because map x grows to the left. Tilted free placement is a
   special risk. Test: Task 4's `test_map_and_ground_agree`.
3. **At 1090x617 the whole plot doesn't fit, or names overlap.** Test: Task 4's `test_whole_plot_fits_the_smallest_window`.
4. **The map is open when something happens to me:** being knocked down, falling asleep, a chat, or the morning card. The
   map must close by itself. Test: Task 5's `test_map_closes_when_i_am_needed`.
5. **Joining midway with the camera turned.** The turn comes from `user://view.cfg` and must be applied before the first frame
   of the world. Test: Task 3's `test_turn_is_remembered`.

---

### Task 1: Iso learns a turn

**Files:**
- Modify: `view/iso.gd`
- Modify: every user of `Iso.RIGHT`, `Iso.UP` and `Iso.camera_basis()`: `view/sky.gd`, `view/pixel_screen.gd`,
  `view/hiding.gd`, `view/folks.gd`, `view/arrival/arrival.gd`, `view/panels/build_shot.gd`, `tests/test_hiding.gd`
- Test: `tests/test_iso.gd` (new), registered the way the other test files are

**Interfaces:**
- Produces:
  - `static var turn: int` in `Iso`, 0 to 3, starting at 0
  - `static func right(at_turn := -1) -> Vector2` and `static func up(at_turn := -1) -> Vector2`, where -1 means the current turn
  - `static func camera_basis(at_turn := -1) -> Basis`
  - `map_direction` and `snap` use the current turn
  - `const RIGHT` and `const UP` stay as the turn-0 values. Only the map (Task 4) and `build_shot.gd` use them, because
    neither turns.
- Turning is a rotation of the turn-0 directions about the vertical by `turn * PI / 2`. The left arrow is `turn + 1` and the
  right arrow is `turn - 1` (wrapped).

- [ ] **Step 1: Write the failing tests** in `tests/test_iso.gd`:
  - `test_turn_zero_is_unchanged`: `Iso.camera_basis(0)` equals the old basis, `Basis.looking_at(Vector3(UP.x * cos(SLOPE), -sin(SLOPE), UP.y * cos(SLOPE)))`.
  - `test_four_turns_come_back`: for each turn t, `up(t).dot(up((t + 1) % 4))` is about 0, and `up(t)` equals `-up((t + 2) % 4)`.
  - `test_keys_follow_the_turn`: at every turn, `map_direction(Vector2.UP)` equals `up(turn)`.
  - `test_snap_is_crisp_every_turn`: at every turn, `snap(Vector3(3.3, 0, 7.7), 20.0).at` sits on a whole pixel in that
    turn's camera space.
- [ ] **Step 2:** run `bash prun/t.sh iso`. Expect it to fail because `right` and `up` don't exist yet.
- [ ] **Step 3:** implement these in `view/iso.gd`, then replace every `Iso.RIGHT` and `Iso.UP` in the files listed with
  `Iso.right()` and `Iso.up()`, except in `build_shot.gd`.
- [ ] **Step 4:** run the whole suite. Expect all green, and the game should look exactly as before at turn 0.
- [ ] **Step 5:** commit with `bash prun/keep.sh "Iso has a turn"`.

### Task 2: The 3D view follows the turn

**Files:**
- Modify:
  - `view/hiding.gd` (`could_cover`, `cells_before`, and the lines near 68-79)
  - `view/houses.gd:465-469` (`hides`, which says "looks from high x and low y")
  - `view/hands.gd:989` (what's closer to the camera)
  - `view/cutaway.gdshaderinc:14` and `view/thin.gdshaderinc:13`: the `TO_CAMERA` and `TOWARDS` constants become
    `global uniform vec3 to_camera`, set from `PixelScreen` and added to `project.godot` shader globals
  - `view/sky.gd:45`: the fill light turns with the camera. The sun (`_point_sun`) always uses turn 0 (`Iso.RIGHT`/`UP`).
  - `view/folks.gd:25`: people lying down lie across the screen
  - `view/first_look.gd`
  - `view/ground.gdshader`: check the dots look the same at every turn, and fix it if they don't
  - `view/pixel_screen.gd`: `turn_to(turn: int)` sets `Iso.turn`, the camera basis, the walls camera and the global
    uniform, then refits
- Test: `tests/test_hiding.gd`, `tests/test_room.gd`

**Interfaces:**
- Consumes: Task 1's `Iso.turn`, `Iso.right()`, `Iso.up()` and `Iso.camera_basis()`.
- Produces: `PixelScreen.turn_to(turn: int) -> void`, and `Houses.hides(edge, building)`, which follows `Iso.turn`.

- [ ] **Step 1: Write the failing tests:**
  - `test_every_turn_hides_like_the_first` (in test_hiding): for each turn, rotate a scene of a person and a tree in front
    of them about the plot's middle in step with the camera. `could_cover` gives the same answer as at turn 0.
  - `test_the_near_walls_fade_at_every_turn` (in test_room): a 3x3 room at each turn. The walls that `hides()` marks are
    exactly the two sides nearest the camera: at turn 0, the high-x and low-y sides as today.
- [ ] **Step 2:** run them. Expect them to fail at turns 1 to 3.
- [ ] **Step 3:** implement. `hides()` picks the side of the edge away from the camera, using `Iso.up()`, in place of
  `edge.x & 1`.
- [ ] **Step 4:** run the whole suite. Expect all green.
- [ ] **Step 5: Take pictures.** Write a kit script that puts a roofed hut with a window and a door, a tree and the player
  inside, then snaps at turns 0 to 3 in daylight and at 17.3. Each picture should look right:
  - the near walls cut away
  - no wrong shadows
  - sunbeams on the same world side every time
- [ ] **Step 6:** commit.

### Task 3: Arrow keys turn the camera

**Files:**
- Modify:
  - `project.godot`: remove the arrow keys (physical keycodes 4194319-4194322) from `move_left`, `move_right`, `move_up` and
    `move_down`
  - `view/main.gd` `_hear_key`: `KEY_LEFT` and `KEY_RIGHT` call `turn_camera(1)` and `turn_camera(-1)`
- Create: `view/view_settings.gd` (`ViewSettings`), modelled on `view/screen/ui_size.gd`: `const SETTINGS_FILE := "user://view.cfg"`,
  `static func load_turn() -> int`, `static func save_turn(turn: int) -> void`
- Test: `tests/test_iso.gd`

**Interfaces:**
- Consumes: Task 2's `PixelScreen.turn_to`.
- Produces: `Main.turn_camera(by: int) -> void`. It holds the last frame for `TURN_SECONDS := 0.2` by freezing the screen
  texture, then calls `screen.turn_to`, calls `look_at_spot(me)`, and saves.

- [ ] **Step 1: Write the failing tests:**
  - `test_arrows_no_longer_walk`: none of the `move_*` actions has an arrow key.
  - `test_turn_is_remembered`: `save_turn(3)` then `load_turn()` gives 3. A missing or bad file gives 0. Use a test folder
    so the real file isn't touched.
- [ ] **Step 2:** run them. Expect them to fail.
- [ ] **Step 3:** implement. Main applies `ViewSettings.load_turn()` before the world's first frame, on hosting and joining alike.
- [ ] **Step 4:** run the whole suite. Expect all green.
- [ ] **Step 5:** commit.

### Task 4: The map

**Files:**
- Create: `view/screen/map_view.gd` (`class_name MapView extends Control`)
- Modify: `view/main.gd`, to own it and toggle it with `KEY_M` in `_hear_key`
- Test: `tests/test_map.gd` (new)

**Interfaces:**
- Consumes: `Session.state` (`floors`, `walls`, `plans`, `wanted`, `builds`, `people`, `soil`), `Plot.SIZE`, `Plot.WANDERS`,
  `Plot.area`, `Plot.angle_of`, `Things.has_front`, and `Edges`.
- Produces:
  - `MapView.tile: int`, the window pixels per tile at the current zoom
  - `MapView.to_window(at: Vector2) -> Vector2` and `MapView.to_ground(window_at: Vector2) -> Vector2`, which are exact
    inverses. Map x grows to the left, and map y grows upwards.
  - `static func fit_tile(window: Vector2i) -> int`: the largest whole tile size at which the plot, the road and the
    walkable strip fit (`Rect2(0, -WANDERS - 1, SIZE.x, SIZE.y + WANDERS + 1)`) with room for the key. It's never less than 8.
  - `func zoom(by: int)` steps through `[fit, fit * 2, fit * 3]`.
  - `func pan(by: Vector2)`.
  - `signal closed`.
- It is drawn at full window pixels with `Brush`, not on the 3D one-third grid. The drawing order, colours and rules are in
  the spec's "What it shows". It redraws when `Session.changed` fires and at least five times a second for people.

- [ ] **Step 1: Write the failing tests:**
  - `test_map_and_ground_agree`: for cells (0,0), (43,33), (10,-8) and (21.5,16.25), `to_ground(to_window(p))` is about p,
    at every zoom. A step of +1 in x moves left on the window, and +1 in y moves up.
  - `test_whole_plot_fits_the_smallest_window`: `fit_tile(Vector2i(1090, 617))` is at least 8, and the fitted rectangle
    is inside the window, clear of the key's corner.
  - `test_the_map_never_turns`: `to_window` gives the same result for `Iso.turn` 0 and 2.
- [ ] **Step 2:** run them. Expect them to fail.
- [ ] **Step 3:** implement the drawing and the M toggle. WASD pans, the wheel zooms and middle-drag pans. My character stands still while it's open
  (`folks.keys` is held, as when a panel is open). The key in one corner reads "M or Esc to close", "B to build",
  "Wheel to zoom", "WASD to look around". Esc closes the map before anything else in `_unhandled_input`.
- [ ] **Step 4:** run the whole suite, then take pictures at 1090x617 and 1600x900 of a busy plot with walls, a door, windows,
  builds, plans, two people and a free-placed tilted build.
- [ ] **Step 5:** commit.

### Task 5: Building on the map, and plans from anywhere

**Files:**
- Modify:
  - `sim/carpentry.gd:159`: remove the reach check in `want`
  - `view/hands.gd`: add `var ground_under: Callable` (it defaults to `_screen.on_ground`), and use it at every
    `_screen.on_ground(_pointer)` (16 places). Add `var is_on_map := false`. While it's set:
    - `would_plan()` is true whenever the spot fits (no reach and no afford check)
    - `why_not` skips reach
    - grabbing, taking down, roofs and using things are refused with "Walk over to do that"
  - `view/screen/map_view.gd`: draws the ghost outline, the side tiles, the queue and the front arrow flat from
    `hands._to` and `hands.what`, and right-click on a plan or wanted build asks `unplan` or `unwant`
  - `view/main.gd`: opening the map sets `hands.ground_under = map.to_ground` and `hands.is_on_map = true`, and closing it
    restores both. The map closes by itself when I fall asleep, get knocked down, a chat starts, or the morning card shows.
- Test: `tests/test_building.gd`, `tests/test_map.gd`

**Interfaces:**
- Consumes: Task 4's `MapView.to_ground` and `to_window`.
- Produces: `Hands.ground_under` and `Hands.is_on_map`.

- [ ] **Step 1: Write the failing tests:**
  - `test_plans_from_anywhere` (in test_building): Sam stands at (2,2) and wants a bench at (40,30). The answer is "" and a
    want is recorded. A real `place` from there still gives `TOO_FAR`.
  - `test_map_closes_when_i_am_needed` (in test_map): with the map open, each of these closes it: asleep set true, a chat
    started, the morning card shown.
- [ ] **Step 2:** run them. Expect them to fail.
- [ ] **Step 3:** implement.
- [ ] **Step 4:** run the whole suite. Then take pictures of placing a wall line, a door, and a tilted free-placed bench on the map, and
  of a pale plan appearing in the 3D view in the right place.
- [ ] **Step 5:** add CHANGELOG lines for the map, the turning and plans from anywhere, and commit.
