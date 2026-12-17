"""Tallowwood branding mockups: banner logos, a loading screen and the game icon, in the game's palette and pixel look."""
import math, re, sys
import numpy as np
from PIL import Image

HERE = sys.argv[1]
OUT = sys.argv[2]

def C(h):
    h = h.lstrip('#'); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32


class Pic:
    def __init__(s, w, h, bg=None):
        s.w, s.h = w, h
        s.a = np.zeros((h, w, 3), np.uint8)
        if bg: s.a[:, :] = C(bg)

    def put(s, x, y, col):
        if 0 <= x < s.w and 0 <= y < s.h: s.a[y, x] = C(col) if isinstance(col, str) else col

    def rect(s, x, y, w, h, col):
        for yy in range(y, y + h):
            for xx in range(x, x + w): s.put(xx, yy, col)

    def mask(s, m, x, y, col):
        ys, xs = np.nonzero(m)
        for yy, xx in zip(ys, xs): s.put(x + xx, y + yy, col)

    def paste(s, o, x, y, key=None):
        for yy in range(o.h):
            for xx in range(o.w):
                c = tuple(o.a[yy, xx])
                if key is not None and c == key: continue
                s.put(x + xx, y + yy, c)

    def image(s, scale):
        return Image.fromarray(s.a).resize((s.w * scale, s.h * scale), Image.NEAREST)


def ramp(cols, t, x, y):
    """A dithered mix along a list of colours, t from 0 to 1."""
    t = min(max(t, 0.0), 0.9999) * (len(cols) - 1)
    i = int(t); f = t - i
    return cols[i + 1] if f > BAYER[y % 4, x % 4] else cols[i]


# ---------- The game's own small letters ----------
def load_font():
    src = open(f'{HERE}/pixel_font.gd', encoding='utf8').read()
    glyphs = {}
    for letters, rows in re.findall(r'\["((?:[^"\\]|\\.)*)", """\n(.*?)"""\]', src, re.S):
        letters = letters.replace('\\"', '"')
        lines = rows.split('\n')
        cols = [ln.split(' ') for ln in lines]
        for i, ch in enumerate(letters):
            glyphs[ch] = [c[i] for c in cols]
    return glyphs

FONT = load_font()

def words(p, text, x, y, col, centre=False):
    w = words_width(text)
    if centre: x -= w // 2
    for ch in text:
        if ch == ' ': x += 3; continue
        g = FONT.get(ch)
        if g is None: x += 4; continue
        # lowercase rows include 2 below the line and 2 above for ascenders; capitals have 7 rows
        top = y
        for r, row in enumerate(g):
            for c, d in enumerate(row):
                if d == '#': p.put(x + c, top + r, col)
        x += len(g[0]) + 1
    return x

def words_width(text):
    w = 0
    for ch in text:
        if ch == ' ': w += 3; continue
        g = FONT.get(ch); w += (len(g[0]) if g else 3) + 1
    return w - 1


# ---------- The big wordmark ----------
BIG = {
'T': ["##########", "##########", "....##....", "....##....", "....##....", "....##....", "....##....", "....##....", "....##....", "....##...."],
'A': ["..####..", ".######.", "###..###", "##....##", "##....##", "########", "########", "##....##", "##....##", "##....##"],
'L': ["##......"] * 8 + ["########", "########"],
'O': ["..####..", ".######.", "###..###", "##....##", "##....##", "##....##", "##....##", "###..###", ".######.", "..####.."],
'W': ["##......##", "##..##..##", "##..##..##", "##..##..##", "##..##..##", "##..##..##", "##..##..##", "###.##.###", ".########.", "..##..##.."],
'D': ["######..", "#######.", "##...###", "##....##", "##....##", "##....##", "##....##", "##...###", "#######.", "######.."],
}

def wordmark_mask(word="TALLOWWOOD", cell=2, gap=2, ww_gap=3, split=None):
    """Ink for the whole word, in chunky pixels, plus which letters each column belongs to."""
    parts, x = [], 0
    for i, ch in enumerate(word):
        g = BIG[ch]
        parts.append((x, g, i))
        x += len(g[0])
        if i < len(word) - 1:
            x += ww_gap if (ch == 'W' and word[i + 1] == 'W') else gap
    m = np.zeros((10 * cell, x * cell), bool)
    owner = np.full((10 * cell, x * cell), -1)
    for gx, g, i in parts:
        for r, row in enumerate(g):
            for c, d in enumerate(row):
                if d == '#':
                    m[r * cell:(r + 1) * cell, (gx + c) * cell:(gx + c + 1) * cell] = True
                    owner[r * cell:(r + 1) * cell, (gx + c) * cell:(gx + c + 1) * cell] = i
    return m, owner


def grow(m, n=1, diag=True):
    out = m.copy()
    for _ in range(n):
        g = out.copy()
        g[1:, :] |= out[:-1, :]; g[:-1, :] |= out[1:, :]; g[:, 1:] |= out[:, :-1]; g[:, :-1] |= out[:, 1:]
        if diag:
            g[1:, 1:] |= out[:-1, :-1]; g[:-1, :-1] |= out[1:, 1:]; g[1:, :-1] |= out[:-1, 1:]; g[:-1, 1:] |= out[1:, :-1]
        out = g
    return out


def lettering(m, fills, outline="17131f", shadow="2f2848", drop=2, light=None, owner=None, fills2=None, split_at=None):
    """Letters with a dithered gradient, a lit top edge, a dark outline and a drop shadow under them."""
    h, w = m.shape
    pad = 2
    P = Pic(w + pad * 2, h + pad * 2 + drop, None)
    key = (1, 2, 3); P.a[:, :] = key
    ring = grow(m, 1)
    big = np.zeros((P.h, P.w), bool); big[pad:pad + h, pad:pad + w] = ring
    sh = np.zeros_like(big); sh[drop:, :] = big[:-drop, :]
    sh |= np.roll(sh, 0, 0)
    P.mask(sh & ~big, 0, 0, shadow)
    P.mask(big, 0, 0, outline)
    for y in range(h):
        for x in range(w):
            if not m[y, x]: continue
            cols = fills
            if owner is not None and split_at is not None and owner[y, x] >= split_at: cols = fills2
            c = ramp(cols, y / (h - 1), x, y)
            above = y == 0 or not m[y - 1, x]
            if above and light: c = light if not (owner is not None and split_at is not None and owner[y, x] >= split_at) else cols[0]
            P.put(x + pad, y + pad, c)
    return P, key


SUNSET = ["fff3c4", "fdd97a", "fbb54a", "f58f34", "e8662c", "c4432b"]
LAMP = ["fff3c4", "fdd97a", "fbb54a", "f58f34", "e8662c"]
CREAM = ["fbf3e2", "ded0bb", "b39d8c"]
TIMBER_INK = ["fbf3e2", "f2d0a2", "e5ae7c"]


# ---------- Dusk sky and the real skyline ----------
SKY = ["1c2450", "2e4077", "584b7a", "7a5286", "a65f80", "cf7a78", "eea07c", "fbb54a"]

def sky(p, top=0, bottom=None, cols=SKY):
    bottom = bottom or p.h
    for y in range(top, bottom):
        for x in range(p.w):
            p.put(x, y, ramp(cols, (y - top) / max(1, bottom - top - 1), x, y))


def load_peaks():
    src = open(f'{HERE}/peaks.gd', encoding='utf8').read()
    layers = []
    for m in re.finditer(r'\{"name": "(.*?)",.*?"top": \[(.*?)\]\]', src, re.S):
        pts = [tuple(map(float, q)) for q in re.findall(r'\[(-?[\d.]+), (-?[\d.]+)\]', m.group(2) + ']')]
        layers.append((m.group(1), pts))
    return layers

PEAKS = load_peaks()
SILHOUETTE = {"far ranges": "776794", "near ranges": "6a5a88", "Beerwah": "584b7a", "Coonowrin": "4f4373",
              "valley": "40375f", "end hills": "3a3157", "Tibrogargan": "2f2848", "middle hill": "2a2440", "plain": "221c33"}

def skyline(p, ground, scale, shift=0):
    """The Glass House Mountains, from the outlines traced from the owner's photo. Flat dusk silhouettes."""
    for name, pts in PEAKS:
        col = SILHOUETTE.get(name)
        if not col: continue
        def at(px):
            # height of this layer's outline at photo x, or None outside it
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                if x0 <= px <= x1: return y0 + (y1 - y0) * (px - x0) / max(1e-6, x1 - x0)
            return None
        for x in range(p.w):
            px = (x + shift) / scale
            y = at(px)
            if y is None: continue
            yy = int(round(ground - (222 - y) * scale))
            for k in range(max(0, yy), p.h): p.put(x, k, col)


def gum(p, x, base, height, col="17131f", lean=0, seed=1):
    """A tall straight gum: a pale-barked trunk with clumps of leaves near the top."""
    rng = np.random.default_rng(seed)
    trunk = max(2, height // 30)
    fork = base - int(height * 0.52)
    for y in range(base - fork):
        xx = x + int(lean * y / height)
        for t in range(trunk): p.put(xx + t, base - y, col)
    top = (x + int(lean * 0.6), fork)
    # limbs climb steeply from the fork; leaves hang in loose clumps all through the upper part (a gum, not an acacia)
    for ang_off, frac in [(-0.6, 0.3), (-0.28, 0.42), (0.0, 0.46), (0.3, 0.4), (0.62, 0.28)]:
        ang = -math.pi / 2 + ang_off + rng.uniform(-0.08, 0.08)
        ln = height * frac
        ex, ey = top[0] + math.cos(ang) * ln, top[1] + math.sin(ang) * ln
        for s_ in range(int(ln)):
            p.put(int(top[0] + (ex - top[0]) * s_ / ln), int(top[1] + (ey - top[1]) * s_ / ln), col)
        for c in range(7):
            along = rng.uniform(0.45, 1.05)
            cx = top[0] + (ex - top[0]) * along + rng.uniform(-height * 0.05, height * 0.05)
            cy = top[1] + (ey - top[1]) * along + rng.uniform(-height * 0.04, height * 0.04)
            r = max(1.5, height * rng.uniform(0.025, 0.045))
            for yy in range(-int(r) - 1, int(r) + 2):
                for xx in range(-int(r * 1.3) - 1, int(r * 1.3) + 2):
                    d = (xx / (r * 1.3)) ** 2 + (yy / r) ** 2
                    if d <= 1 and (d < 0.55 or BAYER[int(cy + yy) % 4, int(cx + xx) % 4] < 0.55):
                        p.put(int(cx + xx), int(cy + yy), col)


def backdrop(w=480, h=270, ground=212, trees=True):
    p = Pic(w, h)
    sky(p, 0, ground)
    skyline(p, ground, scale=w / 1070 * 1.0)
    p.rect(0, ground + 6, w, h - ground - 6, "17131f")
    if trees:
        for (x, hh, ln, sd) in [(10, 150, -3, 3), (34, 104, 3, 5), (466, 156, 4, 7), (444, 96, -3, 9)]:
            gum(p, x, h - 8, hh, "17131f", ln, sd)
    return p


# ---------- Banner options ----------
def banner_sunset():
    m, _ = wordmark_mask()
    L, key = lettering(m, SUNSET, light="fff3c4")
    return L, key


def banner_timber():
    m, _ = wordmark_mask(cell=2)
    h, w = m.shape
    padx, pady = 10, 9
    P = Pic(w + padx * 2, h + pady * 2 + 14)
    key = (1, 2, 3); P.a[:, :] = key
    top = 12
    bw, bh = w + padx * 2, h + pady * 2
    # posts and chains
    for px in (16, bw - 18):
        P.rect(px, 0, 2, top, "5e4a45")
    # the plank: tallowwood is a yellow-brown timber, with fine grain
    grain = ["c06c43", "a15236", "c06c43", "d58c5a", "c06c43", "a15236"]
    rng = np.random.default_rng(4)
    streaks = [(rng.integers(0, bh), rng.integers(0, bw), rng.integers(10, 60)) for _ in range(40)]
    for y in range(bh):
        for x in range(bw):
            c = "c06c43" if (y // 3) % 2 == 0 else "b45f28"
            P.put(x, top + y, c)
    for (sy, sx, ln) in streaks:
        for k in range(ln): P.put(sx + k, top + sy, "a15236")
    for x in range(bw):
        P.put(x, top, "e5ae7c"); P.put(x, top + bh - 1, "5c2c2a"); P.put(x, top + bh - 2, "7f3d2d")
    for y in range(bh):
        P.put(0, top + y, "5c2c2a"); P.put(bw - 1, top + y, "5c2c2a")
    # routed letters: a dark cut, then cream paint
    cut = grow(m, 1)
    P.mask(cut, padx, top + pady + 1, "3d1f26")
    for y in range(h):
        for x in range(w):
            if m[y, x]:
                P.put(padx + x, top + pady + y, ramp(TIMBER_INK, y / (h - 1), x, y))
    # festoon lights along the top edge
    n = 11
    for i in range(n):
        bx = int(8 + (bw - 16) * i / (n - 1))
        sag = int(3 * math.sin(math.pi * ((i % 2) * 0.5 + 0.25)))
        P.put(bx, top - 2, "17131f")
        P.rect(bx - 1, top - 1 + 0, 3, 2, "fdd97a")
        P.put(bx, top - 1, "fff3c4")
    for x in range(4, bw - 4):
        P.put(x, top - 3, "17131f")
    return P, key


def banner_highway():
    m, _ = wordmark_mask(cell=2)
    h, w = m.shape
    padx, pady = 9, 8
    bw, bh = w + padx * 2, h + pady * 2
    P = Pic(bw, bh + 10)
    key = (1, 2, 3); P.a[:, :] = key
    P.rect(0, 0, bw, bh, "17131f")
    P.rect(1, 1, bw - 2, bh - 2, "2c6b4d")
    # the white border inside the sign
    for x in range(3, bw - 3): P.put(x, 3, "fbf3e2"); P.put(x, bh - 4, "fbf3e2")
    for y in range(3, bh - 3): P.put(3, y, "fbf3e2"); P.put(bw - 4, y, "fbf3e2")
    P.mask(m, padx, pady, "fbf3e2")
    for px in (bw // 4, bw * 3 // 4):
        P.rect(px - 1, bh, 3, 10, "5b6a78")
    return P, key


# ---------- Loading bars ----------
def festoon_bar(p, x, y, w, share, n=16):
    """A string of lights that come on one by one."""
    lit = int(round(share * n))
    sag = 6
    pts = []
    for k in range(w + 1):
        t = k / w
        yy = y + int(round(sag * 4 * t * (1 - t)))
        p.put(x + k, yy, "0f0c16" if False else "40375f")
        pts.append(yy)
    for post in (x - 2, x + w + 1):
        p.rect(post, y - 2, 2, 20, "5e4a45")
    for i in range(n):
        t = (i + 0.5) / n
        bx = x + int(t * w)
        by = y + int(round(sag * 4 * t * (1 - t))) + 1
        on = i < lit
        if on:
            # a soft warm glow, dithered, on the dark behind
            for gy in range(-6, 9):
                for gx in range(-7, 8):
                    d = math.hypot(gx, (gy - 2.5) * 1.1)
                    if d < 5.5 and BAYER[(by + gy) % 4, (bx + gx) % 4] < (5.5 - d) / 3.5:
                        p.put(bx + gx, by + gy, "c06c43" if d < 2.8 else ("7f3d2d" if d < 4.2 else "3d1f26"))
        p.rect(bx, by, 1, 1, "17131f")
        body = ["fff3c4", "fdd97a", "fbb54a", "f58f34"] if on else ["776794", "584b7a", "40375f", "2f2848"]
        # a round festoon bulb, 3 across and 5 down
        p.put(bx, by + 1, body[1]); p.rect(bx - 1, by + 2, 3, 1, body[1]); p.put(bx, by + 2, body[0])
        p.rect(bx - 1, by + 3, 3, 1, body[2]); p.rect(bx - 1, by + 4, 3, 1, body[3]); p.put(bx, by + 5, body[3])
    return lit, n


def road_bar(p, x, y, w, share):
    """The old highway: the road ahead is in the dark, the ute's headlights reach along it, and done road glows."""
    H = 13
    p.rect(x, y, w, H, "2f2848")
    p.rect(x, y + H, w, 1, "17131f")
    done = int(round(12 + (w - 46) * share))   # the ute always stays on the road, and stops short of the post
    p.rect(x, y, done, H, "584b7a")
    # gravel edges
    for k in range(0, w, 2):
        p.put(x + k, y, "584b7a" if k > done else "776794"); p.put(x + k + 1, y + H - 1, "584b7a" if k > done else "776794")
    for k in range(4, w - 4, 8):
        p.rect(x + k, y + H // 2, 4, 1, "f2d0a2" if k < done else "40375f")
    # headlight beam ahead of the ute, widening and fading
    for k in range(1, 34):
        for yy in range(1, H - 1):
            if abs(yy - 6) <= k / 5 and BAYER[(y + yy) % 4, (x + k) % 4] < (1 - k / 34) * 0.85:
                if done + 10 + k < w: p.put(x + done + 10 + k, y + yy, "fdd97a" if k < 10 else ("f2d0a2" if k < 18 else "776794"))
    # the ute, side on: tray, cab, window, wheels, a head and tail light
    ux, uy = x + done - 10, y + 2
    p.rect(ux, uy + 3, 19, 4, "d94a3d"); p.rect(ux, uy + 3, 19, 1, "ef8a2c")
    p.rect(ux + 11, uy, 7, 4, "d94a3d"); p.rect(ux + 12, uy + 1, 4, 2, "96bcd0"); p.rect(ux + 11, uy, 7, 1, "ef8a2c")
    p.rect(ux + 1, uy + 2, 9, 1, "8f2a36")
    p.rect(ux + 2, uy + 7, 3, 2, "17131f"); p.rect(ux + 13, uy + 7, 3, 2, "17131f")
    p.put(ux + 18, uy + 4, "fff3c4"); p.put(ux, uy + 4, "c4432b")
    # km post at the end
    px = x + w + 4
    p.rect(px, y - 6, 9, 20, "fbf3e2"); p.rect(px, y - 6, 9, 2, "d94a3d"); p.rect(px, y + 13, 9, 1, "17131f")
    km = max(0, int(round((1 - share) * 9)))
    words(p, str(km), px + 3, y - 2, "17131f")


# ---------- Icons ----------
def icon(kind, s):
    p = Pic(s, s)
    key = (1, 2, 3); p.a[:, :] = key
    r = max(2, s // 6)
    inside = np.zeros((s, s), bool)
    for y in range(s):
        for x in range(s):
            dx = max(0, r - x, x - (s - 1 - r)); dy = max(0, r - y, y - (s - 1 - r))
            inside[y, x] = dx * dx + dy * dy <= r * r
    if kind == 'tree':
        sky_cols = ["40375f", "7a5286", "cf7a78", "eea07c", "fbb54a"]
        for y in range(s):
            for x in range(s):
                if inside[y, x]: p.put(x, y, ramp(sky_cols, y / (s * 0.78), x, y))
        if s == 16:
            # hand-placed for the smallest size
            rows = ["................", "......###.......", ".....#####..##..", ".##...###..####.",
                    ".####...#..####.", ".###.#..#.####..", "..#...#.#.#.....", ".......###......",
                    "....SSSS#SSS....", "...SSSSS#SSSS...", "..SSSSSS#SSSSS..", "..SSSSSS#SSSSS..",
                    "gggggggggggggggg", "gggggggggggggggg", "gggggggggggggggg", "gggggggggggggggg"]
            for y, row in enumerate(rows):
                for x, ch in enumerate(row):
                    if not inside[y, x]: continue
                    if ch == '#': p.put(x, y, "17131f")
                    elif ch == 'S': p.put(x, y, ["fff3c4", "fdd97a", "fdd97a", "fbb54a"][y - 8])
                    elif ch == 'g': p.put(x, y, "221c33")
            return p, key
        u = s / 32.0
        g = int(round(s * 0.78))
        # the sun sits on the horizon right behind the tree, so the tree is lit from behind
        cx, cy, sr = s * 0.5, g, s * 0.3
        for y in range(s):
            for x in range(s):
                if inside[y, x] and y < g and (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= sr * sr:
                    p.put(x, y, ramp(["fff3c4", "fdd97a", "fbb54a"], (y - (cy - sr)) / sr, x, y))
        for y in range(g, s):
            for x in range(s):
                if inside[y, x]: p.put(x, y, "221c33")
        tx, fork = s * 0.5, s * 0.46
        tw = max(1, int(round(u * 1.6)))
        for y in range(int(fork), g):
            lean = (g - y) / (g - fork) * u * 0.8
            for t in range(tw): p.put(int(tx + lean) + t, y, "17131f")
        # limbs up into two droopy clumps and a small top one, with sky between them
        for lx, ly in [(-5, -4.5), (5, -6.5), (1, -9)]:
            for k in range(13):
                p.put(int(tx + u * 0.8 + lx * u * k / 12), int(fork + ly * u * k / 12), "17131f")
        for lx, ly, rx, ry in [(-6, -6, 5.0, 2.8), (6, -8, 5.2, 2.8), (0.5, -11.5, 3.2, 2.0), (-1.5, -4, 2.0, 1.2)]:
            ccx, ccy = tx + u * 0.8 + lx * u, fork + ly * u
            for y in range(s):
                for x in range(s):
                    dx, dy = (x + 0.5 - ccx) / (rx * u), (y + 0.5 - ccy) / (ry * u)
                    # flatter on top, droopy underneath
                    if dy > 0: dy *= 0.85
                    if inside[y, x] and dx * dx + dy * dy <= 1:
                        p.put(x, y, "17131f")
        tree = np.all(p.a == C("17131f"), axis=2)
        for y in range(1, g - 1):
            for x in range(1, s - 1):
                if tree[y, x] and not tree[y + 1, x] and inside[y + 1, x] and y < g - 2 and abs(x - tx) > u * 1.5:
                    p.put(x, y, "7f3d2d")
    elif kind == 'T':
        for y in range(s):
            for x in range(s):
                if inside[y, x]: p.put(x, y, ramp(["1c2450", "2e4077", "584b7a", "7a5286"], y / (s - 1), x, y))
        # big T in sunset letters
        u = s / 16
        m = np.zeros((s, s), bool)
        for y in range(s):
            for x in range(s):
                X, Y = (x + 0.5) / u, (y + 0.5) / u
                if 3 <= X < 13 and 3 <= Y < 6: m[y, x] = True
                if 6.5 <= X < 9.5 and 3 <= Y < 13: m[y, x] = True
        ring = grow(m, max(1, s // 32))
        p.mask(ring & inside, 0, 0, "17131f")
        for y in range(s):
            for x in range(s):
                if m[y, x]:
                    above = y == 0 or not m[y - 1, x]
                    p.put(x, y, "fff3c4" if above else ramp(SUNSET[1:], (y - 3 * u) / (10 * u), x, y))
    elif kind == 'sign':
        for y in range(s):
            for x in range(s):
                if inside[y, x]: p.put(x, y, "17131f")
        b = max(1, s // 16)
        for y in range(b, s - b):
            for x in range(b, s - b):
                if inside[y, x]: p.put(x, y, "2c6b4d")
        u = s / 16
        for y in range(s):
            for x in range(s):
                X, Y = (x + 0.5) / u, (y + 0.5) / u
                if (3.5 <= X < 12.5 and 3.5 <= Y < 6.2) or (6.6 <= X < 9.4 and 3.5 <= Y < 12.5):
                    p.put(x, y, "fbf3e2")
    return p, key


def checker(p, x, y, w, h):
    for yy in range(h):
        for xx in range(w):
            p.put(x + xx, y + yy, "2a2438" if ((xx // 4 + yy // 4) % 2) else "221c33")


# ---------- Put the boards together ----------
def board_banners():
    W, H = 480, 330
    p = Pic(W, H, "17131f")
    words(p, "TALLOWWOOD - BANNER LOGO, THREE WAYS", W // 2, 4, "f7ead7", centre=True)
    opts = [("A  SUNSET LETTERS", banner_sunset), ("STORE THUMBNAIL TEST, A AT 184 X 69", None),
            ("B  ROADHOUSE TIMBER SIGN", banner_timber), ("C  OLD HIGHWAY SIGN", banner_highway)]
    for i, (name, fn) in enumerate(opts):
        bx, by = (i % 2) * 240, 16 + (i // 2) * 156
        if fn is None:
            cap = capsule_test()
            p.paste(cap, bx + 2 + (236 - 184) // 2, by + 10 + 30)
            words(p, "shown 4x, like everything here", bx + 120, by + 116, "776794", centre=True)
            words(p, name, bx + 4, by + 1, "fbb54a")
            continue
        tile = Pic(236, 140)
        sky(tile, 0, 140)
        skyline(tile, 128, scale=236 / 1070)
        tile.rect(0, 131, 236, 9, "17131f")
        L, key = fn()
        tile.paste(L, (236 - L.w) // 2, 30 if fn is not banner_timber else 18, key)
        p.paste(tile, bx + 2, by + 10)
        words(p, name, bx + 4, by + 1, "fbb54a")
    return p


def title_mock(fn=banner_sunset):
    p = backdrop()
    L, key = fn()
    # twice as big on the real title screen
    big = Pic(L.w * 2, L.h * 2); big.a = np.repeat(np.repeat(L.a, 2, 0), 2, 1)
    p.paste(big, (p.w - big.w) // 2, 26, key)
    words(p, "Play", 240, 150, "f7ead7", centre=True)
    words(p, "Co-op", 240, 162, "bfb0c4", centre=True)
    words(p, "Settings", 240, 174, "bfb0c4", centre=True)
    words(p, "On the Country of the Jinibara and Kabi Kabi peoples", 240, 258, "776794", centre=True)
    return p


def loading_mock(bar="lights"):
    p = Pic(480, 270, "2a2438")
    # a few stars
    rng = np.random.default_rng(2)
    for _ in range(40):
        p.put(int(rng.integers(0, 480)), int(rng.integers(0, 150)), "584b7a")
    # the skyline, very dark, along the bottom
    low = Pic(480, 270); low.a[:, :] = (1, 2, 3)
    skyline(low, 236, scale=480 / 1070)
    for yy in range(270):
        for xx in range(480):
            if tuple(low.a[yy, xx]) != (1, 2, 3): p.put(xx, yy, "221c33" if yy > 230 else "2f2848")
    p.rect(0, 238, 480, 32, "1d1829")
    L, key = banner_sunset()
    big = Pic(L.w * 2, L.h * 2); big.a = np.repeat(np.repeat(L.a, 2, 0), 2, 1)
    p.paste(big, (480 - big.w) // 2, 70, key)
    if bar == "lights":
        lit, n = festoon_bar(p, 140, 150, 200, 0.62)
        words(p, "Lighting up the road", 240, 178, "f7ead7", centre=True)
    else:
        road_bar(p, 140, 152, 190, 0.62)
        words(p, "Nearly there", 240, 178, "f7ead7", centre=True)
    words(p, "Tip: regulars learn your name after a few chats", 240, 246, "776794", centre=True)
    return p


def board_icons():
    W, H = 480, 150
    p = Pic(W, H, "17131f")
    words(p, "TALLOWWOOD - GAME ICON: A GUM AT SUNDOWN", W // 2, 4, "f7ead7", centre=True)
    x = 10
    for sz in (16, 24, 32, 48):
        checker(p, x - 2, 22, sz + 4, sz + 4)
        ic, key = icon('tree', sz)
        p.paste(ic, x, 24, key)
        words(p, str(sz), x, 80, "776794")
        x += sz + 16
    # close up: drawn at 32, shown 3x
    ic, key = icon('tree', 32)
    big = Pic(96, 96); big.a = np.repeat(np.repeat(ic.a, 3, 0), 3, 1)
    p.paste(big, 200, 22, key)
    words(p, "close up", 248, 122, "776794", centre=True)
    # a Windows taskbar at real size
    p.rect(320, 60, 150, 32, "202020")
    for i in range(5):
        p.rect(330 + i * 28, 64, 24, 24, "2b2b2b")
    ic, key = icon('tree', 24)
    p.paste(ic, 330 + 2 * 28, 64, key)
    p.rect(330 + 2 * 28 + 8, 90, 8, 1, "96bcd0")
    words(p, "on the taskbar", 395, 100, "776794", centre=True)
    return p


def capsule_test():
    """The smallest store picture, 184 by 69, with the name at its smallest."""
    c = Pic(184, 69)
    sky(c, 0, 62)
    skyline(c, 60, scale=184 / 1070)
    c.rect(0, 62, 184, 7, "17131f")
    gum(c, 168, 68, 60, "17131f", 2, 3)
    gum(c, 8, 68, 46, "17131f", -2, 3)
    m, _ = wordmark_mask(cell=1)
    L, key = lettering(m, SUNSET, light="fff3c4", drop=1)
    c.paste(L, (184 - L.w) // 2, 12, key)
    return c


if __name__ == '__main__':
    board_banners().image(4).save(f'{OUT}/1-banner-options.png')
    title_mock().image(4).save(f'{OUT}/2-title-screen.png')
    lm = loading_mock("lights"); lm.image(4).save(f'{OUT}/3-loading-lights.png')
    loading_mock("road").image(4).save(f'{OUT}/4-loading-road.png')
    board_icons().image(4).save(f'{OUT}/5-icon-sizes.png')
    # The icons at their true size, for the taskbar check
    for k in ('tree',):
        for s in (16, 24, 32, 48, 256):
            ic, key = icon(k, s if s < 256 else 32)
            im = Image.fromarray(ic.a)
            if s == 256: im = im.resize((256, 256), Image.NEAREST)
            a = np.array(im.convert('RGBA')); kk = np.all(a[:, :, :3] == key, axis=2); a[kk, 3] = 0
            Image.fromarray(a).save(f'{OUT}/icon-{k}-{s}.png')
    print('done')
