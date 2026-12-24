# Staff planting, fields and soil that wears

Status: draft, waiting for the owner. Asked for on 24 December 2026.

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
- Shop zones (`rules/zones.gd`, the Storage app's Zones tab) decide what sells where. They're about shops, so fields are their
  own thing on their own layer and can lie across or outside a shop.

## The design

### 1. Staff plant what's needed

With nothing set up, whoever does the garden plants bare dug soil in the area they work in. Their order of work: a full armful to
storage, dry crops watered, ripe crops picked, dead crops cleared, seeds planted, then digging (fields only).

What to plant is worked out from:

- **What's used:** how much of each crop went out over the last three days, sold as it is or put into food. Something newly on a
  menu or sold at a till counts as one lot a day until there's a real number.
- **What's needed:** that much for the days the crop takes to grow, plus two, plus the group's own Keep amount. Never more than
  gets used before it goes off.
- **What there is:** what's in storage, plus what's already growing.
- **Seeds and tiles:** only crops there are seeds for, and as many as there are free tiles.

The crop that's shortest for its need goes in first, and it's worked out again after each tile. When nothing's short, tiles stay
bare and the seeds stay in storage. Seeds the group has set a Keep amount on are left alone down to that.

They fetch seeds from storage as a Farmhand fetches water, a stack at a time, and put back what's left over.

### 2. Seeds

*The owner's call; see Questions.* Proposed: a tick in the Farming app, **Order seeds when we run low**. When seeds for a crop
that's needed run out, staff ring Dot's and order enough for the next few days, all on one order at the normal price and
standard delivery. They never spend tonight's wages. It arrives on a pallet like any order, and it's on the morning card under
Orders. Off until somebody ticks it, so money never goes without someone having said so.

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
 |                                           | | Half of each            |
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

The panel says the one thing most in the way: nobody works here, out of seeds, tiles to clear, or nowhere to put the harvest.

Up to 8 fields, up to 600 tiles each, as with shop zones. A tile is in one field at most. Anyone can change them, and everyone
sees who did. Fields don't show on the ground, only in the app.

### 4. Soil that wears

Bare soil with nothing in it wears a little at a time, by chance, tile by tile, each night:

| Stage | How it looks | Can be planted |
|---|---|---|
| Fresh | rows as now | yes |
| Settling | rows lower, a little paler | yes |
| Rough | rows nearly gone, a few blades of grass | no, hoe it again |
| Gone | ordinary ground | no, hoe it again |

Each night a bare tile has a 1 in 2 chance of going a stage further, so a tile lasts about four days before it needs the hoe and
about six before it's gone. A tile that's planted doesn't wear, and one just picked or cleared starts fresh. Hoeing puts it
back to fresh. This happens to everyone's soil, staff or not.

## Multiplayer, joining and old saves

- All planning is on the host. Fields are sent when they change; worn soil goes in the one soil change that's already sent each
  morning. Nothing's sent while things grow.
- Someone who joins midway gets fields and worn soil with the rest of the state.
- An old save's soil starts fresh, with no fields and the seed tick off. Its Farmhands start planting seeds that are in storage,
  which the changelog says.
- Soil only wears on days that are played.

## Goals, and what would make it fail

- One Farmhand and a stocked seed shelf keep a small salad stop going with nobody touching the garden.
- Doing it by hand is still worth it: a person decides on new crops, lays out fields, and is quicker.
- It fails if staff waste seeds on what nobody buys, money goes without anyone knowing why, or setting a field up feels like
  filling in a form.

**Not in this:** soil types, rotation or fertiliser, seasons, staff clearing land, staff taking on new menus, ratios other than
equal shares.

## Steps

1. Soil that wears, and staff planting what's needed.
2. The Farming app: fields, digging, and ordering seeds.

## Approaches looked at

- **Fields as a kind of shop zone:** less to build, but shop zones decide what sells and are capped at 8, and a paddock isn't a
  shop. Not picked.
- **Staff only plant inside fields:** simpler to explain, but the owner asked for planting that works with nothing set up.
- **Picking gives seeds back:** closes the loop for nothing, but then nobody buys seeds twice and Dot's stops mattering.

## Questions for the owner

1. Seeds: may staff order them, behind a tick that starts off?
