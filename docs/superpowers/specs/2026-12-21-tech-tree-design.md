# The stop's tech tree: deeds earn points, players choose where they go

21 December 2026. Draft, replacing how things open in [the progression design](2026-12-21-progression-design.md).
That design's steps A and B are built (merged e0f9ca7): new tabs, deed counting, chapters, locked and "?" cards, old
saves, the guide's unlocks. This keeps nearly all of it and changes what sits between deeds and unlocks. Reviewed by a
critic (balance, fun, multiplayer, scope) and fixed. Not yet approved by the owner.

## Why

The owner, after A and B: "I think we should have a techtree of sorts instead, but to actually get to the very end of
it, something should require you to be doing all of it still like with the current plan. But I like the idea of maybe
getting points from completing the deeds … then you as the player get to choose where to invest them points, which ever
path you want. We could totally in the future pair this up with an individuals own skill tree of sorts."

Asked who spends the points with friends playing, the owner chose: **each player earns their own points to spend on the
stop's tree**, so everyone gets a say and it leads into personal skill trees later.

Still standing from before: early on the menu shows only basics, later things stay secret behind "?", the next thing
you could get shows its name, "don't make it toooo easy … it should take time and effort", and every business a group
picks must be able to progress.

## How it works

### Deeds become milestones that pay points

- Deeds keep being counted exactly as now (honest counting: dollars not items, builds standing at dawn, days that took
  $50, planks used in builds).
- Each deed has **tiers**: for example "Serve meals: 15, 50, 150, 400, 1,000". Each tier reached pays **points**, more
  for higher tiers. There are many deeds across every kind of business (garden, honesty box, shop, kitchen, baking,
  making, trucks, comfort, days open), so every path earns.
- A note tells everyone when a tier is reached and what it paid.
- **Every business earns about the same.** Deeds are grouped by business (Kitchen, Garden, Shop, Making, Yard,
  Comfort, and Days for being open), and each group pays about the same points over its tiers, however many deeds one
  sale ticks. A meal ticks eight counts and a plank one; the budget per group evens that out. The builder checks by
  calculation that each business alone can pay for its own path to the capstone with room to spare (1.3x).

### Each player's points

- When a tier is reached, **every player of the stop gets its points**, whether or not they were on. Points aren't split
  by who did the work: it's a crew.
- Each player keeps their own balance. A friend who joins for the first time starts with the **middle (median)
  unspent balance** of the crew, so they get a real say straight away without bringing a whole tree's worth of points
  nobody earned.
- Players are known by their Steam id, saved with the stop. Local play has one player per save, so making new
  characters doesn't make new points.
- **Let the crew spend my points:** each player can switch this on, so whoever's playing can use a missing friend's
  balance. Off by default.

### The tree

**Changed on 26 December 2026:** points are the whole stop's now, nodes have one price, and the screen has − and + in each node. See
[shared points](2026-12-26-shared-points-and-phone-alerts-design.md). What's here about each player's own points, sharing them and costs
that grow with the crew is how it was.

- **Branches**, one per way of running a stop: **Shop** (shopfront, storage), **Kitchen**, **Garden**, **Making**,
  **Yard** (land, parking), **Comfort** (seats, looks, sleep). Each branch is a chain of **nodes** with a few
  cross-links (the hotbox needs a Kitchen node and a Shop node). Each node opens one to three things: builds, phone
  shops, shop goods, crops or recipes.
- **Buying a node:** players **chip in** points. A node shows what it costs and how much is in it so far. It opens for the
  whole stop when it's full. Anyone can chip in to any node whose links are met, so a crew can pool for a big one, or
  each grow their own favourite branch.
- **Costs grow with the crew.** A node costs its base cost **times the number of players** who played on any of the last
  10 days the stop was open (at least 1). Every player earns each tier's points, so the tree fills at the same pace per
  tier whatever the crew size, and a bigger crew is only faster because it earns tiers faster (about 2.2x with a full
  crew). The cost is live: a node opens when what's in it reaches today's cost.
  As built, the number is the 10-day average, or everyone who's played today or shares their points if that's more, so
  nobody's points come without their share of the price.
- **Full nodes aren't refunded,** so choices stick. Points in a node that isn't full yet can be taken back out by
  whoever put them in.

### The end needs all of it

- Each chapter ends with a **capstone node** (the first is **the Café**). Its links need nodes from **every branch**, and
  it also needs the chapter's capstone deeds (for example 30 days counted and $1,500 in a day). So a crew can follow any
  path first, but nobody reaches the Café by only cooking or only farming.
- Later chapters (the Servo, the Garage, the Pub) add their own branches and nodes the same way.

### What you see

- **Build menu:** open things as now. A thing in a node that can be bought now shows its name, darkened, with
  "Tree: Kitchen 3, 8 points" and how much is in it. Everything else is "?". Later chapters stay hidden.
- **The tree:** a page on the phone, drawn in the One Dusk style with pixel text: branches across, nodes up, chip-in
  buttons, each player's points, each node's contents (named once it can be bought, "?" before), and the deeds with
  their next tier and progress (one next deed shown per branch, not a long board of tiers). It replaces the planned
  Deeds page. Who chipped in isn't shown (cut, for scope).
- The first-days guide still opens its things at its steps, free, outside the tree.

### Leading into personal skill trees

Personal skill trees aren't built now. The points kept per player, the player ids and the tree's data shape are made so a
player's own tree can sit beside the stop's later, with its own points from that player's own work.

## Not goals and anti-goals

- No currency you can buy points with, and money never buys nodes: money pays for each build, points choose what's open.
- No dead ends: chapter 1's basics and the guide's things are free; anything ever built stays buildable; anything owned
  can be placed.
- No one right path: every branch can be grown first, and deeds pay for every kind of business.
- Not too easy: costs grow with the crew, tiers get steeper, and the capstone needs every branch.

## Too close to another game

The earlier design promised no points ever; the owner chose points, which reverses that. The closest match is **Dinkum**, which turns milestones into points spent on licences. Also **Two Point Hospital** and
**Factorio** research trees. Shared genre ideas. What keeps ours its own: a crew-shared tree everyone chips into with their
own points, a capstone that needs every branch (the Café, then each new shop), and the next buyable thing named in the
build menu itself.

## What changes from A and B

- Kept: deed counting and folding, `tab`, chapters, locked cards, old saves, the guide's unlocks, the `unlock` console
  command, the note and tab dot.
- Changed: each thing's `opens` rule becomes "in node X". Deeds get tiers and points. New state: `state.points_earned`,
  `state.spent` (per player), `state.nodes` (owned) and `state.chipped` (points in unfilled nodes and their set cost).
- Old saves: nodes holding anything already built **or already open** (saves from steps A and B have things opened by
  deeds but not built, like a fryer) are owned free, with the nodes before them and the cross-links they need. Everyone
  starts with the points the stop's deeds have already earned, worked out from the counts so far.

## Steps

- **E1.** Tiers, points, the tree data and node rules as plain functions in `rules/unlocks.gd`; player ids and balances;
  chipping in and taking back (host-checked), from the console for now; costs that grow with the crew; old saves.
- **E2.** The build menu's "Tree:" cards.
- **F.** The tree page on the phone.
- **G.** Phone shops, goods and recipes in nodes (the old step C).

## Left to the builder

Exact tiers and point values, node costs, which things go in which node, the tree page's layout.

