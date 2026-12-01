"""Cut objects (walls, rings, tunnels...) out of a picture sheet with a plain light-grey background.

Unlike cutout.py (which keeps only the character's cool colours), this keeps EVERY colour: it removes
only the light, colourless background (and panel lines) that is connected to the picture edges.
objects(path) -> list of (bbox, RGBA image), largest first.
"""
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

from cutout import components


def bg_mask(a, light=180, chroma=16):
    mx, mn = a[..., :3].max(2), a[..., :3].min(2)
    bgish = (mx - mn < chroma) & (mx > light)
    h, w = bgish.shape
    seen = np.zeros_like(bgish)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if bgish[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if bgish[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    while q:
        cy, cx = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w and bgish[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    return seen


def objects(path, min_size=3000, light=180, chroma=16):
    im = Image.open(path).convert("RGB")
    a = np.asarray(im).astype(int)
    fg = ~bg_mask(a, light, chroma)
    lab, sizes = components(fg)
    out = []
    for k, s in sizes.items():
        if s < min_size:
            continue
        ys, xs = np.nonzero(lab == k)
        al = (lab == k).astype(np.uint8) * 255
        alpha = Image.fromarray(al).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
        rgba = im.convert("RGBA"); rgba.putalpha(alpha)
        box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
        out.append((box, rgba.crop(box), s))
    out.sort(key=lambda t: (t[0][1], t[0][0]))
    return out
