#!/usr/bin/env python3
"""Prepara una imagen de un Kódex para el juego: quita el fondo blanco,
recorta, centra sobre los pies y la guarda como PNG transparente.

Uso:  python3 tools/prep_kodex.py <imagen_original> <nombre>
Ej.:  python3 tools/prep_kodex.py docs/arte_original/voltrion.webp voltrion
Sale: assets/kodex/<nombre>.png   (el juego la usa solo)

La imagen original debe tener fondo blanco liso y el personaje mirando a la
DERECHA (si mira a la izquierda, añade --espejo).

Si el personaje tiene partes casi blancas (placas, cuernos) y se le borran,
sube el corte con --blanco 250 (por defecto 236; el fondo puro es 255)."""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ALTO = 640          # alto final en píxeles
BLANCO = 236        # a partir de aquí un píxel cuenta como "fondo blanco"
HUECO_MIN = 900     # huecos blancos cerrados más grandes que esto también se quitan


def main():
    src, name = sys.argv[1], sys.argv[2]
    flip = "--espejo" in sys.argv
    blanco = BLANCO
    if "--blanco" in sys.argv:
        blanco = int(sys.argv[sys.argv.index("--blanco") + 1])
    im = Image.open(src).convert("RGB")
    a = np.asarray(im).astype(np.float32)
    mn = a.min(axis=2)
    white = mn >= blanco
    lab, n = ndimage.label(white)
    border = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    bg = np.isin(lab, border[border > 0])
    sizes = ndimage.sum(white, lab, index=np.arange(1, n + 1))
    holes = 0
    for i, sz in enumerate(sizes, start=1):
        if sz >= HUECO_MIN and i not in border:
            bg |= lab == i
            holes += 1
    # Borde suave: los píxeles pegados al fondo se vuelven semitransparentes
    # y se les quita el blanco mezclado (así no queda un halo claro).
    ring = ndimage.binary_dilation(bg, iterations=2) & ~bg
    alpha = np.ones(mn.shape, np.float32)
    alpha[bg] = 0.0
    soft = np.clip((255.0 - mn) / 255.0 * 1.7, 0.0, 1.0)
    alpha[ring] = soft[ring]
    safe = np.maximum(alpha, 0.05)[..., None]
    rgb = np.where(ring[..., None], (a - (1.0 - alpha[..., None]) * 255.0) / safe, a)
    rgb = np.clip(rgb, 0, 255)
    out = np.dstack([rgb, alpha * 255.0]).astype(np.uint8)
    ys, xs = np.where(out[..., 3] > 16)
    out = out[ys.min(): ys.max() + 1, xs.min(): xs.max() + 1]
    if flip:
        out = out[:, ::-1]
    # Centrar la imagen sobre los pies (para que gire y se apoye bien en el suelo)
    h, w = out.shape[:2]
    foot = out[int(h * 0.90):, :, 3] > 64
    fx = np.where(foot.any(axis=0))[0]
    cx = (fx.min() + fx.max()) / 2.0
    half = int(max(cx, w - cx)) + 2
    canvas = np.zeros((h, half * 2, 4), np.uint8)
    x0 = int(round(half - cx))
    canvas[:, x0: x0 + w] = out
    res = Image.fromarray(canvas, "RGBA")
    res = res.resize((max(1, round(res.width * ALTO / res.height)), ALTO), Image.LANCZOS)
    dst = os.path.join(os.path.dirname(__file__), "..", "assets", "kodex", name + ".png")
    res.save(dst)
    print("ok", os.path.abspath(dst), res.size, "huecos cerrados quitados:", holes)


if __name__ == "__main__":
    main()
