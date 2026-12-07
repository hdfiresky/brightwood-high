"""UI kit: nine-slice panels, buttons, icons, badges and emote bubbles."""
from __future__ import annotations

from PIL import Image, ImageDraw

from common import (ASSETS, PREVIEW, contact_sheet, darken, ensure_dir, hexc,
                    lighten, line, mix, new, outline, poly, px, rect, save,
                    save_raw, vline)

INK = hexc("#4A3B30")
CREAM = hexc("#F8EFD8")
CREAM_D = hexc("#E0CFAC")
GOLD = hexc("#F2C14E")
GOLD_D = hexc("#B8862E")
BLUE = hexc("#5C8FD6")
RED = hexc("#E06A5A")
GREEN = hexc("#69B36C")
PURPLE = hexc("#9A7BC9")
WHITE = hexc("#FFFFFF")


def chamfer_rect(img, x, y, w, h, cut, fill):
    """Filled rect with cut corners; far edge inclusive, matching rect()."""
    x1, y1 = x + w - 1, y + h - 1
    poly(img, [(x + cut, y), (x1 - cut, y), (x1, y + cut), (x1, y1 - cut),
               (x1 - cut, y1), (x + cut, y1), (x, y1 - cut), (x, y + cut)], fill)


def panel(name, fill, border, shade, accent=None):
    img = new(32, 32)
    chamfer_rect(img, 1, 1, 30, 30, 3, border)
    chamfer_rect(img, 2, 2, 28, 28, 2, fill)
    # top inner highlight and bottom shade
    for x in range(4, 28):
        px(img, x, 3, lighten(fill, 0.4))
        px(img, x, 28, shade)
    for y in range(4, 28):
        px(img, 3, y, lighten(fill, 0.25))
        px(img, 28, y, shade)
    if accent:
        for x in range(5, 27):
            px(img, x, 5, accent)
        for x in range(5, 27):
            px(img, x, 6, darken(accent, 0.15))
    save(img, f"ui/{name}.png")
    return img


def button(name, fill):
    img = new(32, 24)
    chamfer_rect(img, 1, 1, 30, 22, 3, INK)
    chamfer_rect(img, 2, 2, 28, 20, 2, fill)
    for x in range(4, 28):
        px(img, x, 3, lighten(fill, 0.35))
        px(img, x, 20, darken(fill, 0.25))
    for y in range(4, 20):
        px(img, 3, y, lighten(fill, 0.18))
        px(img, 28, y, darken(fill, 0.3))
    save(img, f"ui/{name}.png")
    return img


# --------------------------------------------------------------------- icons
def icon_canvas():
    return new(24, 24)


def circle(img, cx, cy, r, c, ole=None):
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            if x * x + y * y <= r * r:
                px(img, cx + x, cy + y, c)
    if ole:
        for y in range(-r - 1, r + 2):
            for x in range(-r - 1, r + 2):
                d2 = x * x + y * y
                if r * r < d2 <= (r + 1) * (r + 1):
                    px(img, cx + x, cy + y, ole)


def icon_coin():
    img = icon_canvas()
    circle(img, 12, 12, 9, GOLD_D)
    circle(img, 12, 12, 8, GOLD)
    circle(img, 12, 12, 6, lighten(GOLD, 0.25))
    # dollar sign
    for y in range(6, 18):
        px(img, 12, y, GOLD_D)
    for x in range(9, 16):
        px(img, x, 8, GOLD_D)
        px(img, x, 14, GOLD_D)
    px(img, 9, 9, GOLD_D)
    px(img, 15, 12, GOLD_D)
    px(img, 9, 13, GOLD_D)
    return img


def icon_cap():
    img = icon_canvas()
    poly(img, [(12, 5), (22, 10), (12, 15), (2, 10)], INK)
    poly(img, [(12, 6), (20, 10), (12, 14), (4, 10)], hexc("#3B4C7E"))
    poly(img, [(11, 6), (19, 10), (12, 13), (5, 10)], hexc("#50649E"))
    line(img, 12, 14, 12, 19, GOLD)
    px(img, 12, 20, GOLD)
    px(img, 13, 19, GOLD_D)
    return img


def icon_star():
    img = icon_canvas()
    pts = []
    import math
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        r = 10 if i % 2 == 0 else 4.5
        pts.append((12 + math.cos(ang) * r, 12 + math.sin(ang) * r))
    poly(img, [(round(x), round(y)) for x, y in pts], INK)
    pts2 = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        r = 9 if i % 2 == 0 else 3.6
        pts2.append((12 + math.cos(ang) * r, 12 + math.sin(ang) * r))
    poly(img, [(round(x), round(y)) for x, y in pts2], GOLD)
    poly(img, [(10, 6), (12, 5), (12, 10), (8, 10)], lighten(GOLD, 0.4))
    return img


def icon_book():
    img = icon_canvas()
    rect(img, 3, 5, 18, 15, INK)
    rect(img, 4, 6, 16, 13, hexc("#F6E7C8"))
    for x in range(6, 18):
        px(img, x, 6, hexc("#D9C7A3"))
    line(img, 12, 6, 12, 18, hexc("#B8A483"))
    for y in range(9, 16):
        px(img, 6, y, hexc("#C7B492"))
        px(img, 14, y, hexc("#C7B492"))
    rect(img, 3, 18, 18, 3, hexc("#4E8FD8"))
    return img


def icon_flask():
    img = icon_canvas()
    poly(img, [(9, 3), (15, 3), (15, 8), (21, 19), (3, 19), (9, 8)], INK)
    poly(img, [(10, 4), (14, 4), (14, 8), (19, 18), (5, 18), (10, 8)], hexc("#BFE8F2"))
    poly(img, [(6, 14), (18, 14), (19, 18), (5, 18)], hexc("#5AC8A8"))
    poly(img, [(7, 15), (10, 15), (8, 17), (5, 17)], hexc("#8FE8C8"))
    px(img, 8, 20, hexc("#3A7A8A"))
    return img


def icon_fork():
    img = icon_canvas()
    # plate
    circle(img, 12, 15, 8, INK)
    circle(img, 12, 15, 7, hexc("#F4EEE0"))
    circle(img, 12, 15, 4, hexc("#DCD2BE"))
    # fork
    for x in (8, 10, 12):
        rect(img, x, 2, 1, 6, hexc("#C9CFD8"))
    rect(img, 8, 6, 5, 2, hexc("#C9CFD8"))
    rect(img, 10, 8, 1, 6, hexc("#C9CFD8"))
    return img


def icon_ball():
    img = icon_canvas()
    circle(img, 12, 12, 9, INK)
    circle(img, 12, 12, 8, hexc("#F08A3C"))
    for y in range(4, 21):
        px(img, 12, y, hexc("#8C4A2A"))
    for x in range(4, 21):
        px(img, x, 12, hexc("#8C4A2A"))
    px(img, 8, 6, hexc("#FFC08A"))
    px(img, 9, 5, hexc("#FFC08A"))
    return img


def icon_note():
    img = icon_canvas()
    rect(img, 12, 4, 2, 12, INK)
    poly(img, [(14, 4), (21, 6), (21, 9), (14, 7)], INK)
    circle(img, 10, 17, 4, INK)
    circle(img, 10, 16, 3, hexc("#F2C14E"))
    return img


def icon_flower():
    img = icon_canvas()
    c = hexc("#F06C96")
    for (dx, dy) in ((0, -7), (6, -3), (4, 5), (-4, 5), (-6, -3)):
        circle(img, 12 + dx, 11 + dy, 4, c)
    circle(img, 12, 11, 4, hexc("#FFD84D"))
    circle(img, 12, 11, 2, hexc("#E8A82E"))
    line(img, 12, 15, 12, 22, hexc("#4E9636"))
    px(img, 13, 19, hexc("#69B36C"))
    px(img, 14, 18, hexc("#69B36C"))
    return img


def icon_hammer():
    img = icon_canvas()
    poly(img, [(4, 16), (12, 20), (10, 22), (2, 18)], INK)
    poly(img, [(10, 8), (20, 13), (16, 20), (7, 15)], INK)
    poly(img, [(11, 9), (19, 13), (16, 18), (8, 14)], hexc("#9AA6B8"))
    poly(img, [(12, 10), (17, 12), (16, 14), (11, 12)], hexc("#C6D0DC"))
    return img


def icon_clock():
    img = icon_canvas()
    circle(img, 12, 12, 10, INK)
    circle(img, 12, 12, 9, CREAM)
    circle(img, 12, 12, 7, hexc("#FFF9E8"))
    line(img, 12, 12, 12, 6, INK)
    line(img, 12, 12, 17, 15, INK)
    px(img, 12, 12, hexc("#D05A4A"))
    return img


def icon_play():
    img = icon_canvas()
    poly(img, [(8, 5), (19, 12), (8, 19)], INK)
    poly(img, [(9, 7), (17, 12), (9, 17)], hexc("#8BD18C"))
    return img


def icon_pause():
    img = icon_canvas()
    rect(img, 6, 5, 4, 15, INK)
    rect(img, 14, 5, 4, 15, INK)
    rect(img, 7, 6, 2, 13, CREAM)
    rect(img, 15, 6, 2, 13, CREAM)
    return img


def icon_ff():
    img = icon_canvas()
    for ox in (0, 8):
        poly(img, [(3 + ox, 6), (12 + ox, 12), (3 + ox, 18)], INK)
        poly(img, [(4 + ox, 8), (10 + ox, 12), (4 + ox, 16)], hexc("#F2C14E"))
    return img


def icon_close():
    img = icon_canvas()
    for i in range(13):
        rect(img, 6 + i, 6 + i, 3, 3, INK)
        rect(img, 17 - i, 6 + i, 3, 3, INK)
    for i in range(11):
        px(img, 7 + i, 7 + i, CREAM)
        px(img, 16 - i, 7 + i, CREAM)
    return img


def icon_plus():
    img = icon_canvas()
    rect(img, 10, 4, 4, 16, INK)
    rect(img, 4, 10, 16, 4, INK)
    rect(img, 11, 5, 2, 14, CREAM)
    rect(img, 5, 11, 14, 2, CREAM)
    return img


def icon_check():
    img = icon_canvas()
    for i in range(6):
        rect(img, 4 + i, 11 + i, 3, 3, INK)
    for i in range(9):
        rect(img, 9 + i, 16 - i, 3, 3, INK)
    for i in range(5):
        px(img, 5 + i, 12 + i, CREAM)
    for i in range(7):
        px(img, 10 + i, 15 - i, CREAM)
    return img


def icon_heart():
    img = icon_canvas()
    pts = [(12, 21), (3, 12), (3, 7), (6, 4), (10, 4), (12, 7), (14, 4), (18, 4),
           (21, 7), (21, 12)]
    poly(img, pts, INK)
    pts2 = [(12, 19), (5, 12), (5, 8), (7, 6), (10, 6), (12, 9), (14, 6), (17, 6),
            (19, 8), (19, 12)]
    poly(img, pts2, hexc("#E86A8A"))
    px(img, 7, 7, hexc("#FFB0C0"))
    px(img, 8, 7, hexc("#FFB0C0"))
    return img


def icon_bolt():
    img = icon_canvas()
    poly(img, [(13, 2), (5, 13), (10, 13), (8, 22), (18, 10), (12, 10)], INK)
    poly(img, [(13, 4), (7, 12), (12, 12), (10, 19), (16, 11), (11, 11)], hexc("#FFD84D"))
    return img


def icon_trophy():
    img = icon_canvas()
    poly(img, [(6, 3), (18, 3), (17, 12), (12, 16), (7, 12)], INK)
    poly(img, [(7, 4), (17, 4), (16, 11), (12, 14), (8, 11)], GOLD)
    for sx in (3, 18):
        rect(img, sx, 5, 3, 5, GOLD_D)
    rect(img, 10, 15, 4, 4, GOLD_D)
    rect(img, 8, 19, 8, 3, hexc("#8C6630"))
    return img


def icon_school():
    img = icon_canvas()
    rect(img, 3, 9, 18, 12, INK)
    rect(img, 4, 10, 16, 10, CREAM)
    poly(img, [(2, 9), (12, 3), (22, 9)], hexc("#C05A4E"))
    rect(img, 10, 13, 4, 7, hexc("#8C5A3A"))
    for x in (5, 15):
        rect(img, x, 12, 4, 4, hexc("#8FC8E8"))
    rect(img, 11, 1, 2, 4, INK)
    return img


def icon_people():
    img = icon_canvas()
    for cx, c in ((8, hexc("#5C8FD6")), (16, hexc("#E06A5A"))):
        circle(img, cx, 9, 4, INK)
        circle(img, cx, 9, 3, hexc("#F8D3AC"))
        poly(img, [(cx - 5, 21), (cx - 4, 15), (cx + 4, 15), (cx + 5, 21)], INK)
        poly(img, [(cx - 4, 21), (cx - 3, 16), (cx + 3, 16), (cx + 4, 21)], c)
    return img


def icon_settings():
    img = icon_canvas()
    circle(img, 12, 12, 9, INK)
    circle(img, 12, 12, 8, hexc("#A8B2C2"))
    for i in range(6):
        import math
        a = i * math.pi / 3
        x = 12 + math.cos(a) * 9
        y = 12 + math.sin(a) * 9
        rect(img, round(x) - 2, round(y) - 2, 4, 4, INK)
    circle(img, 12, 12, 4, INK)
    circle(img, 12, 12, 3, hexc("#5A6478"))
    return img


def icon_bed():
    img = icon_canvas()
    rect(img, 3, 10, 18, 8, INK)
    rect(img, 4, 11, 16, 6, hexc("#8FB4DC"))
    rect(img, 4, 8, 7, 4, CREAM)
    rect(img, 12, 8, 8, 4, CREAM)
    rect(img, 3, 17, 2, 4, hexc("#8C5A3A"))
    rect(img, 19, 17, 2, 4, hexc("#8C5A3A"))
    return img


def icon_calendar():
    img = icon_canvas()
    rect(img, 3, 5, 18, 16, INK)
    rect(img, 4, 7, 16, 13, CREAM)
    rect(img, 4, 7, 16, 4, hexc("#E06A5A"))
    for x in (6, 14):
        rect(img, x, 3, 3, 3, INK)
    for y in (13, 17):
        for x in range(6, 19, 4):
            px(img, x, y, hexc("#A89878"))
    return img


def icon_medal():
    img = icon_canvas()
    poly(img, [(6, 2), (10, 2), (12, 11), (8, 11)], hexc("#5C8FD6"))
    poly(img, [(14, 2), (18, 2), (16, 11), (12, 11)], hexc("#E06A5A"))
    circle(img, 12, 15, 7, INK)
    circle(img, 12, 15, 6, GOLD)
    circle(img, 12, 15, 4, lighten(GOLD, 0.25))
    rect(img, 11, 12, 2, 4, GOLD_D)
    rect(img, 9, 14, 6, 2, GOLD_D)
    return img


def icon_up():
    img = icon_canvas()
    poly(img, [(12, 4), (21, 13), (15, 13), (15, 20), (9, 20), (9, 13), (3, 13)], INK)
    poly(img, [(12, 6), (18, 12), (14, 12), (14, 19), (10, 19), (10, 12), (6, 12)],
         hexc("#8BD18C"))
    return img


def icon_trash():
    img = icon_canvas()
    rect(img, 6, 6, 12, 4, INK)
    rect(img, 7, 10, 10, 11, INK)
    rect(img, 8, 11, 8, 9, hexc("#A8B2C2"))
    for x in (10, 12, 14):
        line(img, x, 13, x, 18, hexc("#6E7A8C"))
    rect(img, 9, 4, 6, 3, INK)
    return img


def icon_speed():
    img = icon_canvas()
    poly(img, [(4, 6), (12, 12), (4, 18)], INK)
    poly(img, [(12, 6), (20, 12), (12, 18)], INK)
    poly(img, [(5, 8), (10, 12), (5, 16)], hexc("#FFD84D"))
    poly(img, [(13, 8), (18, 12), (13, 16)], hexc("#FFD84D"))
    return img


ICONS = {
    "coin": icon_coin, "cap": icon_cap, "star": icon_star, "book": icon_book,
    "flask": icon_flask, "fork": icon_fork, "ball": icon_ball, "note": icon_note,
    "flower": icon_flower, "hammer": icon_hammer, "clock": icon_clock,
    "play": icon_play, "pause": icon_pause, "ff": icon_ff, "close": icon_close,
    "plus": icon_plus, "check": icon_check, "heart": icon_heart, "bolt": icon_bolt,
    "trophy": icon_trophy, "school": icon_school, "people": icon_people,
    "settings": icon_settings, "bed": icon_bed, "calendar": icon_calendar,
    "medal": icon_medal, "up": icon_up, "trash": icon_trash, "speed": icon_speed,
}

FACILITY_ICONS = {
    "classroom": "book", "library": "book", "laboratory": "flask",
    "cafeteria": "fork", "gym": "ball", "clubroom": "note",
    "garden": "flower", "playground": "ball", "office": "star",
}


def facility_badge_icon(name):
    """Small 16x16 facility glyphs for build cards."""
    img = new(16, 16)
    fn = {"book": icon_book, "flask": icon_flask, "fork": icon_fork,
          "ball": icon_ball, "note": icon_note, "flower": icon_flower,
          "star": icon_star}[FACILITY_ICONS[name]]
    big = fn()
    # downscale by picking every 1.5 px is ugly; instead draw a simple glyph
    img = new(16, 16)
    if name == "classroom":
        rect(img, 2, 6, 12, 8, hexc("#C05A4E"))
        rect(img, 3, 7, 10, 6, CREAM)
        rect(img, 6, 10, 4, 3, hexc("#8C5A3A"))
        poly(img, [(1, 6), (8, 2), (15, 6)], hexc("#E06A5A"))
    elif name == "library":
        rect(img, 2, 3, 12, 11, hexc("#4C6FA8"))
        rect(img, 3, 4, 10, 9, hexc("#F6E7C8"))
        line(img, 8, 4, 8, 12, hexc("#B8A483"))
        for y in range(6, 11, 2):
            line(img, 4, y, 7, y, hexc("#C7B492"))
            line(img, 9, y, 12, y, hexc("#C7B492"))
    elif name == "laboratory":
        poly(img, [(6, 2), (10, 2), (10, 6), (14, 13), (2, 13), (6, 6)], hexc("#BFE8F2"))
        poly(img, [(4, 9), (12, 9), (13, 12), (3, 12)], hexc("#5AC8A8"))
        px(img, 8, 4, hexc("#FFFFFF"))
    elif name == "cafeteria":
        circle(img, 8, 8, 6, hexc("#F4EEE0"))
        circle(img, 8, 8, 4, hexc("#E8A82E"))
        rect(img, 7, 1, 2, 5, hexc("#C9CFD8"))
    elif name == "gym":
        circle(img, 8, 8, 6, hexc("#F08A3C"))
        line(img, 8, 2, 8, 14, hexc("#8C4A2A"))
        line(img, 2, 8, 14, 8, hexc("#8C4A2A"))
    elif name == "clubroom":
        rect(img, 6, 2, 2, 9, INK)
        rect(img, 8, 2, 5, 3, INK)
        circle(img, 5, 12, 3, INK)
    elif name == "garden":
        for (dx, dy) in ((0, -3), (3, 0), (0, 3), (-3, 0)):
            circle(img, 8 + dx, 7 + dy, 2, hexc("#F06C96"))
        circle(img, 8, 7, 2, GOLD)
        line(img, 8, 10, 8, 15, hexc("#4E9636"))
    elif name == "playground":
        rect(img, 2, 4, 2, 11, hexc("#C05A4E"))
        rect(img, 12, 4, 2, 11, hexc("#C05A4E"))
        line(img, 3, 4, 13, 4, hexc("#C05A4E"))
        line(img, 5, 5, 5, 10, hexc("#DCD2BE"))
        line(img, 10, 5, 10, 10, hexc("#DCD2BE"))
        rect(img, 4, 10, 3, 2, hexc("#69B36C"))
        rect(img, 9, 10, 3, 2, hexc("#69B36C"))
    elif name == "office":
        rect(img, 3, 6, 10, 8, CREAM)
        poly(img, [(1, 6), (8, 1), (15, 6)], hexc("#69B36C"))
        rect(img, 7, 9, 3, 5, hexc("#8C5A3A"))
    return img


def bubble():
    img = new(20, 18)
    chamfer_rect(img, 1, 1, 18, 13, 3, INK)
    chamfer_rect(img, 2, 2, 16, 11, 2, CREAM)
    # tail: base on the body's bottom border, tapering to a 1 px point with a
    # pixel of air below it so nothing is cut off by the canvas edge
    poly(img, [(7, 13), (12, 13), (9, 16)], INK)
    poly(img, [(8, 12), (11, 12), (9, 15)], CREAM)
    return img


def badge():
    img = new(12, 12)
    circle(img, 6, 6, 5, INK)
    circle(img, 6, 6, 4, GOLD)
    circle(img, 6, 6, 3, lighten(GOLD, 0.2))
    # star
    px(img, 6, 4, GOLD_D)
    px(img, 5, 5, GOLD_D)
    px(img, 6, 5, GOLD_D)
    px(img, 7, 5, GOLD_D)
    px(img, 6, 6, GOLD_D)
    return img


def build():
    ensure_dir(PREVIEW)
    entries = []
    panels = [
        ("panel_cream", CREAM, INK, CREAM_D, None),
        ("panel_dark", hexc("#3C4A5E"), hexc("#1E2634"), hexc("#2A3444"), hexc("#4E5E76")),
        ("panel_blue", hexc("#5C8FD6"), hexc("#2E4A7A"), hexc("#4776B8"), hexc("#8FB8EE")),
        ("panel_gold", hexc("#F2D79A"), hexc("#8C6630"), hexc("#D9B878"), hexc("#FFF0C8")),
    ]
    for name, fill, border, shade, accent in panels:
        entries.append((panel(name, fill, border, shade, accent), name))
    for name, c in (("btn_red", RED), ("btn_green", GREEN), ("btn_blue", BLUE),
                    ("btn_cream", CREAM), ("btn_gold", GOLD)):
        entries.append((button(name, c), name))
    for name, fn in ICONS.items():
        img = fn()
        save(img, f"ui/icon_{name}.png")
        entries.append((img, name))
    for name in FACILITY_ICONS:
        img = facility_badge_icon(name)
        save(img, f"ui/fac_{name}.png")
        entries.append((img, f"fac_{name}"))
    b = bubble()
    save(b, "ui/bubble.png")
    entries.append((b, "bubble"))
    bd = badge()
    save(bd, "ui/badge_star.png")
    entries.append((bd, "badge"))
    contact_sheet(entries, f"{PREVIEW}/ui_sheet.png", scale=3, cols=7, label_h=10)


if __name__ == "__main__":
    build()
    print("ui written")
