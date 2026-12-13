# Critique 07: Ten Friends, and the Engineer

**Verdict:** the adjustment is not enough. Six at once mostly works. What breaks is *which* six. Unsourced numbers are my estimates.

## Three evenings

**Five on, step 3.** Four crafts, so one friend gets "building, clearing and hauling", with no craft or receipt. With six, two do. This lasts until the Baker in step 5. The opening's one driver occupies about three people.

**All ten.** Twenty customers is two each, and crafts are doubled up. Fine occasionally; don't balance for it.

**A different five each time.** Tuesday's group spends Friday's savings and puts the café where the porch was. Luke returns to picked beds and a regular whose order is already hidden. By step 8 the shortage reverses: eight crafts, five people.

## Rules that assumed four

| Rule | Failure | Smallest fix |
|---|---|---|
| **"Everyone's say"** | If all ten, nothing passes. If those online, four spend ten people's money | Rushes and orders: majority online. New shops and large spends: noticeboard; half the active crew (played this month), or a real week without objection |
| **Ribbon** | Ten month-long ribbons can hold every opening | Two held things at most, each held once, for a month in total |
| **Seasons wait** (Q3) | Someone is always away | Wait only with fewer than four on |
| **Four starting crafts** | Fifth and sixth are labourers | With five or more, open foraging and furniture from week one |
| **Shared top level** | Two Lot Bosses do one job; that craft has no branches | Add *radio and deals* and *yard and parking* |
| **"Each craft decides"** | Two Cooks, one menu | Tonight's practitioners split the board; saved dishes are never deleted |
| **Rushes "grow with who's on"** | Six accept nine trucks, three leave | Re-size at dusk, downwards only |
| **Parking** | Scaling trucks by headcount breaks "a quiet night fits" | Trucks follow bays (big rush = bays plus two); headcount changes what visitors want |
| **Ten crates** | Eight crafts plus resale; someone gets nothing | One guaranteed per craft in use; argue over the rest |
| **Beds, staff** | One hire covers one craft; a different one is missing nightly | Hires know two or three crafts, fill the gap, step aside for players |
| **The Usual** | Counts visits you missed | Count per player |
| **Receipts** | One or two dishes miss the builder, parker and server | Add one non-food line; favor whoever hasn't been named lately |
| **Last Table** | No ready rule; one person holds nine | Majority ready starts 60 seconds; anyone can pause once |
| **Starting crate** | Equips founders, not the seventh friend | Everyone brings basic tools |

**Add** a "while you were out" page. Demolished things return to storage.

**Leave alone:** day length, customers on screen, hotbox slots, one wallet, tip jars, regulars remembering each person.

## One world or two?

**One.** Split ten in half at 50% attendance and two or three are on, below the size being tuned for. One world also keeps missing friends present.

The cost: a year is 16 evenings. Two groups alternating weekly finish in eight weeks, each seeing half. Ribbons protect the big moments.

**Split if, after a month, the groups share fewer than two regulars.** Copy the world or start fresh; never merge.

## Engineering

**Six: yes, if updates are limited. Ten: plausible, unproven.** The largest Godot precedent I found is eight [1].

**Host upload,** for 50 moving things at 40 bytes each:

| Updates per second | Six playing | Ten playing |
|---|---|---|
| 60 (Godot defaults to every network frame [2]) | 4.8 Mbit/s | 8.6 |
| 20 | 1.6 | 2.9 |

Some Australian plans upload at only 10 Mbit/s [3]. Ask for upload speeds along with PCs. Host on a strong PC; it runs the world and draws the game.

**Joining mid-rush.** Godot's automatic spawning has an unanswered late-join report [4]. Send the save plus later changes, in pieces: Steam messages are capped at 512 KB [5]. Valve's docs say the default send rate is unlimited [5]; its open-source code says 256 KB/s [6]. Set it explicitly.

**Crash.** "Three minutes lost" fails if the only snapshot is on the dead PC. Trickle copies to two other players.

**Order of work.** Step 3's group evenings need two things listed in step 4: **joining partway through** (already tested in step 2) and **the shared online world**, or copies soon diverge. Move both up, or at least fix one host for step 3.

### Pass mark

Ten players and 40 customers is right. Tighten the rest:
- Weakest PC *joins* at 30 fps; the usual host's PC *hosts* at 60.
- 150 ms delay **plus 2% packet loss** (Steam can simulate both [5]).
- Host upload averages under 3 Mbit/s.
- Two hours of joining, leaving and everyone rejoining at once.
- Host killed; world reopens **on another PC**, with matching checksums.
- Bots daily, ten real people once.

If only eight passes, cap at eight.

### Decide on day one

1. The crew list (permanent IDs) is separate from who is connected (a setting).
2. The host can run with no player attached.
3. Everything goes through the host's rules, never friend to friend; the Steam add-on made that relay opt-in [7].
4. Update rates: 0.3 Mbit/s per friend.
5. **Steam paperwork.** Steam's relay needs a Steam game [8]; first-time developers wait three weeks after getting an app ID before requesting keys [9]. Start during step 1, and choose how One Dusk connects meanwhile.

## One Dusk

Fair with four, diluted with six:

- **Spare hands hide a missing job.** *Nobody takes over the removed choices; fixed defaults apply and that player floats.*
- **The fifth only serves.** *Split the overloaded Maker: one keeps fire and wood, the fifth builds. Everyone serves.*
- **The sixth's bread arrives a day late.** *Start with yesterday's tray.*
- **The Grower has no dusk job listed.** *Fresh plates, as in the main plan.*
- **"Different names" is too easy with six.** *Pass: three or more named, nobody by more than half. Also ask, "When had you nothing to do?"*
- **Two groups can muddle results.** *Same five both evenings. Fix problems, then five fresh friends repeat it, removing a different job.*

It can't test changing line-ups. In step 3, run two evenings sharing only two players, then ask returners: "Is it still yours?" Use that for step 4 too.

## Protect

Anyone can do any job; skills are never lost; refusing a rush is free.

## Minor

CLAUDE.md's "four players" check is stale. "More than you have players" is false in year one: eight professions, ten friends.

## Sources

† search excerpt only.

1. https://news.xbox.com/en-us/2026/04/13/dome-keeper-multiplayer/ †
2. https://docs.godotengine.org/en/stable/classes/class_multiplayersynchronizer.html
3. https://www.accc.gov.au/media-release/service-quality-and-consumer-protections-to-improve-in-proposed-changes-to-nbn-regulation †
4. https://forum.godotengine.org/t/multiplayerspawner-errors-when-joining-in-progress-game/129301
5. https://partner.steamgames.com/doc/api/steamnetworkingtypes
6. https://github.com/ValveSoftware/GameNetworkingSockets/blob/master/src/steamnetworkingsockets/clientlib/csteamnetworkingsockets.cpp
7. https://codeberg.org/chmod755/multiplayerpeer
8. https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay
9. https://partner.steamgames.com/doc/features/keys
