"""D89: Gappi skins. Makes a gold copy of every Gappi picture (game/art/gappi/*.png -> game/art/gappi/gold/).
Only the fur changes colour (light and shadow kept, so it still looks like soft fur); the galaxy belly,
eyes, crown gem and inner ears keep their colours. Run after tools/make_sprites.py:
    python3 tools/make_skins.py
"""
import os

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "game", "art", "gappi")
SKINS = {"gold": (255, 208, 130), "pink": (255, 196, 214), "lilac": (214, 192, 255)}   # skin -> fur colour (D94)
SKIP = ("shield.png",)


def recolor(im, target):
    a = np.asarray(im.convert("RGBA")).astype(float)
    rgb = a[..., :3]
    val = rgb.max(2)
    ch = val - rgb.min(2)
    fur = np.clip((70 - ch) / 30, 0, 1) * np.clip((val - 60) / 40, 0, 1) * (a[..., 3] > 0)   # pale, colourless = fur
    lum = rgb @ [0.3, 0.59, 0.11]
    sel = lum[fur > 0.5]
    ref = np.percentile(sel, 95) if sel.size else 255.0
    n = np.clip(lum / ref, 0, 1.15)
    out = np.clip(np.array(target, float)[None, None, :] * n[..., None] ** 0.9 + np.clip(n - 1, 0, 1)[..., None] * 255, 0, 255)
    m = np.asarray(Image.fromarray((fur * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))) / 255.0
    rgb2 = out * m[..., None] + rgb * (1 - m[..., None])
    return Image.fromarray(np.dstack([rgb2, a[..., 3]]).astype(np.uint8))


def main():
    for skin, col in SKINS.items():
        out = os.path.join(SRC, skin)
        os.makedirs(out, exist_ok=True)
        n = 0
        for f in sorted(os.listdir(SRC)):
            if f.endswith(".png") and f not in SKIP and not f.startswith("_"):
                recolor(Image.open(os.path.join(SRC, f)), col).save(os.path.join(out, f))
                n += 1
        print(skin, n, "pictures")


if __name__ == "__main__":
    main()
