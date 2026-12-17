# Radio, round two: on tables, a radio-shaped panel, further reach, and a sense of direction

Owner's requests, 16 December 2026, after playing the first radio build. This builds on the approved radio design
(`2026-12-16-radio-design.md`). Everything not mentioned here stays as that design says.

## Why

The owner played the radio and wants it to feel more like a real one at a truck stop:

- it sits where a radio would: on a picnic table, a counter or a serving window's ledge, not only on the ground;
- you tune it by twisting a knob on something that looks like a radio, with every station readable at a glance;
- a radio turned right up fills the whole place, and from far off it sounds like music across a paddock;
- you can tell which way the music is coming from.

Success is the owner and friends putting a radio on the picnic table, cranking it, and hearing it change as they walk
away across the land, without thinking about how it works.

## Already decided (owner)

- **Game music near a radio is already off** while you can hear a radio that's on (built today). This round changes
  how it comes back: see part 3.
- **Panel layout C** (picked from three working mock-ups): the radio's window shows what's playing, big; the full list
  of stations sits in a strip under the radio.
- **A radio on a table travels with the table** when the table is moved.
- **The game music fades back in as you leave a radio's range**, rather than switching on at one line.
- **A slight sense of direction**, "not too much to be crazy noticeable".

## 1. Radios on tables

A radio can stand on top of a **picnic table, prep table, counter or crate** (my call: the things with a flat top that
a radio would sit on; benches, beds, signs and the rest stay ground only). It sits on the top, at the top's height,
turned with the table, and can be placed anywhere on the top at any angle, the same as a radio on the ground can.

- **Both ways of putting one down work on a table:** building a radio from the build menu (B), and setting one down
  from your hands. The outline shows it sitting on the tabletop as you move over it.
- **More than one can share a top** if they fit without overlapping (a picnic table could hold two).
- **Moving the table** with the hammer carries whatever radios are on it, keeping where they sit and which way they
  face. Turning the table turns them with it.
- **Taking the table down** first gives the person taking it down every radio that was on it, as items, and then the
  table's own materials. If their hands can't hold them, the table isn't taken down (the same "no room" refusal as
  taking down a radio when your hands are full).
- **Moving or taking down the radio itself** works as now; picked up off a table it can go anywhere.
- **Can't go on a table that's still a plan or being built.**
- **Only a real radio goes on a table, never a plan of one** (my call). When you build a radio from the build menu
  and can't afford it yet, it becomes a plan for later, as everything does; that plan can only go on the ground, as
  today. Over a tabletop or ledge the outline turns red and says you need the planks and glass, or a radio in your
  hands. (Planned radios on tables would mean plans riding on tables too: a lot more for a rare case.)
- **Nothing else changes about the table:** people still sit at a picnic table, the cook still uses a prep table, staff
  still serve at a counter, a crate still opens.
- **Old saves:** a radio with no table remembered is on the ground, as every radio is today.

**Window ledges too** (owner, with a screenshot of a radio on the ground beside a serving window): a radio can sit on
the ledge of a **serving window** or an open (unglazed) **timber or stone window**, in the gap, facing in or out. Glass
windows have no gap, so they don't take one.

- Windows are part of a wall, not builds like tables, so this is its own case: the radio remembers which wall edge
  it's on and sits on that edge's ledge, lined up with the wall, at the ledge's height. It may stick out a little
  either side of the wall, as a real radio on a sill does.
- A window ledge holds one radio per window piece (a run of joined windows can hold one on each piece).
- **Taking the window down**, or swapping it for a wall or a glass window, gives the radio to whoever did it, the same
  as taking down a table. Walls can't be moved with the hammer, so there's no "travel with" case.
- A radio on a serving window doesn't get in the way of serving: food still goes out through it.

My call on how: **the radio remembers which table it's on** and where on the tabletop, and the host keeps the two in
step. (The other way considered was remembering only a height and working out the table each time; it breaks as soon
as a table moves.)

## 2. The panel (layout C)

Pressing F on a radio opens a panel drawn as the front of the radio, in the game's chunky pixels and the radio's own
colours (walnut case, orange lid, cream speaker cloth):

```
 ┌──────────────────────────────────────────────────────────┐
 │ ░░░░░  ┌──────────────────────────┐    (◉)      (•)       │
 │ ░░░░░  │     104.9 Sunshine FM    │   Tuning   Volume     │
 │ ░░░░░  │   ▮▮▮▮▮▮▯▯▯▯             │            [▬▪] on/off │
 │        └──────────────────────────┘                       │
 │ Triple J        Double J          Triple J Unearthed      │
 │ ABC Classic     ABC Classic 2     ABC Jazz                │
 │ ABC Country     SBS Chill         SBS PopAsia             │
 │ 104.9 Sunshine FM  Game music                             │
 │ Tuned by Sam                                   Done  [E]  │
 └──────────────────────────────────────────────────────────┘
```

- **The window** shows the station's name, big, and the volume as ten little bars. While the radio's off the window is
  dark. "No signal" shows in the window when there's no sound (today's rule). A faint "Tuned by …" stays, as now.
- **The tuning knob** turns from one station to the next with a click at each, like a real one with stops: drag it up
  or down (or round), or scroll on it. It doesn't wrap from the last station to the first.
- **The volume knob** goes 0 to 10 the same way.
- **The on/off switch** flicks on and off.
- **The list** shows all eleven choices in three columns; the one playing is lit; clicking one tunes to it straight
  away.
- **Same rules as now:** mouse only, so walking keys still work; E or Done closes it; walking away closes it; quick
  presses before the host answers all land; another player tuning it shows straight away.
- **Fits the smallest window** (1090×617) with no text running over, in pixel text everywhere.

## 3. Further reach, muffled and echoey far away

How far a radio is heard now depends on its volume knob:

| Volume knob | Heard out to about |
|---|---|
| 1 | 6 tiles |
| 6 (a new radio) | 25 tiles |
| 10 | 40 tiles (right across the 44×34 land and out onto the road) |

(My numbers, a straight line between 1 and 10; to be tuned by ear with the owner.)

- **Close up** it sounds as it does now, clear.
- **From about halfway out** it starts to sound distant: the treble rolls away and an echo comes in, more and more to
  the edge, where it fades out. Everyone hears the same rule, but each PC works it out from where its own player
  stands.
- **The game music** is off while you're in a radio's clear part, then fades back in as you walk out through the
  muffled part, reaching full volume at the edge of earshot. With several radios about, the one that sounds clearest
  where you stand decides. The music still eases rather than jumping.
- **Each person's own Radio slider** still turns every radio down for just them; at 0 they hear no radios and keep the
  game music.
- **Still at most two live stations streaming per PC**, the two that sound loudest where you are; a third crackles
  softly, as now. A far, muffled radio counts for less than a near one.

My call on how: **two radio sound channels**, one clear and one distant (treble cut, echo). Each radio plays into
both, fading from clear to distant as you get further away, so nothing extra is downloaded and many radios stay cheap.
(Considered: a channel per radio, smoother but costly with many radios; true 3D sound for the whole game, far too
big a change.)

## 4. A slight sense of direction

Which ear a radio is louder in comes from where it is compared with your character, as the camera sees it, not from
where it is on the screen (your character is always in the middle, so today a nearby radio sounds dead centre).

- A radio off to your left is a little louder in your left ear, and the other way round.
- **Gentle:** even with a radio straight out to one side, the far ear is only a few decibels quieter. Straight ahead
  or behind sounds centred.
- Turning the camera turns which side it's on.

## 5. Skipping tracks on Game music

Owner, 16 December 2026: "When set to game music, should be able to go back and forth through tracks."

- While a radio is on **Game music**, the panel's window shows the song's name under the station, with `<` and `>`
  either side to go back and forward through the game's songs (all of them, in a fixed order, wrapping round).
- The song belongs to the radio, like its station: everyone near it hears the same song, a skip by one player shows
  for everyone, and the panel's "Tuned by" names whoever skipped last. Joining midway hears the radio's song.
- Until someone skips, a game-music radio plays in step with the background music, as now. Once skipped, it plays
  its chosen song from the top and loops it, until someone skips again or tunes away.
- Old saves: a radio with no song chosen plays in step with the background, as now.
- My calls: the songs are whatever the game's music list holds when this is built (the mood songs now in main
  included); the song names come from that list, in pixel text, fitting the window at 1090x617.

## Not this round

- Other small things on tables (lanterns, plates, plants).
- Walls muffling the sound.
- Seeing the song's name, a custom station address, car or phone radios.

## For the builder

- How the knobs look and exactly how a drag maps to turning, within "a click per station".
- The exact muffle and echo settings, the clear part's size, and the curve the music fades back in on, within the
  rules above; the owner tunes by ear afterwards.
- How tall each tabletop is, from how each table is drawn.
- How the outline finds a tabletop under the mouse.
