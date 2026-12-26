"""Makes every sound in the game and saves it in game/sounds. Run it with the folder to put them in:

    python make-sounds.py path/to/game/sounds [name ...]

Each sound is a recipe here: what hits what, how hard, and what falls off afterwards. Anything heard often has several takes."""
import os
import subprocess
import sys
import wave
from zlib import crc32

from workshop import *
import workshop as shop

# {name: (recipe, takes, how loud, settings for finish())}
ALL = {}
LOOPS = {}


def sound(takes=1, loud=-24., **how):
    def keep(f):
        ALL[f.__name__] = (f, takes, loud, how)
        return f
    return keep


def loop(loud=-30., overlap=.8, **how):
    def keep(f):
        LOOPS[f.__name__] = (f, loud, overlap, how)
        return f
    return keep


def R(a, b):
    return shop.rng.uniform(a, b)


# Work.

def cut_in(hard=1.):
    """Steel into a green trunk: it's a thud, because the wet wood swallows the rest."""
    h = contact(R(1.2, 2.4), .8)
    trunk = ring(h, body(R(150, 200), .075, (1, 1.7, 2.9, 4.6, 6.8), .75, .5), .25)
    fibre = band(noise(.05) * np.exp(-np.arange(samples(.05)) / SR * R(70, 110)), 900, 4200, 1)
    blade = ring(contact(.2, .2), [(R(2700, 3300), .05, .5), (R(5100, 5900), .03, .3)], .1)
    return mix((peak(trunk), 0, 1), (thump(R(82, 100), .09, .5), 0, .75 * hard), (peak(fibre), .0005, .42), (peak(blade), 0, .07))


@sound(7, -20)
def chop():
    swish = band(noise(.07) * np.hanning(samples(.07)), 500, 1900, 1)
    chips = many(.3, 22, lambda: ring(contact(.4, .5), body(R(700, 1900), .02, PLANK[:3], .8), .06), power=2)
    return outside(mix((peak(swish), 0, .05), (cut_in(), .06, 1), (peak(chips), .2, .07), (peak(rustle(.3, 90)), .1, .035)))


@sound(3, -18, fade=.4)
def timber():
    """A gum coming down: fibres going, the hinge groaning faster and faster, the crown rushing past, and the ground."""
    t = .74
    groan = creak(t, curve(t, [(0, 26), (.35, 60), (t, 210)]), R(210, 260), .04, BOX) * curve(t + .06, [(0, .3), (.3, .8), (t, 1)])
    cracks = [(snap(R(500, 1100), .03), at, g) for at, g in zip(np.cumsum([R(.02, .06)] + [R(.07, .2) for _ in range(5)]), (1, .5, .8, .45, 1, .6))]
    crown = rustle(1.6, curve(1.6, [(0, 60), (.6, 900), (.82, 2600), (1., 900), (1.6, 60)]), f=(1600, 8000))
    land = mix((thump(R(52, 62), .3, .6, .7), 0, 1), (low(noise(.3), 240) * np.exp(-np.arange(samples(.3)) / SR * 16), 0, 1.6), (cut_in(), .01, .4))
    sticks = many(.6, curve(.6, [(0, 60), (.6, 4)]), lambda: snap(R(700, 2200)), power=2.4)
    return outside(mix((peak(groan), 0, .3), (peak(mix(*cracks)), 0, .6), (peak(crown), 0, .42), (peak(land), .74, 1), (peak(sticks), .77, .3)), 1.3)


def on_stone(hard=1.):
    h = contact(R(.08, .16), .7)
    rock = ring(h, body(R(1300, 1900), .035, LUMP, .45, .4), .12)
    steel = ring(h, [(R(1850, 2100), R(.16, .26), .5), (R(3300, 3700), .14, .35), (R(5200, 5800), .09, .25)], .4)
    grit = many(.12, curve(.12, [(0, 700), (.12, 30)]), lambda: chip((2200, 7000), .008), power=2.5)
    return mix((peak(rock), 0, .8), (peak(steel), 0, .16), (thump(R(120, 150), .05, .3), 0, .6 * hard), (peak(grit), .002, .3))


@sound(7, -21)
def pick():
    bits = many(.4, curve(.4, [(0, 50), (.4, 6)]), lambda: chip((1500, 4800), .014), power=2.2)
    return outside(mix((on_stone(), 0, 1), (peak(bits), .08, .16)))


@sound(3, -18, fade=.2)
def crumble():
    """The rock gives: one deep split, then lumps rolling off each other."""
    lumps = many(.75, curve(.75, [(0, 46), (.25, 26), (.75, 3)]), lambda: ring(contact(R(.3, .9), .6), body(R(320, 1200), .035, LUMP, .6), .12), power=1.5)
    grit = many(.9, curve(.9, [(0, 600), (.3, 180), (.9, 8)]), lambda: chip((1800, 6000), .009), power=2.6)
    return outside(mix((on_stone(1.4), 0, .8), (thump(R(68, 80), .16, .5), .004, 1), (peak(lumps), .03, .65), (peak(grit), .01, .3)), 1.2)


# The mine.

@sound(5, -23, fade=.2)
def wedge():
    """A hammer on a steel wedge in tight rock: a clear ring with the rock's knock under it. The game plays it higher the deeper the
    wedge is."""
    h = contact(R(.1, .18), .3)
    f = R(1010, 1050)
    steel = ring(h, [(f, .34, 1), (f * 2.76, .2, .5), (f * 5.4, .1, .22)], .6, .004, .2)
    rock = ring(contact(R(.3, .5), .5), body(R(420, 520), .03, LUMP, .6), .1)
    return outside(mix((peak(steel), 0, .55), (peak(rock), 0, .6), (thump(R(120, 140), .05, .3), 0, .5)), 1.4)


@sound(4, -25)
def hollow():
    """The same tap where there's nothing behind the rock: a short, boxy knock, and dust running down inside."""
    h = contact(R(1.2, 2.), .4)
    box = ring(h, body(R(165, 205), .06, (1, 1.5, 2.3, 3.4), .9, .4), .25)
    dust = many(.35, curve(.35, [(0, 0), (.05, 240), (.35, 10)]), lambda: chip((1500, 4200), .006), power=2.6)
    return outside(mix((peak(box), 0, 1), (thump(R(88, 104), .08, .3), 0, .5), (peak(dust), .03, .1)), .8)


@sound(3, -21, fade=.3)
def groan():
    """Rock under more than it can take: a low, slow grind that sticks and slips, and a crack at the end of it."""
    t = R(.75, .95)
    grind = creak(t, curve(t, [(0, 24), (t * .6, 52), (t, 34)]), R(105, 135), .05, LUMP)
    grind = grind * np.interp(np.arange(len(grind)) / SR, [0, .15, t * .8, t], [.2, 1, .8, .1])
    under = low(noise(t), 150) * curve(t, [(0, 0), (.2, 1), (t, 0)])
    return outside(mix((peak(grind), 0, .9), (peak(under), 0, .5), (peak(snap(R(700, 1000), .03)), t * .8, .4)), 1.4)


@sound(3, -16, fade=.5)
def split():
    """A slab coming away along its crack: one long tear, the weight of it going down, and what's loose after it."""
    tear = many(.3, curve(.3, [(0, 40), (.2, 260), (.3, 30)]), lambda: snap(R(600, 1700), .02), power=1.8)
    land = mix((thump(R(46, 56), .34, .6, .8), 0, 1), (low(noise(.4), 260) * np.exp(-np.arange(samples(.4)) / SR * 12), 0, 1.4), (on_stone(1.4), 0, .5))
    lumps = many(1., curve(1., [(0, 50), (.3, 22), (1., 2)]), lambda: ring(contact(R(.3, .9), .6), body(R(280, 1000), .04, LUMP, .6), .14), power=1.5)
    grit = many(1.2, curve(1.2, [(0, 700), (.4, 160), (1.2, 6)]), lambda: chip((1700, 5600), .009), power=2.6)
    return outside(mix((peak(tear), 0, .55), (peak(land), .26, 1), (peak(lumps), .3, .5), (peak(grit), .2, .28)), 1.5)


@sound(6, -25)
def scythe():
    """Hundreds of stems let go as the blade comes round, the most where it's fastest."""
    t = R(.32, .4)
    v = np.hanning(samples(t)) ** 1.3
    stems = many(t, v * 1500 + 1, lambda: high(snap(R(1500, 3800), .006), 900), power=2.4)
    lay = rustle(.45, curve(.45, [(0, 100), (.15, 700), (.45, 20)]), f=(1800, 6500))
    steel = ring(contact(.3, 2), [(R(2300, 2600), .1, .4), (R(4100, 4500), .07, .3)], .2)
    return outside(mix((peak(stems), 0, 1), (peak(lay), t * .55, .5), (peak(steel), t * .4, .025)), .6)


@sound(5, -24)
def brush():
    """A tool going into a bush."""
    t = .3
    return outside(mix((peak(rustle(t, curve(t, [(0, 500), (.04, 1900), (t, 40)]), f=(1500, 7000))), 0, .8),
        (peak(many(t, curve(t, [(0, 90), (t, 8)]), lambda: snap(R(900, 2600)), power=2)), 0, .5), (thump(110, .05), 0, .25)), .6)


def nail(deep):
    """Hammer on a nail. The less of it that's left, the higher it rings, until it's home and only the board's left."""
    h = contact(R(.12, .25), .3)
    f = R(1150, 1300) * (1 + deep * .7)
    iron = ring(h, [(f, .035, 1), (f * 2.6, .022, .6), (f * 4.3, .012, .35)], .1)
    board = ring(contact(R(.5, .8), .3), body(R(225, 270), .06, PLANK, .7, .6), .2)
    return mix((peak(board), 0, .8), (peak(iron), 0, .42 * (1 - deep * .75)), (thump(R(120, 140), .045), 0, .4), (peak(board), R(.004, .008), .12))


@sound(8, -22)
def hammer():
    return outside(nail(R(0, .8)), .9)


@sound(3, -21)
def finished():
    """The last nail: two quick ones, and one that goes home."""
    return outside(mix((nail(.4), 0, .6), (nail(.7), R(.12, .14), .75), (mix((nail(1), 0, 1), (thump(88, .08), 0, .8)), R(.28, .31), 1)), .9)


# Putting things down, and taking them up.

def board(hard=1., f=None):
    f = f or R(190, 330)
    return mix((peak(ring(contact(R(.9, 1.9), .5), body(f, .09, PLANK[:4], .85, .6), .25)), 0, 1), (thump(f * .42, .05), 0, .5 * hard))


def block(f=None):
    f = f or R(520, 900)
    return mix((peak(ring(contact(R(.25, .55), .8), body(f, .03, LUMP, .55, .5), .1)), 0, 1), (peak(many(.1, 260, lambda: chip((1800, 5000), .006))), 0, .28), (thump(R(105, 140), .05), 0, .6))


@sound(5, -24)
def put_wood():
    return outside(mix((board(), 0, 1), (board(.6), R(.05, .08), .55), (board(.4), R(.12, .17), .22)), .6)


@sound(5, -24)
def put_stone():
    return outside(mix((block(), 0, 1), (block(), R(.05, .09), .45), (block(R(700, 1100)), R(.13, .19), .18)), .6)


@sound(5, -26)
def put_leafy():
    t = .26
    return outside(mix((peak(rustle(t, curve(t, [(0, 900), (t, 60)]), f=(1600, 6500))), 0, 1), (thump(95, .06), .01, .4), (peak(many(t, 40, lambda: snap(R(900, 2200)))), 0, .4)), .5)


@sound(5, -21)
def piece_timber():
    """A wall panel stood up and knocked in."""
    return outside(mix((board(1, R(140, 180)), 0, .9), (nail(.5), R(.1, .12), .7), (nail(1), R(.22, .25), .9)), .9)


@sound(5, -21)
def piece_stone():
    """A course laid: mortar, the stone, and a tap with the end of the trowel."""
    slop = band(noise(.12) * np.hanning(samples(.12)), 250, 1500, 1)
    trowel = ring(contact(.15, .3), [(R(1900, 2200), .07, .6), (R(4300, 4700), .05, .3)], .15)
    return outside(mix((peak(slop), 0, .22), (block(R(380, 560)), .09, 1), (peak(trowel), R(.23, .26), .22), (block(R(700, 900)), R(.23, .26), .3)), .9)


@sound(4, -22, fade=.1)
def pulled_down():
    """A nail squealing out, then the boards let go."""
    t = R(.16, .22)
    squeal = creak(t, curve(t, [(0, 110), (t, 300)]), R(700, 950), .025, PLANK)
    return outside(mix((peak(squeal), 0, .3), (board(1.2), t, 1), (board(), t + R(.07, .1), .7), (board(.6), t + R(.17, .23), .5), (board(.4), t + R(.3, .36), .22)))


@sound(4, -24)
def moved():
    """Something heavy put down on grass, and what's on it settling."""
    return outside(mix((thump(R(74, 88), .09, .5), 0, 1), (board(1, R(150, 200)), 0, .6), (peak(rustle(.15, 500, f=(1500, 5500))), 0, .12), (board(.3), R(.06, .09), .28)), .7)


@sound(4, -27)
def lifted():
    t = .2
    return outside(mix((peak(creak(t, curve(t, [(0, 60), (t, 22)]), R(300, 380), .03)), 0, .55), (board(.4), .05, .5), (peak(rustle(t, 300)), 0, .16)), .5)


# Feet. The heel lands, then the rest of the boot rolls down, and only a few things under it move: few enough to count. Hundreds
# of them at once is hiss, however carefully each is made.

def sole(f, soft, t=.16):
    """The boot itself: a worn leather sole with a foot in it, so it's a dull pat and never rings. soft is how long it takes to land."""
    return peak(mix((peak(ring(contact(vary(soft, .2), .06), [(f, .05, 1), (f * 1.9, .03, .5), (f * 3.3, .018, .22)], t, .05, .2)), 0, 1), (thump(f * .62, .05, t=t), 0, .7)))


def few(t, n, grain, early=1.6):
    """n of them, give or take one, most of them as the weight comes on."""
    n = max(int(round(n + R(-1, 1))), 2)
    at = np.sort(shop.rng.random(n)) ** early * t
    return peak(mix(*[(peak(grain()), a, R(.25, 1) ** 1.5) for a in at]))


def step(heel, rest, gap, level):
    return mix((heel, 0, 1), (rest, gap, level))


@sound(8, -42, top=3600)
def step_grass():
    """Mostly the ground. A few stems bend over, and one might give."""
    blade = lambda: low(leaf((700, 1900), (9, 24)), 2400)
    stem = lambda: low(snap(R(700, 1100), .01), 2600)
    f = R(96, 122)
    heel = mix((sole(f, 7), 0, 1), (few(.06, 3, blade), .004, .16))
    toe = mix((sole(f * 1.18, 9), 0, .7), (few(.09, 4, blade), 0, .2), (few(.05, 2, stem), .01, .1 if R(0, 1) < .4 else 0))
    return step(heel, toe, R(.07, .095), .5)


@sound(8, -39, top=5000)
def step_gravel():
    """Stones shoving past each other, a few at a time. The big ones knock and the little ones tick."""
    big = lambda: chip((520, 1150), .012, .5)
    small = lambda: chip((1300, 2900), .007, .25)
    f = R(105, 130)
    heel = mix((sole(f, 4.5), 0, .85), (few(.05, 4, big), .002, .6), (few(.06, 4, small), .004, .22))
    toe = mix((sole(f * 1.15, 6), 0, .5), (few(.09, 5, big), 0, .6), (few(.11, 6, small), .005, .26))
    return step(heel, toe, R(.065, .09), .7)


@sound(8, -36, top=3800)
def step_boards():
    """The boards are the drum and the boot's the stick."""
    f = R(118, 150)
    h = lambda soft: mix((peak(ring(contact(soft, .12), body(f, .075, (1, 1.9, 3.1, 4.7), .9, .6), .24)), 0, 1), (sole(R(170, 200), soft), 0, .35))
    out = step(h(R(4.5, 6)), h(R(6, 8)), R(.07, .095), .45)
    return mix((out, 0, 1), (peak(creak(.1, 40, R(350, 500), .02)), .05, .06 if R(0, 1) < .3 else 0))


@sound(8, -38, top=4200)
def step_stone():
    """Hard underfoot: a short, dry knock, and now and then a bit of grit."""
    h = lambda soft: mix((peak(ring(contact(soft, .15), body(R(230, 300), .022, LUMP[:5], .9), .09)), 0, 1), (sole(R(130, 155), soft), 0, .6))
    grit = few(.06, 2, lambda: chip((1400, 2600), .005, .2))
    return mix((step(h(R(1.3, 1.8)), h(R(1.9, 2.7)), R(.07, .095), .5), 0, 1), (grit, R(.06, .1), .12 if R(0, 1) < .5 else 0))


# Doors and storage.

@sound(3, -27)
def door_open():
    t = R(.3, .4)
    latch = ring(contact(.2, .5), [(R(1500, 1800), .03, 1), (R(3100, 3500), .02, .6), (R(650, 800), .04, .7)], .1)
    return outside(mix((peak(latch), 0, .5), (peak(creak(t, curve(t, [(0, 24), (t * .5, 70), (t, 20)]), R(380, 480), .035)), .07, .42)), .5)


@sound(3, -25)
def door_close():
    """The slab meets its frame all the way round, a moment before the latch drops."""
    latch = ring(contact(.2, .4), [(R(1300, 1600), .035, 1), (R(2800, 3300), .02, .6)], .1)
    return outside(mix((peak(ring(contact(3.2, .4), body(R(95, 115), .09, BOX, .8, .5), .3)), 0, 1), (peak(noise(.03) * np.hanning(samples(.03))), 0, .08), (peak(latch), R(.02, .035), .32)), .7)


@sound(3, -26)
def store_open():
    """Fingers under the lid, and up."""
    box = body(R(140, 180), .08, BOX, .7, .5)
    return mix((peak(ring(contact(1.4, .6), box, .3)), 0, .6), (peak(creak(.2, curve(.2, [(0, 30), (.2, 90)]), R(420, 520), .02)), .03, .4), (peak(ring(contact(.8, .6), box, .3)), R(.2, .24), .5))


@sound(3, -25)
def store_close():
    box = body(R(125, 160), .09, BOX, .75, .5)
    return mix((peak(ring(contact(2.2, .5), box, .3)), 0, 1), (peak(ring(contact(.9, .7), box, .3)), R(.045, .06), .4), (thump(98, .06), 0, .4))


def tin(f, die, hit):
    """Sheet steel on a post. It wobbles, so nothing in it lines up."""
    return peak(ring(hit, body(f, die, SHEET, .55, .35), die * 1.4, .03))


@sound(3, -25)
def sign():
    return mix((tin(R(230, 270), .22, contact(1.1, .4)), 0, 1), (board(.5, R(200, 240)), 0, .5), (tin(R(300, 340), .09, contact(.6, .5)), R(.05, .07), .28))


@sound(3, -27, fade=.2)
def cloth():
    """A swag flap turned back."""
    a = band(noise(.34), 300, 3200, 1) * curve(.34, [(0, 0), (.05, 1), (.14, .25), (.2, .7), (.34, 0)]) * drift(.34, 60, .6)
    return mix((peak(a), 0, 1), (thump(80, .08), .22, .35))


# The till.

def coin():
    f = R(3300, 5600)
    return ring(contact(.05, .3), [(f, .11, 1), (f * 1.58, .08, .7), (f * 2.31, .05, .5)], .2, .01)


@sound(4, -15, fade=.35, top=12500)
def ca_ching():
    """Ca: the key goes down and the works turn over. Ching: the hammer hits the bell, and the drawer runs out to its stop, so
    every coin in it jumps."""
    key = mix((peak(ring(contact(1.1, .6), body(R(300, 350), .05, BOX, .5, .4), .2)), 0, 1), (thump(R(135, 150), .05), 0, .6))
    works = many(.09, 260, lambda: ring(contact(.12, .5), body(R(1100, 2600), .012, SHEET[:4], .4), .05), power=1.6)
    f = R(2050, 2180)
    # A bell's never quite round, so each of its notes is two that beat against each other.
    bell = [(f * k * d, die, a) for k, die, a in ((1, 1.25, 1), (2.42, .8, .62), (4.15, .42, .4), (6.1, .2, .25)) for d in (1, 1.0034)]
    ching = peak(ring(contact(.16, .25), bell, 1.3, .0015, .2))
    run = band(noise(.2), 250, 2600, 1) * curve(.2, [(0, 0), (.04, .6), (.17, 1), (.2, 0)]) * drift(.2, 90, .4)
    stop = mix((peak(ring(contact(1.6, .6), body(R(150, 175), .08, BOX, .55, .4), .3)), 0, 1), (thump(95, .08), 0, .5))
    jump = many(.34, curve(.34, [(0, 110), (.09, 55), (.34, 5)]), coin, power=1.3)
    at = R(.105, .125)
    return mix((key, 0, .75), (peak(works), .025, .24), (ching, at, .62), (ching, at + R(.055, .07), .3), (peak(run), at + .02, .16), (stop, at + .2, .6), (peak(jump), at + .205, .34))


# The bench, and making things by hand.

@sound(8, -24)
def saw():
    """One push of a handsaw. Its teeth cross the board faster in the middle of it, and the offcut hums along."""
    t = R(.26, .33)
    teeth = curve(t, [(0, 90), (t * .45, R(330, 400)), (t, 130)])
    n = samples(t)
    bite = np.zeros(n)
    for i in np.nonzero(np.diff(np.floor(np.cumsum(teeth * drift(t, 30, .05)) / SR)) > 0)[0]:
        bite[i:i + 60] += (shop.rng.normal(0, 1, 60) * np.exp(-np.arange(60) / 14))[:n - i] * R(.4, 1)
    e = np.hanning(n) ** .6
    wood = ring(bite * e, body(R(420, 520), .02, PLANK, .35, .3), t + .05)
    dust = band(noise(t), 2200, 7500, 1) * e * (bite != 0)
    return outside(mix((peak(wood), 0, 1), (peak(dust), 0, .4)), .5)


@sound(5, -26)
def mallet():
    return outside(board(.8, R(330, 480)), .6)


@sound(6, -26)
def chisel():
    tool = ring(contact(.1, .4), [(R(2100, 2600), .06, 1), (R(4700, 5400), .04, .5)], .12)
    return outside(mix((block(R(700, 1000)), 0, 1), (peak(tool), 0, .24), (peak(many(.25, curve(.25, [(0, 90), (.25, 5)]), lambda: chip())), .03, .16)), .5)


@sound(6, -27)
def break_stick():
    return mix((peak(creak(.07, 160, 800, .008)), 0, .16), (snap(R(850, 1300), .026), .06, 1), (snap(R(1500, 2500)), R(.07, .09), .4))


@sound(6, -27)
def crush():
    return mix((block(R(800, 1100)), 0, .9), (peak(many(.16, curve(.16, [(0, 700), (.16, 40)]), lambda: chip((1500, 5200), .007))), 0, .7))


@sound(3, -23)
def stacked():
    """All done: the last of them squared up on the pile with both hands."""
    f = R(230, 270)
    return mix((board(1, f), 0, .8), (board(1, f * 1.12), R(.1, .12), .9), (mix((board(1, f * .9), 0, 1), (board(.5, f * 1.3), .008, .5)), R(.27, .3), 1))


# The highway.

def engine(t, cycle, level, knock, pipe, rough, air=.04):
    """Each cylinder fires in turn and none's the same as the next, and that's the beat you know an engine by. Each is a crack
    that rings the pipe, so the pipe growls and doesn't only hum. cycle is how many turns of all of them a second, and t is a
    whole number of those. air is the rush of the exhaust, only as each one fires: any more and it's wind."""
    n = samples(t)
    push = np.zeros(n)
    tick = np.zeros(n)
    k = len(level)
    for i in range(int(round(t * cycle)) * k):
        at = int((i + shop.rng.normal(0, .014)) / (cycle * k) * SR) % n
        long = samples(R(.0011, .0015))
        a = level[i % k] * vary(1, rough)
        m = min(long, n - at)
        push[at:at + m] += (np.sin(np.pi * np.arange(long) / long) ** 2)[:m] * a
        m = min(90, n - at)
        tick[at:at + m] += (shop.rng.normal(0, 1, 90) * np.exp(-np.arange(90) / 22))[:m] * a * vary(1, .5)
    growl = np.tanh(peak(ring(push, pipe, t, 0, 0)) * 2.2)
    chatter = ring(tick, [(1450, .012, 1), (2300, .01, .8), (3600, .007, .6)], t, 0, 0)
    fired = low(push, 140)
    breath = band(noise(t), 250, 1100, 1) * np.maximum(fired, 0) / fired.max()
    return mix((peak(growl), 0, 1), (peak(chatter), 0, knock), (peak(breath), 0, air))


@loop(-34, .5, top=5200, drive=1.5, floor=70)
def engine_ute():
    """Four cylinders, 2,160 turns a minute."""
    return engine(4.5, 18, (1, .62, .88, .7), .16, [(92, .035, 1), (215, .022, .9), (430, .016, .75), (820, .01, .5), (1500, .006, .25)], .08, .11)


@loop(-35, .5, top=4800, drive=1.9, floor=50)
def engine_truck():
    """Six big ones, 1,200 a minute, knocking like a diesel, and the turbo singing over the top."""
    t = 5.5
    s = np.arange(samples(t)) / SR
    turbo = np.sin(2 * np.pi * np.cumsum(2350 * drift(t, 2, .006)) / SR) * (.8 + .2 * np.sin(2 * np.pi * 2 * s))
    return mix((engine(t, 10, (1, .6, .85, .7, .92, .55), .34, [(62, .05, 1), (135, .035, 1), (290, .022, .8), (560, .014, .55), (1050, .008, .3)], .1, .12), 0, 1), (turbo, 0, .018))


def hum(t, notes, wobble):
    """Steady notes, each wandering a little by itself. notes are (Hz, loudness)."""
    return sum(np.sin(2 * np.pi * (np.cumsum(f * drift(t, 5, wobble)) / SR + shop.rng.random())) * a for f, a in notes)


@loop(-35, 1., top=6000, floor=120)
def tyres():
    """Tread blocks slapping the road, so fast they sing, the odd stone picked up, and the air they push along under it all.
    That last part alone is wind, so it's never more than half of it."""
    t = 6
    s = np.arange(samples(t)) / SR
    turn = 1 + .3 * np.sin(2 * np.pi * 14 * s) + .12 * np.sin(2 * np.pi * 28 * s + 1)
    # Not quite notes, or it's an organ.
    sing = sum(peak(band(noise(t), f * .96, f * 1.04)) * a for f, a in ((320, 1), (655, .55), (985, .22))) * turn
    rush = (band(noise(t), 420, 1500, 1) + band(noise(t), 90, 260, 1) * .6 + high(noise(t), 2200) * .05) * (.85 + .15 * turn)
    grit = many(t, 26, lambda: chip((1500, 4200), .006), power=3)[:samples(t)]
    return peak(sing) + peak(grit) * .35 + peak(rush) * .55


@sound(3, -23, fade=.3)
def air_brake():
    """The valve snaps shut and the line empties, quickly and then not. Then a second, smaller spit."""
    def spit(t, f):
        s = np.arange(samples(t)) / SR
        x = noise(t) * np.exp(-s * 5.5 / t) * np.minimum(s / .003, 1)
        bright, dark = band(x, 2000, f, 1), band(x, 700, 2600, 1)
        return peak(bright * np.exp(-s * 5 / t) + dark * .7)
    clack = ring(contact(.4, .6), body(R(700, 850), .02, SHEET[:5], .4), .08)
    return outside(mix((peak(clack), 0, .5), (spit(R(.42, .6), 7500), .004, 1), (spit(.14, 6500), R(.68, .8), .5)), .9)


@sound(3, -20, fade=.3)
def grind():
    """A worn gear that won't go in: teeth skipping off each other, faster as they push, and the clunk when it does."""
    t = R(.55, .75)
    teeth = creak(t, curve(t, [(0, 66), (t * .7, 118), (t, 58)]), R(300, 360), .028, SHEET[:7])
    steel = band(noise(t), 1400, 5200) * curve(t, [(0, 0), (.08, .7), (t * .7, 1), (t, 0)])
    clunk = ring(contact(3, .5), body(R(120, 150), .07, LUMP, .6, .5), .25)
    return outside(mix((peak(teeth), 0, .8), (peak(steel), 0, .1), (peak(clunk), t * .97, 1), (thump(R(60, 70), .12, .4), t * .97, .6)))


@sound(4, -23)
def car_door():
    h = contact(4.5, .3)
    skin = ring(contact(.9, .5), body(R(240, 300), .05, SHEET[:7], .7, .4), .15)
    latch = ring(contact(.2, .4), [(R(1200, 1500), .02, 1), (R(2500, 2900), .015, .5)], .08)
    return outside(mix((peak(ring(h, [(R(78, 92), .11, 1), (R(150, 180), .07, .5)], .3)), 0, 1), (peak(skin), 0, .26), (peak(latch), 0, .22), (peak(latch), R(.022, .03), .28)))


def joins(t, every, wheels, f, heavy):
    """Wheels over the joins in the rails: clack-clack, clack-clack. every is how long until it comes round again, and wheels are
    when each pair lands in that. The end's the same as the start, so it goes round."""
    out = np.zeros(samples(t) + samples(1))
    for at in wheels:
        for k in range(int(t / every) + 1):
            hit = contact(.55, .5)
            rail = peak(ring(hit, body(f * R(.97, 1.03), .05, SHEET[:8], .35, .5), .22))
            under = peak(ring(contact(3, .3), body(R(105, 120), .07, LUMP[:4], .8), .3))
            c = mix((rail, 0, .6), (under, 0, heavy), (thump(62, .07), 0, heavy * .8)) * R(.85, 1)
            i = samples(k * every + at)
            out[i:i + len(c)] += c[:len(out) - i]
    return peak(out[:samples(t)])


def squeal(t, bursts):
    """A wheel's rim grabbing and letting go along the side of the rail, thousands of times a second, so the whole wheel rings like
    a bowl. It wavers, and it's never clean. bursts are (when, how long, Hz, loudness)."""
    out = np.zeros(samples(t))
    for at, long, f, a in bursts:
        n = samples(long)
        s = np.arange(n) / SR
        f = f * drift(long, 7, .006) * (1 + .012 * np.exp(-s / .12))
        grab = 1 + .45 * np.sin(2 * np.pi * 41 * s * drift(long, 5, .02)) + .25 * np.clip(low(noise(long), 90) * 14, -1, 1)
        x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR + shop.rng.random() * 6) * g for k, g in ((1, 1), (1.494, .5), (2.07, .28)))
        x = x * grab + peak(band(noise(long), 2600, 6800, 1)) * .5
        swell = np.sin(np.pi * np.clip(s / long, 0, 1)) ** 1.4 * np.clip(drift(long, 6, .35), .2, 2)
        i = samples(at)
        out[i:i + n] += (peak(x * swell) * a)[:len(out) - i]
    return out


@loop(-30, 1., top=9500, floor=60)
def train():
    """A commuter train: wheels over the joins, electric motors singing under the floor, and the rims screeching on the rails."""
    t = 7.5
    motors = hum(t, [(294, .6), (441, 1), (588, .35), (882, .5), (1323, .16)], .003)
    roll = band(noise(t), 70, 260, 1) * (1 + .5 * np.sin(2 * np.pi * 12 * np.arange(samples(t)) / SR))
    screech = squeal(t, [(1.05, 1.5, 3150, .8), (2.1, .9, 4020, .5), (3.9, 2.1, 2890, 1), (4.6, 1., 3640, .45)])
    return joins(t, 1.3, (0, .13, .46, .59), 420, .8) + peak(motors) * .07 + peak(roll) * .06 + screech * .16


@loop(-36, 1., top=8500, floor=45)
def freight():
    """A diesel loco with a long load behind it. The wagons are shorter and heavier, so the clacks come closer together."""
    t = 7.5
    loco = engine(t, 8, (1, .7, .9, .6, .95, .72, .85, .62), .22, [(58, .06, 1), (118, .04, 1), (240, .025, .8), (470, .015, .5), (900, .008, .2)], .08)
    clank = np.zeros(samples(t))
    for at in (1.02, 3.4, 5.1):
        c = ring(contact(1.2, .6), body(R(300, 360), .09, SHEET[:9], .45, .5), .4)
        clank[samples(at):samples(at) + len(c)] += peak(c) * R(.4, .8)
    return mix((joins(t, 1.3, (0, .16, .4, .56, .86, 1.02), 330, 1.1), 0, 1), (peak(loco), 0, .3), (clank, 0, .3),
               (squeal(t, [(1.2, 2.2, 2240, 1), (2., 1.4, 2960, .6), (4.3, 1.9, 2480, .85)]), 0, .17))[:samples(t)]


@sound(2, -37, fade=.35, top=4200)
def train_horn():
    """Two air horns on the roof, a long way down the line. A diaphragm flaps open and shut, so it's a buzz before it's a note."""
    def blow(t, f):
        s = np.arange(samples(t)) / SR
        f = f * (1 - .035 * np.exp(-s / .05)) * drift(t, 5, .0015)
        gap = np.cos(2 * np.pi * np.cumsum(f) / SR)
        puff = np.maximum(gap - .35, 0) ** 1.3
        x = ring(puff - puff.mean(), [(620, .01, 1), (1250, .008, .8), (2300, .005, .4)], t, 0, 0)
        return peak(x) * np.minimum(s / .045, 1) * np.minimum((t - s) / .12, 1)
    a, b = R(1.1, 1.3), R(1.5, 1.8)
    chord = lambda t: mix((blow(t, 311), 0, 1), (blow(t, 370), .012, .85))
    return outside(mix((chord(a), 0, .9), (chord(b), a + .22, 1)), 2.2, .45)


@sound(4, -22, top=8000)
def toot():
    """Two short goes on an old car's horn. A steel disc buzzes against a coil, and the tin trumpet behind it does the rest."""
    def blow(t, f):
        s = np.arange(samples(t)) / SR
        f = f * (1 - .03 * np.exp(-s / .02)) * drift(t, 9, .003)
        gap = np.cos(2 * np.pi * np.cumsum(f) / SR)
        puff = np.maximum(gap - .2, 0) ** 1.2
        x = ring(puff - puff.mean(), [(980, .006, 1), (1900, .004, .8), (3100, .003, .35)], t, 0, 0)
        return peak(x) * np.minimum(s / .012, 1) * np.minimum((t - s) / .05, 1)
    deep = R(345, 375)
    pair = lambda t: mix((blow(t, deep), 0, 1), (blow(t, deep * 1.2), .004, .8))
    a, b = R(.1, .14), R(.26, .5)
    return outside(mix((pair(a), 0, .9), (pair(b), a + R(.06, .09), 1)), 1.4, .15)


@sound(3, -19, fade=.12)
def thud():
    """Someone going over a bonnet and into the grass: a panel giving, a coat, and then the ground."""
    panel = ring(contact(6, .4), body(R(130, 160), .07, SHEET[:6], .6, .5), .25)
    coat = band(noise(.22), 250, 2600, 1) * curve(.22, [(0, .6), (.04, 1), (.22, 0)], 1.5)
    return outside(mix((peak(panel), 0, .8), (thump(74, .13), 0, 1), (peak(coat), .03, .3), (thump(58, .16), R(.34, .42), .7), (peak(coat), .4, .25)), .6)


@loop(-30, .6, top=6500)
def siren():
    """An ambulance's wail, up and down, out of a horn speaker on the roof."""
    t = 9.6
    s = np.arange(samples(t)) / SR
    sweep = .5 - .5 * np.cos(2 * np.pi * s / 4.5)
    f = 520 * (1250 / 520) ** (sweep ** .8)
    wail = np.tanh(2.2 * np.sin(2 * np.pi * np.cumsum(f) / SR))
    return outside(band(wail, 500, 4200, 2), 1.6, .4)[:samples(t)]


# The country.

@loop(-36, 1.5, top=9000)
def fire():
    t = 9.5
    lap = low(noise(t), 170) * drift(t, 7, .5) * 1.4
    hiss = high(noise(t), 1500) * .028 * drift(t, 4, .5)
    crackle = many(t, 9 * drift(t, 1.6, .8), lambda: ring(contact(.09, 1), body(R(900, 3200), .009, LUMP[:4], .3), .05), power=3.2)
    # The flames are only just there, under the crackling.
    return (lap + hiss) * .22 + peak(crackle[:samples(t)], 1.1)


@loop(-40, 3., top=7500)
def leaves():
    """Wind up in the gums. Long thin leaves, so it's more of a hiss than a rustle, and it comes and goes."""
    t = 19
    gust = np.clip(drift(t, .35, .45), .15, 2.2)
    return band(noise(t), 900, 4200, 1) * gust ** 1.6 + band(noise(t), 220, 700, 1) * gust * .5


@loop(-43, 2., top=7000)
def crickets():
    t = 13
    out = np.zeros(samples(t))
    s = np.arange(samples(t)) / SR
    for _ in range(6):
        f, rest, near = R(3900, 4700), R(.42, .95), R(.15, 1) ** 1.5
        wing = np.sin(2 * np.pi * f * s + low(noise(t), 40) * 22) * (1 + .5 * low(noise(t), 300) * 8)
        gate = np.zeros_like(s)
        at = R(0, rest)
        while at < t - .5:
            for p in range(int(R(3, 6))):
                i = samples(at + p * .052)
                w = np.sin(np.linspace(0, np.pi, samples(.026))) ** .7 * vary(1, .25)
                gate[i:i + len(w)] += w[:len(gate) - i]
            at += vary(rest, .12) + .25
        out += low(wing * gate, R(4500, 7500), 1) * near
    return out


@loop(-45, 2., top=6500)
def cicadas():
    """A whole hillside of them, each clicking its own ribs about 230 times a second, so together it's a shimmer."""
    t = 15
    out = np.zeros(samples(t))
    for _ in range(14):
        clicks = np.zeros(samples(t))
        rate = R(195, 255) * drift(t, 1.5, .02)
        i = np.nonzero(np.diff(np.floor(np.cumsum(rate) / SR)) > 0)[0]
        clicks[i] = shop.rng.uniform(.5, 1, len(i))
        out += ring(clicks, [(R(3700, 4900), .006, 1)], t) * np.clip(drift(t, .3, .6), 0, 2.5) * R(.2, 1)
    return out


@sound(3, -31, fade=.1)
def marsh_frog():
    """Tock. Like a finger on a hollow post, and there's always another that answers."""
    f = R(960, 1080)
    tock = lambda g: peak(ring(contact(.9, .4), [(g, .07, 1), (g * 1.9, .04, .35), (g * .5, .05, .3)], .16)) 
    return outside(mix((tock(f), 0, 1), (tock(f * R(.9, .97)), R(.5, .8), .4)), 2.2, .35)


@sound(3, -30, fade=.15)
def banjo_frog():
    """Bonk: one loose string plucked in a wet drain."""
    f = R(540, 640)
    pluck = lambda g: peak(ring(contact(1.1, .5), [(g * k * (1 + .002 * k * k), .2 / k ** .7, 1 / k) for k in (1, 2, 3, 4, 5)], .32, .004))
    return outside(mix((pluck(f), 0, 1), (pluck(f * .84), R(.7, 1.1), .35)), 2.2, .4)


@sound(2, -32, fade=.2)
def boobook():
    """Two hoots, the second lower. Mostly breath."""
    def hoot(f, t):
        e = np.sin(np.linspace(0, np.pi, samples(t))) ** .8
        tone = np.sin(2 * np.pi * np.cumsum(f * curve(t, [(0, .9), (.05, 1.03), (t, .93)]) * drift(t, 25, .006)) / SR)
        air = band(noise(t), f * .8, f * 1.3, 1)
        return (tone + tone ** 2 * .2 + peak(air) * .5) * e
    f = R(440, 480)
    return outside(mix((hoot(f, .2), 0, .85), (hoot(f * .8, .27), .3, 1)), 3.5, .55)


@sound(2, -32, fade=.15)
def whipbird():
    """A long thin whistle that cracks. Always on the other side of the gully."""
    t = R(1., 1.3)
    f = np.concatenate([np.full(samples(t), R(2000, 2200)), np.geomspace(1100, 5200, samples(.055))])
    e = np.concatenate([np.linspace(.02, .45, samples(t)) ** 1.3, np.hanning(samples(.055)) * 1.6])
    x = np.sin(2 * np.pi * np.cumsum(f * drift(t + .055, 30, .003)[:len(f)] if len(f) <= samples(t + .055) else f) / SR) * e
    return outside(x + band(noise(len(x) / SR), 1800, 4500, 1)[:len(x)] * e * .25, 4, .4)


# Menus: a road sign, the post it's on, and the pad of paper on the counter.

@sound(6, -38)
def tick():
    """A fingernail on tin."""
    return ring(contact(.14, .4), body(R(1050, 1500), .016, SHEET[:6], .5, .4), .06, .03)


@sound(5, -29)
def press():
    """The sign knocked against its post."""
    return mix((tin(R(380, 470), .05, contact(.5, .4)), 0, .5), (board(.5, R(260, 320)), 0, 1))


@sound(4, -31)
def back():
    """And let go, so it rattles."""
    return mix((board(.4, R(190, 230)), 0, 1), (tin(R(290, 340), .07, contact(.8, .5)), R(.03, .045), .4), (tin(R(290, 340), .05, contact(.6, .5)), R(.085, .11), .2))


def page(t, way):
    bend = band(noise(t), 700, 5200, 1) * curve(t, [(0, 0), (t * (.3 if way else .6), 1), (t, 0)]) * drift(t, 70, .5)
    crackles = many(t, 170, lambda: leaf((1800, 5200), (1, 4)), power=2)[:samples(t)]
    return mix((peak(bend), 0, .7), (peak(crackles), 0, .6))


@sound(4, -32)
def open_up():
    return mix((page(R(.16, .2), True), 0, 1), (board(.2, 300), .13, .3))


@sound(4, -33)
def shut():
    return mix((page(R(.12, .15), False), 0, .8), (board(.4, R(230, 270)), .11, .6))


@sound(3, -28)
def cant():
    """A drawer that's locked: it moves a little, and stops."""
    k = lambda: mix((peak(ring(contact(2.6, .5), body(R(130, 155), .035, BOX, .6, .5), .12)), 0, 1), (peak(ring(contact(.3, .5), [(R(900, 1100), .015, 1)], .05)), .004, .25))
    return mix((k(), 0, 1), (k(), R(.085, .1), .7))


@sound(6, -38)
def pencil():
    """One stroke of a carpenter's pencil. It's for drawing plans, and for anyone talking."""
    t = R(.035, .06)
    grain = band(noise(t) * np.abs(low(noise(t), 900)) ** .7, R(1500, 2000), R(4200, 5600), 1) * np.hanning(samples(t)) ** .6
    return mix((peak(grain), 0, 1), (ring(contact(.6, .3), body(R(420, 600), .012, PLANK[:3], .7), .04), 0, .7))


@sound(3, -33)
def rub_out():
    return mix(*[(peak(band(noise(.09), 350, 1900, 1) * np.hanning(samples(.09)) * drift(.09, 90, .5)), i * R(.1, .12), 1 - i * .2) for i in range(3)])


@sound(3, -26)
def knock():
    """Someone's here."""
    f = R(170, 200)
    return mix(*[(board(.8, f * vary(1, .03)), at, g) for at, g in ((0, .8), (R(.13, .15), 1), (R(.3, .33), .75))])


@sound(3, -29)
def buzz():
    """A phone going off on a timber table, twice: a little motor, and the case chattering on the boards."""
    def once():
        t = R(.17, .19)
        f = R(158, 172) * drift(t, 9, .02)
        turns = 2 * np.pi * np.cumsum(f) / SR
        motor = sum(np.sin(turns * n + n) * a for n, a in ((1, .6), (2, 1), (3, .7), (4, .35), (5, .2)))
        chatter = band(noise(t), 700, 2600, 1) * np.maximum(np.sin(turns), 0) ** 3
        return (motor + peak(chatter) * .7) * np.minimum(1, np.minimum(np.arange(samples(t)) / samples(.012), (samples(t) - np.arange(samples(t))) / samples(.03)))
    return mix((peak(once()), 0, 1), (peak(once()), .3, .85))


# The fryer.

def bubble():
    """One small bubble bursting in hot oil: a quick rising chirp, gone in a few milliseconds."""
    t = R(.004, .012)
    f = np.geomspace(R(1400, 3200), R(3500, 7000), samples(t))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-np.arange(samples(t)) / samples(t) * 4)


@loop(-33, .4, top=9000)
def fry():
    """A basket down in the oil: a soft hiss under lots of little pops. The game bends it lower and quieter as the oil calms."""
    t = 4.4
    bed = band(noise(t), 1800, 7500, 2) * drift(t, 3, .25)
    pops = many(t, 140 * drift(t, 2, .3), bubble, power=2.6)[:samples(t)]
    spits = many(t, 9, lambda: chip((2500, 6500), .006, .05), power=2)[:samples(t)]
    return peak(bed) * .32 + peak(pops) * .9 + peak(spits) * .35


@sound(3, -24, fade=.25)
def plunge():
    """A basket of cold food into hot oil: a burst of hiss that falls away into bubbling, and the wire knocking the side."""
    t = R(.7, .9)
    hiss = band(noise(t), 1500, 9000, 2) * curve(t, [(0, 0), (.012, 1), (.15, .55), (t, 0)], 1.6) * drift(t, 25, .3)
    pops = many(t, 260 * curve(t, [(0, 1), (t, .2)]), bubble, power=2.4)[:samples(t)]
    return mix((peak(hiss), 0, 1), (peak(pops), .02, .45), (tin(R(900, 1100), .05, contact(.4, .5)), 0, .25))


@sound(3, -26, fade=.1)
def basket():
    """A wire basket given a shake: it rattles against its hook a few times, each softer."""
    f = R(1000, 1300)
    knocks = [(tin(f * vary(1, .08), .04, contact(.35, .5)), i * R(.045, .065), .9 ** i * R(.6, 1)) for i in range(int(R(5, 7.99)))]
    return mix(*knocks, (peak(band(noise(.3), 2500, 7000, 1) * curve(.3, [(0, 1), (.3, 0)], 2)), 0, .15))


@loop(-27, .05, top=8000, drive=1.1)
def smoke_alarm():
    """A kitchen smoke alarm: rounder and lower than a piezo, a sine near 1.2 kHz with a little second harmonic and soft edges.
    Three beeps with longer gaps between (0.15, 0.3 and 0.6 s), starting part way through the long one so the loop's seam
    falls in silence."""
    f = 1200
    def beep():
        n = samples(.15)
        s = np.arange(n) / SR
        edge = np.minimum(np.minimum(s / .012, (n / SR - s) / .012), 1)
        edge = np.sin(edge * np.pi / 2) ** 2
        return (np.sin(2 * np.pi * f * s) + .18 * np.sin(4 * np.pi * f * s)) * edge
    t = 1.5 + .05
    return mix((silence(t), 0, 0), (beep(), .3, 1), (beep(), .6, 1), (beep(), 1.05, 1))


# Down the mine.

@sound(4, -29, fade=.4, top=7000)
def drip():
    """One drop off the roof of a tunnel into a shallow puddle: a round plink that bends up as its bubble closes, then the same
    again off the rock a few times, each duller and softer."""
    t = .13
    s = np.arange(samples(t)) / SR
    f = R(620, 1050)
    plink = np.sin(2 * np.pi * np.cumsum(f * (1 + R(.5, .8) * (1 - np.exp(-s * 30)))) / SR) * np.exp(-s * R(38, 55)) * np.minimum(s / .002, 1)
    tap = band(noise(.02), 1500, 5000, 1) * np.exp(-np.arange(samples(.02)) / SR * 260)
    drop = mix((peak(plink), .006, 1), (peak(tap), 0, .18))
    wall = R(.055, .09)
    back = [(low(drop, 2600 / (1 + i * .5), 1), wall * (i + 1) * vary(1, .12), .34 * .62 ** i) for i in range(7)]
    return mix((drop, 0, 1), *back)


@sound(4, -21, fade=.2)
def wheel():
    """The old winding wheel given a push: its axle creaks round in dry timber, a ratchet drops, and the rope takes the weight."""
    t = R(.5, .62)
    axle = creak(t, curve(t, [(0, 20), (t * .45, 64), (t, 26)]), R(250, 310), .04, BOX) * curve(t + .06, [(0, .4), (.12, 1), (t, .2)])
    pawl = ring(contact(.5, .4), [(R(620, 760), .07, .5), (R(1500, 1800), .05, .35)], .16)
    rope = band(noise(t), 300, 1400, 1) * curve(t, [(0, 0), (.15, 1), (t, 0)])
    return outside(mix((peak(axle), 0, .9), (peak(pawl), t * .8, .5), (peak(rope), 0, .1), (thump(R(70, 84), .12, .4), .02, .4)), 1.5)


@sound(2, -19, fade=.3)
def ore_cart():
    """An ore cart let go down its rails: iron wheels rumbling up to speed, over a joint, and another sooner."""
    t = 1.5
    rolls = band(noise(t), 90, 620, 1) * curve(t, [(0, .1), (.5, .7), (1., 1), (t, 0)])
    sings = ring(noise(t) * curve(t, [(0, 0), (.6, .4), (1.1, 1), (t, 0)]), [(R(1050, 1200), .09, .5), (R(2300, 2600), .06, .3)], .1)
    joints = [(mix((thump(R(92, 110), .07, .4), 0, 1), (ring(contact(.4, .4), body(R(900, 1200), .06, LUMP, .5), .14), 0, .5)), at, g)
              for at, g in ((.12, .5), (.2, .4), (.62, .8), (.69, .7), (1.0, 1), (1.05, .9))]
    return outside(mix((peak(rolls), 0, .5), (peak(sings), 0, .12), (peak(mix(*joints)), 0, .8)), 1.4)


# New Year's Eve, heard from the stop with the town a way off.

@sound(3, -34, fade=.3, top=6000)
def rocket():
    """One going up: a thin hiss climbing away, with a bit of a whistle in it."""
    t = R(.8, 1.)
    s = np.arange(samples(t)) / SR
    f = np.linspace(R(900, 1100), R(1900, 2400), len(s))
    whistle = np.sin(2 * np.pi * np.cumsum(f * drift(t, 9, .02)) / SR) * drift(t, 30, .3)
    hiss = band(noise(t), 1200, 5200, 1) * drift(t, 24, .4)
    shape = curve(t, [(0, 0), (.06, 1), (t * .6, .5), (t, 0)], 1.4)
    return outside((peak(hiss) + peak(whistle) * .3) * shape, 1.6, .4)


@sound(5, -25, fade=.8, top=7000)
def firework():
    """A burst: a soft boom rolling off the hills, then the crackle of sparks going out."""
    t = R(1.8, 2.4)
    boom = thump(R(52, 74), R(.35, .5), .5, .9)
    push = low(noise(.5), 420, 2) * np.exp(-np.arange(samples(.5)) / SR * 11)
    roll = low(noise(t), 170, 2) * curve(t, [(0, 0), (.1, 1), (t * .4, .35), (t, 0)], 1.5) * np.clip(drift(t, 4, .5), 0, 2)
    crackle = many(t, curve(t, [(0, 0), (.25, 70), (t * .5, 40), (t, 0)]), lambda: chip((1500, 4200), .012, .1), power=2.4)
    return outside(mix((peak(boom), 0, 1), (peak(push), 0, .55), (peak(roll), .03, .4), (peak(crackle), .22, .16)), 1.8, .35)


# Saving them.

def loudness(x, rate):
    """About how loud it seems at its loudest, in decibels: the ear misses the low end and takes a moment to notice."""
    n = len(x)
    f = np.fft.rfftfreq(n * 2, 1 / rate)
    a = 12194 ** 2 * f ** 4 / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2)) * 1.26
    heard = np.fft.irfft(np.fft.rfft(x, n * 2) * a)[:n + int(.05 * rate)]
    w = int(.05 * rate)
    return 10 * np.log10(np.convolve(heard ** 2, np.ones(w) / w).max() + 1e-12)


# On good speakers the low end is all there, so a thump mustn't be much bigger than it seems on small ones.
MOST_BASS = 8


def fullness(x, rate):
    """Its loudest moment in decibels, with everything good speakers would play."""
    w = int(.05 * rate)
    heard = sosfilt(butter(2, 60, 'high', fs=rate, output='sos'), np.r_[x, np.zeros(w)])
    return 10 * np.log10(np.convolve(heard ** 2, np.ones(w) / w).max() + 1e-12)


def save(x, path, loud, most_bass=MOST_BASS):
    x = x * 10 ** (min(loud - loudness(x, OUT), loud + most_bass - fullness(x, OUT)) / 20)
    # Nothing goes over the top. What little does is leaned on instead.
    x = np.where(np.abs(x) > .7, np.sign(x) * (.7 + .27 * np.tanh((np.abs(x) - .7) / .27)), x)
    part = path + '.wav'
    with wave.open(part, 'wb') as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(OUT)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', part, '-c:a', 'libvorbis', '-q:a', '5', '-map_metadata', '-1', path + '.ogg'], check=True)
    os.remove(part)
    return x


def main(to, only):
    os.makedirs(to, exist_ok=True)
    for name, (make, takes, loud, how) in ALL.items():
        if only and name not in only:
            continue
        for i in range(takes):
            # Its own luck, so changing one sound never changes another.
            seed(crc32(f'{name} {i}'.encode()))
            x = save(finish(make(), **how), f'{to}/{name}-{i + 1}', loud)
        print(f'{name:14} {takes} takes, {len(x) / OUT:.2f} s, peak {np.abs(x).max():.2f}')
    for name, (make, loud, overlap, how) in LOOPS.items():
        if only and name not in only:
            continue
        seed(crc32(name.encode()))
        x = round_again(make(), overlap)
        # Worn down three times over, so the filters have settled by the middle one, and that one joins up with itself.
        n = len(x) // 3 * 3
        y = resample_poly(worn(np.tile(x[:n], 3), **{k: v for k, v in how.items() if k != 'fade'}), OUT, SR)
        x = save(y[n * OUT // SR:2 * n * OUT // SR], f'{to}/{name}', loud, most_bass=99)
        print(f'{name:14} loop, {len(x) / OUT:.2f} s, peak {np.abs(x).max():.2f}')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2:])
