"""Build the Codex's two heading faces from the published webfont subsets.

    python tools/uifonts.py ALEGREYA_DIR CINZEL_DIR

Each directory is an unpacked @fontsource package (npm): files/<face>-<subset>-700-normal.woff2. The
subsets are merged into one TrueType file with lining figures as the default digits and without layout
tables (the game reads neither), and written to media/codex-head.ttf (Alegreya Bold, the headings) and
media/codex-title.ttf (Cinzel Bold, the title plate). Both are under the SIL Open Font License; see
THIRD_PARTY_NOTICES.md. Needs fonttools and brotli.
"""
import os
import sys
import tempfile

from fontTools.merge import Merger, Options
from fontTools.ttLib import TTFont

MEDIA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "media")


def lining(font):
    """{ code point: glyph } for the digits' lining forms."""
    out, cmap = {}, font.getBestCmap()
    if "GSUB" not in font:
        return out
    gsub = font["GSUB"].table
    for rec in gsub.FeatureList.FeatureRecord:
        if rec.FeatureTag != "lnum":
            continue
        for i in rec.Feature.LookupListIndex:
            for st in gsub.LookupList.Lookup[i].SubTable:
                st = getattr(st, "ExtSubTable", st)
                for cp in range(0x30, 0x3A):
                    g = getattr(st, "mapping", {}).get(cmap.get(cp))
                    if g:
                        out[cp] = g
    return out


def build(folder, face, subsets, dest):
    parts = []
    with tempfile.TemporaryDirectory() as tmp:
        for s in subsets:
            path = os.path.join(folder, "files", "%s-%s-700-normal.woff2" % (face, s))
            if not os.path.exists(path):
                continue
            f = TTFont(path)
            digits = lining(f)
            for table in f["cmap"].tables:
                for cp, g in digits.items():
                    if cp in table.cmap:
                        table.cmap[cp] = g
            for tag in ("GSUB", "GPOS", "GDEF", "DSIG", "STAT", "fpgm", "prep", "cvt ", "gasp", "FFTM"):
                if tag in f:
                    del f[tag]
            for g in f["glyf"].glyphs.values():
                g.removeHinting() if hasattr(g, "removeHinting") else None
            f.flavor = None
            part = os.path.join(tmp, s + ".ttf")
            f.save(part)
            parts.append(part)
        out = Merger(Options()).merge(parts) if len(parts) > 1 else TTFont(parts[0])
        out.save(dest)
    done = TTFont(dest)
    print(os.path.basename(dest), os.path.getsize(dest), "bytes,", len(done.getBestCmap()), "characters")


if __name__ == "__main__":
    ale, cin = sys.argv[1:3]
    build(ale, "alegreya", ("latin", "latin-ext", "cyrillic", "cyrillic-ext"), os.path.join(MEDIA, "codex-head.ttf"))
    build(cin, "cinzel", ("latin", "latin-ext"), os.path.join(MEDIA, "codex-title.ttf"))
