# Critique 12: the town, balance

*Reviewer: game economy and balance. Reviewing `docs/superpowers/specs/2026-12-16-town-design.md` (draft, 16 December 2026)
against the numbers on `main`: `pages.gd`, `orders.gd`, `things.gd`, `staff.gd`, `traffic.gd`, `rest.gd`, `day.gd`.*

## The numbers I used

- Phone fees are **one per order, up to a pallet** (8 stacks), at most 6 orders on the way.
  - Standard: Dot's $8, Ray's and Col's $15.
  - Express: Dot's $20, Ray's and Col's $35, and it arrives in 3 hours.
- Taxi: $8 a person each way, so **$16 a person for the round trip**. A crew of 6 pays **$96**.
- Fastest trip: taxi wait, 15 minutes each way and quick shopping, about **45 to 60 game minutes**.
- Staff: at most 2, at $6 an hour, and they only work the counter and prep.
- Shelf goods **sell with nobody there** (`Traffic._shop`). Only the counter needs someone. The spec's "drivers who find
  nobody there drive on" is wrong for shelves.

## 1. Town items can buy the comfort score (high)

The anti-goal only says town things must not make a friend's *craft* pointless. That is not strong enough, because
comfort already has numbers.

- `Rest.WORTH` scores a seat by the *kinds* of thing near it. The first of each kind counts in full, and a score of 1.0
  makes a "good spot".
- If a potted plant (Dot's), a canvas awning (Col's) or a neon sign get kinds of their own, they stack. A potted plant at
  0.6 plus an awning at 0.4 already makes 1.0.
- That makes any seat good with **money alone**, with nothing anyone built. A good seat opens the rest area, adds 30
  seconds of counter patience, seats rung contacts and brings donations.
- Drivers credit whoever built the thing ("Tell {by} it's a beauty"). Nobody built a bought awning.

**A neon OPEN sign that draws cars breaks it outright.** It is a flat income boost ("+10% income" is forbidden) and a
sign that makes no promise, going around the Sign.

**The enamel sign with your place's name** takes the "name board" part of every big project, and later the Printer's work.

**Fix.** Replace the anti-goal with a hard rule:

> Town items have no numbers of their own. They never change who stops, how long anyone waits, what they pay, whether a
> seat counts as good, or how fast anything is made. Where a made thing does the same job, the town item counts as that
> same kind (a potted plant is a planter, an awning is shade, neon is a lantern). It is another look for the same slot,
> never an extra slot.

- Neon lights up and nothing else.
- Cut the name sign. Sell old, found signs instead, like a "COLD DRINKS" enamel.
- Town items can never be sold from a shelf or the Sign.

## 2. The fare punishes going together (high)

The fare is per person, so every extra friend costs another $16 and gets nothing back.

| Trip | Fares | Phone fees it saves |
|---|---|---|
| 1 player, Ray's only | $16 | $15 standard or $35 express |
| 1 player, Ray's, Col's and Dot's | $16 | $38 standard |
| 6 players, same shopping | $96 | $38 standard |

- **The best play is to send one "runner".** A group outing is the most expensive way to go, against the spec's goal
  that "going together is easy and natural". Six fares equal 16 hours of staff wages.

**Fix.** Charge per cab, not per head. For example, **$10 a cab each way, however many get in** ("Wal's has a minibus").

- A solo round trip costs $20, more than any single standard fee, so the runner stops paying. Six friends pay about $3
  each.

## 3. The trip goes around the phone's limits (high once more shops move to town)

Carrying things home skips the fee, the 8-stack pallet and the 6-order cap.

- A hiking pack plus a hotbar holds 25 stacks. A pallet holds 8.
- "Delivered next day at no extra cost" is a free standard delivery with no cap. It goes around the plan's "The truck
  stays small".

Today three shops overlap, saving at most $38 for a $16 fare. But **the phone's shops get shopfronts**. Once Hollow Hill
Quarry is in town:

| Hollow Hill Quarry | Cost | Arrives |
|---|---|---|
| Phone, standard | $20 | 2 days |
| Phone, express | $45 | next morning |
| Taxi | $16 | next morning, free |

The town becomes "the best place to buy everything", the spec's own anti-goal. **Express is already beaten**: a radio by
taxi is $16 and an hour, by express $35 and 3 hours.

**Fix.**

- A town delivery is an order: one of the 6, one pallet, that shop's standard fee. Only town-only big items come free.
- What fits in your bag stays fee-free. That is a small, honest perk.

## 4. The town clashes with dusk (medium)

- Shops shut at 5 pm, but June dusk is at 5:00 pm. Shopping until closing gets you home after 5:25, after the rush
  starts.
- The 10 pm last taxi lets someone stay through dusk and hold up sleep.

**Fix.**

- Shops close **2 hours before that day's dusk**. The last taxi leaves **1 hour before dusk** and takes everyone.

## 5. The shared wallet and one-off finds (medium)

- A Tuesday solo player can buy all six finds with the café savings. "That makes the find theirs" is not true when the
  crew paid. It goes around the noticeboard ("Tuesday's four can't spend Friday's savings").

**Fix.** Pick one:

- **(a)** Finds over a day's takings go on the noticeboard, and the shopkeeper holds the item until it passes.
- **(b)** Finds are paid from **your own tip jar**, which makes "it's theirs" true. I prefer (b).

**The pool also runs dry.** About 20 finds, with a couple changing every few days, have all been seen in about 30 game
days. That is 4 of the year's 16 weeks.

Grow the pool, or let a kind come back in a new form. Have the radio say when something new comes in, so nobody feels
they must check every two days.

## 6. What being away really costs (low, keep as is)

- With stocked shelves and two staff on counter and prep, almost no **sales** are lost during the day.
- The cost is **hours**: 3 to 8 of the roughly 11 working hours before dusk. That is 27% to 73% of a player's day, with
  no harvesting, building, restocking or pallet unloading.
- For 2 of 6 friends on a 5-hour trip, that is about 15% of the crew's hours. A fair price. The fare is noise next to it.
- **A small leak:** leaving the game in town skips the fare and ride home. Charge it on rejoin, or accept it.

## Is there a routine that always wins?

Not "everyone every morning": fares rise with heads and town items have no numbers yet. The winners would be **the solo
runner** (2), **the express-beating dash** (3) and **buying comfort instead of building it** (1). The fixes close all three.

## Worth protecting

- **Same prices as the phone.** Phone goods cost more than drivers pay ($10 tomatoes sell for $5), and the town keeps
  that.
- **No selling in town, no town pub or café, nothing built in town.**
- **Time keeps running, and the trip has a real cost in hours.** That is the right brake.
- **One-off finds shared across the crew.** Great for stories. Just fix who pays.
- **Building materials stay on the phone** forever, even with shopfronts.
