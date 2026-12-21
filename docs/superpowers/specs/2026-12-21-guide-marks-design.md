# The first-days guide: a tick-off list, and marks in the world

21 December 2026. The owner: "With the tutorial, I want it to visually guide you in the world, and at the top left it should
be a checkbox system with a brief explanation at the top." This changes how [the first-days guide](2026-12-21-tutorial-design.md)
looks. Its steps, their order, who can do them, skipping, the settings switch and saves stay as they are. That design left
arrows and markers out of version 1; this puts them in. The calls below are Claude's, for the owner to check in the game.

## The list, top left

- The step's title, then a **brief explanation**: one short sentence, two at most, on what this is for.
- Under it, **checkboxes**: the two to five small things that make up this step, in order, each a few words, with a count
  where there is one ("Gather wood 6/14"). A box ticks when it really happens, whoever does it, with a small flourish.
- The next one to do stands out; ticked ones dim. Keys show as key caps, from this PC's own bindings.
- When all are ticked the step passes and the next list comes in. "First days: 3 of 12" stays, with Hide and Skip guide.
- What used to be long how-to words becomes boxes. Help that only matters when something's wrong (no glass money, closed, box
  too far from the crate, crops need water) shows as one line under the list, only then.
- Ticks are kept by the host with the step, so everyone sees the same, a friend joining midway does too, and a tick never
  comes undone while its step shows.

Example, step 6:

    Make your first sale                 First days: 6 of 12
    Drivers stop if there's a sign and something to buy.
    [x] Build a road sign by the highway
    [x] Build an honesty box
    [ ] Choose what the box sells             <- next
    [ ] Build a crate near the box
    [ ] Put wood or stone in the crate
    [ ] Wait for a driver to buy something

## Marks in the world

- The **next** unticked thing is pointed out for you, on your own screen: a chunky pixel arrow bobbing over it, in the
  game's warm orange, readable by day and at night.
- It points at the real thing, whichever is nearest to you and usable: a tree, a boulder, the workbench, the bed to water, the
  rain tank, the crate, the hand waiting at the Help Wanted sign, the ripe crop, the prep table, the fridge, the bell.
- **Off the screen,** the arrow sits at the edge, pointing the way. The camera is never moved.
- **For something to build,** a marked patch of ground shows a good, free place for it (the road sign beside the highway, the
  crate within reach of the honesty box, the fridge and prep table near the bell). It's a suggestion: building it anywhere
  that works ticks the box.
- **For something in a menu,** the thing to press gets the same orange pulse: Start day, the hotbar slot, Build, the tab and
  the card in the build menu, the phone and its app.
- One thing is marked at a time (never a field of arrows). Marks hide while a full panel covers the world, when the guide is
  hidden, skipped or done, and on old saves, which have no guide.
- They're drawn on each PC from the shared state, so nothing extra is sent.

## Find your feet: the controls

The owner asked for the basic controls too. Everyone gets a short list of their own, on the same card, once the first day's
started and before they see the crew's list:

    Find your feet
    A quick go at the controls. Take your time.
    [x] Walk around with WASD
    [ ] Turn the view both ways Q E           <- next
    [ ] Zoom in and out: Ctrl + scroll, or = -
    [ ] Pick a tool: scroll, or 1 to 9
    [ ] Open your backpack
    [ ] Open the map

- Keys are shown as caps, from that PC's own bindings. A box ticks when that player really does it. The game only watches: it never
  turns or zooms the view itself.
- It's each player's own. Nobody waits for anyone, a friend who joins later gets it too, and the crew's steps go on counting
  underneath. It isn't one of the 12 steps.
- That they've done it, or pressed Skip controls, is kept with them in the save. People already past step 2 in a save from 0.9.0 or
  0.10.0 don't get it.
- The mouse, crafting, build mode, the phone and Business are taught in the crew's steps, where they're first needed.

## Handy tricks

Some tasks have a tip: one quiet line under the list, only while nothing's wrong. It's never something to tick. Tips cover
turning what you're placing, moving and taking down builds, turning a dug bed back into grass, the Ctrl and Shift click
amounts, holding F to put things away or unpack a pallet, moving one or a whole stack, and choosing what a till sells.

## Not doing

No moving the camera, no locking or pausing, no forced order between players, no new steps, no voice or character.

## Reviewed for

Clutter, wrong or unreachable targets, cost each frame (find the target a few times a second, not every frame), small windows and
large UI sizes, four or more players on one step, and joining midway.
