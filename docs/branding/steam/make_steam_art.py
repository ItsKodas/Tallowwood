# Builds Tallowwood's Steam store and library pictures from the game's own title scene.
# The renders come from a picture kit that draws the title scene with no sign at each shape, one small pixel per
# screen pixel. Here they're scaled up by whole numbers (so the pixels stay square) and the name goes on top.
import sys
from PIL import Image

SHOTS = sys.argv[1]
OUT = sys.argv[2]
LAND_TO_TREETOP = 130  # rows from the bottom of the title scene to the top of the pines


def load(name):
    return Image.open(f"{SHOTS}/steam_{name}.png").convert("RGBA")


def up(image, k):
    return image.resize((image.width * k, image.height * k), Image.NEAREST)


def fit(image, w, h):
    # Cut evenly from both sides down to the exact size.
    x = (image.width - w) // 2
    return image.crop((x, 0, x + w, h))


def name_picture(k, two_lines):
    if not two_lines:
        return up(load("sign"), k)
    top, bottom = up(load("word_TALLOW"), k), up(load("word_WOOD"), k)
    gap = 3 * k
    out = Image.new("RGBA", (max(top.width, bottom.width), top.height + gap + bottom.height), (0, 0, 0, 0))
    out.alpha_composite(top, ((out.width - top.width) // 2, 0))
    out.alpha_composite(bottom, ((out.width - bottom.width) // 2, top.height + gap))
    return out


def with_name(scene, k, rows, name_k, two_lines):
    # Like the title screen: the name sits halfway between the top and the treetops.
    name = name_picture(name_k, two_lines)
    treeline = (rows - LAND_TO_TREETOP) * k
    top = max((treeline - name.height) // 2, 4 * k)
    scene.alpha_composite(name, ((scene.width - name.width) // 2, top))
    return scene


def save(image, file, w, h):
    assert image.size == (w, h), (file, image.size)
    image.convert("RGB").save(f"{OUT}/{file}")
    print(file, image.size)


save(with_name(up(load("header"), 2), 2, 215, 2, False), "header_capsule_920x430.png", 920, 430)
save(with_name(up(load("header"), 2), 2, 215, 2, False), "library_header_920x430.png", 920, 430)
small = up(load("small"), 1)
name = name_picture(2, True)
small.alpha_composite(name, ((small.width - name.width) // 2, (small.height - name.height) // 2))
save(small, "small_capsule_462x174.png", 462, 174)
save(with_name(fit(up(load("main"), 3), 1232, 706), 3, 236, 3, False), "main_capsule_1232x706.png", 1232, 706)
save(with_name(fit(up(load("vertical"), 3), 748, 896), 3, 299, 3, True), "vertical_capsule_748x896.png", 748, 896)
save(with_name(up(load("lib_capsule"), 3), 3, 300, 3, True), "library_capsule_600x900.png", 600, 900)
save(fit(up(load("background"), 3), 1438, 810), "page_background_1438x810.png", 1438, 810)
save(fit(up(load("hero"), 6), 3840, 1240), "library_hero_3840x1240.png", 3840, 1240)
sign = load("sign"); sign = up(sign.crop(sign.getbbox()), 4)
logo = Image.new("RGBA", (1280, sign.height), (0, 0, 0, 0))
logo.alpha_composite(sign, ((1280 - sign.width) // 2, 0))
logo.save(f"{OUT}/library_logo_1280.png")
print("library_logo_1280.png", logo.size)
