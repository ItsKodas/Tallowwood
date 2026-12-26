"""The rest of the website's pictures: the game being played (from stop.gd), the road that runs down the roadmap, the share
picture and the icons. Run it after title.gd, stop.gd and art.py:

    python website/art/pages.py
"""
import random
from pathlib import Path

import numpy as np
from PIL import Image

import look

HERE = Path(__file__).parent
RAW = HERE / "raw"
SITE = HERE.parent
SHOTS = SITE / "public" / "shots"
ICONS = HERE.parent.parent / "docs" / "branding" / "steam" / "icons"
PLAYED = {"clearing": "clearing_2", "walls": "walls_5", "bakery": "bakery_2", "mine": "mine_3", "year": "wattles_0", "rush": "rush_kitchen_4", "open": "rush_deck_3"}


def road():
    """The game's highway, turned to run down the page: 128 pixels wide, and 238 down, which is two of its dashes."""
    day = np.asarray(Image.open(RAW / "stop_days_12.png").convert("RGB"))
    # Rows of the picture: the verge's edge, its gravel, and the road as far as the middle. All clear of anything standing there.
    luck = random.Random(7)
    long, gravel, lane = 238, 22, 40
    out = np.zeros((128, long, 4), np.uint8)

    def fill(top, bottom, from_y, to_y):
        """Whole little patches from there, so the grain stays the game's own."""
        for y in range(top, bottom):
            for x in range(0, long, 7):
                sy, sx = luck.randrange(from_y, to_y), luck.randrange(0, 330)
                wide = min(7, long - x)
                out[y, x:x + wide, :3] = day[sy, sx:sx + wide]
                out[y, x:x + wide, 3] = 255

    fill(0, gravel, 284, 308)
    fill(gravel, 128 - gravel, 320, 356)
    fill(128 - gravel, 128, 284, 308)
    # Loose gravel at both edges, thinning out.
    for x in range(long):
        for edge in (0, 1):
            nick = luck.choice((0, 0, 1, 1, 2, 3))
            for i in range(nick):
                out[i if edge == 0 else 127 - i, x, 3] = 0
        for y in (gravel, 127 - gravel):
            if luck.random() < 0.35:
                out[y, x] = out[2 if y < 64 else 125, x]
                out[y, x, 3] = 255
    cream = (0xff, 0xf3, 0xc4, 255)
    for y in (gravel + 5, gravel + 6, 127 - gravel - 5, 127 - gravel - 6):
        out[y, :] = cream
    for start in (0, 119):
        out[63:65, start:start + 63] = cream
    turned = Image.fromarray(out).transpose(Image.ROTATE_90)
    turned.save(SITE / "public" / "art" / "road_down.webp", lossless=True, quality=100, method=6)


def grass():
    """The game's grass, in the shade and out of it, in big soft patches that meet at the edges."""
    size, luck = 256, random.Random(3)
    day = np.asarray(Image.open(RAW / "stop_stall_8.png").convert("RGB")).reshape(-1, 3)
    # Its two commonest dark greens.
    colors, count = np.unique(day, axis=0, return_counts=True)
    greens = [c for c, n in sorted(zip(map(tuple, colors.tolist()), count), key=lambda a: -a[1]) if c[1] > c[0] + 12 and c[1] > c[2] + 20][:3]
    greens.sort(key=sum)
    waves = [(luck.randint(1, 3), luck.randint(1, 3), luck.random() * 6.28, luck.choice((-1, 1))) for _ in range(6)]
    out = Image.new("RGB", (size, size))
    for y in range(size):
        for x in range(size):
            patch = sum(np.sin((x * a * s + y * b) / size * 6.2832 + p) for a, b, p, s in waves) / 6
            dark = 0.5 + patch * 0.8 + (luck.random() - 0.5) * 0.7
            out.putpixel((x, y), tuple(int(v) for v in greens[0 if dark < 0.35 else 1]))
    out.save(SITE / "public" / "art" / "grass.webp", lossless=True, quality=100, method=6)


def main():
    SHOTS.mkdir(parents=True, exist_ok=True)
    for name, raw in PLAYED.items():
        Image.open(RAW / f"stop_{raw}.png").convert("RGB").save(SHOTS / f"{name}.webp", lossless=True, quality=100, method=6)
    # The first trailer's scenes that these were made from are gone, so they stay as they were made.
    if (RAW / "stop_days_12.png").exists() and (RAW / "stop_stall_8.png").exists():
        road()
        grass()
    app = SITE / "app"
    app.mkdir(exist_ok=True)
    look.scene(600, 315, 60).resize((1200, 630), Image.NEAREST).save(SITE / "public" / "share.png", optimize=True)
    # What's there before the scene starts moving, and for good where it can't. It's just as the scene is at its start.
    for name, w, h in (("still", 860, 317), ("still_tall", 300, 492)):
        look.scene(w, h, name=False, cars=[], seconds=20).save(SITE / "public" / "art" / f"{name}.webp", lossless=True, quality=100, method=6)
    icon = Image.open(ICONS / "shortcut_icon_256.png").convert("RGBA")
    icon.save(app / "icon.png", optimize=True)
    icon.resize((512, 512), Image.NEAREST).save(SITE / "public" / "icon-512.png", optimize=True)
    icon.resize((192, 192), Image.NEAREST).save(SITE / "public" / "icon-192.png", optimize=True)
    apple = Image.new("RGBA", (180, 180), (42, 36, 56, 255))
    small = icon.resize((156, 156), Image.NEAREST)
    apple.paste(small, (12, 12), small)
    apple.convert("RGB").save(app / "apple-icon.png", optimize=True)
    icon.resize((48, 48), Image.BOX).save(app / "favicon.ico", sizes=[(16, 16), (32, 32), (48, 48)])


if __name__ == "__main__":
    main()
