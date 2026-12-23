# A mine with no edge

The owner, 23 Dec 2026, on hitting the hard rock along the hill's side: "There should not be an edge, it should just keep
procedurely generating out for very very far". This changes [Dig your own mine](2026-12-22-dig-your-own-mine-design.md): the
hill is no longer 88 by 50 tiles.

## What players get

- Left, right and back, the rock goes on. It's made as somebody digs towards it: ordinary rock, winding bands of crumbly rock,
  old shafts, worked-out rooms and pockets, all as common as they are near the way in.
- The front of the hill stays too hard to dig, all the way along, and so does the rock round the mouth, so nobody digs out into
  daylight. The message there says that's what it is.
- An old save's mine starts afresh as the new endless one. The owner said on 23 December: "You may wipe any cave data on old saves
  to regenerate". The lease, the slabs and any ore owed stay, and lanterns people had hung are on piles at the stop.
- "Very very far" is 4,096 tiles each way. At a tile every two seconds that's over two hours' digging without a stop, and the cab
  home is much too far off long before. Hard rock stands there, so nothing breaks if someone's sent there from the console.

## How it's made

- **Blocks of 64 by 64 tiles**, made by the host from the save's number and the block's place, each on its own: a block comes out
  the same whichever order they're made in. Bands run smoothly from one block into the next. Hollows keep inside their own block,
  clear of its edges, so none is ever cut in half.
- The 88 by 50 tiles that were the whole hill are made just as they are today, minus the hard left, right and back edges, so a
  new game's first tunnels feel the same.
- **A block's made before anyone can see or dig into it,** when someone or some dug floor gets near, and it's then sent to everyone
  and saved. Someone joining gets the ones round the way in with their welcome, and the rest in batches after it. As before, no later version of the game changes a hill once it's made, and only the host makes any.
- A save holds only the blocks that have been made, squeezed. An old save's hill isn't kept.
- Places in the hill are cells, which can be below 0, not a count from its corner.
- On the host's map the mine moves to somewhere with 4,096 tiles clear all round, so nobody deep in it is ever in reach of town
  or the stop. Anyone saved in the mine comes back at the stop, as before.

## How it's drawn

- Only what's near me is made into shapes and kept, and it's let go of once it's well behind. The pictures the shaders read cover
  the ground round me and move along with me, instead of the whole hill. Walking or digging never stutters, however big the
  hill's got, and the light, the cut-down walls and the mouse work the same everywhere.
- Lanterns: only the nearest are drawn and lit, so the 150 limit on how many can hang goes up to 1,000.

## Later steps

Step 2's seams were "about 30 at once" in one hill. With no edge they go by how much rock there is near what's been dug, so a
long tunnel always finds some. The numbers get worked out with that step.
