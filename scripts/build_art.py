"""Builds the pictures bappaapp.com serves under /art/ from the library in
data/art/gods (the original PNGs and their JSON sidecars stay there).

For each figure it writes <name>.webp (at most 1000px) and <name>-face.webp
(256px, the head, for story circles); each scene becomes <name>.webp at
its full size. Face crops are found from the alpha channel and can be set by
hand in data/art/faces.json as fractions of the picture:
{"<name>": {"cx": 0.5, "top": 0.02, "side": 0.25}}.

    python3 scripts/build_art.py            # all pictures
    python3 scripts/build_art.py hanuman    # names containing "hanuman"

Needs Pillow (pip install pillow).
"""

import glob
import json
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "data", "art", "gods")
OUT = os.path.join(ROOT, "apps", "mobile", "web", "art")
FACES = os.path.join(ROOT, "data", "art", "faces.json")


def face_box(im, over):
    """The head as (left, top, side) in pixels: a square at the top of the
    figure, centred on the opaque pixels of its upper band."""
    w, h = im.size
    alpha = im.getchannel("A")
    top = alpha.getbbox()[1]
    small = alpha.crop((0, top, w, top + int(0.2 * h))).resize((w // 4, 50))
    px = small.load()
    xs = [x for y in range(small.height) for x in range(small.width) if px[x, y] > 128]
    cx = (sum(xs) / len(xs) * 4) if xs else w / 2
    side = 0.27 * h
    cx = over.get("cx", cx / w) * w
    top = over.get("top", top / h) * h
    side = over.get("side", side / h) * h
    return cx - side / 2, top, side


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    faces = json.load(open(FACES)) if os.path.exists(FACES) else {}
    os.makedirs(OUT, exist_ok=True)
    count = 0
    for f in sorted(glob.glob(os.path.join(SRC, "*", "*.png"))):
        name = os.path.basename(f)[:-4]
        if only not in name:
            continue
        im = Image.open(f)
        if os.path.basename(os.path.dirname(f)).startswith("wave6"):
            im = im.convert("RGB")
            # Kept at full size: a story fills a 1080x1920 frame with it.
            im.save(os.path.join(OUT, name + ".webp"), "WEBP", quality=82, method=4)
            count += 1
            continue
        im = im.convert("RGBA")
        big = im.copy()
        big.thumbnail((1000, 1000))
        big.save(os.path.join(OUT, name + ".webp"), "WEBP", quality=80, method=4)
        left, top, side = face_box(im, faces.get(name, {}))
        face = Image.new("RGBA", (round(side), round(side)), (0, 0, 0, 0))
        face.paste(im.crop((round(left), round(top), round(left + side), round(top + side))), (0, 0))
        face.resize((256, 256), Image.LANCZOS).save(
            os.path.join(OUT, name + "-face.webp"), "WEBP", quality=82, method=4
        )
        count += 1
    print(f"{count} pictures in {os.path.relpath(OUT, ROOT)}")


if __name__ == "__main__":
    main()
