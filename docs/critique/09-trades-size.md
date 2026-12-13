# Critique 09: How big are eleven trades?

*Producer and lead engineer. Counts come from the files; (E) marks my estimate.*

**Verdict:** each trade stays near its budget, but the sum doesn't fit the project. All eleven can live if each arrives as one good idea on shared controls.

## The count

| | Total |
|---|---|
| Stations | 38, plus about 10 undeclared: till, stall, generator, chiller, bar (E) |
| Items | 135, plus unowned basics such as sugar, jars, nails |
| Recipes and methods | 72 |
| Hands-on activities | 14 |
| Shared systems | 15, plus big projects |
| Links between trades | All 55 pairs, described both ways |
| Branches / top specialties | 10 / 14 |
| Writing and art | 14 named people, 13 crops, about 11 vehicles, 5 animals (E) |

Testing is the real bill: 55 pairs, each with someone absent or joining. **Year-one ceiling (E):** 24 stations, 70 items, 35 recipes, seven controls.

## Serious problems, ranked

**1. The pub step is four projects.** Table service, pokies, noise, bedrooms, lanes, Cow Cocky and MC all land in step 8. *Fix:* put a small paddock in step 7, the lightest shop step, so the mob can clear the pub's site. The MC joining year one changes the plan: ask the owner.

**2. Step 3 can't feed anyone.** Seven of the Cook's eight dishes need bread, beef, chicken, cheese or mullet, but the truck comes later. The eighth needs pumpkin, a third-season crop. Nobody supplies mullet at all. *Fix:* Deb sells one mixed food crate from step 3, and anyone can bake damper.

**3. Big projects don't add up.** Five equal parts with a one-third cap means one part each, so five people, not three. *Fix:* six parts (split the name board from Opening), two per person at most.

**4. Personal reservations break at ten.** Ten belled animals fill a paddock of eight forever. Ten Sheddies reserve 20 logs in a stack of 12. Ten Growers lock ten of twelve beds. *Fix:* one reservation per player across the whole game, lapsing after a real week away.

**5. Top specialties miss the goal.** They arrive around 60 hours; the year lasts about 50, and later trades get less. *Fix:* build none before the Anniversary. Keep seed crossing, but start it at 30 hours, because the plan puts it in step 9.

## What to build when

| Trade | Step 3 | Steps 4–5 | Steps 6–7 | Steps 8–9 | Waits |
|---|---|---|---|---|---|
| **Grower** | Dry and wet beds, taste and pick, four crops | Crock, cellar | Jam | Two crops a season, seed crossing | Feeds, bees, flowers |
| **Cook** | Fire, pass, three dishes, bell | Cards, pie pot | Savouries | Five dishes, table service | Coffee, brewing |
| **Sheddie** | Bench, laid fires, stool | One oven, patch-ups | Shelves | Gum and pine walls, stage | Clay blends, thin oven |
| **Yard Boss** | Sign, one radio question, marked bays, fixed swaps | Leaving times | Load swap | Four lanes | Hand signals, freight, swap meet |
| **Baker** | – | 5: two sleeping spots, two loaves, one pie | Hotbox trays | Supper tray | Drip safe, Two-Ender |
| **Shopkeeper** | – | 5: shared truck list only | 6: counter problems, Asked For box, hotbox, two suppliers | Long-weekend Punts | Front Table patterns, hire rack |
| **Mechanic** | – | – | 7: find the fault, two fixes, four machines | Causes and cures | Salvage, circuits, fuel splits |
| **Cow Cocky** | – | – | 7: one cow, three patches, milk and curd | Cheese, site clearing | Goats, calves, breeding, meat votes |
| **Printer** | – | – | 6, as a branch: stamp, mark, one-ink shirt | Poster, opening shirt | Own shop, sewing, mixed inks |
| **Motel Keeper** | – | – | – | 8: four staff-run rooms, window lights | Check-in, neighbours, linen |
| **MC** | – | – | – | 8: hold and release, two acts, trivia | Picture nights, Big Night slots |

### One branch, argued fairly

**Printer should start as a Shopkeeper branch.** It prints the Shopkeeper's blanks, sells from the same shelves, and shares the same 24 daily sales. *Against:* it's the only trade for a friend who likes drawing, and the pie shirt changes the Baker's week. But a branch arrives in step 6, not after year one, and becomes a full trade with its own building.

**Cow Cocky stays a trade.** It shares the Grower's clock and cellar, but choosing a patch changes tomorrow's kitchen.

### Fourteen activities, seven controls

| Shared control | Used for |
|---|---|
| Stop when it's right | Picking, pots, dough, squeegee |
| Lay pieces, read the words | The pass, tailgate |
| Fit parts in a chain | Bench, engines |
| Place with an outline | Digging, parking, walls |
| Read a person: clues, one or two questions, one offer | Counter, check-in, tells |
| Walk the mob | Cow Cocky |
| Hold the room | MC |

One **slot board** should serve the yard, truck list, trays, keys, hotbox and running sheet.

## Hard to build

**Expensive for little fun: cut or fake**

- **Hand signals and free truck parking.** B-doubles steering around player-built walls will jam. Use marked drive-through bays and fixed paths, no physics.
- **Herding.** The lead cow follows the player; others follow her trail. An escape is one animal placed by an open gate.
- **Upstairs rooms.** A second storey complicates camera, pathfinding and noise. Put the four rooms behind the pub.
- **Water flow.** Read dry, damp or wet from neighbouring tile heights.
- **Picture reels.** Snapshots bloat saves and joining. Use the Printer's stamps.

**Cheap for a lot of fun: keep**

- **Noise:** one distance check per sleeper, explained by lit windows.
- **One drawn mark:** a 16×16 stamp is tiny.
- **Laid fires, labelled crocks, Asked For box, Sign initials.**

**Needs a toy first: music.** Syncing is easy: send the performer's aim and let each PC play the notes. Whether listeners enjoy it is unknown. Test it before step 8; if it grates, use recorded tunes and keep hold and release.

**Saves and joining**

- **Record events from step 3.** Stamps, trivia and "while you were out" need history, which can't be added later. Keep short, capped text records.
- **Real-week timers appear in at least six features.** A host with a wrong clock finishes a friend's part early. Keep one deadline list, timed by the online store.
- **Stations own unfinished work.** If a player drops mid-dough or mid-cow, release it after 20 seconds.

## Contradictions that stop a programmer

1. **No closing time.** Quiet hour is 9 pm and a ute starts at 4:30, but the clock stops at CLOSED and no file gives that an hour. *Fix:* publish one timetable and work the night out in a single step.
2. **System dates.** Shared mechanics puts the delivery truck at the service station; the plan needs it at the café. Storage waits for the café, but preserving is step 4. Recipe cards wait for a second building, but step 4 needs them. *Fix:* use the plan's steps.
3. **Who builds a part.** The shared file says anyone can do any part, but the dairy "needs my herd" and a wreck "needs my engine". *Fix:* shared file wins.
4. **Repair pay is 1, 3 or 4** of nothing. *Fix:* give dollars.
5. **The Sign is overbooked.** A three-week pie, a week-long panel and TONIGHT fill all three lines. *Fix:* shirts and posters hang below the Sign, free of lines.
6. **Smoke speed.** Sheddie says half speed; the Cook says 40 seconds a kilo against flame's 15 and coals' 25. *Fix:* the Cook's numbers win.

## Does One Dusk change?

Slightly. **Add three cheap things:**

- **Laid fires,** beside a fire that needs feeding. The Sheddie's own file fears quiet dusks, so test both.
- **The bell:** one ring, two rings.
- **One half-ready crock,** opening on day three, so the Grower can save a plate.

Use three dishes (parmy, smoked beef roll, creek salad) with bought parts already in the crate. Show words, not numbers. **Leave out** tailgate trading, tells and noise. Keep the planned sixth-player Baker.

On paper alongside it: 50 counter problems and 20 engine faults.

## Protect

- The food rules: one small system serving four trades.
- Work left ready, signed by both people.
- Staff repeat, players respond.
- The pie shirt, the last space, and the patch choice.
- "Nothing requires dry wood": a fallback every trade needs.
