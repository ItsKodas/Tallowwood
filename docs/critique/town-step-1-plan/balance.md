# Town step 1 plan: balance and economy review

Reviewer: balance and economy, fresh. I read `docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`, the town spec (all of it,
including "Settled on 19 December 2026"), critique 12, the Business Management (BM) draft, and the code: `rules/pages.gd`,
`rules/things.gd`, `rules/rest.gd`, `rules/day.gd`, `rules/dishes.gd`, `sim/traffic.gd`, `sim/staff.gd`, `sim/orders.gd` (`_pay`),
`sim/homestead.gd` (`more_hands`, `sell`, `_place`, `_set_down`, `by_of`).

## The numbers I worked from (recomputed from code)

**Time.** 1 game hour = 60 real s (`Day.SECONDS_AN_HOUR`), so 1 game minute = 1 real second.

**Traffic.** Each side spawns `Day.traffic(hour)` vehicles an hour. Integrating `Day.TRAFFIC` for the near lane gives:

| Window | Near vehicles |
|---|---|
| 6:00–24:00 | 128.5 |
| 9:00–17:00 | 51.2 |
| 17:00–20:00 | 41.9 |

**Goods buyers.** 40% of near vehicles want goods (`randf() > IN_A_HURRY 0.6`). Each buys one stack of `roundi(randi(2,6) × more_hands)`,
divided by `bulk`.

- Solo, one sale averages about $15: gathered goods about $12, produce about $18.
- Demand ceiling for a well-stocked solo stop: about 51 buyers × $15 ≈ **$770 a day**.
- `more_hands` = 1 + 0.4 a player, so six at the stop is 3.0 times the quantity.

**Hungry drivers.** 3 an hour at meals and 0.8 between, from 6:00 to 21:00, all times `more_hands`. That's 25.2 a day solo, at
$7–9 each, so about **$200 a day** solo.

**Real takings.** They're limited by supply, not by these demand ceilings. Crops earn about $2 a tile a day (critique 08: "a bed earns
$16 a day on radish"). Nobody has measured a real day yet (backpack spec). I assume **about $100–300 a day early, a few hundred
mid-game.**

**Staff.** $6 an hour, 8 hours at most. Today there are 2 at most; BM raises it to 4, so **$192 a night**. Whoever can't be paid
leaves (`Staff.pay`, all-or-nothing per person).

**What a good seat brings.**

- It opens the rest area.
- Meal queues get +30 s patience (`PATIENCE_SEAT`).
- Donations: $1–5 each time someone gets up from it, if there's a box.
- 30% of rest visitors shop afterwards.
- At most about 11.7 rest visitors a day. So a first good spot is worth roughly $50–90 a day, before seats and parking cap it.

**Comfort build costs at sign prices.**

| Build | Materials | At sign prices |
|---|---|---|
| Lantern | 2 wood, 2 grass | $10 |
| String lights | 2 grass, plus 2 posts at 1 wood each | $10 |
| Flower box | 2 wood, 4 flowers | $20 |
| Bench | 3 wood | $12 |
| Stump | 1 wood | $4 |
| Campfire | | $27 |

**Town prices against made things.**

- Lorna's neon is $45–60, against made lights or a lantern at about $10.
- The drum planter is $50, against a flower box at $20.
- The bus bench is $70, against a bench at $12.
- **Town things cost 3–6 times the made equivalent, before the trip.**

**Totals.**

- All 12 finds come to **$720**.
- The dearest six on show at once come to $475.
- One of each of Lorna's eight comes to $345.

## Findings, most serious first

### 1. The fare to town can push the shared money below zero (broken number, high)

**What happens.**

- `ring` checks `money >= FARE` only when ringing.
- The fare is taken when the cab leaves, through `Orders._pay`. `_pay` (orders.gd:90) adds a delta with no floor.
- Between the ring and leaving there can be up to about 2 game hours:
  - `COMES` 5 min;
  - `WAITS` 30 min;
  - holds up to `HOLDS_AT_MOST` 90 min after pulling up;
  - plus `WARNS` 10 min.
- Riders and friends can still spend in that time. `order` is in `ANYWHERE`, so a rider in the parked cab can place a phone order.

**Example.**

1. Sam rings with $25.
2. While the cab waits, Jo orders $15 of Dot's seeds with an $8 fee. Money is now $2.
3. The cab leaves and the fare takes it to **−$8**.

**Knock-on.** If nothing sells before night, every staff member fails `owed <= money` and leaves. The plan protects only the cab home
(`mini(FARE, money)`). Review Focus 3 says "Ringing needs the fare" as if that were enough.

**Fix.** At departure, if `money < FARE`, the cab goes without them: riders hop out at the stand with "Not enough for Wal's fare."
Or charge `mini(FARE, money)` as the cab home does. Add `test_out_fare_never_goes_below_zero`.

### 2. The "nearest town thing counts" rule blanks real worth, and seat finds can swallow the slot (high for correctness, no balance gain)

The plan says `Rest.around()` returns at most one town build, "the nearest", and the Counts-as column lists `seat` for the bus bench
and tractor stool.

**(a) A seat find blanks everything next to it.**

- For someone sitting on the bus bench, the nearest town build is the bus bench itself (distance 0).
- If the pick looks at every town build with a `counts_as`, the bench wins the slot. `seat` isn't in `Rest.WORTH`, so it either
  errors on `WORTH["seat"]` or counts 0.
- Example: bus bench plus drum planter beside it, by day. The score should be 0.6 and comes out 0.0.

**(b) The wrong thing nearer zeroes a seat.**

- By day, a kero lamp (a lantern, worth 0.0 by day) placed nearer a seat than the drum planter (0.6 by day) scores **0**.
- Drivers then say "Nice enough spot. Could do with a bit of colour." beside an oil-drum full of flowers.
- That breaks Rest's own rule of never hinting at something that's there.
- At night it flips the other way.
- So buying a second town thing can make a seat worse. Players can't see why.

**Fix.**

- Take **the one town build worth the most at this hour**, among those whose `counts_as` is a key of `Rest.WORTH`.
- Seats are never `counts_as`: drop `seat` from that column and say "adds a seat" in its own column.
- The cap is unchanged: still one town thing and still at most 0.6. No balance cost.

### 3. A town thing takes a friend's credit (medium: the spec's anti-goal "drivers never praise the shopper for a friend's craft")

**(a) The town thing takes the first slot and the praise.**

- `around()` sorts each kind's list by distance, gives the first `COUNTS[0]` and passes its id to `remark` and `_get_up`.
- Example:
  1. Jo built a flower box by a bench.
  2. Sam sets the drum planter (counts as planter) slightly nearer.
  3. The drum planter takes the first slot (0.6) and Jo's box drops to 0.18.
  4. `PRAISE_BY` reads `by_of(drum planter)`. `_set_down` stamps `build.by = name` (homestead.gd:1535), so drivers say "Sam planted
     those flowers? Green thumbs."
  5. `today.praised[Sam] += 1`, and the morning card says "Travellers had nice things to say about what Sam built."
- The plan only says "gives no Rest.PRAISE". It doesn't name the two code paths (`Rest.remark` → `PRAISE_BY`, and
  `Traffic._get_up` → `praised`). `test_finds_add_no_praise` only covers `find_remark`.

**(b) Find remarks crowd out praise for a friend's build.**

- `NOTICES_FIND` 0.35 replaces `Rest.remark` outright.
- Example: Jo's campfire spot with Sam's bowser 5 tiles away.
- 35% of the remarks that would have praised Jo, and counted towards Jo's morning-card line, become "Who found the old bowser?".
- The same goes for the helpful hints ("Bit dark out here").

**Fix.**

- Within a kind, made things sort before town things, so a town thing only ever takes the 0.3 second slot beside a made one. The
  score is the same: 0.6 + 0.18.
- A town entry's id is never used for `PRAISE_BY` or `praised`: Rest tags it as town, or `by_of` returns "" for town kinds.
- Say a find remark only when `Rest.remark` would have said a hint or nothing. Never replace praise.
- Tests:
  - a town planter beside Jo's flower box gives Jo the praise;
  - 200 get-ups beside Jo's fire and a find leave Jo's praise count unchanged against the same seed without the find.

### 4. Money alone *can* make a good spot by day, and the "only one counts" test can't fail (medium)

**Money alone makes a good spot.**

- Wild shade is free: a gum or wattle within 2 tiles is worth 0.4 by day, and gums stand from row 12 back.
- A bus bench (bought, a seat) under a wild gum, plus the drum planter: 0.6 + 0.4 = **1.0 = `Rest.GOOD`**. Nobody built anything.
- That opens the rest area, adds the +30 s patience and brings donations.
- The spec's line "a friend's planting, building or fire always has to do the rest" is false here.

**It isn't a winning strategy.** A $20 flower box and a $12 bench do the same at about a fifth of the price, with no trip. So this is
a wording and test gap, not an exploit.

**The tests.**

- `test_only_one_town_thing_counts_near_a_seat` uses a drum planter and a kero lamp **by day**. The lamp is worth 0.0 by day, so the
  score is under 1.0 whether or not the cap exists. The test is vacuous.
- The case that matters is at night: kero lamp (0.6) plus neon (0.6) = 1.2 if both count.

**Fix.**

- Change that test to night, lamp plus neon, and expect 0.6.
- Add a test with the drum planter, a bus bench and a wild gum by day, and decide what it should say:
  - **Recommended:** reword the spec to "a town thing is worth at most 0.6, so something at the stop, built or grown, has to do the
    rest". Expect 1.0.
  - **Strict:** if the owner wants the original guarantee, a town thing's worth only counts towards `GOOD` when a non-town *built*
    kind is also there.

### 5. One shopping trip can empty the shared money and cost the stop its staff (medium; respects "no limit")

**Example, after BM.**

1. Four staff on 8-hour shifts are owed **$192** tonight.
2. At 10:00 the crew has $350.
3. A solo shopper buys the bowser ($150), the enamel sign ($90) and the railway lamp ($55): $295. The fare comes off too, leaving
   $45.
4. The stop then needs $147 more in takings before night.
5. The friends left behind are fewer, so `more_hands` is down, buyers take less and fewer hungry drivers come.
6. Any shortfall and `Staff.pay` lets staff go: "Kim left this morning. Wages came to $48 and there wasn't enough."
7. The staff who covered the trip are the ones who quit. BM's honesty-box cash going into the wallet before wages helps, but doesn't
   cover it.

**Fix (information, not a limit).**

- The BuyCard shows the money and tonight's wages so far: "Leaves $45. Tonight's wages: about $192."
- The line turns red when the buy would leave less than the wages owed so far plus the rest of today's shifts.
- The owner's "no limit" stays.

### 6. Step 2's fee-saving claim is wrong, and the free pallet's `deliver` path is open in step 1 (medium, for step 2)

**The plan's claim.** "Going alone saves at most $38 over three shops, so it pays only when you go for finds too."

**Recomputed with `Pages.BUSINESSES`.** A round trip is $20.

| Buying from | Standard fee(s) | Express fee(s) | Town round trip |
|---|---|---|---|
| Dot's only | $8 | $20 (3 h) | $20 |
| Ray's only (a radio) | $15 (next 10 am) | $35 (3 h) | $20, radio in hand about 65 game min after ringing |
| Col's only (a pack) | $15 | $35 | $20 |
| Ray's + Col's | $30 | $70 | **$20** |
| All three | $38 | $90 | **$20** |

- The town beats express at every shop (Dot's ties) on both money and speed.
- It beats standard whenever two of the three shops are needed, and it's same-day.
- The fastest trip: ring at :00, cab at :05, Let's go plus `WARNS` to :15, ride to :25, about 20 min shopping, then the cab home with
  an instant go (10 min warning, 10 min ride). That's about 65 game minutes.
- So "pays only with finds" is false. It isn't a chore, because Ray's and Col's stock are one-off purchases (packs, radios). Seeds,
  the regular restock, still favour the phone ($8 against $20).

**Fix.**

- Correct the outline's claim.
- Decide openly whether "town beats express for Ray's and Col's" is an accepted perk. I'd accept it.
- The step-1 `buy` already has a general `deliver: true` that puts *any* item on the free town pallet, which doesn't count towards
  `MOST_ORDERS`. In step 2 that would be a free 8-stack Dot's pallet outside the 6-order cap: critique 12 #3 coming back.
- The spec also says "If you're full, the shop offers to deliver it", which contradicts the step-2 outline's "phone things never go
  on the town pallet".
- Build the rule into step 1's `TownTrade.buy` now: `deliver` is only allowed for `TownStock.is_town(item)`. Add a test, so step 2
  can't forget it.

### 7. Town build kinds can be built from nothing with an ordinary `place` request (medium: integrity of one-offs and buy-against-build)

**What happens.**

- `Homestead._place` (homestead.gd:1467) refuses only loose builds and strings. It never checks `"in"` or `"item"`.
- `can_afford` is true for an empty cost.
- Town kinds must carry `in` and `cost` keys, because code reads `BUILDS[x].in` and `.cost` directly. The plan says "no `in`", which
  will become `"in": ""` with `"cost": {}`.
- A `place` request then builds a **free** `find_bowser`, `neon_star` or `town_shelf` at the stop:
  - one-off finds are duplicated;
  - free 0.6 comfort;
  - taking it down hands back the item (homestead.gd:1687), so the copy is permanent.
- The UI doesn't offer it, but the plan's own rule is "the host refuses".
- `carpentry.want` (plans and "wanted") needs the same check.

**Fix.** `_place` and `carpentry.want` refuse kinds with `"town": true`, `"town_only": true` or `in == ""`. Town things only come
down through `_set_down` from a hotbar item. Add a test: `place` with `find_bowser` gives `NONSENSE` and money and builds are
unchanged.

### 8. Smaller number problems (low)

**(a) A cab rung just before 4 pm can leave after `LEAVES_BY`.**

- `LEAVES_BY` (16.25) clamps only `coming`. At pull-up the plan sets `until = now + WAITS`.
- Rung at 16:00, it pulls up at 16:05 and leaves at 16:35. That breaks "nobody arrives after 4:35" (arrival is 16:45).
- Fix: `until = min(now + WAITS, LEAVES_BY)` at pull-up too, and a test at 15:59.

**(b) The neon OPEN sign counts as string lights while it's dark.**

- It's lit only while open, but nothing stops it scoring 0.6 at night when the place is closed.
- BM keeps the rest area working while closed, so drivers say "Those little lights. Lovely, that." about a dark sign.
- Fix: `neon_open` counts only while `not state.is_closed`.

**(c) Neon on a window ledge or wall may count for nothing outdoors.**

- `Rest.around` needs `is_outdoors(build.cell)`.
- Neon "rides" a ledge the way the radio rides a table, so its cell is probably the floor tile inside.
- Decide whether neon on an outside wall lights the seats in front, as string lights hung from walls do. Then test it.

**(d) Bert's step-1 pool runs out in about 9 game days for a keen crew.**

- Six are on show at the start, then 2 more every 3 days, so all 12 are seen by day 9–10.
- After that the morning line stops and Bert's is ordinary pieces only until step 3.
- That's fine for a playtest step. Tell the owner so it isn't read as a bug.

### 9. What a trip really costs at the stop under BM (no change needed; numbers for the owner)

Assumptions: drivers missed while away come from the traffic table; a goods sale is $15 and a meal $8, solo. The goods loss is the
demand ceiling; if stock runs out every day anyway, most of it just sells later.

| Trip (solo crew) | Goods buyers | Hungry | No staff, no box | Honesty box | One counter staff for the trip |
|---|---|---|---|---|---|
| 9:30–12:30 | 6.7 (≈$100) | 3.5 (≈$28) | up to ≈$128 | ≈$13 goods + $28 meals | $18 wages, ≈$0 lost |
| 13:00–17:15 (last cab) | 12.8 (≈$192) | 6.2 (≈$50) | up to ≈$242 | ≈$25 + $50 | $26 wages |

**Readings.**

- With a box or one staff member, a trip costs about $20–75 at the stop. That's less than one find. The main cost is the player's
  own hours: 1–5 of about 16 working hours.
- That's the right brake, and the $20 fare is noise beside it, as critique 12 said.
- A group trip shrinks the stop gracefully. `more_hands` drops for those in town, so buyers take less and fewer hungry drivers come.
  Friends left behind aren't swamped.

**The runner still wins on money.** The fare per cab no longer punishes groups ($20 either way). But a group costs more hours and
more of the stop's demand than one runner. "Going together is cheaper" is true only per head.

That's acceptable *only because town things carry no numbers*. Nothing bought in town pays back, so there's no optimum to chase.
Keep it that way (see below).

## Does one strategy win every time?

**On money, "never go" wins every time.**

- Every town thing costs 3–6 times its made equivalent plus the trip.
- No town thing earns.
- The cap holds it to 0.6.

That's the design, so the town is never a chore. The risk is the reverse: whether the trip feels worth it comes down to the finds
themselves. That's for the playtest, not the numbers.

**The only places the town beats the phone:**

- Ray's and Col's in step 2 (finding 6): an accepted-able perk on one-off purchases;
- the free pallet via `deliver` (finding 6): close it.

Nothing lets money buy a good spot more cheaply than building, though finding 4 shows money *can* make one.

## Worth protecting

- **Town things have no numbers of their own and count as an existing kind, once, at most 0.6.** This is what keeps "never go"
  from being a must-go. Never add a town-only `WORTH` kind or a traffic effect, now or in step 2.
- **The fare of $10 a cab.** It removes critique 12's runner penalty and is small enough to stay out of the way.
- **Prices 3–6 times the made equivalent.** The town never undercuts a friend's craft on cost.
- **Big town things on one free next-day pallet that never takes one of the 6 phone orders**, as long as it only ever carries town
  things.
- **Time keeps running and the last cab is at 5 pm.** The trip's real price is hours, and the dusk peak (18:30) is never missed.
- **Friends in town don't count at the stop** (`at_stop()` for `more_hands`, listeners and serving). Under BM the 1,000-cell offset
  also keeps them out of "someone could serve" for free.
- **The cab home never strands anyone** (`mini(FARE, money)`). Extend the same care to the cab out (finding 1).
