# Livelier people

*Approved by the owner on 17 December 2026 ("approve the livelier people design"). Nothing built yet. Reviewed on 17 December 2026 by a builder check
and four critics: scope and balance ([15](../../critique/15-people-scope-and-balance.md)), cost on the weakest PC
([16](../../critique/16-people-cost.md)), multiplayer and old saves ([17](../../critique/17-people-multiplayer.md)) and
closeness to other games ([18](../../critique/18-people-originality.md)). Their fixes are folded in below and marked
"(review)". A fresh reviewer then checked the fixes; what it found is marked "(fix check)".*

## Why

The owner's words: people "should all walk a bit differently, speeds, walk style animation, shouldnt always look like a robot
that knows exactly what its doing", and there should be "a larger variety of clothing that can be used on the npc's as well,
maybe some more body types like larger people, more hair styles, different faces, etc". Later: people "should path find
around each other instead of going through each other".

Tallowwood's crowd is built on this, so it comes first ([the town design](2026-12-16-town-design.md), "Depends on"). The
stop's drivers and rest-area visitors get it straight away.

Success is a crowd at the stop that you can read at a glance as real people: a local taking their time, a tradie in hi-vis
striding to the counter, a trucker stretching after a long haul. Nobody slides through anybody else, and no two of them walk
the same.

## What the owner decided

- **People glance around, slow down, and stretch after a long drive.** That's what the owner pictures between the truck and
  the counter.
- **People step around each other** instead of walking through each other.
- **Players get the new looks too,** in the character creator.
- **The crowd is locals, farmers, tradies in hi-vis, and mums with kids.**
- **Kids come in a later round,** not this one.
- **Strangers are made from kinds of people** (approach A below).
- **The new looks are trimmed** to what reads from the game's distance and doesn't multiply the drawing work (see "Looks").

## Approaches

How a stranger gets dressed and walks:

| | Approach | Good | Cost | |
|---|---|---|---|---|
| **A** | **Kinds of people.** A short list of kinds (local, farmer, tradie, trucker, traveller), each with its own signature pieces, range of walks and habits. Each person still differs at random within their kind | The crowd reads as real people. Tallowwood reuses the kinds | The kinds have to be written, and there are fewer odd surprises | **Chosen** |
| B | Pure mix, as today: every choice picked at random from bigger lists | Cheapest | A jogging tradie in a cardigan. The crowd reads as noise, and "locals" never really appear | |
| C | Every townsperson designed by hand | The most character | A fixed few faces that repeat, lots of writing, and it overlaps the regulars | |

The walk itself isn't a choice. Today's walk is worked out from a handful of numbers (stride, bounce, arm swing, lean), so
each person gets their own numbers. Hand-drawn walk animations wouldn't fit how people are made.

## Goals

- **No two strangers walk the same,** and you can tell a kind of person by how they move as well as what they wear.
- **People look like they're thinking:** glancing, easing off, stopping to stretch or look.
- **Strangers and staff never walk through each other.**
- **More bodies, faces, hair and clothes,** for players and strangers alike.

## Non-goals (not in this project)

- **Kids, and families or couples getting out of one vehicle.** The next round, together, because they need the same work
  (*my call*). Until then, one person still gets out of each vehicle, as today.
- **Any change to money, demand, patience or how busy the stop gets.** This project changes how people look and move, not
  what they buy or how long they stay on average.
- **Town behaviour:** chatting in pairs, window shopping, going in and out of shops. That's the town's project. This one gives
  it the bodies, walks and kinds to build on.
- **A walk you pick for your own character.** Players' own walk follows the body they choose, and that's all.
- **A mirror** for changing your character in a world you've already played. The game plan promises one; it's its own small
  job (see "Ideas held back").
- **Players bumping into each other.** Players still pass through each other, as today. The owner asked for strangers.

## Anti-goals (failures even if it works)

- **The dawdling costs you a sale,** or makes a hungry driver give up.
- **A crowd traps a player,** at a counter, in a doorway or anywhere else.
- **Two strangers freeze facing each other** in a doorway.
- **The weakest PC stutters** when a car pulls in or a crowd arrives.
- **Players can't tell each other apart** any more. Today the shirt colour does that job, and nothing here may take it away.
- **A look is locked to Male or Female,** or a kind of person is.
- **Someone you've met changes.** A regular, a phone contact or a staff member never turns up with a new face or a new name.
- **A body or an age becomes a joke** (review). No waddle, no costume.

## How it plays

### 1. Moving

**Each person has a walk of their own.** It comes from their number, so the same driver always walks the same way on every
PC:

- **Speed.** Today every stranger walks at 2.1 cells a second. Now it's somewhere from about **1.4 to 2.4**, set by their
  kind (review: faster than 2.4 looks like jogging).
- **Stride, bounce, arm swing and lean,** each their own. These come from the person, not only from their speed, so a brisk
  tradie still walks rather than jogs (review).
- **Body:** a larger body stands and walks with feet a little wider apart, **and nothing else changes**: no extra roll, no
  extra bounce (review). An older person may have a slight stoop or a slower walk, rarely both, and some older people walk
  briskly (review).

**Little things on the way** (the owner's picture):

- **Glancing around.** Now and then the head turns towards something worth a look, best of all **things friends made or
  found**: the Sign, the garden beds, a find brought home from town, a passing truck (review). At dusk, someone may shade
  their eyes from the low sun, or lift a hand to a passing truck (review). The head never turns all the way round.
- **Slowing down and picking up again.** Speed drifts a little rather than holding dead steady.
- **A stretch after a long drive.** On getting out, they stand and stretch before heading over: arms up, or a hand to the
  back. Truckers almost always do, travellers often, and a local who's only driven twenty minutes rarely does.
- **A pause now and then** to look at something, mostly after they've been served.

**It never costs you a sale** (*my call*, with review fixes):

- **Patience only counts the time today's walk would take.** A slow walker or a stretch never makes a hungry driver give up
  sooner than today (review: today patience runs down during the walk).
- **The queue goes by who reaches it first,** not who got out first, so a slow walker never holds an idle counter (review).
  The extra patience for being further back in the queue is worked out when they reach it, not when they get out (fix
  check).
- **Food customers walk at today's 2.1 on average,** across all the kinds that come to eat (fix check).
- **No pausing on the way back while every bay is taken,** so dawdling never costs a parking space (review, fix check:
  a car that finds no room drives on rather than waiting).
- **Sitting time stays the same on average.** Locals sit a little longer and tradies a little less, around today's 30 to 90
  seconds (review).
- **Staff walk at today's 2.1** and never dawdle, so a slow staff member never serves fewer customers (review).

**Players** walk as they do now: the keys set where and how fast. The body they chose changes how the walk looks (wider feet
for a larger build), never their speed. *Looks never change how well you do anything.*

### 2. Stepping around each other

Today nothing stops drivers, visitors and staff walking through each other. Now:

- **Strangers and staff step aside** when someone's in the way, and pass shoulder to shoulder on a path.
- **In a doorway or a narrow spot, one waits** for the other to come through.
- **It never deadlocks.** If two are stuck facing each other for more than about a second, one backs off and goes round.
- **Strangers give way to staff and to players** (review: staff stuck behind a queue would slow dusk service). If a stranger
  is boxed in and can't, staff wait about two seconds and then pass through, the same as the rule for players below (fix
  check).
- **Players are never blocked.** Each player's own PC moves them, so a player still passes through a stranger if they walk
  straight into one, as today. To make that rare, strangers start stepping aside early, guessing where a player is heading,
  and leave players more room than they leave each other (review: with 150 ms of lag, stepping aside late looks like walking
  through people).
- **A player standing still never jams the place.** If a player holds a stranger up for about two seconds, the stranger
  walks through as today, and that wait doesn't count against their patience (review).
- Everyone's width stays as it is today, whatever their body, so no doorway or path that works now stops working.

### 3. Looks, for players and strangers

All new choices go in the character creator too, under its Body and Clothes pages, with pixel text and pictures like today.
As today, **nothing is locked to Male or Female.** The one existing exception stays: strangers who are Female aren't given a
beard by chance, though a player can choose one.

**The owner trimmed this list** after the review found the drawing work much bigger than it first looked: every top and
bottom must fit every body, and new head shapes would mean refitting every hairstyle, hat and beard.

**In this project:**
- **Bodies:** today's build, plus a **larger build**, for both Male and Female. **Height:** shorter, middle or taller,
  about five percent either way. Players pick one; strangers get one at random (fix check).
- **Faces:** a few different **eyes, noses and mouths**, drawn a pixel at a time the way faces already are, so they show from
  far away. The head shape stays as it is.
- **Glasses:** none, plain or sunnies.
- **Hair:** more styles, including **white, thinning and short curly**, and a white hair colour.
- **Tops:** **cardigan, button shirt, polo, long-sleeve work shirt and hi-vis polo,** alongside today's six. Hi-vis gets
  reflective tape that catches the headlights at dusk (review). **A player's hi-vis is in their own colour,** as today. **A
  stranger's hi-vis is two-tone,** fluoro on top and navy below, so it reads as real hi-vis but can never be mistaken for a
  player's shirt (fix check).
- **Hats:** **wide-brim hat,** alongside today's five.

**Later** (owner's trim): the slim build, the dress and skirt (legs poke through when walking and sitting), the walking stick
(it needs a free hand, and carrying takes both), eyebrows (too small to see), and lines for an older face (they read as
frowns). Without lines, an older person reads by white or thinning hair, glasses, a stoop or a slower walk.

The final lists are settled when the build is planned. **A larger player checks the larger build** before it ships (review).

### 4. Kinds of people

Every stranger belongs to one kind. **The kind gives them one or two signature pieces, their range of walks and their
habits; everything else comes from the shared wardrobe at random** (review: full uniforms read as costumes). **Builds,
ages, Male and Female are spread across every kind** (review), so there are women truckers and older farmers.

| Kind | Comes in | Signature pieces, for example | Walks | Habits |
|---|---|---|---|---|
| **Local** | Car | Cardigan or button shirt | Easy, unhurried | Sits a little longer, pauses to look |
| **Farmer** | Car, ute | Long-sleeve work shirt, wide-brim hat | Steady | Glances at the garden beds |
| **Tradie** | Car, ute | Hi-vis top or polo, work boots | Brisk | In and out. Never pauses on the way in |
| **Trucker** | Semi | Flannel or singlet, cap | Middling, a little stiff at first | Always stretches after the drive |
| **Traveller** | Car, caravan | Sunnies, bucket hat | Easy, middling | Stretches often, looks around most |

- **Age is a trait any kind can have** (review). Older people turn up most among locals and travellers (grey nomads), and
  some among farmers.
- **The vehicle comes first, exactly as today, and the kind is picked within what it allows** (fix check). A semi brings a
  trucker, a ute a farmer or tradie, a caravan a traveller, and a car any of local, farmer, tradie or traveller, mostly
  locals and travellers. Hungry customers still all come by car, as today, so the mix of vehicles, parking and demand is
  unchanged, and tradies and farmers still eat at your counter.
- **Every PC works out the kind from the vehicle and the person's number,** both of which it already has. **Anyone the game
  remembers keeps their kind in the save,** so their face is right in a chat, on the phone and in the Business app. In an old
  save, a remembered person's kind is worked out once from their saved vehicle.
- **Townsfolk** get their own range of numbers, and the town says which kinds walk its street (review).
- **Strangers wear softer shades than the eight player colours** (review), so a friend in yellow never gets lost among
  strangers in yellow. Players keep the bright colours to themselves.
- The exact numbers for each kind are the builder's, within the ranges above, tuned by watching a crowd.

### 5. People you've met stay the same (review)

- **Regulars, phone contacts, staff and applicants keep their face, clothes and name.** Once the game remembers someone,
  their look is kept with them in the save. In an old save, everyone already remembered is dressed once by today's rules and
  then kept, so nobody changes after the update.
- **A hired stranger stays the same person,** with the kind and look they arrived with.
- **Names never change:** a stranger's name comes from their gender, so gender stays the first thing picked from their
  number, and a test pins a few names.
- **Hand-written looks** (the ambulance crew, the practice cast, and later the town's shopkeepers) fill any new choice with
  today's look, so they look as before.

## Ten friends, one world

- **Looks, walks and kinds cost nothing to send.** Every PC works out a stranger's kind, clothes and walk from their number,
  as it already does for their clothes today. Everyone in a game is on the same version, which the host already checks.
- **Speeds, pauses, the stretch and stepping around** change where strangers actually are, so the host decides them, and
  other PCs see them in the positions already sent. Every PC works out whether and how long someone stretches from their
  number, the same way, so it can show the stretch while the host holds them still (review).
- **Glances** are only for looking at, so each PC works them out itself. Two friends may see a stranger glance at different
  moments, and that's fine.
- **Players' new choices** travel with their look as today. Anything a PC can't read becomes the first choice, so nothing
  breaks.
- **Joining midway:** strangers already on the lot are dressed from their numbers, so a joiner sees the same people.
- **Old characters look exactly as before** (review). The first choice in every list is today's look, and a character made
  before this update gets that, not a random pick.
- **Getting the new looks into an existing world** (review): there's no mirror yet, and a world keeps your look from last
  time. So the first time you rejoin after the update, any new choice your stored look never had is taken from the look you
  bring.
- **Going back to an older build** loses new looks for good. It's rare; the changelog says so.
- **The town:** stepping around only compares people in the same place.

## Cost on the weakest PC

**The crowd stays the size the game plan says:** about a dozen on screen, around twenty on a Big Night. This project makes
each person richer, not the crowd bigger. Tallowwood starts at about eight townsfolk.

The cost reviewer measured today's people on the owner's PC and found two problems that this project must fix, because
more looks would make both worse:

- **Every stranger's body parts are made fresh, with their colours baked in, and never thrown away.** That's about 120 KB
  each, roughly 150 MB over a busy four-hour night, and 7 to 15 milliseconds to make on a weak PC: a stutter each time a car
  pulls in, and up to half a second when a friend joins mid-rush. **Fix:** keep shapes and colours apart, so a crowd shares
  a few hundred body shapes and each person brings only their colours. Make at most one new person a frame. Let go of parts
  nobody is wearing.
- **Everyone is posed every frame, even off screen.** **Fix:** don't pose people off screen, or in the other place, and
  work out each face's lookup once rather than every frame (about 7% of the posing time). Posing 40 people takes about
  2.4 ms on the owner's PC, so perhaps 7 ms on a weak one, all of it on screen at the rush. If the pass mark below isn't met,
  people far from the camera are posed every other frame (fix check).

Stepping around is cheap: checking 40 walkers against each other took 0.1 ms. Finding a new way round is not: today's
route-finding took 3 to 15 ms for one route. **So stepping around only nudges, slows or waits, and a real new route is
found for at most one person a frame.**

**Pass marks**, measured on the weakest PC before this counts as done:

| Check | Pass |
|---|---|
| 20 strangers, 6 players | The slowest 1 in 100 frames under 16.7 ms |
| 40 customers, 10 players | The slowest 1 in 100 frames under 33 ms, none over 50 ms |
| A car pulls in | That frame no more than 4 ms longer than the one before |
| A friend joins mid-rush | Any pause while the crowd is made is hidden behind the loading screen, and the host doesn't slow |
| Posing 40 people | Under 3 ms a frame |
| Host: stepping around and new routes | Under 1 ms on average, no frame over 4 ms |
| Memory over a long night | Grows less than 10 MB in the second hour |
| Drawing | No more than today's 25 draw calls a person |

## Built in three steps

Each step is playable and gets seen working in the game.

1. **Moving:** each person's own walk, glancing, easing off, the stretch, pauses, stepping around each other, and the
   patience, queue and parking rules that keep it from costing sales.
2. **Kinds of people, in today's clothes:** the five kinds, kind picking vehicle, people you've met staying the same, softer
   stranger shades, and the shapes-and-colours fix (review: the town is waiting on the kinds, so they come before the new
   drawing).
3. **New looks:** the larger build, height, eyes, noses and mouths, glasses, hair and the new tops and hat, in the
   character creator too.

## Left to the builder

- How each person's walk numbers come from their number, within their kind's ranges.
- How stepping around works, within the rules above.
- How the stretch is held and shown, within "Ten friends, one world".
- How looks are stored for remembered people and players, as long as old saves and old characters load as before.
- How shapes and colours are kept apart.
- Chat lines that mention a vehicle or a job only go to the kinds they fit (review: farmers and tradies both drive utes).
- The final drawing of each build, face, hairstyle and piece of clothing.

## Games close to this (review)

| Game | Similar | Ours is different because |
|---|---|---|
| **The Sims 4** | A creator with body types, glasses and older looks, and a walk style you pick | No walk picker: your walk follows your body. A creator for a crew of truck-stop workers, not a life |
| **Two Point Hospital, Two Point Campus** | Personality shown through how people move | Theirs is slapstick. Ours is quiet and everyday |
| **Planet Coaster, RollerCoaster Tycoon** | Crowds of varied guests | Their guests have needs you manage. Ours only look and move differently |
| **Jurassic World Evolution 2** | Guest types, the nearest thing to our kinds | Their types drive demand. Ours don't change what anyone buys |
| **Gas Station Simulator, Motel Simulator** | Many customer types, truckers as a group | Ours are read by walk, outline and habit, and drivers stretch after the drive |

No other game the reviewer found has drivers stretching after a long drive. It's the thing to protect. The reviewer read
store pages and dev diaries and played none of these games.

## Ideas held back

- **Kids, families and couples** (next round). When kids come, dads walk with them too (review).
- **A mirror** to change your character in a world you've played.
- **The slim build, dress and skirt, walking stick, eyebrows and older-face lines.**
- **A walk your own character can pick.**
- **Dressing the ambulance crew and the practice cast** from the new wardrobe.
- **Umbrellas and hats pulled down in the rain.**
- **More kinds** as the game grows: the Tallowwood shopkeepers, beachgoers, log-truck drivers.
- **A traveller who looks like they've driven all day** (review): a crumpled shirt, one arm sunburnt from the window.

## Calls I made that the owner should check

- **Kids and couples come together in the next round,** so one person still gets out of each vehicle for now.
- **The dawdling never costs a sale:** patience only counts today's walking time, the queue goes by who arrives first, no
  pausing while a car waits for a bay, and sitting time stays the same on average.
- **Strangers give way to players and staff.** A player who walks straight into a stranger still passes through, and
  anyone held up by a still player, or staff held up by a boxed-in stranger, passes through after about two seconds.
- **Players still pass through each other,** as today.
- **Players' walk follows their body,** with no walk picker and no change of speed.
- **Staff walk at today's speed** and keep the look and kind they arrived with.
- **The kinds:** local, farmer, tradie, trucker, traveller, each with one or two signature pieces, and age, build and gender
  spread across all of them.
- **The vehicle still comes first and limits the kind,** so hungry customers still all come by car and nothing about
  parking or demand changes.
- **Strangers wear softer shades** than the players' eight colours, and **their hi-vis is two-tone.**
- **Height** is three steps: players pick, strangers get one at random.
- **The build order:** moving first, then the kinds in today's clothes, then the new looks.
