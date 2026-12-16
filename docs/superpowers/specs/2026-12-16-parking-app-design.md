# Parking app on the phone

*Design, 16 December 2026. The owner asked for it and then said "just add the feature", so everything below marked "my call"
was decided by Claude and can be changed.*

## Why

The owner: drivers park "in inconvenient places". The phone's Business app still says "Parking: Coming soon", written
before parking existed (left over from the `phone` branch). The owner wants a Parking app of its own, beside Delivery,
Business and Contacts: a quick view of the land from above, where you see the bays you have and pick where people can and
can't park.

## Today

- Cars only ever park on the roadside strip (the 2 rows of gravel between the land and the tarmac): in a bay, or on the
  open strip near the sign. Bays on the land with driveways are parking steps 2 to 4, not built yet.
- Each bay has a setting: Anyone, Big rigs (long bays), Deliveries or Closed (`Session.ask("parking", {id, parks})`).
- With no bay a driver could use, drivers stop on the strip round the sign. With bays, the strip is overflow, only where
  nothing is built in the 3 land rows behind.
- With nowhere to stop, a driver drives on; someone who was rung sends "… drove by. Nowhere to park."
- The parking design turned down painting "no parking" on the strip as one more tool to learn. The owner's new request
  brings it back, and the phone is where it lives, so it isn't a new build-menu tool.

## Goals

- **A Parking app** (fourth tile on the phone, using the build menu's existing "parking" icon). The "Coming soon" row goes
  from Business.
- **A flat map of the road and the front 20 rows of the land from above** (changed after review: the whole land made the
  roadside a sliver and pushed the bay's settings off the screen), drawn the same way as the M map (no roofs, so floor
  plans show), sized to the phone screen. It shows bays with their arrows coloured by who they're for, buildings, walls, the road, and
  no-parking stretches.
- **Click a bay** to pick it. Under the map: its name and its settings in a 2 by 2 grid (Big rigs only on long bays, as in
  the bay's own panel), the same request the bay's own panel sends.
- **Drag along the road** (starting anywhere on the road or the strip, not on a bay) to mark **No parking**. Starting the
  drag on a marked stretch clears instead. It shows on my phone while I drag, and one request goes when I let go.
- **Pointing at a stretch says who marked it** ("No parking. Marked by Sam"), so with 10 players nobody wonders.
- **"Parks N tonight"** at the top, from `Parking.capacity`, so you see what a mark costs before dusk. It's counted again
  only when something changes.
- **"Delivery truck: nowhere to stop"** and **"Big rigs: nowhere to stop"** when marks and bays leave them no room at all,
  since the count is only for cars. A delivery put off for that reason says the road is marked No parking.
- **The same marks show in the world** as a painted yellow edge line on the strip (the Australian "no stopping" line),
  and on the M map, so friends who aren't looking at the phone see why cars skip a stretch (my call).

## The rule

- `state.no_parking`: the roadside columns (x 0 to 43) marked No parking, `{x: who marked it}` (my call).
- A vehicle never stops on the open strip where any part of it would be over a marked column. This applies with or
  without bays (my call: otherwise the marks would do nothing in a new game, which is where drivers stop "anywhere").
- **Nobody parks across a path to the road, without being told (my call, at the coordinating session's suggestion).** A
  path tile (gravel, stone or boardwalk) on the land's front row with more path just behind it is a way in, and no car
  stops over that column. A path that only runs along the front row isn't a way in, so it doesn't close the roadside. A
  way in wider than 3 tiles (a forecourt or a boardwalk) only keeps its middle column clear (changed after review). The
  phone tints these columns pale blue, and a delivery put off because of them says so.
  Pointing at it on the phone says "Path to the road. Kept clear". Driveways get the same rule when they're built
  (parking step 2 already plans it). A new game has no paths, so the first dusk is unchanged; an old save with a path to
  the road sees cars move off it, which is the point.
- Bays are unaffected by marks: a bay has its own setting, and Closed is how you shut one. A mark under a bay still shows,
  because the yellow line is painted on the tarmac's edge, outside the bay's lines.
- Cars already parked or pulling in keep their spot. Marks only count when a driver decides where to stop.
- The ambulance and the car that drops a joining player off ignore marks, as they ignore bays now.
- The capacity count follows the same rule.
- Marking everything is allowed. Drivers then drive by, which is already counted and shows as "Parks 0 tonight".

## Multiplayer and saves

- New host request `no_parking` `{from, to, is_on}`; anyone here may send it, as with bay settings. One change
  `{"do": "no_parking", ...}` sets the columns on every PC. Joiners get it with the state.
- Old saves get an empty `no_parking`, so they play exactly as before. Anything in it that isn't a column on the land
  with a name is dropped on load. A new game has no marks, so the first dusk is
  unchanged.
- Each player's phone and the bay picked on it are their own and send nothing.

## Non-goals

- Marking no-parking on the land (nothing parks there yet; it comes with driveways if needed).
- Building or moving bays from the phone. The build menu does that; the M map already lets you place them from above.
- Zoom and pan on the phone map.

## Anti-goals: it has failed if

- A new game or an old save plays differently before anyone marks anything.
- Friends see different marks, or a joiner doesn't see them.
- The phone screen overflows at 1090x617, or any words aren't pixel text.
- Someone marks the whole strip by accident with no way to see what happened.

## Approaches

| | Picked | Trade-off |
|---|---|---|
| The view from above | **Reuse the M map's flat drawing in a small, fixed view (my call)** | The 3D view from above was turned down for the M map because roofs hid floor plans. A second drawing would drift from the M map. |
| Where "can't park" lives | **Marks on the strip, set from the phone (my call)** | A build-menu block ("no parking" paint) was the alternative; it would need walking over and placing, and the owner asked for the phone. |
| Too close to another game | | Painting zones in a menu map is common to tycoons (Cities: Skylines districts, Two Point zones). Ours is a single strip of roadside with the real Australian yellow line, set on a pocket phone. |

## What the reviewer changed

One design reviewer checked this before building. Its fixes, all taken: the count follows marks; warnings for the delivery
truck and big rigs, and a put-off message that names the marks; the map cropped to the front rows with the settings in a
grid; one request per drag; who marked each stretch; recounting only on change; bad marks dropped on load. Cities:
Skylines' TM:PE parking-ban tool is the nearest match; ours is one roadside strip, painted from a pocket phone with the real
Australian yellow line.

A code review and a check of its fixes followed. Taken: the pallet-room check and the count run only after a change that
matters; the words under the map trim instead of widening the phone; a delivery blames the marks, or the paths, only when
the truck would have stopped without them; out-of-range requests are refused; a broken save still loads; the yellow line
moved onto the tarmac; wide paths keep only their middle clear.
