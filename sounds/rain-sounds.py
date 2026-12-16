"""Makes the rain sounds for game/sounds: light and heavy rain, a storm's wind, and thunder. Run it with the folder to put them in:

    python rain-sounds.py path/to/game/sounds [name ...]

Split from the owner's make-sounds.py, which makes every other sound. Only the few workshop tools these need are copied here,
unchanged, so each sound comes out the same from either."""
import os
import subprocess
import sys
import wave
from zlib import crc32

import numpy as np
from scipy.signal import butter, sosfilt, resample_poly

SR = 48000
OUT = 32000
rng = np.random.default_rng(1)

# {name: (recipe, takes, how loud, settings for finish())}
ALL = {}
LOOPS = {}


def seed(n):
    global rng
    rng = np.random.default_rng(n)


def samples(t):
    return max(int(t * SR), 1)


def noise(t):
    return rng.normal(0, 1, samples(t))


def low(x, f, order=2):
    return sosfilt(butter(order, min(f, SR * .48), 'low', fs=SR, output='sos'), x)


def high(x, f, order=2):
    return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x)


def band(x, a, b, order=2):
    return sosfilt(butter(order, [a, min(b, SR * .48)], 'band', fs=SR, output='sos'), x)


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


def thump(f, die, drop=.35, t=.3):
    """Something heavy meeting the ground. It sags in pitch as it gives."""
    s = np.arange(samples(t)) / SR
    phase = 2 * np.pi * f * (s + drop * die * (1 - np.exp(-s / (die * .35))))
    return np.sin(phase) * np.exp(-s * 5 / die) * np.minimum(s / .0025, 1)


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


def leaf(f=(2500, 9000), ms=(2, 11)):
    """One dry leaf brushing another."""
    t = rng.uniform(*ms) / 1000
    x = noise(t) * np.hanning(samples(t))
    c = np.exp(rng.uniform(np.log(f[0]), np.log(f[1])))
    return band(x, c * .7, min(c * 1.4, 15000), 1)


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
    return rng.uniform(a, b)


# Weather.

def drops(t, rate, f=(1400, 5200)):
    """Rain landing on leaves, tin and the ground: each one a tiny tick, most of them far off."""
    return many(t, rate, lambda: leaf(f, (1, 4)), power=2.6)[:samples(t)]


@loop(-38, 2., top=8000)
def rain_light():
    """A soft hiss in the gums, with drops picked out of it, and it comes and goes."""
    t = 14
    gust = np.clip(drift(t, .3, .25), .5, 1.6)
    hiss = band(noise(t), 1500, 6500, 1) * gust
    return peak(hiss) * .55 + peak(drops(t, 90)) * .6


@loop(-33, 2., top=7500)
def rain_heavy():
    """Coming down hard: a roar on every leaf and roof, drops thick enough to run together, and water in the low end."""
    t = 14
    gust = np.clip(drift(t, .4, .3), .5, 1.8)
    roar = band(noise(t), 700, 5200, 1) * gust
    body_ = band(noise(t), 160, 650, 1) * gust ** 1.3
    return peak(roar) * .8 + peak(body_) * .35 + peak(drops(t, 600, (900, 4500))) * .45


@loop(-36, 3., top=5000, floor=50)
def wind():
    """A storm's wind: pushing through the trees in long gusts, and moaning low round anything in its way."""
    t = 18
    gust = np.clip(drift(t, .22, .6), .1, 2.4)
    push = band(noise(t), 260, 1800, 1) * gust ** 1.8
    moan = band(noise(t), R(180, 220), R(240, 290), 2) * np.clip(drift(t, .3, .7), 0, 2.5) ** 2
    return peak(push) + peak(moan) * .35


@sound(3, -20, fade=1.2)
def thunder():
    """A crack overhead, then the rumble rolling away across the hills: a few low booms, one after another, softening."""
    t = R(4., 7.)
    crack = high(noise(.35), 900) * np.exp(-np.arange(samples(.35)) / SR * 14) * drift(.35, 120, .8)
    rumble = low(noise(t), 140, 2) * curve(t, [(0, 0), (.08, 1), (t * .35, .7), (t, 0)], 1.6) * np.clip(drift(t, 3, .7), 0, 3)
    booms = [(thump(R(38, 52), R(.6, 1.1), .5, 1.4), at, g) for at, g in zip(np.cumsum([R(.05, .2)] + [R(.4, 1.2) for _ in range(3)]), (1, .7, .5, .3))]
    return outside(mix((peak(rumble), 0, 1), (peak(mix(*booms)), 0, .8), (peak(crack), 0, R(.4, .7))), 1.5, .2)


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
