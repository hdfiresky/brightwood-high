"""Ground tiles: grass, paths, plaza, water, soil, and small ground decals."""
from __future__ import annotations

import random
from PIL import Image

from common import (TILE_H, TILE_W, darken, hexc, iso_mask, iso_noise, lighten,
                    mix, new, save, contact_sheet, PREVIEW, ensure_dir, px, line, diamond)

SEED = 7331

GRASS = [hexc("#77C24E"), hexc("#6DB845"), hexc("#83CB58")]
GRASS_DARK = hexc("#4E9636")
GRASS_EDGE = hexc("#5EA83C")
PATH = [hexc("#EBDDB8"), hexc("#E2D2AA"), hexc("#F2E7C9")]
PATH_EDGE = hexc("#BFA87A")
PLAZA_A = hexc("#E9DCC0")
PLAZA_B = hexc("#D9C7A3")
WATER = [hexc("#5FB6E8"), hexc("#54A9DD"), hexc("#4C9FD2")]
WATER_DEEP = hexc("#3A86BC")
SOIL = [hexc("#9A6A42"), hexc("#8D5F3A"), hexc("#A8774C")]


def masked_base(seed: int, colors, dark_edge=None, noise_scale=3.2, amount=0.85):
    img = new(TILE_W, TILE_H)
    m = iso_mask(TILE_W, TILE_H)
    iso_noise(img, m, colors[0], colors[1], scale=noise_scale, seed=seed, amount=amount)
    if dark_edge is not None:
        # a soft 1px rim on the lower-left and lower-right edges only
        for y in range(1, TILE_H):
            for x in range(TILE_W):
                if m.getpixel((x, y)) == 0:
                    continue
                below = y + 1 >= TILE_H or m.getpixel((x, min(TILE_H - 1, y + 1))) == 0
                left = x - 1 < 0 or m.getpixel((max(0, x - 1), y)) == 0
                right = x + 1 >= TILE_W or m.getpixel((min(TILE_W - 1, x + 1), y)) == 0
                if left or right:
                    img.putpixel((x, y), mix(img.getpixel((x, y)), dark_edge, 0.55))
    return img, m


def clip_to_mask(img: Image.Image, mask) -> Image.Image:
    """Drop pixels that fall outside the tile diamond.

    A stray pixel in the transparent corner is painted onto a neighbouring tile
    when the ground is baked, so it repeats as a speck at every tile join.
    """
    m = mask.load()
    p = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if m[x, y] == 0 and p[x, y][3]:
                p[x, y] = (0, 0, 0, 0)
    return img


def grass(seed: int, flowers: bool = False) -> Image.Image:
    rng = random.Random(seed)
    img, m = masked_base(seed, GRASS, GRASS_EDGE, noise_scale=5.0, amount=0.65)
    # blades of grass: short 2px strokes, mostly in the upper half
    for _ in range(rng.randint(16, 24)):
        x = rng.randint(1, TILE_W - 2)
        y = rng.randint(2, TILE_H - 3)
        if m.getpixel((x, y)) == 0:
            continue
        c = GRASS_DARK if rng.random() < 0.45 else lighten(GRASS[0], 0.22)
        px(img, x, y, c)
        px(img, x, y - 1, c)
        if rng.random() < 0.3:
            px(img, x + 1, y, c)
    if flowers:
        for _ in range(rng.randint(2, 4)):
            x = rng.randint(3, TILE_W - 4)
            y = rng.randint(3, TILE_H - 4)
            if m.getpixel((x, y)) == 0:
                continue
            petal = rng.choice([hexc("#FFF3F3"), hexc("#FFE47A"), hexc("#F7A9C8")])
            px(img, x, y, petal)
            px(img, x - 1, y, hexc("#FFFFFF") if petal[0] > 200 else petal)
    return clip_to_mask(img, m)


def path(seed: int) -> Image.Image:
    rng = random.Random(seed)
    img, m = masked_base(seed, PATH, PATH_EDGE, noise_scale=2.4, amount=0.7)
    # rounded cobbles
    for cy in range(3, TILE_H - 1, 5):
        for cx in range(-4, TILE_W + 4, 8):
            ox = (cy // 5) % 2 * 4
            cxp = cx + ox + rng.randint(-1, 1)
            if not (0 <= cxp < TILE_W and m.getpixel((cxp, cy)) > 0):
                continue
            c1 = mix(PATH[0], PATH[2], 0.6)
            c2 = mix(PATH[0], PATH_EDGE, 0.45)
            for dy in (0, 1):
                wpx = 3 if dy == 0 else 4
                for dx in range(-1, wpx - 1):
                    if 0 <= cxp + dx < TILE_W and m.getpixel((cxp + dx, min(TILE_H - 1, cy + dy))) > 0:
                        img.putpixel((cxp + dx, min(TILE_H - 1, cy + dy)), c1 if dy == 0 else c2)
    # occasional flagstone speck
    for _ in range(10):
        x = rng.randint(2, TILE_W - 3)
        y = rng.randint(2, TILE_H - 3)
        if m.getpixel((x, y)):
            img.putpixel((x, y), lighten(PATH[1], 0.25))
    return img


def plaza(seed: int) -> Image.Image:
    img, m = masked_base(seed, [PLAZA_A, PLAZA_A], PATH_EDGE, noise_scale=3.0, amount=0.35)
    # isometric checker: two sub-diamonds per tile
    for y in range(TILE_H):
        for x in range(TILE_W):
            if m.getpixel((x, y)) == 0:
                continue
            u = (x + 2 * y) / TILE_W
            v = (x - 2 * y) / TILE_W
            on = (int(u * 2) + int(v * 2)) % 2 == 0
            base = PLAZA_A if on else PLAZA_B
            n = (x * 7 + y * 13 + seed) % 9 / 9.0
            img.putpixel((x, y), mix(base, darken(base, 0.12), n * 0.7))
    # grout line through the middle of the diamond
    line(img, TILE_W // 2, 0, TILE_W - 1, TILE_H // 2 - 1, mix(PATH_EDGE, PLAZA_B, 0.3))
    line(img, TILE_W // 2 - 1, TILE_H - 1, 0, TILE_H // 2, mix(PATH_EDGE, PLAZA_B, 0.3))
    return clip_to_mask(img, m)


def water(frame: int) -> Image.Image:
    img, m = masked_base(100 + frame, [WATER[0], WATER[1]], WATER_DEEP, noise_scale=6.0, amount=0.5)
    rng = random.Random(900 + frame)
    # horizontal wave crests that scroll
    for row in range(2, TILE_H - 1, 3):
        off = (frame * 3 + row * 2) % 10
        for x in range(off, TILE_W, 10):
            if m.getpixel((x, row)) == 0:
                continue
            for dx in range(2):
                if 0 <= x + dx < TILE_W and m.getpixel((x + dx, row)):
                    img.putpixel((x + dx, row), lighten(WATER[0], 0.45))
            py = row + 1
            if 0 <= py < TILE_H and m.getpixel((x, py)):
                img.putpixel((x, py), WATER_DEEP)
    for _ in range(4):
        x = rng.randint(3, TILE_W - 4)
        y = rng.randint(3, TILE_H - 4)
        if m.getpixel((x, y)):
            img.putpixel((x, y), hexc("#DFF6FF"))
    return img


def soil() -> Image.Image:
    img, m = masked_base(2201, SOIL, darken(SOIL[1], 0.25), noise_scale=2.0, amount=1.0)
    # planting rows follow the iso diagonals
    for k in range(0, TILE_W, 6):
        for y in range(1, TILE_H - 1):
            for x in range(TILE_W):
                if m.getpixel((x, y)) and (x - 2 * y) % 12 == k % 12:
                    img.putpixel((x, y), darken(SOIL[1], 0.28))
    return img


def decals() -> dict[str, Image.Image]:
    out = {}
    rng = random.Random(555)
    # flower patch decal
    img = new(TILE_W, TILE_H)
    for _ in range(14):
        cx = rng.randint(8, 24)
        cy = rng.randint(5, 11)
        c = rng.choice([hexc("#FF8FA8"), hexc("#FFD84D"), hexc("#FFFFFF"), hexc("#C58BFF")])
        px(img, cx, cy, c)
        px(img, cx + 1, cy, c)
        px(img, cx, cy - 1, lighten(c, 0.3))
    out["flower_patch"] = img
    # fallen leaves
    img = new(TILE_W, TILE_H)
    for _ in range(6):
        cx = rng.randint(6, 26)
        cy = rng.randint(4, 12)
        c = rng.choice([hexc("#E0A33A"), hexc("#C97B2E"), hexc("#A8C24E")])
        px(img, cx, cy, c)
        px(img, cx + 1, cy, c)
        px(img, cx, cy + 1, darken(c, 0.2))
    out["leaves"] = img
    return out


def build() -> None:
    ensure_dir(PREVIEW)
    entries = []
    grasses = []
    for i in range(4):
        g = grass(SEED + i, flowers=(i == 3))
        grasses.append(g)
        save(g, f"tiles/grass_{i}.png")
        entries.append((g, f"grass_{i}"))
    for i in range(3):
        p = path(SEED + 10 + i)
        save(p, f"tiles/path_{i}.png")
        entries.append((p, f"path_{i}"))
    pl = plaza(SEED + 20)
    save(pl, "tiles/plaza.png")
    entries.append((pl, "plaza"))
    for i in range(3):
        s = soil()
        save(s, f"tiles/soil_{i}.png")
    entries.append((s, "soil"))
    for i in range(4):
        w = water(i)
        save(w, f"tiles/water_{i}.png")
        entries.append((w, f"water_{i}"))
    for name, d in decals().items():
        save(d, f"tiles/decal_{name}.png")
        entries.append((d, name))
    contact_sheet(entries, f"{PREVIEW}/ground_sheet.png", scale=4, cols=5)
    # tiled preview at 1:1 gameplay scale (2x for viewing)
    from common import checker
    board = checker(16 * 32, 16 * 32 + 40)
    for y in range(16):
        for x in range(16):
            g = grasses[(x * 3 + y * 5) % 4]
            board.alpha_composite(g, ((x - y) * 16 + 8 * 32, (x + y) * 8 + 8))
    board.resize((board.width * 2, board.height * 2), Image.NEAREST).save(f"{PREVIEW}/ground_tiled.png")


if __name__ == "__main__":
    build()
    print("ground tiles written")
