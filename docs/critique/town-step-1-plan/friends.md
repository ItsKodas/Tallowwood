# Review: Town step 1 plan (Wal's Cabs, the main street, Lorna's and Bert's): friends and originality

*Fresh reviewer. I didn't write the plan. Reviewed: `docs/superpowers/plans/2026-12-19-town-step-1-taxi-and-finds.md`, against the spec `docs/superpowers/specs/2026-12-16-town-design.md` (including "Settled on 19 December 2026"), game plan Part 1 and critiques 13 and 14. I also checked the plan's claims against the code in `game/rules/rest.gd`, `game/rules/plot.gd`, `game/sim/walking.gd` and `game/rules/pages.gd`. This is advice only: the owner decides.*

## Short version

The cab is the best idea here. "Hop in?", one fare per cab and the Coming! button are friendly, and I found nothing like them in other games. The finds' lines are warm and local. But the plan breaks its own promise in one place: the person who rang can press Let's go and leave behind a friend who pressed Coming!. Step 1's 12 finds are gone in about one and a half evenings, so most of ten friends never get one. Drivers' remarks about finds take credit away from friends' craft. The street has nobody on it, although the reason for leaving townsfolk out ("once livelier people is in") no longer applies. On originality, the trip is clearly in Stardew's desert-bus family, but it doesn't copy anything specific. The one real-brand problem is **Esky**, which is a registered trademark.

## Findings, most serious first

### 1. Let's go can leave behind a friend who said "Coming!" (high, friends)

**Where it fails:** Sam rings and hops in. Jo is in the kitchen at the far west of the plot and presses Coming! (+15 s). Sam doesn't see that and presses Let's go. Task 4 step 3 sets `until = now + WARNS` (10 s) no matter what, so the cab leaves 10 s later while Jo is still walking.

The cab waits at x 89 (`Plot.SIZE.x + 1`). At 3.6 tiles/s (`Walking.SPEED`), the walk takes about 12 s from the start spots and about 25 s from the west edge. A 10-second warning only covers about 36 tiles.

Critique 13's fix was meant to stop exactly this ("so 'Let's go' can't leave them behind"), and the spec carries that intent.

**Fix:**
- `go` sets `until = max(now + WARNS, latest Coming! hold)`, still capped by `HOLDS_AT_MOST` and `LEAVES_BY`.
- Record who pressed Coming! on the cab (`coming: [names]`), and show it on CabPanel and the strip: "Jo's coming."
- Add a test: Jo presses Coming!, then Sam presses Let's go, and the cab is still there 12 s later.

**Related lock-out:** Sam rings for Jo ("I'll get you a cab"), and Jo hops in, but Sam never does. Only `by` may say go, and `by` passes on only when `by` *hops out*. Jo can't press Let's go and has to sit out the full 30 s or more.

**Fix:** when `by` isn't a rider, any rider may press Let's go. Equivalently, `by` becomes the first rider. Add that case to `test_only_whoever_rang_says_go`.

### 2. Step 1's finds are gone in about 1.5 evenings, and most of ten friends never get one (high, friends)

**The numbers:**
- Six finds are on show at the start, and six more are in the pool.
- Two are added every three game days.
- An evening is about seven game days.

If the crew buys what it sees, evening 1 shows 6 + 2 + 2 = 10 finds, and the last two appear early in evening 2. From then on, Bert's sells milk crates, enamel jugs and kero tins until step 3. The friends who weren't on for those first evenings, or who always stay to mind the stop (the Cook, as critique 13 predicted), never find anything. That's the "people racing ahead and finishing things without the rest of you" that the owner hates, applied to the shop that's meant to be the point of the trip.

**Fix (pick one or both; the owner's call):**
- **Don't release step 1 on its own.** Playtest it privately, or release it with step 2, when the pool grows to about 20. The plan says later steps are "planned when step 1 is played". Add a line saying step 1 isn't released to Steam by itself.
- **A gentle rule at Bert's: one find per person per day.** "Leave a few for your mates, eh?" This doesn't touch the owner's choice to trust friends with the shared money. It only stops one trip from sweeping the shelf. If the owner doesn't want a rule, the playtest should at least count finds per person.

Lorna's repeatable stock is what saves a late arriver. Keep it repeatable.

### 3. Remarks about finds crowd out friends' craft credit, and town things can earn "made by" praise (medium-high, friends)

**Two failures:**

- **Task 7:** with chance 0.35, a find remark is said *instead of* `Rest.remark`. Today, a good spot's remark is the friend credit: "{by} built the fire? Tell {by} it's a beauty." (`PRAISE_BY` fires half the time.) Put a bowser beside the Sheddie's fire seat and about a third of the Sheddie's praise turns into "Sam found the old bowser? Good eye." A keen shopper who puts finds beside every good seat gets their name said more than the people who built the place. That goes against the spec's anti-goal, "Town things beat made things".
- **`Rest.remark` with `counts_as`:** `remark()` takes `found[0]`. If that's a town build, it looks up `PRAISE[best.kind]` and `PRAISE_BY` using the build's `by`, which is whoever set it down. A bought oil-drum planter then gives "{by} planted those flowers? Green thumbs." That credits the shopper for gardening, which the spec forbids ("found by, never made by"). A neon kookaburra gets "Those little lights. Lovely, that." The plan says counts_as "gives no Rest.PRAISE" but never says how `remark()` does that.

**Fix:**
- A find remark may replace only a hint ("Bit dark out here…") or silence, never a `PRAISE` or `PRAISE_BY` line.
- In `remark()`, skip town builds when choosing `best` for praise. If only a town build makes the spot good, say nothing or say the find remark.
- Test both cases: "a Sheddie's fire plus a bowser: the fire's praise rate is unchanged", and "a drum planter alone never says Green thumbs".

### 4. An empty street makes the first playtest a let-down (medium, friends)

The owner asked for "an old country town with lots of people". Step 1 has two keepers and nobody else. The plan puts townsfolk in step 3, "once livelier people is in". But livelier people steps 1 to 3 are already merged (memory: step 3 at fcde3ce, 18 Dec), so that reason has gone.

The plan also drops the spec's **benches** (the spec has "footpaths, benches, a taxi rank"). Task 1's layout has none, so friends who arrive together have nowhere to stand around and talk except the shop floors.

On the first trip, friends walk past three closed facades, see two shops, and the only living thing is a keeper with one line. It will feel like a ghost town, and the playtest verdict will be about the emptiness, not the finds.

**Fix (cheap, no networking):**
- TownView draws three or four still or seated townsfolk from the existing looks: two on a bench, one at the newsagent's window, one under a verandah. They're local to each PC and aren't simulated, so there's nothing to sync.
- Add two street benches. If they can be sat on (a town-side `sit`), that's the bench critique 13 asked for. If that's too much for step 1, make them looks only and add sitting in step 3.
- Real walking townsfolk stay in step 3.

### 5. A late ring buys 25 real seconds in town, with no warning before the last cab (medium, friends)

**Where it fails:**
- Ring at 3:59 pm. Coming! holds can run to `LEAVES_BY` 4:15 pm, then the 10-minute ride (`RIDE`), so you arrive at about 4:25 to 4:35 pm. The last cab goes at 5 pm.
- At a game minute per real second, that's 25 to 35 real seconds, and about 10 of those are the walk from the rank (12, 19) to Bert's door.
- The Taxi app lets you ring anyway and charges $10 for it.
- Separately, anyone in town at 4:59 pm is put in the cab mid-browse, with nothing said beforehand.

**Fix:**
- Stop ringing at about 3:30 pm (`RINGS_UNTIL := 15.5`), or keep 4 pm and have the Taxi app say "Last cab home at 5. You'd have about 25 minutes in town."
- Add a town line at 4:45 pm, said by both keepers or as news to town players: "Wal's last cab goes at five, love."
- Add a test for the 4:45 pm line.

### 6. The 10-second warning is dead air when nobody's left to wait for (medium, friends)

**Where it fails:** a solo player, or a crew that's all already in the cab, presses Let's go and waits 10 s. On the way home, the same thing happens at the rank. That's 20 s of nothing per trip, every trip, on top of the 10 s ride each way that can't be skipped.

**Fix:** when every player at the stop (or in town, for the cab home) is already a rider, Let's go leaves at once. Add a test.

### 7. Friends in town don't hear that someone is on the way (medium, friends)

**Where it fails:** Kim joins at 2 pm. Kim sees "Sam and Jo are in town. Ring Wal's Cabs…", rings, pays $10 and rides in alone. Meanwhile Sam and Jo have just left from the rank, because nothing told them Kim was coming. Task 7 sends taxi lines only "to players at the stop".

**Fix:**
- Send `left` news to town players too: "Kim's on the way to town."
- Let town players see the out cab's state on the Taxi app.

**Same theme:** the spec says "you're in the cab together", but the RideCard shows only trees and a line of text. Add the riders' names ("Wal's Cabs. Next stop: Tallowwood. Sam, Jo and Kim") or the backs of their heads, so the ride feels shared. Riders also aren't drawn at the stop while the cab waits, so friends at the stop see an empty cab. Drawing heads in the windows would make "Hop in?" feel like an invitation from people.

### 8. "Esky" is a registered trademark (medium, brands)

`find_esky`, "Old metal esky", is used as a common word. But ESKY is a registered Australian trade mark, owned through Coleman and Newell (IP Australia mark 865538). Wikipedia notes that using it can need the brand owner's approval, although it's close to generic. Part 2 says no real brands, and the game might be sold.

**Fix:** "Old metal cooler", "Old drinks cooler" or "Old ice box". Keep the line ("Went to every cricket match in the district.").

`net/door.gd` also uses "esky" in a word list (join codes). It's low risk because it isn't a product, but it's worth swapping at the same time.

"Bowser" began as a brand, but it's long generic in Australia, so it's fine.

### 9. Keepers' lines that read badly (low-medium, words)

- **Lorna's "Morning! Have a look around, love."** is wrong from noon to 5 pm, when most trips happen. Fix: "G'day! Have a look around, love.", or pick Morning or Afternoon by the hour.
- **Bert's "G'day. Everything's got a story. Ask me."** promises a conversation that doesn't exist: F, "Say g'day", repeats the same line. Fix: "G'day. Everything in here's got a story. It's on the tag."
- **One hello each** goes stale by the third trip, especially solo, where the keepers are the only voices. Fix: three or four hellos each, picked at random. That's words only, and it doesn't touch step 3's "remembers orders".

### 10. Smaller things (low)

- **"One of a kind. Once it's gone, it's gone."** (BuyCard) is a sales-pressure line. It nudges the keen friend to grab, which feeds finding 2. Fix: "One of a kind. Bert won't see another." It gives the same fact without the push.
- **Long name lists overflow.** `test_every_town_line_fits` uses the longest *single* name, but `left` with ten riders ("Sam, Jo, Kim, … went to town.") will run over at 1090×617. Fix: after three names, "Sam, Jo and 4 others went to town." Test with ten names.
- **The join note after 4 pm** says "Ring Wal's Cabs on your phone to join them", but ringing is refused then. Fix: after `RINGS_UNTIL`, say "Sam and Jo are in town, back by about 5:15."
- **Doubled message.** The `here` line stays in News until the cab goes, *and* the TaxiPrompt strip says the same thing with a countdown. Use one: the strip.
- **Big crews.** With nine friends, the strip plus four News lines per trip (coming, here, leaving, left) adds up. Consider showing only `left` and `back` in News, and keeping the rest on the strip. Keep the Coming! button clear of the hotbar, so a click meant for the bar during hands-on prep doesn't hold a cab.
- **Wording:**
  - Australians say *newsagency*, so the facade should read NEWSAGENCY. "Draper" fits an old country town better than "haberdasher".
  - "Dug up when the road went metric" reads better as "Pulled out when the road went metric."
- **The ride card and the mountains.** The global constraint bans peak names, but nothing stops a builder adding the skyline behind the gums for atmosphere. The spec's non-goal says no view of the mountains from town, and the game plan requires the traced shapes if they ever appear. Say it plainly in Task 9: "No mountains on the ride card or the town skyline."

## Is a first playtest of step 1 fun on its own?

The first trip, yes. Ringing a cab together, the shared fare, stepping out on a verandah street, the provenance lines and the neon OPEN sign lit at home should land well.

From the third trip on, it's thin unless findings 2 and 4 are dealt with:
- The street is empty.
- Lorna's eight items are five neon shapes that do the same thing, plus three boards that count for nothing.
- Bert's turns to milk crates in evening 2.

I'd playtest it privately with the fixes above and ask:
- Who went, and who never did?
- Who has a find?
- Did anyone miss the cab or feel rushed?
- Did the stop's crew notice what came back?

## Are the cab rules friendly or naggy?

Mostly friendly:
- **The 30 s wait** is short and capped.
- **Coming!** is the nicest touch, once it actually protects the friend (finding 1).
- **The last cab at 5 pm** protects dusk, and "Better get you back before the trucks" is a good line.

Naggy parts:
- the 10 s warning when nobody's waiting (finding 6);
- the doubled `here` message;
- the late ring that buys no time (finding 5).

## Words overall

They're warm, Australian and not cartoonish. "Love", "G'day", "mates" and "Good eye" are used sparingly, with no put-on accent. The find lines are the best writing in the plan: "Kept time over a counter for forty years. Still a bit slow.", "Sat outside the general store till the bus stopped coming.", "Empty. Bert checked." Nothing reads as offensive. The words to fix are in findings 8 to 10.

## Too close to another game?

| Game | What's similar | What makes ours different | Verdict |
|---|---|---|---|
| **Stardew Valley**: the desert bus and the Oasis | A paid ride to a separate place, a shop that sells things found nowhere else, and a late-afternoon cut-off (the bus runs to about 5 pm) | You ring it yourself on your phone. Friends hop in, one fare per cab, and Coming! holds it. The driver is faceless (Pam isn't). The stop keeps running. Finds come home with your name on them | Same genre idea. No copied expression |
| **Stardew Valley**: the Traveling Cart | Random, limited stock that changes | One of each per crew, local road heritage with a provenance line, and "Found by" | Fine |
| **Animal Crossing**: Kapp'n, City Folk's bus, Re-Tail, NH's next-day delivery and full-pocket "send it home" | A taxi to special shops, a second-hand shop with slots, and buying big now for delivery tomorrow | Wal is a business name, never a character: no singing and no chat. Delivery is our own truck and pallet, with no daily order cap and no letters. "No room in your bag. Put it on tomorrow's town pallet?" is how real shops work | Fine. Keep the driver silent, and keep the ride card free of any character |
| **Dinkum** | Australian co-op with named shopkeepers | An outback island in 3D, with the shops on your own island. Its resident lists I found (Fletch, John, Sally, Theodore, Milburn, Rayne, Ted Selly, Jimmy) have no Bert, Lorna or Wal. That's a search, not a full check | Fine |
| **Supermarket Simulator** and similar | A neon or OPEN sign at the shop | Ours is decoration that only *shows* whether you're open. It isn't the open/close control | Fine |
| **Cozy Grove, My Time at Portia** | From memory: daily drip-fed shop stock, and town shops with keepers | Nothing specific shared that I know of (unverified) | Fine |

**Names:**
- My search found no Queensland business called "Bert's Old Wares" or "Lorna's Signs & Neon". The spec's 19 December section records a search only for Tallowwood and Wal's Cabs.
- Add Lorna's and Bert's to the pre-release name check alongside Ray's, Col's and Wal's.

**Glass House Mountains:**
- No peak names appear anywhere.
- The mile post says BRISBANE.
- The town's skyline has no view, which matches the spec's non-goal.
- The only gap is the explicit ride-card line in finding 10.

**Brands:** Esky (finding 8). Everything else is generic.

## Worth protecting

- **"Hop in?" with one fare per cab.** Going together is the cheap way, and critique 14 found no match. This is the town's identity.
- **Coming!**, once it really protects the friend.
- **Last cab at 5, home by 5:15:** dusk is protected, with "Better get you back before the trucks."
- **Provenance lines and "Found by".** They make Bert's ours and not a loot cart.
- **"Someone's just bought that."** The second buyer isn't charged, and the first gets it.
- **The free town pallet** doesn't use one of the six phone orders.
- **Town things count once, as what they look like, and can never be sold or promoted.**
- **The neon kookaburra in the newsagent's window:** you see a thing in use before you buy it.
- **Nobody is ever saved in town,** and old saves get a fresh town.
- **The friends-in-town-don't-count rule** for how busy the stop gets.
- **The quiet driver and the game's own music on the ride.**

## Sources (for findings 8 and the Dinkum and name checks)

- [Esky, Wikipedia](https://en.wikipedia.org/wiki/Esky)
- [IP Australia trade mark 865538, ESKY](https://search.ipaustralia.gov.au/trademarks/search/view/865538/details)
- [Coleman buys Australia's Esky brand](https://sgbonline.com/coleman-buys-australias-esky-brand/)
- [Dinkum residents guide, TechRaptor](https://Techraptor.net/gaming/guides/dinkum-residents-guide) and [Dinkum NPCs, Listium](https://listium.com/@JennyRose1500/97758/dinkum-npcs)
- A web search for "Bert's Old Wares" and "Lorna's Signs" in Queensland returned no matches.
