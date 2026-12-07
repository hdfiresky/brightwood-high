"""Facility sprites: classrooms, library, lab, cafeteria, gym, clubroom,
garden, playground, office, plus construction sites.

Large facilities are 128x96 on a 3x3 footprint, small ones 64x64 on a 2x2.
Sprites are anchored by the bottom vertex of the base diamond.
"""
from __future__ import annotations

from PIL import Image

from common import (PREVIEW, contact_sheet, darken, ensure_dir, hexc, lighten,
                    line, mix, new, outline, poly, px, save, vline)
from isobuild import Iso

# material ramps
CREAM = (242, 225, 192, 255)
CREAM_D = (214, 192, 156, 255)
BRICK = (198, 122, 88, 255)
BRICK_D = (160, 92, 64, 255)
STONE = (206, 196, 176, 255)
STONE_D = (166, 154, 134, 255)
WOOD = (154, 100, 58, 255)
ROOF_RED = (208, 84, 72, 255)
ROOF_BLUE = (76, 108, 168, 255)
ROOF_TEAL = (64, 138, 138, 255)
ROOF_ORANGE = (218, 132, 62, 255)
ROOF_PURPLE = (122, 92, 160, 255)
ROOF_GREEN = (86, 142, 92, 255)
GLASS = (150, 210, 234, 255)
FRAME = (250, 242, 222, 255)
EDGE = (74, 58, 52, 255)

SMOKE = (238, 240, 244, 255)
SMOKE_D = (198, 204, 214, 255)


def canvas_large():
    return new(128, 96), Iso(3, 3, 64, 44)


def canvas_small():
    return new(64, 64), Iso(2, 2, 32, 32)


def add_shadow(img, iso, color=(24, 40, 24, 64)):
    iso.shadow(img, color=color, offset=(9, 6))


def brick_walls(img, iso, z0, z1, base=BRICK, dark=BRICK_D, course=5):
    iso.walls(img, z0, z1, base, darken(base, 0.16))
    # horizontal courses on both faces
    step = course
    z = z0 + step
    while z < z1:
        for facing_u, gy, w in ((True, iso.h, iso.w), (False, 0, iso.h)):
            if facing_u:
                a = iso.p(0, gy, z)
                b = iso.p(w, gy, z)
            else:
                a = iso.p(iso.w, 0, z)
                b = iso.p(iso.w, w, z)
            line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), dark)
        z += step
    # vertical joints, staggered per course
    for facing_u, gy, span in ((True, iso.h, iso.w), (False, 0, iso.h)):
        row = 0
        z = z0
        while z < z1:
            off = 0.25 if row % 2 else 0.0
            x = off
            while x < span:
                if facing_u:
                    a = iso.p(x, gy, z)
                    b = iso.p(x, gy, min(z + course, z1))
                else:
                    a = iso.p(iso.w, x, z)
                    b = iso.p(iso.w, x, min(z + course, z1))
                line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), dark)
                x += 0.5
            z += course
            row += 1


def plank_walls(img, iso, z0, z1, base=WOOD):
    iso.walls(img, z0, z1, base, darken(base, 0.2))
    z = z0
    while z < z1:
        for facing_u in (True, False):
            if facing_u:
                a = iso.p(0, iso.h, z)
                b = iso.p(iso.w, iso.h, z)
            else:
                a = iso.p(iso.w, 0, z)
                b = iso.p(iso.w, iso.h, z)
            line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), darken(base, 0.3))
        z += 4


def windows_row(img, iso, z, positions, facing_u=True, gy=None, h=9, w=0.55, lit=False):
    for gx in positions:
        if facing_u:
            iso.window(img, gx, iso.h, z, w=w, h=h, facing_u=True, lit=lit)
        else:
            iso.window(img, iso.w, gx, z, w=w, h=h, facing_u=False, lit=lit)


def icon_book():
    return [(x, y, hexc("#F6E7C8")) for x in range(-3, 4) for y in range(-3, 5) if not (abs(x) == 0 and y > 2)]


def icon_flask(c=(150, 230, 190, 255)):
    pts = []
    for y in range(-4, 5):
        width = 1 if y < -1 else 4
        for x in range(-width, width + 1):
            pts.append((x, y, c))
    return pts


def icon_fork():
    pts = []
    for y in range(-4, 2):
        pts.append((0, y, hexc("#F0E4CC")))
    for x in (-2, -1, 0, 1, 2):
        pts.append((x, -5, hexc("#F0E4CC")))
    for x in (-2, -1, 0, 1, 2):
        pts.append((x, -4, hexc("#F0E4CC")))
    return pts


def icon_ball(c=(240, 170, 70, 255)):
    return [(x, y, c) for x in range(-3, 4) for y in range(-3, 4) if x * x + y * y <= 10]


def icon_note(c=(250, 230, 140, 255)):
    return [(x, y, c) for x in range(-3, 0) for y in range(-4, 1)] + [(0, 1, c), (1, 2, c), (2, 2, c), (3, 1, c)]


def icon_flower(c=(250, 130, 170, 255)):
    pts = [(0, 0, hexc("#FFE06A")), (0, -1, c), (-1, 0, c), (1, 0, c), (0, 1, c)]
    return pts


def icon_star(c=(250, 210, 90, 255)):
    pts = []
    for y in range(-4, 4):
        for x in range(-4, 4):
            if abs(x) + abs(y) <= 3:
                pts.append((x, y, c))
    return pts


# ------------------------------------------------------------------ builders
def classroom():
    img, iso = canvas_large()
    add_shadow(img, iso)
    iso.platform(img, (226, 214, 190, 255), EDGE, rim=3)
    H = 30
    brick_walls(img, iso, 3, H, base=CREAM, dark=CREAM_D, course=6)
    # windows with warm light
    windows_row(img, iso, 13, [0.35, 1.25, 2.15], facing_u=True, h=9)
    windows_row(img, iso, 13, [0.4, 1.3, 2.2], facing_u=False, h=9)
    # door + awning + sign
    iso.door(img, 1.35, 3, 3, w=0.62, h=15, facing_u=True, wood=(146, 92, 54, 255))
    iso.awning(img, 1.12, 3, 22, w=1.1, c1=ROOF_RED, c2=(250, 244, 228, 255))
    iso.sign(img, 1.32, 3, 26, w=0.7, h=8, icon_pixels=icon_book())
    iso.planter(img, 0.45, 3, 4)
    iso.planter(img, 2.5, 3, 4, flower=(250, 180, 90, 255))
    iso.gable_roof(img, H, 14, ROOF_RED, (246, 236, 214, 255))
    # roof detail: small bell tower
    x, y = iso.p(2.5, 1.2, H + 10)
    iso.poly([(x - 5, y + 3), (x, y + 5), (x + 5, y + 3), (x, y + 1)], (240, 230, 206, 255), img)
    iso.chimney(img, 0.55, 0.6, H + 3, h=10)
    return img


def library():
    img, iso = canvas_large()
    add_shadow(img, iso)
    iso.platform(img, (222, 210, 190, 255), EDGE, rim=3)
    H = 32
    brick_walls(img, iso, 3, H, base=(210, 160, 120, 255), dark=(178, 128, 92, 255), course=4)
    # tall arched-ish windows (two stacked panes)
    for gx in (0.4, 1.3, 2.2):
        iso.window(img, gx, 3, 10, w=0.55, h=16, facing_u=True, glass=(188, 208, 230, 255))
    for gx in (0.5, 1.4, 2.3):
        iso.window(img, 3, gx, 10, w=0.55, h=16, facing_u=False, glass=(170, 194, 222, 255))
    iso.door(img, 1.32, 3, 3, w=0.7, h=17, wood=(110, 70, 46, 255))
    iso.sign(img, 1.15, 3, 27, w=1.1, h=9, board=(70, 92, 124, 255), icon_pixels=icon_book())
    # columns either side of the door
    for gx in (1.18, 2.02):
        a = iso.p(gx, 3, 3)
        b = iso.p(gx, 3, 26)
        line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), (242, 232, 214, 255))
        line(img, round(a[0]) + 1, round(a[1]), round(b[0]) + 1, round(b[1]), (200, 184, 160, 255))
    iso.gable_roof(img, H, 13, ROOF_BLUE, (246, 236, 214, 255))
    iso.planter(img, 0.3, 3, 4, flower=(160, 190, 250, 255))
    iso.planter(img, 2.6, 3, 4, flower=(160, 190, 250, 255))
    # roof lantern
    x, y = iso.p(1.5, 1.5, H + 15)
    iso.poly([(x - 4, y + 2), (x, y + 4), (x + 4, y + 2), (x, y)], (226, 238, 250, 255), img)
    px(img, round(x), round(y) + 1, (255, 236, 160, 255))
    return img


def laboratory():
    img, iso = canvas_large()
    add_shadow(img, iso)
    iso.platform(img, (218, 222, 220, 255), EDGE, rim=3)
    H = 30
    iso.walls(img, 3, H, (228, 232, 232, 255), (190, 198, 200, 255))
    # panel seams
    for z in (11, 20):
        a = iso.p(0, 3, z)
        b = iso.p(3, 3, z)
        line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), (170, 178, 182, 255))
        a = iso.p(3, 0, z)
        b = iso.p(3, 3, z)
        line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), (152, 160, 164, 255))
    for gx in (0.45, 1.9):
        iso.window(img, gx, 3, 12, w=0.6, h=10, facing_u=True, glass=(140, 226, 214, 255))
    for gx in (0.5, 1.95):
        iso.window(img, 3, gx, 12, w=0.6, h=10, facing_u=False, glass=(120, 206, 198, 255))
    iso.door(img, 1.2, 3, 3, w=0.65, h=16, wood=(92, 120, 126, 255), frame=(230, 240, 240, 255))
    iso.sign(img, 1.15, 3, 25, w=1.0, h=9, board=(44, 86, 92, 255), icon_pixels=icon_flask())
    iso.flat_roof(img, H, (196, 208, 206, 255), (168, 178, 178, 255), rim=3)
    # rooftop lab equipment
    x, y = iso.p(1.9, 1.1, H + 3)
    iso.poly([(x - 6, y + 3), (x, y + 6), (x + 4, y + 4), (x - 2, y + 1)], (150, 164, 166, 255), img)
    iso.poly([(x - 2, y + 1), (x + 4, y + 4), (x + 4, y + 1), (x - 2, y - 2)], (186, 198, 200, 255), img)
    for i in range(3):
        px(img, round(x) - 1 + i, round(y) - 1, (120, 136, 140, 255))
    iso.chimney(img, 0.5, 0.7, H + 3, h=13, c=(184, 192, 194, 255))
    # bubbles drifting off the flue: 2x2 clusters so they read at 1x and stay
    # connected. Placed in the open sky right of the stack, clear of the cap.
    bx, by = iso.p(0.5, 0.7, H + 16)
    for ox, oy in ((12, -2), (16, -4), (20, -6)):
        for dx in (0, 1):
            for dy in (0, 1):
                px(img, round(bx) + ox + dx, round(by) + oy + dy, (170, 236, 220, 255))
    return img


def cafeteria():
    img, iso = canvas_large()
    add_shadow(img, iso)
    iso.platform(img, (232, 206, 178, 255), EDGE, rim=3)
    H = 27
    brick_walls(img, iso, 3, H, base=(244, 214, 178, 255), dark=(212, 178, 142, 255), course=7)
    for gx in (0.45, 2.1):
        iso.window(img, gx, 3, 11, w=0.6, h=11, facing_u=True)
        iso.window(img, 3, gx + 0.1, 11, w=0.6, h=11, facing_u=False)
    iso.door(img, 1.25, 3, 3, w=0.8, h=16, wood=(150, 96, 58, 255))
    iso.awning(img, 1.1, 3, 22, w=1.2, c1=ROOF_ORANGE, c2=(252, 246, 230, 255))
    iso.sign(img, 1.4, 3, 26, w=0.65, h=8, board=(120, 66, 44, 255), icon_pixels=icon_fork())
    iso.gable_roof(img, H, 13, ROOF_ORANGE, (248, 236, 212, 255))
    iso.chimney(img, 2.35, 1.0, H + 4, h=16, c=(176, 104, 78, 255))
    # steam puffs: hard-edged (fully opaque) so the sprite keeps 0/255 alpha
    # like every other facility; the single remaining soft fill is the shadow.
    # Anchored on the flue itself: the stack's cap is centred at base + (5, -h).
    cbx, cby = iso.p(2.35, 1.0, H + 4)
    sx, sy = round(cbx) + 5, round(cby) - 16 - 7
    for (ox, oy, w) in ((0, 0, 4), (2, -4, 3), (-1, -8, 3)):
        iso.poly([(sx + ox - w, sy + oy), (sx + ox, sy + oy - w + 1),
                  (sx + ox + w, sy + oy), (sx + ox, sy + oy + w - 1)],
                 (244, 246, 250, 255), img)
    # outdoor bench and table
    tx, ty = iso.p(0.35, 2.45, 3)
    iso.poly([(tx, ty), (tx + 12, ty + 6), (tx + 12, ty + 9), (tx, ty + 3)], (232, 226, 210, 255), img)
    vline(img, round(tx + 5), round(ty + 3), round(ty + 8), (120, 96, 74, 255))
    vline(img, round(tx + 10), round(ty + 5), round(ty + 10), (120, 96, 74, 255))
    iso.poly([(tx, ty + 9), (tx + 10, ty + 14), (tx + 10, ty + 16), (tx, ty + 11)],
             (160, 112, 74, 255), img)
    return img


def gym():
    img, iso = canvas_large()
    add_shadow(img, iso)
    iso.platform(img, (208, 200, 184, 255), EDGE, rim=4)
    H = 38
    iso.walls(img, 4, H, (232, 226, 210, 255), (196, 188, 172, 255))
    for z in (16, 28):
        a = iso.p(0, 3, z)
        b = iso.p(3, 3, z)
        line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), (176, 168, 152, 255))
    # big gym doors + banner
    iso.door(img, 1.0, 3, 4, w=1.0, h=20, facing_u=True, wood=(96, 118, 146, 255),
             frame=(240, 236, 222, 255))
    iso.sign(img, 0.9, 3, 27, w=1.2, h=10, board=(56, 80, 112, 255), icon_pixels=icon_ball())
    iso.window(img, 0.25, 3, 12, w=0.55, h=10)
    iso.window(img, 2.2, 3, 12, w=0.55, h=10)
    iso.window(img, 3, 0.4, 12, w=0.5, h=10, facing_u=False)
    iso.window(img, 3, 2.1, 12, w=0.5, h=10, facing_u=False)
    iso.gable_roof(img, H, 18, (92, 122, 168, 255), (238, 232, 216, 255))
    # scoreboard on the roof
    sx, sy = iso.p(1.5, 1.2, H + 16)
    iso.poly([(sx - 9, sy), (sx, sy + 5), (sx + 9, sy), (sx, sy - 5)], (52, 66, 84, 255), img)
    iso.poly([(sx - 7, sy), (sx, sy + 4), (sx + 7, sy), (sx, sy - 4)], (24, 30, 40, 255), img)
    for i in range(2):
        px(img, round(sx) - 3 + i * 6, round(sy), (255, 200, 80, 255))
        px(img, round(sx) - 2 + i * 6, round(sy), (255, 200, 80, 255))
    # flag planted near the top right of the roof: the cloth needs ~12px of sky,
    # which only exists beside the ridge apex, and this keeps it clear of the
    # scoreboard on the left half.
    iso.flag(img, 1.3, 0.2, H, pole_h=16, cloth=(226, 82, 72, 255))
    return img


def clubroom():
    img, iso = canvas_small()
    add_shadow(img, iso)
    iso.platform(img, (218, 196, 168, 255), EDGE, rim=3)
    H = 21
    plank_walls(img, iso, 3, H, base=(186, 128, 76, 255))
    iso.window(img, 0.25, 2, 10, w=0.5, h=7, glass=(248, 206, 140, 255))
    iso.door(img, 1.0, 2, 3, w=0.65, h=12, wood=(132, 82, 46, 255))
    iso.sign(img, 0.95, 2, 17, w=0.6, h=7, board=(84, 62, 106, 255), icon_pixels=icon_note())
    iso.gable_roof(img, H, 10, ROOF_PURPLE, (244, 232, 214, 255))
    # speaker outside
    sx, sy = iso.p(0.55, 2.2, 3)
    iso.poly([(sx, sy), (sx + 6, sy + 3), (sx + 6, sy + 11), (sx, sy + 8)], (62, 56, 66, 255), img)
    iso.poly([(sx + 1, sy + 2), (sx + 5, sy + 4), (sx + 5, sy + 9), (sx + 1, sy + 7)], (96, 88, 100, 255), img)
    px(img, round(sx) + 3, round(sy) + 5, (230, 200, 120, 255))
    return img


def garden():
    img, iso = canvas_small()
    add_shadow(img, iso)
    # grass plot with a stone edge
    iso.platform(img, (126, 184, 96, 255), (86, 136, 66, 255), rim=2)
    # stone path from the front vertex to the middle
    for i in range(5):
        t = i / 5
        px_, py_ = iso.p(1.0, 1.0 + t * 0.9, 3)
        iso.poly([(px_ - 3, py_ - 1), (px_ + 3, py_ + 2), (px_ + 3, py_ + 4), (px_ - 3, py_ + 1)],
                 (214, 204, 180, 255), img)
    # four raised beds with flowers
    flower_sets = [
        ((244, 118, 148, 255), (252, 220, 226, 255)),
        ((250, 208, 82, 255), (255, 240, 180, 255)),
        ((172, 132, 236, 255), (232, 218, 255, 255)),
        ((240, 240, 248, 255), (250, 210, 120, 255)),
    ]
    for row in range(2):
        for col in range(2):
            gx = 0.18 + col * 0.92
            gy = 0.22 + row * 0.82
            a = iso.p(gx, gy, 4)
            b = iso.p(gx + 0.62, gy + 0.28, 4)
            # wooden border
            iso.poly([a, b, (b[0], b[1] + 7), (a[0], a[1] + 5)], (150, 100, 60, 255), img)
            iso.poly([(a[0], a[1] + 2), (b[0], b[1] + 3), (b[0], b[1] + 5), (a[0], a[1] + 4)],
                     (110, 104, 78, 255), img)
            for i in range(4):
                fx = a[0] + 2 + i * 2.4
                fy = a[1] + 2 + (i % 2)
                c = flower_sets[row * 2 + col][i % 2]
                px(img, round(fx), round(fy), c)
                px(img, round(fx) + 1, round(fy), lighten(c, 0.2))
                px(img, round(fx), round(fy) + 1, (78, 132, 62, 255))
    # little tool shed in the back corner
    a = iso.p(0.1, 0.08, 2)
    sx, sy = a
    # walls
    iso.poly([(sx, sy + 2), (sx + 14, sy + 9), (sx + 14, sy + 21), (sx, sy + 14)],
             (188, 132, 82, 255), img)
    iso.poly([(sx + 14, sy + 9), (sx + 22, sy + 5), (sx + 22, sy + 17), (sx + 14, sy + 21)],
             (158, 108, 68, 255), img)
    # door
    iso.poly([(sx + 5, sy + 9), (sx + 10, sy + 11), (sx + 10, sy + 20), (sx + 5, sy + 18)],
             (120, 76, 44, 255), img)
    # green gable roof
    iso.poly([(sx - 2, sy + 1), (sx + 12, sy - 10), (sx + 24, sy + 3), (sx + 12, sy + 12)],
             (92, 148, 96, 255), img)
    iso.poly([(sx - 2, sy + 1), (sx + 6, sy + 4), (sx + 6, sy + 9), (sx - 2, sy + 6)],
             (72, 120, 78, 255), img)
    # fence, opening at the front
    iso.fence(img, 0.05, 1.95, 1.95, 1.95, 2, gap=(0.4, 0.62))
    iso.fence(img, 0.02, 0.05, 0.02, 1.95, 2)
    iso.fence(img, 1.98, 0.05, 1.98, 1.95, 2)
    # watering can
    wx, wy = iso.p(1.6, 1.35, 3)
    iso.poly([(wx, wy), (wx + 5, wy + 2), (wx + 5, wy + 6), (wx, wy + 4)], (128, 176, 196, 255), img)
    px(img, round(wx) + 5, round(wy) + 2, (128, 176, 196, 255))
    return img


def playground():
    img, iso = canvas_large()
    add_shadow(img, iso)
    # grass base with a sand play pit
    iso.platform(img, (120, 180, 94, 255), (82, 132, 66, 255), rim=3)
    # sand play pit inside the plot
    a = iso.p(0.3, 0.85, 4)
    b = iso.p(1.95, 0.85, 4)
    c = iso.p(1.95, 2.15, 4)
    d = iso.p(0.3, 2.15, 4)
    iso.poly([a, b, c, d], (232, 202, 142, 255), img)
    iso.edge([a, b, c, d], (196, 166, 110, 255), img)
    # ---- slide tower -----------------------------------------------------
    bx, by = iso.p(0.55, 0.55, 4)
    # posts
    for ox, oy in ((0, 0), (14, 7), (0, 12), (14, 19)):
        vline(img, round(bx) + ox, round(by) + oy, round(by) + oy - 24, (156, 108, 68, 255))
    # platform
    iso.poly([(bx, by - 18), (bx + 14, by - 11), (bx + 14, by - 8), (bx, by - 15)],
             (190, 140, 92, 255), img)
    # red roof
    iso.poly([(bx - 2, by - 18), (bx + 7, by - 26), (bx + 17, by - 20), (bx + 8, by - 12)],
             (222, 92, 80, 255), img)
    iso.poly([(bx - 2, by - 18), (bx + 2, by - 16), (bx + 2, by - 10), (bx - 2, by - 12)],
             (190, 70, 62, 255), img)
    # ladder
    for i in range(4):
        line(img, round(bx) - 4, round(by) + 5 - i * 6, round(bx) + 1, round(by) + 7 - i * 6,
             (196, 150, 104, 255))
    vline(img, round(bx) - 4, round(by) + 5, round(by) + 5 - 18, (170, 122, 82, 255))
    # slide chute sweeping to the front-right
    iso.poly([(bx + 12, by - 10), (bx + 34, by + 2), (bx + 34, by + 8), (bx + 12, by - 4)],
             (250, 196, 84, 255), img)
    iso.poly([(bx + 12, by - 4), (bx + 34, by + 8), (bx + 34, by + 10), (bx + 12, by - 2)],
             (206, 150, 58, 255), img)
    iso.poly([(bx + 12, by - 10), (bx + 12, by - 4), (bx + 34, by + 8), (bx + 34, by + 2)],
             (255, 214, 112, 255), img)
    # ---- swing set -------------------------------------------------------
    sx, sy = iso.p(1.95, 0.55, 4)
    vline(img, round(sx), round(sy), round(sy) - 26, (198, 96, 86, 255))
    vline(img, round(sx) + 26, round(sy) + 13, round(sy) - 13, (198, 96, 86, 255))
    line(img, round(sx), round(sy) - 26, round(sx) + 26, round(sy) - 13, (226, 116, 104, 255))
    line(img, round(sx), round(sy) - 25, round(sx) + 26, round(sy) - 12, (170, 74, 68, 255))
    for i, ox in enumerate((6, 17)):
        line(img, round(sx) + ox, round(sy) - 23 + ox // 2,
             round(sx) + ox, round(sy) - 11 + ox // 2, (214, 210, 192, 255))
        iso.poly([(sx + ox - 3, sy - 11 + ox // 2), (sx + ox + 2, sy - 9 + ox // 2),
                  (sx + ox + 2, sy - 7 + ox // 2), (sx + ox - 3, sy - 9 + ox // 2)],
                 (86, 150, 96, 255), img)
    # ---- basketball hoop -------------------------------------------------
    hx, hy = iso.p(2.55, 0.35, 4)
    vline(img, round(hx), round(hy), round(hy) - 30, (150, 156, 168, 255))
    iso.poly([(hx - 2, hy - 30), (hx + 9, hy - 25), (hx + 9, hy - 20), (hx - 2, hy - 25)],
             (250, 246, 236, 255), img)
    iso.poly([(hx + 4, hy - 24), (hx + 8, hy - 22), (hx + 8, hy - 20), (hx + 4, hy - 22)],
             (226, 90, 78, 255), img)
    # ---- sandbox + hopscotch --------------------------------------------
    ax, ay = iso.p(0.5, 2.2, 4)
    iso.poly([(ax, ay), (ax + 16, ay + 8), (ax + 16, ay + 14), (ax, ay + 6)],
             (232, 206, 150, 255), img)
    iso.poly([(ax, ay), (ax + 16, ay + 8), (ax + 16, ay + 10), (ax, ay + 2)],
             (170, 124, 78, 255), img)
    px(img, round(ax) + 8, round(ay) + 6, (226, 88, 78, 255))
    px(img, round(ax) + 9, round(ay) + 6, (226, 88, 78, 255))
    for i in range(4):
        cx, cy = iso.p(1.3 + i * 0.2, 2.35 - i * 0.14, 4)
        iso.poly([(cx, cy), (cx + 8, cy + 4), (cx + 8, cy + 8), (cx, cy + 4)],
                 (246, 240, 220, 255) if i % 2 else (228, 122, 106, 255), img)
    # ---- fence -----------------------------------------------------------
    iso.fence(img, 0.06, 2.94, 2.94, 2.94, 4, gap=(0.38, 0.56))
    iso.fence(img, 0.04, 0.06, 0.04, 2.94, 4)
    iso.fence(img, 2.96, 0.06, 2.96, 2.94, 4)
    return img


def office():
    img, iso = canvas_small()
    add_shadow(img, iso)
    iso.platform(img, (216, 206, 188, 255), EDGE, rim=3)
    iso.walls(img, 3, 20, CREAM, CREAM_D)
    iso.window(img, 0.2, 2, 9, w=0.5, h=7)
    iso.door(img, 0.95, 2, 3, w=0.6, h=12, wood=(140, 90, 54, 255))
    iso.sign(img, 0.75, 2, 16, w=0.8, h=7, board=(70, 96, 120, 255), icon_pixels=icon_star())
    iso.gable_roof(img, 20, 9, ROOF_GREEN, (242, 234, 216, 255), along_u=False)
    iso.flag(img, 1.75, 1.7, 20, pole_h=14, cloth=(226, 82, 72, 255))
    return img


def construction(large=True):
    if large:
        img, iso = canvas_large()
    else:
        img, iso = canvas_small()
    add_shadow(img, iso)
    iso.platform(img, (184, 152, 112, 255), EDGE, rim=3)
    H = 20 if large else 14
    # scaffolding frame
    for gx in (0.2, 1.4, 2.6):
        for gy in (0.2, 1.4, 2.6 if large else 1.6):
            if gx >= iso.w or gy >= iso.h:
                continue
            a = iso.p(gx, gy, 3)
            vline(img, round(a[0]), round(a[1]), round(a[1] - H), (196, 158, 108, 255))
            px(img, round(a[0]), round(a[1]) - H, (222, 190, 140, 255))
    for z in (8, 16):
        if z > H + 2:
            continue
        a = iso.p(0.2, iso.h - 0.2, z)
        b = iso.p(iso.w - 0.2, iso.h - 0.2, z)
        line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), (176, 138, 92, 255))
    # material piles
    mx, my = iso.p(0.9, 1.9, 3)
    iso.poly([(mx, my), (mx + 14, my + 7), (mx + 14, my + 13), (mx, my + 6)], (206, 116, 82, 255), img)
    iso.poly([(mx, my + 6), (mx + 14, my + 13), (mx + 14, my + 16), (mx, my + 9)], (170, 92, 64, 255), img)
    # sign
    sx, sy = iso.p(1.7, 1.4, 3)
    vline(img, round(sx), round(sy), round(sy) - 24, (122, 90, 62, 255))
    iso.poly([(sx - 8, sy - 24), (sx + 8, sy - 18), (sx + 8, sy - 11), (sx - 8, sy - 17)],
             (236, 222, 192, 255), img)
    for i in range(3):
        line(img, round(sx) - 5, round(sy) - 21 + i * 2, round(sx) + 4, round(sy) - 17 + i * 2,
             (150, 120, 90, 255))
    return img


FACILITIES = {
    "classroom": (classroom, True),
    "library": (library, True),
    "laboratory": (laboratory, True),
    "cafeteria": (cafeteria, True),
    "gym": (gym, True),
    "clubroom": (clubroom, False),
    "garden": (garden, False),
    "playground": (playground, True),
    "office": (office, False),
}


def build():
    ensure_dir(PREVIEW)
    entries = []
    for name, (fn, is_large) in FACILITIES.items():
        img = fn()
        save(img, f"facilities/{name}.png")
        entries.append((img, name))
    for name, flag in (("construction_large", True), ("construction_small", False)):
        img = construction(flag)
        save(img, f"facilities/{name}.png")
        entries.append((img, name))
    contact_sheet(entries, f"{PREVIEW}/facility_sheet.png", scale=3, cols=3, label_h=12)
    contact_sheet(entries, f"{PREVIEW}/facility_sheet_1x.png", scale=1, cols=3, label_h=10)


if __name__ == "__main__":
    build()
    print("facilities written")
