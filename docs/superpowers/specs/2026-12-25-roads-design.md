# Roads: gravel, then asphalt

*The owner said to start it on 25 December 2026. Two critics have read it, and this is the version after their changes. All three steps were
built that day, and what building it changed is at the end.*

It changes how [car parks](2026-12-17-car-parks-design.md) look and what they're called. How cars find their way through them stays the same.

## What the owner asked for

25 December 2026:

> can we also make it so that the driveways are just called roads.
> We could start with a lower tier of driveway thats a gravel driveway (it should all visually blend into the main road)
> Then have asphalt as the next one up, this should connect up with the main road perfectly with texture and everything, even draw the
> correct giveway/stop lines etc

## Why driveways don't blend in now

The highway and the gravel beside it are painted into the ground, in speckled dots with ragged edges. Driveways are flat slabs of one brown laid on top.
So roads will be **painted into the ground too, from the highway's own gravel and tar.** Where they meet there's then nothing to join.

## Two kinds

| | **Gravel road** | **Asphalt road** |
|---|---|---|
| When | As driveway now | With the Trucks step in today's chapter 3, beside long bays |
| Takes, a tile | 1 gravel, as now | 1 asphalt, laid over a gravel road |
| Looks | The roadside's gravel, packed a shade darker, with two wheel tracks down each lane. Ragged where it meets grass | The highway's tar, with a clean edge and a thin rim of gravel beside the grass |
| Lines | White, but worn and patchy | White and sharp, the same as the highway's |
| At the highway | The wheel tracks run right across the roadside to the tar | Rounded corners, give way or stop line |

- **The lines and arrows stay on gravel,** as the owner asked for them on 17 December. Lanes cars can't use stay greyed, and spaces nobody will park in stay dashed.
- The darker tone and wheel tracks tell a road from a gravel path, and from the roadside itself. You can see at a glance whether a road really reaches the highway.
- **Asphalt is an upgrade and never needed.** It looks better and does nothing else. Gravel can stay for good, and you can mix the two.
- Laying asphalt over gravel keeps everything on it. Taking it up leaves the gravel road.
- Asphalt comes by the drum from the phone, like stone and gravel. A drum does 20 tiles, for about $90. A car park for eight cars takes 7 to 9 drums, $630 to $810.
- Driveways people have already become gravel roads, with nothing moved or paid.

## Where asphalt meets the highway

- The corners are rounded, so tar flows into tar with no seam.
- **The highway's edge line breaks into dashes** across the opening.
- **Give way:** a broken white line across the side cars leave by. That's the left as you drive out, as we keep left here.
- **Stop:** a solid line instead. Click the opening to choose. With Stop every car pulls up fully first, and with Give way it only waits if something's coming, so
  the line is always what cars really do.
- Cars wait just behind the line, not on it.
- A small give way or stop sign stands on the left. It comes with the line.

Inside a car park no give way lines are drawn, because cars there book their way through and don't follow them.

## Names

- "Driveway" is **"Gravel road"** and **"Asphalt road"** in the build menu, and "road" everywhere else.
- "The road" out the front becomes **"the highway"** wherever the two could be mixed up, the Parking app too: "Roads can be up to 8 wide where they meet the highway",
  "Leave 4 tiles between roads at the highway", "Take up the road first".
- The road sign keeps its name.

## In the chapters

The research plan has asphalt in The Garage, sixth. Suggested: move it to **The Stall's Trucks step,** which is already in the game, so it can be used as soon as it's built. Its speed hump stays behind in The Garage, with the car wash.

## How it differs from other games

Road tiers are in every city builder, such as Cities: Skylines. Ours copies the real thing: the markings on the same highway you already look at.

## For whoever builds it

- Paint it in `view/ground.gdshader`, reusing `GRAVEL`, `TAR` and `LINES`. **The picture it reads can't be made as `paths` is:** that starts at the land's front row and stretches it down to the
  highway. Roads need the two roadside rows and the gap to the tar, so size it from `LaneMap.GRID`. It has to say which way a lane runs as well as what it's made of, for the wheel tracks.
- Fill it from the preview's map while placing, so the ghost still shows. `CarParkLook`'s slab goes, and asphalt's lines are painted in the shader so they match the highway's.
- The highway's edge line in the shader needs the openings, so it can break there. Take them from `LaneMap`.
- `asphalt_road` is a new build. The id `driveway` stays, so saves don't change. Add one `Parking.is_road(what)` and use it everywhere, and look for the bare word too, as in `Things` twice. `Homestead.place_these`
  only takes driveway now.
- Laying one over the other swaps it where it is, keeping its id.
- Waiting cars stopped 0.2 tiles short of the highway, which would be on the line. `CarParkRoute.HOLDS_BACK` is 0.6 now, on gravel too.
- Stop is kept for each column of an opening, and an opening with any is a Stop. Then making it wider on one side doesn't lose it. It's saved, sent and checked on loading.
- Take every size from `Plot`, as the land design makes the plot bigger.
- **Line sizes:** a give way line is 0.3 m wide, in 0.6 m dashes with 0.6 m gaps, and a stop line is solid and 0.3 m wide. That's from Austroads' report on
  matching up pavement markings (AP-R578-18) and New South Wales' delineation guide. Queensland's own part 2 only lists where it differs from the
  Australian standard, and gives no sizes for these. How long the edge line's dashes are across an opening is by eye: no source for it was found.
- **First thing to look at:** a gravel opening and an asphalt one, side by side, with a gravel path next to them, by day and at night, from all eight camera angles.

## Build order

1. **Roads and gravel:** the names, and gravel painted into the ground. Makes today's car parks look better straight away.
2. **Asphalt,** its lines, and the join with the highway.
3. **Stop lines** and the signs.

## Calls made here, for the owner to change

- Worn lines on gravel, sharp ones on asphalt.
- $90 a drum, and that it goes over gravel.
- Give way unless you choose Stop.
- Asphalt with the Trucks step.

## What the critic changed

- Gravel was going to have no lines, which undid what the owner asked for before and hid broken spaces.
- A gravel road would have looked just like a path, and like it reached the highway when it didn't.
- Asphalt had no chapter to open in yet. It was also far too cheap, and made cars quicker, which nobody asked for.

## What building it changed

- **Asphalt only goes over a gravel road that's finished,** so it can't be planned over gravel that's only planned. Gravel can't be laid over asphalt: take the asphalt up.
- Moving an asphalt tile takes its gravel with it.
- An opening only gets its lines, sign and rounded corners when its whole front row is asphalt and cars can use it. Until then it gives way as gravel does, with no line.
- The sign stands at the land's side of the roadside, a couple of tiles back from the line, as cars stop on the rest of the roadside. Both its faces are painted, or
  you'd mostly see its grey back.
- With Stop, a car stands still at the line for 0.7 seconds before it looks for a gap.
- You have to be standing near the opening to click it, with nobody and nothing in front of the pointer.
- A Stop is remembered while its road is up, so laying the road again brings it back.
- Long bays, and the old parking bays, are still drawn the old flat way.
- Asphalt is an ordinary item, and a tile takes one of it. The phone's drum is only one way to get it, so a recipe from the mine's rock can be added later
  without changing roads.
