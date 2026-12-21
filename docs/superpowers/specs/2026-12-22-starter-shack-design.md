# The old shack

The owner, 22 December 2026: "Can you add a starter shack that is empty with a service window next to the water tank that can be used with the tutorial. maybe its run down and needs some work like a new roof, some walls and a bit of floor that the tutorial will show you how to fix and do it, introduce you to its controls and holding shift to do more at a time, holding R for precisce rotation, tapping Shift for precise grid"

## Why

New players meet floors, walls and roofs by finishing something that's already standing, so the first building is quick and looks good. It also gives the first kitchen a home.

## What stands on new land

- Beside the starter tank: 5 by 3 tiles, x 33 to 37, y 2 to 4. The tank is at x 39 to 40, one tile away, so rain off the mended roof runs into it (`Water.CATCHES_WITHIN` is 2).
- Timber. A **serving window** in the middle of the front, facing the highway. A **door** at the tank end, (37, 3), the way you come from where you start.
- Empty: no bell, no counter, nothing inside.
- What's wrong with it:
  - floor: the 3 by 2 patch at the back middle has rotted out, x 34 to 36, y 3 to 4
  - walls: the 3 along the back of that patch, and 1 at the end away from the tank, (33, 3)
  - roof: none left
- To mend it: 6 planks of floor, 8 of wall, 15 of roof. That's 29 planks, so 15 wood, about 5 gum trees.
- Nothing wild grows in it, on the tile all round it, between it and the tank (x 38), or on the 3 tiles in front of the window, so nobody's shut in and a queue has room. No trees growing up through the hole: clearing is already taught.
- Old boards look old: greyer and a bit darker than new ones, if that's cheap with the pieces as they're drawn now. New boards beside them show what you did.
- It's on all new land, with the guide or without. Older saves never get one. `Homestead.start` takes it as an argument that's off by default, so land started by tests is as it was. Session passes true.
- It's ordinary pieces: it can be added to, moved or taken down. Its first pieces carry `old: true`, which stays with a piece that's moved. An old piece:
  - gives nothing back, taken down (`Carpentry.take_down`) or swapped for another (carpentry.gd ~339)
  - counts for no deed (`Unlocks.standing`)
  - opens nothing (`Unlocks.built`), or the serving window would be free on day one

## In the guide

Two new steps straight after the workbench. The guide merged just before this (`2026-12-21-guide-marks-design.md`) has tasks with ticks, marks in the world and tips.

**Fix up the old shack.** "Someone left a shack by the water tank. Patch it up and it's yours."

1. Make planks at the workbench (29 for all of it; the count shows)
2. Lay the missing floor: hold Ctrl and Shift and drag, and it fills a whole patch
3. Put up the missing walls: hold Shift and drag, and they go up in a line
4. Put a roof on (15 planks, all carried by whoever does it)

**Make it yours.** "Benches and the like can go anywhere, at any angle."

1. Put a stump seat by the shack
2. Turn it to any angle: hold R and slide the mouse
3. Tap Shift to go off the grid, and tap it again to go back

- Task 1 of the second step is the only one the crew needs. The other two tick when that player does them, and are never in the way: placing one finishes the step. Turning ticks on an angle that isn't a quarter turn. Going off the grid ticks when that's tapped while placing, not from where the seat lands, as one that's been turned looks off the grid too.
- A stump seat, as it's open from the start and costs 1 wood. Opening the log bench free would have handed over all of comfort_2, as it's the only thing in it.
- Tasks 2 to 4 are met by the shack being whole, however it's done: painting tile by tile, or a friend doing it. If the shack's been taken down, or altered past mending, any closed-in building with a roof on it meets the step.
- Marks: the hole in the floor, the gaps in the walls and the roof button, one at a time. The mark on the ground shows exactly the tiles and edges missing.
- If something's been put in the hole, the mark goes to that, and the task says to move it first. The guide's own patches for the workbench and the rest never land on the shack or its hole.
- Keys come from the player's own bindings. Shift and Ctrl for drawing are fixed keys.
- The kitchen step now says the shack is a good place: the bell goes on the serving window's ledge, the prep table and fridge inside. Nothing makes them go there.

### Step numbers

Steps after the workbench move up by two. Everything that names a step by number goes by its id instead: the free unlocks in `rules/unlocks.gd` (guide 7 and 9), `fill_in` and `needs_controls`, ticks and marks.

New land's guide carries `shack: true`. A save without it is from before: when it's loaded, a step past the workbench goes up by two, once, so it carries on at the same step, and the two new steps count as met, so a save still on the first three goes past them. Doing it twice is guarded by a flag of its own, saved with it.

## Not doing

- Walls or roofs that break or wear out. The shack is only like this once.
- Junk inside, a story about who left it, or other ruins on the land.
- Repairing as an action of its own. Mending is ordinary building, which is the point.

## How it's built

One builder, from main once the guide marks merge. No tests written or run, by the owner's rule; the import check, and pictures of the shack before, part mended and mended, and of both cards. One review, the fixes checked, then merged into local main. Not pushed.

## What the critic found

Changed for it: old saves had no way to tell which numbering they used; old boards still paid out when swapped, counted for deeds and opened the serving window; the free log bench gave away a whole part of the tree; something built in the hole blocked the mending; turning a seat also ticked the off-grid task; trees could block the window's queue.

Left as it is: 15 more wood is about 5 more trees and half a minute of making planks, on a 20 minute day. `Tutorial.WOOD` stays 14, and the plank count is everyone's together.
