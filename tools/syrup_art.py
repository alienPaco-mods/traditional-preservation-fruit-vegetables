"""Beet syrup's icons, for build_food_icons.py (mock WIP/TPCore/art/beet_syrup_mock.png, user's go 2026-12-16): the
Bottle of Beet Syrup is vanilla's Maple Syrup bottle with its amber syrup turned the dark red-brown of cooked-down
beet juice (Rübenkraut), the maple leaf on its label painted out; Beet Pulp is a pale heap of pressed shreds of white sugar beet, painted from nothing.

Usage: imported by build_food_icons.py.
"""
import random

from PIL import Image, ImageDraw

import pzart

ICON, SS = 32, 8
SYRUP = (70, 30, 20)             # near black with a red-brown glint once lit
PULP = (200, 188, 152)           # pressed white beet: pale, a little grey
PULP_SHADE = (150, 138, 104)
PULP_LIGHT = (228, 220, 192)
PULP_FLECK = (150, 118, 66)      # a little juice left in it
PULP_EDGE = (96, 86, 62)
MAPLE = "Item_MapleSyrup"


def bottle_icon(maple):
    """Vanilla's Maple Syrup bottle with its amber pixels (red well over blue) repainted in the syrup's colour, their
    light and dark kept; the glass, cap, outline and label stay vanilla's."""
    icon = maple.convert("RGBA")
    px = icon.load()

    def amber(x, y):
        r, g, b, a = px[x, y]
        return a > 0 and r - b > 70 and r > g
    body = [y for y in range(icon.height) for x in range(icon.width) if amber(x, y)]
    top = min(body) + 6       # under the neck: the label's leaf is painted out with the syrup
    def syrup(x, y):
        r, g, b, a = px[x, y]
        return amber(x, y) or (a > 0 and y > top and r + g + b > 420)
    return pzart.recolour(icon, syrup, SYRUP, False, random.Random(5), (0.9, 1.1))


def _outlined(art, edge):
    result = art.copy()

    def solid(x, y):
        return 0 <= x < art.width and 0 <= y < art.height and art.getpixel((x, y))[3] > 100
    dark = pzart.tint(edge, 0.55)
    for x in range(art.width):
        for y in range(art.height):
            if not solid(x, y) and any(solid(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                result.putpixel((x, y), dark)
    return result


def pulp_icon():
    """A low heap of pressed shreds: short strands over a dome."""
    layer = Image.new("RGBA", (ICON * SS, ICON * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, foot, rx, height = 16, 23, 13, 10
    draw.ellipse(((cx - rx - 1) * SS, (foot - 4.5) * SS, (cx + rx + 1) * SS, (foot + 4.5) * SS), fill=PULP_SHADE + (255,))
    draw.chord(((cx - rx) * SS, (foot - height) * SS, (cx + rx) * SS, (foot + height) * SS), 180, 360, fill=PULP + (255,))
    mask = layer.split()[3]
    strands = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(strands)
    rng = random.Random(4)
    for _ in range(60):
        x, y = rng.uniform(cx - rx, cx + rx), rng.uniform(foot - height, foot + 4)
        dx, dy = rng.uniform(-2, 2), rng.uniform(-0.8, 0.8)
        sd.line(((x - dx) * SS, (y - dy) * SS, (x + dx) * SS, (y + dy) * SS),
                fill=rng.choice([PULP_LIGHT, PULP_SHADE, PULP_FLECK]) + (255,), width=SS)
    clipped = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    clipped.paste(strands, (0, 0), mask)
    layer.alpha_composite(clipped)
    return _outlined(pzart.hard_edges(layer.resize((ICON, ICON), Image.LANCZOS)), PULP_EDGE)
