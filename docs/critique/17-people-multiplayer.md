# Livelier people: multiplayer and old saves review

*Reviewer: multiplayer engineer, 17 December 2026. Reviewing `docs/superpowers/specs/2026-12-17-livelier-people-design.md`
against the town design and the code on `main`. Advice only: the owner decides.*

## In short

The networking plan is sound: nothing new needs sending. There are three real gaps. The kinds of people depend on the
vehicle, which some screens don't know. Old characters would get random new features. And "give way to players" needs
a way out when a player just stands still. All three are cheap to fix now.

## Worth protecting

- **Looks worked out from the number.** This is true today: every PC dresses a stranger from the id that already
  arrives with their position (`highway.gd _stranger`). A friend who joins midway sees the same people.
- **Everyone on the same version.** The host turns away any other build (`session.gd _why_not`), so two PCs never
  dress the same number differently.
- **Only the host moves strangers, and players are never blocked.** Your own PC moves you, and the host only checks
  you're on the plot. Never let strangers block players on their own PC: each PC draws strangers a moment late, so
  players would rubber-band.

## Problems, with fixes

**1. Old characters get random new features.** `Remembered.read` starts from `Looks.surprise()`, which picks every
choice at random, then puts back what the file kept. Old files have no build, face or glasses, so a friend opens the
game with random sunnies and a larger build. That breaks "they look exactly as before".
*Fix:* if the file already has a character, fill missing choices with the first one. Only someone new gets a surprise.

**2. There's no mirror.** The design says old players change "at a mirror", and there's no mirror. In a world you've
played before, the host keeps your stored look ("You look how you did last time you were here"). So a group's long
save never gets the new looks.
*Fix:* on rejoining, take any new choice the stored look never had from the look the player brings, once. In
`_let_in`, check the raw stored look before `clean()` fills it in.

**3. Kinds depend on the vehicle, but four places only know the number.** These are the chat picture (`main.gd`,
`look_of(change.id)`), the Contacts app, the Business app's staff faces, and townsfolk, who have no vehicle. You'd
chat to a tradie in hi-vis while their picture wears a cardigan.
*Fix:* use one `look_of(id, kind)` everywhere. The chat picture takes the look of the person on screen. Contacts
passes the kind already in the phone book. Staff and the town supply theirs as in 4 and 12.

**4. Staff change when hired.** An applicant who arrives in a ute is dressed as a tradie. Once hired they're dressed
"without a kind" under the same number, so they come to their first shift in different clothes, and maybe different
hair. Friends also disagree: a PC that saw the hire keeps the old clothes until the new hire leaves, while a joiner
sees the new ones. Staff drive to work in a car, so the vehicle can't tell you their kind.
*Fix:* save the kind with the staff member at hiring. Old saves have none, so those staff stay without a kind.

**5. Regulars aren't hand-written, and names must survive.** In the code, regulars (`state.regulars`) are returning
travellers dressed from their number. Only the ambulance crew and the practice cast (`Chats.CAST`) are written by
hand. So in old saves, regulars, staff and contacts all change clothes once, which the design doesn't say. That's
acceptable, but names mustn't change: `name_of` takes the gender from the first random pick.
*Fix:* keep gender as the first pick, with exactly two entries, and make any pick for the kind after it. Add new
choices at the end of each list, because the first entry is what everyone falls back to. Add a test that pins the
names for a few numbers.

**6. The stretch needs the host.** Today a driver waits 0.6 seconds at the car door, then walks. A PC can't show a
two-second stretch while the host is already moving them. The host has to hold them still, and every PC has to work
out whether and how long they stretch from the number and kind, using the same function. Then nothing extra is sent.

**7. With 150 ms of lag, strangers step aside late.** The host learns where you are about 0.15 seconds late, and your
PC draws strangers about 0.2 seconds late on top of that. Running, you'll pass about a cell into someone before they
move on your screen. That looks like walking through people, which is what this project removes.
*Fix:* the host predicts where each player is heading from their last two positions and starts stepping aside
earlier, leaving players more room than strangers leave each other.

**8. A player who stands still can jam the shop.** "It never deadlocks" covers two strangers, who can back off. A
player doesn't back off. With eight friends, someone always stands in the door chatting, or goes away from the keyboard
where the queue forms. The queue stalls and drivers give up.
*Fix:* after about two seconds held up by a player, a stranger walks through as today. Waiting for a player doesn't
count against patience.

**9. Hand-written looks will break.** The crew and cast looks have only today's ten choices, and `PersonLook.body`
reads every choice directly, so a new one is missing and drawing them throws an error. The town's shopkeepers would hit
the same thing.
*Fix:* `Person.wear()` fills anything missing with the first choice, as `clean()` does.

**10. Shirt colour still tells players apart.** Hi-vis already shows the shirt colour, and faces, builds and glasses
don't touch it. The cardigan, dress and hi-vis polo must show the player's colour over most of the body from the game
camera, and the wide-brim hat mustn't hide it. Check this with ten players.

**11. Going back to an older build.** `clean()` and `Remembered.save` drop choices they don't know. A host who goes
back to an older build and opens the save would lose everyone's new looks for good. It's rare. Put a note in the
CHANGELOG.

**12. The town.** Townsfolk have no vehicle, so they need a kind of their own. Give them their own range of numbers
now. Numbers travel as 32-bit floats, exact to about 16.7 million. Drivers use up to about 1.5 million, and the crew
start at 2 million. Stepping around must only compare people in the same place. Placing the town far off, as advised,
does that, but write it down.

Glances on each PC, and speeds and pauses on the host, need nothing further.
