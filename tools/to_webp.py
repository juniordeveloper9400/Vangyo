"""Compress dress photos to WebP without losing quality.

Usage (from the project folder):
    python tools/to_webp.py                 # every png/jpg in assets/dresses
    python tools/to_webp.py some/photo.png  # specific files

* PNG (and other lossless sources) -> LOSSLESS WebP: pixel-identical, transparency kept.
* JPG/JPEG                          -> WebP at quality 95 (the JPG is already lossy).
The original is deleted only when the WebP is actually smaller. Needs Pillow:
    pip install pillow
"""
import sys
from pathlib import Path

from PIL import Image

FOLDER = Path(__file__).resolve().parent.parent / "assets" / "dresses"
SOURCES = {".png", ".jpg", ".jpeg"}


def convert(src: Path) -> None:
    dst = src.with_suffix(".webp")
    lossy = src.suffix.lower() in {".jpg", ".jpeg"}
    with Image.open(src) as im:
        im.load()
        if im.mode not in ("RGB", "RGBA"):
            im = im.convert("RGBA" if "transparency" in im.info or im.mode in ("LA", "PA") else "RGB")
        if lossy:
            im.save(dst, "WEBP", quality=95, method=6)
        else:
            im.save(dst, "WEBP", lossless=True, quality=100, method=6, exact=True)

    before, after = src.stat().st_size, dst.stat().st_size
    if after < before:
        src.unlink()
        print(f"{src.name}: {before / 1024:.0f} KB -> {dst.name} {after / 1024:.0f} KB ({100 - after * 100 // before}% smaller)")
    else:
        dst.unlink()
        print(f"{src.name}: kept (WebP would be {after / 1024:.0f} KB, not smaller than {before / 1024:.0f} KB)")


def main() -> None:
    files = [Path(a) for a in sys.argv[1:]] or sorted(p for p in FOLDER.iterdir() if p.suffix.lower() in SOURCES)
    if not files:
        print("Nothing to convert.")
    for f in files:
        convert(f)


if __name__ == "__main__":
    main()
