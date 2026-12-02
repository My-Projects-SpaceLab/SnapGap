"""D102: Gapster and Gaplord pictures (owner's art, art_source/forms/) -> game/art/forms/.

Each picture is cut from its grey background (flood fill from the edges, so light fur inside stays),
the soft floor shadow and the AI mark are left out, the white fringe is removed, it is sharpened.
Made: <form>_stand, <form>_side_l, <form>_back, <form>_side_r, <form>_dizzy (mirrored: looks left
like the other game-over pose), and a copy of stand / dizzy in every skin colour.
Run:  python3 tools/make_forms.py
"""
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cut_objects import objects  # noqa: E402
from cutout import components  # noqa: E402
from make_skins import SKINS  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source", "forms")
OUT = os.path.join(HERE, "..", "game", "art", "forms")
HEIGHT = 720            # stored height (px): big and sharp for the home screen


def clean(im):
    """no floor shadow (colourless pixels in the lowest part), one piece, no white fringe, sharp"""
    a = np.asarray(im).astype(float)
    h = a.shape[0]
    rgb = a[..., :3]
    ch = rgb.max(2) - rgb.min(2)
    rows = np.arange(h)[:, None]
    shadow = (ch < 22) & (rgb.max(2) < 215) & (rows > h * 0.9)
    a[..., 3] = np.where(shadow, 0, a[..., 3])
    lab, sz = components(a[..., 3] > 60)
    if sz:
        k = max(sz, key=sz.get)
        a[..., 3] = np.where(lab == k, a[..., 3], 0)
    # un-mix the light grey background from the soft edge
    al = a[..., 3:4] / 255.0
    edge = (al > 0.02) & (al < 0.98)
    bg = np.array([217.0, 217.0, 217.0])
    a[..., :3] = np.clip(np.where(edge, (a[..., :3] - (1 - al) * bg) / np.maximum(al, 0.05), a[..., :3]), 0, 255)
    out = Image.fromarray(a.astype(np.uint8))
    out = out.crop(out.getbbox())
    k = HEIGHT / out.height
    if k < 1.0:
        out = out.resize((round(out.width * k), HEIGHT), Image.LANCZOS)
    rgbi = out.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.6, percent=120, threshold=1))
    rgbi = ImageEnhance.Contrast(rgbi).enhance(1.05)
    res = rgbi.convert("RGBA")
    res.putalpha(out.getchannel("A"))
    return res


def skin_pic(im, col):
    """the fur takes the skin colour (light and shadow kept). Kept as drawn: the crown / wings at the
    top (bluer than the mint head fur), the galaxy and the dark ear linings, pink pads and cheeks."""
    a = np.asarray(im).astype(float)
    rgb = a[..., :3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    v = rgb.max(2) / 255
    sat = (rgb.max(2) - rgb.min(2)) / np.maximum(rgb.max(2), 1)
    h = a.shape[0]
    rows = np.arange(h)[:, None]
    top = rows < h * 0.33
    keep = (top & (b > g + 3)) | ((v < 0.5) & (b > g + 25)) | (v < 0.22) | ((sat > 0.42) & (b > g + 25)) | (r > g + 10)
    fur = (~keep) & (a[..., 3] > 0)
    lum = rgb @ [0.3, 0.59, 0.11]
    ref = np.percentile(lum[fur], 95) if fur.any() else 255.0
    n = np.clip(lum / ref, 0, 1.15)
    tint = np.clip(np.array(col, float) * n[..., None] ** 0.9 + np.clip(n - 1, 0, 1)[..., None] * 255, 0, 255)
    m = np.asarray(Image.fromarray((fur * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))).astype(float)[..., None] / 255
    a[..., :3] = tint * m + rgb * (1 - m)
    return Image.fromarray(a.astype(np.uint8))


def cut(name, n=1):
    obs = objects(os.path.join(SRC, name + ".webp"), min_size=20000, light=190, chroma=14)
    obs.sort(key=lambda o: o[0][0])            # left to right
    return [clean(o[1]) for o in obs[:n]]


def main():
    os.makedirs(OUT, exist_ok=True)
    for form in ("gapster", "gaplord"):
        stand = cut(form + "_stand")[0]
        side_l, back, side_r = cut(form + "_turn", 3)
        dizzy = ImageOps.mirror(cut(form + "_dizzy")[0])
        pics = {"stand": stand, "side_l": side_l, "back": back, "side_r": side_r, "dizzy": dizzy}
        for k, im in pics.items():
            im.save(os.path.join(OUT, "%s_%s.png" % (form, k)))
        for skin, col in SKINS.items():
            for k in ("stand", "dizzy"):
                skin_pic(pics[k], col).save(os.path.join(OUT, "%s_%s_%s.png" % (form, k, skin)))
    print("form pictures:", len(os.listdir(OUT)))


if __name__ == "__main__":
    main()
