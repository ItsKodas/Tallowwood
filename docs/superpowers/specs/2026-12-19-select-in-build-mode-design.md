# Select in build mode

Approved by the owner on 19 Dec 2026 ("Approve it"), as one change, not several steps; reshaped the same day after review
(planned moves, below). It replaces the Take down tool, the Place/Take down switch and the Move tool of
[build mode](2026-12-17-build-mode-design.md) and [the build tray](2026-12-18-build-tray-kinds-design.md) with one
select-then-act way of working, and builds on [drag to select and marks](2026-12-17-select-and-marks-design.md).

## Why

While playing on 19 Dec the owner asked to select an area to demolish in both Plan and Build. Talking it through, they
reshaped it: one way of picking things out (click or drag a box), then act on what's picked (take it down, mark it, or drag
it somewhere else), with right-click and the arrow keys free to move the camera and WASD to walk.

## The owner's decisions (don't change without asking)

From the first approval:

**Select (build mode, nothing picked from the tray, in Plan or Build)**
- Click a thing to select it: anything the old Take down tool could reach (built things, walls, floors, doors, windows,
  plans and planned things, string lights, roofs, tilled soil). Drag to select a box, as the Place tool's box works today.
  Clicking empty ground or Esc clears it.
- In Build, clicking a plan or half-built thing still adds it to my character's jobs as today (and selects it); letting go
  of a box still adds its plans to jobs, as today.
- Soil is only selected by clicking it; a box never takes soil, so a box over a garden can't wipe crops.
- No Shift-click multi-select.

**Take down**
- With something selected, a card shows in the holding card's corner: what's selected (name and icon for one thing,
  "N things" for many) and one button. Build: "Take down" (Del). Plan: "Mark to come down" (Del), or "Clear marks" when
  all of it is already marked. Del does the same as the button.
- The rules are today's Del rules (`Selection.to_clear`): only my own things or marked things come down; in Plan my plans
  go and the rest is marked.
- In Build, taking down more than 10 things (built things and pieces, not plans or marks) asks first: a small panel like
  the sleep one, "Take down 23 things?", with Take down (Enter, or Del again) and Keep them (Esc). It closes if the
  selection changes.

**Move**
- Drag a selection to move it: one thing or several, walls and floors included, so a small shed can shift to the side.
  Whole tiles, no turning for a group. A single build may still turn with R while dragging, as Move does now.
- Only if all of it can go: everything finished, mine or marked, nothing in the way, no one standing in it.
- What rides along: things on tables, roofs of moved houses, marks on moved pieces, strings whose hooks all move. A string
  with one end staying blocks the move with a note. Zones and soil don't move.

**Camera (build mode)**
- Right-click and drag pans the camera; a right-click without dragging still drops what's picked, as now. Arrow keys pan.
  WASD walks my character; in Build my job list pauses while I walk and carries on when I stop. Space still brings the
  camera back to my character.
- A setting under Esc → Settings, "Camera keys: Arrows / WASD", swaps WASD and the arrows in build mode. Saved in the view
  settings file. *(Folded into the Esc menu overhaul when main merged in, 19 Dec 2026: the arrows are the Build mode
  group's Pan up / left / down / right actions, and the setting is the "Swap with walking" switch at the top of that group
  on Settings → Controls, kept in `keys.cfg`. An old `view.cfg` choice is copied over once.)*

**Removed:** the Take down tool, the Place/Take down switch and X, the Move tool, and right-click to pick something up.
Roof stays.

From the review round (owner's answers, 19 Dec), replacing "it moves straight away":

- **A move is work.** Letting go of a drag leaves a *planned move*: an outline where it's going, that everyone sees. It
  takes work to do, more for bigger builds, and then it all jumps at once. Goods ride along, since the work is the cost.
- **Friends can help.** Anyone in Build can add a planned move to their jobs and work at it; each helper makes it finish
  sooner.
- **Plan plans moves.** In Plan, dragging leaves a planned move for whoever does it. In Build, it also goes on my jobs.
- **Only friends' marks count for moving.** To move a friend's thing, someone other than me must have marked it.
  Take-down stays as ruled on 17 Dec (my own mark counts there).
- **Staff helping with moves** is a later step of its own, not this change.

## How it plays, in detail

### Picking out

- With nothing from the tray in hand and no Roof tool, the pointer shows what's under it: the thing lights up pale, with
  its name in the note ("Build: Shelves"). In Build, a plan or half-built thing says "Click to add it to your jobs". Where
  the old tool told why something couldn't come down (a car in the bay, driveway a car park needs), the note still says so.
- **Click** (press and let go without moving past the drag distance, 18 pixels) on a thing selects that one thing, in place
  of whatever was selected. On a plan, planned or half-built thing in Build it also goes on my jobs, as now.
- **Press on empty ground or on something not selected, then drag**: a box, exactly as today (pale dots, corner brackets,
  the "Del: ..." note). Letting go in Build adds the box's plans to my jobs, as today. What a box holds is
  `Selection.in_box`: plans, planned things, builds wholly inside, and pieces, walls on its edges included. Never soil,
  roofs or strings.
- **Press on what's selected, then drag**: plans a move (below). For a box, "on what's selected" means inside the box's
  tiles, so pressing a selected house's roof or a string over it counts.
- **Click on empty ground**, Esc, picking from the tray, picking Roof, switching between Plan and Build, or leaving build
  mode clears the selection. So does planning a move with it.
- A selection follows the land: anything in it that's gone (taken down by a friend, built over) drops out, and when nothing
  is left the selection clears.
- What a click can select, checked in this order, as the Take down tool checked them: a planned move's outline, a planned
  thing, a string of lights, a roof (from outside, over a house), a build, a wall/floor/door/window or plan of one, then
  tilled soil.

### The selection card

- It sits where the holding card sits, above the tray's left corner. The holding card shows only while something from the
  tray is picked, and the selection card only while nothing is, so they never show together.
- One thing: its picture (the tray's picture of it; an icon for soil, a roof and a planned move) and its name ("Shelves",
  "Plan: Timber wall", "Roof", "Tilled soil" or the crop's name, "Kim's move: Shelves", with how far it's got: "Packed 3/8 · Set up 0/8"). Many: "23 things".
- One button, with its key cap:
  - Build: "Take down" (Del).
  - Plan: "Mark to come down" (Del), or "Clear marks" (Del) when all of it is already marked.
  - A roof or a string of lights, Plan or Build: "Take down" (Del): they come off at once, as with the old tool.
  - A planned move: "Call off the move" (Del).
- When the button would do nothing, it's greyed and its tooltip and the note say why: a friend's things that aren't marked
  in Build ("Not yours: mark it in Plan first"), marks that are all a friend's ("Marked by Kim: take it down in Build"), anything in a planned move ("Call off the move first"), a roof or string out of
  reach ("Too far: walk closer"), soil in Plan ("Switch to Build to take this down").
- The note by the pointer keeps saying what Del does, as today ("Del: 2 of yours go, 5 marked to come down").

### Take down

- Del or the button runs `Selection.to_clear` on the selection: in Plan my plans and planned things go at once and the rest
  is marked (or, all marked already, my marks are cleared); in Build my plans go, friends' plans become clearing jobs, my
  own and marked built things and pieces become take-down jobs. Things with no owner (the tank that came with the land,
  piles, anything from before owners were kept) count as everyone's.
- The kinds a box never holds keep what the Take down tool did with them:
  - Tilled soil: in Build, a clearing job; in Plan, the button is greyed ("Switch to Build to take this down").
  - A string of lights or a roof: comes off at once, in Plan or Build, when it's mine, has no owner, or I'm in reach (the
    host checks reach as now).
- **Asking first.** In Build, when the take-down jobs (built things and pieces, not plans or marks) number more than 10, a
  small panel asks "Take down 23 things?" with Take down (Enter, or a fresh Del press) and Keep them (Esc). Esc closes the
  panel and keeps the selection. It closes, doing nothing, if the selection changes. Plan never asks.

### Planned moves

- **Planning one.** Pressing on what's selected and dragging shows where it would go: for one build, its ghost follows the
  pointer as Move did (R turns it, Shift places freely for what can, a radio on a table rides); for anything else, the
  selection's tiles follow in whole tiles. Pale when it can go, red when it can't, with the reason in the note. Letting go
  on the tile it started from does nothing; letting go elsewhere asks the host to plan the move. Esc during the drag calls
  it off. A selected roof, string, tilled soil or planned move doesn't move on its own: dragging it says "Select what it's
  on to move it" (soil: "Soil stays where it is").
- **What can be moved:** everything in it finished (no plans, planned or half-built things); each thing mine, with no
  owner, or marked by someone else; nothing in it already in a planned move; no car park pieces in a group; at most 400
  things. One build on its own keeps today's single-build rules (one car park piece moves by them, and a light post's
  strings follow it, as now).
- **What must be true where it lands, and of what's left behind**, checked when planned (for the preview) and again by the
  host when the work's done. Every check runs on a copy of the land with the whole move already made, so a shed nudged one
  tile never bumps into itself:
  - nothing else in the way at the new place: builds, pieces, plans and planned things, other planned moves' landing
    spots, trees and rocks, planted soil, a path under a floor, the road; all on the land;
  - no wall left behind without a floor beside it, and nothing left standing on a floor that moves away;
  - in a box, a wall goes only if a floor beside it is moving and no floor on its other side is staying, so a
    neighbour's shared wall stays with the neighbour;
  - every string hooked to it has all its hooks moving too ("A string of lights is hung from something staying");
  - every roof over it has all its floors moving too, and a radio or bell on a table or ledge moves only with what it's on;
  - when the work's done (not when it's planned): no one standing where a moved wall or build lands, players, staff, shoppers and drivers alike,
    and nothing in it in use (a bed or seat someone's on, a car park a car's using). People inside a building that moves
    away are left in the open; staff and shoppers using what moved follow it, as when one build is moved now. Until then
    the job waits, as a build does when someone's in the way.
- **What everyone sees.** The planned move shows to everyone as a dithered outline at the new place (the build's ghost, the
  pieces' outlines), in the planner's colour, with a thin line back to where it is now. It's saved and sent to joiners.
- **The work.** A move takes `max(2, ceil((pieces + the builds' hammer hits) / 3) + slots with goods in them)` swings, half
  where it is (packing up) and half where it's going (setting up), each from within build reach of that end. An empty
  shelf is 2 swings; a crate holding 8 stacks about 9; a 3×3 shed of 23 pieces 8 plus its goods; a 10×12 pub of about 180
  pieces 60 plus its goods. Anyone in Build can click the outline to add the move to their jobs (selecting what's moving
  doesn't); their character walks to whichever end has work left and swings. Two at each end halve it. When both ends are
  done, the host checks everything again and moves it all at once; if something's in the way, the job waits and says
  why, like a blocked build.
- **It holds its place.** While a move is planned, its landing tiles count as planned: no new plans, builds or other moves
  go there, and no trees grow back there overnight. Nothing new goes onto floors or tables that are moving ("A move is
  planned here"), and nothing in it can be taken down ("Call off the move first").
- **Calling one off.** Select the outline and press Del (or the button): the one who planned it, or anyone whose things
  are in it, from anywhere; anyone else from close by, as with a friend's mark. It also goes, with a note, if anything in
  it is no longer there.
- **Limits:** 20 planned moves each, like the other per-person limits.
- **What rides along:** things on a moved table or a moved window's ledge, roofs over moved floors, marks (each keeps who
  made it), strings whose hooks all move. Wild things and soil stay, and bare soil under where floors and builds land goes,
  as when building there. Zones stay where they are; a moved shop's storage counts for whichever zone it lands in, as when
  storage is moved now, so a named or painted shop zone is left behind, and the preview's note says so ("Leaves Kim's
  Café").
- **Jobs pointing at what moved** drop off everyone's lists when it moves, so nobody's character takes down the wrong wall.

### Camera and walking

- **Right drag** pans the camera, with the land under the pointer staying under it. A right click that's let go without
  moving past the drag distance drops what's picked from the tray, as now (on letting go, not on pressing).
- **Arrows** pan, as WASD did. **WASD** walks my character, as outside build mode. While my character's walking in Build,
  the job list pauses (my character stops where it is and doesn't walk off to a job), and carries on once I let go.
- The setting "Camera keys" under Esc → Settings swaps them: "Arrows" (the default: arrows pan, WASD walks) or "WASD"
  (WASD pans, arrows walk). Saved in `view.cfg` with the other view settings. Outside build mode nothing changes. *(As built after the merge with the Esc menu overhaul: "Swap with walking" on Settings → Controls, kept in
  `keys.cfg` as `build_swap`; WASD here means the swap is on.)*

### Gone

- The Take down tool, the Place/Take down switch and X in build mode, the Move tool, right-click to take hold, the Shift
  and Ctrl+Shift take-down drags that came with the tool, and the carry-it-there move job (planned moves replace it).
  Roof stays, and pressing it again, or Esc, puts it away.
- Hints and words that name them change: the Esc menu's key list, the soil hint "press B, then Take down", the tray and
  guide hints, and the changelog.

## Multiplayer and saves

- A selection is mine alone. Marks, plans and planned moves are seen by everyone.
- Planned moves are new saved state, `moves`: `{id: {"by", "ids", "ats", "off" or "to", "pack", "set_up"}}`, ids from the
  shared counter. Old saves load with none; bad ones are dropped on load, as bad marks are.
- Asking for one sends the box with the build ids and piece count the client saw (the host works out what's in it, as the
  client did, and refuses if it differs) or the one thing, so a request stays small however big the move. Two people can't plan a move of the same thing.
- Working at one is a request a swing, like hammering a build. The move itself is the usual changes, in this order: roofs
  off, pieces off, pieces on, builds and what rides on them (so a shop's zone grows round finished walls), roofs on,
  strings, marks (re-sent, as every piece and build change clears its mark), with staff and traffic told of each moved
  build as a single move does now, flagged as part of a move so the land
  plays one sound and redraws once, then one "moved" note that tells everyone's job lists what went where.

## Approaches

1. **A selection that holds things, and moves as planned work (chosen).** One selection path for click and box; Del,
   the card and moving all act on it; moves fit the Plan/Build split and let friends help.
2. Keep the Take down tool and add a separate select tool. Rejected: the owner asked for one model.
3. Move a group as many single moves. Rejected: a house would half-move if one piece failed.
4. Instant moves (the first approval). Replaced by the owner after review: they let goods and whole buildings jump for
   free.

## Calls left to the builder

The look of the selection card and the outlines, the exact notes, and the order changes are sent in. Tests for every rule
above, then see it in a game window.
