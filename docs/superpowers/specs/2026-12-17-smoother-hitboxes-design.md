# Smoother hitboxes: design

Approved by the owner on 17 December 2026 (in chat, bushes "walk through, slowed").

## Why

The owner: everything blocks by whole tiles, not by what you can see. You should be able to get through an overgrown
forest for the most part, and move about fluently round trees, bushes and rocks.

## Today

- `Plot.blocked()` puts every solid wild thing (gum, wattle, both stumps, log, bush, rock, boulder) in
  `Obstacles.cells`, so each blocks its whole tile. With a person's half-width (`Walking.ELBOW` 0.28) that's a
  1.56-wide square round a trunk about 0.4 wide.
- Each player's own PC moves them (`Folks._walk` → `Walking.step`) and sends the spot to the host. The host only
  clamps it. Others are drawn from what's sent.
- Travellers, staff, the walk to bed and the walk in from the road plan by tiles with `Plot.way`, using
  `Obstacles.is_open` / `is_taken`.

## Goals

- Trees, stumps and rocks block only at a round shape about the size of what you see at its foot. Logs block along a
  thin shape lying the way the log lies. Boulders stay big but round.
- Bushes don't block. Walking through one goes at half speed.
- Round shapes slide you round them. Clipping a building's corner by a little nudges you past it.
- Walls, buildings, storage and vehicles are as solid as before.

## Non-goals

- Travellers and staff keep planning round tree tiles exactly as now (the owner agreed). Changing how they plan routes
  is a bigger job.
- No change to the network, saves, or what grows where. Old saves load as before.
- Grass, weeds, flowers and saplings stay as they are: no slowing.

## Approaches

1. **Shapes looked up from the tiles round you (chosen).** Each solid wild thing gets a shape worked out from its
   tile and kind, the same on every PC, since where it stands already comes from its tile. Walking checks only the
   9 tiles round the person. Cheap however thick the forest.
2. **Every wild thing as a `Box` in `Obstacles.boxes`.** Reuses what lamp posts do, but `Walking` goes through every
   box every step, which is thousands in a forest. Too slow.
3. **Godot physics bodies.** Would replace the game's own walking, which the network and tests rely on. Far too big.

## Design

- Where a wild thing stands (its spot in the tile, turn and size) moves out of `WildLook.standing` into the rules, so
  the rules and the look share it. Same numbers as now, so nothing moves on screen.
- Each kind's body, in tiles, times its size (0.88 to 1.14):
  - gum: circle 0.16 (the trunk is 0.18 above its flared foot), gum stump 0.24, wattle 0.1, wattle stump 0.15
  - log: a capsule along the log, 1.0 long overall, 0.2 round
  - rock: a capsule 0.7 long, 0.21 round, set where each of the three rock shapes' stones actually lie (one sits well to
    the side); boulder: circle 0.42
  - bush: no body, slows to 0.5 within 0.45 of its middle
  - Each is checked against its drawn shape in a test: never wider than what's drawn at its foot.
- `Obstacles` keeps solid wild tiles apart from built ones (`grown`). `is_taken` and `is_open` still count them, so
  everything that plans by tiles is unchanged. `Walking` checks bodies instead of the tiles.
- `Walking.step`: after the tile moves, it pushes out of nearby bodies and boxes along the shortest way out, which
  slides round them. Walking straight into a built tile's corner, or the end of a wall or a door frame, that is only
  clipped by up to 0.2 slides sideways until clear. Nobody crosses a wall.
- Someone left just inside a body (the stump of a tree they were up against is wider than its trunk) is eased out the
  shortest way, before `way_out` falls back to the nearest free tile middle.
- No body reaches far enough to block the middle of a neighbouring tile, so walks planned from tile middle to tile middle
  (to bed, in from the road) always get through. A log's capsule is 1.0 long overall for this, a little shorter than
  drawn.

## Left to the builder

The exact numbers above, if the look shows they're off. Check them against the meshes in a test.
