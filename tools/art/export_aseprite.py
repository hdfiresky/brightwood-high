"""Convert every shipped PNG to a .aseprite source, pixel for pixel.

The game keeps loading PNGs. This tool adds an editable Aseprite file beside the
art tree under ``art/source/`` so the sprites can be opened and edited without
touching the runtime assets.

    python tools/art/export_aseprite.py            convert + validate
    python tools/art/export_aseprite.py --check    validate only

Nothing is resized or resampled: each .aseprite uses the PNG's exact width and
height. Animation frames (assets/fx/<name>_0..3.png) become one multi-frame file
with a tag, because four PNGs of the same animation are one sprite.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".." / "tools" / "artkit"))

from artkit import Art, Tag  # noqa: E402
from artkit.ase import write_aseprite  # noqa: E402
from artkit.validate import check_file  # noqa: E402

ASSET_DIR = ROOT / "assets"
OUT_DIR = ROOT / "art" / "source"
FRAME_RE = re.compile(r"^(?P<base>.+)_(?P<index>\d+)$")


def read_aseprite(path: Path) -> list[list[Image.Image]]:
    """Minimal .aseprite reader: returns frames, each a list of layer images."""
    import struct
    import zlib

    data = Path(path).read_bytes()
    magic, frames = struct.unpack_from("<HH", data, 4)
    if magic != 0xA5E0:
        raise ValueError(f"{path}: not an aseprite file")
    width, height = struct.unpack_from("<HH", data, 8)
    offset = 128
    layers: list[str] = []
    out: list[list[Image.Image]] = []
    for _ in range(frames):
        (size,) = struct.unpack_from("<I", data, offset)
        old_count, _duration = struct.unpack_from("<HH", data, offset + 6)
        count = old_count
        cursor = offset + 16
        layer_images: list[Image.Image] = []
        for _chunk in range(count):
            (chunk_size, kind) = struct.unpack_from("<IH", data, cursor)
            body = data[cursor + 6 : cursor + chunk_size]
            if kind == 0x2004:
                name_len = struct.unpack_from("<H", body, 16)[0]
                layers.append(body[18 : 18 + name_len].decode("utf-8"))
            elif kind == 0x2005:
                layer_index, _x, _y, _opacity, cel_type = struct.unpack_from("<HhhBH", body, 0)
                cel_w, cel_h = struct.unpack_from("<HH", body, 16)
                image = Image.new("RGBA", (cel_w, cel_h), (0, 0, 0, 0))
                if cel_type == 2:
                    image = Image.frombytes("RGBA", (cel_w, cel_h), zlib.decompress(body[20:]))
                elif cel_type != 0:
                    raise ValueError(f"{path}: unsupported cel type {cel_type}")
                while len(layer_images) <= layer_index:
                    layer_images.append(Image.new("RGBA", (cel_w, cel_h), (0, 0, 0, 0)))
                layer_images[layer_index] = image
            cursor += chunk_size
        out.append(layer_images)
        offset += size
    return out


def verify() -> int:
    """Prove every written .aseprite reproduces its source PNG pixel for pixel."""
    manifest = json.loads((OUT_DIR / "manifest.json").read_text(encoding="utf-8"))
    bad = 0
    for entry in manifest["files"]:
        frames = read_aseprite(ROOT / entry["aseprite"])
        sources = [Image.open(ROOT / p).convert("RGBA") for p in entry["source"]]
        if len(frames) != len(sources):
            print(f"MISMATCH frames {entry['aseprite']}")
            bad += 1
            continue
        for i, (stack, src) in enumerate(zip(frames, sources)):
            if not stack:
                print(f"MISSING layer {entry['aseprite']} frame {i}")
                bad += 1
                break
            if stack[0].size != src.size or stack[0].tobytes() != src.tobytes():
                print(f"MISMATCH pixels {entry['aseprite']} frame {i}")
                bad += 1
                break
    total = len(manifest["files"])
    print(f"verify: {total - bad}/{total} pixel-identical")
    return 1 if bad else 0


def _pngs() -> list[Path]:
    out = []
    for path in sorted(ASSET_DIR.rglob("*.png")):
        if any(part in {".godot", "build", "preview"} for part in path.parts):
            continue
        out.append(path)
    return out


def _groups(paths: list[Path]) -> list[tuple[str, list[Path]]]:
    """Group fx/NN frames into animations, everything else stays single."""
    groups: dict[str, list[Path]] = {}
    for path in paths:
        key = str(path.relative_to(ASSET_DIR).with_suffix(""))
        match = FRAME_RE.match(path.stem)
        if path.parent.name == "fx" and match:
            key = str(Path("fx") / match.group("base"))
        groups.setdefault(key, []).append(path)
    ordered = []
    for key in sorted(groups):
        frames = sorted(groups[key], key=lambda p: p.name)
        ordered.append((key, frames))
    return ordered


def convert(check_only: bool = False) -> dict:
    paths = _pngs()
    report: dict = {"files": [], "issues": {}, "count": 0}
    if not check_only:
        OUT_DIR.mkdir(parents=True, exist_ok=True)

    for key, frames in _groups(paths):
        images = [Image.open(f).convert("RGBA") for f in frames]
        size = images[0].size
        if any(img.size != size for img in images):
            raise SystemExit(f"{key}: frames disagree on size {[i.size for i in images]}")
        if not check_only:
            art = Art(size[0], size[1], layers=("art",), frames=len(images))
            for i, img in enumerate(images):
                art._layers["art"][i] = img
            tags = []
            if len(images) > 1:
                tags.append(Tag(Path(key).name, 1, len(images), 140))
            out = OUT_DIR / f"{key}.aseprite"
            write_aseprite(out, art, tags=tags)

        for path in frames:
            issues = check_file(path, tile=path.parent.name == "tiles")
            for issue in issues:
                if issue.level == "info":
                    continue
                key_issue = f"{issue.code}:{issue.level}"
                entry = report["issues"].setdefault(key_issue, {"count": 0, "files": []})
                entry["count"] += 1
                entry["files"].append(str(path.relative_to(ROOT)))
        report["files"].append(
            {
                "source": [str(p.relative_to(ROOT)) for p in frames],
                "aseprite": str((OUT_DIR / f"{key}.aseprite").relative_to(ROOT)),
                "width": size[0],
                "height": size[1],
                "frames": len(frames),
            }
        )
        report["count"] += 1

    if not check_only:
        (ROOT / "art" / "source" / "manifest.json").parent.mkdir(parents=True, exist_ok=True)
        (ROOT / "art" / "source" / "manifest.json").write_text(
            json.dumps(report, indent=2) + "\n", encoding="utf-8"
        )
    return report


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="validate PNGs without writing .aseprite")
    parser.add_argument("--verify", action="store_true", help="prove the written .aseprite matches the PNGs")
    args = parser.parse_args()
    if args.verify:
        return verify()
    report = convert(check_only=args.check)
    print(f"{report['count']} sprites")
    for code, entry in sorted(report["issues"].items()):
        files = ", ".join(entry["files"][:4])
        more = "" if len(entry["files"]) <= 4 else f" (+{len(entry['files']) - 4})"
        print(f"  {code} x{entry['count']}: {files}{more}")
    if not report["issues"]:
        print("  no issues")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
