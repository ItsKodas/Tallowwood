# The backpack and the new E screen

*Design, 16 December 2026. Parts marked "owner" are the owner's decisions. Parts marked "my call" were decided by Claude and can
be changed. The owner approved the approach on 16 December 2026 ("Approved, build them all"), with the backpack as its own list
(owner's pick). A builder check and two reviewers (multiplayer and saves; balance, fun and scope) read the first draft, and
their findings are folded in. A build mode that replaces the hammer is a separate project that comes after this one.*

## Why

The owner keeps running out of space while doing things. The message they hit is "No room in your hotbar", not the early
one-stack rule. Today the 9-slot hotbar (20 to a stack) is everything a person carries. The owner also wants the E screen to
be about the character, with crafting moved somewhere else.

## Goals

- **E opens the character screen, centred on the screen (owner).** It has no crafting on it.
- **Crafting gets a new home, not deleted (owner).** **C** opens a crafting panel of its own (proposed by Claude and approved
  by the owner). The E screen has a small "Crafting C" button.
- **A small backpack, separate from the hotbar (owner).** It's a second list of slots that belongs to each person, and things
  spill into it when the hotbar is full.
- **A Backpack slot on the character, and better backpacks hold more (owner).**
- **Dragging is animated (owner).** The item follows the mouse and settles into its new slot.
- **Ctrl+click sends the stack under the mouse across (owner).** It goes from the backpack to the hotbar or back. The owner
  first said Shift, then chose Ctrl.

## Non-goals

- **Build mode and removing the hammer.** That's the next project. Until then the hammer works as it does today. The E
  screen loses its Hammer slot, but B and the hammer box beside the hotbar stay (my call).
- **Drawing the backpack on characters**, in the world or on the E screen figure. It's a later touch (my call).
- **Dropping things on the ground by dragging them out of a slot**, and **splitting a stack by dragging** (my call).
- **Changing what Ctrl and Shift mean at crates and in the phone.** They stay as "10" and "100" there (my call).
- **Closing the pile loophole** in the one-stack rule. Before any storage exists, you can already drop a stack as a pile, gather
  another, then pick the pile back up. That's true today, and this project doesn't change it (my call).

## Anti-goals: it has failed if

- You still see "No room" while your backpack has room.
- The backpack gets round the rule that you can carry only one stack of each gathered thing until there's storage.
- Things are lost or copied. That includes a refused move, two friends acting at once, a lag spike, a swap to a smaller pack,
  leaving mid-drag, and loading an old save.
- What a friend was carrying is stuck in their backpack for good while they're offline.
- Dragging feels sticky or jumpy, or an item visibly snaps somewhere and then jumps back.
- Text overflows, or the screen doesn't fit, at 1090x617.

## Constraints

- The owner's standing rules: the chunky dithered pixel look, all words in pixel text, nothing overflows at 1090x617, Male
  and Female shown only as icons, and no he, she, they or them in game text.
- Four to six players, up to ten, with any line-up. Anyone can join midway. **Old saves load**, and everyone in them gets a
  backpack.
- The host decides everything (`sim/homestead.gd`). The client asks with `Session.ask` and shows what the host says. The host
  sends its answer straight away, but the changes only go out at its next step, and an answer carries no request id
  (`net/session.gd`).
- Part 1 says "what you gather goes in your hotbar" and "E opens a build menu anywhere". The first gains "then your backpack".
  The second was already out of date (B opens building today). Both game plan lines get updated to match.

## Approaches considered

| | Trade-off |
|---|---|
| The backpack as the hotbar made longer: one list, the first 9 slots are the hotbar. | Everything that fills or empties the hotbar handles the backpack for free. Mixes "in hand" and "carried" in one list. |
| **The backpack as its own list (owner's pick).** | Cleaner: the hotbar stays what's in your hands, and the backpack is a separate place. Every place that gives, takes or counts a person's goods has to learn about it, and each is a chance to miss a spot. |

To make up for that risk, **every place that gives, takes or counts a person's goods goes through one shared helper** (a
"carried" helper over hotbar plus backpack) rather than doing its own thing (my call). The places are listed below, and each
gets a test.

## The backpack

**What's kept for each person (my call):**
- `back`: the item name of the backpack they're wearing, such as `"small_pack"`.
- `pack`: its slots, a list like the hotbar's (`null` or `{item, count}`).

Everyone always wears a backpack. You can swap one for another, but not take it off and have none (my call), so there's
always somewhere for overflow to go.

**The backpacks (my call, after the balance review):**

| Item | Name | Slots | Where it comes from |
|---|---|---|---|
| `small_pack` | Small backpack | 8 | Everyone starts wearing one |
| `day_pack` | Day pack | 12 | The phone book, $40 |
| `hiking_pack` | Hiking pack | 16 | The phone book, $100 |

Why these sizes: the balance reviewer found that 9 + 21 slots matched a whole stockpile (30 slots) carried in one person's
pocket, which friends can't build from and the Sign can't sell from. The biggest pack now gives 25 slots in all. The prices
climb per slot ($10, then $15), so the day pack isn't just a stop on the way. Since money is shared, they're priced as
occasional buys, and **an old pack isn't junk: hand it to a friend**, since any backpack fits anyone. The grids are 4 wide
(4x2, 4x3, 4x4). These numbers need a real day's takings to check against, which nobody has measured yet. Playtesting tunes
them.

Backpacks are items that stack one to a slot. They can go in storage and in a backpack, but not on the Sign. Each needs a
small pixel icon in the game's own style.

**Where better ones come from (my call).** A new business in the phone book, **Col's Camping & Disposals**. It sells the
day pack and the hiking pack, with next-morning standard delivery and an express option, priced like Ray's radio. It arrives
on the pallet like every other order. ("Disposals" is the Australian name for an army-surplus and camping store.)

**Swapping backpacks.** Drag a backpack item onto the Backpack slot on the E screen. The old pack goes into the slot the new
one came from. What's inside belongs to you, not the bag. Moving to a bigger pack adds empty slots at the end. Moving to a
smaller pack is allowed only if everything still fits. The count is: filled backpack slots, minus one if the new pack came from
the backpack, plus one if the old pack has to go into the backpack. Then everything, including the old pack, is packed into the
first slots in the same order. Otherwise it's refused with "Your things won't fit in a smaller pack." (my call).

## Where things go

**One rule for everything that comes to you (my call, from the builder check).** First it tops up stacks of the same thing,
in the hotbar and then the backpack. Then it fills empty hotbar slots, then empty backpack slots. So wood you keep in your
backpack stays there, and your hotbar doesn't fill up again after every haul. "Does it fit" uses the same rule. "No room" only
happens when both are full. The message becomes "No room in your hotbar or backpack. Put some things in storage." Before
anyone has built storage, it says "…Build a crate to keep things in." instead.

Places that give goods to a person, which must all use the shared helper:

1. Chopping, mining and cutting the wild (`Homestead._hit`).
2. Picking crops (`Farming.tend`, the "pick" case, and the other `NO_ROOM` in `farming.gd`).
3. Taking from storage and pallets (`Homestead._fetch`, and the storage panel's "Take all you can", which works out its count
   from the hotbar).
4. Things made and handed over, and goods handed back when you leave mid-craft (`Making._hand_over`, `Making.put_away`).
5. Anything that gives back through `Pockets.give` or returns `NO_ROOM`: taking down buildings and pieces, moving builds
   (`carpentry.gd`, `Homestead._take_down`, `_move`). `Pockets.give` goes hotbar, then backpack, then storage. Its
   storage-first case (finished work at a bench) goes storage, then hotbar, then backpack.

**Places that count what you have,** which must count the backpack too:
- `Homestead.has_of` and `can_afford`. They drive the host's check when you place a building, and on the client the build
  menu, the craft panel, the roof panel, `Hands.has_of` and the "still needs" line.
- `Guide._everything`, so hints never say you lack wood that's in your backpack.

**Places that take what you have** (crafting, building, paying for pieces) go through `Pockets`. Pockets reads and writes the
backpack too, and `Pockets.keep` writes hotbar and backpack together. It takes from the **backpack first, then the hotbar,
then storage** (my call), so what's in your hands goes last and friends' shared storage is spared.

**Places that stay hotbar-only,** because they use what's in your hand: swinging a tool (`_swing`), planting a seed
(`Farming.tend`), dropping on the ground (`_drop`), and setting something down (`_set_down`).

**The one-stack rule before storage** counts the hotbar and backpack together (owner).

**Storage.** "Put everything in" and "Put in what matches" also empty the backpack, but never tools or backpacks. The storage
panel shows your backpack below the crate, and clicking a backpack stack puts it in, just as clicking a hotbar stack does now
(my call). That needs the store request to say which list the slot is in.

**When you're away overnight,** your backpack is emptied into storage where there's room, as your hotbar is now. It's the same
rule, so friends aren't stuck without what you had. The backpack itself stays on you, and backpack items in it stay too.
Emptying it the moment you leave was considered and turned down (my call): the host "leaves" everyone when a save opens, so
it would empty everyone's backpack every time the game loaded.

**Old saves and new arrivals (from the multiplayer review).** When a save loads (`Homestead._init`, which runs before anyone
leaves or arrives), anyone without a backpack gets a small pack with 8 empty slots. A `back` that isn't a known backpack
becomes a small pack. A `pack` longer than its backpack holds is kept long, never cut, so nothing is lost. Its extra slots
can only be emptied, never filled. Anyone arriving for the first time gets a small pack too. The save check treats the
backpack as optional, so old saves and old mornings still open. The save format number doesn't change.

## E and C

**What E does, in order (my call, from the builder check):**
1. With a panel open, E closes it, as now.
2. Beside a seat, E sits you down, as now. Beside a seat you can still open the character screen with the I key (my call; I
   isn't used).
3. With the hammer out and pointing at a house, E opens the roof panel, as now. That goes with build mode later.
4. Otherwise, E opens the character screen. That includes beside a workbench and while seated.

**C** opens crafting anywhere, and C or Esc closes it. Beside a workbench it shows the workbench part, as today. Opening one
closes the other. Hints and help change to match: "Walk to get up, C Craft" while seated, the guide's "Stand by the workbench
and make…" step shows C, and the Esc menu's help line splits into an E line and a C line.

**The crafting panel** is the crafting half of today's E screen, unchanged inside, from the same top-left corner. Its words
("Uses what you're carrying…") now cover the backpack.

## The E screen

It sits in the middle of the space above the hotbar. Sketch:

```
+-------------------------------------------------------------+
|  Hat                                 Backpack     [Close E] |
|  Shirt      [ you, drag to turn ]    [][][][]               |
|  Pants                               [][][][]               |
|  Boots                                                      |
|  Backpack                            [Crafting C]           |
+-------------------------------------------------------------+
                    [ hotbar 1..9 ]  [hammer]
```

- **Wear slots** for Hat, Shirt, Pants, Boots, and the new **Backpack**. The Backpack slot shows the worn pack's icon. Its
  tooltip gives the name and how many slots it holds, such as "Day pack, 12 slots". The Hammer slot goes (see Non-goals).
- **The backpack grid** is the same kind of slot box as the hotbar, 4 wide. Hovering shows the item's name.
- The character still turns by dragging, and still smiles and thinks as now.
- While it's open, my character stands still, as with crafting today.

## Moving things around

**Dragging.** Press on a stack and move the mouse a few pixels. The item lifts out of its slot and follows the mouse, and its
slot shows it faded. You can drop it on:
- any backpack slot,
- any hotbar slot at the bottom of the screen,
- the Backpack wear slot, if it's a backpack.

On release over a slot, the item glides into that slot in about a tenth of a second and **stays drawn there until the host's
result arrives** (my call, from the multiplayer review). The slots themselves always show what the host says. Nothing is
moved on the client ahead of the host, so nothing can snap back because of a change that was already on its way. When the
host refuses, the item glides home and the reason shows the usual way. Once the host's change arrives, the held picture goes
and the real slots show the result. When the host agrees but no change follows (such as a drop on its own slot), the picture
goes as soon as the answer arrives. On a solo or host PC all of this happens within the same moment. On a friend's PC it
lasts one round trip. A swap shows the other item gliding back to the dragged item's old slot once the result arrives.

Released anywhere else, it glides home. The hotbar uses the same animated drag everywhere, even with the E screen closed (my
call).

**Ctrl+click (owner).** With the E screen open, Ctrl+click on a backpack stack sends it to the hotbar, and on a hotbar stack
sends it to the backpack. That includes a backpack item: Ctrl+click only ever sends across, and wearing is by dragging. It goes
onto matching stacks first, then the first empty slot, and the rest stays where it was if only part fits. It flies over with
the same glide. A plain click on a hotbar slot still picks it, as now.

**What the host is asked (my call; names are the builder's):**
- Move a stack from one slot to another, across the hotbar and backpack: swap, or top up if it's the same thing.
- Send a stack across to the other list.
- Wear a backpack from a slot.
- Store from a backpack slot (the storage panel).

Each checks that the slots exist and that **the item names** match what the asker saw. It doesn't check the counts, because
gathering keeps topping up stacks between a click and the host's answer. So a stale move changes nothing rather than the wrong
thing. None of them lose or make goods.

## Multiplayer

- The backpack is part of each person's record, so it reaches everyone with the changes the host already sends about people.
  Nothing is sent while dragging: only the final move goes to the host. Each change about a person carries the whole record,
  so a chop now carries up to 16 more slots. That's small even with ten players.
- Requests are handled one at a time on the host, so two friends acting at once can't clash.
- Joining midway and old saves are covered above. A friend who joins while someone is mid-drag sees only the result.
- A host and a friend on different versions of the game aren't supported today, and this doesn't change that.
- Every drag and glide must be tested with a delay on the link, because the host PC hides timing problems.

## Tests (the builder adds to these)

- Each place in "Where things go" puts goods in the backpack once the hotbar is full, tops up backpack stacks before empty
  hotbar slots, and says "No room" only when both are full.
- `has_of`, `can_afford` and the guide count backpack goods. Placing a building paid from the backpack works.
- The one-stack rule counts the backpack.
- Pockets takes backpack first, then hotbar, then storage.
- "Put everything in" and "Put in what matches" empty the backpack, but not tools or backpacks. Storing a single backpack stack
  works.
- The overnight tidy-up empties an absent person's backpack.
- Swapping to a bigger pack, to a smaller one that fits (including the old pack going into the backpack), and to one that
  doesn't. The count of everything stays the same.
- An old save without backpacks loads, and everyone in it has a small pack. An unknown `back` and an over-long `pack` load
  without losing anything.
- Every new host request refuses bad slot numbers and stale moves, accepts a move after a stack was topped up, and never
  changes the total goods.
- E, I and C do what's listed above.
- The E screen and C panel fit at 1090x617 with a hiking pack.
- A drag with a delay on the link never shows the item in two places or none.

## Left to the builder

- Glide timing and the exact lift look, within the chunky pixel style.
- The backpack icons, in the game's icon style.
- Where exactly the Crafting C button sits.
- The host request names and their message words, in plain Australian English.

## Build order

1. The backpack, the shared helper and every give, take and count place, saves, the overnight tidy-up, and the storage panel.
2. The E screen, C crafting, Ctrl+click, and the keys and hints.
3. The animated drag on the E screen and the hotbar.
4. Backpack tiers, swapping, Col's in the phone book, and icons.

Each stage is tested and reviewed before the next starts.
