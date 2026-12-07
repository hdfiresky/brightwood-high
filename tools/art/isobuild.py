"""Isometric building primitives.

Everything is drawn from grid-space coordinates so buildings, props and ground
share one projection. Light comes from the upper left: the u-facing wall is lit,
the v-facing wall is shaded, roofs are brightest.
"""
from __future__ import annotations

import math
from PIL import Image

from common import darken, lighten, mix, new, poly, poly_outline, px, line, hline, vline

TW, TH = 32, 16


class Iso:
    def __init__(self, w: int, h: int, ox: float, oy: float):
        self.w, self.h = w, h
        self.ox, self.oy = ox, oy

    def p(self, gx: float, gy: float, z: float = 0) -> tuple[float, float]:
        return (self.ox + (gx - gy) * TW / 2,
                self.oy + (gx + gy) * TH / 2 - z)

    def poly(self, pts, c, img):
        poly(img, [(round(x), round(y)) for x, y in pts], c)

    def edge(self, pts, c, img):
        poly_outline(img, [(round(x), round(y)) for x, y in pts], c)

    # ------------------------------------------------------------------ parts
    def platform(self, img, base_c, edge_c, rim=3, z=0):
        """Raised floor slab under the footprint with a visible rim."""
        w, h = self.w, self.h
        top = [self.p(0, 0, z + rim), self.p(w, 0, z + rim),
               self.p(w, h, z + rim), self.p(0, h, z + rim)]
        self.poly(top, base_c, img)
        # visible rim: u-face (front-left) and v-face (front-right)
        self.poly([self.p(0, h, z), self.p(w, h, z), self.p(w, h, z + rim), self.p(0, h, z + rim)],
                  darken(base_c, 0.22), img)
        self.poly([self.p(w, 0, z), self.p(w, h, z), self.p(w, h, z + rim), self.p(w, 0, z + rim)],
                  darken(base_c, 0.38), img)
        self.edge(top, edge_c, img)

    def shadow(self, img, color=(0, 0, 0, 55), grow=10, offset=(10, 6)):
        w, h = self.w, self.h
        pts = [self.p(0, 0, 0), self.p(w, 0, 0), self.p(w, h, 0), self.p(0, h, 0)]
        # a simple offset diamond silhouette works better than blur at this scale
        self.poly([(x + offset[0], y + offset[1]) for x, y in pts], color, img)

    def walls(self, img, z0, z1, left_c, right_c, edge_c=None):
        w, h = self.w, self.h
        L = [self.p(0, h, z0), self.p(w, h, z0), self.p(w, h, z1), self.p(0, h, z1)]
        R = [self.p(w, 0, z0), self.p(w, h, z0), self.p(w, h, z1), self.p(w, 0, z1)]
        self.poly(L, left_c, img)
        self.poly(R, right_c, img)
        if edge_c:
            for pts in (L, R):
                self.edge(pts, edge_c, img)

    def flat_roof(self, img, z, c, trim_c, rim=2):
        w, h = self.w, self.h
        top = [self.p(0, 0, z + rim), self.p(w, 0, z + rim),
               self.p(w, h, z + rim), self.p(0, h, z + rim)]
        self.poly(top, c, img)
        # fascia
        self.poly([self.p(0, h, z), self.p(w, h, z), self.p(w, h, z + rim), self.p(0, h, z + rim)],
                  darken(trim_c, 0.1), img)
        self.poly([self.p(w, 0, z), self.p(w, h, z), self.p(w, h, z + rim), self.p(w, 0, z + rim)],
                  darken(trim_c, 0.28), img)
        self.edge(top, trim_c, img)
        # inner parapet line
        inset = 0.35
        para = [self.p(inset, inset, z + rim), self.p(w - inset, inset, z + rim),
                self.p(w - inset, h - inset, z + rim), self.p(inset, h - inset, z + rim)]
        self.edge(para, darken(c, 0.2), img)

    def gable_roof(self, img, z, peak, c, trim_c, along_u=True):
        """Two-slope roof with a ridge cap. Ridge runs along grid x when along_u."""
        w, h = self.w, self.h
        if along_u:
            ridge0 = (0, h / 2, z + peak)
            ridge1 = (w, h / 2, z + peak)
            far = [self.p(0, 0, z), self.p(w, 0, z), self.p(*ridge1), self.p(*ridge0)]
            near = [self.p(0, h, z), self.p(w, h, z), self.p(*ridge1), self.p(*ridge0)]
            eave_a, eave_b = self.p(0, h, z), self.p(w, h, z)
        else:
            ridge0 = (w / 2, 0, z + peak)
            ridge1 = (w / 2, h, z + peak)
            far = [self.p(0, 0, z), self.p(0, h, z), self.p(*ridge1), self.p(*ridge0)]
            near = [self.p(w, 0, z), self.p(w, h, z), self.p(*ridge1), self.p(*ridge0)]
            eave_a, eave_b = self.p(w, 0, z), self.p(w, h, z)
        # visible gable end fills the space under the roof edge
        if along_u:
            endwall = [self.p(w, 0, z), self.p(w, h, z), self.p(*ridge1)]
            attic = self.p(w, h / 2, z + peak * 0.45)
        else:
            endwall = [self.p(0, h, z), self.p(w, h, z), self.p(*ridge1)]
            attic = self.p(w / 2, h, z + peak * 0.45)
        # far slope (in shade), gable end, then the lit near slope
        self.poly(far, darken(c, 0.30), img)
        self._tiles(far, 0, darken(c, 0.44), img)
        self.poly(endwall, darken(trim_c, 0.10), img)
        self.edge(endwall, darken(trim_c, 0.42), img)
        px(img, round(attic[0]), round(attic[1]), darken(trim_c, 0.45))
        px(img, round(attic[0]) + 1, round(attic[1]), darken(trim_c, 0.45))
        self.poly(near, c, img)
        self._tiles(near, 1, darken(c, 0.20), img)
        # ridge cap
        self.edge([self.p(*ridge0), self.p(*ridge1)], trim_c, img)
        line(img, round(self.p(*ridge0)[0]), round(self.p(*ridge0)[1]) + 1,
             round(self.p(*ridge1)[0]), round(self.p(*ridge1)[1]) + 1, darken(c, 0.36))
        # eave fascia on the near edge
        line(img, round(eave_a[0]), round(eave_a[1]), round(eave_b[0]), round(eave_b[1]),
             darken(trim_c, 0.45))
        line(img, round(eave_a[0]), round(eave_a[1]) + 1, round(eave_b[0]), round(eave_b[1]) + 1,
             mix(trim_c, (0, 0, 0, 255), 0.55))
        # outline the outer silhouette of the near slope
        self.edge([self.p(0, 0, z) if along_u else self.p(0, 0, z), self.p(*ridge0)], darken(c, 0.5), img)
        self.edge([self.p(w, 0, z) if along_u else self.p(w, h, z), self.p(*ridge1)], darken(c, 0.5), img)

    def _tiles(self, quad, parity, c, img):
        # shade every other row of the roof plane for a tiled read
        (x0, y0), (x1, y1), (x2, y2), (x3, y3) = quad
        n = 5
        for i in range(n):
            t = (i + 0.5) / n
            if i % 2 != parity:
                continue
            a = (x0 + (x3 - x0) * t, y0 + (y3 - y0) * t)
            b = (x1 + (x2 - x1) * t, y1 + (y2 - y1) * t)
            line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), c)

    def wall_rect(self, img, gx, gy, du, dv, z, w, h, c, edge=None, facing_u=True):
        """A rectangle lying on a wall face, measured from a grid point.

        facing_u=True selects the u-face at constant gy (front-left wall).
        """
        if facing_u:
            p0 = self.p(gx, gy, z)
            p1 = self.p(gx + w, gy, z)
            p2 = self.p(gx + w, gy, z + h)
            p3 = self.p(gx, gy, z + h)
        else:
            p0 = self.p(gx, gy, z)
            p1 = self.p(gx, gy + w, z)
            p2 = self.p(gx, gy + w, z + h)
            p3 = self.p(gx, gy, z + h)
        self.poly([p0, p1, p2, p3], c, img)
        if edge:
            self.edge([p0, p1, p2, p3], edge, img)

    def window(self, img, gx, gy, z, w=0.55, h=10, facing_u=True,
               frame=(248, 240, 220, 255), glass=(150, 208, 232, 255), lit=False):
        glass = (255, 222, 140, 255) if lit else glass
        self.wall_rect(img, gx, gy, 0, 0, z, w + 0.08, h + 2, frame, facing_u=facing_u)
        self.wall_rect(img, gx, gy, 0, 0, z + 1, w, h, glass, facing_u=facing_u)
        # mullions and a highlight
        if facing_u:
            mid = self.p(gx + w / 2, gy, z)
            vline(img, round(mid[0]), round(mid[1]), round(mid[1] - h), darken(frame, 0.05))
            top = self.p(gx + 0.08, gy, z + h - 1)
            line(img, round(top[0]), round(top[1]), round(top[0] + 5), round(top[1] + 2.5),
                 lighten(glass, 0.55))
            bot = self.p(gx, gy, z + 1)
            line(img, round(bot[0]), round(bot[1]), round(bot[0] + 4), round(bot[1] + 2),
                 darken(glass, 0.18))
        else:
            mid = self.p(gx, gy + w / 2, z)
            vline(img, round(mid[0]), round(mid[1]), round(mid[1] - h), darken(frame, 0.05))
            top = self.p(gx, gy + 0.08, z + h - 1)
            line(img, round(top[0]), round(top[1]), round(top[0] - 5), round(top[1] + 2.5),
                 lighten(glass, 0.55))
            bot = self.p(gx, gy, z + 1)
            line(img, round(bot[0]), round(bot[1]), round(bot[0] - 4), round(bot[1] + 2),
                 darken(glass, 0.18))

    def door(self, img, gx, gy, z, w=0.6, h=15, facing_u=True, wood=(150, 96, 54, 255),
             frame=(236, 224, 200, 255), step=True):
        self.wall_rect(img, gx - 0.06, gy, 0, 0, z, w + 0.12, h + 3, frame, facing_u=facing_u)
        self.wall_rect(img, gx, gy, 0, 0, z, w, h, wood, facing_u=facing_u)
        # planks
        for t in (0.33, 0.66):
            if facing_u:
                a = self.p(gx + w * t, gy, z + 1)
                b = self.p(gx + w * t, gy, z + h - 1)
            else:
                a = self.p(gx, gy + w * t, z + 1)
                b = self.p(gx, gy + w * t, z + h - 1)
            line(img, round(a[0]), round(a[1]), round(b[0]), round(b[1]), darken(wood, 0.25))
        # handle
        hp = self.p(gx + (w - 0.12 if facing_u else 0.12), gy + (0.12 if facing_u else w - 0.12), z + h * 0.55)
        px(img, round(hp[0]), round(hp[1]), (255, 220, 120, 255))
        # glass fanlight
        self.wall_rect(img, gx + 0.1, gy, 0, 0, z + h * 0.62, w - 0.2, h * 0.3,
                       (170, 214, 226, 255), facing_u=facing_u)
        if step:
            if facing_u:
                a = self.p(gx - 0.1, gy, z)
                b = self.p(gx + w + 0.1, gy, z)
                self.poly([(a[0], a[1]), (b[0], b[1]), (b[0] + 1, b[1] + 4), (a[0] + 1, a[1] + 4)],
                          (196, 182, 156, 255), img)
            else:
                a = self.p(gx, gy - 0.1, z)
                b = self.p(gx, gy + w + 0.1, z)
                self.poly([(a[0], a[1]), (b[0], b[1]), (b[0] - 1, b[1] + 4), (a[0] - 1, a[1] + 4)],
                          (196, 182, 156, 255), img)

    def awning(self, img, gx, gy, z, w=1.0, facing_u=True, c1=(226, 82, 72, 255),
               c2=(250, 240, 220, 255)):
        depth = 0.5
        n = 6
        if facing_u:
            for i in range(n):
                t0, t1 = i / n, (i + 1) / n
                p0 = self.p(gx + w * t0, gy, z)
                p1 = self.p(gx + w * t1, gy, z)
                p2 = self.p(gx + w * t1, gy + depth, z - 2)
                p3 = self.p(gx + w * t0, gy + depth, z - 2)
                self.poly([p0, p1, p2, p3], c1 if i % 2 == 0 else c2, img)
            # valance
            a = self.p(gx, gy + depth, z - 2)
            b = self.p(gx + w, gy + depth, z - 2)
            self.poly([a, b, (b[0], b[1] + 2), (a[0], a[1] + 2)], c1, img)
            self.edge([a, b], darken(c1, 0.35), img)
        else:
            for i in range(n):
                t0, t1 = i / n, (i + 1) / n
                p0 = self.p(gx, gy + w * t0, z)
                p1 = self.p(gx, gy + w * t1, z)
                p2 = self.p(gx + depth, gy + w * t1, z - 2)
                p3 = self.p(gx + depth, gy + w * t0, z - 2)
                self.poly([p0, p1, p2, p3], c1 if i % 2 == 0 else c2, img)
            a = self.p(gx + depth, gy, z - 2)
            b = self.p(gx + depth, gy + w, z - 2)
            self.poly([a, b, (b[0], b[1] + 2), (a[0], a[1] + 2)], c1, img)

    def chimney(self, img, gx, gy, z, w=0.4, h=12, c=(168, 88, 68, 255)):
        """A stack standing on (gx, gy, z), extruded upward by h screen pixels.

        Screen y grows downward, so the shaft runs from the base plane up to
        base_y - h and the cap/flue close the stack at the top. Light stays
        upper-left: the u-face keeps the body colour, the v-face is shaded.
        """
        base = self.p(gx, gy, z)
        bx, by = base[0], base[1] - h
        self.poly([(bx, by), (bx + 6, by + 3),
                   (bx + 6, by + 3 + h), (bx, by + h)], c, img)
        self.poly([(bx + 6, by + 3), (bx + 10, by),
                   (bx + 10, by + h), (bx + 6, by + 3 + h)], darken(c, 0.22), img)
        self.poly([(bx, by), (bx + 6, by + 3), (bx + 10, by), (bx + 4, by - 3)],
                  darken(c, 0.08), img)
        self.poly([(bx + 2, by), (bx + 6, by - 2), (bx + 8, by), (bx + 4, by + 2)],
                  (60, 48, 46, 255), img)

    def sign(self, img, gx, gy, z, w=0.9, h=8, facing_u=True,
             board=(58, 78, 96, 255), text=(250, 240, 210, 255), icon_pixels=None):
        self.wall_rect(img, gx, gy, 0, 0, z, w, h, board, (40, 50, 62, 255), facing_u=facing_u)
        if icon_pixels:
            ox, oy = self.p(gx + w / 2, gy, z + h / 2)
            # icon is a small square pixel list, flattened onto the wall
            for (ix, iy, c) in icon_pixels:
                px(img, round(ox) + ix, round(oy) + iy, c)

    def flag(self, img, gx, gy, z, pole_h=18, cloth=(226, 82, 72, 255)):
        x, y = self.p(gx, gy, z)
        vline(img, round(x), round(y), round(y - pole_h), (90, 84, 76, 255))
        px(img, round(x), round(y - pole_h), (220, 210, 180, 255))
        for i in range(8):
            for j in range(5):
                px(img, round(x) + 1 + i, round(y) - pole_h + 1 + j,
                   cloth if (i + j) % 2 == 0 else lighten(cloth, 0.35))

    def planter(self, img, gx, gy, z, c=(196, 120, 78, 255), flower=(240, 120, 150, 255)):
        x, y = self.p(gx, gy, z)
        w = 10
        self.poly([(x, y), (x + w, y + 5), (x + w, y + 9), (x, y + 4)],
                  darken(c, 0.15), img)
        self.poly([(x, y + 4), (x + w, y + 9), (x + w, y + 12), (x, y + 7)],
                  darken(c, 0.35), img)
        for i in range(3):
            px(img, round(x) + 2 + i * 3, round(y) + 1, flower)
            px(img, round(x) + 2 + i * 3, round(y), (90, 150, 80, 255))

    def fence(self, img, gx0, gy0, gx1, gy1, z, h=9, c=(206, 176, 132, 255), gap=None):
        """A post-and-rail fence along a grid line, with an optional gap fraction."""
        import math as _m
        length = _m.hypot(gx1 - gx0, gy1 - gy0)
        n = max(2, int(length / 0.5) + 1)
        posts = []
        for i in range(n):
            t = i / (n - 1)
            if gap and gap[0] <= t <= gap[1]:
                posts.append(None)
                continue
            gx = gx0 + (gx1 - gx0) * t
            gy = gy0 + (gy1 - gy0) * t
            x, y = self.p(gx, gy, z)
            vline(img, round(x), round(y), round(y) - h, darken(c, 0.28))
            px(img, round(x), round(y) - h - 1, lighten(c, 0.25))
            posts.append((x, y))
        for i in range(len(posts) - 1):
            a, b = posts[i], posts[i + 1]
            if not a or not b:
                continue
            for hh in (h - 3, h - 6):
                line(img, round(a[0]), round(a[1]) - hh, round(b[0]), round(b[1]) - hh, c)
                line(img, round(a[0]), round(a[1]) - hh + 1, round(b[0]), round(b[1]) - hh + 1,
                     darken(c, 0.22))


def aa_poly_fix(img):
    return img
