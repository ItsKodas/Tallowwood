# Walk to bed on Z Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Z with a free bed within about 15 m of walking walks me to it and puts me in it; otherwise Z works as before.

**Architecture:** A new view-side `ToBed` (my PC only) finds the nearest free bed with `Plot.way`, straightens the way like
`Arrival.way_in`, and walks `folks.spot` along it. At the end it asks the host `lie_down` with the bed, as F does. Nothing new
goes between PCs or into saves.

**Tech Stack:** Godot 4.8, GDScript. Tests: `godot --headless --path game -s tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-16-walk-to-bed-design.md`

## Global Constraints

- `NEARBY := 15.0` metres, measured along the straightened way.
- All words pixel text, fit at 1090x617. No he/she/they in game text.
- Host stays authoritative: only `lie_down` is asked, nothing new is sent or saved.

## Review Focus

- Standing right beside the bed already: no walk, straight in (way of one point).
- A bed beside another bed (shared standing tiles): the one reached is the one asked for.
- The way ends somewhere the host accepts `lie_down` from (beside, not behind a wall, at a used side).
- Something built across the way mid-walk: it looks again once, then stops, never walks through it.
- A far bed's "Sleep in that bed?" panel must not close at once for being out of reach.

---

### Task 1: ToBed, finding and walking

**Files:** Create `game/view/to_bed.gd`. Test: `game/tests/test_to_bed.gd`.

**Interfaces (produces):**
- `static func is_free_bed(state: Dictionary, id: int) -> bool`: finished bed or swag, nobody's in it.
- `static func nearest(state: Dictionary, from: Vector2, blocked: Obstacles, skip := []) -> Dictionary`: `{bed: int, way: Array[Vector2]}` (way starts at `from`, ends in the middle of a standing tile), or `{}`.
- `func _init(found: Dictionary)`; `var bed: int`; `var facing: float`; `var skip: Array`; `var has_looked_again: bool`.
- `func step(spot: Vector2, seconds: float, blocked: Obstacles) -> Vector2`; `func is_there() -> bool`; `func is_stuck() -> bool`.

- [ ] Tests: the nearer of two beds; a taken bed skipped (`set_person(JO, {"asleep": true, "bed": id})`); an unfinished one skipped; one 20 m off gives `{}`; a bed walled round (blocked cells round its standing tiles) gives `{}`; `skip` passes a bed over; the way has nothing to walk through (`Arrival._is_clear`) and from its end the host's `lie_down` gives `""`; stepping from start reaches the end within `length / Walking.SPEED + 1` seconds and every spot is `Walking.is_free`.
- [ ] Run, see them fail; write `to_bed.gd`; run, see them pass; commit.

### Task 2: Z walks there

**Files:** Modify `game/view/main.gd`, `game/view/panels/sleep_panel.gd`, `game/view/hands.gd` (public `point_out(id)` showing the standing tiles with `_sides`).

- `ask_to_sleep(0)`: if `ToBed.nearest` finds one, ask with `SleepPanel.new(bed, true)` ("Sleep in that bed?", no ground warning) and point the bed out.
- `_go_to_sleep(bed)`: a bed I can't reach from here starts the walk (getting up first if seated); a reachable one or 0 asks `lie_down` as now.
- Each frame before `folks.step`: stop if asleep, knocked out, keys taken or a move key's down; bed taken or gone → next nearest skipping it, or stop and say `Homestead.TAKEN`; stuck → look again once; there → `lie_down`.
- Any key but camera turn and zoom, Esc, a mouse button, and the Sleep button stop it. Z only stops it.
- The line above the hotbar: "Going to bed", Esc "Stop".
- The far-bed panel closes once I've moved 1 m from where I asked, not for being out of reach.
- [ ] Run all tests; see it working in the game (Z near a bed, through a door, taken on the way, cancel with a move key); commit.
