#!/usr/bin/env python3
"""Build the macOS app icon (icns + UI png) from a square logo image.

The source artwork is expected to be a rounded tile on a light, near-uniform
background: the background is flood-filled away and the tile's own rounded edge
becomes the icon edge. Anything left over is trimmed by one or two pixels so the
icon has no pale rim at small sizes.

Usage:
    python3 Tools/Distribution/make-icon.py path/to/logo.png [appicon.icns]

Requires Pillow; iconutil ships with macOS.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

CANVAS = 1024       # macOS icon canvas
CONTENT = 824       # artwork size inside the canvas (system guideline)
MARKER = (255, 0, 255)
FILL_TOLERANCE = 32  # light background vs. dark tile differ by ~200
EDGE_ERODE = 3
EDGE_FEATHER = 0.8


def cut_out_tile(source: Path) -> Image.Image:
    image = Image.open(source).convert("RGB")
    marked = image.copy()
    for point in ((0, 0), (marked.width - 1, 0), (0, marked.height - 1),
                  (marked.width - 1, marked.height - 1)):
        ImageDraw.floodfill(marked, point, MARKER, thresh=FILL_TOLERANCE)

    alpha = Image.new("L", marked.size, 255)
    marked_px = marked.load()
    alpha_px = alpha.load()
    for y in range(marked.height):
        for x in range(marked.width):
            if marked_px[x, y] == MARKER:
                alpha_px[x, y] = 0

    alpha = alpha.filter(ImageFilter.MinFilter(EDGE_ERODE * 2 + 1))
    tile = image.convert("RGBA")
    tile.putalpha(alpha)

    box = alpha.getbbox()
    if box is None:
        raise SystemExit("artwork became empty after background removal")
    return tile.crop(box)


def build_master(source: Path) -> Image.Image:
    tile = cut_out_tile(source)
    side = min(tile.size)
    left = (tile.width - side) // 2
    top = (tile.height - side) // 2
    tile = tile.crop((left, top, left + side, top + side))
    tile = tile.resize((CONTENT, CONTENT), Image.LANCZOS)
    tile.putalpha(tile.getchannel("A").filter(ImageFilter.GaussianBlur(EDGE_FEATHER)))

    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    offset = (CANVAS - CONTENT) // 2
    canvas.paste(tile, (offset, offset), tile)
    return canvas


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)

    source = Path(sys.argv[1]).expanduser()
    if not source.is_file():
        raise SystemExit(f"source image not found: {source}")

    repo_root = Path(__file__).resolve().parents[2]
    assets = repo_root / "Assets"
    icns_path = Path(sys.argv[2]).expanduser() if len(sys.argv) > 2 else assets / "appicon.icns"
    icns_path.parent.mkdir(parents=True, exist_ok=True)

    master = build_master(source)
    with tempfile.TemporaryDirectory() as temp:
        iconset = Path(temp) / "AppIcon.iconset"
        iconset.mkdir()
        for base in (16, 32, 128, 256, 512):
            for scale in (1, 2):
                px = base * scale
                suffix = "@2x" if scale == 2 else ""
                master.resize((px, px), Image.LANCZOS).save(iconset / f"icon_{base}x{base}{suffix}.png")
        subprocess.run(["iconutil", "-c", "icns", str(iconset), "-o", str(icns_path)], check=True)

    master.resize((512, 512), Image.LANCZOS).save(assets / "appicon.png")
    print(f"wrote {icns_path} and {assets / 'appicon.png'}")


if __name__ == "__main__":
    main()
