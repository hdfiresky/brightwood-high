"""One audit pack per art family, built from artkit's own preview code.

Every lane reviews the same artefacts, produced the same way:

    python tools/art/qa_pack.py                 all families
    python tools/art/qa_pack.py --family props  one family

Writes to tools/art/preview/qa/:
  <family>_contact_2x.png     labelled grid on the game background
  <family>_silhouette_3x.png  flat shape, no colour
  <family>_value_3x.png       greyscale, hue removed
  <family>_check.json         artkit.validate findings per file
  <name>_frames.png           per-frame review, sprite sheets only

Read the pack before touching art; re-run it after and compare.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image

import artkit.preview as preview
from artkit.validate import check_file

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets"
OUT = ROOT / "tools" / "art" / "preview" / "qa"

FAMILIES = {
    "chars": {"dir": "chars", "frame": (16, 24), "frame_by_prefix": {"teacher": (18, 28), "student": (16, 24)}},
    "facilities": {"dir": "facilities", "holes": True, "hole_max": 200},
    "props": {"dir": "props"},
    "fx": {"dir": "fx"},
    "tiles": {"dir": "tiles", "tile": True},
    "ui": {"dir": "ui"},
    "fonts": {"dir": "fonts"},
    "icon": {"root_glob": "icon_*.png"},
}


def _paths(spec: dict) -> list[Path]:
    if "root_glob" in spec:
        return sorted(ASSETS.glob(spec["root_glob"]))
    return sorted((ASSETS / spec["dir"]).glob("*.png"))


def _interior_holes(img: Image.Image) -> tuple[int, int]:
    """Transparent pixels with opaque art above and below: a hole in a surface.

    Returns (count, largest connected hole). A missing wall read as background
    on a dark contact sheet, so this is measured on alpha, not judged by eye.
    """
    from collections import deque

    src = img.convert("RGBA")
    px = src.load()
    w, h = src.size
    above = [False] * w
    below = [False] * w
    has_above = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            has_above[y][x] = above[x]
            if px[x, y][3]:
                above[x] = True
    mask = [[False] * w for _ in range(h)]
    for y in range(h - 1, -1, -1):
        for x in range(w):
            if px[x, y][3] == 0 and has_above[y][x] and below[x]:
                mask[y][x] = True
            if px[x, y][3]:
                below[x] = True
    count = sum(row.count(True) for row in mask)
    largest = 0
    for y in range(h):
        for x in range(w):
            if not mask[y][x]:
                continue
            size = 0
            queue = deque([(x, y)])
            mask[y][x] = False
            while queue:
                cx, cy = queue.popleft()
                size += 1
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and mask[ny][nx]:
                        mask[ny][nx] = False
                        queue.append((nx, ny))
            largest = max(largest, size)
    return count, largest


def _on_magenta(img: Image.Image) -> Image.Image:
    out = Image.new("RGBA", img.size, (255, 0, 255, 255))
    out.alpha_composite(img.convert("RGBA"))
    return out


def build(family: str, spec: dict) -> dict:
    paths = _paths(spec)
    if not paths:
        raise SystemExit(f"{family}: no images")
    images = [(p.stem, Image.open(p).convert("RGBA")) for p in paths]
    OUT.mkdir(parents=True, exist_ok=True)

    cols = 6 if family in {"ui", "fx", "props", "tiles"} else 4
    preview.contact(images, scale=2, cols=cols).save(OUT / f"{family}_contact_2x.png")
    preview.contact([(n, preview.silhouette(i)) for n, i in images], scale=3, cols=cols).save(
        OUT / f"{family}_silhouette_3x.png"
    )
    preview.contact([(n, preview.value(i)) for n, i in images], scale=3, cols=cols).save(
        OUT / f"{family}_value_3x.png"
    )
    # Magenta background: missing fills, holes and wrong alpha are invisible on
    # the dark sheet and obvious here.
    preview.contact(
        [(n, _on_magenta(i)) for n, i in images], scale=2, cols=cols
    ).save(OUT / f"{family}_alpha_2x.png")

    if spec.get("frame"):
        fw, fh = spec["frame"]
        for name, img in images:
            for prefix, size in spec.get("frame_by_prefix", {}).items():
                if name.startswith(prefix):
                    fw, fh = size
            if img.width % fw or img.height % fh:
                continue
            sheet = preview.frame_review(img, fw, fh, scale=3)
            sheet.save(OUT / f"{family}_{name}_frames.png")

    report = {}
    for path in paths:
        issues = check_file(path, tile=spec.get("tile", False))
        levels = [i for i in issues if i.level != "info"]
        if levels:
            report[str(path.relative_to(ROOT))] = [i.to_dict() for i in levels]
    if spec.get("holes"):
        limit = spec.get("hole_max", 200)
        for path, (name, img) in zip(paths, images):
            count, largest = _interior_holes(img)
            if largest > limit:
                report.setdefault(str(path.relative_to(ROOT)), []).append(
                    {
                        "code": "interior_holes",
                        "level": "error",
                        "message": f"{count} hole px, largest connected region {largest} px (limit {limit})",
                        "count": largest,
                        "hint": "Fill the wall/roof/floor; a missing fill is invisible on a dark background.",
                    }
                )
    (OUT / f"{family}_check.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return {"family": family, "files": len(paths), "flagged": len(report)}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--family", default=None)
    args = parser.parse_args()
    names = [args.family] if args.family else list(FAMILIES)
    if args.family and args.family not in FAMILIES:
        raise SystemExit(f"unknown family {args.family}; choose from {', '.join(FAMILIES)}")
    for name in names:
        info = build(name, FAMILIES[name])
        print(f"{info['family']}: {info['files']} files, {info['flagged']} flagged -> {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
