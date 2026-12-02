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
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cut_objects import objects  # noqa: E402
from cutout import components  # noqa: E402
from make_skins import SKINS  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source", "forms")
OUT = os.path.join(HERE, "..", "game", "art", "forms")
FORM_SKINS = {"gapster": {"coral": (255, 165, 140), "lime": (200, 245, 140), "sky": (150, 210, 255)},
              "gaplord": {"ruby": (250, 130, 150), "emerald": (120, 230, 170), "sapphire": (140, 180, 255)}}
HEIGHT = 720            # stored height (px): big and sharp for the home screen


def clean(im, bgc=(217.0, 217.0, 217.0)):
    """no floor shadow (colourless pixels in the lowest part), one piece, no white fringe, sharp"""
    a = np.asarray(im).astype(float)
    h = a.shape[0]
    rgb = a[..., :3]
    ch = rgb.max(2) - rgb.min(2)
    rows = np.arange(h)[:, None]
    lab, sz = components(a[..., 3] > 60)
    if sz:
        k = max(sz, key=sz.get)
        a[..., 3] = np.where(lab == k, a[..., 3], 0)
    # un-mix the light grey background from the soft edge
    al = a[..., 3:4] / 255.0
    edge = (al > 0.02) & (al < 0.98)
    bg = np.array(bgc, float)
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


def skin_pic(im, col, cyan_crown=False, galaxy_fix=False, core_fix=False):
    """the fur takes the skin colour (light and shadow kept). Kept as drawn: the crown / wings
    (a soft band at the top, no hard line), the galaxy, dark ear linings, pink pads and cheeks."""
    a = np.asarray(im).astype(float)
    rgb = a[..., :3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    v = rgb.max(2) / 255
    sat = (rgb.max(2) - rgb.min(2)) / np.maximum(rgb.max(2), 1)
    h = a.shape[0]
    rows = np.arange(h)[:, None]
    topw = np.clip((h * 0.42 - rows) / (h * 0.1), 0, 1)                 # soft, no line
    # D106: crown / wings = clearly blue-violet crystal or bright silver, in big connected pieces;
    # loose fur highlights (small specks) are fur
    violet = (b > g + 12) & (v > 0.45) & ((r > g - 10) | (v > 0.8))   # violet crystal or light glass, not teal shadow
    cyan = (((b > g - 2) & (v > 0.62) & (sat > 0.35)) | ((b > g - 8) & (v > 0.88) & (rows < h * 0.24))) & (rows < h * 0.3) if cyan_crown else np.zeros_like(violet)   # Gapster crown (teal fur is greener, darker)
    seed = violet | cyan
    near = np.asarray(Image.fromarray((seed * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(11))) > 0
    # silver / white / pink glints only right next to the crystal (white fur highlights are fur)
    mintish = (g > b - 3) & (g > r + 5)                                   # mint / mint-white fur shine
    tight = np.asarray(Image.fromarray((seed * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0
    light = ((sat < 0.13) & (v > 0.7)) | ((r > g) & (v > 0.78)) | (mintish & (v > 0.6))
    # light glass: anywhere next to crystal if not mint; mint-tinted glass only right inside the leaves
    crystal = seed | (near & ~mintish & light) | (tight & light)
    crystal &= topw > 0
    lab, sz = components(crystal)
    big = np.zeros_like(crystal)
    for k, cnt in sz.items():
        if cnt > 400:
            big |= lab == k
    # fill the holes inside the pieces (the gem's bright centre, glass highlights)
    hole = Image.fromarray(((~big) * 255).astype(np.uint8))
    pad = Image.new("L", (hole.width + 2, hole.height + 2), 255)
    pad.paste(hole, (1, 1))
    ImageDraw.floodfill(pad, (0, 0), 128)
    inner = np.asarray(pad)[1:-1, 1:-1] == 255
    lab2, sz2 = components(inner)
    for k2, cnt2 in sz2.items():
        if cnt2 < 2500:
            big |= (lab2 == k2) & (b > g + 2)        # D107: holes in crystal = crystal; not the white fur between pieces
        if cnt2 < 260:
            mint = (g > b - 3) & (g > r + 5)        # mint-white fur shine: stays fur
            big |= (lab2 == k2) & ~mint             # small closed holes (the diamond's bright centre): crystal
    keep = big.astype(float) * topw
    # D109: the galaxy belly: the biggest deep-blue blob, filled as an oval with a margin (its bright
    # centre and cyan rim stay as drawn)
    W = a.shape[1]
    cols = np.arange(W)[None, :]
    gal = (b > g + 25) & (v < 0.75) & (rows > h * 0.35) & (np.abs(cols - W / 2) < W * 0.22)   # the middle only (not the ear linings)
    labg, szg = components(gal)
    if szg and galaxy_fix:              # D109: Gapster standing only (others were already right; not touched)
        kk = max(szg, key=szg.get)
        ys, xs = np.nonzero(labg == kk)
        cy, cx = ys.mean(), xs.mean()
        ry = (ys.max() - ys.min()) / 2 * 1.04 + 2
        rx = (xs.max() - xs.min()) / 2 * 1.04 + 2
        yy, xx = np.mgrid[0:h, 0:W]
        oval = (((yy - cy) / ry) ** 2 + ((xx - cx) / rx) ** 2) < 1
        # inside the oval: the galaxy's blue / white pixels stay; mint fur (paws over it) is fur
        rr = np.sqrt(((yy - cy) / ry) ** 2 + ((xx - cx) / rx) ** 2)
        galpx = oval & ((b >= g - 4) | ((v > 0.9) & (rr < 0.55)))   # galaxy blue / white, bright core
        keep = np.maximum(keep, galpx.astype(float))
    if szg and core_fix:                # D109: Gapster dizzy: the galaxy's white-blue centre glow stays as drawn
        # the centre = the biggest pure white spot in the middle of the body (paws are mint, not white)
        white = (rgb.min(2) > 225) & (rows > h * 0.4) & (np.abs(cols - W / 2) < W * 0.22)
        labw, szw = components(white)
        if szw:
            kk = max(szw, key=szw.get)
            ys, xs = np.nonzero(labw == kk)
            cy, cx = ys.mean(), xs.mean()
            rad = max(ys.max() - ys.min(), xs.max() - xs.min()) * 0.5 + 22
            yy, xx = np.mgrid[0:h, 0:W]
            core = (((yy - cy) ** 2 + (xx - cx) ** 2) < rad ** 2) & (b >= g - 3) & (v > 0.5)
            keep = np.maximum(keep, core.astype(float))
    keep = np.maximum(keep, (((v < 0.5) & (b > g + 25)) | (v < 0.22) | ((sat > 0.42) & (b > g + 25)) | (r > g + 10)).astype(float))
    keep = np.asarray(Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0))).astype(float) / 255
    # D107: the soft outer edge (half see-through) next to crystal is not coloured
    edge = (a[..., 3] < 235) & (np.asarray(Image.fromarray((big * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))) > 0)
    keep = np.maximum(keep, edge.astype(float))
    fur = (1 - keep) * (a[..., 3] > 0)
    lum = rgb @ [0.3, 0.59, 0.11]
    ref = np.percentile(lum[fur > 0.5], 95) if (fur > 0.5).any() else 255.0
    n = np.clip(lum / ref, 0, 1.15)
    tint = np.clip(np.array(col, float) * (0.25 + 0.8 * np.minimum(n, 1.08)[..., None]) + np.clip(n - 1.08, 0, 1)[..., None] * 120, 0, 255)   # D107: shine stays in the skin colour (no white patches)
    a[..., :3] = tint * fur[..., None] + rgb * (1 - fur[..., None])
    return Image.fromarray(a.astype(np.uint8))


def bg_mask(a, tol):
    """pixels that are the sheet's flat grey: close to the colour of the corners (all 3 channels)"""
    h, w = a.shape[:2]
    corners = np.concatenate([a[:20, :20].reshape(-1, 3), a[:20, -20:].reshape(-1, 3), a[-20:, :20].reshape(-1, 3), a[-20:, -20:].reshape(-1, 3)])
    bg = np.median(corners, 0)
    d = np.abs(a - bg).max(2)
    return d < tol, bg


def cut(name, n=1):
    """D103: background = the exact flat grey (not 'any light colour': silver and crystal stay).
    Grey connected to the edge goes; grey holes inside (between ear, arm, body) go too."""
    im = Image.open(os.path.join(SRC, name + ".webp")).convert("RGB")
    a = np.asarray(im).astype(float)
    h, w = a.shape[:2]
    soft, bgc = bg_mask(a, 9)
    # the floor shadow and the AI mark are part of the background
    rows = np.arange(h)[:, None]
    dark_shadow = (np.abs(a - bgc).max(2) < 90) & ((a.max(2) - a.min(2)) < 30) & (rows > h * 0.72)
    if name == "gapster_dizzy":         # D109: the paw edges are pale mint, not shadow
        dark_shadow &= ~((a[..., 1] > a[..., 2] + 2) & (a[..., 1] > a[..., 0] + 15))
        dark_shadow &= ~((a[..., 1] > a[..., 0] + 6) & (a[..., 2] > a[..., 0] + 6))   # pale blue-mint paw edge
    # the crown's soft grey glow on the sheet (top of the picture): background too
    satg = (a.max(2) - a.min(2)) / np.maximum(a.max(2), 1)
    glow = (np.abs(a - bgc).max(2) < 28) & (satg < 0.08) & (a.max(2) < 232) & (rows < h * 0.32) & name.startswith("gapster")
    # D109: the floor shadow between / under the feet (bluish grey; the fur is greener or brighter)
    ga, ba = a[..., 1], a[..., 2]
    floor = (rows > h * 0.78) & (ba >= ga - 4) & (satg < 0.3) & (a.max(2) < 225) & (name in ("gapster_stand", "gapster_turn"))   # only where that shadow is
    bgm = soft | dark_shadow | glow | floor
    lab, sz = components(bgm)
    outside = np.zeros_like(bgm)
    for k, cnt in sz.items():
        m = lab == k
        ys, xs = np.nonzero(m)
        touches = ys.min() == 0 or xs.min() == 0 or ys.max() == h - 1 or xs.max() == w - 1
        if touches:
            outside |= m
        elif cnt > 600 and np.abs(a[m] - bgc).max(1).mean() < 4.0:   # a real gap: big and exactly grey
            outside |= m
        elif cnt > 40 and ys.max() < h * 0.35 and np.abs(a[m] - bgc).max(1).mean() < 5.0:   # grey between crown points
            outside |= m
    fg = ~outside
    lab, sz = components(fg)
    pieces = sorted([(cnt, k) for k, cnt in sz.items() if cnt > 20000], reverse=True)[:n]
    out = []
    for _, k in pieces:
        m = lab == k
        al = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.9))
        rgba = im.convert("RGBA")
        rgba.putalpha(al)
        ys, xs = np.nonzero(m)
        out.append((xs.min(), rgba.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))))
    out.sort(key=lambda t: t[0])                # left to right
    return [clean(o[1], bgc) for o in out]


def main():
    os.makedirs(OUT, exist_ok=True)
    for form in ("gapster", "gaplord"):
        stand = cut(form + "_stand")[0]
        side_l, back, side_r = cut(form + "_turn", 3)
        dizzy = ImageOps.mirror(cut(form + "_dizzy")[0])
        pics = {"stand": stand, "side_l": side_l, "back": back, "side_r": side_r, "dizzy": dizzy}
        for k, im in pics.items():
            im.save(os.path.join(OUT, "%s_%s.png" % (form, k)))
        # D105 owner: Gapster and Gaplord have their OWN skins (bright, not like Gappi's, not violet)
        for skin, col in FORM_SKINS[form].items():
            for k in ("stand", "dizzy"):
                skin_pic(pics[k], col, form == "gapster", form == "gapster" and k == "stand", form == "gapster" and k == "dizzy").save(os.path.join(OUT, "%s_%s_%s.png" % (form, k, skin)))
    print("form pictures:", len(os.listdir(OUT)))


if __name__ == "__main__":
    main()
