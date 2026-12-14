# Fresh Land: the first piece of Our Place

**Why:** the owner's direction, 15 December 2026. A new game starts on wild land beside the highway, not at a working
kitchen. This is the start of step 3 in the [game plan](../../game-plan.md), and the first code that isn't throwaway.

**Goal:** something the owner can play: clear land, gather, build, store, advertise, sell, sleep, and see the day's profit.
On your own or in co-op, with saves.

## What the owner asked for

1. The highway runs along the bottom of the screen. The land above it is wild: trees, bushes, grass, weeds, flowers, rocks and boulders.
2. Everyone starts with an axe, a pickaxe and a scythe. Cutting and mining clears the land, and what it gives goes in the hotbar.
3. E opens the build menu anywhere: categories, a tidy list, a small picture of each thing. R turns it before placing. Then you build it.
4. Storage holds things from the hotbar, and shows exactly what's in it.
5. Nobody stops until there's a sign that says what's for sale (firewood, grass, gravel and so on; food later).
6. The day runs by itself. Traffic changes through it and peaks at dusk. You sleep at night, and see the profit in the morning. You can sleep on the ground. Stay up too long and you pass out.
7. - and + zoom.

Nothing past this point is included: no food, shops, trades, staff, crops, weather or digging.

## Approaches

| | Trade-off |
|---|---|
| **A new project in `game/`, taking what works from One Dusk** (picked) | Some files exist twice, but One Dusk stays playable as it is and the real game isn't built on a throwaway |
| Change One Dusk in place | Quicker for a day. Its rules, phases, jobs and network views assume one kitchen, so nearly all of it would be fought with |

## How it works

- **The land** is 44 by 34 cells and different in every save. The road runs along the near edge, so it crosses the bottom right of the screen. (Straight across would mean turning the view, so land no longer lines up with the pixels.) There's a small clearing to start in.
- **One host runs the only world** (`sim/homestead.gd`). Everything that changes goes through `apply(state, change)`, on every PC. Joining sends the whole state once, then only changes, so anyone can join or leave at any time.
- **Hands:** the left mouse button uses what's held on whatever is in that direction, and keeps going while it's held down. 1 to 9 or the wheel picks from the hotbar. F uses what's close: storage, the sign, a bed.
- **Yields:** nothing is ever lost. If there's no room in the hotbar, the last hit doesn't land and the game says so. Until there's storage you can carry one stack of each good, so the wood for a crate always fits.
- **Building:** placing takes the materials and leaves a frame. Hammering finishes it, and friends can help. Materials come from your hotbar, then from storage within 8 cells. Taking something down gives everything back.
- **Storage** draws one piece for each thing in it, up to 20 to a stack.
- **Selling:** a sign goes within 3 cells of the road and lists up to three goods. A driver who wants one stops only if it's in storage within 10 cells of the sign. They walk to that storage, take it and pay. Each buys 40% more for every extra friend playing, so more hands earn more.
- **The day:** an hour is a real minute. It starts at 6:00 am, traffic is busiest from 5:00 to 7:30 pm, you can sleep from 8:00 pm, and you pass out at 3:00 am. The night ends once everyone here is asleep. Once half are, the clock runs six times faster, so nobody lies there long. A bed means a good night. In a swag you're sore until 8:00 am and on the ground until noon, and you work slower while you are. After passing out, you're sore all day. Nobody is sore for passing out on a night the others hurried, or if they only joined after bedtime.
- **Overnight** some grass, weeds and flowers grow back, never close to anything built. Trees, and a few rocks, come back too, but only well away from the road.
- **Going home:** when the day ends, what anyone away was carrying goes into storage, so it's there for everyone. Their tools stay theirs.
- **Saves** every two minutes, every morning and on leaving. The last three mornings are kept as well, and used if a save won't open.
- **On your own** nothing opens to the network. Inviting friends, or hosting from Co-op, is what lets them in. The game then asks the router to open the port (UPnP, `net/router.gd`), shows a join code and the public IP address and port, and closes it again afterwards. A join code (`net/join_code.gd`) holds the address, port and a key, so it needs no password. Joining by address needs the host's password (`net/door.gd`). If the router doesn't know its public address, `api.ipify.org` is asked for it.
- **Loading** (`view/around/loading.gd`) covers launching and going into the land. The first time anything's drawn the graphics card has to get ready for it, so `view/first_look.gd` draws one of everything behind it, by day, dusk and night. Anything new that can turn up on the land belongs in there too.

## My calls, for the owner to change

Prices, how fast a day goes, the list of things to build, and that money has nothing to be spent on yet.

## Tests that matter

Every yield fits or nothing happens. Materials are never lost or doubled, including when two people act at once. Nobody stops without a sign and stock. Everyone's copy of the state matches the host's. A save carries on exactly. The night ends with everyone asleep, or at 3:00 am, even if someone has dropped out. Nobody can be built in.
