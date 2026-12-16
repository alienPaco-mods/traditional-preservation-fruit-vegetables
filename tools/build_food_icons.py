#!/usr/bin/env python3
"""Paints the tomato paste icons of Traditional Preservation (Fruits and Vegetables) into 42/media/textures.

The Crock of Tomato Paste is vanilla's fired clay jar or glazed jar with the paste filling its mouth (the region and
the darkness test are Fish & Meat's Crock of Potted Meat), in two seals: a salt crust (pale salt flecks) or a cap of
oil or fat (a thin pale band over the paste). A spooned portion of Tomato Paste is a dollop of the paste with a curled
tip, painted from nothing (WIP/TPCore/art/tomato_paste_blob_mock.py, B, user 2026-12-11), in the same dark brick red. Approved mock: WIP/TPCore/art/tomato_paste_mock.py (user, 2026-11-27: "a darker
red, it's too bloodlike").

The egg pasta's icons (Pasta Dough, Fresh Pasta, Dried Pasta) are tools/pasta_art.py's; the Bottle of Beet Syrup and
Beet Pulp are tools/syrup_art.py's.

Usage: python3 tools/build_food_icons.py [path/to/ProjectZomboid/projectzomboid]
Needs Pillow. Rerun after editing the colours below.
"""
import math
import os
import random
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(os.environ.get("TPCORE", Path(__file__).resolve().parents[2] / "TraditionalPreservationCore")) / "tools"))
import pzart  # noqa: E402
import pasta_art  # noqa: E402
import syrup_art  # noqa: E402

GAME = Path.home() / ".local/share/Steam/steamapps/common/ProjectZomboid/projectzomboid"
ICON_PACKS = ["UI2.pack", "UI.pack"]
PASTE = (112, 40, 20)         # cooked-down tomato: a dark brick red-brown
PASTE_LIGHT = (140, 56, 28)
SALT = (232, 224, 214)
CAP = (236, 214, 150)         # oil or set fat over the paste
# Our crock icon: the vanilla jar it starts from and whether it is capped. The crock's model index picks among them
# in this order (IconsForTexture): clay, glazed; the sealed crock's the same two capped.
CROCKS = {
    "TomatoPaste_Clay": ("Item_ClayJar_Fired", False),
    "TomatoPaste_Glazed": ("Item_ClayJar_Glazed_Fired", False),
    "TomatoPaste_ClayCapped": ("Item_ClayJar_Fired", True),
    "TomatoPaste_GlazedCapped": ("Item_ClayJar_Glazed_Fired", True),
}
# A glass jar (vanilla's Empty Jar and Crafted Jar) holds it too, no lid (user, 2026-11-27): model index 2.
JARS = {"TomatoPaste_Jar": False, "TomatoPaste_JarCapped": True}
GLASS = "Item_GlassJar"


def crock(image, capped):
    """The jar's dark mouth filled with paste lit from the upper left, with salt flecks; capped, its top rows a thin
    pale cap instead."""
    icon = image.convert("RGBA").copy()
    pixels = icon.load()
    dots = random.Random(3)
    for y in range(3, 12):
        for x in range(19, 29):
            r, g, b, a = pixels[x, y]
            if a > 128 and 120 <= r + g + b < 260:
                shade = 1.05 - 0.03 * (y - 3) - 0.012 * (x - 19)
                colour = PASTE_LIGHT if (x + y) % 5 == 0 else PASTE
                if capped and y <= 5:
                    colour, shade = CAP, 1.0 - 0.04 * (y - 3)
                elif not capped and dots.random() < 0.12:
                    colour = SALT
                pixels[x, y] = tuple(max(0, min(255, int(c * shade))) for c in colour) + (255,)
    return icon


def jar(image, capped):
    """Vanilla's empty glass jar filled with paste: the glass's pale, bluish inside turned the paste's red below the
    shoulder, its brightest highlights kept as the glass's shine; capped, a thin pale band on top of the paste."""
    icon = image.convert("RGBA").copy()
    pixels = icon.load()
    rows = [y for y in range(icon.height) if any(pixels[x, y][3] > 128 for x in range(icon.width))]
    top = rows[0] + max(4, (rows[-1] - rows[0]) // 4) if rows else 0
    dots = random.Random(5)
    for y in range(top, icon.height):
        opaque = [x for x in range(icon.width) if pixels[x, y][3] > 128]
        left = opaque[0] if opaque else 0
        for x in range(icon.width):
            r, g, b, a = pixels[x, y]
            lum = (r + g + b) / 3
            if a < 128 or lum < 60:
                continue
            if left + 2 <= x <= left + 3 and lum > 200:
                continue  # the glass's shine, a narrow strip down the left
            if capped and y < top + 2:
                colour = CAP
            else:
                colour = PASTE_LIGHT if dots.random() < 0.12 else PASTE
                if not capped and y < top + 2 and dots.random() < 0.3:
                    colour = SALT
            k = 0.75 + 0.45 * lum / 255
            pixels[x, y] = tuple(max(0, min(255, int(c * k))) for c in colour) + (255,)
    return icon


DOLLOP_OUTLINE = (44, 16, 10, 255)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def paste_dollop(seed, peak=0.0, rx=11.5, ry=7.5, ridges=2, gloss=True):
    """A dollop: a low mound, a curled tip if peak > 0, lit from the top left, a few spoon ridges, a wet highlight."""
    size = 32
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    rnd = random.Random(seed)
    cx, cy = 16, 19
    shape = {}
    for y in range(size):
        for x in range(size):
            dx = (x + 0.5 - cx) / rx
            # mound: height falls off from the middle; the tip rises above the mound
            top = cy - ry * math.sqrt(max(0, 1 - dx * dx)) * (1 + 0.08 * math.sin(3 * dx + seed))
            if peak and abs(x + 0.5 - (cx + 2)) < 3.5:
                top -= peak * (1 - abs(x + 0.5 - (cx + 2)) / 3.5)
            bottom = cy + 4 * math.sqrt(max(0, 1 - dx * dx))
            if abs(dx) <= 1 and top <= y + 0.5 <= bottom:
                h = (bottom - (y + 0.5)) / max(1, bottom - top)  # 1 at the top edge, 0 at the base
                shape[(x, y)] = (dx, h)
    for (x, y), (dx, h) in shape.items():
        k = 0.7 + 0.55 * h - 0.25 * dx
        px[x, y] = shade(PASTE, k + rnd.uniform(-0.04, 0.04)) + (255,)
    # Spoon ridges: curved darker lines across the mound with a lit edge above.
    for r in range(ridges):
        yy = cy - ry * (0.2 + 0.3 * r)
        for x in range(size):
            dx = (x + 0.5 - cx) / rx
            y = int(yy + 2.5 * dx * dx + r)
            if (x, y) in shape and (x, y - 1) in shape and abs(dx) < 0.8:
                px[x, y] = shade(px[x, y][:3], 0.75) + (255,)
                px[x, y - 1] = shade(px[x, y - 1][:3], 1.15) + (255,)
    if gloss:  # a small wet highlight, top left
        hx, hy = int(cx - rx * 0.35), int(cy - ry * 0.55)
        for (x, y) in ((hx, hy), (hx + 1, hy), (hx - 1, hy + 1)):
            if (x, y) in shape:
                px[x, y] = (214, 132, 96, 255)
    for (x, y) in list(shape):
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if (nx, ny) not in shape and 0 <= nx < size and 0 <= ny < size and px[nx, ny][3] == 0:
                px[nx, ny] = DOLLOP_OUTLINE
    return img


def read_icons(game, wanted):
    icons = {}
    for pack in ICON_PACKS:
        for name in sorted(wanted - icons.keys()):
            try:
                icons.update(pzart.extract_sprites(game / "media/texturepacks" / pack, {name}))
            except SystemExit:
                pass  # not in this pack
    if wanted - icons.keys():
        raise SystemExit(f"icons not found in {ICON_PACKS}: {sorted(wanted - icons.keys())}")
    return icons


def main():
    game = Path(sys.argv[1]) if len(sys.argv) > 1 else GAME
    folder = Path(__file__).resolve().parent.parent / "42" / "media" / "textures"
    icons = read_icons(game, {source for source, _ in CROCKS.values()} | {GLASS, syrup_art.MAPLE})
    for name, capped in JARS.items():
        jar(icons[GLASS], capped).save(folder / f"Item_{name}.png")
    for name, (source, capped) in CROCKS.items():
        crock(icons[source], capped).save(folder / f"Item_{name}.png")
    # Its own name: vanilla's Tomato Paste (the tube) is Item_TomatoPaste, and the pack's icon wins over a loose file.
    paste_dollop(seed=2, peak=4, ry=7).save(folder / "Item_TomatoPasteSpoonful.png")
    for name in pasta_art.ICONS:
        pasta_art.icon(name).save(folder / f"Item_{name}.png")
    syrup_art.bottle_icon(icons[syrup_art.MAPLE]).save(folder / "Item_BottleOfBeetSyrup.png")
    syrup_art.pulp_icon().save(folder / "Item_BeetPulp.png")
    print(f"wrote {len(CROCKS) + len(JARS) + 3 + len(pasta_art.ICONS)} icons to {folder}")


if __name__ == "__main__":
    main()
