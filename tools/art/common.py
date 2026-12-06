"""Shared pixel-art helpers for the procedural asset pipeline.

Deterministic, dependency-free apart from Pillow. Every generated sprite is
built from explicit pixel operations so the result is reproducible and can be
diffed as source.
"""
from __future__ import annotations

import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ASSETS = os.path.join(ROOT, "assets")
PREVIEW = os.path.join(ROOT, "tools", "art", "preview")

TILE_W = 32
TILE_H = 16


# --------------------------------------------------------------------------- io
def ensure_dir(path: str) -> str:
    os.makedirs(path, exist_ok=True)
    return path


def save(img: Image.Image, relpath: str) -> str:
    path = os.path.join(ASSETS, relpath)
    ensure_dir(os.path.dirname(path))
    img.save(path)
    return path


def save_raw(img: Image.Image, abspath: str) -> str:
    ensure_dir(os.path.dirname(abspath))
    img.save(abspath)
    return abspath


# ------------------------------------------------------------------- colours
def hexc(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t: float) -> tuple[int, int, int, int]:
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(4))


def lighten(c, t: float) -> tuple[int, int, int, int]:
    return mix(c, (255, 255, 255, 255), t)


def darken(c, t: float) -> tuple[int, int, int, int]:
    return mix(c, (0, 0, 0, 255), t)


def shade(c, amount: int) -> tuple[int, int, int, int]:
    return (max(0, min(255, c[0] + amount)),
            max(0, min(255, c[1] + amount)),
            max(0, min(255, c[2] + amount)), c[3])


def with_alpha(c, a: int) -> tuple[int, int, int, int]:
    return (c[0], c[1], c[2], a)


# --------------------------------------------------------------------- canvas
def new(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def px(img: Image.Image, x: int, y: int, c) -> None:
    if 0 <= x < img.width and 0 <= y < img.height and c[3] > 0:
        img.putpixel((x, y), c)


def rect(img: Image.Image, x: int, y: int, w: int, h: int, c) -> None:
    if w <= 0 or h <= 0:
        return
    ImageDraw.Draw(img).rectangle([x, y, x + w - 1, y + h - 1], fill=c)


def hline(img, x0, x1, y, c):
    for x in range(min(x0, x1), max(x0, x1) + 1):
        px(img, x, y, c)


def vline(img, x, y0, y1, c):
    for y in range(min(y0, y1), max(y0, y1) + 1):
        px(img, x, y, c)


def line(img, x0, y0, x1, y1, c):
    """Bresenham line."""
    dx, dy = abs(x1 - x0), abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx - dy
    while True:
        px(img, x0, y0, c)
        if x0 == x1 and y0 == y1:
            break
        e2 = err * 2
        if e2 > -dy:
            err -= dy
            x0 += sx
        if e2 < dx:
            err += dx
            y0 += sy


def poly(img: Image.Image, points, c) -> None:
    """Fill a polygon without anti-aliasing (mask trick keeps hard edges)."""
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    solid = Image.new("RGBA", img.size, c)
    img.paste(solid, (0, 0), mask)


def poly_outline(img, points, c) -> None:
    n = len(points)
    for i in range(n):
        x0, y0 = points[i]
        x1, y1 = points[(i + 1) % n]
        line(img, int(x0), int(y0), int(x1), int(y1), c)


def blit(dst: Image.Image, src: Image.Image, x: int, y: int) -> None:
    dst.alpha_composite(src, (x, y))


def flip_h(img: Image.Image) -> Image.Image:
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def outline(img: Image.Image, color, diagonal: bool = False) -> Image.Image:
    """Return a copy with a 1px outline around every opaque pixel."""
    src = img.load()
    out = img.copy()
    w, h = img.size
    offs = [(-1, 0), (1, 0), (0, -1), (0, 1)]
    if diagonal:
        offs += [(-1, -1), (1, -1), (-1, 1), (1, 1)]
    for y in range(h):
        for x in range(w):
            if src[x, y][3] != 0:
                continue
            for dx, dy in offs:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                    out.putpixel((x, y), color)
                    break
    return out


# ------------------------------------------------------------------ isometric
def iso_mask(w: int, h: int) -> Image.Image:
    """Hard-edged 2:1 diamond mask."""
    mask = Image.new("L", (w, h), 0)
    px_ = mask.load()
    for y in range(h):
        for x in range(w):
            nx = abs((x + 0.5) - w / 2) / (w / 2)
            ny = abs((y + 0.5) - h / 2) / (h / 2)
            if nx + ny <= 1.0:
                px_[x, y] = 255
    return mask


def diamond(img: Image.Image, cx: int, cy: int, w: int = TILE_W, h: int = TILE_H, c=None) -> None:
    """Fill a diamond centred on (cx, cy)."""
    mask = iso_mask(w, h)
    solid = Image.new("RGBA", (w, h), c)
    img.paste(solid, (int(cx - w / 2), int(cy - h / 2)), mask)


def diamond_points(cx: float, cy: float, w: int, h: int):
    return [(cx, cy - h / 2), (cx + w / 2, cy), (cx, cy + h / 2), (cx - w / 2, cy)]


def tile_top(x: int, y: int, tw: int = TILE_W, th: int = TILE_H):
    """Screen position of tile (x,y)'s top vertex."""
    return ((x - y) * tw // 2, (x + y) * th // 2)


def tile_center(x: int, y: int, tw: int = TILE_W, th: int = TILE_H):
    tx, ty = tile_top(x, y, tw, th)
    return (tx + tw // 2, ty + th // 2)


def footprint_poly(w: int, h: int, ox: float, oy: float):
    """Base diamond corners of a w x h footprint whose bottom vertex is at ox,oy."""
    # Base corners A=(0,0) B=(w*16,w*8) C=((w-h)*16,(w+h)*8) D=(-h*16,h*8);
    # shift so the bottom vertex C lands on (ox, oy).
    sx = ox - (w - h) * 16
    sy = oy - (w + h) * 8
    return [
        (sx, sy),                          # A top
        (sx + w * 16, sy + w * 8),         # B right
        (sx + (w - h) * 16, sy + (w + h) * 8),  # C bottom
        (sx - h * 16, sy + h * 8),         # D left
    ]


def iso_noise(img: Image.Image, mask, c1, c2, scale: float = 4.0, seed: int = 0,
              amount: float = 1.0) -> None:
    """Fill masked pixels with smooth-ish value noise between two colours."""
    rng = random.Random(seed)
    gw = max(2, int(img.width / scale) + 2)
    gh = max(2, int(img.height / scale) + 2)
    grid = [[rng.random() for _ in range(gw)] for _ in range(gh)]

    def sample(gx, gy):
        x0, y0 = int(gx), int(gy)
        fx, fy = gx - x0, gy - y0
        fx = fx * fx * (3 - 2 * fx)
        fy = fy * fy * (3 - 2 * fy)
        a = grid[y0 % gh][x0 % gw]
        b = grid[y0 % gh][(x0 + 1) % gw]
        c = grid[(y0 + 1) % gh][x0 % gw]
        d = grid[(y0 + 1) % gh][(x0 + 1) % gw]
        top = a + (b - a) * fx
        bot = c + (d - c) * fx
        return top + (bot - top) * fy

    m = mask.load()
    p = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if m[x, y] == 0:
                continue
            n = sample(x / scale, y / scale)
            n = (n - 0.5) * amount + 0.5
            p[x, y] = mix(c1, c2, max(0.0, min(1.0, n)))


# -------------------------------------------------------------------- preview
def contact_sheet(entries, out_path, scale=3, bg_a=(58, 74, 92, 255), bg_b=(46, 60, 76, 255),
                  cols=6, pad=8, label_h=10) -> str:
    """entries: list of (image, label). Renders a labelled sheet to out_path."""
    from PIL import ImageDraw
    cell_w = max(i.width for i, _ in entries) * scale + pad * 2
    cell_h = max(i.height for i, _ in entries) * scale + pad * 2 + label_h
    rows = (len(entries) + cols - 1) // cols
    sheet = Image.new("RGBA", (cell_w * cols, cell_h * rows), (0, 0, 0, 0))
    d = ImageDraw.Draw(sheet)
    for idx, (img, label) in enumerate(entries):
        cx = (idx % cols) * cell_w
        cy = (idx // cols) * cell_h
        # checker background
        for yy in range(0, cell_h, 8):
            for xx in range(0, cell_w, 8):
                col = bg_a if ((xx // 8) + (yy // 8)) % 2 == 0 else bg_b
                d.rectangle([cx + xx, cy + yy, cx + xx + 7, cy + yy + 7], fill=col)
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (cx + pad, cy + pad))
        d.text((cx + pad, cy + cell_h - label_h + 1), label, fill=(235, 238, 245, 255))
    return save_raw(sheet, out_path)


def checker(w, h, a=(60, 76, 94, 255), b=(48, 62, 78, 255), s=8):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(0, h, s):
        for x in range(0, w, s):
            d.rectangle([x, y, x + s - 1, y + s - 1], fill=a if ((x // s) + (y // s)) % 2 == 0 else b)
    return img


def preview_scale(img: Image.Image, scale=4) -> Image.Image:
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST)
