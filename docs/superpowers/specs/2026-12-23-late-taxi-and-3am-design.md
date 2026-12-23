# The taxi waits, and the 3 am rescue

The owner, 23 December 2026: "Also im not a fan of being forced to go home at 5pm. I think if you get a taxi somewhere, it will wait
for you until u wanna go home, but if it gets to 3amthen you will pass out, get sent home, have a cutscene of a local have finding
you in the cave and taking you home, not sure if there should be a punishment"

**Why:** the mine and town are places to lose track of time in together. A clock that throws everyone out at five works against that.

## What changes

1. **No last cab.** Nothing happens at five. No warning at 4:45, no sweeping anyone up. The cab home from each place waits at its rank
   at any hour, until someone gets in and says go, or the day ends. Same $10.
2. **Ringing for one.** To the mine: 8:30 am to 10 pm. To town: 8:30 am to 4 pm as now, because the shops shut at five. Whoever's in
   town after that can stay as long as they like; the shops are shut.
3. **3 am.** The day already ends then, for everyone, and anyone still up wakes sore all day. That stays. Anyone still in the mine
   or in town (not in a cab) now gets a short scene first:
   - They're lying where they dropped. In the dark, a torch comes round the corner: a local walks up, stops by them and says a line.
   - Fade to black, with a line in the game's letters: who found them and drove them home.
   - The morning card, at the stop.
   In the mine it's Glenys, who the mine's design already has running the weighbridge. In town it's Bert, from Old Wares.
   Friends who dropped in the same place are in one scene. It's about 8 to 10 seconds, and can be skipped.
4. **No new punishment (Claude's call, for the owner to change).** Passing out away from the stop costs what it does at the stop: a sore
   back all day. Nothing's lost or dropped, and no fare. Going missing in the mine is a story, and the sore back's already a cost.
5. **Words.** Every line that says five o'clock, the last cab or the yard's taxi sign (which is gone) is put right. Late at night away
   from the stop, the tired warnings say to get back to the cab, not to find a bed.
6. **Where the cab pulls up at the stop** is just off the tar (done: `Taxi.STAND`).

## Not in this

Beds or swags in the mine. Townsfolk about at night. Losing money, tools or lumps. A second scene of the drive.

## Approaches

- **The host stages the scene, then ends the day (picked).** Everyone's PC draws the same people in the same place, as with the ambulance
  (`sim/rescue.gd`), and nothing has to pretend someone's still in the mine once they've been sent home.
- Each PC plays it over the morning. No wait for anyone at the stop, but it has to draw a place its player has already left.
- Words on a black screen only. Cheapest, but it isn't the scene the owner asked for.
