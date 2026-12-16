# Smoother hitboxes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Trees, stumps, logs and rocks block only at their foot. Bushes slow you instead of blocking. Bumping into
anything round, or just clipping a corner, slides you past it.

**Architecture:** A new rules file works out where each wild thing stands and its body. `Obstacles` keeps solid wild
tiles in `grown`, apart from built `cells`. Tile planners still count `grown`. `Walking` checks bodies in the 3×3
tiles round a person instead of the whole tiles.

**Tech Stack:** Godot 4.8 GDScript. Tests run with `godot_console --headless --path . --audio-driver Dummy -s tests/run.gd -- res://tests 300`.

**Spec:** `docs/superpowers/specs/2026-12-17-smoother-hitboxes-design.md`

## Global Constraints

- Nothing on screen moves: `WildLook.standing` gives the same transforms as before.
- Old saves load, and nothing is added to the network or to saves.
- `Obstacles.is_taken` / `is_open` answer exactly as before for every tile.
- Walls, built tiles, boxes and vehicles block as before.

## Review Focus

- A person already standing where a tree has just grown, or one that's just been planted: `way_out` still gets them out.
- Two trunks too close together to fit between: nobody squeezes through or jitters between them.
- A trunk beside a wall or building tile: pushing out of the trunk never puts anyone inside the wall.
- Walking to bed or in from the road through a forest: the straightened walk still never cuts through a trunk.
- A thick forest: one step checks only 9 tiles, whatever the forest's size.

---

### Task 1: Where wild things stand, and their bodies

**Files:**
- Create: `game/rules/wild_body.gd` (`class_name WildBody`)
- Modify: `game/view/wild_look.gd` (`standing` uses `WildBody.placed`)
- Modify: `game/rules/things.gd` (WILD entries get `"body"` / `"slows"`)
- Test: `game/tests/test_wild_body.gd`

**Interfaces:**
- Produces: `WildBody.placed(cell: Vector2i, what: String) -> Dictionary` `{variant: int, foot: Vector2, turn: float, size: float}`
- Produces: `WildBody.of(cell: Vector2i, what: String) -> Array` `[Box, round: float]`, or `[]` for nothing solid. Cached.
- Produces: `WildBody.SLOW_REACH := 0.45`
- Things.WILD body values (× size): gum `{"round": 0.2}`, gum_stump 0.24, wattle 0.1, wattle_stump 0.15, rock 0.3,
  boulder 0.48, log `{"round": 0.2, "long": 1.1}` (along the turned local z, so the Box angle is `-turn`), bush `"slows": 0.5`.

- [ ] Tests: `placed` matches the old `standing` numbers for 200 cells. Every body sits inside its mesh's foot (the
  mesh AABB on the ground, turned and scaled). Bush, grass, sapling have no body.
- [ ] Build it, run the tests, commit.

### Task 2: Obstacles and walking

**Files:**
- Modify: `game/rules/obstacles.gd` (`grown`, `is_taken`, `is_open`, `body_near`, `slowing`)
- Modify: `game/rules/plot.gd` (`blocked` fills `grown`)
- Modify: `game/sim/walking.gd` (bodies in `is_free`, push-out, corner slip, bush slowing)
- Test: `game/tests/test_hitboxes.gd`

**Interfaces:**
- Produces: `Obstacles.grown: Dictionary` `{cell: what}` for solid wild things
- Produces: `Obstacles.bodies_near(spot: Vector2) -> Array` of `[Box, round]` from the 3×3 tiles
- Produces: `Obstacles.slowing(spot: Vector2) -> float`, 1.0 or the bush's `slows`

- [ ] Tests:
  - walking along a row of gums in neighbouring tiles at their middles gets between them;
  - walking into a lone gum's trunk slides round it and ends past it;
  - a gum's tile corner can be stood on, its trunk can't;
  - two trunks 0.6 apart can't be walked between;
  - walking through a bush takes about twice as long as open ground;
  - walking straight at a built tile clipped by 0.1 slips past it, while one hit square on still stops you;
  - a trunk beside a wall never pushes anyone into the wall;
  - `is_taken` / `is_open` are unchanged for wild tiles;
  - `way_out` frees someone standing on a trunk.
- [ ] Build it, run the whole suite, commit.

### Task 3: Seen in the game, changelog

- [ ] Walk through an overgrown forest in a test window (`--position 4640,90`, `no_focus`), take pictures.
- [ ] CHANGELOG line under "0.4.2 (not out yet)". Commit.
