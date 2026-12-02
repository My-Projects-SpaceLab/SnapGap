"""SnapGap badges (D99): cuts every badge out of the owner's sheets (art_source/badges/*.webp) into
game/art/badges/<id>.png (256 x 256, HD, see-through around the frame). Text, scrolls, trophies and
the AI mark on the sheets are left out: names and numbers are drawn by the game.
Each badge: an approximate centre (read from the sheet) -> snapped to the exact frame using the gold
of the frame -> round mask (soft edge) + the gold / gem ornaments around it.
Run:  python3 tools/make_badges.py
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cut_objects import objects  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source", "badges")
OUT = os.path.join(HERE, "..", "game", "art", "badges")
SIZE = 256

# sheet -> [(badge id, centre x, centre y, half size)]
SHEETS = {
    "starpath": [("starpath_%d" % i, x, y, 105) for i, (x, y) in enumerate(
        [(160, 240), (380, 240), (600, 240), (815, 240), (1015, 240), (160, 535), (383, 535), (658, 535), (897, 535)])],
    "gapwalker": [("gapwalker_%d" % i, x, y, 105) for i, (x, y) in enumerate(
        [(162, 235), (378, 235), (597, 235), (813, 235), (1015, 235), (162, 535), (380, 535), (597, 535), (813, 535), (1015, 535)])],
    "regulars": [(n, x, y, 105) for n, x, y in (
        ("regular_0", 162, 240), ("regular_1", 378, 240), ("regular_2", 594, 240), ("regular_3", 813, 240),
        ("regular_x100", 1015, 240), ("regular_4", 162, 535), ("regular_5", 378, 535), ("regular_x500", 597, 535),
        ("regular_6", 813, 535), ("frame_empty", 1015, 535))],
    "snapchain": [(n, x, y, 108) for n, x, y in (
        ("snapchain_0", 162, 240), ("snapchain_1", 548, 240), ("snapchain_2", 895, 240),
        ("snapchain_3", 162, 538), ("snapchain_x20", 405, 538), ("snapchain_4", 650, 538))],
    "misc": [("welcome", 378, 140, 118), ("pancake", 688, 140, 118), ("headhurter", 998, 140, 118),
             ("streak_0", 162, 410, 76), ("streak_1", 438, 410, 76), ("streak_2", 612, 410, 76),
             ("streak_3", 938, 410, 76), ("streak_4", 1215, 410, 76),
             ("glass_0", 315, 650, 74), ("glass_1", 613, 650, 74), ("glass_2", 900, 650, 74)],
    "crumble": [("crumble_%d" % i, x, 420, 150) for i, x in enumerate((238, 615, 960))],
    "crown": [("crown_0", 250, 420, 150), ("crown_1", 572, 420, 132), ("crown_2", 902, 420, 158)],
    "mushroom": [("mushroom_0", 122, 415, 82), ("mushroom_1", 288, 420, 128), ("mushroom_2", 612, 420, 128),
                 ("mushroom_3", 950, 425, 132)],
    "onetime": [("freepaws", 218, 265, 92), ("oceanheart", 578, 265, 92), ("lightspeed", 920, 265, 92),
                ("threeworlds", 213, 545, 92), ("nevergiveup", 578, 545, 92), ("frame_soon", 920, 545, 92)],
    "skyslipper": [(n, x, y, 105) for n, x, y in (
        ("sky_0", 162, 235), ("sky_1", 383, 235), ("sky_2", 603, 235), ("sky_x150", 822, 235),
        ("sky_xfairy", 162, 535), ("sky_3", 383, 535), ("sky_xgalaxy", 603, 535))] + [("sky_4", 793, 535, 125)],
    "whisker": [("whisker_0", 160, 235, 105), ("whisker_1", 382, 235, 105), ("whisker_2", 696, 245, 160),
                ("whisker_3", 1035, 235, 105), ("whisker_4", 162, 535, 105), ("whisker_5", 380, 535, 105),
                ("whisker_x500", 603, 535, 105), ("whisker_6", 848, 535, 115)],
    "treasury": [(n, x, y, 105) for n, x, y in (
        ("treasury_0", 162, 240), ("treasury_1", 383, 240), ("treasury_x1500", 603, 240), ("treasury_2", 815, 240),
        ("treasury_3", 162, 535), ("treasury_x10k", 383, 535), ("treasury_4", 603, 535), ("treasury_5", 815, 535))],
    "perfect": [("perfect_%d" % i, x, y, 112) for i, (x, y) in enumerate(
        [(355, 225), (688, 225), (1025, 225), (355, 515), (688, 515), (1025, 515)])],
    "moon_thuds": [("moon_%d" % i, x, 225, 116) for i, x in enumerate((230, 538, 840, 1145))]
                  + [("thuds_%d" % i, x, 545, 116) for i, x in enumerate((230, 538, 840, 1145))],
}
HALF_XY = {"whisker_2": (152, 88)}         # the oval frame
NOSNAP = {"mushroom_0", "mushroom_1", "gapwalker_4", "frame_empty", "gapwalker_9", "regular_x100", "sky_2", "treasury_2", "whisker_2", "starpath_7", "starpath_8", "starpath_4", "treasury_x1500", "sky_x150"}
WIDE = {"sky_4": 1.45, "whisker_2": 1.0}      # badges with parts outside the frame (wings) / an oval frame
# spare pictures used for Bubble Guard (shield saves)
SPARES = {"bubble_0": "sky_xfairy", "bubble_1": "sky_xgalaxy", "bubble_2": "whisker_x500", "bubble_3": "snapchain_x20"}
# Pocketful of Comets: the 4 icons of the owner's card, put into the empty frame
POCKET = [(578, 250), (575, 345), (578, 440), (572, 537)]


def snap(a, cx, cy, half):
    """move the guessed centre onto the frame: the middle of the gold around it"""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    x0, x1 = max(0, cx - int(half * 1.15)), min(a.shape[1], cx + int(half * 1.15))
    y0, y1 = max(0, cy - int(half * 1.06)), min(a.shape[0], cy + int(half * 1.04))
    mn = a.min(2)
    gold = ((r > b + 30) & (r > 110) & (g > 70) & (mn < 170))[y0:y1, x0:x1]     # not the light title / label text
    ys, xs = np.nonzero(gold)
    if len(xs) < 50:
        return cx, cy, half, half
    # robust extents (ignore a few stray pixels)
    lx, rx = np.percentile(xs, [0.5, 99.5])
    ty, by = np.percentile(ys, [0.5, 99.5])
    return int(x0 + (lx + rx) / 2), int(y0 + (ty + by) / 2), (rx - lx) / 2, (by - ty) / 2


MIRROR_RING = {"frame_empty", "gapwalker_9", "gapwalker_4", "starpath_4", "regular_x100"}   # next to the scroll
TOP_CLIP = {"sky_2"}                                                                     # subtitle above


def cut(a, bgi, cx, cy, half, hx, hy, wide=0.0, bid=""):
    pad = int(max(hx, hy) * (1.0 + max(wide - 1.0, 0.0)) + 10)
    x0, y0 = cx - pad, cy - pad
    big = np.zeros((2 * pad, 2 * pad, 3))
    sx0, sy0 = max(0, x0), max(0, y0)
    sx1, sy1 = min(a.shape[1], x0 + 2 * pad), min(a.shape[0], y0 + 2 * pad)
    big[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = a[sy0:sy1, sx0:sx1]
    bgb = np.zeros_like(big)
    bgb[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = bgi[sy0:sy1, sx0:sx1]
    n = 2 * pad
    yy, xx = np.mgrid[0:n, 0:n]
    # the frame body: an ellipse a little inside the outer gold (the diamonds stick out ~14 px)
    rx, ry = max(hx - 13, 10), max(hy - 13, 10)
    e = np.sqrt(((xx - pad) / rx) ** 2 + ((yy - pad) / ry) ** 2)
    body = np.clip((1.0 - e) * min(rx, ry) / 1.5 + 0.5, 0, 1)
    r, g, b = big[..., 0], big[..., 1], big[..., 2]
    d = np.sqrt(((big - bgb) ** 2).sum(2))
    gold = (r > b + 30) & (r > 105) & (big.min(2) < 170)
    gem = (g > 140) & (b > 140) & (r < g - 20)
    near = e < 1.2
    orn = (gold | gem) & near & (d > 35)
    if wide > 1.0:
        orn |= (d > 55) & (e < wide * 1.25)               # wings and their glow
    orn = np.asarray(Image.fromarray((orn * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.8))).astype(float) / 255
    al = np.maximum(body, orn) * 255
    # cream paper (the sheets' scrolls) touching the ring: out
    paper = (big.min(2) > 175) & (np.abs(big[..., 0] - big[..., 2]) < 70) & (e > 0.82)
    al = np.where(paper, 0, al)
    # remove the sheet's colour mixed into soft edges (no dark halo)
    f = np.clip(al / 255, 0.03, 1)[..., None]
    rgb = np.where(f < 0.98, np.clip((big - (1 - f) * bgb) / f, 0, 255), big)
    out = np.dstack([rgb, al])
    if bid in MIRROR_RING:
        ring = (e > 0.8)[:, pad:]
        right = out[:, pad:].copy()
        left = out[:, :pad][:, ::-1]
        w = min(right.shape[1], left.shape[1])
        right[:, :w][ring[:, :w]] = left[:, :w][ring[:, :w]]
        right[:, w:, 3] = 0
        out[:, pad:] = right
    if bid in TOP_CLIP:
        top = int(pad - ry - 4)
        out[:max(top, 0), :, 3] = np.where(np.abs(np.arange(n) - pad)[None, :] < 22, out[:max(top, 0), :, 3], 0)
    return Image.fromarray(out.astype(np.uint8))


def finish(im):
    """square, SIZE px, crisp"""
    w, h = im.size
    s = max(w, h)
    sq = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    sq.alpha_composite(im, ((s - w) // 2, (s - h) // 2))
    sq = sq.resize((SIZE, SIZE), Image.LANCZOS)
    rgb = sq.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.4, percent=110, threshold=1))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.05)
    out = rgb.convert("RGBA")
    out.putalpha(sq.getchannel("A"))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    made = {}
    for sheet, items in SHEETS.items():
        im = Image.open(os.path.join(SRC, sheet + ".webp")).convert("RGB")
        a = np.asarray(im).astype(float)
        bgi = np.asarray(im.filter(ImageFilter.GaussianBlur(40))).astype(float)
        for bid, cx, cy, half in items:
            sx, sy, hx, hy = snap(a, cx, cy, half) if bid not in NOSNAP else (cx, cy) + HALF_XY.get(bid, (half, half))
            if abs(sx - cx) > half * 0.35 or abs(sy - cy) > half * 0.35:
                sx, sy, hx, hy = cx, cy, half, half        # snapping went wrong: keep the guess
            b = finish(cut(a, bgi, sx, sy, half, hx, hy, WIDE.get(bid, 0.0), bid))
            b.save(os.path.join(OUT, bid + ".png"))
            made[bid] = b
    for new, old in SPARES.items():
        made[old].save(os.path.join(OUT, new + ".png"))
    # Pocketful of Comets: the card's 4 icons inside the empty frame
    card = Image.open(os.path.join(SRC, "pocketful_card.webp")).convert("RGBA")
    frame = made["frame_empty"]
    for i, (cx, cy) in enumerate(POCKET):
        ic = card.crop((cx - 44, cy - 44, cx + 44, cy + 44)).resize((150, 150), Image.LANCZOS)
        m = Image.new("L", (600, 600), 0)
        ImageDraw.Draw(m).ellipse((40, 40, 560, 560), fill=255)
        ic.putalpha(m.resize((150, 150), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.5)))
        b = frame.copy()
        b.alpha_composite(ic, ((SIZE - 150) // 2, (SIZE - 150) // 2))
        b.save(os.path.join(OUT, "pocket_%d.png" % i))
    # the Challenges button (owner's scroll badge, white background)
    ch = max(objects(os.path.join(SRC, "challenge_icon.webp"), min_size=3000), key=lambda o: o[2])[1]
    finish(ch).save(os.path.join(OUT, "challenges.png"))
    print("badges:", len(os.listdir(OUT)))


if __name__ == "__main__":
    main()
