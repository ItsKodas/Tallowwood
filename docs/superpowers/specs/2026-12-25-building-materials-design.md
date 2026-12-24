# What buildings are made of, chapter by chapter

*Not approved yet. Nothing is built. Two critics have read it, and this is the version after their changes. The list is on the research page as a draft.*

## What the owner asked for

25 December 2026:

> I want each chapter to have its own "tier" of building materials, their can be 2 or more each chapter.
> Each should reflect different materials you would expect to have for the shops those chapters will introduce

> by building materials, i mean what the literal buildings are made of

> on top of that, each tier should get its own set of dedicated roof designs once again suitable to the material/texture

> also i think any crafting benches in them chapters should required to be in a building of that chapter

## The materials

Each has a wall, a window, a door and a floor, and two roof designs no other material has.

| Chapter | Material | What it looks like | Its roofs |
|---|---|---|---|
| The Stall, in the game now | Timber | Weatherboards | The four there now, in shingles, tiles or copper: gable, hipped, one slope, flat front |
| | Stone | Cut blocks | |
| The Paddock | Split slabs | Upright split logs, a barn door | **Broken-back roof** running on down over a verandah, **hayloft roof** with a hatch and hoist |
| | Corrugated iron | Wavy sheets, prop-up shutters | **Round hayshed roof**, **woolshed roof** with a raised vent |
| The Café | Painted boards | An old Queenslander, sash windows | **Pyramid roof**, **fretwork gable** |
| | Shop tiles | A shiny old milk bar, chequered floor | **Stepped front**, **striped awning front** |
| The General Store | Red brick | Arched windows, herringbone floor | **Dutch gable**, **curved front** with the stop's name and year |
| | Moulded plaster | A grand old city store | **Attic roof** with little windows, **corner dome** |
| The Servo | Concrete | Poured, with the board marks showing | **Flat slab**, **zigzag** |
| | Enamel panels | Glossy white with a coloured stripe | **Lit box**, **wing** that sweeps up |
| The Garage | Ribbed steel | A big shed, roller door | **Spinning vents**, **skylights** |
| | Wreck panels | Car doors, a windscreen for a window, a tailgate for a door | **Bonnets**, **an old bus roof** |
| The Pub | Sandstone | Big blocks, a studded door | **Steep slate**, **chimneys at each end** |
| | Hardwood frame | Dark beams, pale walls, swing doors | **Curved verandah**, **corner turret** |
| The Motel | Breeze blocks | Patterns that let light through | **Butterfly**, **wide and flat** |
| | Crazy stone | Odd flat stones, a big picture window | **A-frame**, **shell** |
| The Cannery | Riveted plate | Heavy sheets, factory windows | **Sawtooth**, **raised glass** |
| | Pressed tin | Your own pattern, off your can press | **Can lid** with a ring pull, **ribbed barrel** |

In the research trees this is a new branch in each chapter from The Paddock on, called **Walls and roofs**: the first material, its roofs, the second, its roofs.

## Benches need the right building

- **A bench from The Paddock on only works in a building of its own chapter.** The forge goes in split slabs or corrugated iron, the loom in red brick or moulded plaster.
- The building has to be closed in with a roof on, and **its outside walls made of that chapter's two materials.** They can be mixed. **Windows, doors, serving windows, inside walls, the floor and the roof can be anything,** so a big shopfront window or an old shingle roof never stops a bench.
- **Shops can stand back to back,** with a door between them if you like. Each room goes by its own solid outside walls, and a wall with a room on both sides counts for neither. A room with no outside walls goes by the rooms its doors open into.
- You can put a bench anywhere. In the wrong place it stands idle and says why: "Close in the walls first", "This needs a roof", or "The forge needs a building of split slabs or corrugated iron." While you're placing one, the buildings where it would work light up. Lifting it always works, and nothing in it is lost.
- **Changing a wall never spoils a dinner rush.** What's cooking finishes, and benches carry on until dawn before they stand idle. Taking out the first wall that matters says so, and so does opening up the shop next door, as the wall you shared becomes your outside one.
- **The Stall's benches still work anywhere,** outdoors too. So nothing in anyone's save stops working, and a new stop can start with no walls at all.
- **It's a bench if you make or cook something at it.** Shelves, tables, beds, counters, fridges and tubs of ice cream go wherever you like. Things that go with another bench, like the quench tank beside the forge, go by that one.
- **Kilns, the sawmill, the cement mixer, the smokehouse, the roasting spit, the camp stove and pens** go outside.
- Moulds, pots and other things you carry aren't benches.

## Nobody gets stuck

- **A chapter's first material comes free as the chapter opens,** with no points, and counts as one of the three steps in its branch. So no bench ever arrives before the walls it needs.
- **The first material never needs one of that chapter's benches to make it.** Split slabs come from logs and an axe. The brick kiln stands outside. The second one may, as that bench can go in the first.
- Everything can be made or ordered by phone, as planks and glass are, so nobody has to mine or farm to build. Making it is cheaper.

## No material is stronger than another

- They don't make more money or keep people happier. If they did, the right thing would be to knock down everything you'd built each chapter, and the stall you started with would be a mistake.
- What a new one gives you is its look, its roofs, and somewhere for that chapter's benches.
- Later ones cost more, going up with what a stop takes.
- Any roof design can go on any building, in its own material.

## Telling them apart

These pairs could look the same at our pixel size, so each needs one strong difference:

| Pair | The difference |
|---|---|
| Weatherboards and painted boards | Boards across, or boards upright in pale colours |
| Corrugated and ribbed steel | Bare, wavy and rusty, or smooth, wide-ribbed and coloured |
| Stone and sandstone | Grey and rough, or big honey-gold blocks |
| Concrete and plaster | Grey with board marks, or cream with mouldings |
| Hipped and pyramid roofs | The pyramid's far steeper, with a point on top |
| Flat front, flat slab, and wide and flat | Low walls round it, one thick edge, or deep thin eaves |
| Zigzag and sawtooth | Even folds, or steps with glass in each |

## Changing what a building's made of

Your café can start as your old weatherboard shack. **Drag a new wall along an old one and it swaps,** as it does now between timber and stone. What's hung on it stays up. The old material goes in your bag, or on the ground if that's full. A window swaps for a window, a door for a door. A roof swaps in one go, as now.

## How it differs from other games

Building in better materials as you go is in **Valheim, Rust** and many survival games, where each is stronger. Needing a room of the right kind for a bench is in **Terraria** and **Dragon Quest Builders**, and Valheim's workbench needs shelter. Ours are the shops along an Australian highway, and none is better, only different.

## For whoever builds it

- `Things.PIECES` has a material in each name (`timber_wall`). Give each piece `of`, its material, and `part` (wall, window, door, floor), and ask those instead. Names are checked in `Hung.WALLS`, `PieceLook`, `Shack`, `PieceKinds`, `RoofLook`, `Hands`, `LandSounds`, `MapView`, `BuildTray`, `Houses`, `Traffic`, `Orders`, `Tops.LEDGES`, `Pieces.laid`, `Drafting` and `Carpentry` (`hold_door`, `other_door`, or new doors won't hold open or pair up). Some only look for "stone", which sandstone and crazy stone would match.
- `serving_window` and `door` are one timber piece each, and `Dishes` serves by that exact name. Leave them as any material's.
- **Which building a bench is in isn't `Roofs.building`,** which spreads through every closed-in tile that touches, whatever's between. For benches, spread over closed-in tiles only (`Roofs._closed_in`), stopping at walls, windows and doors. Outdoors is any tile that isn't closed in, verandahs too. A room with no solid outside wall goes by those its doors open into, and if there are none at all it doesn't count. It can be worked out on every PC, so nothing's saved or sent, but the "until dawn" does need saving.
- Back to back shops still share one roof design, as today. Giving each its own is a change to `Roofs`, worth doing with the first new roofs.
- `Homestead._buildings_in` forgets what it knew when walls change, but not when roofs do. Benches need both.
- **There's no one place that says a bench can work.** Making, Kitchen, Ovens, Fryers and Staff each check for themselves, and `MealOrders.makers_for` counts makers. Add one `can_work(state, build)` they all ask.
- `Carpentry` swaps walls already, but refuses if your pockets are full, and lamps only stay if the new wall's in `Hung.WALLS`. Dragging a wall over a window or door turns it into wall now, so keeping them as they are is new.
- `RoofLook` works out height from the edges of rectangles. That suits broken-back, round, pyramid, A-frame and barrel. Butterfly, zigzag and sawtooth go by place along one way, as One slope does, and sawtooth needs upright faces, which nothing draws yet. Domes, turrets, chimneys, attic windows and the bus need a smallest size, and something plainer below it.
- About eight shapes underneath can make all 32, with their own covers, edges and tops. `Carpentry.roof` doesn't check what's been unlocked, and has to. It only covers closed-in tiles, so the two roofs that run out over a verandah need a change there.
- The build menu needs to pick a material first and then the part.
- Never rename or remove a piece later: older saves wouldn't open.

## Build order

1. **Pictures first:** one small shop in every new material, and the pairs above side by side. Sawtooth, butterfly and the dome on L-shaped, T-shaped and tiny buildings. Nothing kept until the owner likes them.
2. `of` and `part` in the code, with nothing to see.
3. **The Paddock only:** two materials, four roofs, the material picker and the bench rule. Then friends play it.
4. Each later chapter's set along with that chapter.

It comes after the look of today's buildings is settled, as that's being worked on now.

## Calls made here, for the owner to change

- The materials and roofs themselves.
- No material is stronger.
- The Stall's benches keep working anywhere.
- A bench needs its own chapter's materials, not a later one's. So somebody who only likes stone still needs one slab or iron building for the forge.
- Only the solid outside walls have to match.
- One small shed is enough for a chapter's benches. There's no smallest size.

## What the critics changed

- Every window and door had to match too. A serving window or the café's own big window would have switched the whole shop off.
- Two shops back to back counted as one building of mixed walls, which stopped the benches in both.
- Knocking out a wall stopped everything cooking at once.
- The quench tank was a building away from its forge, and the sawmill was inside a sandstone pub.
- A two-pitch barn roof looked American.
