"""Campus props and effect animations.

Props sit on a single 32x16 tile (tall ones are 32x48). Effects are small
animated sprites used above facilities and characters.
"""
from __future__ import annotations

import random

from PIL import Image

from common import (PREVIEW, contact_sheet, darken, ensure_dir, hexc, lighten,
                    line, new, outline, poly, px, rect, save, vline)

INK = hexc("#3A2B26")


def shadow(img, cx, cy, w, h, a=60):
    """Ground shadow: one uniform alpha, hard pixel edge.

    Runs after ink(), and only on empty pixels, so it never eats into the body
    or the keyline and never leaves stray semi-transparent pixels behind.
    """
    for y in range(-h, h + 1):
        for x in range(-w, w + 1):
            if (x / w) ** 2 + (y / h) ** 2 <= 1:
                nx, ny = cx + x, cy + y
                if 0 <= nx < img.width and 0 <= ny < img.height and img.getpixel((nx, ny))[3] == 0:
                    img.putpixel((nx, ny), (20, 32, 20, a))


def ink(img):
    """Keyline pass, reused from common.outline.

    It is safe now that the ground shadow is laid in *after* this: nothing
    semi-transparent exists yet, so the outline can no longer trace the shadow
    (that produced a dark ring round every shadow plus two alpha values).
    """
    return outline(img, INK)


def blob_cells(blobs):
    """Union of hard-edged ellipses as a set of pixels."""
    cells = set()
    for cx, cy, rx, ry in blobs:
        for y in range(-ry, ry + 1):
            for x in range(-rx, rx + 1):
                if (x / rx) ** 2 + (y / ry) ** 2 <= 1:
                    cells.add((cx + x, cy + y))
    return cells


def ramp(img, cells, y0, y1, tones):
    """One vertical three-tone ramp over the whole union.

    A per-blob gradient made every overlap seam a different tone, which read as
    speckle once hue was removed. tones = [shadow, mid, light].
    """
    span = max(1, y1 - y0)
    for (x, y) in cells:
        t = (y - y0) / span
        img.putpixel((x, y), tones[2] if t < 0.38 else tones[1] if t < 0.72 else tones[0])


def cluster(img, x, y, w, h, c):
    """A deliberate highlight patch, instead of scattered single pixels."""
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if 0 <= xx < img.width and 0 <= yy < img.height and img.getpixel((xx, yy))[3]:
                img.putpixel((xx, yy), c)


def limb(img, x0, y0, x1, y1, c):
    """Solid 2px stair, so a thin diagonal branch stays 4-connected."""
    steps = max(abs(x1 - x0), abs(y1 - y0))
    if steps == 0:
        px(img, x0, y0, c)
        return
    for i in range(steps + 1):
        x = x0 + (x1 - x0) * i // steps
        y = y0 + (y1 - y0) * i // steps
        px(img, x, y, c)
        px(img, x + 1, y, c)


def tree(seed=1, tall=True, blossom=False):
    W, H = 32, 48 if tall else 36
    img = new(W, H)
    bark, bark_l, bark_d = hexc("#7A4E2E"), hexc("#8E5C36"), hexc("#5E3A22")
    # trunk
    for y in range(H - 18, H - 2):
        px(img, 15, y, bark)
        px(img, 16, y, bark_l)
        px(img, 17, y, bark_d)
    # fork: the trunk carries on into the canopy, so the notch between the
    # branches is bark and not a see-through hole
    for y in range(H - 26, H - 17):
        px(img, 15, y, bark)
        px(img, 16, y, bark_l)
        px(img, 17, y, bark_d)
        if y >= H - 23:
            px(img, 14, y, bark_d)
            px(img, 18, y, bark_d)
        if y >= H - 21:
            px(img, 13, y, bark_d)
            px(img, 19, y, bark_d)
    # branches: 2px stairs reaching into the leaf blobs
    limb(img, 16, H - 16, 11, H - 22, bark)
    limb(img, 16, H - 16, 20, H - 24, bark)
    # canopy: one ramp for the union, then a few deliberate light clusters
    greens = ([hexc("#4E9A3A"), hexc("#63B54A"), hexc("#7CCB5C")]
              if not blossom else [hexc("#C97BA8"), hexc("#E39AC2"), hexc("#F5BBDC")])
    cells = blob_cells(((16, 14, 10, 8), (9, 20, 7, 6), (23, 19, 7, 6), (16, 8, 8, 6)))
    ramp(img, cells, 2, 26, greens)
    hi = lighten(greens[2], 0.22)
    for (x, y, w, h) in ((10, 5, 3, 2), (7, 16, 3, 2), (20, 15, 3, 2)):
        cluster(img, x, y, w, h, hi)
    img = ink(img)
    shadow(img, 16, H - 5, 9, 4)
    return img


def bush(seed=2, flowers=False):
    rng = random.Random(seed)
    img = new(32, 32)
    cells = blob_cells(((16, 19, 10, 7), (9, 22, 6, 5), (23, 22, 6, 5)))
    greens = [hexc("#438A32"), hexc("#57A83E"), hexc("#6DBE4E")]
    ramp(img, cells, 12, 27, greens)
    hi = lighten(greens[2], 0.25)
    for (x, y, w, h) in ((11, 13, 3, 2), (6, 19, 2, 2), (22, 19, 2, 2)):
        cluster(img, x, y, w, h, hi)
    if flowers:
        cols = [hexc("#FFFFFF"), hexc("#FFD84D"), hexc("#F28AB2")]
        placed = 0
        for _ in range(60):
            if placed >= 8:
                break
            x = rng.randint(6, 24)
            y = rng.randint(14, 24)
            if not all(img.getpixel((x + dx, y + dy))[3] == 255
                       for dx in (0, 1) for dy in (0, 1)):
                continue
            rect(img, x, y, 2, 2, cols[placed % 3])
            px(img, x, y, lighten(cols[placed % 3], 0.25))
            placed += 1
    img = ink(img)
    shadow(img, 16, 27, 9, 3)
    return img



def flower_bed():
    img = new(32, 32)
    # iso planter
    poly(img, [(5, 18), (16, 23), (27, 18), (16, 13)], hexc("#9A6438"))
    poly(img, [(5, 18), (16, 23), (16, 26), (5, 21)], hexc("#7A4A28"))
    poly(img, [(27, 18), (16, 23), (16, 26), (27, 21)], hexc("#5E381E"))
    poly(img, [(7, 18), (16, 22), (25, 18), (16, 14)], hexc("#5E4626"))
    rng = random.Random(7)
    cols = [hexc("#F26C96"), hexc("#FFD84D"), hexc("#FFFFFF"), hexc("#B48CE8")]
    # only plant where the soil is solid, so no bloom floats over the air
    planted = 0
    for _ in range(80):
        if planted >= 12:
            break
        x = rng.randint(9, 23)
        y = rng.randint(13, 20)
        if img.getpixel((x, y))[3] != 255 or img.getpixel((x, y - 1))[3] != 255:
            continue
        c = cols[planted % 4]
        rect(img, x, y - 1, 2, 2, c)
        px(img, x, y - 1, lighten(c, 0.22))
        planted += 1
    img = ink(img)
    shadow(img, 16, 26, 10, 4)
    return img



def bench():
    img = new(32, 32)
    wood_l = hexc("#D2A46A")
    wood = hexc("#B07C46")
    wood_d = hexc("#8A5A32")
    wood_x = hexc("#6B4226")
    post = hexc("#5A5E68")
    post_l = hexc("#828692")
    # back posts
    rect(img, 5, 9, 2, 15, wood_d)
    rect(img, 25, 9, 2, 15, wood_d)
    # slatted backrest
    for y in (10, 13, 16):
        rect(img, 7, y, 18, 2, wood)
        rect(img, 7, y, 18, 1, wood_l)
    # seat
    rect(img, 5, 20, 22, 2, wood_l)
    rect(img, 5, 22, 22, 2, wood_d)
    # legs
    rect(img, 8, 24, 2, 4, post)
    rect(img, 22, 24, 2, 4, post)
    rect(img, 8, 24, 1, 4, post_l)
    img = ink(img)
    shadow(img, 16, 27, 11, 4)
    return img


def lamp():
    img = new(32, 44)
    vline(img, 16, 39, 14, hexc("#4A4650"))
    vline(img, 17, 39, 14, hexc("#6A6670"))
    px(img, 16, 39, hexc("#3A3640"))
    # head
    poly(img, [(12, 14), (20, 14), (22, 9), (10, 9)], hexc("#3A3640"))
    poly(img, [(12, 13), (20, 13), (21, 10), (11, 10)], hexc("#FFE9A8"))
    px(img, 15, 12, hexc("#FFF6D0"))
    px(img, 16, 13, hexc("#FFF6D0"))
    img = ink(img)
    shadow(img, 16, 39, 6, 3)
    return img


def fountain():
    img = new(32, 32)
    # basin
    poly(img, [(3, 18), (16, 25), (29, 18), (16, 11)], hexc("#8E8A80"))
    poly(img, [(6, 18), (16, 23), (26, 18), (16, 13)], hexc("#5AC8E8"))
    poly(img, [(6, 18), (16, 23), (16, 24), (6, 19)], hexc("#3AA8C8"))
    poly(img, [(3, 18), (16, 25), (16, 27), (3, 20)], hexc("#6E6A60"))
    poly(img, [(29, 18), (16, 25), (16, 27), (29, 20)], hexc("#54504A"))
    # spout
    vline(img, 16, 18, 10, hexc("#9A968C"))
    poly(img, [(13, 10), (19, 10), (18, 7), (14, 7)], hexc("#B8B4A8"))
    for (dx, dy) in ((-2, 5), (2, 4), (-1, 8)):
        px(img, 16 + dx, 10 + dy, hexc("#BFE9FF"))
    px(img, 16, 13, hexc("#E8FAFF"))
    img = ink(img)
    shadow(img, 16, 26, 11, 4)
    return img


def vending():
    img = new(32, 32)
    # cabinet
    poly(img, [(7, 10), (7, 26), (23, 26), (23, 10)], hexc("#D8DCE4"))
    poly(img, [(7, 10), (7, 26), (10, 27), (10, 11)], hexc("#A8AEB8"))
    poly(img, [(20, 10), (20, 26), (23, 26), (23, 10)], hexc("#B8BEC8"))
    rect(img, 10, 12, 10, 9, hexc("#3C5A7A"))
    for i in range(4):
        for j in range(2):
            rect(img, 11 + i * 2, 13 + j * 3, 2, 2, [hexc("#E06A5A"), hexc("#69B36C"),
                                                       hexc("#FFD84D"), hexc("#5C8FD6")][(i + j) % 4])
    rect(img, 11, 22, 6, 3, hexc("#3A3640"))
    img = ink(img)
    shadow(img, 16, 27, 8, 3)
    return img


def bike_rack():
    img = new(32, 32)
    for i in range(3):
        x = 8 + i * 6
        vline(img, x, 22, 14, hexc("#9AA6B8"))
        vline(img, x + 1, 22, 14, hexc("#6A7688"))
        px(img, x, 13, hexc("#C6D0DC"))
    # bikes
    for i in range(2):
        cx = 9 + i * 12
        for y in range(19, 23):
            px(img, cx, y, hexc("#3A3640"))
            px(img, cx + 1, y, hexc("#55505A"))
        px(img, cx - 1, 20, hexc("#E06A5A"))
        px(img, cx + 2, 20, hexc("#5C8FD6"))
    img = ink(img)
    shadow(img, 16, 25, 10, 3)
    return img


def notice_board():
    img = new(32, 34)
    vline(img, 8, 29, 12, hexc("#6E4A2E"))
    vline(img, 23, 29, 12, hexc("#6E4A2E"))
    poly(img, [(5, 8), (16, 3), (27, 8), (16, 13)], hexc("#6E4A2E"))
    rect(img, 6, 9, 20, 14, hexc("#B9824C"))
    rect(img, 7, 10, 18, 12, hexc("#E8DCC0"))
    for i, c in enumerate([hexc("#FFFFFF"), hexc("#FFE8A8"), hexc("#DCEBF7")]):
        rect(img, 9 + (i % 2) * 7, 12 + (i // 2) * 4, 5, 4, c)
        line(img, 9 + (i % 2) * 7, 13 + (i // 2) * 4, 12 + (i % 2) * 7, 13 + (i // 2) * 4,
             hexc("#A89878"))
    for x, y in ((6, 9), (25, 9), (6, 22), (25, 22)):
        px(img, x, y, hexc("#5C3A22"))
    img = ink(img)
    shadow(img, 16, 30, 8, 3)
    return img


def statue():
    img = new(32, 52)
    # plinth
    poly(img, [(8, 38), (16, 42), (24, 38), (16, 34)], hexc("#C8C4B8"))
    poly(img, [(8, 38), (16, 42), (16, 48), (8, 44)], hexc("#9A968C"))
    poly(img, [(24, 38), (16, 42), (16, 48), (24, 44)], hexc("#7A766C"))
    # figure in a robe
    poly(img, [(12, 36), (16, 22), (20, 36)], hexc("#D8D4C8"))
    poly(img, [(12, 36), (16, 22), (16, 36)], hexc("#B8B4A8"))
    circle_x, circle_y = 16, 17
    for y in range(-4, 5):
        for x in range(-3, 4):
            if x * x / 9 + y * y / 16 <= 1:
                px(img, circle_x + x, circle_y + y, hexc("#E8E4D8"))
    # raised arm: 2px stair so the limb reaches the shoulder and the book (the
    # old 1px Bresenham line was diagonal-only and fell apart into specks)
    limb(img, 23, 18, 17, 26, hexc("#D8D4C8"))
    rect(img, 22, 14, 5, 4, hexc("#D8B878"))
    img = ink(img)
    shadow(img, 16, 47, 10, 4)
    return img


def trash_bin():
    img = new(32, 32)
    poly(img, [(11, 12), (21, 12), (22, 25), (10, 25)], hexc("#5A8A6A"))
    poly(img, [(11, 12), (11, 25), (10, 25), (10, 12)], hexc("#3E6A4E"))
    for i in range(3):
        vline(img, 13 + i * 3, 14, 23, hexc("#4A7A5A"))
    poly(img, [(9, 10), (23, 10), (22, 13), (10, 13)], hexc("#7AAA8A"))
    img = ink(img)
    shadow(img, 16, 27, 5, 3)
    return img


def picnic_table():
    img = new(32, 32)
    poly(img, [(4, 16), (16, 22), (28, 16), (16, 10)], hexc("#B9824C"))
    poly(img, [(4, 16), (16, 22), (16, 24), (4, 18)], hexc("#8A5A32"))
    poly(img, [(28, 16), (16, 22), (16, 24), (28, 18)], hexc("#6E4626"))
    for x, y in ((8, 18), (24, 18)):
        vline(img, x, y, y + 7, hexc("#6E4626"))
    # benches
    poly(img, [(2, 20), (10, 24), (12, 23), (4, 19)], hexc("#C99258"))
    poly(img, [(28, 20), (22, 24), (20, 23), (26, 19)], hexc("#C99258"))
    img = ink(img)
    shadow(img, 16, 27, 10, 4)
    return img


def gate():
    """School gate, 64x64, used at the campus entrance."""
    img = new(64, 64)
    # two pillars
    for cx in (12, 52):
        poly(img, [(cx - 4, 26), (cx + 4, 26), (cx + 4, 54), (cx - 4, 54)], hexc("#D8C8A8"))
        poly(img, [(cx - 4, 26), (cx - 4, 54), (cx - 8, 52), (cx - 8, 24)], hexc("#B8A888"))
        poly(img, [(cx + 4, 26), (cx + 4, 54), (cx + 8, 52), (cx + 8, 24)], hexc("#9A8A6A"))
        for y in (34, 44):
            line(img, cx - 4, y, cx + 4, y, hexc("#A89878"))
        poly(img, [(cx - 6, 24), (cx + 6, 24), (cx + 6, 28), (cx - 6, 28)], hexc("#E8D8B8"))
        px(img, cx, 22, hexc("#E06A5A"))
        px(img, cx, 23, hexc("#E06A5A"))
    # arch sign
    poly(img, [(10, 20), (32, 10), (54, 20), (54, 26), (32, 16), (10, 26)], hexc("#4C6FA8"))
    poly(img, [(12, 20), (32, 12), (52, 20), (52, 23), (32, 15), (12, 23)], hexc("#F6E7C8"))
    # letters BHS
    for i, ch in enumerate("BHS"):
        x = 24 + i * 6
        rect(img, x, 17, 3, 4, hexc("#4A3B30"))
    # low walls
    for x0 in (4, 44):
        poly(img, [(x0, 50), (x0 + 16, 50), (x0 + 16, 54), (x0, 54)], hexc("#C8B898"))
        poly(img, [(x0, 54), (x0 + 16, 54), (x0 + 14, 57), (x0 + 2, 57)], hexc("#A89878"))
    img = ink(img)
    shadow(img, 32, 56, 22, 6)
    return img


# ------------------------------------------------------------------- effects
def smoke_frames():
    """Three puffs rising together; one alpha so the edge stays hard.

    The old version ramped alpha per row (five different values) and drifted the
    puffs by an offset that walked the top one off the canvas.
    """
    frames = []
    base = (245, 247, 250)                      # existing smoke white
    shade = darken(base + (255,), 0.12)[:3]     # underside, same alpha
    lit, low = base + (190,), shade + (190,)
    for f in range(4):
        img = new(24, 24)
        rise = (0, 1, 2, 1)[f]
        for (bx, by, r) in ((12, 16, 4), (10, 10, 3), (13, 5, 2)):
            cy = by - rise
            for y in range(-r, r + 1):
                for x in range(-r, r + 1):
                    if x * x + y * y <= r * r:
                        px(img, bx + x, cy + y, lit if x + y < 0 else low)
        frames.append(img)
    return frames


def emote_frames(name):
    """4-frame floating icons: book, note, heart, apple, zzz, ball."""
    frames = []
    for f in range(4):
        img = new(14, 14)
        # 1px rise only: an 11px icon plus keyline leaves no room for a 2px bob
        # inside a 14px canvas, so the old -2 frame was clipped by the top edge
        bob = (0, -1, -1, 0)[f]
        c = hexc("#F2C14E")
        if name == "book":
            rect(img, 3, 4 + bob, 8, 6, hexc("#3A2B26"))
            rect(img, 4, 5 + bob, 6, 4, hexc("#F6E7C8"))
            line(img, 7, 5 + bob, 7, 9 + bob, hexc("#C7B492"))
        elif name == "note":
            rect(img, 7, 3 + bob, 2, 7, hexc("#3A2B26"))
            poly(img, [(9, 3 + bob), (12, 5 + bob), (12, 7 + bob), (9, 6 + bob)], hexc("#3A2B26"))
            circle_mask(img, 5, 9 + bob, 3, hexc("#3A2B26"))
            circle_mask(img, 5, 9 + bob, 2, hexc("#E06A5A"))
        elif name == "heart":
            pts = [(7, 12 + bob), (2, 7 + bob), (2, 4 + bob), (4, 2 + bob),
                   (7, 4 + bob), (10, 2 + bob), (12, 4 + bob), (12, 7 + bob)]
            poly(img, pts, hexc("#3A2B26"))
            pts2 = [(7, 11 + bob), (3, 7 + bob), (3, 4 + bob), (4, 3 + bob),
                    (6, 3 + bob), (7, 5 + bob), (8, 3 + bob), (10, 3 + bob),
                    (11, 4 + bob), (11, 7 + bob)]
            poly(img, pts2, hexc("#E86A8A"))
        elif name == "apple":
            circle_mask(img, 7, 8 + bob, 4, hexc("#D9544A"))
            px(img, 7, 3 + bob, hexc("#6E4A2E"))
            px(img, 8, 3 + bob, hexc("#69B36C"))
            px(img, 9, 4 + bob, hexc("#69B36C"))
        elif name == "zzz":
            # 3x5 Z whose diagonal steps are 4-connected; the old one jumped a
            # diagonal and left three single-pixel orphans
            glyph = ("111", "001", "011", "110", "111")
            for i in range(3):
                ox, oy = 2 + i * 4, 8 - i * 3 + bob
                for yy, row in enumerate(glyph):
                    for xx, ch in enumerate(row):
                        if ch == "1":
                            px(img, ox + xx, oy + yy, hexc("#DCEBF7"))
        elif name == "ball":
            circle_mask(img, 7, 8 + bob, 4, hexc("#F08A3C"))
            line(img, 7, 4 + bob, 7, 12 + bob, hexc("#8C4A2A"))
        elif name == "sparkle":
            cx, cy = 7, 7 + bob
            for reach, c in ((5, hexc("#F2C14E")), (3, hexc("#FFF3B0"))):
                star(img, cx, cy, reach, c)
            px(img, cx, cy, hexc("#FFFFFF"))
            for d in (-1, 1):
                px(img, cx + d, cy, hexc("#FFFFFF"))
                px(img, cx, cy + d, hexc("#FFFFFF"))
        frames.append(img)
    return frames


def star(img, cx, cy, reach, c):
    """Four-point sparkle: wide waist, single-pixel tips, every row 4-connected."""
    for dy in range(-reach, reach + 1):
        if dy == 0:
            hw = reach
        elif abs(dy) <= 2:
            hw = min(reach, 3 - abs(dy))
        else:
            hw = 0
        for dx in range(-hw, hw + 1):
            px(img, cx + dx, cy + dy, c)


def circle_mask(img, cx, cy, r, c):
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            if x * x + y * y <= r * r:
                px(img, cx + x, cy + y, c)


def confetti_frames():
    frames = []
    rng = random.Random(99)
    cols = [hexc("#F26C96"), hexc("#FFD84D"), hexc("#69B36C"), hexc("#5C8FD6"), hexc("#B48CE8")]
    for f in range(4):
        img = new(32, 32)
        for i in range(14):
            x = (i * 7 + f * 3) % 28 + 1
            y = (i * 11 + f * 6) % 28 + 2
            px(img, x, y, cols[i % 5])
            px(img, x + 1, y, cols[(i + 1) % 5])
        frames.append(img)
    return frames


def build():
    ensure_dir(PREVIEW)
    entries = []
    props = {
        "tree_oak": tree(3, tall=True),
        "tree_pine": tree(5, tall=True),
        "tree_blossom": tree(8, tall=True, blossom=True),
        "bush": bush(2),
        "bush_flowers": bush(4, flowers=True),
        "flower_bed": flower_bed(),
        "bench": bench(),
        "lamp": lamp(),
        "fountain": fountain(),
        "vending": vending(),
        "bike_rack": bike_rack(),
        "notice_board": notice_board(),
        "statue": statue(),
        "trash": trash_bin(),
        "picnic": picnic_table(),
        "gate": gate(),
    }
    for name, img in props.items():
        save(img, f"props/{name}.png")
        entries.append((img, name))
    for i, fr in enumerate(smoke_frames()):
        save(fr, f"fx/smoke_{i}.png")
        entries.append((fr, f"smoke{i}"))
    for name in ("book", "note", "heart", "apple", "zzz", "ball", "sparkle"):
        for i, fr in enumerate(emote_frames(name)):
            save(fr, f"fx/{name}_{i}.png")
        entries.append((emote_frames(name)[0], name))
    for i, fr in enumerate(confetti_frames()):
        save(fr, f"fx/confetti_{i}.png")
        entries.append((fr, f"confetti{i}"))
    contact_sheet(entries, f"{PREVIEW}/props_sheet.png", scale=3, cols=7, label_h=10)


if __name__ == "__main__":
    build()
    print("props written")
