# Buildings, step 1: plans and walls. Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Friends can make a hammer at a workbench, draw a building for free, and put up its floors, walls and doors together, which people and drivers then walk through properly.

**Architecture:** Every place a piece can go has one name, a `Vector2i` called `at`, in half tiles. The host's `Homestead` owns finished pieces and plans, and sends changes as it does now. Walking and finding a way take blocked tiles and blocked edges together. The view draws pieces in batches, because there can be thousands.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run with `bash prun/t.sh <names>`, and plays with `bash prun/play.sh <name>`.

**Spec:** `docs/superpowers/specs/2026-12-15-buildings-design.md`, step 1 only. The owner approved it on 15 December 2026.

## Global Constraints

- Version 0.3.0. Save format 2. Formats 1 and 2 both open. 0.1.0 and 0.2.0 must refuse a format 2 save, and not fall back to an earlier morning of it.
- A request from a player is at most 2,048 bytes and may only hold plain types (`net/messages.gd`).
- Goods are never lost or made, except that a wall someone shut in takes down may lose what no storage has room for.
- Numbers: workbench 10 wood + 2 stone, two tiles. 1 wood = 2 planks, and back. 1 stone = 3 bricks. Hammer 2 wood + 1 stone. Floor 1, wall 2 planks or bricks. Door 3 planks. 2,000 planned pieces each.
- Names: "Low stone wall", "Park bench", "Boardwalk". Saved names (`wall`, `bench`, `deck`) never change.
- Every count takes Shift for 10 and Ctrl + Shift for 100, through `Clicks`.
- All words in plain English and the pixel font. People are Male or Female with pictures, and text never uses a pronoun for a person.
- Windows, roofs, lamps, the phone book and the inside view are not in this step.

## Review Focus

1. Two people hit the same plan in the same moment: one piece goes up, and it's paid for once. (Task 3)
2. Someone stands in a doorway or on an edge when a wall would go up there: refused, and nobody's stuck. (Task 3)
3. A driver is inside when the door is replaced by a wall: the driver still gets back to the car. (Task 2)
4. The last floor tile is taken up while a friend's crate, or a wall, stands on it: refused with the reason. (Task 3)
5. A friend joins while a big area is being drawn, then loses the connection: everyone's copy still matches. (Task 3)

---

### Task 1: Where pieces go

**Files:** Create `rules/edges.gd`, `rules/pieces.gd`, `tests/test_pieces.gd`. Modify `rules/things.gd`.

**Interfaces, produced:**
- `at: Vector2i` in half tiles: the middle of a tile is `cell * 2 + ONE` (both odd). An edge has exactly one even number. A corner has two, and is never valid.
- `Edges.of_cell(cell) -> Vector2i`, `Edges.cell_of(at) -> Vector2i`, `Edges.is_cell(at) -> bool`, `Edges.is_edge(at) -> bool`
- `Edges.between(a, b) -> Vector2i` for two tiles side by side, `Edges.sides(edge) -> Array[Vector2i]` (its two tiles, lowest first), `Edges.around(cell) -> Array[Vector2i]`
- `Edges.nearest(spot: Vector2) -> Vector2i`, `Edges.middle(at) -> Vector2`, `Edges.rect(edge) -> Rect2` (as thick as a wall, reaching over its corners)
- `Edges.is_clear(from: Vector2, to: Vector2, walls: Dictionary) -> bool`
- `Things.PIECES`: `timber_floor`, `stone_floor`, `timber_wall`, `stone_wall`, `door`, each `{name, cost, is_floor, stops, about}`. `Things.about(what) -> Dictionary` looks in `BUILDS`, then `PIECES`.
- `Things.STORABLE := GOODS + ["planks", "bricks"]`, both new in `ITEMS` with no price.
- `Pieces.laid(what, from: Vector2i, to: Vector2i, is_area: bool) -> Array[Vector2i]`: floors fill the tiles between. Walls make a straight line from one edge to another, or with `is_area` go around the tiles between. A door is only ever `[from]`.

- [ ] **Tests:** `test_edges_have_one_name` (`between(a, b) == between(b, a)`, and both of its `sides` list it in `around`). `test_nearest_edge` (a spot 0.1 inside each side of a tile gives that side). `test_a_room` (a 6 by 5 area gives 30 floors and 22 walls, no edge twice). `test_a_line_stays_straight` (from a vertical edge to anywhere only gives vertical edges in one row). `test_clear_lines` (a wall blocks a line across it, at its very end too, and not one beside it). `test_nonsense` (corners give `[]`).
- [ ] **See them fail, write it, see them pass:** `bash prun/t.sh pieces`
- [ ] **Commit**

### Task 2: Walls stop people and drivers

**Files:** Create `rules/obstacles.gd`. Modify `rules/plot.gd`, `sim/walking.gd`, `sim/traffic.gd`, `sim/homestead.gd`, `view/folks.gd`, `net/session.gd:343`. Test `tests/test_walls.gd`.

**Interfaces, produced:**
- `Obstacles`: `cells: Dictionary`, `edges: Dictionary` (walls only, never doors).
- `Plot.blocked(state) -> Obstacles`. `Plot.way`, `Plot.beside`, `Walking.step`, `is_free` and `way_out` take an `Obstacles`.
- `Homestead.in_the_way() -> Obstacles`: kept until something built, grown or cut changes it.
- State gains `floors {cell: {what, drew, built}}` and `walls {edge: {what, drew, built}}`.

- [ ] **Tests:** `test_nobody_walks_through_a_wall` (all four sides, at frame times from 1/240 to 1 second, straight and slanted, never crosses). `test_a_doorway_never_catches` (from 40 spots and slants on both sides, someone pushing through gets through). `test_sliding_along_a_wall`. `test_corners_are_shut` (two walls meeting let nobody between). `test_drivers_use_the_door` (a crate in a closed room is reached through its door; with no door it's `no_way`). `test_walled_in_while_shopping` (Review Focus 3: every vehicle leaves). `test_built_in_front_of_a_driver` (a wall across the way makes them go round).
- [ ] **See them fail, write it, see them pass:** `bash prun/t.sh walls traffic homestead`. A driver checks the next step of their way, and looks for a new one if it's blocked.
- [ ] **Commit**

### Task 3: Planning, building, taking down

**Files:** Create `sim/pockets.gd`. Modify `sim/homestead.gd`, `net/session.gd`. Test `tests/test_building.gd`, `tests/test_session.gd`.

**Interfaces, produced:**
- `Pockets.new(land: Homestead, name: String)`: a working copy of someone's hotbar and the storage within 8 tiles, nearest first. `has(goods) -> bool`, `take(goods) -> bool`, `give(goods) -> bool` (each all or nothing), `without(id)`, `keep()` writes it back. `_pay` and `_take_down` use it, so what a crate cost can go into storage too.
- State gains `plans {at: {what, by}}`.
- Requests: `plan {what, from, to, is_area}`, `unplan {from, to}` (every plan whose `at` is in that rectangle), `build_piece {at}`, `take_piece {at}`.
- Changes: `{"do": "plans", "what", "by", "list": [at]}` with `what` `""` for clearing, and `{"do": "piece", "at", "piece"}` with `null` for gone. A piece going up clears its plan.
- `Homestead.why_not_piece(state, what, at, spots) -> String`, shared with the view.
- Words: "Lay a floor there first.", "Clear the land there first.", "Take its walls down first.", "Move what's on it first.", "Campfires stay outside.", "Needs 2 more planks.", "You need a hammer for that.", "That's as much as one person can plan."

**Rules:** Planning needs a hammer, building doesn't. Plans skip what's off the land and what's already there. A wall needs a finished floor on one side; hitting one whose floor is only planned builds that floor instead. A piece over a different one swaps it and gives back the old one's goods. A floor takes up any path under it and gives it back. No path or campfire goes on a floor. No build goes across a wall, and no wall goes across a build. Reaching, hitting, opening and getting into bed need `Edges.is_clear`; placing, paying and building pieces don't. Nothing grows on floors or beside them.

- [ ] **Tests:** `test_two_people_hit_one_plan` (Review Focus 1). `test_planning_is_free_and_needs_a_hammer`. `test_floor_first`. `test_a_door_over_a_wall_gives_the_wall_back`. `test_goods_are_never_lost_or_made` (900 random plan, build, take and store requests by two people: every wood, plank, stone and brick still adds up). `test_nobody_gets_walled_into_a_wall` (Review Focus 2). `test_floors_that_hold_something_up` (Review Focus 4). `test_shut_in_with_full_hands`. `test_no_reaching_through_walls`. `test_the_most_one_person_can_plan`. `test_nonsense`. In `test_session.gd`: `test_joining_while_someone_draws` (Review Focus 5), `test_saves_from_before_buildings` (format 1 opens; the file it then writes is format 2, and a copy of the old check refuses it and its earlier mornings), `test_broken_buildings_are_never_offered`.
- [ ] **See them fail, write it, see them pass:** `bash prun/t.sh building session homestead walls`
- [ ] **Commit**

### Task 4: The workbench and the hammer

**Files:** Create `view/panels/bench_panel.gd`. Modify `rules/things.gd`, `sim/homestead.gd`, `view/main.gd`, `view/hands.gd`, `view/screen/hud.gd`, `view/screen/icon_pictures.gd`, `view/build_look.gd`, `view/goods_look.gd`. Test `tests/test_bench.gd`.

**Interfaces, produced:**
- `BUILDS.workbench` with `"makes": true`, under the new heading "Making".
- `Things.RECIPES {item: {takes: {item: many}, gives: many}}` for planks, bricks, wood and hammer.
- Request `make {id, item, many}`, where `many` is how many times over, from 1 to 999. It makes as many as there's goods and room for.
- A person's `has_hammer: bool`. `Hands.has_hammer_out: bool`.

- [ ] **Tests:** `test_what_the_bench_makes` (each recipe, both ways for wood). `test_it_only_makes_what_fits`. `test_one_hammer_each`. `test_making_uses_storage_nearby`. `test_drivers_never_buy_planks`. `test_shelves_hold_planks_and_racks_do_not`.
- [ ] **See them fail, write it, see them pass:** `bash prun/t.sh bench keep homestead`
- [ ] **Play:** open the bench, make planks with a click, Shift and Ctrl + Shift, and make a hammer. It appears beside the hotbar, and H picks it up.
- [ ] **Commit**

### Task 5: Drawing it

**Files:** Create `view/piece_look.gd`, `view/houses.gd`, `view/plan.gdshader`. Modify `view/main.gd`, `view/first_look.gd`.

**Interfaces, produced:**
- `PieceLook.mesh(what, is_low := false) -> Mesh`, `PieceLook.standing(at) -> Transform3D`
- `Houses`: `show_all(state)`, `change(change)`, `step(seconds, me: Vector2, people: Array)`. One `MultiMesh` for each look, filled again at most once a frame. Each door is its own node, and opens for anyone within 1.1 tiles.
- `Houses.building_of(state, cell) -> Dictionary` of the tiles that join up with this one, `{}` if it isn't a floor.

**Rules:** Plans are pale and see-through in the game's dotted style. While I'm on a finished floor, walls of that building with floor behind them, as the camera sees it, are knee high: an edge across x with floor on its lower side, or across y with floor on its higher side.

- [ ] **Test:** `test_which_walls_drop` in `test_pieces.gd`, for an L-shaped building.
- [ ] **Pictures by day and night:** a plan on rough land, half built, finished from outside, standing inside, a person in the doorway, timber beside stone, 800x600.
- [ ] **Check the speed:** 1,500 floors and 1,500 walls drawn, with no frame over 16 ms after loading.
- [ ] **Commit**

### Task 6: The hammer's controls

**Files:** Modify `view/hands.gd`, `view/main.gd`, `view/panels/build_menu.gd`, `view/panels/build_row.gd`, `view/panels/build_shot.gd`, `view/screen/hud.gd`, `view/around/esc_menu.gd`, `view/screen/guide.gd`.

**Rules:**
- A "Building" heading: Floor, Wall and Door, with a timber or stone switch on the first two. Without a hammer it says to make one at a workbench.
- `Hands.DRAWING`: drag paints. Shift and drag is a straight line, Ctrl + Shift and drag an area. Two buttons above the hotbar do the same, for anyone whose keyboard changes language. A note by the mouse says "22 walls, 44 planks". R, Esc and right click work as they do for placing.
- Taking down: a click takes a plan or one piece. Shift or Ctrl + Shift and drag only clears plans.
- Holding the mouse on a plan builds it, one piece a hit, and goes on to the next one in reach. With an axe, pickaxe or scythe in hand, trees and rocks come first.
- With the hammer in hand, pointing at a plan says who drew it and what it needs. Pointing at a finished building says who drew it and who built it.
- The line under the clock carries on after the first sale: make a workbench, make a hammer, draw a floor and walls, build them.

- [ ] **Play with real clicks:** draw a 6 by 5 room with an area, put in a door, build it all by holding the mouse, walk in and out, clear a plan, and take down a wall.
- [ ] **Commit**

### Task 7: Plans for everything else, and credit

**Files:** Modify `sim/homestead.gd`, `net/session.gd`, `view/builds.gd`, `view/hands.gd`, `view/panels/bench_panel.gd`, `view/panels/morning_card.gd`. Test `tests/test_building.gd`, `tests/test_bench.gd`.

**Interfaces, produced:**
- State gains `wanted {id: {what, cell, turn, by}}`: builds planned from the E menu, numbered with `next_id`. Placing something you can't afford plans it. Requests `want {what, cell, turn}`, `start {id}`, `unwant {id}`.
- `Homestead.still_needed(state) -> Array[{cells, pieces, needs: {item: many}}]`, one for each building with plans, the biggest first, less what's in storage.
- `today.drew` and `today.built`, `{name: many}`, for the morning report.

- [ ] **Tests:** `test_planning_a_crate`, `test_two_people_start_one_crate` (paid once), `test_still_needed` (a 6 by 5 room with one door needs 30 + 42 + 3 = 75 planks, 38 wood), `test_the_morning_says_who_built`.
- [ ] **Play:** the bench shows 75 planks, makes them with one click, and says it uses 38 wood first.
- [ ] **Commit**

### Task 8: Finish

- [ ] Version 0.3.0 and its `CHANGELOG.md` entry. How to play lists H, Shift and Ctrl + Shift.
- [ ] All tests, and one play with two copies of the game building one house.
- [ ] Two fresh reviewers, as `CLAUDE.md` asks: one on correctness, saves and co-op, one playing it as a newcomer and checking the numbers. Check what they say, fix what's real, and have the fixes checked.
- [ ] Copy to `place/game`, commit, and tell the owner what was found.
