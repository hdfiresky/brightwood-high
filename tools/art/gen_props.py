"""Campus props and effect animations.

Props sit on a single 32x16 tile (tall ones are 32x48). Effects are small
animated sprites used above facilities and characters.
"""
from __future__ import annotations

import math
import random

from PIL import Image

from common import (PREVIEW, contact_sheet, darken, ensure_dir, hexc, lighten,
                    line, mix, new, outline, poly, px, rect, save, vline)

INK = hexc("#3A2B26", 220)


def shadow(img, cx, cy, w, h, a=60):
    for y in range(-h, h + 1):
        for x in range(-w, w + 1):
            if (x / w) ** 2 + (y / h) ** 2 <= 1:
                px(img, cx + x, cy + y, (20, 32, 20, a))


def tree(seed=1, tall=True, blossom=False):
    rng = random.Random(seed)
    W, H = 32, 48 if tall else 36
    img = new(W, H)
    shadow(img, 16, H - 4, 9, 4)
    # trunk
    for y in range(H - 18, H - 2):
        px(img, 15, y, hexc("#7A4E2E"))
        px(img, 16, y, hexc("#8E5C36"))
        px(img, 17, y, hexc("#5E3A22"))
    line(img, 16, H - 16, 11, H - 22, hexc("#7A4E2E"))
    line(img, 16, H - 16, 20, H - 24, hexc("#7A4E2E"))
    # canopy blobs
    greens = ([hexc("#4E9A3A"), hexc("#63B54A"), hexc("#7CCB5C")]
              if not blossom else [hexc("#C97BA8"), hexc("#E39AC2"), hexc("#F5BBDC")])
    blobs = [(16, 14, 10, 8), (9, 20, 7, 6), (23, 19, 7, 6), (16, 8, 8, 6)]
    for (cx, cy, rx, ry) in blobs:
        for y in range(-ry, ry + 1):
            for x in range(-rx, rx + 1):
                if (x / rx) ** 2 + (y / ry) ** 2 <= 1.0:
                    t = (y + ry) / (2 * ry)
                    c = greens[2] if t < 0.35 else (greens[1] if t < 0.7 else greens[0])
                    if rng.random() < 0.12:
                        c = lighten(c, 0.18)
                    px(img, cx + x, cy + y, c)
    # highlight leaves
    for _ in range(8):
        x = rng.randint(6, 25)
        y = rng.randint(4, 20)
        if img.getpixel((x, y))[3] > 0:
            px(img, x, y, lighten(img.getpixel((x, y)), 0.3))
    img = outline(img, INK)
    return img


def bush(seed=2, flowers=False):
    rng = random.Random(seed)
    img = new(32, 32)
    shadow(img, 16, 27, 9, 3)
    for (cx, cy, rx, ry) in ((16, 19, 10, 7), (9, 22, 6, 5), (23, 22, 6, 5)):
        for y in range(-ry, ry + 1):
            for x in range(-rx, rx + 1):
                if (x / rx) ** 2 + (y / ry) ** 2 <= 1:
                    t = (y + ry) / (2 * ry)
                    c = hexc("#6DBE4E") if t < 0.4 else (hexc("#57A83E") if t < 0.75 else hexc("#438A32"))
                    px(img, cx + x, cy + y, c)
    if flowers:
        for i in range(8):
            x = rng.randint(7, 24)
            y = rng.randint(14, 24)
            if img.getpixel((x, y))[3] > 0:
                c = [hexc("#FFFFFF"), hexc("#FFD84D"), hexc("#F28AB2")][i % 3]
                px(img, x, y, c)
    return outline(img, INK)


def flower_bed():
    img = new(32, 32)
    shadow(img, 16, 26, 10, 4)
    # iso planter
    poly(img, [(5, 18), (16, 23), (27, 18), (16, 13)], hexc("#9A6438"))
    poly(img, [(5, 18), (16, 23), (16, 26), (5, 21)], hexc("#7A4A28"))
    poly(img, [(27, 18), (16, 23), (16, 26), (27, 21)], hexc("#5E381E"))
    poly(img, [(7, 18), (16, 22), (25, 18), (16, 14)], hexc("#5E4626"))
    rng = random.Random(7)
    for i in range(12):
        x = rng.randint(9, 23)
        y = rng.randint(12, 20)
        c = [hexc("#F26C96"), hexc("#FFD84D"), hexc("#FFFFFF"), hexc("#B48CE8")][i % 4]
        px(img, x, y, c)
        px(img, x, y - 1, lighten(c, 0.2))
        if i % 2:
            px(img, x + 1, y, c)
    return outline(img, INK)


def bench():
    img = new(32, 32)
    shadow(img, 16, 26, 10, 4)
    # iso seat
    poly(img, [(4, 18), (16, 24), (28, 18), (16, 12)], hexc("#3E2C22"))
    poly(img, [(5, 18), (16, 23), (27, 18), (16, 13)], hexc("#B9824C"))
    poly(img, [(5, 20), (16, 25), (16, 27), (5, 22)], hexc("#8A5A32"))
    poly(img, [(27, 20), (16, 25), (16, 27), (27, 22)], hexc("#6E4626"))
    # backrest
    poly(img, [(6, 10), (6, 17), (26, 17), (26, 10)], hexc("#00000000"))
    for i in range(3):
        y = 11 + i * 2
        line(img, 8, y + 1, 24, y + 9, hexc("#C99258"))
        line(img, 8, y + 2, 24, y + 10, hexc("#8A5A32"))
    for x, y in ((8, 12), (24, 20)):
        vline(img, x, y - 6, y + 1, hexc("#6A6E78"))
    return outline(img, INK)


def lamp():
    img = new(32, 44)
    shadow(img, 16, 39, 6, 3)
    vline(img, 16, 39, 14, hexc("#4A4650"))
    vline(img, 17, 39, 14, hexc("#6A6670"))
    px(img, 16, 39, hexc("#3A3640"))
    # head
    poly(img, [(12, 14), (20, 14), (22, 9), (10, 9)], hexc("#3A3640"))
    poly(img, [(12, 13), (20, 13), (21, 10), (11, 10)], hexc("#FFE9A8"))
    px(img, 15, 12, hexc("#FFF6D0"))
    px(img, 16, 13, hexc("#FFF6D0"))
    return outline(img, INK)


def fountain():
    img = new(32, 32)
    shadow(img, 16, 26, 11, 4)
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
    return outline(img, INK)


def vending():
    img = new(32, 32)
    shadow(img, 16, 27, 8, 3)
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
    return outline(img, INK)


def bike_rack():
    img = new(32, 32)
    shadow(img, 16, 25, 10, 3)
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
        px(img, cx - 2, 20, hexc("#E06A5A"))
        px(img, cx + 3, 20, hexc("#5C8FD6"))
    return outline(img, INK)


def notice_board():
    img = new(32, 34)
    shadow(img, 16, 30, 8, 3)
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
    return outline(img, INK)


def statue():
    img = new(32, 52)
    shadow(img, 16, 47, 10, 4)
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
    # raised arm + book
    line(img, 19, 24, 24, 18, hexc("#D8D4C8"))
    rect(img, 22, 14, 5, 4, hexc("#D8B878"))
    return outline(img, INK)


def trash_bin():
    img = new(32, 32)
    shadow(img, 16, 27, 5, 3)
    poly(img, [(11, 12), (21, 12), (22, 25), (10, 25)], hexc("#5A8A6A"))
    poly(img, [(11, 12), (11, 25), (10, 25), (10, 12)], hexc("#3E6A4E"))
    for i in range(3):
        vline(img, 13 + i * 3, 14, 23, hexc("#4A7A5A"))
    poly(img, [(9, 10), (23, 10), (22, 13), (10, 13)], hexc("#7AAA8A"))
    return outline(img, INK)


def picnic_table():
    img = new(32, 32)
    shadow(img, 16, 27, 10, 4)
    poly(img, [(4, 16), (16, 22), (28, 16), (16, 10)], hexc("#B9824C"))
    poly(img, [(4, 16), (16, 22), (16, 24), (4, 18)], hexc("#8A5A32"))
    poly(img, [(28, 16), (16, 22), (16, 24), (28, 18)], hexc("#6E4626"))
    for x, y in ((8, 18), (24, 18)):
        vline(img, x, y, y + 7, hexc("#6E4626"))
    # benches
    poly(img, [(2, 20), (10, 24), (12, 23), (4, 19)], hexc("#C99258"))
    poly(img, [(28, 20), (22, 24), (20, 23), (26, 19)], hexc("#C99258"))
    return outline(img, INK)


def gate():
    """School gate, 64x64, used at the campus entrance."""
    img = new(64, 64)
    shadow(img, 32, 56, 22, 6)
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
    return outline(img, INK)


# ------------------------------------------------------------------- effects
def smoke_frames():
    frames = []
    for f in range(4):
        img = new(24, 24)
        for i, (bx, by, r) in enumerate(((12, 16, 4), (10, 10, 3), (13, 5, 2))):
            off = (f * 2 + i * 3) % 6
            cy = by - off
            for y in range(-r, r + 1):
                for x in range(-r, r + 1):
                    if x * x + y * y <= r * r:
                        a = 200 - abs(y) * 12
                        px(img, bx + x, cy + y, (245, 247, 250, max(60, a)))
        frames.append(img)
    return frames


def emote_frames(name):
    """4-frame floating icons: book, note, heart, apple, zzz, ball."""
    frames = []
    for f in range(4):
        img = new(14, 14)
        bob = (0, -1, -2, -1)[f]
        c = hexc("#F2C14E")
        if name == "book":
            rect(img, 3, 4 + bob, 8, 6, hexc("#3A2B26"))
            rect(img, 4, 5 + bob, 6, 4, hexc("#F6E7C8"))
            line(img, 7, 5 + bob, 7, 9 + bob, hexc("#C7B492"))
        elif name == "note":
            rect(img, 7, 3 + bob, 2, 7, hexc("#3A2B26"))
            poly(img, [(9, 3 + bob), (12, 5 + bob), (12, 7 + bob), (9, 6 + bob)], hexc("#3A2B26"))
            circle_mask(img, 5, 10 + bob, 3, hexc("#3A2B26"))
            circle_mask(img, 5, 10 + bob, 2, hexc("#E06A5A"))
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
            zs = [("111", "001", "010", "100", "111"),
                  ("011", "001", "010", "100", "110"),
                  ("011", "001", "010", "100", "110")]
            for i, rows in enumerate(zs):
                ox, oy = 2 + i * 3, 8 - i * 3 + bob
                for yy, row in enumerate(rows):
                    for xx, ch in enumerate(row):
                        if ch == "1":
                            px(img, ox + xx, oy + yy, hexc("#DCEBF7"))
        elif name == "ball":
            circle_mask(img, 7, 8 + bob, 4, hexc("#F08A3C"))
            line(img, 7, 4 + bob, 7, 12 + bob, hexc("#8C4A2A"))
        elif name == "sparkle":
            cx, cy = 7, 7 + bob
            for r, c in ((5, hexc("#F2C14E")), (3, hexc("#FFF3B0")), (1, hexc("#FFFFFF"))):
                for d in range(-r, r + 1):
                    px(img, cx + d, cy, c)
                    px(img, cx, cy + d, c)
                for d in range(-r + 1, r):
                    if abs(d) % 2 == 0:
                        px(img, cx + d, cy + d if d > 0 else cy + d, c)
        frames.append(img)
    return frames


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
            x = (i * 7 + f * 3) % 30 + 1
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
