# Radio, Round Two Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Radios that sit on tables and window ledges and travel with them, a panel drawn as the radio's front with knobs, a reach that grows with the volume knob and goes muffled and echoey far off while the game music fades back in, and a gentle sense of which side a radio is on.

**Architecture:** A radio build gains `on` (its table's id) or `ledge` (its wall edge), with `at`/`angle` kept in land coordinates. The host keeps riders in step with their table or window: it carries them on a move and hands them over on a take-down or swap. A new rules file `Tops` holds the top and ledge numbers and the geometry. The view lifts a rider to its top's height and finds tops under the mouse by the camera line. `Radios` gives each radio two players, one on the clear "Radio" bus and one on a new "Radio far" bus (treble cut plus echo), crossfaded by distance against a reach set by the volume knob. Each player's left/right comes from the radio's side relative to my character, as the camera is turned.

**Tech Stack:** Godot 4.8, GDScript (typed), gl_compatibility; `AudioStreamPlayer2D`, `AudioEffectLowPassFilter`, `AudioEffectReverb`; the game's own `Box`, `Edges`, `Pockets`, `ChunkyPanel`, `ChunkyButton`, `PixelLabel`.

**Spec:** `docs/superpowers/specs/2026-12-16-radio-round-2-design.md` (approved by the owner, 16 December 2026), building on `docs/superpowers/specs/2026-12-16-radio-design.md`. Executors read both.

## Where the work happens

- S = `C:/Users/koda/AppData/Local/Temp/claude/s/811211924648/scratchpad`. Game code: `$S/work/game`. Paths below are relative to it.
- One or more test files: `bash $S/prun/t.sh radio_tops radios` runs `tests/test_radio_tops.gd` and `tests/test_radios.gd` and prints `N passed, M failed`. **Never run two test commands at once:** they share `tests/only` and the test appdata.
- Whole suite (up to 15 min, run in the background): `cd $S/work/game && APPDATA=$S/prun/appdata godot_console --headless --path . --audio-driver Dummy -s tests/run.gd > $S/prun/all.txt 2>&1; grep -E "^FAIL|passed" $S/prun/all.txt`
- Commit: `bash $S/prun/keep.sh "message"`. It copies to `bld/game` on branch `buildings` and adds the co-author line.
- Seeing it in the game: write a scratch script in `$S/prun/` like `radio6.gd` (it extends `kit.gd`), then run `T=90 bash $S/prun/play.sh <script name>`. The window opens on the right-hand monitor without taking focus.

## Global Constraints

- **Tops:** `picnic_table`, `prep_table`, `counter`, `crate` only. **Ledges:** `serving_window`, `timber_window`, `stone_window` only. Glass windows, walls and doors have no ledge.
- Only a radio (`wireless`) rides. A planned radio (`wanted`) never goes on a top or ledge. Its outline there is red and says it needs the planks and glass, or a radio in your hands. The table or window must be finished.
- A radio set down on a top is finished. A radio built there from the build menu goes up with its hits, the same as on the ground.
- More than one radio can share a top if their boxes don't overlap. A window ledge holds one radio per window piece.
- A ledge radio is centred on its piece, lined up with the wall and facing in or out.
- Taking down a table or window gives whoever did it every radio on it, as `wireless` items, together with the table's or piece's own materials. The radios come first. It is all or nothing, through `Pockets.give`, as a radio's take-down is today (hotbar, then the storage in use). `NO_ROOM` if they don't all fit, and then nothing changes.
- Swapping a window for a piece without a ledge of the same height also hands its radio over the same way. That includes a wall, a glass window, a door, or a serving window swapped for a window or back.
- Nothing else about a table changes: people sit at it, cooks prep, staff serve, crates open and store.
- Old saves: a radio with no `on`/`ledge` stands on the ground. Names in `Things` never change. The internal name stays `wireless`.
- **Reach by volume knob:** 0 is not heard. 1 → 6 tiles, 6 → about 25 tiles (24.89), 10 → 40 tiles, on a straight line from 1 to 10. A radio is loudest within `LOUDEST_WITHIN` (2 tiles), unchanged.
- **Clear and distant:** clear up to half the reach (`CLEAR_UNTIL := 0.5`), then an equal-power crossfade to the distant bus, which is all of it at the edge. **Game music:** 0 in the clear part, back to 1 at the edge of earshot. The radio that sounds clearest where I stand decides. The music still eases at `Music.DUCK_FADE`.
- My Radio slider at 0, or muted, means no radios and full game music.
- At most `MOST_STREAMS` (2) live streams per PC, chosen by the new loudness. Game music doesn't count.
- **Direction:** a radio straight out to one side puts the far ear at most 3 dB down (`EAR_GAP_DB := 3.0`). Straight ahead or behind is centred. "Side" is measured from my character, as the camera is turned.
- **Panel:** layout C, as in the spec's sketch. It fits 1090×617 with no text running over. Every word is pixel text (`PixelLabel`, `ChunkyButton`). Mouse only (`FOCUS_NONE`), so walking keys still work. E or Done closes it, and walking away closes it. F opens it (the spec's "F on a radio").
- No he/she/they/them for a person in game text.
- Typing: anything taken from a Dictionary or an untyped expression gets an explicit type.
- Tests never open a network connection. They use fake sources as `tests/test_radios.gd` does, and `main.uses_router = false`.
- A test that turns the camera turns it back before it ends, because `main` saves the turn to `user://test_view.cfg`.

## Review Focus

1. **The camera turned (Iso.turn 1 to 3) while placing on a tabletop:** the outline still sits where the mouse is on the top. Pinned in Task 2.
2. **Joining midway, when a radio's id is lower than its table's:** the radio is still drawn at the top's height, whatever order builds are drawn in. Pinned in Task 2.
3. **A half-built radio on a table when the table is taken down:** a radio item comes back, never planks and glass. Pinned in Task 1.
4. **A crate with goods in it and a radio on top:** taking it down says "Empty it first." and the radio stays. Storing in the crate still works. Pinned in Task 1.
5. **Turning a table with a tilted radio on it past 360 degrees:** the radio's angle wraps into 0..359 and it stays on the top. Pinned in Task 1.

---

### Task 1: Radios on tops and ledges, on the host

**Files:**
- Create: `rules/tops.gd` (`class_name Tops`)
- Modify: `sim/homestead.gd` (`_init`, `apply` "build", `where`, `why_not_there`, `_put_up`, `_move`, `_take_down`, `why_not_touch`), `sim/carpentry.gd` (`want`, `build`, `take_down`, `why_not`, `_builds_on`, `_is_a_want`), `rules/plot.gd` (`blocked`)
- Test: `tests/test_radio_tops.gd` (extends `res://tests/helper.gd`)

**Interfaces:**
- Produces, in `rules/tops.gd`:
  - `const TOPS := {"picnic_table": {"high": 0.75, "size": Vector2(1.8, 0.8)}, "prep_table": {"high": 0.9, "size": Vector2(1.86, 0.72)}, "counter": {"high": 1.06, "size": Vector2(1.0, 0.66)}, "crate": {"high": 0.56, "size": Vector2(0.92, 0.92)}}`. These are the top faces as `BuildLook._make` draws them.
  - `const LEDGES := {"timber_window": 0.755, "stone_window": 0.755, "serving_window": 1.05}`. These are `PieceLook.LEDGE` and `HATCH_LEDGE` plus half the ledge board.
  - `const RIDERS := ["wireless"]`, `const OVER_EDGE := "That would hang over the edge."`, `const NO_LEDGE := "There's no ledge there."`
  - `static func rides(build: Dictionary) -> bool`: true if the build has `on` or `ledge`.
  - `static func top_box(table: Dictionary) -> Box`: `Box.of(Plot.middle_of(table), TOPS[what].size, Plot.angle_of(table))`.
  - `static func ledge_angles(edge: Vector2i) -> Array[int]`: `[0, 180]` when `edge.x` is odd (the wall runs along x), else `[90, 270]`.
  - `static func riding(what: String, top: Dictionary, angle: int) -> Dictionary`. `top` is `{"on": int, "at": Vector2}` or `{"ledge": Vector2i}`. It returns `Plot.anywhere(...)` merged with `on` or `ledge`. On a ledge, `at = Edges.middle(edge)` and the angle is the one of `ledge_angles` nearest `angle`.
  - `static func carried(radio: Dictionary, was: Dictionary, now: Dictionary) -> Dictionary`: the radio's new `{at, angle}` when its table goes from `was` to `now`. Its offset is kept in the table's own frame: `offset.rotated(Plot.angle_of(now) - Plot.angle_of(was))`. Its angle changes by the table's change in degrees, wrapped with `posmod(…, 360)`. `cell` and `turn` are re-derived as `Plot.anywhere` does.
  - `static func high_of(state: Dictionary, build: Dictionary) -> float`: 0.0 on the ground, `TOPS[table.what].high` on a table, `LEDGES[walls[edge].what]` on a ledge. If the table or piece has gone, 0.0.
  - `static func riders_on(state: Dictionary, id: int) -> Array[int]` and `static func riders_at(state: Dictionary, edge: Vector2i) -> Array[int]`
  - `static func drop_bad(state: Dictionary) -> void`: the load step. It erases `on` when it isn't an int, names no build, or names a build that isn't in `TOPS`. It erases `ledge` when it isn't a `Vector2i` or no `LEDGES` piece is at that edge. It erases both from anything that isn't a rider.
- Produces, in `sim/homestead.gd`:
  - `static func why_not_on(in_state: Dictionary, build: Dictionary, moving := 0) -> String`. `why_not_there` calls it first when `Tops.rides(build)`.
    - For a table it checks in this order: `GONE` (no such build), `NONSENSE` (not a top), `FINISH_IT` (`left > 0`), `Tops.OVER_EDGE` (a corner of the radio's box is more than `Box.SLACK` outside `top_box`), then `NOT_CLEAR` (it overlaps another rider on that table, other than `moving`).
    - For a ledge it checks `Tops.NO_LEDGE` (no `LEDGES` piece built there), then `NOT_CLEAR` (another rider on that edge).
  - `static func is_clear_to_build(spot: Vector2, build: Dictionary, around: Obstacles) -> bool`. For a ledge rider it is `Edges.is_clear(spot, build.at, around.edges)`, so it can be reached from either side of the wall. Otherwise it is today's `is_clear_to(spot, Plot.area(build), around)`.
- Requests: `place`, `set_down` and `move` take an optional `on: int` or `ledge: Vector2i` beside `at: Vector2` and `angle: int`. `where()` gives `{}` (so `NONSENSE`) for both together, for a build that isn't in `RIDERS`, or for either without `at`/`angle`. `want` with either gives `NONSENSE`.

- [ ] **Step 1: Write the failing tests.** `tune()` is as in `tests/test_radio.gd`. Setup: `begin()` starts Sam and Jo, clears the land, stops traffic, empties bars, and stands both at (22.5, 4.5). The picnic table T is finished at (22, 6), turn 0, so its middle is (23, 7). `sd(args)` is a `set_down` of slot 0 after `give(SAM, {"wireless": 1})`. For ledges, timber floors go on (23,8), (23,9), (24,8), (24,9), (25,8), (25,9). A serving window W is at edge `Edges.between((23,8),(23,9))`, which is (47, 18). A timber window W2 is at (49, 18) and a timber glass window W3 is at (51, 18). Pieces are added with `land.change({"do": "piece", ...})`.

```gdscript
func test_set_down_on_a_table(t):
	t.eq(sd({"cell": Vector2i(23, 7), "turn": 0, "on": T, "at": Vector2(23.5, 7.0), "angle": 30}), "", "")
	var r: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([r.on, r.at, r.angle, r.left], [T, Vector2(23.5, 7.0), 30, 0], "remembers its table and where it sits")
	t.eq(sd({... "at": Vector2(22.5, 7.0), "angle": 0}), "", "a second fits beside it")
	t.eq(sd({... "at": Vector2(23.0, 7.0), "angle": 0}), Homestead.NOT_CLEAR, "overlapping")
	t.eq(sd({... "at": Vector2(23.8, 7.0), "angle": 0}), Tops.OVER_EDGE, "")
	t.eq(sd({... "on": <park bench id>}), Homestead.NONSENSE, "a bench is no top")
	t.eq(sd({... "on": <picnic table with left 1>}), Homestead.FINISH_IT, "")
	t.eq(sd({... "on": 999}), Homestead.GONE, "")
	t.eq(sd({... "on": <the id of a planned (wanted) picnic table>}), Homestead.GONE, "a plan of a table is no table")
	t.eq(sd({"cell": Vector2i(23, 7), "turn": 0, "on": T}), Homestead.NONSENSE, "no at")
	t.eq(land.request(SAM, "want", {"what": "wireless", "cell": ..., "turn": 0, "on": T, "at": Vector2(22.5, 7.0), "angle": 0}), Homestead.NONSENSE, "never a plan on a top")
	t.eq(land.state.wanted.size(), 0, "")
	# With 4 planks and 1 glass, from the build menu: it goes up like any build.
	t.eq(land.request(SAM, "place", {... "on": <a second picnic table>, "at": ..., "angle": 0}), "", "")
	t.eq(land.state.builds[land.state.next_id - 1].left, Things.BUILDS.wireless.hits, "")

func test_the_table_still_works(t):
	# A radio on T; Sam stands beside T's seats.
	t.eq(land.request(SAM, "sit", {"id": T, "place": 0}), "", "people still sit at it")
	t.ok(not land.in_the_way().boxes.has(radio), "a rider is never in anyone's way")
	# Crate C at (26, 5) with a radio on top at (26.5, 5.5); Sam beside C, holding 5 wood in slot 0.
	t.eq(land.request(SAM, "store", {"id": C, "slot": 0, "many": 5}), "", "the crate still stores")
	t.eq(land.request(SAM, "take_down", {"id": C}), Homestead.NOT_EMPTY, "")
	t.eq(land.state.builds[crate_radio].on, C, "the radio stays")

func test_moving_the_table_carries_its_radios(t):
	# R1 at (23.5, 7.0), angle 30; R2 at (22.5, 7.0), angle 350.
	t.eq(land.request(SAM, "move", {"id": T, "cell": Vector2i(22, 10), "turn": 1}), "", "")
	t.ok(land.state.builds[R1].at.is_equal_approx(Vector2(23.0, 11.5)), "the offset turned with it: %s" % land.state.builds[R1].at)
	t.eq([land.state.builds[R1].angle, land.state.builds[R2].angle], [120, 80], "turned with it, wrapping past 360")
	t.eq(land.request(SAM, "move", {"id": T, "cell": Vector2i(22, 10), "turn": 0, "at": Vector2(23.0, 11.0), "angle": 45}), "", "")
	t.eq(land.state.builds[R1].angle, 75, "")
	t.ok(Tops.top_box(land.state.builds[T]).far_from(land.state.builds[R1].at) == 0.0, "still on the top")
	t.eq(land.request(SAM, "move", {"id": R1, "cell": Vector2i(27, 8), "turn": 0}), "", "picked up off the table, it goes anywhere")
	t.ok(not land.state.builds[R1].has("on"), "")
	t.eq(land.request(SAM, "take_down", {"id": R2}), "", "taking down the radio itself works as now")
	t.eq([bar_count(SAM, "wireless"), land.state.builds.has(T)], [1, true], "")

func test_taking_the_table_down_gives_its_radios(t):
	# R1 and R2 finished on T; R3 placed on T from the build menu and not hammered (left 2).
	t.eq(land.request(SAM, "take_down", {"id": T}), "", "")
	t.eq([bar_count(SAM, "wireless"), bar_count(SAM, "wood"), bar_count(SAM, "planks"), bar_count(SAM, "glass")], [3, 6, 0, 0], "a radio each, half built or not")
	t.ok([T, R1, R2, R3].all(func(id): return not land.state.builds.has(id)), "")
	# Again with a full hotbar and no storage:
	t.eq(land.request(SAM, "take_down", {"id": T}), Homestead.NO_ROOM, "")
	t.ok([T, R1, R2].all(func(id): return land.state.builds.has(id)), "nothing changed")

func test_ledges(t):
	t.eq(sd({"cell": Vector2i(23, 9), "turn": 0, "ledge": Vector2i(47, 18), "at": Vector2(23.2, 9.1), "angle": 170}), "", "")
	var r: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([r.ledge, r.at, r.angle], [Vector2i(47, 18), Vector2(23.5, 9.0), 180], "centred on the piece, facing in or out")
	t.eq(sd({... "ledge": Vector2i(47, 18)}), Homestead.NOT_CLEAR, "one to a piece")
	t.eq(sd({... "ledge": Vector2i(49, 18)}), "", "the next piece takes one")
	t.eq(sd({... "ledge": Vector2i(51, 18)}), Tops.NO_LEDGE, "glass has no gap")
	t.eq(sd({... "ledge": <a timber_wall edge>}), Tops.NO_LEDGE, "")
	t.eq(Tops.riding("wireless", {"ledge": Vector2i(48, 17)}, 100).angle, 90, "a wall along y")
	land.stand(SAM, Vector2(23.5, 9.6)); land.stand(JO, Vector2(23.5, 8.4))
	t.eq([tune(r_id, SAM), tune(r_id, JO)], ["", ""], "tuned from either side")
	t.ok(not land.in_the_way().boxes.has(r_id), "")
	# Both step clear of (23, 9). A counter just inside the serving window, its front facing out, after the radio:
	t.eq(land.request(SAM, "place", {"what": "counter", "cell": Vector2i(23, 9), "turn": 0}), "", "the overhang is in nobody's way")
	t.ok(Dishes.has_open_front(land.state, land.state.builds[counter]), "food still goes out through it")

func test_swapping_or_taking_the_window(t):
	# Sam stands within reach of each piece. A radio on W (serving window): plan a timber_wall at W and build it, holding 2 planks.
	t.eq(land.request(SAM, "build_piece", {"at": W}), "", "")
	t.eq([bar_count(SAM, "wireless"), land.state.builds.has(r)], [1, false], "the radio comes to whoever swapped it")
	# A radio on W2 (timber window): swapped for a stone window, holding 2 bricks.
	t.eq([land.state.builds[r2].ledge, bar_count(SAM, "wireless")], [W2, 1], "the same ledge height keeps it")
	# Then swapped for a timber_glass_window, holding 2 planks and 1 glass:
	t.eq([bar_count(SAM, "wireless"), land.state.builds.has(r2)], [2, false], "glass has no ledge, so it's handed over")
	# A radio on a timber window at (51, 18) in this test; a full hotbar and no storage:
	t.eq(land.request(SAM, "take_piece", {"at": Vector2i(51, 18)}), Homestead.NO_ROOM, "")
	t.ok(land.state.walls.has(Vector2i(51, 18)) and land.state.builds.has(r4), "nothing changed")
	# Hands emptied:
	t.eq(land.request(SAM, "take_piece", {"at": Vector2i(51, 18)}), "", "")
	t.eq([bar_count(SAM, "wireless"), bar_count(SAM, "planks")], [1, 2], "the radio, then the window's planks")

func test_old_saves(t):
	# Radios on T and on W, then saved = land.saved(); the saved state is edited, then Homestead.new(saved.state, saved.today).
	# A plain ground radio keeps its cell and has no on or ledge.
	# on = 999 and on = "7" are erased; ledge on an edge that is now a timber_wall is erased; a park bench with on is erased.
	# The radio on W keeps its ledge, and the radio on T keeps its on.
	# A wanted radio with on is dropped from wanted.
```

- [ ] **Step 2: Run** `bash $S/prun/t.sh radio_tops`. Expected: FAIL, with "Tops" not found.
- [ ] **Step 3: Write `rules/tops.gd`** to the Interfaces above.
- [ ] **Step 4: Change the host.**
  - `where()`: after the anywhere path, add the `on`/`ledge` rule using `Tops.riding`.
  - `why_not_there()`: call `why_not_on` first for riders. Riders leave `others` (so no ground build is ever refused for a rider), and `_put_up` skips clearing wanted plans for a rider.
  - `_move()`: erase `on` and `ledge` from the moved build before merging `to`. After a table moves, send one `build` change per rider with `Tops.carried`.
  - `_take_down()`: riders' `{"wireless": n}` go first in the gives, in the same `Pockets.give`. Remove each rider with a `build` null change, then the table. There is one `removed` news for the table, whose `gives` include the radios.
  - `why_not_touch()`: use `is_clear_to_build`.
  - `_init`: call `Tops.drop_bad(state)` after the radio fields merge.
  - `apply` "build": don't erase soil under a rider.
  - Carpentry:
    - `take_down` adds the edge's riders to `cost`.
    - `build` adds them to `back`, unless both old and new are in `Tops.LEDGES` with equal heights, and removes them once the piece changes.
    - `why_not` skips riders in its overlap check.
    - `_builds_on` skips riders.
    - `want` refuses riders with `NONSENSE`.
    - `_is_a_want` is false for riders.
  - `Plot.blocked`: skip riders.
- [ ] **Step 5: Run** `bash $S/prun/t.sh radio_tops radio moving comforts walls building`. Expected: all pass.
- [ ] **Step 6: Commit** `bash $S/prun/keep.sh "Radios on tables and window ledges, on the host"`

### Task 2: Tops and ledges in the view

**Files:**
- Modify: `rules/tops.gd` (add `top_at`, `real_only`), `view/build_look.gd` (`standing_at`), `view/builds.gd` (`_make`), `view/hands.gd` (`_follow_pointer`, `_show_ghost`, `_step_moving`, `start_moving`, `_put_mark_on`, `why_not`, `would_plan`, `_is_working_instead`, `_wall_in_front`, `_why_not_touch`, `_build_at_pointer`, `_met_along`)
- Test: `tests/test_radio_tops_view.gd` (a whole scene, set up as `tests/test_radio_panel.gd::_start` does). Modify `tests/test_radio_panel.gd::test_setting_down_from_hands`: its "Over a crate, a click opens the crate instead" part moves here and changes meaning (see Step 1).

**Interfaces:**
- Consumes: Task 1's `Tops.TOPS`, `LEDGES`, `RIDERS`, `rides`, `top_box`, `riding`, `high_of`, `Homestead.is_clear_to_build`, and the `on`/`ledge` request args.
- Produces:
  - `Tops.top_at(state: Dictionary, from: Vector3, towards: Vector3) -> Dictionary` gives the first top face the line meets, nearest `from`: `{"on": id, "at": Vector2}` for a finished top, `{"ledge": edge, "at": Vector2}` for a built `LEDGES` piece, or `{}`. A ledge's face is `Edges.rect(edge)`, widened across the wall to the board's depth (0.32 for windows, 0.56 for a serving window), at `LEDGES` height.
  - `Tops.real_only(what: String) -> String` gives `"Needs 4 planks and 1 pane of glass, or a radio in your hands."`, built from the cost with `Things.some`.
  - `BuildLook.standing_at(build: Dictionary, high := 0.0) -> Transform3D`
- Behaviour:
  - When `what` is in `Tops.RIDERS` and the view isn't on the map, placing, setting down and moving use `Tops.top_at(Session.state, line[0], line[1])` on `line_of.call(pointer)`. If it finds a top, `_to = Tops.riding(what, top with at snapped to 0.05, turn * 90 + tilt)`.
  - The ghost sits at `Tops.high_of(state, _to) + 0.04` and the mark at that height.
  - A rider is held by its middle (`_held_by = Vector2.ZERO`).
  - `would_plan()` is false for a rider. `why_not()` gives `Tops.real_only(what)` for a rider I can't afford.
  - While setting down, a top face under the pointer means set it down, not use what's under it. That covers sitting at a table, opening a crate and serving at a counter.
  - `_wall_in_front(area, only_built, build := {})` never counts the build's own ledge, and measures from `Plot.middle_of(build)` when it is given.
  - Pointing at a ledge rider asks `_houses.can_point_at_wall(build.ledge)`. In the ground fallback a rider beats its table (`off -= UNDER_THINGS`).
  - `_why_not_touch` uses `Homestead.is_clear_to_build`, so the view agrees with the host about reaching a ledge radio from either side.
  - `Builds._make` places the node with `BuildLook.standing_at(build, Tops.high_of(Session.state, build))`.

- [ ] **Step 1: Write the failing tests.** Picnic table T is finished at (22, 6), with its top face at (23.5, 0.75, 7.0). Serving window W is at (47, 18) on floors (23,8) and (23,9). `_line(p)` is `[p + Iso.camera_basis().z * 20.0, -Iso.camera_basis().z]`.

```gdscript
func test_top_at(t):
	t.eq(Tops.top_at(state, *_line(Vector3(23.5, 0.75, 7.0))).on, T, "")
	t.ok(Tops.top_at(...).at.distance_to(Vector2(23.5, 7.0)) < 0.01, "where the line meets the top, not the ground")
	t.eq(Tops.top_at(state, *_line(Vector3(25.5, 0.0, 7.0))), {}, "the ground beside it")
	# T.left = 1: {}. On W's ledge (23.5, 1.05, 9.0): .ledge == W. On a glass window's ledge height: {}.
	# Two tops on one line: the nearer to from.

func test_outline_on_a_tabletop(t):
	# Holding a radio, the pointer at main.screen.on_screen(Vector3(23.5, 0.75, 7.0)).
	t.eq(main.hands._to.get("on"), T, "")
	t.ok(main.hands._to.at.distance_to(Vector2(23.5, 7.0)) < 0.06, "")
	t.near(main.hands._ghost.position.y, 0.79, "on the top")
	t.eq(main.hands._ghost_paint.get_shader_parameter("tint"), Color.WHITE, "")
	# A click: one radio with on == T, and its drawn node's position.y is near 0.75.
	# Again after main.turn_camera(2) and the glide (Review Focus 1); then turn_camera(-2).

func test_a_plan_never_goes_on_a_top(t):
	# Hammer placing a radio (start_placing("wireless")) with nothing to build it with, over T's top:
	t.ok(not main.hands.would_plan(), "")
	t.eq(main.hands.why_not(), Tops.real_only("wireless"), "")
	t.eq(main._what_now()[0], {"words": Tops.real_only("wireless")}, "")
	# A click: no wanted, no build. Over the ground beside T: would_plan() is true, as today.

func test_crate_top_takes_a_radio(t):
	# Holding a radio over the crate's top face: the ghost shows, with _to.on == crate. A click sets it on the crate.
	t.eq(Session.my_bar()[0], null, "out of my hands")
	t.eq(main.panel, null, "the crate didn't open")

func test_pointing_at_a_radio_on_a_table(t):
	# A radio on T; a click on its drawn middle:
	t.ok(main.panel is RadioPanel and main.panel.id == radio, "its panel, not a seat at the table")
	t.eq(land.state.people[SAM].seat, {}, "")

func test_carried_and_drawn_at_height(t):
	# The host moves T to (22, 10), turn 1; the changes are told.
	t.ok(Vector2(node.position.x, node.position.z).is_equal_approx(land.state.builds[radio].at), "drawn where it went")
	t.near(node.position.y, 0.75, "")
	# A radio on W: drawn at y 1.05. Stood on the far side of W, a click on it opens its panel.
	# Review Focus 2: state with the radio as id 1 on T as id 2; main._builds.show_all(state.builds); the radio is at y 0.75.
```

- [ ] **Step 2: Run** `bash $S/prun/t.sh radio_tops_view`. Expected: FAIL, with `top_at` not found.
- [ ] **Step 3: Implement** the Interfaces and Behaviour above. `top_at` intersects the line with each candidate's plane `y = high` and tests the point against `top_box` or the ledge face. It only looks at tops and ledge pieces within `Homestead.BUILD_REACH + 2` of the line's ground point.
- [ ] **Step 4: Change `tests/test_radio_panel.gd::test_setting_down_from_hands`.** Drop the crate-opens part, which `test_crate_top_takes_a_radio` replaces. Keep "Another slot puts it away".
- [ ] **Step 5: Run** `bash $S/prun/t.sh radio_tops_view radio_panel pointing radio_look comforts`. Expected: all pass.
- [ ] **Step 6: Commit** `bash $S/prun/keep.sh "Radios on tables and ledges: outline, height and pointing"`

### Task 3: The panel, layout C

**Files:**
- Create: `view/panels/radio_knob.gd` (`class_name RadioKnob extends Control`)
- Modify: `view/panels/radio_panel.gd`. Lay it out afresh. Keep `_tune`, `_waiting`, `_ask`, `_hear`, `_hear_answer`, `refresh` and the `Loudness` bars as they work today.
- Test: `tests/test_radio_panel.gd`. Rewrite `test_panel_tunes`, `test_panel_keeps_quick_presses` and `test_panel_fits`, and add the tests below.

**Interfaces:**
- Produces `RadioKnob`:
  - `RadioKnob.new(steps: int)`.
  - `value: int`. Setting it clamps to `0..steps-1` and redraws, with no signal.
  - `signal turned(value: int)`.
  - `turn_by(by: int) -> void`. It clamps with no wrap, and emits `turned` once per call when the value changed.
  - `const DRAG_STEP := 8.0` chunky pixels of drag per click. Up or right is +1, down or left is -1, accumulated while the left button is held.
  - The wheel turns it: up +1, down -1.
  - `const SIZE := 24.0` chunky pixels across. `focus_mode = FOCUS_NONE`.
  - It is drawn as a dark knob with a cream pointer, swinging from -135° to 135°, with a tick at each stop.
- Produces `RadioPanel` (`extends ChunkyPanel`), laid out as the spec's sketch:
  - Fill is `GoodsLook.RADIO_WOOD` and the line is `Paint.SLATS`.
  - A cream speaker (`Paint.CHINA` with `Paint.SLATS_SHADE` slats, inner class `Grille`) sits on the left.
  - `_window: ChunkyPanel` holds `_station` (a `PixelLabel` at `Chunky.TITLE`, as wide as the longest name at that size), `_blocks` (ten bars) and `_no_signal`.
  - `_tuning: RadioKnob` (11 steps, the index in `RadioDial.KEYS`) and `_volume: RadioKnob` (11 steps, 0 to 10) each have a label under them ("Tuning", "Volume").
  - `_switch: ChunkyButton` reads "On" (`is_main`) while on and "Off" while off.
  - `_stations: Array[ChunkyButton]` holds all 11 in `RadioDial.STATIONS` order, in a 3-column `GridContainer`, with `toggle_mode` on. `button_pressed` lights the one it's tuned to.
  - `_tuned_by` (faint) and Done [E] are at the bottom.
  - `const LIT := BuildLook.DIAL_LIGHT` is the window's fill while on, with dark words. While off the fill is `Brush.DARK`, and `_station` and `_blocks` are hidden with `modulate.a = 0`, so the panel never changes size.
- Removed: `_back`, `_next`, `_softer`, `_louder`, and the wrap in `_turn_dial`.

- [ ] **Step 1: Write the failing tests.**

```gdscript
func test_knob_turns(t):
	# A RadioKnob.new(11) in the tree, counting turned emissions.
	# Left button down, then a motion of relative (0, -DRAG_STEP * 3 * Pixels.of(knob)) with the left button held:
	t.eq([knob.value, emitted.size()], [3, 3], "a click per stop")
	# A wheel down:
	t.eq(knob.value, 2, "")
	# A drag of 40 steps:
	t.eq(knob.value, 10, "stops at the last, no wrap")
	# Button up, then a motion:
	t.eq(knob.value, 10, "only while held")
	t.eq(knob.focus_mode, Control.FOCUS_NONE, "walking keys still work")

func test_panel_tunes(t):
	# As today, with knobs. The switch press turns it on: [true, "triplej", 6, SAM].
	panel._tuning.turn_by(1);  t.eq(land.state.builds[id].station, "doublej", "")
	panel._tuning.turn_by(-5); t.eq(land.state.builds[id].station, "triplej", "no wrap at the first")
	# Set to "game": turn_by(1) keeps "game".
	# Volume 10: _volume.turn_by(1) keeps 10. turn_by(-1) gives 9, and _blocks.lit is 9.
	panel._stations[5].pressed.emit(); t.eq(land.state.builds[id].station, "jazz", "a click on the list tunes straight away")
	t.ok(panel._stations[5].button_pressed and panel._stations.filter(func(b): return b.button_pressed).size() == 1, "only the one playing is lit")
	# Off keeps the rest. Tuned by Sam. No signal hidden. It closes once the radio's gone (as today).

func test_window_dark_when_off(t):
	t.eq([panel._window.fill, panel._station.modulate.a, panel._blocks.modulate.a], [Brush.DARK, 0.0, 0.0], "off")
	# On:
	t.eq([panel._window.fill, panel._station.modulate.a], [RadioPanel.LIT, 1.0], "")
	# On, with the status at "no_signal": _no_signal.modulate.a is 1.0. Off with "no_signal": 0.0.

# test_panel_keeps_quick_presses: as today, with _tuning.turn_by(1) in place of _next.pressed.emit().
# test_panel_fits: as today at 1280x720 and 1090x617. Also every one of _stations, _tuning, _volume and _switch is inside
# the panel's rect, every visible PixelLabel is on one line, and the size is the same off and on.
```

- [ ] **Step 2: Run** `bash $S/prun/t.sh radio_panel`. Expected: FAIL, with `RadioKnob` not found.
- [ ] **Step 3: Implement `RadioKnob`, then the panel**, to the Interfaces above.
- [ ] **Step 4: Run** `bash $S/prun/t.sh radio_panel radios`. Expected: all pass.
- [ ] **Step 5: Look at it.** Write a scratch script like `prun/radio6.gd`. At 1090×617 it opens the panel on a radio that's on, then off, then with No signal, and saves screenshots. Check them: pixel text everywhere, nothing over an edge, and it looks like the radio.
- [ ] **Step 6: Commit** `bash $S/prun/keep.sh "Radio panel: the radio's front, with knobs and the station list"`

### Task 4: Further reach, muffled far off, music back by degrees

**Files:**
- Modify: `rules/radio.gd`, `view/radio/radios.gd`
- Test: `tests/test_radios.gd`. Rewrite `test_loudness`, `test_duck` and `test_one_radio_bus`, and add the tests below. `FAR` becomes `Vector2(55.5, 11.5)` (45 tiles off), because a knob-10 radio now carries 40.

**Interfaces:**
- `RadioDial`:
  - Remove `HEARD_WITHIN`, `MUTES_FROM` and `UNMUTES_BELOW`.
  - Add `const NEAREST_REACH := 6.0`, `const FURTHEST_REACH := 40.0` and `const CLEAR_UNTIL := 0.5`.
  - Add `static func reach(volume: int) -> float`. It is 0.0 at volume 0, otherwise `lerpf(NEAREST_REACH, FURTHEST_REACH, (volume - 1) / 9.0)`.
- `Radios`:
  - `static func loudness(far: float, reach: float) -> float` is `1 - smoothstep(LOUDEST_WITHIN, reach, far)`, and 0 when `reach <= LOUDEST_WITHIN`. A radio's `loud` is still that × knob / 10 × my Radio level.
  - `static func distance_mix(far: float, reach: float) -> float` is `smoothstep(CLEAR_UNTIL * reach, reach, far)`.
  - `static func clear_and_far(mix: float) -> Vector2` is `Vector2(cos(mix * PI / 2), sin(mix * PI / 2))`.
  - `const FAR_BUS := "Radio far"`, `const FAR_LOW_PASS_HZ := 1200.0`. The echo is an `AudioEffectReverb` with room 0.8, damping 0.5, wet 0.4, dry 0.75 and predelay 90 ms, to be tuned by ear.
  - `static func make_buses() -> void` replaces `make_bus()`. The far bus has the clear bus's chain with the low-pass at `FAR_LOW_PASS_HZ` and the reverb before the limiter. It sends to Master at `RadioDial.BUS_DB`. Each bus is made once.
  - `Heard` gains `far: AudioStreamPlayer2D` on `FAR_BUS` and `far_playback`. `_fill` pulls once and pushes the same frames into both, as much as both have room for.
  - Game music plays on both, in step. The static stays on the clear player.
  - Volumes are `sound` at `loud × clear_and_far(mix).x` and `far` at `loud × .y`.
  - `duck()` is the least `distance_mix` of the radios heard, or 1.0 with none. Music eases to it as now.

- [ ] **Step 1: Write the failing tests.**

```gdscript
func test_loudness(t):
	t.eq([RadioDial.reach(0), RadioDial.reach(1), RadioDial.reach(10)], [0.0, 6.0, 40.0], "")
	t.ok(absf(RadioDial.reach(6) - 24.889) < 0.01 and RadioDial.reach(3) < RadioDial.reach(4), "a straight line")
	t.eq([Radios.loudness(2.0, 40.0), Radios.loudness(40.0, 40.0), Radios.loudness(30.0, 24.889), Radios.loudness(1.0, 0.0)], [1.0, 0.0, 0.0, 0.0], "")
	t.ok(Radios.loudness(39.0, 40.0) > 0.0, "cranked, heard right across the land")

func test_distance_mix(t):
	t.eq([Radios.distance_mix(10.0, 40.0), Radios.distance_mix(20.0, 40.0), Radios.distance_mix(40.0, 40.0)], [0.0, 0.0, 1.0], "")
	t.near(Radios.distance_mix(30.0, 40.0), 0.5, "")
	t.ok(Radios.clear_and_far(0.0).is_equal_approx(Vector2(1, 0)) and Radios.clear_and_far(1.0).is_equal_approx(Vector2(0, 1)), "")
	t.near(Radios.clear_and_far(0.5).x, sqrt(0.5), "equal power")

func test_duck(t):
	# radio("game", true, 10) at CELL; middle m.
	# Ears at m + (10, 0): duck 0.0. At m + (30, 0): duck 0.5, and music.duck is 0.5. At m + (41, 0): duck 1.0.
	# Add a knob-1 radio 5 tiles from the ears at m + (30, 0) (its mix is 0.741): duck stays 0.5, the clearest decides.
	# Off: 1.0. Still being built: 1.0. Radio slider 0: 1.0, and no streams. Muted: 1.0. Crackling at NEAR: 0.0 (as today).

func test_two_players_per_radio(t):
	# A streaming radio (tone), knob 10, ears NEAR:
	t.eq([heard.sound.bus, heard.far.bus], [&"Radio", &"Radio far"], "")
	t.near(heard.far.volume_db, Volume.to_db(0.0), "clear up close")
	# Ears at m + (30, 0): both volumes are near Volume.to_db(loud * sqrt(0.5)).
	t.ok(heard.far.playing and heard.far_playback != null and heard.playback != null, "both fed from the one stream")

func test_two_radio_buses(t):
	# Two Radios made: exactly one bus named "Radio" and one "Radio far", both send to &"Master" at RadioDial.BUS_DB.
	# The far one has an AudioEffectLowPassFilter at FAR_LOW_PASS_HZ and an AudioEffectReverb.

func test_far_cranked_radio_counts(t):
	# Ears NEAR. triplej knob 10 at CELL + (20, 1) (20 tiles, loud 0.539); doublej knob 2 at CELL (1 tile, 0.2);
	# jazz knob 6 at CELL + (10, 1) (10 tiles, 0.431).
	t.eq(radios.streams(), ["jazz", "triplej"], "the two loudest where I am, by the new loudness")
	t.eq(radios.status_of(<doublej radio>), "static", "")
```

- [ ] **Step 2: Run** `bash $S/prun/t.sh radios`. Expected: FAIL, with `reach` not found.
- [ ] **Step 3: Implement** the Interfaces above. Update `tests/test_radios.gd`'s other uses of `loudness` and `FAR`.
- [ ] **Step 4: Run** `bash $S/prun/t.sh radios radio music sounds`. Expected: all pass.
- [ ] **Step 5: Commit** `bash $S/prun/keep.sh "Radio reach by volume, muffled and echoey far off, music back by degrees"`

### Task 5: Which side a radio is on

**Files:**
- Modify: `view/radio/radios.gd` (`_heard`, `_place`, `_player`), `view/main.gd` (drop `_radios.on_screen = screen.on_screen`)
- Test: `tests/test_radios.gd`

**Interfaces:**
- `const EAR_GAP_DB := 3.0`
- `static func side_of(ears: Vector2, at: Vector2, right: Vector2) -> float`. It is the dot of `(at - ears).normalized()` with `right.normalized()`, in -1..1, and 0.0 within 0.05 tiles. Radios passes `Iso.right()`.
- `static func ears(side: float) -> Vector2` gives the (left, right) gains Godot's `AudioStreamPlayer2D` gives a player placed at `side * spread()` of the screen width off the middle, with `panning_strength` 1.0. That is `pan = side * spread() * g * 0.5`, `Vector2(0.5 - pan, 0.5 + pan)`, where `g = ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5)`. Check this formula against the 4.8 source (`scene/2d/audio_stream_player_2d.cpp`, `_update_panning`) before relying on it. If it differs, follow the source and keep the tests.
- `static func spread() -> float` is the share of the screen width that puts the far ear `EAR_GAP_DB` down at `side = ±1`. With `k = db_to_linear(-EAR_GAP_DB)` it is `0.5 * (1 - k) / (1 + k) / (g * 0.5)`.
- `_place(player, side)` sets `position.x = middle.x + side * spread() * width`. Both of a radio's players go there. Radio players have `panning_strength = 1.0`. `Sounds` is unchanged.

- [ ] **Step 1: Write the failing tests.**

```gdscript
func test_side_of(t):
	var e := Vector2(10.5, 11.5)
	t.near(Radios.side_of(e, e + Iso.right(0) * 5.0, Iso.right(0)), 1.0, "to my right")
	t.near(Radios.side_of(e, e - Iso.right(0) * 5.0, Iso.right(0)), -1.0, "")
	t.near(Radios.side_of(e, e + Iso.up(0) * 5.0, Iso.right(0)), 0.0, "straight ahead is centred")
	t.near(Radios.side_of(e, e - Iso.up(0) * 5.0, Iso.right(0)), 0.0, "and behind")
	t.near(Radios.side_of(e, e, Iso.right(0)), 0.0, "on top of me")
	t.near(Radios.side_of(e, e + Iso.right(0) * 5.0, Iso.right(1)), 0.0, "turning the camera turns the side")

func test_gentle(t):
	var gap := func(side: float) -> float: var g: Vector2 = Radios.ears(side); return linear_to_db(minf(g.x, g.y) / maxf(g.x, g.y))
	t.ok(absf(gap.call(1.0) + Radios.EAR_GAP_DB) < 0.01, "3 dB, straight out to the side: %s" % gap.call(1.0))
	t.near(Radios.ears(0.0).x, Radios.ears(0.0).y, "")
	t.ok(Radios.ears(-1.0).x > Radios.ears(-1.0).y, "left is louder on the left")
	t.ok([-1.0, -0.5, 0.5, 1.0].all(func(s): return gap.call(s) >= -Radios.EAR_GAP_DB - 0.01), "never more")

func test_players_placed_by_side(t):
	# A radio straight out to my right, in the tree: sound.position.x and far.position.x are both near
	# middle.x + Radios.spread() * width, and panning_strength is 1.0. Straight ahead: near middle.x.
```

- [ ] **Step 2: Run** `bash $S/prun/t.sh radios`. Expected: FAIL, with `side_of` not found.
- [ ] **Step 3: Implement** the Interfaces above.
- [ ] **Step 4: Run** `bash $S/prun/t.sh radios sounds`. Expected: all pass.
- [ ] **Step 5: Commit** `bash $S/prun/keep.sh "Radios: a gentle sense of which side they're on"`

### Task 6: The whole suite, How to play, and the changelog

**Files:**
- Modify: whichever file the diagnosis points to. The likely ones are `tests/run.gd` (`_run_test`) and `tests/test_radios.gd` (`test_radio_volume_row`).
- Modify: `CHANGELOG.md`, the radio lines under 0.3.0.

- [ ] **Step 1: Reproduce.** Run the whole suite in the background. Expected: `test_radios.gd::test_radio_volume_row` fails "How to play fits", or 0 failed. If it passes, run it twice more before calling it unreproduced.
- [ ] **Step 2: Find what leaks into it** (superpowers:systematic-debugging). Bisect with `bash $S/prun/t.sh <earlier> radios` pairs, for the files before `test_radios.gd`. From reading, check these first:
  - The menu is added straight under `around`, not through `press_esc`, so it is never centred. Whether it fits depends on its size alone.
  - Its size comes from `Pixels.of` and `Brush.screen_scale`. These read the root window's `size`, `content_scale_size` and `content_scale_factor`. Each `Main`'s `UiSize._fit` sets `content_scale_factor`, and no test puts it back.
  - `user://test_view.cfg` keeps a camera turn, and `ui_size.cfg` sits in the shared test appdata.

  Write the cause in the commit message.
- [ ] **Step 3: Fix it at the source.** If it's window state, `tests/run.gd` `_run_test` puts the root window's `size`, `content_scale_size`, `content_scale_factor` and `mode` back to how they were at the start of the run, beside `Iso.turn = 0`. Don't weaken the check. If the check itself is shown to be wrong, say why in the commit.
- [ ] **Step 4: Run the whole suite twice.** Expected: `0 failed` both times.
- [ ] **Step 5: Update CHANGELOG.md** under 0.3.0. Replace "The game's own music fades out while you can hear a radio that's on." with "The game's own music fades out near a radio that's on, and back in as you walk away." Add:
  - "Put a radio on a picnic table, prep table, counter or crate, or on the ledge of a serving window or an open window. It goes where the table goes, and taking the table or window down gives you the radio back."
  - "A radio's panel looks like the radio. Twist the tuning and volume knobs, or click a station."
  - "The louder a radio's turned up, the further it carries, right across the land at full volume. Far off it sounds muffled and echoey."
  - "You can hear which side a radio's on."
- [ ] **Step 6: See it in the game.** Write a scratch script, as in Task 3. It puts a radio on a picnic table and another on a serving window's ledge, at dusk. It moves the table, then walks out to 10, 25 and 40 tiles from a cranked radio. It saves a screenshot at each and prints `Radios.duck()` and each player's volume. Look at the screenshots. The sound itself is for the owner to judge by ear.
- [ ] **Step 7: Commit** `bash $S/prun/keep.sh "Radio round two: whole suite passing, changelog"`
