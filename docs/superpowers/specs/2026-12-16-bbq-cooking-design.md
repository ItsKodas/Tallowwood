# Barbecue: someone cooks at it, then sits and eats

Approved by the owner on 16 December 2026 ("Yes, build it").

## Why

The owner: "The BBQ is way too loud and static sounding, also when the BBQ gets used, someone should actually be standing by
it using it with an animation of them cooking on it. Then they will take their food and sit down and eat it."

Today a barbecue sizzles and smokes whenever any visitor sits within 3.5 tiles of it (`Builds.cooked_on`), and nobody stands
at it.

## The sound (done)

The sizzle was broad hiss averaging about 16 dB louder than the campfire. It's been remade as soft frying with small fat
pops and crackles, about as loud as the campfire (`sounds/sizzle.ogg`, made by a script in the scratch folder `bbq/`).

## Cooking

- **Who:** travellers who pulled in for a rest. When a finished barbecue is within easy walking distance and nobody is using
  it, some of them go to it before sitting down: about half of them at meal times, fewer otherwise. They bring their own
  food, so no money changes hands and nothing comes out of storage.
- **At the barbecue:** they walk to its front and stand facing it, turning the food with tongs: a simple repeating arm movement,
  for about 30 seconds of game time.
- **Sizzle and smoke** come only from a barbecue with someone cooking at it, not from visitors sitting nearby.
- **One cook at a time.** Someone who finds it in use either waits a short while nearby, or gives up and goes to sit.
- **Then they eat:** they walk away carrying a plate to the best free seat they can reach, sit, eat for the usual eating time
  (`Dishes.EATS_FOR`), and leave the way resting visitors do now. With no free seat, they eat standing by their car.
- **If the barbecue goes** (taken down or moved) while they cook, they stop and go on to sit, with nothing to eat.

## Not in it

- No selling sausages, no players or staff cooking.
- No change to counters, dishes, or what resting visitors pay or think of the place, beyond the barbecue's existing comfort
  score.

## Approaches

1. **Resting travellers cook their own food, then sit and eat (chosen).** Small, uses what's there: rest stops, seats, eating.
2. Sell sausages at the barbecue: needs stock, prices and a server; bigger, and the owner didn't ask for it.
3. Staff cook for customers: a new job; bigger.

## For the builder

- Host decides (`sim/traffic.gd`), as for everything travellers do. Add a doing state for walking to the barbecue and cooking
  (for example `to_grill` and `grilling`), with the barbecue's id on the shopper, so every PC draws the same thing.
- The view (`view/folks.gd` and the person drawing) shows the cooking arm movement and a carried plate; reuse how carrying
  and eating are already drawn for counter food.
- Replace `Builds.cooked_on` (sizzle and smoke) with "barbecues someone is grilling at".
- Joining midway and old saves: a shopper with no grill state behaves as now.
- Tests: a resting visitor with a free barbecue nearby goes and grills, then sits and eats, then leaves; a second visitor
  doesn't share it; with no barbecue nothing changes; taking the barbecue down mid-cook sends them to sit; sizzle and smoke
  follow the cook, not sitters.
