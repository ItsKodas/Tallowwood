# Cosier starting buildings: build plan

**Goal:** timber and stone buildings, their roofs and the starter shack get the look in the design, with nothing about how they work changed.

**Design:** `docs/superpowers/specs/2026-12-25-cosy-buildings-design.md`, approved by the owner on 25 December 2026. Read it first.

**How it's built:** `PieceLook` and `RoofLook` stay the only way in, so everything that asks for a piece's shape gets the new one. Walls stay one shape for each edge. A roof stays one shape for each building, with its slopes cut into real rows.

**Run by:** one session, task by task, with one fresh reviewer at the end.

## Rules for every task

- No new tests and no test runs without the owner's OK. Each task is checked with pictures from throwaway `game/tests/zz_*.gd` scripts, which are never committed.
- Nothing saved or sent changes. Everything's worked out from `state` on each PC, the same on all of them: chance comes from `hash()` of a place, never `randf()`.
- Keep `PieceLook.HIGH`, `LOW`, `LEDGE`, `LINTEL`, `HATCH_LEDGE`, `HATCH_LINTEL`, the door's sizes and `Tops.LEDGE_DEPTHS`.
- Walls come out no more than 0.12 inside and 0.17 outside, except sills, awnings and steps.
- At the big stop of the design: at most 1.6 times today's triangles, 100 more draws and 0.1 ms more graphics time. A 16 by 16 L-shaped roof in 40 ms.
- Pictures from all eight sides, day and night.

## Files

| File | What it's for |
|---|---|
| `view/roof_cover.gd` (new) | `RoofCover`: cuts flat slopes into shingles, tiles or copper sheets, and puts a cap along each ridge |
| `view/roof_look.gd` | The roof's height, its ends, edges and flat ones |
| `view/timber_look.gd`, `view/stone_look.gd` (new) | What a wall of each is made of, both faces |
| `view/piece_look.gd` | Which shape a piece is: sides, versions, joins, posts |
| `view/houses.gd` | Which pieces and posts stand where, and which rooms are lit |
| `view/chimneys.gd` (new) | `Chimneys`: where they stand, and whether they smoke |
| `view/wall_foot.gd` (new) | `WallFoot`: doorsteps, tufts and stones |

## Task 1: Roofs

- [ ] `Roofs.EAVES` 0.4. In `RoofLook._shape`, past the walls a slope only falls a fifth as fast, so the edge doesn't hide the windows.
- [ ] `_eaves` cuts each tile at 0, 0.4, 0.5, 0.6 and 1 instead of in quarters.
- [ ] `RoofCover.lay(faces: Array, of: String, color_at: Callable) -> Blocks`, where `faces` is the triangles `_square` makes. It joins those in one plane into outlines, and cuts each into rows that are 0.42 deep, measured from the wall, so rows meet at corners.
- [ ] Shingles 0.46 wide, uneven, with moss on about one in five of the lowest row and hardly any above. Tiles all one width, with a round cap on each ridge. Copper in sheets half a tile wide with raised seams, coloured by age.
- [ ] The lowest row's edge is one straight line, for gutters later.
- [ ] `make` gives `{sheet, top, under}`. The sheet's plain, and `Hiding` tests that.
- [ ] Ends in lapped boards or stones, with a crossed frame on timber gables three or more tiles wide. Edges get a real board, and rafter ends along the low sides.
- [ ] `roof.gdshader` stops painting rows, and keeps the ceiling, cutaway, thinning and lamplight.
- [ ] Pictures: four designs and three covers over one tile, 1 by 6, L, T, a notch and a courtyard. Time a 16 by 16 L. Tallowwood's street.
- [ ] Commit, and send the owner pictures.

## Task 2: Walls, windows, doors and floors

- [ ] `PieceLook.mesh(what, joins, fades, is_low, side, version)`. `side` is one of `BOTH_OUT`, `BOTH_IN`, `LOW_IN`, `HIGH_IN`, for which side of the edge is in the room.
- [ ] `PieceLook.side_of(state, edge, closed) -> int` and `version_of(edge) -> int` (0 to 2), used by `Houses`, `Drafting`, `mesh_at` and `Hiding`.
- [ ] `PieceLook.posts(state) -> Array`: `[{at, of, edges}]`, one for each corner, end or join, and slim ones inside every second tile.
- [ ] Timber, stone, windows, serving window, door and leaf, and floors, as the design says.
- [ ] `PieceLook.out_of(what, side) -> float`: how far out a face comes. `Builds` moves a wall lamp by it, and `StringsLook` a wall's hook.
- [ ] Pictures as in the design, with the big stop's numbers.
- [ ] Commit, and send the owner pictures.

## Task 3: The shack

- [ ] Old pieces stay grey. A few old boards are missing while the tile inside has no roof. Beams show in `Shack.floor_gaps`.
- [ ] Pictures as found, half mended and mended. Commit.

## Task 4: Chimneys and smoke

- [ ] `smokes: true` on `oven`, `furnace` and `bbq` in `Things.BUILDS`.
- [ ] `Chimneys.where(state, gone: Array) -> Array`: `[{at: Vector2, ids: Array}]`, worked out as the design says.
- [ ] They show, hide and cast shadows with the roof they're on.
- [ ] `Builds` says which are lit. Smoke comes out of the chimney only when it's showing and I'm not in that room.
- [ ] Pictures: by a wall, near the ridge, on a flat roof, two ovens together, moved, taken down. Commit.

## Task 5: Glowing windows

- [ ] `roofed` gets a third colour: whether that tile's room has a lamp on. `glass.gdshader` reads the tile behind the pane.
- [ ] Light on the ground: one for each run of joined windows, at most 12, only from what's spare of the 48, eased over a second.
- [ ] Pictures at night with lamps on and off. Commit, and send the owner pictures.

## Task 6: The foot of the walls

- [ ] Doorsteps, tufts and stones, only on bare ground. Pictures. Commit.

## Task 7: Finish

- [ ] The whole list of pictures in the design, and the big stop's numbers again.
- [ ] One fresh reviewer over the branch. Check what they say, fix what's real, have the fixes checked.
- [ ] Delete `zz_*.gd` and their `.uid` files. Merge to local main. No push.
