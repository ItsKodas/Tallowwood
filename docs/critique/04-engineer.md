# Critique 04: The Multiplayer Engineer

**Verdict:** very buildable for four friends. The weak spot is *saving and hosting*, which could kill the world in month three. Numbers without a link are my estimates; [M] marks facts from memory.

## Protect these

- **"The world only moves while someone is playing."** No always-on server. The brief's best technical decision.
- **Hills one block tall.** Terrain is a small grid of tiles, not voxels.
- **Crates, not stacks (01).** Dozens of tracked things, not thousands.
- **The untimed Last Table (04).** A still moment to save, and to hand over hosting.
- **The radio call (04).** Warning of the heaviest load, sized to who is present.
- **Arriving by truck (04).** It hides loading.

## Cheap, expensive, fragile

| Idea | Cost | Make it easier |
|---|---|---|
| 400 passing cars (03) | Cheap, if faked | Send "red van, lane 2, 14:03"; each PC animates it |
| Crops, ageing, seasoning wood | Cheap | Store start time and conditions; calculate when looked at |
| Digging | Cheap alone; expensive *while 40 customers walk about* | Customers use floors, paths and lot only; occupied tiles refuse the shovel |
| Trucks manoeuvring in a player-made lot | Fragile | Marked bays, fixed drive-in curves, no vehicle physics |
| Two players carrying one log (01) | Fragile | One carries; helper adds speed |
| Changing host mid-rush without a pause | Very expensive | Don't. Reopen from a recent snapshot |

## Problems, worst first

**1. Nobody owns the save.** 04 wants any crew member to open the world; no note says how. *Case:* Ash hosts Tuesday. On Wednesday Ben opens his older copy and plays three hours. Now there are two worlds that cannot be merged. Steam Cloud won't help: files are isolated per user [1].
*Fix:* one **crew world** in a small online store, with a checkout: one host at a time, a numbered revision per save, and an expiring lock so a crashed PC cannot hold it hostage. Grounded's Shared Worlds work much like this [2]. If two versions ever exist, keep both and ask; never merge. Always allow manual export.

**2. A crash costs a whole evening's peak.** 04 saves nightly and on quit. *Case:* the host's PC dies at 20:00 after the convoy; about 19 real minutes vanish for four people.
*Fix:* snapshot every two or three minutes and send it to everyone connected, so anyone can reopen it.

**3. Updates will break old worlds.** *Case:* month three, you adjust tree generation. If the save holds only a seed, the forest regrows through the bakery.
*Fix:* generate land **once**, then save the result. A 256×256 map is about 256 KB. Give every item a permanent text name, number the save format, upgrade step by step, back up before upgrading, and refuse to open a newer save in an older build. Test every release against old saves.

**4. Disconnecting is only half designed.** 04 covers stepping away, not vanishing. *Case:* Ben's Wi-Fi drops while he holds the only pot at 18:20. The soup is gone, and the next big convoy waits for his nod.
*Fix:* after 20 seconds his items go to the nearest shelf and his peg empties. Stations own unfinished work, not players. Votes count only connected players.

**5. Joining midway needs its own design.** *Case:* Dev joins during the rush, loads a three-second-old picture and sees a crate Cleo already sold.
*Fix:* the join package *is* the save format, plus every change since it was taken. He steps off the truck once caught up.

**6. Provenance grows forever.** *Case:* sauce topped up daily eventually lists everyone and everything. At 03's roughly 150 meals a day, a 96-day year is 14,400 receipts.
*Fix:* a batch is one record; plates point to it. Keep the four largest contributors. Summarise unpinned receipts.

**7. Cards could become brittle recordings.** *Case:* staff replay "walk here, boil 40 s"; you move the stove.
*Fix:* save meaning, not movement: crate type, station type, stop condition.

**8. Waiting rules expire too fast for unequal hours.** A three-hour evening is one in-game week, so 02's two-week hold lasts two evenings and 04's Ribbon three. *Case:* one friend takes a fortnight's holiday and misses a regular's farewell.
*Fix:* also require a real-time minimum, say 21 days. Offer a separate **side world** for nights when someone is missing.

**9. The clocks disagree.** 03 has Friday-to-Sunday peaks; 04 has a six-day week; 01 cooks in real seconds. *Case:* on 04's 36-minute setting, a 240-second boil shrinks from three game hours to two.
*Fix:* settle the calendar before the first lasting save. Growing and ageing use game time; hands-on actions use real time.

## Who hosts

One player's PC runs the world and decides everything: sales, money, dice rolls, who got the crate. Others send requests. Each player controls their own walking; friends don't need cheat protection, which removes the hardest networking work. Solo is the same program with nobody connected.

**If the usual host is away:** whoever arrives first checks out the world. No always-on server, but someone must maintain the small online store.

## Right from day one

1. One authority for all world changes; solo uses the same path.
2. World data kept separate from what is drawn.
3. Permanent IDs for players, items and places. "The host" is never a special character.
4. Numbered saves, upgrade steps, backups.
5. Join, leave and reopen working before content is added. (The online checkout can wait.)
6. Game version checked on connection.
7. Connection method swappable.

04's first test leaves out saves and digging. Correct, but treat it as throwaway. Next build an ugly **spine**: two tiles, one crate, one customer, four PCs, simulated bad internet, host killed, world reopened elsewhere.

## Ways to build it

| | **A. Godot, 3D, fixed camera** | **B. Unreal 5.9, 3D, fixed camera** | **C. Unity 6.7, 2D or 3D** |
|---|---|---|---|
| Licence | MIT; no fee or royalty [3] | 5% after a product's first $1M; 3.5% if eligible for Epic's launch programme [4] | Free under $200K revenue/funding [5]; per-install fee cancelled [6] |
| State | 4.8 arrived 10 Dec [7] | 5.9 arrived 10 Dec [8] | 6.7 LTS, 9 Dec; two years of fixes [9] |
| Co-op | Player-as-host built in [10]; Steam add-on updated November for 4.7.2 and 4.8 [11] | Most complete: player-hosting, Steam lobbies [12]. Newer "Iris" system still experimental and optional [13] | Solid, but version 3 is moving to new foundations [14] |
| Main risk | Late-join errors are a common forum complaint [15] | Version 6 drops Blueprints and the Actor framework [16] | Version 7 due early 2027 [9] |
| Precedent | Dome Keeper, a digging game, added online play for up to 8 in April [17]; Pratfall shipped on 4.6 with Steam networking [18] | Many [M] | Many [M] |

**2D or 3D?** Networking costs the same. I favour 3D with a locked, orthographic camera: night headlights, hiding roofs, placing buildings and turning trucks need no redrawn sprites, and Blender supplies models. 2D wins only if someone loves drawing it.

**Connection:** Steam's relay hides home addresses and avoids router setup, but is only for games distributed on Steam [19]; that costs $100 per game [20].

## Recommendation: A

Godot, 3D, locked camera, one player hosting, Steam connection, own world-data layer. Use Godot's built-in syncing for characters only. Prototype on 4.7.2 and adopt 4.8 after its first fixes.

This game needs good bookkeeping, not cutting-edge graphics, and a years-long hobby needs stable terms and foundations. The cost: you write more save and join code yourself.

**What would change my mind**
- The owner is already fluent in Unreal. Familiarity beats my preference: choose B, stay on 5.9, avoid Iris, keep world rules in C++.
- Godot fails the spine test: 100 customers, 150 ms delay, joining at peak.
- You want realistic graphics or truck physics: B.
- A friend who will co-develop knows Unity: C.

## Only the owner can decide

**May any friend open the shared world and move it forward without the others?** If yes, build the checkout. If no, everyone waits for one person, as in Stardew.

## Sources

Opened unless marked †(search excerpt only). Epic's own licence and news pages refused access, so 4 and 16 rest on press coverage.

1. https://partner.steamgames.com/doc/features/cloud
2. https://shacknews.com/article/131883/grounded-shared-worlds
3. https://godotengine.org/license/
4. https://www.gamingonlinux.com/2026/12/epic-games-get-more-generous-with-the-new-unreal-engine-5-9-eula/
5. https://unity.com/products/pricing-updates
6. https://unity.com/blog/unity-is-canceling-the-runtime-fee †
7. https://www.linuxcompatible.org/story/godot-48-stable-release-putting-all-the-pieces-together-lands-december-10-2026/
8. https://forums.unrealengine.com/t/unreal-engine-5-9-released/2880274 †
9. https://unity.com/blog/unity-6.7-lts-is-now-available †; https://wnhub.io/news/engines/item-52995 †
10. https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
11. https://codeberg.org/godotsteam/godotsteam/releases
12. https://dev.epicgames.com/documentation/en-us/unreal-engine/online-subsystem-steam-interface-in-unreal-engine
13. https://dev.epicgames.com/documentation/en-us/unreal-engine/iris-replication-system-in-unreal-engine
14. https://discussions.unity.com/t/netcode-for-gameobjects-3-0-0-is-now-available/1736792/1
15. https://forum.godotengine.org/t/multiplayersynchronizer-failing-to-sync-for-late-joiners/124269 †
16. https://digitalproduction.com/2026/12/02/unreal-engine-6-blueprints-verse-scene-graph/
17. https://news.xbox.com/en-us/2026/04/13/dome-keeper-multiplayer/ †; https://ziva.sh/blogs/godot-multiplayer †
18. https://80.lv/articles/indie-team-breaks-down-shipping-multiplayer-game-with-godot-4-6-using-c
19. https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay
20. https://partner.steamgames.com/doc/gettingstarted/appfee

Stardew's host-held save: https://stardewvalleywiki.com/Multiplayer †
