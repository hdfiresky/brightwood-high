"""Generate the Brightwood launcher icon and Android adaptive layers.

Deterministic pixel art at 64x64, scaled with nearest-neighbour so the icon
stays as crisp as the rest of the game. Run from tools/art/build_all.py or:

    python tools/art/gen_icon.py
"""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image

from common import ASSETS, darken, ensure_dir, hexc, lighten, mix, new, px, rect, save

SKY_TOP = hexc("#8FC7D9")
SKY_BOT = hexc("#C9E6E2")
GRASS = hexc("#7CC24A")
GRASS_DARK = hexc("#5FA23A")
CREAM = hexc("#F5EAD2")
CREAM_SHADE = hexc("#DCCDAE")
ROOF = hexc("#D0554A")
ROOF_LIGHT = hexc("#E67263")
ROOF_DARK = hexc("#A33A33")
WINDOW = hexc("#6FB7E8")
WINDOW_LIGHT = hexc("#A9DCF7")
DOOR = hexc("#8A5A32")
OUTLINE = hexc("#2B2623")
GOLD = hexc("#F2C14E")
GOLD_LIGHT = hexc("#FFE08A")
TREE = hexc("#3F8A3A")
TREE_LIGHT = hexc("#5FAF4A")
TRUNK = hexc("#6B4A2B")


def _ellipse(img: Image.Image, cx: int, cy: int, rx: int, ry: int, c) -> None:
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            dx = (x - cx) / max(rx, 1)
            dy = (y - cy) / max(ry, 1)
            if dx * dx + dy * dy <= 1.0:
                px(img, x, y, c)


def _shade_ellipse(img: Image.Image, cx: int, cy: int, rx: int, ry: int, tint,
                   strength: float = 45 / 255.0) -> None:
    """Darken what is already under an ellipse, keeping the result fully opaque.

    A translucent fill would punch a see-through hole in the launcher icon, so
    the tint is mixed into the pixel that is already there instead.
    """
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            dx = (x - cx) / max(rx, 1)
            dy = (y - cy) / max(ry, 1)
            if dx * dx + dy * dy > 1.0:
                continue
            if not (0 <= x < img.width and 0 <= y < img.height):
                continue
            under = img.getpixel((x, y))
            if under[3] == 0:
                continue
            px(img, x, y, mix(under, tint, strength))


def _poly(img: Image.Image, points, c) -> None:
    from PIL import ImageDraw
    ImageDraw.Draw(img).polygon(points, fill=c)


def _tree(img: Image.Image, x: int, y: int, h: int) -> None:
    rect(img, x, y - 3, 2, 4, TRUNK)
    _ellipse(img, x + 1, y - h + 3, 5, 5, TREE)
    _ellipse(img, x, y - h + 2, 3, 3, TREE_LIGHT)


def _building(img: Image.Image, ox: int = 0, oy: int = 0, props: bool = True) -> None:
    # shadow
    _shade_ellipse(img, ox + 32, oy + 48, 19, 3, (20, 40, 20, 255))
    # walls
    rect(img, ox + 18, oy + 30, 28, 16, CREAM)
    rect(img, ox + 32, oy + 30, 14, 16, CREAM_SHADE)
    # wall outline
    rect(img, ox + 18, oy + 30, 28, 1, OUTLINE)
    rect(img, ox + 18, oy + 45, 28, 1, OUTLINE)
    rect(img, ox + 18, oy + 30, 1, 16, OUTLINE)
    rect(img, ox + 45, oy + 30, 1, 16, OUTLINE)
    # roof
    _poly(img, [(ox + 14, oy + 31), (ox + 32, oy + 15), (ox + 50, oy + 31)], ROOF)
    _poly(img, [(ox + 14, oy + 31), (ox + 32, oy + 15), (ox + 32, oy + 31)], ROOF_LIGHT)
    _poly(img, [(ox + 32, oy + 15), (ox + 50, oy + 31), (ox + 32, oy + 31)], ROOF_DARK)
    # roof eave and outline
    rect(img, ox + 13, oy + 31, 38, 2, OUTLINE)
    for i in range(17):
        px(img, ox + 15 + i, oy + 31 - i, OUTLINE)
        px(img, ox + 49 - i, oy + 31 - i, OUTLINE)
    # door
    rect(img, ox + 29, oy + 37, 6, 9, DOOR)
    rect(img, ox + 30, oy + 38, 4, 8, hexc("#A97745"))
    rect(img, ox + 33, oy + 41, 1, 1, GOLD)
    # steps
    rect(img, ox + 27, oy + 45, 10, 2, hexc("#B9AB8E"))
    # windows
    for wx in (22, 38):
        rect(img, ox + wx, oy + 34, 5, 5, WINDOW)
        rect(img, ox + wx, oy + 34, 5, 1, WINDOW_LIGHT)
        rect(img, ox + wx + 2, oy + 34, 1, 5, OUTLINE)
        rect(img, ox + wx, oy + 36, 5, 1, OUTLINE)
    # sign above the door
    rect(img, ox + 28, oy + 32, 8, 3, GOLD)
    rect(img, ox + 29, oy + 32, 6, 1, GOLD_LIGHT)
    # flag pole and pennant
    rect(img, ox + 32, oy + 8, 1, 8, OUTLINE)
    _poly(img, [(ox + 33, oy + 8), (ox + 41, oy + 11), (ox + 33, oy + 14)], GOLD)
    px(img, ox + 34, oy + 10, GOLD_LIGHT)
    # little tree left and flower bed right: scene dressing for the square icon,
    # left out of the adaptive foreground because they fall outside the safe zone
    if props:
        _tree(img, ox + 7, oy + 47, 10)
        _ellipse(img, ox + 52, oy + 46, 3, 2, TREE)
        px(img, ox + 51, oy + 45, GOLD)
        px(img, ox + 53, oy + 46, hexc("#E67BA0"))


def _scene(size: int = 64) -> Image.Image:
    img = new(size, size)
    for y in range(size):
        t = y / float(size - 1)
        c = mix(SKY_TOP, SKY_BOT, min(1.0, t * 1.4))
        rect(img, 0, y, size, 1, c)
    # sun
    _ellipse(img, 50, 12, 6, 6, GOLD_LIGHT)
    _ellipse(img, 50, 12, 4, 4, GOLD)
    # distant hill
    _ellipse(img, 14, 42, 26, 12, hexc("#6FAE55"))
    _ellipse(img, 52, 44, 24, 10, hexc("#63A24B"))
    # grass field
    for y in range(40, size):
        t = (y - 40) / float(size - 41)
        rect(img, 0, y, size, 1, mix(GRASS, GRASS_DARK, t))
    # path
    _poly(img, [(28, 64), (36, 64), (34, 48), (30, 48)], hexc("#D8C49A"))
    _building(img)
    # border
    for i in range(2):
        rect(img, i, i, size - i * 2, 1, CREAM)
        rect(img, i, size - 1 - i, size - i * 2, 1, CREAM)
        rect(img, i, i, 1, size - i * 2, CREAM)
        rect(img, size - 1 - i, i, 1, size - i * 2, CREAM)
    return img


def _background(size: int = 72) -> Image.Image:
    # A plain field: a single vertical sky-to-grass gradient, no pattern, so
    # nothing shows through behind the adaptive foreground.
    img = new(size, size)
    for y in range(size):
        t = y / float(size - 1)
        c = mix(SKY_TOP, GRASS, min(1.0, t * 1.25))
        rect(img, 0, y, size, 1, c)
    return img


def build() -> None:
    scene = _scene(64)
    scene.resize((192, 192), Image.NEAREST).save(os.path.join(ASSETS, "icon_192.png"))
    scene.resize((512, 512), Image.NEAREST).save(os.path.join(ASSETS, "icon_512.png"))
    # Adaptive foreground: building only, transparent, inside the safe zone.
    fg64 = new(64, 64)
    _building(fg64, props=False)
    bbox = fg64.getbbox()
    fg = new(72, 72)
    if bbox:
        crop = fg64.crop(bbox)
        fg.paste(crop, ((72 - crop.width) // 2, (72 - crop.height) // 2), crop)
    fg.resize((432, 432), Image.NEAREST).save(
        os.path.join(ASSETS, "icon_foreground_432.png"))
    _background(72).resize((432, 432), Image.NEAREST).save(
        os.path.join(ASSETS, "icon_background_432.png"))
    print("wrote icon_192.png, icon_512.png, icon_foreground_432.png, "
          "icon_background_432.png")


if __name__ == "__main__":
    build()
