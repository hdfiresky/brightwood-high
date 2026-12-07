"""Character sprite generator: students (16x24) and teachers (18x28).

Sheet layout: 4 frames across, 4 directions down (rows: down, left, right, up).
Students are chibi: oversized head, expressive eyes, distinct hair and uniforms.
The feet sit on the last row so the sprite origin can be placed on a tile centre.
"""
from __future__ import annotations

from PIL import Image

from common import (PREVIEW, contact_sheet, darken, ensure_dir, hexc, lighten,
                    mix, new, outline, px, save)

SKIN = [
    ("#F8D3AC", "#DCA77C"),
    ("#EFC094", "#C98F63"),
    ("#DFA678", "#B0724A"),
    ("#C08556", "#8E5B36"),
    ("#9C6742", "#6E4527"),
]
HAIR = [
    ("#3B2A24", "#241914"),
    ("#5A3B27", "#3A2517"),
    ("#8A5A32", "#5F3C20"),
    ("#D9A441", "#A9762A"),
    ("#B4472F", "#7C2B1E"),
    ("#4B3B66", "#31254A"),
    ("#2E4A63", "#1C3043"),
    ("#D8DCE4", "#A9AFBB"),
]
SHIRT = ["#FFFFFF", "#F6F1E4", "#DCEBF7", "#FBE3E8", "#E7F3DD"]
BOTTOM = ["#33456F", "#3D3A52", "#2E4A3E", "#5A3B4E", "#464B57"]
ACCENT = ["#E05548", "#4E8FD8", "#E9B23C", "#57B06A", "#B05FC9"]
SHOE = ["#402E2A", "#2C2C34", "#5A4034"]

LINE = hexc("#3A2B26", 215)
EYE = hexc("#2E2622")
WHITE = hexc("#FFFFFF")
MOUTH = hexc("#94524A")
BLUSH = hexc("#F2A0A0")


def draw_student(seed, hair_style="short", skin=0, hair=0, shirt=0, bottom=0,
                 accent=0, shoe=0, skirt=False, glasses=False, ribbon=True):
    sk, sk_sh = hexc(SKIN[skin][0]), hexc(SKIN[skin][1])
    hc, hc_sh = hexc(HAIR[hair][0]), hexc(HAIR[hair][1])
    hc_hi = lighten(hc, 0.25)
    sc = hexc(SHIRT[shirt])
    sc_sh = darken(sc, 0.14)
    bt = hexc(BOTTOM[bottom])
    bt_sh = darken(bt, 0.22)
    ac = hexc(ACCENT[accent])
    sho = hexc(SHOE[shoe])
    P = dict(sk=sk, sk_sh=sk_sh, hc=hc, hc_sh=hc_sh, hc_hi=hc_hi,
             sc=sc, sc_sh=sc_sh, bt=bt, bt_sh=bt_sh, ac=ac, sho=sho,
             skirt=skirt, ribbon=ribbon, glasses=glasses, style=hair_style)

    sheet = new(64, 96)
    for row, direction in enumerate(("down", "left", "right", "up")):
        for frame in range(4):
            img = new(16, 24)
            bob = -1 if frame in (1, 3) else 0
            if direction == "down":
                _body_front(img, frame, bob, P)
                _head_down(img, bob, P)
            elif direction == "up":
                _body_front(img, frame, bob, P, front=False)
                _head_up(img, bob, P)
            else:
                tmp = new(16, 24)
                _profile(img if direction == "left" else tmp, frame, bob, P)
                if direction == "right":
                    img.alpha_composite(tmp.transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
            img = outline(img, LINE)
            _top_keyline(img)
            sheet.alpha_composite(img, (frame * 16, row * 24))
    return sheet


def _top_keyline(img):
    """Keep the keyline unbroken where a hairstyle reaches the top of the frame.

    outline() can only paint inside the canvas, so a style that fills the top
    row (a bun, raised spikes) would otherwise run to the frame edge without a
    keyline. Painting that row with the one outline colour is what an unclipped
    outline would have produced there.
    """
    p = img.load()
    for x in range(img.width):
        c = p[x, 0]
        if c[3] and c != LINE:
            p[x, 0] = LINE


# --------------------------------------------------------------------- body
def _shoes(img, x, y, sho, up=False):
    for xx in range(x - 1, x + 2):
        px(img, xx, y, sho)
        px(img, xx, y + 1, darken(sho, 0.25))
    if up:
        px(img, x, y, (0, 0, 0, 0))
        px(img, x + 1, y, (0, 0, 0, 0))


def _body_front(img, f, bob, P, front=True):
    sc, sc_sh, bt, bt_sh, sho, sk, sk_sh = (P["sc"], P["sc_sh"], P["bt"],
                                            P["bt_sh"], P["sho"], P["sk"], P["sk_sh"])
    ty = 12 + bob
    # legs (short, chunky) and shoes
    left_lift = 2 if f == 1 else 0
    right_lift = 2 if f == 3 else 0
    for x, up in ((5, left_lift), (9, right_lift)):
        y_top = 19 + bob - (1 if up else 0)
        y_bot = 21 - (1 if up else 0)
        for y in range(y_top, y_bot + 1):
            px(img, x, y, bt)
            px(img, x + 1, y, bt)
            px(img, x + 1, y, bt_sh)
        _shoes(img, x, y_bot + 1, sho, up=bool(up))
    # torso, rounded shoulders
    for y in range(ty, ty + 5):
        for x in range(4, 12):
            px(img, x, y, sc)
    for x in range(5, 11):
        px(img, x, ty - 1, sc)
    for y in range(ty, ty + 5):
        px(img, 11, y, sc_sh)
    # hem / skirt or shorts
    if P["skirt"]:
        for y in range(ty + 5, ty + 7):
            for x in range(3, 13):
                px(img, x, y, bt)
        for x in range(3, 13):
            px(img, x, ty + 7, bt_sh)
        px(img, 3, ty + 5, bt_sh)
        px(img, 12, ty + 5, bt_sh)
    else:
        for y in range(ty + 5, ty + 7):
            for x in range(4, 12):
                px(img, x, y, bt)
        for x in range(4, 12):
            px(img, x, ty + 7, bt_sh)
    # arms, hands, one-pixel swing (attached to the torso)
    swing = [0, 1, 0, -1][f]
    for ax, sw in ((3, swing), (12, -swing)):
        for y in range(ty, ty + 5):
            px(img, ax, y + sw, sc if y < ty + 4 else sk)
        px(img, ax, ty + 5 + sw, sk_sh)
        px(img, ax, ty + 1, sc_sh if ax == 12 else darken(sc, 0.05))
    # collar
    if front:
        for x in range(6, 10):
            px(img, x, ty, WHITE)
        for x in range(6, 10):
            px(img, x, ty + 1, mix(sc, WHITE, 0.4))
        if P["ribbon"]:
            px(img, 7, ty + 2, P["ac"])
            px(img, 8, ty + 2, P["ac"])
            px(img, 7, ty + 3, darken(P["ac"], 0.25))
            px(img, 8, ty + 3, darken(P["ac"], 0.25))
    else:
        for y in range(ty - 1, ty + 4):
            px(img, 8, y, sc_sh)
        for x in range(5, 11):
            px(img, x, ty + 5, darken(sc, 0.06))


def _profile(img, f, bob, P):
    sk, sk_sh, hc, hc_sh, hc_hi = P["sk"], P["sk_sh"], P["hc"], P["hc_sh"], P["hc_hi"]
    sc, sc_sh, bt, bt_sh, sho, ac = P["sc"], P["sc_sh"], P["bt"], P["bt_sh"], P["sho"], P["ac"]
    # Stride: contact frames plant the near leg forward (f0) or back (f2); the
    # passing frames tuck both legs under the body and lift the swinging foot.
    # (near leg x, far leg x, index of the foot that leaves the ground)
    stride = [(5, 10, None), (7, 9, 1), (10, 5, None), (8, 6, 0)][f]
    for i, x in enumerate((stride[1], stride[0])):
        lifted = i == stride[2]
        col = bt_sh if i == 0 else bt
        y_bot = 21 - (1 if lifted else 0)
        for y in range(19 + bob - (1 if lifted else 0), y_bot + 1):
            px(img, x, y, col)
            px(img, x + 1, y, col)
        _shoes(img, x, y_bot + 1, sho)
    # torso in three-quarter view
    ty = 12 + bob
    for y in range(ty, ty + 5):
        for x in range(5, 12):
            px(img, x, y, sc)
    for x in range(6, 12):
        px(img, x, ty - 1, sc)
    for y in range(ty, ty + 5):
        px(img, 11, y, sc_sh)
    if P["skirt"]:
        for y in range(ty + 5, ty + 7):
            for x in range(4, 12):
                px(img, x, y, bt)
        for x in range(4, 12):
            px(img, x, ty + 7, bt_sh)
    else:
        for y in range(ty + 5, ty + 7):
            for x in range(5, 12):
                px(img, x, y, bt)
        for x in range(5, 12):
            px(img, x, ty + 7, bt_sh)
    # near arm (front) and far arm hint
    swing = [0, 1, 0, -1][f]
    for y in range(ty, ty + 5):
        px(img, 4, y + swing, sc if y < ty + 4 else sk)
    px(img, 4, ty + 5 + swing, sk_sh)
    for y in range(ty + 1, ty + 4):
        px(img, 12, y - swing, sc_sh)
    # collar edge + ribbon
    for y in range(ty, ty + 2):
        px(img, 8, y, WHITE)
        px(img, 9, y, WHITE)
    if P["ribbon"]:
        px(img, 8, ty + 2, ac)
        px(img, 9, ty + 2, ac)
    # head: three-quarter view, face turned to the left
    hy = 2 + bob
    # skull + face, rounded like the front view
    for x in range(5, 12):
        px(img, x, hy + 4, sk)
    for y in range(hy + 5, hy + 9):
        for x in range(4, 13):
            px(img, x, y, sk)
    for x in range(5, 12):
        px(img, x, hy + 9, sk)
    for y in range(hy + 5, hy + 9):
        px(img, 12, y, sk_sh)
    # nose bump
    px(img, 3, hy + 7, sk)
    px(img, 3, hy + 8, sk_sh)
    px(img, 2, hy + 7, sk_sh)
    # ear on the far side
    px(img, 13, hy + 7, sk_sh)
    # hair cap, with the fringe swept toward the back
    for y, (x0, x1) in {hy + 0: (6, 10), hy + 1: (5, 11), hy + 2: (4, 12),
                        hy + 3: (4, 12), hy + 4: (4, 12)}.items():
        for x in range(x0, x1 + 1):
            px(img, x, y, hc)
    for x in (4, 5):
        px(img, x, hy + 5, hc_sh)
    for x in (5, 6):
        px(img, x, hy + 1, hc_hi)
    px(img, 6, hy + 2, hc_hi)
    # near eye with glint, far eye visible (three-quarter turn)
    for ex in (4, 8):
        px(img, ex, hy + 6, WHITE)
        px(img, ex + 1, hy + 6, EYE)
        px(img, ex, hy + 7, EYE)
        px(img, ex + 1, hy + 7, EYE)
    px(img, 5, hy + 8, BLUSH)
    px(img, 10, hy + 8, BLUSH)
    px(img, 6, hy + 9, MOUTH)
    px(img, 7, hy + 9, MOUTH)
    if P["glasses"]:
        for x in range(3, 8):
            px(img, x, hy + 5, hexc("#4A4A58"))
            px(img, x, hy + 8, hexc("#4A4A58"))
        for x in range(8, 12):
            px(img, x, hy + 5, hexc("#4A4A58"))
            px(img, x, hy + 8, hexc("#4A4A58"))
        px(img, 8, hy + 6, hexc("#4A4A58"))
    # side/back hair styles
    style = P["style"]
    if style in ("bob", "long"):
        end = hy + (11 if style == "bob" else 14)
        for y in range(hy + 5, min(23, end)):
            px(img, 13, y, hc_sh)
            px(img, 12, y, hc)
    elif style == "ponytail":
        for y in range(hy + 3, hy + 11):
            px(img, 14, y, hc)
        px(img, 13, hy + 11, hc_sh)
        px(img, 14, hy + 11, hc_sh)
    elif style == "bun":
        for x in range(10, 14):
            px(img, x, hy + 1, hc)
        px(img, 11, hy, hc_sh)
    elif style == "spiky":
        for x in (6, 8, 10, 12):
            px(img, x, hy + 1, hc)
    # chin contour
    px(img, 9, hy + 9, sk_sh)


def _head_down(img, bob, P):
    sk, sk_sh, hc, hc_sh, hc_hi = P["sk"], P["sk_sh"], P["hc"], P["hc_sh"], P["hc_hi"]
    hy = 2 + bob
    style = P["style"]
    # rounded face, visible from below the fringe
    for x in range(5, 11):
        px(img, x, hy + 5, sk)
    for y in range(hy + 6, hy + 9):
        for x in range(4, 12):
            px(img, x, y, sk)
    for x in range(5, 11):
        px(img, x, hy + 9, sk)
    for y in range(hy + 6, hy + 9):
        px(img, 11, y, sk_sh)
    px(img, 3, hy + 7, sk_sh)
    px(img, 12, hy + 7, sk_sh)
    # neck
    for x in range(7, 10):
        px(img, x, hy + 10, sk_sh)
    # hair cap (rounded)
    for y, (x0, x1) in {hy + 0: (6, 10), hy + 1: (5, 11), hy + 2: (4, 12),
                        hy + 3: (4, 12), hy + 4: (4, 12)}.items():
        for x in range(x0, x1 + 1):
            px(img, x, y, hc)
    # fringe edge dips at the temples
    for x in (4, 11):
        px(img, x, hy + 5, hc_sh if style not in ("buzz",) else hc)
    # shine
    for x in (5, 6):
        px(img, x, hy + 1, hc_hi)
    px(img, 5, hy + 2, hc_hi)
    px(img, 6, hy + 2, hc_hi)
    # eyes: 2x2 with a glint
    for ex in (5, 9):
        px(img, ex, hy + 6, WHITE)
        px(img, ex + 1, hy + 6, EYE)
        px(img, ex, hy + 7, EYE)
        px(img, ex + 1, hy + 7, EYE)
    # blush + smile
    px(img, 5, hy + 8, BLUSH)
    px(img, 10, hy + 8, BLUSH)
    px(img, 7, hy + 9, MOUTH)
    px(img, 8, hy + 9, MOUTH)
    if P["glasses"]:
        for x in range(4, 8):
            px(img, x, hy + 5, hexc("#4A4A58"))
            px(img, x, hy + 8, hexc("#4A4A58"))
        for x in range(8, 12):
            px(img, x, hy + 5, hexc("#4A4A58"))
            px(img, x, hy + 8, hexc("#4A4A58"))
        px(img, 8, hy + 6, hexc("#4A4A58"))
    # style silhouettes
    if style in ("bob", "long"):
        end = hy + (11 if style == "bob" else 14)
        for y in range(hy + 4, min(23, end)):
            px(img, 3, y, hc_sh)
            px(img, 4, y, hc if y < hy + 8 else hc_sh)
            px(img, 11, y, hc_sh)
            px(img, 12, y, hc_sh)
    elif style == "ponytail":
        for y in range(hy + 2, hy + 9):
            px(img, 13, y, hc)
            px(img, 14, y + 1, hc_sh)
        px(img, 13, hy + 1, hc_hi)
    elif style == "spiky":
        for x in (5, 7, 9, 11):
            px(img, x, hy - 1, hc)
        px(img, 4, hy, hc)
        px(img, 12, hy, hc)
    elif style == "bun":
        for x in range(7, 11):
            px(img, x, hy - 1, hc)
        px(img, 8, hy - 2, hc)
        px(img, 9, hy - 2, hc_sh)
    elif style == "buzz":
        for x in range(5, 11):
            px(img, x, hy + 1, hc)
        for y in (hy + 1, hy + 2):
            px(img, 4, y, hc_sh)
            px(img, 11, y, hc_sh)


def _head_up(img, bob, P):
    sk_sh, hc, hc_sh, hc_hi = P["sk_sh"], P["hc"], P["hc_sh"], P["hc_hi"]
    hy = 2 + bob
    style = P["style"]
    # back of the head, rounded
    for y, (x0, x1) in {hy + 1: (6, 10), hy + 2: (5, 11), hy + 3: (4, 12),
                        hy + 4: (4, 12), hy + 5: (4, 12), hy + 6: (4, 12),
                        hy + 7: (4, 12), hy + 8: (5, 11)}.items():
        for x in range(x0, x1 + 1):
            px(img, x, y, hc)
    for y in range(hy + 4, hy + 8):
        px(img, 3, y, hc_sh)
        px(img, 12, y, hc_sh)
    # neck and collar
    for x in range(7, 10):
        px(img, x, hy + 9, sk_sh)
    for x in range(6, 10):
        px(img, x, hy + 10, sk_sh)
    for x in range(5, 11):
        px(img, x, hy + 11, WHITE)
    # shine + texture
    for x in (5, 6, 7):
        px(img, x, hy + 3, hc_hi)
    for y in range(hy + 5, hy + 9, 2):
        px(img, 9 + ((y - hy) % 3), y, hc_sh)
    if style in ("bob", "long"):
        end = hy + (11 if style == "bob" else 14)
        for y in range(hy + 6, min(23, end)):
            px(img, 2, y, hc_sh)
            px(img, 13, y, hc_sh)
    elif style == "ponytail":
        for y in range(hy + 3, hy + 11):
            px(img, 8, y, hc)
            px(img, 9, y, hc_sh)
        px(img, 8, hy + 11, hc_sh)
        px(img, 9, hy + 11, hc_sh)
    elif style == "bun":
        for x in range(7, 11):
            px(img, x, hy + 1, hc)
        px(img, 8, hy + 1, hc_hi)
        px(img, 9, hy, hc_sh)
    elif style == "spiky":
        for x in (4, 6, 8, 10, 12):
            px(img, x, hy + 1, hc)
        px(img, 5, hy, hc_sh)
        px(img, 9, hy, hc_sh)


# ------------------------------------------------------------------ teachers
def draw_teacher(seed, skin=0, hair=0, suit=0, accent=0, glasses=True):
    sk, sk_sh = hexc(SKIN[skin][0]), hexc(SKIN[skin][1])
    hc, hc_sh = hexc(HAIR[hair][0]), hexc(HAIR[hair][1])
    hc_hi = lighten(hc, 0.22)
    suits = [("#5A6478", "#3E4656"), ("#7A5A48", "#57402F"),
             ("#4E6B63", "#354B45"), ("#6B5570", "#4A3B4E")]
    sj, sj_sh = hexc(suits[suit % len(suits)][0]), hexc(suits[suit % len(suits)][1])
    ac = hexc(ACCENT[accent])
    sheet = new(72, 112)
    for row, d in enumerate(("down", "left", "right", "up")):
        for f in range(4):
            img = new(18, 28)
            bob = -1 if f in (1, 3) else 0
            P = dict(sk=sk, sk_sh=sk_sh, hc=hc, hc_sh=hc_sh, hc_hi=hc_hi,
                     sj=sj, sj_sh=sj_sh, ac=ac, glasses=glasses)
            if d == "down":
                _teacher_body(img, f, bob, P, front=True)
                _teacher_head_down(img, bob, P)
            elif d == "up":
                _teacher_body(img, f, bob, P, front=False)
                _teacher_head_up(img, bob, P)
            else:
                tmp = new(18, 28)
                _teacher_profile(img if d == "left" else tmp, f, bob, P)
                if d == "right":
                    img.alpha_composite(tmp.transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
            img = outline(img, LINE)
            _top_keyline(img)
            sheet.alpha_composite(img, (f * 18, row * 28))
    return sheet


def _teacher_body(img, f, bob, P, front=True):
    sj, sj_sh, sk, sk_sh, ac = P["sj"], P["sj_sh"], P["sk"], P["sk_sh"], P["ac"]
    ty = 12 + bob
    lift = [0, 2, 0, 2][f]
    for x, up in ((6, lift if f == 1 else 0), (10, lift if f == 3 else 0)):
        y_bot = 26 - up
        for y in range(20 + bob - (1 if up else 0), y_bot):
            px(img, x, y, sj_sh)
            px(img, x + 1, y, sj_sh)
        for xx in range(x - 1, x + 3):
            px(img, xx, y_bot, hexc("#2E2A2A"))
        for xx in range(x - 1, x + 3):
            px(img, xx, y_bot + 1, hexc("#1E1A1A"))
    # jacket
    for y in range(ty, ty + 8):
        for x in range(4, 14):
            px(img, x, y, sj)
    for x in range(5, 13):
        px(img, x, ty - 1, sj)
    for y in range(ty, ty + 8):
        px(img, 13, y, sj_sh)
        px(img, 4, y, lighten(sj, 0.06))
    for x in range(4, 14):
        px(img, x, ty + 8, darken(sj, 0.2))
    # shirt + tie
    if front:
        for y in range(ty - 1, ty + 2):
            for x in range(8, 10):
                px(img, x, y, WHITE)
        for y in range(ty + 1, ty + 7):
            px(img, 9, y, ac)
            px(img, 8, y, darken(ac, 0.15))
        px(img, 7, ty, lighten(sj, 0.1))
        px(img, 10, ty, sj_sh)
        for y in range(ty + 2, ty + 7, 2):
            px(img, 11, y, darken(sj, 0.3))
    else:
        for y in range(ty - 1, ty + 6):
            px(img, 9, y, sj_sh)
    # arms
    swing = [0, 1, 0, -1][f]
    for ax, sw in ((2, swing), (15, -swing)):
        for y in range(ty, ty + 7):
            px(img, ax, y + sw, sj if y < ty + 6 else sk)
        px(img, ax, ty + 7 + sw, sk_sh)


def _teacher_head_down(img, bob, P):
    sk, sk_sh, hc, hc_sh, hc_hi, glasses = (P["sk"], P["sk_sh"], P["hc"],
                                            P["hc_sh"], P["hc_hi"], P["glasses"])
    hy = 2 + bob
    for y in range(hy + 3, hy + 9):
        for x in range(4, 13):
            px(img, x, y, sk)
    for y in range(hy + 4, hy + 9):
        px(img, 12, y, sk_sh)
    px(img, 3, hy + 6, sk_sh)
    px(img, 13, hy + 6, sk_sh)
    for x in range(8, 10):
        px(img, x, hy + 9, sk_sh)
    for y, (x0, x1) in {hy: (5, 11), hy + 1: (4, 12), hy + 2: (4, 12), hy + 3: (4, 12)}.items():
        for x in range(x0, x1 + 1):
            px(img, x, y, hc)
    for x in (4, 11):
        px(img, x, hy + 4, hc_sh)
    for x in range(5, 8):
        px(img, x, hy + 4, hc)
    for x in (5, 6):
        px(img, x, hy + 1, hc_hi)
    # eyes with glints
    for ex in (6, 10):
        px(img, ex, hy + 6, WHITE)
        px(img, ex + 1, hy + 6, EYE)
        px(img, ex, hy + 7, EYE)
        px(img, ex + 1, hy + 7, EYE)
    if glasses:
        for x in range(5, 9):
            px(img, x, hy + 5, hexc("#4A4A58"))
            px(img, x, hy + 8, hexc("#4A4A58"))
        for x in range(9, 13):
            px(img, x, hy + 5, hexc("#4A4A58"))
            px(img, x, hy + 8, hexc("#4A4A58"))
        px(img, 9, hy + 6, hexc("#4A4A58"))
    for x in range(7, 10):
        px(img, x, hy + 8, hexc("#A9605A"))
    px(img, 6, hy + 7, BLUSH)
    px(img, 10, hy + 7, BLUSH)


def _teacher_head_up(img, bob, P):
    sk_sh, hc, hc_sh, hc_hi = P["sk_sh"], P["hc"], P["hc_sh"], P["hc_hi"]
    hy = 2 + bob
    for y in range(hy + 1, hy + 9):
        for x in range(4, 13):
            px(img, x, y, hc)
    for y in range(hy + 4, hy + 9):
        px(img, 4, y, hc_sh)
        px(img, 12, y, hc_sh)
    for x in (6, 7):
        px(img, x, hy + 3, hc_hi)
    for x in range(8, 10):
        px(img, x, hy + 9, sk_sh)
    for x in range(5, 12):
        px(img, x, hy + 10, WHITE)
    for y in range(hy + 6, hy + 9):
        px(img, 4, y, hc_sh)
        px(img, 12, y, hc_sh)


def _teacher_profile(img, f, bob, P):
    sk, sk_sh, hc, hc_sh, hc_hi, sj, sj_sh, ac = (P["sk"], P["sk_sh"], P["hc"],
                                                  P["hc_sh"], P["hc_hi"], P["sj"],
                                                  P["sj_sh"], P["ac"])
    # Same stride as the students: contact frames split the legs, the passing
    # frames bring them under the jacket.
    stride = [(6, 11), (8, 10), (11, 6), (9, 7)][f]
    for i, x in enumerate((stride[1], stride[0])):
        col = sj_sh if i == 0 else darken(sj, 0.05)
        for y in range(20 + bob, 26):
            px(img, x, y, col)
            px(img, x + 1, y, col)
        for xx in range(x - 1, x + 3):
            px(img, xx, 26, hexc("#2E2A2A"))
        px(img, x, 27, hexc("#1E1A1A"))
        px(img, x + 1, 27, hexc("#1E1A1A"))
    ty = 12 + bob
    for y in range(ty, ty + 8):
        for x in range(5, 14):
            px(img, x, y, sj)
    for y in range(ty, ty + 8):
        px(img, 13, y, sj_sh)
    for x in range(6, 13):
        px(img, x, ty - 1, sj)
    for y in range(ty - 1, ty + 3):
        px(img, 7, y, WHITE)
        px(img, 8, y, WHITE)
    for y in range(ty + 1, ty + 7):
        px(img, 7, y, ac)
    swing = [0, 1, 0, -1][f]
    for y in range(ty, ty + 7):
        px(img, 6, y + swing, sj if y < ty + 6 else sk)
    for x in range(5, 15):
        px(img, x, ty + 8, darken(sj, 0.2))
    # head
    hy = 2 + bob
    face_rows = {hy + 3: (5, 11), hy + 4: (4, 12), hy + 5: (4, 12),
                 hy + 6: (4, 12), hy + 7: (4, 12), hy + 8: (5, 11)}
    for y, (x0, x1) in face_rows.items():
        for x in range(x0, x1 + 1):
            px(img, x, y, sk)
    for y in range(hy + 4, hy + 8):
        px(img, 11, y, sk_sh)
    px(img, 3, hy + 7, sk)
    px(img, 3, hy + 8, sk_sh)
    # hair
    for y, (x0, x1) in {hy + 1: (7, 13), hy + 2: (5, 14), hy + 3: (6, 14)}.items():
        for x in range(x0, x1 + 1):
            px(img, x, y, hc)
    for y in range(hy + 2, hy + 5):
        px(img, 13, y, hc)
        px(img, 14, y, hc_sh)
    for x in range(4, 8):
        px(img, x, hy + 2, hc)
    for x in range(4, 6):
        px(img, x, hy + 3, hc)
    px(img, 4, hy + 4, hc_sh)
    px(img, 6, hy + 2, hc_hi)
    for y in range(hy + 4, hy + 8):
        px(img, 12, y, hc_sh)
    # eye + glasses
    px(img, 5, hy + 6, WHITE)
    px(img, 6, hy + 6, EYE)
    px(img, 5, hy + 7, EYE)
    px(img, 6, hy + 7, EYE)
    if P["glasses"]:
        for x in range(3, 9):
            px(img, x, hy + 5, hexc("#4A4A58"))
            px(img, x, hy + 8, hexc("#4A4A58"))
        px(img, 8, hy + 6, hexc("#4A4A58"))
    px(img, 5, hy + 8, hexc("#A9605A"))
    # short back hair
    for y in range(hy + 3, hy + 6):
        px(img, 13, y, hc_sh)


def build():
    ensure_dir(PREVIEW)
    students = [
        dict(hair_style="short", skin=0, hair=0, shirt=0, bottom=0, accent=0),
        dict(hair_style="bob", skin=1, hair=1, shirt=1, bottom=1, accent=1, skirt=True),
        dict(hair_style="ponytail", skin=2, hair=2, shirt=2, bottom=2, accent=3, skirt=True),
        dict(hair_style="spiky", skin=0, hair=3, shirt=3, bottom=3, accent=2),
        dict(hair_style="bun", skin=3, hair=0, shirt=4, bottom=4, accent=4, skirt=True),
        dict(hair_style="long", skin=1, hair=4, shirt=0, bottom=2, accent=1, skirt=True, glasses=True),
        dict(hair_style="buzz", skin=4, hair=0, shirt=2, bottom=3, accent=3),
        dict(hair_style="bob", skin=2, hair=5, shirt=1, bottom=0, accent=2, skirt=True),
        dict(hair_style="short", skin=3, hair=6, shirt=4, bottom=1, accent=4),
        dict(hair_style="ponytail", skin=0, hair=7, shirt=2, bottom=3, accent=0, skirt=True),
    ]
    entries = []
    for i, cfg in enumerate(students):
        sheet = draw_student(1000 + i, **cfg)
        save(sheet, f"chars/student_{i:02d}.png")
        entries.append((sheet, f"student {i}"))
    teachers = [
        dict(skin=1, hair=0, suit=0, accent=0, glasses=True),
        dict(skin=0, hair=6, suit=1, accent=1, glasses=False),
        dict(skin=3, hair=7, suit=2, accent=2, glasses=True),
    ]
    for i, cfg in enumerate(teachers):
        sheet = draw_teacher(2000 + i, **cfg)
        save(sheet, f"chars/teacher_{i:02d}.png")
        entries.append((sheet, f"teacher {i}"))
    contact_sheet(entries, f"{PREVIEW}/char_sheet.png", scale=3, cols=4, label_h=12)

    strip_entries = []
    for i in (0, 1, 3, 4):
        sheet = draw_student(1000 + i, **students[i])
        for row, name in ((0, "down"), (1, "left"), (2, "up")):
            for f in range(4):
                strip_entries.append((sheet.crop((f * 16, row * 24, f * 16 + 16, row * 24 + 24)),
                                      f"s{i} {name} {f}"))
    contact_sheet(strip_entries, f"{PREVIEW}/char_walk.png", scale=5, cols=8, label_h=12)


if __name__ == "__main__":
    build()
    print("characters written")
