# String lights you hang yourself: design

Approved by the owner on 17 December 2026 (in chat, "Approve, build it"). Reviewed by a builder check and three critics (scope and balance, multiplayer and old
saves, fun and originality) on 17 December 2026; their fixes are in.

## Why

The owner, word for word: "Lets overhaul the string lights, instead of them being this 2 post with light inbetween.
Instead we should be able to just place down wooden posts, then be able to attach the string lights between them, that
way can make some really lovely designs of hanging lights and stuff, also each bulb on the string should emit its own
light or something, seeing 1 big circle in the middle is bad"

Their screenshot shows one sagging string between two posts at night in the rain, with a single round pool of orange
light in the middle.

What success looks like: friends build zig-zags, fans and canopies of lights over a seating area or off the front of a
shop. At night you can see **each bulb's own little patch of light**, not one blob.

## Today

- `string_lights` in `rules/things.gd` is one 3x1 build costing 2 wood and 4 grass, with 2 hits. `foot` is tiny
  (0.02), so only the posts matter and nothing is in the way.
- `view/build_look.gd` draws two 2.0-tall posts 2.76 apart, a wire that sags by 0.22 and 6 coloured bulbs
  (`Paint.FLOWERS` mixed half with `Paint.LAMP`).
- Night light (`view/lamp_list.gd`, `view/night.gdshaderinc`): every lit light is `{at, reach, color}`. The 48 nearest
  are packed into a 48x2 texture, and every shader loops over them, drawing each as a stepped, dithered pool with 3
  rings. `Builds.lights()` gives a string light 3 pools of reach 2.6 at 1.7 high, which merge into the one oval blob in
  the screenshot. Each light also gets a halo (`Sparks.glow`).
- `rules/rest.gd` counts `string_lights` near a seat (worth 0.1 by day and 0.6 at night, and only the first of a kind
  counts in full). `rules/talk_lines.gd` has lines for when there are string lights about.
- Builds are `{what, cell, turn, left, by}`, plus `at` and `angle` for things placed freely (any kind with a `foot`;
  Shift switches between lined up and free). Walls are `state.walls {edge: piece}`, with edges named as in
  `rules/edges.gd`. The host checks every request (`sim/homestead.gd`), and changes go out to every PC with
  `change()`.

## What the owner decided (17 December 2026, in chat)

- **Strings hang from posts and from buildings.** Walls, doors and windows are all hooks, but not trees.
- **Click a hook, click the next, and keep going.** Each new string starts from the hook you last clicked, so you can
  zig-zag across in a few clicks. Right-click (or Esc) stops.
- **A string is at most 8 tiles long, and one hook holds at most 4 strings.**
- **Two kinds:**
  - **String lights** look like today's: mixed soft-coloured bulbs, casting a warm light.
  - **Christmas lights** are new: red, green, blue and yellow bulbs, each casting a patch of its own colour, and
    gently fading on and off in turn (a slow twinkle).
- **Cost:** a post is 1 wood. String lights are 2 grass. Christmas lights are 2 grass and 1 glass. A string costs the
  same however long it is.

## Goals

- A wooden post you can place like a lantern, lined up or freely.
- Strings between any two hooks, up to 8 tiles apart, with up to 4 strings on one hook, so fans and webs are possible.
- Each bulb lights its own small patch at night, and the cost on screen depends on how many strings are near, not how
  many bulbs.
- Old saves keep loading. Each old string light becomes two posts with a string between them, in the same spot.
- It works for 4 to 10 players and for anyone joining midway.

## Non-goals

- No power, wires or switches: lights come on from dusk, like lanterns and the old string lights.
- No hanging from trees, other builds (lanterns, fences, signs) or roofs worked out from floors, apart from walls.
- Strings can't be planned on the map for someone else to hang. Posts can, like any build.
- No colour picker beyond the two kinds.

## Anti-goals

- One big pool per string, which is what's being replaced.
- Lights that slow the game on a busy night with ten players' worth of decorations.
- Strings that look like a cheat for making a seat good: they count once, like any other light.

## Approaches

1. **Each string is one light shaped like a line (chosen).** The shaders get a second small list of the nearest
   strings: where each end hook is, how much it sags, how many bulbs it has and which kind it is. For each spot, a
   shader finds where along the string the spot is nearest, then adds the pools of the two or three bulbs either side.
   The cost is one entry per string however many bulbs it has. Twinkling is worked out in the shader from the bulb's
   number and the time, so nothing has to be sent each frame. Each bulb is still a point of its own, so a wall or a
   person right beside the string catches the bulbs nearest it.
2. **Painting all the bulbs' light onto a map of the ground.** The cost stays the same however many lights there are,
   but walls and people would be lit as if they were the ground. The map would need redrawing every frame to twinkle,
   and the rings would come out soft unless the map was very fine.
3. **Every bulb as its own lantern-style light in today's list.** The simplest, but four 8-tile strings would use up
   all 48 slots. Raising the limit slows down every pixel of every shader.


## Design

### Posts

- `light_post`: "Wooden post", in Comforts. Costs 1 wood and takes 1 hit. It can be placed lined up or freely: it has a
  `foot` of 0.12, a little smaller than the lantern's.
- 1.9 tall, the same height as a wall, so it fits under a roof. Its hook is at 1.85, a small iron eye on top.
- Solid like a lantern post, so it's something you walk round.
- A bare post counts as nothing near a seat. It isn't a light.
- **Moving a post that has strings:** the strings go with it. If any of them would break a rule in the new spot (too
  long, a wall in the way, over parking), the move is refused with that reason.

### Hooks

- A hook is where a string's end hangs. It's stored as a plain value: a post's id (an int), or a wall's edge (a
  `Vector2i`, named as in `rules/edges.gd`).
- **Post hook:** at the top of the post.
- **Wall hook:** in the middle of a finished wall, door or window, at 1.85, on the side facing the string's other end.
  A wall that isn't finished yet isn't a hook.
- A hook holds at most 4 strings.

### Strings

- Strings are kept in a new shared map, `state.strings {id: {what, from, to, by}}`, numbered from `next_id` like
  builds. They are not builds, so nothing that works out tiles, clashes, paths or what's in the way ever sees them. A
  string is in nobody's way.
- Two kinds, both in Comforts in the build menu:
  - `string_lights`, 2 grass;
  - `christmas_lights`, 2 grass and 1 glass.
  
  Each has `"is_string": true`. `_place` and plans refuse any kind that is a string, so nobody can put one down as an
  ordinary build.
- **Sag:** worked out from the length, about 0.05 for each tile, at most 0.4. The lowest point always stays at least
  1.45 high, which is above everyone's head. A short string barely sags.
- **Bulbs:** one every half tile along the string, at least 3. Each string's look is one mesh, made when it's hung and
  made again when one of its posts moves.

### Hanging

- Pick String lights or Christmas lights from the build menu.
- Click a hook. A string then follows the pointer from that hook. Once the pointer is near another hook, it snaps to it.
  - Hooks within reach show a small ring.
  - The hook it would snap to shows a bright ring, with dots for how many of its 4 places are used.
  - The hook nearest the pointer on screen wins.
- The string shows pale when it can go there. When it can't, it shows red with a short reason in pixel letters, for
  example "Too long. 8 tiles at most", "That post is full", "There's a wall in the way", "Not over parking" or "You
  need 2 grass".
- **Click** a second hook to hang the string. The next string starts from that hook, so a zig-zag is one click per
  string.
- **Ctrl and click** hangs the string but keeps the same starting hook. That's for fans: click the middle post once,
  then Ctrl and click each post round it.
- Right-click or Esc stops hanging.
- Hanging is its own mode beside placing in `view/hands.gd`. It follows however placing works once the build-mode
  changes on B are merged.

### The host checks (`hang`: `{what, from, to, ctrl}`)

- `what` is a string kind.
- Both hooks are well formed and real:
  - a post hook is an int, the id of a finished `light_post`;
  - a wall hook is a `Vector2i` that `Edges.is_edge`, with a finished piece in `walls` there.
  
  The host stores the values it checked, never what was sent.
- The two hooks are different, and no string already joins them, in either order.
- They're at most 8 tiles apart, measured flat.
- Each hook has fewer than 4 strings.
- The string doesn't cross a wall other than the ones it hangs from, checked flat along the line between the hooks.
- It doesn't pass over a parking bay, because vehicles drive under there.
- The person is within building reach of the second hook.
- They can pay.

The host answers one request at a time. If two people race for a hook's last place, whoever it hears from first gets it.

### Taking down

- **A string on its own:** with the hammer out, point at a string. The whole string lights up before you click.
  - A post wins over a string when the pointer is on both, unless the pointer is over the string's middle third.
  - Reach is measured to the nearest point of the string.
  - You get back what it cost.
- **A post:** its strings come down first, then the post. The person taking it down gets back what everything cost. If
  it doesn't all fit, nothing comes down ("No room"), as with storage today.
- **A wall, door or window:** its strings come down with it, and their cost joins what's given back. This follows the
  wall's own rule in `Carpentry.take_down`, so someone shut in with full pockets still gets out, and what doesn't fit is
  lost.
- Each string that comes down is its own change, `{"do": "string", "id", "string": null}`, sent before the post or wall
  goes. The usual "removed" news shows what came back.
- **A wall built later across a string:** refused, with "A string of lights is in the way".
- **Hanging mode** forgets its starting hook if that post or wall goes.

### Light

- **Each bulb lights the ground round it.** Changed by the owner after the first night shots (17 Dec): the small dots
  were "way to dim" and the light "should light up the ground around them".
  - How far a spot is from a bulb is measured flat, across the ground. A bulb reaches 0.9 tiles, in 3 rings, about as
    bright as a lantern. Side by side, a string's patches merge into one band of light on the ground under it.
  - Up a wall, a post or a person the light only reaches ankle high (0.3 above boards and decks), fading upward, so a post a string hangs from
    doesn't glow along its length.
- **A second list for the shaders:** `string_list`, at most 32 strings.
  - It holds both hook points, the sag, the bulb count, the kind, and a twinkle number taken from the string's id.
  - Strings are ranked by their nearest point to the middle of the screen. Then only those whose box, plus the dots'
    size, can reach the screen are kept. Ones near the cutoff fade out, as lamps do.
  - In `pools()` in `night.gdshaderinc`, a spot finds where along each listed string it is nearest, then adds the dots
    of the bulbs up to 2 either side.
- **String lights:** every dot is the warm lamp colour.
- **Christmas lights:**
  - Bulbs go red, green, blue, yellow along the string.
  - The bulb itself shows its full colour, and lights the ground in its own colour only, with no warm half and no amber
    (the owner: "the christmas lights should emmit the same color as each bulb, not white").
  - Each bulb steps between 3 brightness levels over 4 seconds, each with its own timing. Stepping rather than
    fading means the rings don't shimmer in the dither.
  - The bulb and its dot use the same formula, so they always match on one PC. Each PC's clock starts when its game
    did, so twinkles won't line up between PCs. Nobody can see two screens at once, so that's fine.
- **Glow:** no halo per string; it looked like the one big circle the owner disliked. Instead each bulb has a faint,
  smooth glow round it in its own colour, wider than the gap to the next bulb, so they merge into one soft band along
  the string (the owner: "should merge together and smooth out, it should also be subtle, not getting in the way of
  things"). Things in front hide it. Christmas glows twinkle with their bulbs. The bulbs themselves are drawn glowing.
- **Under a roof:** whether a bulb is indoors is looked up at its spot, with its height kept below `ROOFED_TO`. A string
  inside a room lights the room, and a string outside doesn't.
- Dusk dimming works as for lamps (`DUSK_SHARE`, `HALO_DUSK`), and the Night slider applies.
- **Speed check:**
  - The test design has 40 posts and 60 strings, about 700 bulbs, arranged so that all 32 string places and all 48
    lamps are on screen at once.
  - GPU time is measured with `RenderingServer.viewport_set_measure_render_time`, with and without the lights. The
    target is under 1 ms added on the owner's PC, and under a third more than today's night cost.
  - If it's over, the list drops to 24 and it's measured again.
  - Ask the owner to try it once on the weakest PC in the group.

### Visitors and talk

- `Rest.around` counts each string as `string_lights` (Christmas lights too), measured from **the string's middle**,
  and only if the middle is outdoors. Same worth as today, and only the first counts in full. Measuring from the middle
  stops one long string standing in for lights over a whole area, so lanterns keep their place.
- A small `by_of(state, id)` helper finds who made a build or a string. `Rest.remark` and the praise count in
  `sim/traffic.gd` use it, so "{by} hung those lights?" still works.
- Talk lines that check for `string_lights` then work as before. Christmas lights may get one or two lines of their
  own, with no he, she or they and no brand names.

### Old saves

- The conversion runs on the host, in `Homestead._init`, straight after the fields are filled in and **before**
  `Carpentry.drop_bad_plans`, so old plans aren't thrown away for being an unknown kind. It's marked in the save
  (`strings_from_builds`) and runs once.
- **Each old `string_lights` build** becomes two finished posts and a `string_lights` string between them. Its `by` is
  kept.
  - The posts go at ±1.3 along it, at its angle, placed freely.
  - Each post spot is checked with `why_not_there`, and so that it still leaves a way through (`Orders.leaves_a_way`).
  - A spot that fails is pulled toward the middle, 0.1 at a time, up to 0.6.
  - If either post still has nowhere to go, that light isn't converted. Its old cost (2 wood and 4 grass) is left in a
    pile at its middle, or at the nearest free tile.
  - An old one still being built is converted as if it were finished.
  - The new parts cost 2 grass less than the old one did. Nothing is given back for that.
- **An old `string_lights` plan** in `wanted` becomes two planned posts, if both spots are clear.
- **`Strings.drop_bad`** runs every time land opens, like `Phone.drop_bad`. It takes away any string whose hook is
  missing or malformed. The drawing code also skips such a string, so a PC never crashes on a missing wall.
- A save that has never had strings gets an empty `state.strings`.
- Saves made by this version won't open in older versions, which is already true of other new things. A newer PC can't
  join an older host either, because the version must match exactly.

### Joining midway and many players

- `state.strings` is part of `welcome`, like `builds`, so it arrives with no extra work. A string is about 100 bytes.
- Each hang or take-down is one `change`. `apply` raises `next_id` for strings as it does for builds.
- Every PC works out the bulbs from the two hooks.
- Four to ten players can hang strings at the same time.

### Code and tests that change

- These use the old build and get rewritten:
  - `view/builds.gd`, `view/build_look.gd`;
  - `test_dark_nights.gd` (the string light cases);
  - `test_pointing.gd` (the "path under string lights" check needs another thin build in its place).
- New tests cover:
  - every host check, and races;
  - take-down cascades from posts and walls;
  - moving posts with strings;
  - old-save conversion, including blocked spots, plans and an unfinished old one;
  - `drop_bad`;
  - Rest and praise for strings;
  - the shader list's picking and packing;
  - pointing at strings.

## Left to the builder (my calls, open to change)

- Dot size, ring count, bulb brightness and the Christmas colours, tuned from night shots on the side monitor and shown
  to the owner.
- The post's exact look (a squared timber post with a small iron eye), kept in the dusk palette.
- Exactly how the shader finds the nearest bulbs, as long as it's one list entry per string.
- Where the code lives: probably `rules/strings.gd` for the checks and hook points, and `view/strings_look.gd` for
  the drawing.
- A CHANGELOG line under "0.4.2 (not out yet)".

## Calls made after review (the owner can change any of these)

- Ctrl and click keeps the same starting hook, for fans. Suggested by a reviewer.
- Posts are 1.9 tall, the same as walls, so they fit under roofs. The lowest sag is 1.45.
- Bulbs make small ringed dots measured flat across the ground, rather than true round glows. That's what makes each
  bulb visible on the ground.
- Christmas dots on the ground are half colour and half warm. The bulbs themselves are full colour.
- Strings can't pass over parking bays. A wall can't be built through a string.
- Strings count for seats from their middle, so lanterns stay worth building.
- An old string light that can't fit its posts turns into a pile of what it cost.
- A reviewer suggested 6 strings per hook for bigger canopies. It stays at the owner's 4.
- A reviewer suggested a "take down a friend's string?" prompt. Left out, because nothing else in the game asks that.
