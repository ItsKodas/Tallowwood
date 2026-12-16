# Walk to bed on Z: short design

Approved by the owner on 16 December 2026.

## Why

Pressing Z to sleep lies you down where you stand, even with a bed a few steps away. The owner wants their character to walk
to a nearby bed and get into it instead.

## Approaches

- **Chosen: my own PC walks me there.** It finds a way with `Plot.way` (as arrivals walking in do), walks me along it, then
  asks the host for the bed with `lie_down`, exactly as F does. Nothing new is sent or saved.
- Host walks me there, like staff: more to sync and laggy for the one walking. Not chosen.
- Straight line to the bed: gets stuck on walls. Not chosen.

## Behaviour

- **Nearby:** the closest finished bed or swag that's free and that I can walk to in about 15 m. None: sleep where I stand,
  as before. A proper bed nearby comes before a swag, even if the swag is closer (owner, 16 December 2026).
- **Asking first:** Z still asks; the panel says "Sleep in that bed?" and the bed gets the ring. Z again means yes.
- **Taken on the way:** go on to the next free bed nearby. None: stop, say someone's in that bed, stay awake.
- **No way to it** (walled in, fenced off): it doesn't count.
- **Stopping:** a move key, Esc or Z stops the walk and I stay awake. So does opening the build menu, phone or map. Turning or
  zooming the camera doesn't.
- **Sitting:** get up, then walk.
- **Knocked down or passing out:** the walk stops; those carry on as now.
- **Two heading for one bed:** first there gets it; the other goes on to the next free one.
- **Others see** me walk over and climb in as they already do. The night counts me asleep only once I'm in. The line above
  the hotbar says "Going to bed", with Esc to stop.
- **4 to 10 players, joining midway, old saves:** nothing new is sent between PCs or saved, so they're unaffected.

## Left to the builder

Exact walking distance measure (along the found way), how the walk is drawn, and the words' fit in pixel text at 1090x617.
