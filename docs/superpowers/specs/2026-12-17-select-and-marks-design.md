# Drag to select, and take-down marks

Approved by the owner on 17 December 2026 ("Approved, build it"). It finishes step 3 of
[build mode](2026-12-17-build-mode-design.md) (take-down marks) and adds the owner's two requests:

- "when you have an empty hand, should be able to highlight select with the mouse, you could select a large portion of
  building and press Del to remove its plans / destroy / planned destroy"
- "when marking planned things to build, should be able to highlight select to do that as well"

## Why

Clicking things one at a time is slow for a whole building. A box lets a player act on a lot at once. Marks let a player
in Plan say "this should come down" without taking it down, and let friends see that and do it.

## What the player does

In build mode, with the Place tool and nothing picked from the tray (an empty hand):

- **Drag a box** with the left mouse. Everything inside lights up: plans, planned things, half-built and built things.
  A click without dragging does what it does now.
- **In Build, letting go** adds every plan, planned thing and half-built thing in the box to my jobs, in one batch, as
  the area drag of floors already does.
- **Del with a box selected:**
  - **In Plan:** my own plans and planned things in the box go at once. Everything else in it (friends' plans and planned
    things, and anything built, whoever built it) gets a take-down mark.
  - **In Build:** my own plans go at once; friends' plans become clearing jobs (my character walks over); my own built
    things, and anything marked, become take-down jobs.
- **Esc** clears the box first, before it closes build mode. Picking something from the tray, a tool, or switching side
  clears it too.
- A box only ever takes down my own built things, as now; anyone's marked things can be taken down, because the mark is
  the group saying so.

The Take down tool also marks: in Plan, clicking a friend's plan or anything built marks it, and clicking a mark clears it.
In Build, clicking a marked thing makes it a job, as clicking anything built already does.

## Marks

- A mark is an **orange spray-painted cross**, dithered like the plans: on the ground over a thing or a floor, and
  standing across the face of a wall.
- Everyone sees every mark. Marks are saved and go to someone joining.
- A mark goes when what it's on is taken down, built (a marked plan), moved, or cleared.
- My own marks can be cleared from anywhere; a friend's only from close by.
- At most 300 marks each.

## Approaches

1. **Select reuses the take-down area drag** (`Drafting.clear`), with what the box holds worked out in one place
   (`Selection`), so Del and Build letting go act on the same list. Chosen: the drag and its tile marks already exist
   and are tested.
2. A new free rectangle in screen space. Rejected: it wouldn't line up with tiles from above or at a slant.
3. Select by clicking several things with Ctrl. Rejected: slow for a whole building, which is the point.

## The builder's calls (mine, from the plan's Task 18 and 19)

- **Marks are asked for in lists** (`{"ids": [...], "ats": [...]}`), not one request a thing, as the host drops more than
  30 requests a second and a box can hold hundreds. The change is one `{"do": "marks", ...}` for the lot.
- A box is cells, like the take-down drag. Walls along its edges count, as the take-down drag counts them, so boxing a
  house's floor takes in its outside walls. Built and planned things count only when wholly inside, so grazing the
  corner of a car park doesn't take it all (after review).
- Del on a box whose things are all marked already clears my marks in it, so a mistaken Del comes off with another
  (after review). Del in Build also takes off the jobs letting go of the box added.
