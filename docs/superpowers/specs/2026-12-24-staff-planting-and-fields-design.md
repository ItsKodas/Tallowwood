# Staff planting, fields and soil that wears

Status: reviewed by two fresh agents and changed to match (see What the reviews changed), waiting for the owner. Asked for on
24 December 2026.

## What the owner asked for

> can we have staff automatically plan what crops need to be planted (take in to consideration what seeds we have in storage,
> how many tiles to plant are actually available, what food items are on the menu, and how many of them we already have in
> storage) [...] which in theory should create a self-sustaining loop of plant, water, grow, harvest, prep, sell that the
> players could leave unattended whilst they work in other areas.
> But the players can also pull out their phone, open the new farming app and very similar to the storage app, they can create
> zones for fields (if tiles within these zones have not been tilled, an employee will (I would like the soil to randomly each
> day over time as crops have not been planted degrade back to normal soil in stages so it looks smooth, at a certain point it
> needs to be tilled again))
> You can mark a zone for a specific crop, anything, or a mix (basic ratios, i pick 2 crops, plants 50/50 of each, plant 3
> crops and its 1/3 of each (rounded ofc you cant have 1 tile shared by 2 crops)), thats all there is to it

**Why:** so a group can set the garden going and spend their time elsewhere. **Not wanted:** more knobs than that.

## How it is today

- A Farmhand, and a Whatever's needed hand when it's quiet, waters dry crops, picks ripe ones and carries them to storage
  (`sim/farmhands.gd`). They never plant or dig.
- Prep staff cook what's on the menu from storage, Stockers fill the shops, Counter staff sell. So the only gaps in the loop
  are digging, planting, and seeds.
- **Seeds only come from buying them** (Dot's, by phone or in town). Picking gives none back. Without an answer to this the loop
  runs until the seeds do.
- Bare soil stays dug forever. A picked crop leaves bare soil, apart from strawberries, which come again.
- **Water runs out too.** A tank waters 100 tiles and refills only from rain, and most days are clear, so a 24-tile bed empties a
  full tank in about four days. Ponds never run dry, but they come later in Research.
- **Only garden salads and fruit cups can come wholly from the garden.** Sandwiches and wraps need bought bread, and staff don't
  mill, bake or fry.
- Shop zones (`rules/zones.gd`, the Storage app's Zones tab) decide what sells where. They're about shops, so fields are their
  own thing on their own layer and can lie across or outside a shop.

## The design

### 1. Staff plant what's needed

With nothing set up, whoever does the garden plants the dug soil in the area they work in. Their order of work: a full armful to
storage, dry crops watered, ripe crops picked, dead crops cleared, seeds planted.

What to plant is worked out from:

- **What's used:** how much of each crop went out over the last three days, sold as it is or put into food. This needs a new
  record, kept in the save. Anything on an open menu or named on a till's list always counts as at least one lot a day (for a
  dish, what one lot takes; for raw goods, five), so selling out or running out of seeds never makes staff give up on it.
- **What's needed:** that much for the days the crop takes to grow, plus two. Never more than gets used before it goes off.
- **What there is:** what's in storage, plus what's growing that ripens in that time (a strawberry plant counts only the pickings
  due by then).
- **Seeds, tiles and water:** only crops there are seeds for, as many as there are free tiles, and none while every tank they can
  get to is empty and there's no pond.

The crop that's shortest for its need goes in first. When nothing's short, tiles stay bare and the seeds stay in storage.

They fetch seeds from any storage, and straight off a delivery pallet, and put back what's left over. If soil has worn too far
to plant, they hoe it first, so a garden never shrinks away because it was left. Breaking new ground needs a field.

**They don't take over somebody's bed.** A tile one of us dug, or cleared, today is left alone until tomorrow morning. A field set
to Leave it is left alone for good.

### 2. Seeds

*The owner's call; see Questions.* Proposed: a tick in the Farming app, **Order seeds when we run low**, which starts off.

When there's under two days' worth of seeds for a crop that's needed, counting any already on their way, staff order about a
week's worth from Dot's, all on one order, standard delivery at the normal price. An order never costs more than half of what's
left after tonight's wages. Only one of their orders is out at a time, so there's always room for ours, and they don't order
while a pallet of theirs still stands. If that's all that's stopping them, they put what's left on it in storage first. Everyone hears "Staff
ordered seeds: $21", and it's on the morning card under Orders.

### 3. Fields, in a Farming app

A seventh app on the phone, sideways like Storage, with the same map and the same way of dragging tiles in and rubbing them out.

```
 Farming                                              [x] Order seeds when we run low
 +-------------------------------------------+ +-------------------------+
 |                                           | | Back paddock            |
 |      ######                               | | 48 tiles                |
 |      ###### Back paddock                  | | Grow:                   |
 |      ######                               | |  (Anything) (Leave it)  |
 |                    ====                   | |  [lettuce x] [tomato x] |
 |                    ====  Salad bed        | |  [+ Crop]               |
 |                                           | | About 8 lettuces and    |
 |                                           | | 18 tomatoes a day       |
 |  [Paint] [Rub out]          [+ New field] | | ! Out of tomato seeds   |
 +-------------------------------------------+ +-------------------------+
```

A field grows one of these:

- **Anything** (how a new one starts): what's needed, worked out as above.
- **One crop:** every tile, always replanted, while there are seeds.
- **A mix of two or more:** the same share of each. Tiles go in strips along the rows, so it looks like a farmer did it, and the
  odd tiles left over go to the first ones picked.
- **Leave it:** staff water and pick, but don't dig or plant. For someone who wants a patch to themselves.

Staff dig undug tiles in a field just before planting them, so a field that needs nothing isn't dug for show. They don't clear
trees, rocks or bushes, or dig where something's built or planned. The app says "6 tiles need clearing first".

The panel says about how much the field gives a day, and the one thing most in the way: nobody to work it, out of seeds, out of
water, tiles to clear, or nowhere to put the harvest. With no field picked, it says what the menu's missing, so there's still a
decision for whoever loves the garden: "Pumpkin wraps are on the menu. Nobody's growing pumpkins."

Every Farmhand works every field, as well as the gardens where they work. A Whatever's needed hand does too if they work Anywhere.

Up to 8 fields, and 600 tiles between them, which takes all four Farmhands (measured once built: one keeps about 150 going). A tile is in one field at most. Anyone can change them, and everyone
sees who did. Fields don't show on the ground, only in the app.

### 4. Soil that wears

Bare soil with nothing in it wears a little at a time, by chance, tile by tile, each night:

| Stage | How it looks | Can be planted |
|---|---|---|
| Fresh | rows as now | yes |
| Settling | rows lower, a little paler | yes |
| Rough | rows nearly gone, a few blades of grass | no, hoe it again |
| Gone | ordinary ground | no, hoe it again |

Each night a bare tile has a 1 in 3 chance of going a stage further. On average it needs the hoe again after about six nights and
is gone after about nine. One bare night never stops anyone planting. A planted tile doesn't wear, and one just picked, cleared
or hoed starts fresh. This happens to everyone's soil, staff or not.

## Multiplayer, joining and old saves

- All planning is on the host. Fields are sent when they change; worn soil goes in the one soil change that's already sent each
  morning. Nothing's sent while things grow.
- Someone who joins midway gets fields and worn soil with the rest of the state.
- An old save's soil starts fresh, with no fields and the seed tick off. Its Farmhands start planting seeds that are in storage,
  which the changelog says.
- Soil only wears on days that are played.

## Goals, and what would make it fail

- With seeds and water coming in, a Farmhand, a Prep hand and a Counter hand keep a small salad stop going with nobody touching
  it. It keeps going; it doesn't have to pay for itself (three hands cost $144 a day, about four lots of salad).
- Doing it by hand is still worth it: a person decides on new crops, lays out fields, and is quicker.
- It fails if staff waste seeds on what nobody buys, money goes without anyone knowing why, or setting a field up feels like
  filling in a form.

**Not in this:** soil types, rotation or fertiliser, seasons, staff clearing land, staff taking on new menus, ratios other than
equal shares.

## Steps

1. Soil that wears, the record of what's used, and staff planting what's needed.
2. The Farming app: fields, digging and ordering seeds.

They're released together, so nobody has staff planting without a way to say Leave it.

## What the reviews changed

Two fresh agents checked it on 24 December, one as a player and one against the code. Fixed above: staff giving up on a crop after
a few days without sales or seeds; gardens wearing away with no field set up; seeds stuck on the delivery pallet; staff planting
over a bed someone had just dug; no sensible limit on ordering; soil wearing a bit too fast (was 1 in 2); too many tiles for the
game to look through. Dropped: a Keep amount for seeds, which the game can't do today and Leave it covers.

Left as it is, for the owner to know: equal shares waste some food (a garden salad doesn't take equal amounts), which is why the
panel says what a field gives; and tanks still need rain, a pond or somebody adding more.

## Approaches looked at

- **Fields as a kind of shop zone:** less to build, but shop zones decide what sells and are capped at 8, and a paddock isn't a
  shop. Not picked.
- **Staff only plant inside fields:** simpler to explain, but the owner asked for planting that works with nothing set up.
- **Picking gives seeds back:** closes the loop for nothing, but then nobody buys seeds twice and Dot's stops mattering.

## Questions for the owner

1. Seeds: may staff order them, behind a tick that starts off?
