# The map and turning the camera

*Design, 15 December 2026. The owner asked for it, and the parts marked "owner" are the owner's decisions. Anything marked "my
call" was decided by Claude and can be changed. This is the first of three projects, in the owner's chosen order: the map,
then parking and driveways, then a phone that replaces the Yellow Pages.*

## Why

The owner finds it hard to see the layout of the place from the slanted view. They want to see the whole plot at once and to
build from above, "like looking at a map, I think it would be easier to see things". Turning the camera helps with the same
problem in the normal view: you can look at the other side of a building or round a wall.

## Goals

- **M opens a map of the whole place (owner).** It shows building floor plans, every tile, and the edge of the plot you own.
- **You can build from the map (owner).**
- **The left and right arrow keys turn the camera (owner).**

## Non-goals

- Taking down real things, moving builds, or putting on roofs from the map. These still happen on foot (my call), so nobody
  can knock down a friend's shed from across the map.
- Cars and trucks on the map. Parking is the next project and can add them.
- Turning the map. The highway always stays along the bottom (my call).
- Smooth camera turning. Quarter turns only (my call).

## Anti-goals: it has failed if

- The map makes building feel like a spreadsheet, so friends stop walking around and meeting each other.
- Turning the camera breaks the pixel look: shimmering, uneven edges, or text that isn't crisp.
- Something looks right in one direction and wrong in another, such as walls that don't fade, trees that don't go see-through,
  shadows in the wrong place, or the cursor picking the wrong tile.
- One player's map or camera changes what another player sees.

## Constraints

- The owner's standing rules: all words are pixel text, nothing overflows at 1090x617, Male and Female are shown as icons only,
  and no he, she, they or them for a person.
- It works for 4 to 6 players, and up to 10. Anyone can join midway. Old saves still load. The map and the camera are each
  player's own and send nothing new between PCs, except the plans placed from the map, which already go through
  `Session.ask("want", ...)`.
- The game plan's Part 3 says "a locked isometric camera". This changes it to an isometric camera that turns in quarter steps.
  Part 3 is direction, not the owner's Part 1 decisions. Once this design is approved, the game plan line should be updated
  to match.

## Approaches considered

| | Picked | Trade-off |
|---|---|---|
| Map look | **A flat drawn plan (owner)** | Clear at a glance and cheap. The other option, the real 3D world seen from above, has roofs hiding floor plans and would need the camera's look reworked. |
| Drawing it | **A 2D picture drawn from the game state (owner, on Claude's suggestion)** | Always up to date, the same for everyone, and no 3D cost. |
| Building on it | **The existing building code, with the map as its pointer (owner, on Claude's suggestion)** | Every rule carries over: fitting, R to turn, free placement, side and front marks, plans. Separate map-only code would copy those rules and drift out of step. |
| What it places | **Plans (my call; the owner didn't object)** | You're usually far away, and normal building needs you close. Plans keep the walk and the teamwork. Real build sites from anywhere were turned down. |
| Turning | **The camera turns in quarter steps (owner, on Claude's suggestion)** | Everything that assumes a fixed camera learns the current direction. Turning the world instead would confuse positions sent between PCs, and smooth turning would make the pixel art shimmer. |

## The map

**Opening and closing.** M opens it. M or Esc closes it. It covers the whole game view, but the hotbar and the build menu stay
usable. The game keeps running behind it. My character stands still while it's open, because WASD pans the map instead. The
map closes by itself when something needs me: being knocked down, the morning card, a chat starting, or falling asleep.

**Which way round.** The highway runs along the bottom. Left and right match the game's default view, so the end of the road
that's on the right of the screen normally is on the right of the map too. In map terms, x (along the highway) grows to the
**left**, and y (away from the highway) grows **upwards**. See `Iso.RIGHT` and `Iso.UP`. The map never turns with the camera.

**What it shows**, drawn in this order:

1. **Ground**, one flat colour per kind: grass, dirt, gravel, crops and soil, water, floors, paths. The builder chooses the
   colours from the game's own palette (`Paint`), so it looks like One Dusk.
2. **Trees and rocks** as dots, so the land you could clear is visible.
3. **The highway and the strip across it** that players can walk to (`Plot.WANDERS`), drawn as road, so you know where you are.
4. **Builds** as their footprint, turned the way they stand. Free-placed builds are tilted. Each kind gets a colour from its
   build-menu category. Anything with a front (`Things.has_front`) gets a short tick on its front edge. Half-built builds are
   hatched. At the closer zoom levels the build's menu icon is drawn inside its footprint.
5. **Walls** as thick lines, **doors** as gaps with a thin swing line, **windows** (including serving windows) as thin double
   lines.
6. **Plans**, for builds, walls and floors alike, drawn pale. That's the same idea as the 3D plan look.
7. **The plot's edge**, `Rect2i(Vector2i.ZERO, Plot.SIZE)`, as a dashed line.
8. **People**: each player as a dot in their shirt colour with their name in pixel text. My own dot has a ring round it.

**Pixels (my call).** The map is drawn at full window pixels, not on the 3D view's one-third grid, so it gets about 13
pixels a tile when the whole plot fits at 1090x617. That's enough for door gaps and window lines. Each tile is a whole number
of window pixels.

**Size and zoom.** At the start the whole plot and the road fit on screen, even at 1090x617. Each tile is a whole number of
pixels, so edges stay crisp. The mouse wheel zooms in and out, with three or four steps. WASD or dragging with the middle
mouse button pans when zoomed in. It opens centred on me.

**A key in one corner**, in pixel text: "M or Esc to close", "B to build", "Wheel to zoom", "WASD to look around".

## Building from the map

- **B opens the build menu while the map is open**, as usual.
- **Picking something places it with the normal building code** (`Hands`). The map turns the mouse position into a spot on
  the ground and hands that to the building code, in place of `PixelScreen.on_ground`. Everything else stays as it is:
  - R to turn, or hold it to spin
  - Shift to place freely
  - drawing walls and floors by dragging
  - the side tiles, the counter queue and the front arrows, drawn flat on the map
  - the notes, such as "Needs 3 more wood"
- **Whatever's placed from the map is always a plan**, even if I have the materials on me (`Hands.would_plan` is true while the
  map is open).
- **Plans for builds need a host rule change (my call).** Wall and floor plans have no reach check, but `Carpentry.want`
  (sim/carpentry.gd:159) refuses builds further than `BUILD_REACH + REACH_SLACK`. The host can't tell where a request comes
  from, so the reach check on `want` is dropped for everyone. Plans cost nothing and are only marks, so planning from anywhere
  is harmless. `Hands.would_plan` and `why_not` drop the reach check while the map is open. This is a sim change, so it gets
  its own test and review.
- **Right-clicking a plan on the map removes it, whoever made it (my call)**, the same as a plan in the world today. Plans are
  shared sketches between friends, not property. `unplan` and `unwant` keep having no owner check.
- **Taking down, moving, roofs and using things don't work on the map.** Those buttons say "Walk over to do that".

## Turning the camera

- **Left arrow turns a quarter turn one way, and right arrow the other.** The turn is quick, about a fifth of a second. While
  it's turning, the picture is held and doesn't redraw until the turn finishes, so no pixels shimmer. Each player turns their
  own camera. The direction is saved in that player's own settings, not in the world.
- **My call: the arrow keys stop walking.** Today the arrows walk you around, the same as WASD. With left and right now
  turning the camera, up and down would be the only arrows left walking, which would be confusing, so they don't walk either.
  WASD walks.
- **WASD always means "up the screen"**, whichever way you're facing (`Iso.map_direction` uses the current turn).
- **Everything that assumes the camera never turns is taught the current direction.** The builder must find each one, and
  tests should catch any that are missed. Known places:
  - `Iso.camera_basis`, `Iso.RIGHT`, `Iso.UP`, `Iso.map_direction` and `Iso.snap`
  - the `TOWARDS` constant in `thin.gdshaderinc` and `cutaway.gdshaderinc`, which becomes a shader setting
  - `hiding.gd`: which trees and things go see-through
  - `houses.gd`: which walls are between me and the room I'm in, and the sunbeams
  - `sky.gd`: see "The sun" below
  - `arrival.gd`'s opening camera
  - `pixel_screen.gd`: the cursor to ground position, and snapping
  - anything that draws labels or marks offset "up the screen"
- **The build menu's pictures don't turn.** They're icons.

**The sun stays put in the world (owner).** Turning the camera doesn't move the sun, so shadows stay where they are on the
ground and a building's sunny side is the same whichever way you look. Looking towards the sun at dusk, the sides you see
are in shade. That's accepted: it's the price of a world that feels solid.
- `sky.gd` today places the sun relative to the screen (`sun_side` from "the left of the screen" to "behind the road"). That
  stays as the default view's sun, fixed in world terms, and doesn't change when the camera turns.
- **The fill light from beside the camera turns with the camera (my call)**, so the shaded sides stay readable in every
  direction and dusk never goes black.
- Sunbeams, indoor sunlight and `day_light.gd` follow the world sun and need no change.

## Left to the builder

- The exact map colours, line widths and icon sizes, within the One Dusk look.
- How many zoom steps, and the panning speed.
- How the turn is held still while the camera moves.

## Review focus: what's most likely to go wrong

1. A part of the 3D view that still assumes the old direction after a turn, such as wall fading, see-through trees, shadows,
   sunbeams or the cursor.
2. Placing on the map in the wrong place because of the mirrored x axis, especially free-placed and tilted builds.
3. The map at 1090x617: fitting the whole plot, and pixel text that's too small or overlapping where people are close together.
4. Joining midway or loading an old save with the map open or the camera turned.
5. The map open while something happens to me, such as a car, nightfall or a friend's chat.
