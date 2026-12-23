"""Packs what title.gd took out of the game's title screen into the small pictures the website loads.

    python website/art/art.py

Nothing is redrawn or scaled here: every picture stays pixel for pixel as the game draws it. A vehicle becomes one row of
frames, one for each way its wheels stand. Its shadow and its headlights on the road are pictures of their own, because the
website multiplies the one and adds the other before it puts the road in the game's few colors. All of those are on one
sheet, so there's one picture to fetch and not a hundred.
"""
import hashlib
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent
RAW = HERE / "raw"
OUT = HERE.parent / "public" / "art"
FRAMES = 4
SHEET = 1024
sizes = {}
loose = []


def load(name):
    return np.asarray(Image.open(RAW / f"{name}.png").convert("RGBA")).astype(float)


def save(name, picture):
    OUT.mkdir(parents=True, exist_ok=True)
    picture = np.clip(picture + 0.5, 0, 255).astype(np.uint8)
    solid = picture.shape[2] == 3 or (picture[..., 3] == 255).all()
    if not solid:
        picture = picture.copy()
        picture[picture[..., 3] == 0] = 0
    path = OUT / f"{name}.webp"
    Image.fromarray(picture[..., :3] if solid else picture).save(path, lossless=True, quality=100, method=6)
    return path.stat().st_size


def box_of(mask):
    ys, xs = np.where(mask)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def cut(picture, box):
    return picture[box[1]:box[3], box[0]:box[2]]


def sheet():
    """Everything loose, the tallest first, in rows."""
    loose.sort(key=lambda one: (-one[2].shape[0], -one[2].shape[1]))
    out = np.zeros((2048, SHEET, 4))
    x = y = tall = 0
    for name, part, picture in loose:
        if picture.shape[2] == 3:
            picture = np.dstack([picture, np.full(picture.shape[:2], 255.0)])
        high, wide = picture.shape[:2]
        if x + wide > SHEET:
            x, y, tall = 0, y + tall, 0
        out[y:y + high, x:x + wide] = picture
        sizes[name][part] = [x, y]
        x, tall = x + wide, max(tall, high)
    save("sheet", out[:y + tall])


def vehicle(name):
    frames = [load(f"{name}_{i}") for i in range(FRAMES)]
    body = np.any([f[..., 3] > 127 for f in frames], axis=0)
    box = box_of(body)
    loose.append((name, "body", np.concatenate([cut(f, box) for f in frames], 1)))
    shade, shine, bare = (load(f"{name}_{what}")[..., :3] for what in ("shade", "shine", "bare"))
    # Past the end of the ground there's nothing to be in the shade.
    nothing = body | (bare.max(-1) < 1)
    dark = np.where(nothing[..., None], 255, np.clip(shade / np.maximum(bare, 1), 0, 1) * 255)
    # Under the body too, where the light would only show in the gaps between its wheels.
    light = np.where(nothing[..., None], 0, np.clip(shine - shade, 0, 255))
    out = {"at": [0, box[1], box[2] - box[0], box[3] - box[1]]}
    for what, picture, seen in (("dark", dark, dark.min(-1) < 250), ("light", light, light.max(-1) > 3)):
        if not seen.any():
            continue
        part = box_of(seen)
        loose.append((name, f"{what}_on", cut(picture, part)))
        out[what] = [part[0] - box[0], part[1], part[2] - part[0], part[3] - part[1]]
    sizes[name] = out


def main():
    for old in OUT.glob("*.webp"):
        old.unlink()
    total = 0
    for name in ("sky", "sky_tall", "peaks", "far_pines", "pines", "ground", "middle", "front", "name", "colors"):
        total += save(name, load(name))
    # The name on two lines, for a phone.
    top, bottom = load("name_top"), load("name_bottom")
    stacked = np.zeros((78, top.shape[1], 4))
    stacked[:35] = top
    left = (top.shape[1] - bottom.shape[1]) // 2
    stacked[43:, left:left + bottom.shape[1]] = bottom
    save("name_stacked", stacked)
    for name in sorted(re.sub(r"_shade\.png$", "", p.name) for p in RAW.glob("*_shade.png")):
        vehicle(name)
    for kind in ("commuter", "freight"):
        picture = load(f"train_{kind}")
        box = box_of(picture[..., 3] > 127)
        loose.append((f"train_{kind}", "body", cut(picture, box)))
        sizes[f"train_{kind}"] = {"at": [0, box[1], box[2] - box[0], box[3] - box[1]]}
    sheet()
    path = HERE.parent / "lib" / "scene-sizes.json"
    path.parent.mkdir(exist_ok=True)
    # A new address whenever the pictures change, so nobody has new sizes with old pictures.
    every = b"".join(p.read_bytes() for p in sorted(OUT.glob("*.webp")))
    (path.parent / "scene-version.json").write_text(json.dumps(hashlib.sha256(every).hexdigest()[:8]) + "\n", newline="\n")
    path.write_text(json.dumps(sizes, separators=(",", ":")).replace("},", "},\n") + "\n", newline="\n")
    print(sum(p.stat().st_size for p in OUT.glob("*.webp")) // 1024, "KB in", len(list(OUT.glob("*.webp"))), "pictures")


main()
