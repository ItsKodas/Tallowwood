"""Makes the website's fonts and boxes from the game's own: its words (view/screen/pixel_font.gd), its road-sign letters
(view/title/sign_letters.gd), its sign boards (view/title/title_sign.gd) and its menu boxes (view/screen/brush.gd).

    python website/art/letters.py

One dot of a letter is a tenth of the font's size, so a font size of ten times a pixel gives dots as big as that pixel.
"""
import re
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from PIL import Image

HERE = Path(__file__).parent
GAME = HERE.parent.parent / "game" / "view"
FONTS = HERE.parent / "app" / "fonts"
ART = HERE.parent / "public" / "art"
DOT = 100


def outline(rows, top):
    """The edge round every dot, as few points as will do it. rows are "#" and ".", and top is how many dots up they start."""
    ink = {(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c == "#"}
    after = {}
    for x, y in ink:
        for beside, a, b in (((x, y - 1), (x, y), (x + 1, y)), ((x + 1, y), (x + 1, y), (x + 1, y + 1)),
                             ((x, y + 1), (x + 1, y + 1), (x, y + 1)), ((x - 1, y), (x, y + 1), (x, y))):
            if beside not in ink:
                after.setdefault(a, []).append(b)
    pen = TTGlyphPen(None)
    while after:
        start = min(after)
        path, way = [start], None
        while True:
            here = path[-1]
            choices = after[here]
            # Where two dots only touch at a corner, turn back into the same one.
            if len(choices) > 1 and way:
                choices.sort(key=lambda b: (b[0] - here[0], b[1] - here[1]) != (-way[1], way[0]))
            to = choices.pop(0)
            if not choices:
                del after[here]
            way = (to[0] - here[0], to[1] - here[1])
            if to == start:
                break
            path.append(to)
        n = len(path)
        corners = [p for i, p in enumerate(path) if (path[i - 1][0] == p[0]) != (p[0] == path[(i + 1) % n][0])]
        points = [(x * DOT, (top - y) * DOT) for x, y in corners]
        pen.moveTo(points[0])
        for point in points[1:]:
            pen.lineTo(point)
        pen.closePath()
    return pen.glyph()


def build(name, letters, file, gap, space, up=9, down=2):
    """letters is {letter: (rows, how many dots up its top is)}."""
    names = {letter: f"u{ord(letter):04X}" for letter in letters}
    build = FontBuilder(DOT * 10, isTTF=True)
    build.setupGlyphOrder([".notdef", "space", *names.values()])
    build.setupCharacterMap({ord(letter): n for letter, n in names.items()} | {32: "space", 160: "space"})
    empty = TTGlyphPen(None).glyph()
    glyphs, metrics = {".notdef": empty, "space": empty}, {".notdef": (space * DOT, 0), "space": (space * DOT, 0)}
    for letter, (rows, top) in letters.items():
        glyphs[names[letter]] = outline(rows, top)
        metrics[names[letter]] = ((len(rows[0]) + gap) * DOT, 0)
    build.setupGlyf(glyphs)
    build.setupHorizontalMetrics({n: (w, getattr(glyphs[n], "xMin", 0) or 0) for n, (w, _) in metrics.items()})
    build.setupHorizontalHeader(ascent=up * DOT, descent=-down * DOT)
    build.setupNameTable({"familyName": name, "styleName": "Regular", "copyright": "Tallowwood. All rights reserved."})
    build.setupOS2(sTypoAscender=up * DOT, sTypoDescender=-down * DOT, usWinAscent=12 * DOT, usWinDescent=down * DOT, sCapHeight=7 * DOT, sxHeight=5 * DOT)
    build.setupPost()
    build.font.flavor = "woff2"
    FONTS.mkdir(parents=True, exist_ok=True)
    build.save(FONTS / file)
    print(file, len(letters), "letters", (FONTS / file).stat().st_size, "bytes")


# ---- Words ----------------------------------------------------------------------------------------------------------
def words():
    text = (GAME / "screen" / "pixel_font.gd").read_text(encoding="utf8")
    drawn = re.search(r"const DRAWN := (\[\[.*?\]\])\n", text, re.S).group(1)
    marks = re.search(r"const MARKS := (\[.*?\n\])", text, re.S).group(1)
    out = {}
    for letters, rows in eval(drawn):
        rows = [row.split(" ") for row in rows.strip().split("\n")]
        for i, letter in enumerate(letters):
            out[letter] = [row[i] for row in rows]

    def middle(row, wide):
        left = (wide - len(row)) // 2
        return "." * left + row + "." * (wide - len(row) - left)

    for mark, plain, worn in eval(marks):
        for a, b in zip(plain, worn):
            rows = list(out[a])
            wide = max(len(rows[0]), len(mark[0]))
            rows = [""] * 3 + rows + [""] * (9 - len(rows))
            if a == "i":
                rows[3] = ""
            rows = [middle(row, wide) for row in rows]
            top = 10 if b in "Çç" else 0 if a == a.upper() else 2
            for i, row in enumerate(mark):
                rows[top + i] = middle(row, wide)
            out[b] = rows
    # The website's own, in the same hand.
    out["’"] = out["'"]
    out["·"] = ["."] * 3 + ["#"] + ["."] * 3
    out["×"] = ["..."] * 3 + ["#.#", ".#.", "#.#", "..."]
    build("Tallowwood Words", {a: (rows, 10 if len(rows) > 9 else 7) for a, rows in out.items()}, "words.woff2", 1, 3)


# ---- Road signs -----------------------------------------------------------------------------------------------------
def in_round(x, y, x0, y0, x1, y1, corner, round_left):
    if not (x0 <= x < x1 and y0 <= y < y1):
        return False
    left = corner * round_left
    nx, ny = min(max(x, x0 + left), x1 - corner), min(max(y, y0 + corner), y1 - corner)
    if x < nx and round_left == 0:
        return True
    return ((x - nx) ** 2 + (y - ny) ** 2) ** 0.5 <= corner or x == nx or y == ny


def loop(x, y, w, h, t, round_left):
    c = t * 1.25
    return in_round(x, y, 0, 0, w, h, c, round_left) and not in_round(x, y, t, t, w - t, h - t, c - t * 0.75, round_left)


def has_ink(a, x, y, w, h, t):
    """SignLetters._has_ink, and the letters the game's signs never needed, made the same way."""
    left, right, top, bottom, middle = x < t, x > w - t, y < t, y > h - t, abs(y - h / 2) < t / 2
    out = abs(x - w / 2)
    half = -(-(h + t) // 2)
    lerp = lambda p, q, s: p + (q - p) * min(max(s, 0), 1)
    if a == "L": return left or bottom
    if a == "H": return left or right or middle
    if a == "E": return left or top or bottom or (middle and x < w * 0.85)
    if a == "F": return left or top or (middle and x < w * 0.85)
    if a == "N":
        slant = (w - t) * y / h
        return left or right or slant - t * 0.1 < x < slant + t * 1.1
    if a == "M": return left or right or (y < h * 0.62 and abs(out - (w / 2 - t / 2) * (1 - y / (h * 0.62))) < t * 0.62)
    if a == "A":
        edge = lerp(t * 0.7, w / 2, y / h)
        return out < edge and (out > edge - t * 1.1 or h * 0.6 < y < h * 0.6 + t * 0.85)
    if a == "V":
        edge = lerp(w / 2, t * 0.7, y / h)
        return edge - t * 1.1 < out < edge
    if a == "Y":
        edge = lerp(w / 2, t * 0.5, y / (h * 0.55))
        return edge - t * 1.15 < out < edge if y < h * 0.5 else out < t / 2
    foot = -(-h * 0.58 // 1)
    if a == "P": return left or loop(x, y, w, foot, t, 0)
    if a == "R":
        leg = lerp(w * 0.35, w - t / 2, (y - foot + t) / (h - foot + t))
        return left or loop(x, y, w, foot, t, 0) or (y > foot - t and abs(x - leg) < t * 0.6)
    if a == "B": return left or loop(x, y, w, half, t, 0) or loop(x, y - (h - half), w, half, t, 0)
    if a == "D": return left or loop(x, y, w, h, t, 0)
    if a in "O0": return loop(x, y, w, h, t, 1)
    if a == "Q": return loop(x, y, w, h, t, 1) or (x > w * 0.5 and y > h * 0.55 and abs(x - y * w / h) < t * 0.6)
    if a == "C": return loop(x, y, w, h, t, 1) and not (x > w / 2 and abs(y - h / 2) < h * 0.16)
    if a == "W": return left or right or (out < t / 2 and y > h * 0.4) or y > h - t * 0.7
    if a == "K":
        arm = lerp(t * 0.8, w, abs(y - h / 2) / (h / 2))
        return left or arm - t * 1.5 < x < arm
    if a == "G": return (loop(x, y, w, h, t, 1) and not (x > w * 0.5 and h * 0.28 < y < h * 0.5)) or (x > w * 0.5 and h * 0.5 <= y < h * 0.5 + t * 0.9)
    round_box = in_round(x, y, 0, 0, w, h, t * 1.25, 1)
    if a == "S": return (top or middle or bottom or (left if y < h / 2 else right)) and round_box
    if a == "5": return (top or middle or bottom or (left if y < h / 2 else right)) and (round_box or y < h / 2)
    if a == "2": return (top or middle or bottom or (right if y < h / 2 else left)) and (round_box or y > h / 2)
    if a == "3": return (top or bottom or right or (middle and x > w * 0.3)) and round_box
    if a == "4": return right or middle or (left and y < h / 2)
    if a == "6": return (top or bottom or left or middle or (right and y > h / 2)) and round_box
    if a == "7": return top or abs(x - lerp(w - t / 2, w * 0.35, y / h)) < t * 0.6
    if a == "8": return (top or bottom or left or right or middle) and round_box
    if a == "9": return (top or bottom or right or middle or (left and y < h / 2)) and round_box
    if a == "U": return (left or right) if y < h / 2 else loop(x, y, w, h, t, 1)
    if a == "J": return right if y < h / 2 else (loop(x, y, w, h, t, 1))
    if a == "T": return top or out < t / 2
    if a == "I": return out < t / 2 or ((top or bottom) and out < t * 1.2)
    if a == "X":
        slope = (w - t) * y / h + t / 2
        return min(abs(x - slope), abs(w - x - slope)) < t * 0.6
    if a == "Z": return top or bottom or abs(w - x - ((w - t) * y / h + t / 2)) < t * 0.75
    if a == "1": return out < t / 2 or bottom or (y < t * 1.5 and w / 2 - t * 1.5 < x < w / 2)
    if a == "-": return middle
    return False


# At seven dots across, these come out better by hand.
BY_HAND = {
    7: {
        "B": ["######.", "##...##", "##...##", "######.", "##...##", "##...##", "######."],
        "Y": ["##...##", "##...##", ".##.##.", "..###..", "...#...", "...#...", "...#..."],
        "V": ["##...##", "##...##", "##...##", "##...##", ".##.##.", "..###..", "...#..."],
        "M": ["##...##", "###.###", "#######", "##.#.##", "##...##", "##...##", "##...##"],
    }
}


def signs():
    for file, name, (w, h, t, gap) in (("sign.woff2", "Tallowwood Sign", (7, 7, 2, 2)), ("sign-big.woff2", "Tallowwood Sign Big", (11, 12, 3, 3))):
        letters = {}
        for a in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-":
            rows = BY_HAND.get(w, {}).get(a) or ["".join("#" if has_ink(a, x + 0.5, y + 0.5, w, h, t) else "." for x in range(w)) for y in range(h)]
            letters[a] = (rows, h)
        letters["'"] = (["#" * t] * t + ["." * (t - 1) + "#"] + ["." * t] * (h - t - 1), h)
        letters["’"] = letters["'"]
        letters["."] = (["." * t] * (h - t) + ["#" * t] * t, h)
        for a in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
            letters[a.lower()] = letters[a]
        build(name, letters, file, gap, w - gap, up=h, down=0)


# ---- Boxes ----------------------------------------------------------------------------------------------------------
def rgb(code, a=255):
    return (*(int(code[i:i + 2], 16) for i in (0, 2, 4)), a)


def plate(fill, line, size=16):
    """TitleSign.plate: a board with rounded corners, a light line just inside its edge, and a dark line round it."""
    out = Image.new("RGBA", (size, size))
    corner = 4
    for by, color in ((0, "17131f"), (1, fill), (2, line), (3, fill)):
        c, side = max(corner - by, 1), size - by * 2
        for y in range(side):
            end = min(y, side - 1 - y)
            off = c - end - 0.5
            nick = 0 if end >= c else round(c - max(c * c - off * off, 0) ** 0.5)
            for x in range(nick, side - nick):
                out.putpixel((x + by, y + by), rgb(color))
    return out


def boxes():
    ART.mkdir(parents=True, exist_ok=True)
    for name, fill, line in (("plate", "2c6b4d", "fbf3e2"), ("plate_lit", "f4d03f", "17131f"), ("plate_cant", "3c4756", "83929a"), ("plate_brown", "5c2c2a", "f2d0a2")):
        plate(fill, line).save(ART / f"{name}.png", optimize=True)
    # A menu box: a line one pixel wide, with its corners nicked off.
    box = Image.new("RGBA", (6, 6))
    for i in range(1, 5):
        for spot in ((i, 0), (i, 5), (0, i), (5, i)):
            box.putpixel(spot, rgb("f7ead7"))
    box.save(ART / "box.png", optimize=True)
    # The flecks in it (Brush._grain).
    import random
    luck = random.Random(4)
    grain = Image.new("RGBA", (32, 32))
    for y in range(32):
        for x in range(32):
            roll = luck.random()
            if (x + y) % 2 == 0 and roll < 0.34:
                grain.putpixel((x, y), rgb("f7ead7", 14))
            elif (x + y) % 2 == 1 and roll < 0.2:
                grain.putpixel((x, y), (0, 0, 0, 41))
    grain.save(ART / "grain.png", optimize=True)


if __name__ == "__main__":
    words()
    signs()
    boxes()
