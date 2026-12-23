"""Draw media/thumbs.tga: every engraving of the storybook in small, for lists.

The contents page shows a picture beside each chapter, 60 units wide. Out of the full sheets that took up to
nine files of 4 MB each into memory, shrunk eightfold by the game with their fine lines broken up. This one
holds them all at 128 x 64, shrunk with care: 1024 x 1024, 8 x 16 cells.

    python tools/uithumbs.py             after tools/uiplates.py, uitales.py or uisagas.py changed a sheet
    python tools/uithumbs.py --check     fails when it no longer matches them

FILES is the order of A.THUMBS in Art.lua: each file's cells follow the ones before, in reading order.
Needs Pillow.
"""
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILES = (("tales", 8), ("deeds", 8), ("foes", 8), ("sagas", 8), ("wonders", 8), ("marvels", 8), ("scenes", 8), ("plates", 4),
         ("halls", 8), ("lands", 8))
W, H, ACROSS, DOWN = 128, 64, 8, 16
INK = 1.3  # thin lines go grey when they shrink; this much ink back


def media(name):
    return os.path.join(ROOT, "media", name + ".tga")


def draw():
    out = Image.new("L", (W * ACROSS, H * DOWN))
    at = 0
    for name, cells in FILES:
        alpha = Image.open(media(name)).convert("RGBA").getchannel("A")
        w, h = alpha.width // 2, alpha.height // (cells // 2)
        for i in range(cells):
            x, y = i % 2 * w, i // 2 * h
            small = alpha.crop((x, y, x + w, y + h)).resize((W, H), Image.LANCZOS).point(lambda v: min(255, int(v * INK)))
            # an empty edge, so a neighbour's lines never bleed in
            cell = Image.new("L", (W, H))
            cell.paste(small.crop((1, 1, W - 1, H - 1)), (1, 1))
            out.paste(cell, (at % ACROSS * W, at // ACROSS * H))
            at += 1
    white = Image.new("L", out.size, 255)
    return Image.merge("RGBA", (white, white, white, out))


if __name__ == "__main__":
    image = draw()
    if "--check" in sys.argv[1:]:
        if not os.path.exists(media("thumbs")) or Image.open(media("thumbs")).convert("RGBA").tobytes() != image.tobytes():
            sys.exit("media/thumbs.tga is stale: run python tools/uithumbs.py")
        print("media/thumbs.tga is up to date")
    else:
        image.save(media("thumbs"))
