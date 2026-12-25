"""D180: the share video's card from the owner's two pictures (art_source/share_card/): the empty template without the small grey star,
the window cut open (corner marks and crystals stay), plus the YOUR TURN stamp from the filled one.
Writes game/art/ui/share_card.png (756 x 1344).  Use: python3 tools/make_share_card.py"""
import os
import numpy as np
from PIL import Image, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
load = lambda n: np.asarray(Image.open(os.path.join(R, "art_source", "share_card", n)).convert("RGB")).astype(float)
a, b = load("template_empty.webp"), load("template_filled.webp")
H, W = a.shape[:2]
blur = lambda m, r: np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float) / 255


def heal(x, box):
    """the star is brighter and greyer than the smooth dark behind it: fill it smoothly from around it"""
    x0, y0, x1, y1 = box
    p = x[y0:y1, x0:x1]
    yy, xx = np.mgrid[y0:y1, x0:x1]
    dx, dy = np.abs(xx - 635.5) / 27.0, np.abs(yy - 1224.0) / 27.0
    m = (np.sqrt(dx) + np.sqrt(dy)) < 1.22                    # a 4-point star
    q = p.copy()
    q[m] = p[~m].mean(0)
    for _ in range(1500):
        n = (np.roll(q, 1, 0) + np.roll(q, -1, 0) + np.roll(q, 1, 1) + np.roll(q, -1, 1)) / 4
        q[m] = n[m]
    q[m] += np.random.default_rng(1).normal(0, .5, (int(m.sum()), 3))
    x[y0:y1, x0:x1] = q


heal(a, (598, 1186, 674, 1262))

# the stamp: with a soft edge (Gappi is drawn by the game: the player's own skin, from our sharp pictures)
m = np.zeros((H, W))
m[1000:1124, 512:662] = 1
m = blur(m, 2.0)[..., None]
a = a * (1 - m) + b * m

# the window: see-through where it is the plain dark blue; the gold marks and crystals stay
x0, y0, x1, y1 = 88, 354, 668, 939
base = np.median(a[500:800, 200:560].reshape(-1, 3), 0)
w = a[y0:y1, x0:x1]
al = np.clip((np.abs(w - base).max(2) - 14) / 70, 0, 1)
out = np.dstack([a, np.full((H, W), 255.0)])
c = np.where(al[..., None] > .02, (w - base * (1 - al[..., None])) / np.maximum(al[..., None], .02), w)
out[y0:y1, x0:x1, :3] = np.clip(c, 0, 255)
out[y0:y1, x0:x1, 3] = al * 255
Image.fromarray(out.round().clip(0, 255).astype(np.uint8), "RGBA").save(os.path.join(R, "game", "art", "ui", "share_card.png"), optimize=True)
print("window colour", base, " open part %.1f%%" % (100 * (al < .02).mean()))
