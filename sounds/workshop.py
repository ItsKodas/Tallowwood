"""The workshop every sound in the game is made in. Nothing here is recorded and nothing beeps: things are struck, scraped,
poured and shaken, and what you hear is how they ring. Used by make-sounds.py."""
import numpy as np
from scipy.signal import butter, lfilter, sosfilt, sosfiltfilt, resample_poly

SR = 48000
OUT = 32000
rng = np.random.default_rng(1)


def seed(n):
    global rng
    rng = np.random.default_rng(n)


def samples(t):
    return max(int(t * SR), 1)


def silence(t):
    return np.zeros(samples(t))


def noise(t):
    return rng.normal(0, 1, samples(t))


def low(x, f, order=2):
    return sosfilt(butter(order, min(f, SR * .48), 'low', fs=SR, output='sos'), x)


def high(x, f, order=2):
    return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x)


def band(x, a, b, order=2):
    return sosfilt(butter(order, [a, min(b, SR * .48)], 'band', fs=SR, output='sos'), x)


def vary(x, by):
    """The same number, give or take this share of it."""
    return x * (1 + rng.uniform(-by, by))


def mix(*parts):
    """(sound, start in seconds, loudness), one over the other."""
    n = max(samples(at) + len(x) for x, at, _ in parts)
    out = np.zeros(n + 1)
    for x, at, g in parts:
        i = samples(at) if at > 0 else 0
        out[i:i + len(x)] += x * g
    return out


def peak(x, to=1.):
    return x * to / max(np.abs(x).max(), 1e-9)


def curve(t, points, power=1.):
    """Loudness through time, from [(second, level), ...]."""
    s = np.arange(samples(t)) / SR
    return np.interp(s, [p[0] for p in points], [p[1] for p in points]) ** power


def drift(t, rate, depth):
    """Around 1, wandering the way a hand or the wind does. rate is how often it changes its mind."""
    n = samples(t)
    knots = max(int(t * rate) + 3, 4)
    from scipy.interpolate import CubicSpline
    s = CubicSpline(np.linspace(0, 1, knots), rng.normal(0, 1, knots))(np.linspace(0, 1, n))
    return np.clip(1 + depth * s, 0.02, None)


# Striking things.

def contact(ms, rough=.25):
    """What a hit puts in: a push as long as the two things touch. Hard things touch for less, so they ring brighter.
    rough is the splintering and scraping while they do."""
    n = max(int(ms / 1000 * SR), 3)
    push = np.sin(np.pi * np.arange(n) / n) ** 1.5
    tail = noise(ms / 1000 * 3)
    grit = tail * np.exp(-np.arange(len(tail)) / (n * .9)) * rough
    grit[:n] += push
    return grit / np.sqrt(n)


def ring(hit, modes, t, spread=.02, uneven=.35):
    """Rings a body with a hit. modes are (Hz, seconds to die away by 60 dB, loudness). Each is knocked off by spread, and its
    loudness by uneven, because nobody strikes the same place twice."""
    x = np.zeros(samples(t))
    x[:min(len(hit), len(x))] = hit[:len(x)]
    out = np.zeros_like(x)
    for f, die, a in modes:
        f = vary(f, spread)
        if f > SR * .45:
            continue
        r = 10 ** (-3 / (vary(die, uneven * .5) * SR))
        w = 2 * np.pi * f / SR
        out += lfilter([a * vary(1, uneven) * (1 - r) ** .5], [1, -2 * r * np.cos(w), r * r], x)
    return out


def body(f, die, ratios, tilt=1., damp=.6):
    """Modes for ring(): the lowest, and the rest as multiples. Higher ones are quieter (tilt) and die sooner (damp)."""
    return [(f * k, die / k ** damp, 1 / k ** tilt) for k in ratios]


PLANK = (1, 2.76, 5.4, 8.93, 13.3)
BOX = (1, 1.47, 1.94, 2.6, 3.17, 4.1, 5.3)
LUMP = (1, 1.36, 1.71, 2.18, 2.63, 3.4, 4.45)
SHEET = (1, 1.28, 1.61, 2.07, 2.52, 2.97, 3.46, 4.2, 5.13, 6.02, 7.3, 8.8)


def thump(f, die, drop=.35, t=.3):
    """Something heavy meeting the ground. It sags in pitch as it gives."""
    s = np.arange(samples(t)) / SR
    phase = 2 * np.pi * f * (s + drop * die * (1 - np.exp(-s / (die * .35))))
    return np.sin(phase) * np.exp(-s * 5 / die) * np.minimum(s / .0025, 1)


# Lots of little things.

def many(t, rate, grain, level=None, power=2.2):
    """Grains at random times. rate is how many a second, as a number or a curve through time. Most are tiny and a few aren't."""
    n = samples(t)
    r = np.full(n, float(rate)) if np.isscalar(rate) else np.asarray(rate, float)[:n]
    when = np.nonzero(rng.random(len(r)) < r / SR)[0]
    out = np.zeros(n + samples(.4))
    for i in when:
        g = grain()
        g = g[:len(out) - i]
        out[i:i + len(g)] += g * rng.random() ** power * (1 if level is None else level[min(i, len(level) - 1)])
    return out


def chip(f=(1800, 5200), die=.02, ms=.12):
    """One bit of gravel, or a splinter."""
    f0 = np.exp(rng.uniform(np.log(f[0]), np.log(f[1])))
    return ring(contact(vary(ms, .5), .5), body(f0, vary(die, .5), LUMP[:4], .7), die * 2.2)


def leaf(f=(2500, 9000), ms=(2, 11)):
    """One dry leaf brushing another."""
    t = rng.uniform(*ms) / 1000
    x = noise(t) * np.hanning(samples(t))
    c = np.exp(rng.uniform(np.log(f[0]), np.log(f[1])))
    return band(x, c * .7, min(c * 1.4, 15000), 1)


def rustle(t, rate, level=None, f=(2500, 9000)):
    return many(t, rate, lambda: leaf(f), level, 1.6)


def snap(f=1400, die=.018):
    """A stick or a fibre letting go: much shorter than a knock, and never quite at one pitch."""
    x = ring(contact(vary(.09, .4), 1.2), body(vary(f, .3), die, (1, 1.83, 2.9, 4.7, 7.1), .35, .3), .07)
    return x + high(noise(.07) * np.exp(-np.arange(samples(.07)) / SR * 420), 2500) * .05


def creak(t, rate, f=420, die=.03, shape=BOX):
    """Stick and slip: timber or a hinge under load. rate is how many slips a second, through time."""
    r = np.broadcast_to(np.asarray(rate, float), samples(t)).copy()
    phase = np.cumsum(r * drift(t, 14, .16)) / SR
    slips = np.nonzero(np.diff(np.floor(phase)) > 0)[0]
    x = np.zeros(samples(t))
    for i in slips:
        c = contact(vary(.35, .4), .5) * rng.uniform(.4, 1)
        x[i:i + len(c)] += c[:len(x) - i]
    return ring(x, body(f, die, shape, .55, .4), t + .06, .0, .5)


# Where it happens, and what it's heard on.

def outside(x, much=1., far=0.):
    """Open ground with trees round it: a few soft slaps off trunks, and a little haze. No echo, and no room."""
    n = len(x) + samples(.42)
    out = np.zeros(n)
    out[:len(x)] += x
    for _ in range(7):
        d = samples(rng.uniform(.006, .085))
        out[d:d + len(x)] += low(x, rng.uniform(1300, 3800), 1) * rng.uniform(.03, .11) * much * rng.choice([-1, 1])
    haze = low(high(noise(.38), 250), 2400) * np.exp(-np.arange(samples(.38)) / SR * 17)
    from scipy.signal import fftconvolve
    out[:len(x) + len(haze) - 1] += fftconvolve(x, haze)[:n] * .0035 * much
    if far:
        out = low(out, 9000 * (1 - far) + 900, 1)
    return out


def worn(x, drive=1.3, top=10500, floor=40):
    """Everything's heard off the same worn tape, at the size of the game's pixels: it leans on the loud parts, the very top's
    gone, and it's a touch uneven. This is what makes them belong together."""
    x = peak(x)
    x = np.tanh(x * drive + .06) - np.tanh(.06)
    x = low(high(x, floor, 1), top, 2)
    return x


def finish(x, level=-3., fade=.02, drive=1.3, top=10500, floor=40):
    """Ready to save, at OUT samples a second."""
    x = worn(x, drive, top, floor)
    quiet = np.nonzero(np.abs(x) > .0022 * np.abs(x).max())[0]
    x = x[max(quiet[0] - 24, 0):quiet[-1] + 1]
    n = min(samples(fade), len(x) // 3)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    x[:12] *= np.linspace(0, 1, 12)
    return peak(resample_poly(x, OUT, SR), 10 ** (level / 20))


def round_again(x, overlap=.5):
    """A loop with no seam: its end is blended into its start. x is this much longer than the loop."""
    n = samples(overlap)
    body_, tail = x[:-n].copy(), x[-n:]
    a = np.linspace(0, np.pi / 2, n)
    body_[:n] = body_[:n] * np.sin(a) + tail * np.cos(a)
    return body_
