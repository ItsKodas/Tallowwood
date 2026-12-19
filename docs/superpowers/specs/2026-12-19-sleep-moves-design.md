# Sleep moves: lying down, getting into bed, getting up

The owner, 19 December 2026: "the going-to-sleep animations on the floor and the bed are still very low quality and poor.
It also doesn't take into account if there is a wall next to the bed: the character doesn't get in from the correct side
sometimes." The owner saw the try filmed against today's moves and approved the look the same day ("Yes, build it").

## Why

Friends watch each other go to sleep every night. A stiff plank tipping over, and walking through a wall into bed, break
the cosy dusk feel the game is built on.

## Goals

- On the ground: crouch, sit back on the hands, lie flat on the back with a hand under the head and one knee up. About
  1.6 s down and 1.3 s up, the same backwards, then the stretch there is now. They lie across the screen as now, turning
  to it smoothly (head to whichever side they were nearer facing), and keep that way while getting up: no spin on waking.
- Into a bed or swag: walk round to a free side, back onto the edge and sit, swing the legs up while turning, lie back
  with hands on the covers. About 1.3 s once sitting; out is the same backwards, about 1.1 s.
- The side: the nearer long side that's free, else the other, else over the foot. Free means nothing solid where they'd
  stand, and no wall between there and the bed. Every turn of the bed, walls on either or both sides, and corners.
- Never walk through a wall on the way: the walk round goes by Route.
- Co-op: nothing new on the network. Everyone works the moves out from `asleep` and `bed`. Someone already asleep when a
  friend joins is seen lying down at once, and later gets out of a free side properly.

## Non-goals

- No new sleeping places, blankets or sounds. Knocked flat by a car keeps today's quick fall.
- No change to when anyone may sleep, or to night waiting for whoever's getting into bed.

## Approaches

1. **Keyed poses through the body's own bending (picked).** A few still poses, like a swing in Moves, that Person goes
   between, with the arms and legs bending by themselves as they do for walking and swinging. Fits the 3D pixel look,
   works for every body shape, costs nothing over the network.
2. Turning the whole body as one piece with better timing: cheap, but it's what reads as a plank now.
3. Drawn frames: a different art pipeline from everything else on screen.

## The calls made (the owner may change them)

- The ground pose is on the back with a hand under the head (not curled on a side).
- I can't walk until I'm up off the ground (1.3 s, was under 0.5 s).
- A bed walled in on both long sides is got into over the foot.

## Left to the builder

The exact numbers of each pose, and where the hips go in a bed so the head is on the pillow above the covers.

## Later (from the reviews, 19 Dec)

- A row of beds side by side (a bunkroom) means everyone but the end ones gets in over the foot. Fine for one-person
  beds; a double bed for two would need its own rule.
- Each new outfit, hairstyle, worn backpack or body shape should be seen lying down and in bed once before a release.
- Each PC lays a ground sleeper across its own screen, so friends with the camera turned differently see them lying
  different ways. That's on purpose: it reads best on each screen.
