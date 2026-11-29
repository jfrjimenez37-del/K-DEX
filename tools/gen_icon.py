#!/usr/bin/env python3
"""Icono provisional de la app. Uso: python3 tools/gen_icon.py"""
import math
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "icon")
os.makedirs(OUT, exist_ok=True)
GOLD = (255, 201, 60, 255)
BG = (13, 10, 28, 255)


def glyph(size, bg):
    s = size * 4
    im = Image.new("RGBA", (s, s), bg)
    d = ImageDraw.Draw(im)
    c = s / 2
    r = s * 0.30
    w = int(s * 0.028)
    for i in range(3):
        a0 = 360 * i / 3 + 14
        d.arc([c - r, c - r, c + r, c + r], a0, a0 + 120 - 28, fill=GOLD, width=w)
        a = math.radians(360 * i / 3)
        d.line([c + math.cos(a) * (r - w * 1.6), c + math.sin(a) * (r - w * 1.6),
                c + math.cos(a) * (r + w * 1.6), c + math.sin(a) * (r + w * 1.6)], fill=GOLD, width=w)
    k = r * 0.66
    bolt = [(0.22, -1.0), (-0.50, 0.12), (0.02, 0.12), (-0.22, 1.0), (0.50, -0.14), (-0.02, -0.14)]
    d.polygon([(c + x * k, c + y * k) for x, y in bolt], fill=GOLD)
    return im.resize((size, size), Image.LANCZOS)


glyph(192, BG).save(os.path.join(OUT, "icon_192.png"))
glyph(432, (0, 0, 0, 0)).save(os.path.join(OUT, "icon_fg_432.png"))
Image.new("RGBA", (432, 432), BG).save(os.path.join(OUT, "icon_bg_432.png"))
print("ok")
