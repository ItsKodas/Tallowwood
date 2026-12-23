"""Puts the title screen back together the way the website does, to check it, or to save a still of it.

    python website/art/look.py out.png 480 270 4 [how far along]     small pixels across and down, and how big each is drawn
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path(__file__).parent.parent / "public" / "art"
SIZES = json.loads((Path(__file__).parent.parent / "lib" / "scene-sizes.json").read_text())
LAND, ROAD = 72, 124
# How high, how far up, and how many pixels a second, as in lib/scene.ts.
STRIPS = {"peaks": (73, 50, 3), "far_pines": (44, 14, 9), "pines": (53, 5, 17)}
ROAD_SPEED = 1.3 * 64 / 3
CARS = [("semi_4_far", 0.06), ("car_1_far", 0.37), ("caravan_1_far", 0.62), ("semi_2_near", 0.50), ("ute_4_near", 0.27), ("car_8_near", 0.86)]


def load(name):
    return np.asarray(Image.open(ART / f"{name}.webp").convert("RGBA")).astype(float)


def piece(name, part):
    """A part of a vehicle, from the sheet."""
    size = SIZES[name]
    (x, y), (wide, high) = size["body" if part == "body" else f"{part}_on"], (size["at"] if part == "body" else size[part])[2:]
    return load("sheet")[y:y + high, x:x + wide]


def over(base, top, x, y):
    h, w = top.shape[:2]
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, base.shape[1]), min(y + h, base.shape[0])
    if x0 >= x1 or y0 >= y1:
        return None, None
    return np.s_[y0:y1, x0:x1], top[y0 - y:y1 - y, x0 - x:x1 - x]


def put(base, top, x, y, how="over"):
    spot, top = over(base, top, x, y)
    if spot is None:
        return
    if how == "over":
        a = top[..., 3:] / 255
        base[spot] = np.concatenate([base[spot][..., :3] * (1 - a) + top[..., :3] * a, np.maximum(base[spot][..., 3:], top[..., 3:])], -1)
    elif how == "dark":
        base[spot][..., :3] *= top[..., :3] / 255
    else:
        base[spot][..., :3] = np.minimum(base[spot][..., :3] + top[..., :3], 255)


def strip(base, name, y, gone):
    picture = load(name)
    x = -(gone % picture.shape[1])
    while x < base.shape[1]:
        put(base, picture, x, y)
        x += picture.shape[1]


def finish(road, slid, down):
    lut = load("colors")[..., :3]
    y, x = np.mgrid[0:road.shape[0], 0:road.shape[1]]
    x = x + slid
    ax, ay, bx, by = x % 2, y % 2, x // 2 % 2, y // 2 % 2
    checker = ((ax * 2 + ay * 3 - ax * ay * 4) * 4 + bx * 2 + by * 3 - bx * by * 4 + 0.5) / 16 - 0.5
    slot = np.floor(np.clip(road[..., :3] / 255 + checker[..., None] * 0.028, 0, 0.9999) * 16).astype(int)
    return np.dstack([lut[slot[..., 1], slot[..., 0] + slot[..., 2] * 16], np.where(road[..., 3] > 127, 255, 0)])


def scene(w, h, along=0, name=True, cars=CARS, seconds=None):
    """Everything this far along, or where it all is after this many seconds."""
    out = np.zeros((h, w, 4))
    sky, ground = ("sky", 245) if h - LAND <= 245 else ("sky_tall", 420)
    put(out, load(sky), -int((seconds or 0) * 1.2), h - LAND - ground)
    for strip_name, (high, up, speed) in STRIPS.items():
        strip(out, strip_name, h - LAND - high - up, along if seconds is None else int(seconds * speed))
    if seconds is not None:
        along = round(seconds * ROAD_SPEED)
    road = np.zeros((ROAD, w, 4))
    strip(road, "ground", 0, along)
    for lane in ("far", "near"):
        for car, at in cars:
            if car.endswith(lane):
                size, x = SIZES[car], int(at * w)
                for what in ("dark", "light"):
                    if what in size:
                        put(road, piece(car, what), x + size[what][0], size[what][1], what)
        if lane == "far":
            for car, at in cars:
                if car.endswith("far"):
                    put(road, piece(car, "body"), int(at * w), SIZES[car]["at"][1])
    for car, at in cars:
        if car.endswith("near"):
            put(road, piece(car, "body"), int(at * w), SIZES[car]["at"][1])
    strip(road, "front", 0, along)
    put(out, finish(road, along, h - ROAD), 0, h - ROAD)
    if name:
        sign = load("name")
        top = max(round((h - LAND - 58 - sign.shape[0]) / 2), 4)
        put(out, sign, round((w - sign.shape[1]) / 2), top)
    return Image.fromarray(np.clip(out[..., :3] + 0.5, 0, 255).astype(np.uint8))


if __name__ == "__main__":
    out, w, h, each = sys.argv[1], *map(int, sys.argv[2:5])
    picture = scene(w, h, int(sys.argv[5]) if len(sys.argv) > 5 else 0)
    picture.resize((w * each, h * each), Image.NEAREST).save(out)
