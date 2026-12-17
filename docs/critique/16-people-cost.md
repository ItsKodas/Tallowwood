# Livelier people: cost on the weakest PC

*Review 16, 17 December 2026. Viewpoint: a modest older laptop with integrated graphics, with a crowd. Reviewing
[the livelier people design](../superpowers/specs/2026-12-17-livelier-people-design.md) against the code on `main`.*

Measured on the owner's PC (Ryzen 7 9800X3D, a top desktop) with a copy of `main`. A weak laptop is roughly **three
times slower** at script work, so "weak" figures are those times three.

## How a person is drawn today

- **Each person is 12 to 14 separate parts.** Measured: **25 draw calls per person** with shadow (40 people = 1,000).
- **Every frame, each person's pose is worked out in script:** about **60 microseconds each** here. That's 2.3 ms for 40
  people (about **7 ms on a weak laptop**, 40% of a smooth frame) and 6 ms for 100 (about 19 ms weak: already too slow).
- **People off screen are posed too.** `Highway.step` calls `stand_at` and only then checks whether they can be seen.
- **The little face isn't rebuilt each frame,** but its lookup name is spelled out every frame (7% of the pose cost).
  Work it out once when they're dressed.

Per-person walks, glances and the stretch cost almost nothing more. **Glasses and the walking stick must not be extra
parts** (two more draw calls each): draw glasses into the head.

## The kept body parts

- **A new stranger needs about 10 new parts, about 5,300 corners, and 2.4 ms to make here** (up to 5 ms; about 7 to 15 ms
  weak). They're made the moment the stranger appears, all in one frame.
- **Almost nobody shares parts today.** Colours are baked into each part, so there are ~94,000 possible heads and ~17,000
  chests. With the design's builds, face shapes, brows, glasses, older faces, hair and clothes, heads run into the millions
  and chests ~57,000. Kinds narrow the wardrobe, but colours still make each stranger unique.
- **So a hitch when a car pulls in is likely on a weak PC.** A friend joining mid-rush gets 20 to 40 strangers at once:
  **a freeze of a quarter to half a second.**
- **The kept parts are never forgotten** until the game quits: about **120 KB per new stranger**, roughly 35 MB per busy
  hour, ~150 MB over a four-hour night, more with richer looks. Integrated graphics take that from the laptop's memory.

**Fixes, best first:**

1. **Colour by slot, not baked in.** Make each part as a shape marked "shirt / trim / skin / pants" and colour it per
   person when drawn. Then there are only ~400 chest shapes in all, made while loading. Arrivals cost nearly nothing and
   memory stops growing. *Builder: slot and shade in vertex colour, palette as per-person material parameters.*
2. If that's too big: **dress at most one person per frame** (budget 3 ms), and **forget parts nobody is wearing** every
   minute or so. *Builder: drop `Blocks.kept` people entries whose reference count is 1.*
3. **Height by scaling the person,** never as another part to keep.

## Stepping around each other (on the host)

- **Checking who's near whom is cheap:** 0.1 ms for 40 walkers, 0.65 ms for 100 (about 0.3 and 2 ms weak). At 100, sort
  people into grid squares first.
- **The real danger is "back off and go round".** If the builder reuses today's route finder (`Plot.way`), it searches
  every direction: **2.8 ms for a 10-cell trip, 15 ms corner to corner** here, three times that weak. Five people at the
  counter re-routing in one frame = **a host freeze of 40 to 150 ms**, and every friend's world stutters with it.
  **Fix:** stepping around only nudges, slows or waits, and never calls the route finder. Any real re-route is queued, one
  per frame. Give `Plot.way` a sense of direction (A*), or keep one shared "way to here" map per counter, bay and seat.
- Drivers, staff and the rescue crew walk in three separate loops; they must share one "who's where" list.

## The town makes this worse unless...

- **Don't pose the place you're not in,** nor anyone off screen. Today the whole stop crowd would be posed for nobody.
- **Townsfolk add to the kept parts,** doubling memory growth, unless colours go by slot or they keep fixed looks.
- **Route cost grows with map size:** a town bigger than the stop's 44 by 34 makes every search dearer.

## Worth protecting

Looks and walks from each stranger's number (nothing to send), host-only movement, the crowd cap, and the design's rule
that making a person fits in a frame. Make that rule a measured pass mark.

## What to measure, and the pass marks

A crowd test on the weakest PC: the stop, playing as host, staff on, cars arriving, 20, 40 and 100 strangers, two hours.
Record worst frames, posing time, the host's stepping and route time, arrival and join frames, draw calls and memory.

| Check | Pass |
|---|---|
| Big Night: 20 strangers, 6 players | Worst 1% of frames under 16.7 ms (60 a second) |
| Stress: 40 customers, 10 players | Worst 1% under 33 ms, no frame over 50 ms |
| A car pulls in | That frame no more than 4 ms longer than the one before |
| Friend joins mid-rush | Joiner's freeze hidden behind the loading screen; host unaffected |
| Posing 40 people | Under 3 ms a frame |
| Host stepping around plus routes, 40 walkers | Under 1 ms on average, no frame over 4 ms |
| Graphics memory over two hours | Grows less than 10 MB in the second hour |
| Draw calls | No more per person than today's 25 |
| 100 customers | Note where it breaks; not pass or fail |

If it still misses: pose distant people every other frame, or drop shadows from arm and boot pieces. Both change the
look, so they're the owner's call.
