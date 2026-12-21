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
- Nothing wild grows in it or on the tile all round it, nor between it and the tank, so nobody's shut in. No trees growing up through the hole: clearing is already taught.
- Old boards look old: greyer and a bit darker than new ones, if that's cheap with the pieces as they're drawn now. New boards beside them show what you did.
- It's on all new land, with the guide or without. Older saves never get one. `Homestead.start` takes it as an argument that's off by default, so land started by tests is as it was. Session passes true.
- It's ordinary pieces: it can be added to, moved or taken down. The old boards give nothing back when they come down (they're rotten), so it isn't a pile of free planks, and they count towards no deed.

## In the guide

Two new steps straight after the workbench. The guide merged just before this (`2026-12-21-guide-marks-design.md`) has tasks with ticks, marks in the world and tips.

**Fix up the old shack.** "Someone left a shack by the water tank. Patch it up and it's yours."

1. Make planks at the workbench (29 for all of it; the count shows)
2. Lay the missing floor: hold Ctrl and Shift and drag, and it fills a whole patch
3. Put up the missing walls: hold Shift and drag, and they go up in a line
4. Put a roof on

**Make it yours.** "Benches and the like can go anywhere, at any angle."

1. Put a log bench by the shack
2. Turn it to any angle: hold R and slide the mouse
3. Tap Shift to place it off the grid

- Task 1 of the second step is the only one the crew needs. The other two tick when that player does them, and are never in the way: placing a bench finishes the step.
- The log bench is normally behind a point (comfort_2), so the guide opens it free from this step, as it does the bell.
- Tasks 2 to 4 are met by the shack being whole, however it's done: painting tile by tile, or a friend doing it. If the shack's been taken down, or altered past mending, any closed-in building with a roof on it meets the step.
- Marks: the hole in the floor, the gaps in the walls and the roof button, one at a time. The mark on the ground shows exactly the tiles and edges missing.
- Keys come from the player's own bindings. Shift and Ctrl for drawing are fixed keys.
- The kitchen step now says the shack is a good place: the bell goes on the serving window's ledge, the prep table and fridge inside. Nothing makes them go there.

### Step numbers

Steps after the workbench move up by two. Everything that names a step by number goes by its id instead: the free unlocks in `rules/unlocks.gd` (guide 7 and 9), ticks and marks. A save part-way through the older guide carries on at the same step it was on, and never sees the two new ones.

## Not doing

- Walls or roofs that break or wear out. The shack is only like this once.
- Junk inside, a story about who left it, or other ruins on the land.
- Repairing as an action of its own. Mending is ordinary building, which is the point.

## How it's built

One builder, from main once the guide marks merge. No tests written or run, by the owner's rule; the import check, and pictures of the shack before, part mended and mended, and of both cards. One review, the fixes checked, then merged into local main. Not pushed.
