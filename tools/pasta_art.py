"""Egg pasta's art (Fruits and Vegetables), shared by tools/build_food_icons.py (the icons) and tools/build_tileset.py
(the Drying Frame's spots). Approved mock: WIP/TPCore/art/pasta_mock.py (user, 2026-12-14: the dough as drawn, Fresh
Pasta A, the nest; Dried Pasta C, the bundle; the drape on the frame and its colours as drawn).

Icons at 32 px: Pasta Dough (a ball of egg-yellow dough), Fresh Pasta (a nest of ribbons dusted with flour), Dried
Pasta (straight noodles in a bundle tied with twine). On TP Core's Drying Frame (its tools/rack_tiles.py): ribbons
draped over the rail at a spot, in LOOKS: wet (deep yolk yellow, a sheen), dry (pale cream, matte), rotten (grey-green).
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "TraditionalPreservationCore" / "tools"))
import pzart  # noqa: E402
import rack_tiles as rack  # noqa: E402

ICON, SS = 32, 8
WET = [(176, 124, 40), (214, 162, 58), (236, 192, 84), (250, 224, 140)]
DRY = [(178, 150, 96), (212, 186, 128), (230, 208, 156), (242, 228, 190)]
ROTTEN = [(92, 98, 64), (124, 130, 84), (150, 152, 104), (176, 176, 132)]
DOUGH = [(170, 120, 44), (210, 160, 66), (234, 192, 98), (248, 222, 150)]
FLOUR = (246, 242, 230)
TWINE = (150, 132, 98)
LOOKS = [WET, DRY, ROTTEN]   # a spot's look: 0 wet, 1 dry, 2 rotten
ICONS = {"EggPastaDough": "dough", "EggPastaFresh": "fresh", "EggPastaDried": "dried"}


def outlined(image, colour):
    """A one-pixel outline round the opaque pixels."""
    out = image.copy()
    src, px = image.load(), out.load()
    for y in range(image.height):
        for x in range(image.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < image.width and 0 <= ny < image.height and src[nx, ny][3]:
                    px[x, y] = colour + (255,)
                    break
    return out


def finish(layer, dark):
    return outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), tuple(int(c * 0.45) for c in dark))


def dough_icon():
    """A kneaded ball, light from the top left, a fold across it and a little flour."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy, rx, ry = 16 * SS, 18 * SS, 11 * SS, 8.5 * SS
    for i, colour in enumerate(DOUGH):
        k = 1 - i * 0.22
        ox, oy = -i * 1.6 * SS, -i * 1.5 * SS
        d.ellipse((cx - rx * k + ox, cy - ry * k + oy, cx + rx * k + ox, cy + ry * k + oy), fill=colour + (255,))
    d.arc((cx - 7 * SS, cy - 3 * SS, cx + 6 * SS, cy + 6 * SS), 200, 320, fill=DOUGH[0] + (255,), width=SS)
    rng = random.Random(3)
    for _ in range(14):
        x, y = cx + rng.uniform(-8, 8) * SS, cy + rng.uniform(-6, 4) * SS
        d.ellipse((x - 0.6 * SS, y - 0.6 * SS, x + 0.6 * SS, y + 0.6 * SS), fill=FLOUR + (255,))
    return finish(layer, DOUGH[0])


def ribbon(d, points, colours, width):
    """One ribbon along points: a dark edge under, the body, a light line on top."""
    d.line(points, fill=colours[0] + (255,), width=int(width + SS * 0.9), joint="curve")
    d.line(points, fill=colours[1] + (255,), width=int(width), joint="curve")
    d.line([(x - SS * 0.3, y - SS * 0.35) for x, y in points], fill=colours[2] + (255,), width=max(1, int(width * 0.35)))


def nest_icon(colours=WET, flour=16, seed=1, sheen=True):
    """A nest of ribbons coiled round, as fresh tagliatelle is laid to rest."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    cx, cy = 16 * SS, 17 * SS
    for turn in range(12):
        k = 1 - turn / 14
        rx, ry = rng.uniform(9.5, 11.5) * SS * k, rng.uniform(6.5, 7.5) * SS * k
        start, ox, oy = rng.uniform(0, math.tau), rng.uniform(-1.2, 1.2) * SS, rng.uniform(-1, 1) * SS
        points = [(cx + ox + rx * math.cos(start + a / 18 * 5.2), cy + oy + ry * math.sin(start + a / 18 * 5.2)) for a in range(19)]
        ribbon(d, points, colours, 2.0 * SS)
    if sheen:
        for _ in range(6):
            x, y = cx + rng.uniform(-8, 6) * SS, cy + rng.uniform(-6, 2) * SS
            d.line([(x, y), (x + 1.5 * SS, y - 0.4 * SS)], fill=colours[3] + (255,), width=SS)
    for _ in range(flour):
        x, y = cx + rng.uniform(-10, 10) * SS, cy + rng.uniform(-6, 6) * SS
        d.ellipse((x - 0.55 * SS, y - 0.55 * SS, x + 0.55 * SS, y + 0.55 * SS), fill=FLOUR + (255,))
    return finish(layer, colours[0])


def bundle_icon(colours=DRY):
    """Straight dried noodles in a bundle, tied in the middle with twine, lying on a slant."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rng = random.Random(9)
    angle = -0.55
    ca, sa = math.cos(angle), math.sin(angle)
    cx, cy = 16 * SS, 16 * SS
    for i in range(15):
        off = (i - 7) * 0.62 * SS
        spread = 1 + abs(i - 7) * 0.02
        half = rng.uniform(11.5, 13) * SS
        a = (cx - ca * half - sa * off * spread, cy - sa * half + ca * off * spread)
        b = (cx + ca * half - sa * off * spread, cy + sa * half + ca * off * spread)
        d.line([a, b], fill=colours[rng.choice([1, 1, 2, 3])] + (255,), width=int(0.9 * SS))
    for k in (-1.2, 0, 1.2):
        x, y = cx + ca * k * SS, cy + sa * k * SS
        d.line([(x + sa * 6 * SS, y - ca * 6 * SS), (x - sa * 6 * SS, y + ca * 6 * SS)], fill=TWINE + (255,), width=SS)
    return finish(layer, colours[0])


def icon(name):
    kind = ICONS[name]
    if kind == "dough":
        return dough_icon()
    if kind == "fresh":
        return nest_icon()
    return bundle_icon()


def drape(face, slot, colours, seed):
    """Ribbons hung over the rail at a spot: each falls down both sides of the rail, the front a little longer."""
    rail_z, t = rack.SLOTS[slot]
    along = -rack.FRAME_HALF_LENGTH + 2 * rack.FRAME_HALF_LENGTH * t
    layer = rack.new_layer()
    d = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    for i in range(7):
        a = along + (i - 3) * 0.028
        x, y = rack.rail_point(face, a, 0.0, rail_z)
        length = rng.uniform(9, 12.5)
        for side, k in ((-1, 0.8), (1, 1.0)):
            pts = [(x + side * 0.6 + math.sin(s / 2.5 + i) * 0.35, y + s) for s in [j * 0.5 for j in range(int(length * k * 2))]]
            colour = colours[1] if side < 0 else colours[rng.choice([1, 2, 2])]
            d.line(rack.scaled(pts), fill=colour + (255,), width=rack.SS)
        d.line(rack.scaled([(x - 0.6, y - 0.4), (x + 0.6, y - 0.4)]), fill=colours[3] + (255,), width=rack.SS)
    return pzart.shrink(layer)


def spot_overlay(face_index, slot, look):
    """The overlay of one frame spot at a look (0 wet, 1 dry, 2 rotten), face 0 S, 1 E."""
    return drape(rack.FACES[face_index], slot, LOOKS[look], slot * 11 + (3 if look == 0 else 4))
