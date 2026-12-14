# Buildings you can go inside

**Status:** approved by the owner on 15 December 2026. Step 1 is being built, from [its plan](../plans/2026-12-15-buildings-step-1.md). Two reviewers have read it and one checked the fixes. Their points are in.

**Why:** the owner wants real buildings with interiors now, so that shops and pubs can later be places drivers walk into,
browse, pay, sit down and eat. It's part of step 3 (Our Place) in the [game plan](../../game-plan.md), and steps 6 and 8
(the Servo and the Pub) stand on it.

## What the owner asked for (15 December 2026)

1. A foundation, starting with wood and stone. Walls go on it, thinner than a tile, with several on different sides of one tile.
2. Doors, windows that let light in, and interior lighting.
3. A roof worked out from the floor. You pick its style, and it takes the materials it worked out.
4. A hammer that does all this. Everyone has one from the start, and no tools are made at a bench yet (changed after playing). Shift builds in a line and Ctrl + Shift an area.
5. The bench makes planks and bricks, for everything. It takes a little time and carries on alone, from a queue anyone can reorder or cancel. The hammer uses them as you build. (Chosen over carrying finished walls.)
6. **Planning ahead, like RimWorld:** you can lay out a building without having the materials. Everyone sees the plan, and anyone builds it when they can.
7. **A phone, or something like a phone book, to order things.** They arrive on a pallet from another truck.
8. Inside, the outdoors is hidden, as in Stardew Valley or Project Zomboid. Light comes only from windows and lamps.
9. Storage, beds and so on go inside, sharing space with the walls.
10. Storage can be private. (Already built, for 0.2.0.)
11. The whole store opens and closes at any sign. A closed store **stays closed** overnight until someone opens it. It never reopens by itself.
11. Drivers can walk into buildings. Later: stores and pubs where they browse, pay at a register, sit, order, eat, tip and leave.
12. Everywhere there's a count, Ctrl and click means 10, Shift and click 100, and both 1,000, as the owner asked on 15 December 2026. (Already built for storage and signs. The workbench and the phone book do the same.) Goods can also be put on the ground in piles with a right click: one stack to a tile. Building uses piles close by. Drivers never take from them.
13. Saves can be named, renamed and deleted, with a question first. Each remembers its own character. A new one starts with you arriving at the land for the first time, and naming whatever it's going to be. (Built for 0.3.0.)
14. **Where things are used from.** While you're placing something, tiles show where people stand to use it: green for anyone, customers too, and blue for only you and your friends, with an arrow where it isn't used from all round. Shelves and bays work from the front, and crates from any side. A counter will have a blue side and a green one. Something on one of those tiles never stops you placing it. You just can't use it from there. (Built for 0.3.0.)

## Not in this design

Shops, registers, menus, seating, staff, locks, upstairs, verandas, courtyards, stairs, power, fire, wear and damage. The
"later" in item 11 gets its own design. This one only makes sure drivers can get in and out.

## Approaches

| | Trade-off |
|---|---|
| **Buildings stand on the land, and the view changes when you go in** (picked) | Drivers, friends and goods move freely between inside and out. Walking, finding a way and light all have to learn about thin walls |
| A separate room you're sent to, as in Stardew Valley | The view is easy. But drivers would need sending too, windows wouldn't look onto anything, and the floor you laid wouldn't be the room you get |
| Walls that fill a whole tile, like today's fences | Hardly any new code. The owner asked for thin walls, and a small hut would be mostly wall |

## How it plays

### The workbench
- A **workbench** (10 wood, 2 stone, two tiles) goes in the E menu under a new heading, Making.
- Click it to open it. One wood makes 2 **planks**, and 2 planks turn back into one wood. One stone makes 3 **bricks**. It takes a second or two each and carries on alone, and uses your hotbar, then storage within 8 tiles.
- What you make goes in your hotbar, then nearby storage. It only makes what fits. Any crate or shelves hold planks and bricks. Drivers can't buy them yet.
- Everyone has a **hammer** from the start. It gets its own place beside the hotbar, so it never takes one of your nine slots. B takes it out and opens the build menu. With it out, a click on anything built moves it, with everything in it (asked for after playing).
- For each building that's planned, it shows what's **still needed**, with a button to make it. It says how much wood and stone that uses first.

### Planning
- **B is the one build menu**, with everything that goes on the land. **E is for crafting**: by hand anywhere, and at a workbench when you're beside one (changed after playing). Each piece has a switch between timber and stone.
- Pick a piece and lay it out anywhere on the land. **It costs nothing.** It appears as a pale outline that everyone sees, and it's saved with the land.
- Click for one, or drag to paint, as paths do now. **Shift and drag makes a straight line. Ctrl + Shift and drag makes an area:** floors fill it, and walls go around its edge. The line above the hotbar has the same two as buttons, because Ctrl + Shift switches keyboard language on some PCs. A note by the mouse says how many pieces and what they'll need.
- Walls, doors and windows snap to whichever edge of a tile the mouse is nearest. If you plan a door or window over a finished wall, the wall stays until the door goes up, and its materials come back then.
- Plans can go over trees and rocks, so you can see what has to be cleared. They're never in anyone's way.
- Pointing at a plan says who drew it and what it needs. Anyone can change or remove one.

### Building
- **Anyone can build a plan, with the hammer out or not.** Hold the mouse on it, as you finish a crate today. Each hit takes the materials from your hotbar or nearby storage, and puts up one piece.
- Trees and rocks come first while you're holding an axe, pickaxe or scythe, so chopping never builds by accident.
- If something's missing, it says what: "Needs 2 more planks." Nothing is taken until a piece goes up.
- It sorts out the order: the floor before its walls, and the roof last.
- Finished buildings say who drew them and who helped build them, and so does the morning report.

### Taking down
- Everything that went in comes back, to your hotbar and then to nearby storage. If it won't fit, it says so and stays up. A roof comes off a tile at a time, and an unfinished one only gives back what's been put in so far.
- **Dragging an area only clears plans.** Finished pieces come down one at a time, so nobody can flatten a house by accident.
- Taking up a floor needs its walls, roof and furniture gone first.
- If you're shut in with full hands, a wall always comes down. What doesn't fit goes to the nearest storage with room, however far, and is lost if there's none.

### The phone book
- **P opens it anywhere.** It lists what you can order, and everyone pays from the shared wallet.
- To start with: **glass** $15, **roofing iron** $2, wood $6 and stone $8. Wood and stone cost more than drivers pay you, so nobody makes money by re-selling them. Stone can run out on your land, so this keeps you going.
- **Each truck costs $10**, however much is on it. Everyone's orders go on the next truck until its eight stacks are full, so it pays to work out what you need and order together.
- The truck comes about two hours later (two real minutes). Anything ordered after 6:00 pm comes at 7:00 am.
- It pulls in by your sign, or the middle of your land if there isn't one, leaves a **pallet** beside the road and goes. You can only take things from a pallet. Drivers can't buy from it, and it disappears once it's empty. You can build straight from it if it's close enough.
- If there's nowhere to stop or no clear tile for the pallet, it says so and tries again an hour later.
- Everyone sees what's on its way and who ordered it. Anyone can cancel for a full refund until the pallet's on the ground. The last one to cancel gets the truck's $10 back too.
- The morning report takes what you spent off the day's profit.

### The pieces

| Piece | Where | Needs |
|---|---|---|
| Timber or stone floor | A tile | 1 plank or 1 brick |
| Timber or stone wall | An edge of a floor | 2 planks or 2 bricks |
| Door | An edge of a floor | 3 planks |
| Window | An edge of a floor | 1 plank, 1 glass |
| Hanging lamp | Over a tile that has a roof, above whatever's there | 1 plank, 1 glass |
| Roof, for each tile | The whole floor | 1 plank for shingles, or 1 roofing iron |

Wood and stone only look different for now.

**A first house,** 6 by 5 tiles with a door and three windows: 102 planks (51 wood, about 13 gum trees), $45 of glass and
$10 for the truck. Or in stone with an iron roof: 66 bricks (22 stone, about 8 boulders), 6 planks, $45 of glass, $60 of
iron and the truck. A fresh piece of land has about 150 gum trees and 50 boulders. One reviewer guessed about ten minutes
for one person. We'll find the right numbers by playing.

### Names that would be confused
"Stone wall" becomes "Low stone wall", "Bench" becomes "Park bench" and "Timber deck" becomes "Boardwalk", because none of them
is part of a building.

### Doors
They open by themselves for anyone, drivers included, and close behind them.

### The roof
- Pick a style and a covering, then point at a building. It works out the shape and cost from the floor, and shows both before you agree. Styles: **gable**, **hip** and **skillion** (one slope).
- It works for any floor up to 16 tiles across. L and T shapes get a roof on each part, and the parts run into each other.
- A roof can be planned any time. It can only be built once walls, doors or windows go all the way around. Hits anywhere on the building add to it.
- If you add to the floor later, the new part gets its own walls and roof, and only that part costs anything. If a wall comes down, the roof stays up.

### Going inside
- **You're inside when you're under a finished roof.** Bare floor beside it still counts as outdoors, so adding on never opens up the rest of the house. Going through the door dips the picture to black for about a quarter of a second, then shows the whole building: every room, and everyone in it. Everything outdoors is black.
- The roof goes. Any wall with a room behind it, as you look at it, drops to knee height. So the two far sides of the building stay tall, and nothing hides you.
- **Light:** windows let in daylight, which follows the time of day, spreads across the room, fades and stops at walls. Lamps light the room they're in. At night with no lamp it's dim, never black.
- From outside, the roof hides what's in there, and lit windows glow after dark. A friend inside shows as a name over the roof.
- Furniture goes in as it does outside. You can't place anything outdoors until you step out.
- **Sleeping under a roof never leaves you sore**, even in a swag or on the floor. It's the first real use for a house.
- Campfires stay outside.

### Getting through
- Nobody walks, reaches, buys or gets into bed through a wall. Opening a crate needs a clear line to it. Building from nearby storage still works through walls, because fetching planks by hand is no fun.
- Drivers find their way through doors, and look again if something's built in front of them. With no way to the goods, they leave, and the morning report says so, as now.

### What to do next
The line under the clock stops today after the first sale. It carries on: draw a floor and walls, make a workbench and planks,
build them, order glass, put a roof on. Plans nobody has built don't hold it up.

## How it's made

- **The land's state** gets `floors` `{cell: what}`, `walls` `{edge: what}`, `lamps` `{cell: what}` and `roofs` `{id: {cells, style, covering, left}}`, beside `wild` and `builds`. An edge is named once, from the tile it's on the low side of, so two tiles never disagree about the wall between them. All plans stay apart in `plans`, with who drew each, so nothing that reads `builds` can mistake one for something paid for. `orders` holds what's on its way. An order stays there until the same change takes it out and puts the pallet down, so nothing is lost if everyone sleeps or leaves with the truck halfway in.
- **A pallet** is storage that nothing puts things into: not people, refunds, crafting, or the goods of someone who's left.
- **One building** is every floor tile that joins up. Two that touch are one.
- **Laying or clearing many pieces** sends the piece and two corners, and the host works out the rest, because a request can't be bigger than 2,048 bytes. It becomes one change for everyone. The host skips what isn't possible. Each person can have 2,000 pieces planned.
- **Walking** (`rules/walking.gd`) and **finding a way** (`Plot.way`, `Plot.beside`) take blocked tiles and blocked edges, for players and drivers alike. Nothing two tiles long goes across a wall, and no wall goes across it, or where someone's standing.
- **Roof shapes** come from splitting the floor into its largest rectangles, with a simple roof on each, overlapping.
- **Light** is a small picture, a few dots to a tile, worked out when the building changes: daylight spreading from windows and lamplight from lamps, tile to tile, stopped by walls. The inside view multiplies it by the hour. Doors let in none, or it would be worked out again for every passer-by. Real lights aren't used, because they'd shine through walls. A lantern post indoors counts as a lamp.
- **Rooms, roof shapes, light and what's hidden** are worked out on each PC. They're never sent or saved. People under someone else's roof aren't drawn, but their names are.
- **The land under a floor:** paths are taken up and given back. A campfire has to go first. Crates and beds can stay. Nothing grows on or beside floors overnight.
- **Goods** split in two: what can be stored, and what goes on the sign.
- **Saves:** formats 1 and 2 both open, and new ones are 2, so an older version of the game refuses them. Saves kept from earlier mornings are moved aside the first time, or that older version would quietly carry on from one without the house.
- **Furniture** two tiles long is trimmed a little, so it fits between walls.
- Anything new is drawn behind the loading screen too, so the first step inside doesn't stutter.

## Steps

Each is playable on your PC, tested and reviewed before the next. The public release waits for step 3, because roofless
boxes with no use would disappoint.

1. **Plans and walls.** The workbench, planks, bricks, the hammer, planning with lines and areas, floors, walls, doors, and walking for people and drivers. The near walls drop when you're on the floor. Then plans for the rest of the build menu, so a crate can be planned without the wood, and the bench's "still needed" list.
2. **The phone book,** delivery trucks and pallets.
3. **Roofs and the inside.** Windows, roofs, lamps and the inside view, with even light first and then light that spreads and fades.
4. **Shops and pubs,** in their own design.

## My calls, for the owner to change

Every number above. Crafting takes a second or two each. Anyone can draw a building or build a plan. Doors have
no locks. Lamps are always on. The whole building shows at once, not just your room. It's called "the phone book", because
Yellow Pages is a real brand.

## What could go wrong

- **One person plans and builds it all** while the others are away. One piece a hit and names on the building help, but don't stop it. We'll watch for it in testing.
- **Iron or shingles is always the better buy.** Iron should be the one people want, because it's the local look. We'll check once it's playable.
- **It looks like other games.** Planning is from RimWorld, the hammer is like Valheim's and the inside view is like Project Zomboid's. Those are shared ideas. Ours is a Queensland roadside: weatherboards, iron roofs, and strangers from the highway walking in through your door.

## Tests that matter

- Materials and money are never lost or doubled: two people hitting one plan, clearing plans, a door over a wall, taking down with full hands, cancelling an order as the truck arrives, or someone leaving halfway.
- Nobody passes through a wall at any speed or frame rate, and a doorway never catches you.
- Drivers reach goods through a door, never through a wall, and always get back to their car, even if they're walled in while shopping.
- Everyone's copy matches the host's after big areas, and for someone who joins midway or while a truck is on its way.
- Roofs fit every floor shape: one tile, long and thin, L, T, and two buildings that touch.
- A 0.1.0 and a 0.2.0 save both open, and 0.1.0 can't open or spoil a newer one.
- Ten people and a 16 by 16 building stay smooth.
