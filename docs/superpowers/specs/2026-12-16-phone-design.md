# The phone

*Design, 16 December 2026. Approved by the owner on 16 December 2026. The owner asked for it, and the parts marked "owner" are the owner's decisions. Anything marked "my
call" was decided by Claude and can be changed. This is the third of three projects: the map, parking and driveways, then
this phone. Parking is being built at the same time on another branch.*

## Why

The owner wanted one place to run the business: "manage the business, manage employees and what they do and all that, manage
where people are allowed to park". Then: "remove yellow pages and replace it with a mobile phone, that phone will have a
delivery app (what yellow pages does) as well as an app for managing the business, an app for contacts (maybe you will
exchange contacts with npc's, hire them in future etc)."

A local's number is for two things (owner): **ringing them to come back**, and **hiring them**. Both are in the first phone
(owner).

## Goals

- **The phone replaces the Yellow Pages (owner).** P opens it. The HUD button that said "Yellow Pages" now says "Phone".
- **Delivery app (owner):** everything the Yellow Pages does now. Same suppliers, goods, prices, fees, standard and express,
  the pallet limit, the six-order limit, "On its way" and cancelling with two clicks.
- **Business app (owner):** the business and its staff. What each person on staff does, where and when, and letting them go,
  as on the Help Wanted sign's panel today. A place is kept for parking rules, filled in by the parking project.
- **Contacts app (owner):** locals you've swapped numbers with. From a contact you can **ring them to come back** or **offer
  them work** (owner).
- **A real phone, held upright (owner, approach A).** A chunky pixel handset in the middle of the screen, with a home screen
  of app icons and each app filling the phone's screen.

## Non-goals

- Parking rules themselves. The parking project owns them (owner).
- Texting, photos, a map app, a radio app, notifications that buzz the phone, missed calls, calling friends. Later, if at all
  (my call).
- New goods, suppliers or prices. Delivery is the Yellow Pages moved, not changed (my call).
- More than two staff, wages or job changes. Staff rules stay as they are (my call).
- Contacts shared between players. Each phone is its own (my call, below).

## Anti-goals: it has failed if

- It feels like online shopping. The game plan says you order "from a person, not a computer". Delivery should read as a list
  of people you ring, Dot and Marlene, not a shopping cart.
- Ringing people back becomes the best way to make money, so everyone rings the whole phone book every morning instead of
  serving whoever turns up.
- Your phone book fills with dozens of strangers whose names mean nothing.
- Words overflow or go blurry at 1090x617, or anything stops being pixel text.
- The phone stops friends meeting: if everything can be done from it, nobody needs to walk over to the Help Wanted sign or
  talk to a driver.

## Constraints

- The owner's standing rules: all words are pixel text, nothing overflows at 1090x617, Male and Female are icons only, and no
  he, she, they or them for a person in game text.
- Keep the dithered pixel dusk look. The phone uses the existing Chunky panels, buttons and pixel font.
- It works for 4 to 10 players, people joining midway and old saves. Everything shared goes through `Session.ask` and
  `change()`. Old saves load with empty phone books.
- Another branch (parking) is changing `hands.gd`, `main.gd`, `hud.gd` and `CHANGELOG.md` at the same time. Changes there stay
  small and in one place, so the two branches merge easily.
- The game plan's Part 2 says you order stock from a person. That's kept by the look and words of the Delivery app.

## Approaches considered

| | Picked | Trade-off |
|---|---|---|
| Phone shape | **Upright handset (owner, approach A)** | Feels most like a phone and suits the pixel look. The Yellow Pages and staff screens must be laid out again for a narrow screen. A sideways phone would have kept the current wide layouts, but looks like the old panel in a frame. A small phone of three buttons that open the old panels was dropped: a menu dressed as a phone. |
| Hiring by phone | **In the first phone (owner)** | Contacts has a real use from day one. It reuses the hiring chat. |
| Whose contacts | **Each player's own (my call)** | The game plan says regulars know each of you separately. A crew-wide book would mean one keen player collects everyone. |
| Who gives a number | **Anyone after a full chat, one new number a day, 12 at most (owner, on Claude's suggestion)** | Only travellers back to finish a story would be special, but so rare that Contacts would sit empty. |
| Ringing back | **An extra car, one call a player a day (owner, on Claude's suggestion)** | Turning a car that was coming anyway into them adds nothing and can't promise they'll show. One call per contact would let ten players flood the place. |
| Hiring by phone | **Needs the sign; they come to it and you hire in person (owner, on Claude's suggestion)** | Hiring straight from the call is quicker, but the sign would stop mattering and nobody would meet the new hire. |

## The phone

**Opening and closing (my calls).** P opens it at the home screen, or at whatever app it was last on this session. P, Esc or
the Close button closes it. E on a finished Help Wanted sign opens it at the Business app, so the sign still works as it does
now. It doesn't open while asleep, like the Yellow Pages now. The game keeps running behind it and I can still walk, as now.

**The handset (my calls).** Drawn with the existing panel tools: a dark rounded body, a small speaker slot at the top, and a
lighter screen. About 360 pixels wide on the smallest window, and as tall as fits, never past the window. A top bar on the
screen shows the time of day and the shared money. Each app has a title bar with a Back button that goes to the home screen
(or back a step inside the app). Long lists scroll, with the existing ChunkyScroll.

**Home screen.** Three big app icons with their names: Delivery, Business, Contacts. New pixel icons are drawn for each and
for the phone on the HUD button.

```
 ┌──────────────────┐
 │      ▬▬▬▬        │
 │ ┌──────────────┐ │
 │ │ 9:40 am  $212│ │
 │ │              │ │
 │ │ [truck] [shop]│ │
 │ │ Delivery Business│
 │ │              │ │
 │ │ [card]       │ │
 │ │ Contacts     │ │
 │ └──────────────┘ │
 │       [Close P]  │
 └──────────────────┘
```

## Delivery app

The Yellow Pages, moved. Nothing about ordering changes (my call).

- **First screen:** "On its way" at the top, if anything is, as small cards with the cancel button. Under it, the suppliers as
  a list of people: each row shows their icon, name and number ("Dot's Seeds & Sprouts, 5550 0142").
- **One supplier:** their line about themselves, then their goods with the existing amount boxes, then standard and express,
  the total, why not (if it can't be ordered), and "Ring and order" (my words, replacing "Place order").
- The words keep it a phone call to a person (my call). Placing the order shows a short line from them as news, such as
  "Dot: Righto, see you tomorrow morning." One line per supplier, written in the same voice as their "about".
- Names change from "Yellow Pages" to "Delivery" wherever players see them, including the morning card's "Orders" line icon.
  `Pages` keeps its name in code, to keep the change small.

## Business app

**Today (my calls).** The shared money, whether the shop's open or closed (as the sign says; changed at the sign, not here),
takings so far today, and yesterday's profit from the last morning card. Takings so far today needs a small running total kept
in the shared state, reset each morning, because today's figures live only on the host now.

**Staff (owner).** Everything the Help Wanted sign's panel does now, laid out for the narrow screen: each person's face and
name, their job (counter or prep, click to swap), "Show me where" or "Move" (closes the phone and lets me click their post, as
now), their hours with the same nudge buttons, and "Let go". When nobody works here, it says how to hire: put up a Help Wanted
sign, or ring a contact. The Help Wanted sign's own panel is replaced by this app.

**Parking (owner).** A row that says "Parking" with "Coming soon", in the same style, so the parking project has a place to put
its rules. Nothing else.

## Contacts app

**Getting a number (my calls).**
- At the end of a chat with a traveller who's sitting at the rest area, a new choice appears: "Got a number I can ring?" They
  give it, and a news line says "Deb's number is in your phone." Only the player having the chat gets it.
- It appears at the end of any full chat with a sitting traveller (owner, on Claude's suggestion), whether or not you've met
  before. Friends who only listened in don't get the number.
- Each player gets **one new number a game day** and keeps **12 at most** (owner, on Claude's suggestion), so the book stays
  people you chose. When either limit is reached, the choice doesn't appear. A contact can be deleted with two clicks.
- Anyone hired gets added to the contacts of whoever hired them, without counting against the one a day (but still within 12).
- Once someone is in your contacts, they keep their id, so their face, name and vehicle stay the same every time they come.

**The list.** Each contact shows their face, name and what they drive (car, ute, truck, caravan, as the game already knows),
plus "Works here" if they're on staff. Clicking one opens it, with two buttons: "Ring: come by" and "Ring: offer work".

**Ringing them to come back (owner; the rules are my calls).**
- The call opens the existing talk window with their face, as a phone call: a few lines, then their answer.
- **Each player can ring one person back a game day** (owner, on Claude's suggestion), not one per contact, so ten players
  with full phone books still add at most ten visits a day.
- They say yes about two times in three. A "no" still uses up that day's call (my call), so it's a choice worth making.
- If yes, it's an **extra car** (owner, on Claude's suggestion): their own vehicle pulls in some time in the next two game
  hours, and they stop, sit at the rest area if there's a seat, and buy like any traveller. If the rest area has no free seat,
  they shop and go, like a traveller who doesn't rest.
- They only come while the shop is open. When it's closed, they say "Give us a ring when you're open" and the day's call isn't
  used up. Calls only go through between 7 am and 9 pm. Outside those hours: "Nobody picks up." That doesn't use the call up
  either.
- The same local can't be rung by two players on the same day: "Already on the way" or "Already said no today".

**Offering work (owner; the rules are my calls).**
- **It needs a finished Help Wanted sign** (owner, on Claude's suggestion). Without one, "Offer work" is greyed out with "Put
  up a Help Wanted sign first."
- The call is short: "Got some work going, if you're keen." They say they'll come over. They then **drive in and wait at the
  sign as the applicant**, exactly like a stranger who saw the sign, and **someone walks over for the hiring chat in person**
  (owner, on Claude's suggestion). Everything from there is today's hiring, unchanged: the chat, the staff limit, the start.
- They always come when offered work (my call), but they can't come while another applicant is already waiting at the sign:
  "Someone's already at the sign. Try after." They're held off the stranger-applicant timer while they're on the way.
- When two work here, "Offer work" is greyed out with "There's two working here already." If they're on staff, it doesn't
  show.
- The Help Wanted sign still brings in strangers, so the phone isn't the only way to hire.

## Multiplayer and saves

- **Contacts** are stored in shared state per player name, so they save, and a player who joins later sees their own book.
  Contact records hold the local's id (their face, name and vehicle come from it), what they drive and the day they were
  added.
- **Calls** go through `Session.ask` to the host, which checks the limits and answers. The talk window shows only to the
  caller. Friends nearby don't hear phone calls (my call).
- **The phone screen** is each player's own and sends nothing except those requests.
- **Old saves** load with no contacts and no "rung today" marks. Bad contact records are dropped when loading, as orders are.

## Testing

- Unit tests for the rules: getting a number (offered after a chat, not twice in a day, not with a full book), ringing (one call
  a player a day, hours, shop closed, a yes brings them in their own vehicle, a no uses the call), offering work (needs the
  sign, the staff limit, they arrive as the applicant), and old saves loading.
- The existing Yellow Pages and staff tests are moved over to the phone.
- A few pictures at 1090x617 and at a large window: the home screen, each app, a supplier page and a call. The owner then plays
  it.

## Left to the builder

- Exact pixel sizes, colours and icon drawings, within the look above.
- The supplier "righto" lines, and the call lines for ringing back and offering work, in the voice of the existing talk lines.
- How the phone's apps are split into files.
- Which existing tests are moved or rewritten.
