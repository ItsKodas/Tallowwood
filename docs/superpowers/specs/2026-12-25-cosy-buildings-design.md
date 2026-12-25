# Cosier starting buildings

*Approved by the owner on 25 December 2026, and built the same day.*

## What the owner asked for

25 December 2026:

> discuss with another agent about how we could improve our current starting building textures/models/designs? aiming for something cozier, more depth to it, currently feels flat.

> can I see cottage roof on bushbuilt

> Yes, stone chimney, but chimney only shows when something that produces smoke like an oven or stove is in the building and place the chimney outside above where the producing block would be

They then said yes to the mock-ups of the shop, its inside, the stone version and the starter shack.

## Why

Today every wall board is level with the next, so the depth is only stripes. There's a white post at every tile, like a grid. Windows sit flush, the roof is one sheet with a pattern printed on it, and walls go straight into the grass. At night no light gets out.

It should feel like somewhere friends built by hand and want to come back to after dark.

## What it covers

Today's timber and stone: floors, walls, windows, serving windows, doors, all four roof designs in shingles, tiles and copper, and the starter shack.

**Tallowwood's shops change too.** They're built from the same timber pieces as yours. Their painted fronts, signs and verandahs stay as they are, and the fronts move out a little so the bigger roof edge doesn't poke through.

**The look only.** Costs, sizes, where things can go, what's saved and what's sent all stay the same. Old saves get the new look when they're opened.

Not in it: later chapters' materials, new pieces, furniture, and roofs over verandahs.

It must not:

- make the pixels finer than they are now
- hide where a door, a serving window or a customer is
- get in the way of building, pointing at things or seeing into a room
- slow down a big stop with ten people

## The look

### Timber walls

- Rough boards across, in four mixed browns. They stand up straight, all as far out as each other, with a dark line under each. (They leaned out at the bottom at first, which made the walls look bowed from the camera, so that went on 25 Dec 2026. The roof's bend at the wall went with it.)
- Boards end at different places from row to row, never all at the same line.
- **Round log posts only where a wall turns, ends or meets another.** None in the middle of a straight wall.
- A log along the top, and a darker board along the bottom with a gap under it.

### Stone walls

- Stones of mixed sizes that stand out from the wall by different amounts, in warm greys and tans. Bigger ones at the corners.
- No grey that the screen's colours turn pink or green, as today's does.
- Where a stone wall meets a timber one, the corner is stone.

### Windows and doors

- Frames stand out from the wall, with a sill. They're a paler, weathered wood, so they show up in the shade.
- Windows side by side still join into one wide window.
- The door is upright boards with two dark straps across and a small pane.
- **The serving window gets a slatted awning on the outside only.** Today it has one on both sides. Between two rooms there's none, and one with open ground on both sides gets one on each.

### Inside

- Paler boards on the walls, a skirting board, and a slim post every second tile.
- Long floorboards with joins here and there. Stone floors keep their paving, with slabs of slightly different size and colour.
- **Which side of a wall is the inside:** the side with floor, when only one side has it. With floor on both, a side is inside if its tile is closed in, so a verandah counts as outside. With neither, both sides are outside.
- Stone buildings get the same boards inside, limewashed nearly white.

### Roofs

- Rows of thick shingles, a bit uneven, that overlap and throw shadows on each other. The edge has real thickness and sticks out further, 0.4 of a tile instead of 0.25.
- A little green moss on a few shingles, mostly low down. It's the same shingles on everyone's PC and never spreads.
- **Tiles** stay red, and are straighter and neater than shingles, with a rounded row along each ridge.
- **Copper** stays in long sheets with raised seams, and still ages from bright to green.
- **Flat front** gets the new walls round it, with a log or stone cap.
- Gable ends are boards or stone like the wall below. Timber ones get a simple crossed frame, if they're at least three tiles wide.

### Chimneys

- **A stone chimney stands on the roof right above each finished oven or furnace, and each barbecue that's under a roof.** No smoky thing, no chimney. It comes and goes with the oven, for free.
- Two ovens or barbecues side by side in the same room share one, between them. A third gets its own, so a chimney's never more than half a tile from its oven. A furnace always has its own.
- **It smokes when the thing under it does now:** an oven with a tray in it, a furnace with something in its pot, a barbecue with somebody cooking. From inside you see the smoke come off the oven itself, as now.
- When the roof lifts away as you walk in, the chimney goes with it. It goes in build mode too.
- The deep fryer doesn't get one, as it only smokes when food burns. Campfires can't go on a floor, so they never need one.
- Any stove added later gets one by being marked as smoky.

### At night

- **A window glows from outside when a lamp's on in the room behind it.** A dark room has dark windows.
- Warm light falls on the ground outside a glowing window. Serving windows and ones with no glass have no pane to glow, but their light falls outside too.
- That light only uses what's left of the 48 lamps the screen can show. It never dims or replaces a lamp somebody put up. A stop with 48 or more lamps lit has none, and its windows still glow.

### At the foot of the walls

- A flat doorstep outside each door that opens on to bare ground.
- A few tufts of grass and small stones along outside walls, only on bare grass. None on a path, a deck, a field, a car park or under anything that's been built, and none in front of a door or serving window.

### The starter shack

- Its own old pieces are tired grey, as now. **The boards you add are fresh brown, so you can see what you fixed.** The "mended" picture showed it grey all over, which was wrong.
- A few old boards are missing until it has a roof on. Then they're patched, in grey.
- Where its floor's gone, you see the beams over dirt.
- What it takes to fix, and the guide's steps and marks, don't change.

### Not from the pictures

- **No free lantern beside the door.** The stone picture had one. A lamp is something you make and hang up yourself.
- Shutters and flower boxes aren't in it. They'd be nice things to make later.

## How to build it

| Way | Good | Bad |
|---|---|---|
| **1. New shapes for each piece, with a few versions of each** (picked) | Everything that works by piece keeps working: walls dropping, plans, pointing, swapping, see-through serving windows | Each piece has to know what's beside it |
| 2. One shape for each whole building | Fewest things to draw, boards of any length | Walls dropping, plans and pointing all need rebuilding, and one new wall remakes the lot |
| 3. Better painted patterns on today's shapes | Cheapest | Still flat, which was the complaint |

The roof is already one shape for each building, so it gets real rows instead of a painted pattern. This was the agent's call, as it doesn't change what you see.

### Walls (`PieceLook`, `Houses._fill`)

- **Posts are drawn by themselves, once for each corner, end or join.** So no two walls draw the same post and flicker, and a wall needn't know its ends. A post drops low when every wall it holds does.
- A wall's shape goes by which sides are inside (one, the other, both or neither, as `PieceLook.standing` never turns a wall right round) and one of three versions, picked from where the edge is so everyone sees the same. That's twelve for each material. The slim posts inside go with the separate posts. Windows and doors go by their inside too, keep `joins`, and have one version.
- Shapes are made the first time they're needed. Make the falling and low ones along with the ordinary one, or walking in stutters. Build each once and only change its paint. `first_look.gd` warms the common ones.
- A board has the same colour on both sides of a tile line unless it ends there. Give each version the same few row patterns at its two ends.
- Old beside new mustn't flicker where they meet (`PieceLook._by`).
- Every version needs its low one, its see-through one, its plan and its picture in the build menu. `mesh_at`, `Hiding`, `Drafting` and `build_shot` all ask `PieceLook` for a shape, so they need the same answers. **`Drafting` draws a whole dragged row with one shape today** and needs one for each, with its posts.
- Keep `HIGH`, `LOW`, `LEDGE`, `LINTEL`, `HATCH_LEDGE`, `HATCH_LINTEL`, the door's sizes, and how deep the ledges are (`Tops.LEDGE_DEPTHS`). Lots of things measure from them, and radios and bells stand on those ledges.
- Nothing on the inside sticks out more than 0.12 from the middle of the wall, or 0.17 outside, except sills, awnings and steps.
- **Wall lamps and string hooks would sink into the thicker walls.** A lamp's board is 0.08 to 0.11 out, and a hook 0.1 (`Strings.HOOK_OUT`). `PieceLook` says how far out each side of a wall comes, and they're drawn that much further out. Where they are in the rules doesn't change.
- Put timber and stone each in a file of its own, with the corners, sides and versions worked out once for both. Later chapters add 16 more materials. Don't add their `of` and `part` fields here.

### Roofs (`RoofLook`)

- Keep `_shape`. It already handles L and T shapes, notches and valleys. Join its flat bits that lie in the same slope, cut each slope into rows and shingles, and lift each row's lower edge.
- Leave a plain sheet just under them, so there are no gaps to see through and the view from in the room is as it is now.
- `Hiding` tests that plain sheet and not thousands of shingles.
- `roof.gdshader` stops painting rows but keeps the cutaway, the thinning round people, lamplight, and the boards and rafters you see from in the room.
- Overhang goes from 0.25 to 0.4 by changing `Roofs.EAVES`, so `_shape`, which grows each rectangle by it, follows. `_eaves` works in quarter tiles and has to be changed to match. It has to stay under the cutaway's 0.55.
- `TownGround.FRONT_OUT` is measured from `Roofs.EAVES` and moves out with it. Check the signs, verandahs and Lorna's and Ray's, whose gables face the street.
- Two buildings a tile apart, each with a roof, must not touch.
- **Leave room for gutters.** The owner's thinking about gutters and downpipes, with rain seen running down the roof. It's a separate draft and none of it's built here. The lowest row's edge is one straight line at one height along each side, however uneven the shingles above it are, and each face still says which way it slopes (`roof.gdshader` works that out from its normal, so a shingle's tilt mustn't change the answer). A gutter hangs under the overhang or sticks out no more than 0.08 past it, or two roofs a tile apart would meet.

### Chimneys

- New file, `view/chimneys.gd`. `Things.BUILDS` gets `smokes: true` on `oven`, `furnace` and `bbq`, and nothing else names them.
- Where one goes is worked out from `state.roofs` and `state.builds` on each PC. Nothing's saved or sent. One being moved or carried (`Builds.lifted`, `Builds.carried`) has no chimney until it's put down.
- It stands over the middle of an oven or barbecue, over a furnace's own flue, and halfway between two that share. Pair them lowest id first, so everyone's match.
- Its height comes from `Houses.roof_over`, for every design. The top is 0.85 above the roof there, and it starts 0.35 below, so there's no gap on the downhill side.
- It shows, hides and casts its shadow with the roof it stands on (`Houses._show_roofs`), and hides while a new roof's being chosen.
- Whether it smokes is what `Builds` already knows for each one: `_show_oven`, `_show_furnace` and `cooking`. The smoke comes out of the chimney only while that's showing and I'm not in its room. Any other time it comes off the oven's own flue, or it'd hang in the air in build mode. Smoke from burnt food still comes from the oven's mouth.

### Glow

- `Houses` already gives shaders a small picture of the rooms (`roofed`). Add whether each room has a lamp on, and let the glass read the tile behind it. The pane glows only from outside.
- Light on the ground is one light for each run of joined windows, at most 12, nearest first. `LampList.shown` picks 48 before it drops those off screen, so **count what's spare before that drop, and ease them in and out over about a second as the count changes,** or they'd pop as you walk.
- None where the tile outside the window has a roof, as it'd light the next room.

## How fast it has to be

Measured on 25 December 2026 on the owner's PC with the mock-ups, at 1920 by 1080. "Big stop" is six buildings, 968 tiles in all.

| | Today | New look |
|---|---|---|
| Triangles, 7 by 5 shop | 6,700 | 10,300 |
| Triangles, big stop | 117,000 | 157,000 |
| Graphics time for a frame, big stop | 0.40 ms | 0.42 ms |
| Making a 16 by 16 roof | 19 ms | 11 ms |

That's a very fast graphics card, so a laptop hasn't been checked, and the mock-ups only do plain rectangles. **Try it on a slower PC after step 1,** before the walls.

The finished thing, at that same big stop:

- no more than 1.6 times today's triangles
- no more than 100 extra things to draw at once (it's about 240 now)
- no more than 0.1 ms of extra graphics time here
- a 16 by 16 L-shaped roof in 40 ms or less

If it's over, cut the foot of the walls first, then the number of versions, then stones per wall.

## Order

One branch, merged once at the end, so nobody plays with half of it. The owner gets pictures after 1, 2 and 4.

1. **Roofs,** as odd shapes are the biggest risk.
2. **Walls, windows, doors and floors,** then the shack.
3. **Chimneys and smoke.**
4. **Glowing windows.**
5. **Doorsteps, tufts and stones.** The first to go if it runs over.

## Checking it

By the owner's rules: no new tests, and no test runs without asking. These tests use the shapes being changed, so run them at the end if the owner says yes, and fix any that expected the old look: `test_build_mode`, `test_comforts`, `test_dark_nights`, `test_pieces`, `test_roofs`, `test_room` and `test_watering_look`.

Pictures, each looked at:

- every piece and roof from all eight sides, by day and night, close up and far out
- roofs in all four designs and three covers over one tile, 1 by 6, L, T, a notch and a courtyard
- timber meeting stone, old beside new, inside walls, double doors, three windows in a row, a window at a corner
- walking in and out, build mode, plans, swapping a wall, choosing a roof
- a chimney by a wall, near the ridge, on a flat roof, for two ovens together, and with the oven cooking, empty, moved and taken down
- two people at once, one inside and one outside, with one joining while an oven's lit
- a wall lamp, a string of lights, a bed, shelves and a counter against each kind of wall, and a radio and a bell on the ledges
- Tallowwood's street, by day and night
- the big stop, for the numbers above

Before committing, delete the `zz_*.gd` picture scripts and their `.uid` files. Then one review by a fresh agent, and into local main. It isn't pushed or released without the owner's OK. When it's released, the website and Steam pictures will show old buildings and need new ones.

## How it differs from other games

Hand-built timber buildings that you furnish are in **Valheim**, and roofs that lift as you walk in are in **Project Zomboid** and **The Sims**. Chimneys over a fire are in Valheim too, where smoke chokes you without one. Ours is never a chore: it turns up by itself and shows friends across the paddock that somebody's baking. The look is a Queensland bush hut in our own chunky dusk colours.

The Paddock's split slabs stand upright and its iron is wavy, so neither will look like these boards.

## Calls made here, for the owner to change

- The barbecue counts as smoky when it's under a roof. The fryer doesn't.
- Two ovens or barbecues side by side share a chimney.
- Tallowwood's shops get the new look too. Keeping them as they are would mean keeping two sets of walls and roofs.
- Stone buildings are limewashed boards inside.
- The boards you add to the shack are brown, not grey.
- Windows only glow when there's a lamp on inside.
- No free lantern at the door.
- The overhang, and how much moss.

## What the reviewer changed

One fresh agent checked this against the code. The big ones were checked again before changing anything.

- The first version said the town wouldn't change. It's built from the same pieces, so it would have, with roof edges through its painted fronts.
- Sharing a chimney over a tile and a half could have put it off the roof on an L-shaped building.
- Posts as part of each wall made up to 108 shapes for each kind of wall. Now they're drawn by themselves.
- Wall lamps and light strings would have sunk into the walls, and a dragged row of walls would have shown a post on every tile or none.
- Light on the ground would have popped as you walked, or never shown.
- Checking the fixes, it found a furnace could end up a tile from a shared chimney, and smoke could hang in the air in build mode. Both are fixed.
- It also asked for a try on a slower PC before the walls are started.
