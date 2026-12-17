"""Build the wall and hole pictures from the owner's sheets (art_source/) into game/art/world/.

walls: stone (normal / wide / drop-landed), wood, lava (red wall), glass, falling rock.
holes: the galaxy ring (open), the swirl (opening), the tunnel middle (wide walls).
Each picture is cut from its light-grey background (tools/cut_objects.py); the rings are also
separated from the stone around them by colour (purple / black ring, teal stone).
Run:  python3 tools/make_world.py
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cut_objects import objects  # noqa: E402
from cutout import components, fill_holes  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source")
OUT = os.environ.get("SNAPGAP_OUT", os.path.join(HERE, "..", "game", "art", "world"))   # D151: or a test folder


PX_PER_M = float(os.environ.get("SNAPGAP_PX", "200"))   # D87: 200; D151: 300 for the hd/ set (2K / 4K)
DRAWN_H_M = {        # how tall each picture is drawn in the game (metres)
    "wall_stone": 3.03, "wall_wood": 0.74, "wall_lava": 1.06, "wall_drop": 3.2,
    "hole_ring": 1.6, "hole_swirl": 1.2, "hole_tunnel": 1.4, "coin_*": 0.4, "power_*": 0.9,
    "hurdle_*": 1.0, "spring_up": 1.7, "spring_down": 1.0,
}


def sharpen(im):
    """D84: crisper edges and detail after shrinking (colour only; the alpha edge stays soft)"""
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))
    out = rgb.convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


def clarity(im, mode):
    """D90 (owner's picks from docs/clarity_*.png): B = sharp + clear, D = pop (local contrast,
    sharp, brighter). Same colours, only clearer. The soft shadow of D is drawn by the game."""
    rgb = im.convert("RGB")
    if mode == "B":
        r = rgb.filter(ImageFilter.UnsharpMask(radius=2, percent=160, threshold=1))
        r = ImageEnhance.Brightness(ImageEnhance.Contrast(r).enhance(1.15)).enhance(1.1)
    else:
        r = rgb.filter(ImageFilter.UnsharpMask(radius=8, percent=70, threshold=0))
        r = r.filter(ImageFilter.UnsharpMask(radius=1.5, percent=120, threshold=1))
        r = ImageEnhance.Brightness(ImageEnhance.Contrast(r).enhance(1.2)).enhance(1.2)
    out = r.convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


CLARITY = {          # D90: picture name (or prefix*) -> B / D
    "wall_*": "D", "hurdle_*": "D",
    "brick_*": "B", "crumble_*": "B",
    "power_*": "B", "coin_*": "B", "spring_*": "B",
    "ground_*_frost": "B", "ground_*_purple": "B", "ground_*_tile": "D",
    "sea": "D",
}


def clarity_mode(n):
    import fnmatch
    for k, m in CLARITY.items():
        if fnmatch.fnmatch(n, k):
            return m
    return None


def night_glow(img):
    """D90: the owner's sea in 'night glow': dark blue water, glowing light-blue wave tops, soft
    moonlight streaks (same picture, new colours); the small grey star mark painted over"""
    a = np.array(img.convert("RGBA")).astype(float)
    w = a.shape[1]
    a[:, int(w * 0.935):int(w * 0.98)] = a[:, int(w * 0.89):int(w * 0.935)]
    rgb = a[..., :3]
    h = rgb.shape[0]
    lum = rgb @ [0.3, 0.59, 0.11]
    n = np.clip(lum / np.percentile(lum, 98), 0, 1)
    d = (np.arange(h) / h)[:, None, None] ** 0.8
    col = (np.array([30.0, 70, 150]) * (1 - d) + np.array([4.0, 10, 40]) * d) * (0.55 + 0.7 * n[..., None])
    loc = np.asarray(Image.fromarray(lum.astype(np.uint8)).filter(ImageFilter.BoxBlur(12))).astype(float)
    f = np.clip((lum - loc - 8) / 25, 0, 1) * (np.arange(h) < h * 0.6)[:, None]
    foam = np.array([140.0, 245, 255])
    col = col * (1 - f[..., None]) + foam * f[..., None] * 1.3
    xs = np.arange(w)[None, :]
    st = (0.5 + 0.5 * np.sin(xs * 0.045) * np.sin(xs * 0.013 + 1)) ** 6
    col = col + np.array([90.0, 120, 160]) * (st * np.clip(1 - np.arange(h)[:, None] / h * 1.3, 0, 1))[..., None] * 0.5
    return Image.fromarray(np.dstack([np.clip(col, 0, 255), a[..., 3]]).astype(np.uint8))


def unmark(img):
    """D93: paint out the AI tool's small 4-point star mark (bottom-right corner of AI pictures):
    bright colourless pixels there are replaced by the smoothed picture around them"""
    a = np.array(img.convert("RGBA")).astype(float)
    h, w = a.shape[:2]
    y0, x0 = int(h * .72), int(w * .78)
    r = a[y0:, x0:, :3]
    med = np.asarray(Image.fromarray(r.astype(np.uint8)).filter(ImageFilter.MedianFilter(41))).astype(float)
    m = ((r.mean(2) - med.mean(2)) > 14) & ((r.max(2) - r.min(2)) < 45)
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(11))) > 0
    r[m] = med[m]
    a[y0:, x0:, :3] = r
    return Image.fromarray(a.astype(np.uint8))


def soften(img, dark=110, lo=6.0, span=24.0):
    """D87: grey fog / shadows left from the picture's grey background become see-through: colourless
    light pixels fade out (the colourful land, glowing mushrooms and dark parts stay solid)"""
    a = np.asarray(img).astype(float)
    rgb = a[..., :3]
    chroma = rgb.max(2) - rgb.min(2)
    val = rgb.max(2)
    soft = np.clip((chroma - lo) / span, 0.0, 1.0)
    soft = np.where(val < dark, 1.0, soft)                 # dark parts are solid
    soft = np.where(val > 235, 1.0, soft)                  # bright glows / stars stay
    out = a.copy()
    out[..., 3] = a[..., 3] * soft
    return Image.fromarray(out.astype(np.uint8))


GROUND_PPM = 150        # land strip pixels per metre (D88: sharper)
GROUND_H_M = 4.0        # the land picture is this tall in the game (main.gd GROUND_H_M)
END_PIC_M = 3.2         # the owner's end pieces show this many metres (deep soil is added below)
GRASS_M = 0.6           # grass thickness in the game (the end pieces have this)
GRASS_TOP_M = 0.38      # grass top below the picture top (the end pieces have this)


def _rows(a, cols):
    c = a[:, cols]
    op = (c[..., 3] > 200).mean(1)
    grass = ((c[..., 1] > c[..., 2] * 0.92) & (c[..., 1] > 80) & (c[..., 3] > 200)).mean(1)
    top = int(np.argmax(op > 0.9))
    solid = int(np.nonzero(op > 0.97)[0].max())
    gend = next(i for i in range(top, a.shape[0]) if grass[i] < 0.3)
    return top, gend, solid


DEEP = np.array([12.0, 12.0, 30.0])     # deep down the soil gets this dark (no flat slab)


def soil_col(col, rows_m, start=1.3):
    """soil colour at each depth (metres below the picture top): the strip's soil, darker deeper"""
    t = np.clip((rows_m - start) / 1.2, 0, 1)[:, None] ** 0.7
    return col[None, :] * (1 - t) + DEEP[None, :] * t


def ground(out, pics):
    """D87: the land. Both middle strips get the same grass thickness and grass line as the end pieces,
    their wavy bottoms become solid soil, and they are joined (soft blend) into ONE strip that repeats
    without a seam. The end pieces get solid soil under their inner part (a cliff, no sky below)."""
    soil = []
    mids = []
    # D88: the middle strip is made from the inner parts of the two end pictures: they have about
    # twice the detail of the owner's middle strips (sharper on screen)
    er = np.asarray(pics["ground_end_right"]).astype(float)
    el = np.asarray(pics["ground_end_left"]).astype(float)
    inner = {"ground_mid_a": er[:, :int(er.shape[1] * 0.62)], "ground_mid_b": el[:, int(el.shape[1] * 0.42):]}
    for n in ("ground_mid_a", "ground_mid_b"):
        a = inner[n]
        W = a.shape[1]
        top, gend, solid = _rows(a, slice(int(W * 0.05), int(W * 0.95)))
        a = a[:solid, int(W * 0.03):int(W * 0.97)]                  # no wavy bottom, no rounded ends
        k = GRASS_M * GROUND_PPM / (gend - top)
        im = Image.fromarray(a.astype(np.uint8)).resize((round(a.shape[1] * k), round(a.shape[0] * k)), Image.LANCZOS)
        b = np.asarray(im).astype(float)
        soil.append(b[round(GRASS_M * GROUND_PPM) + round(top * k) + 10:-6][..., :3].reshape(-1, 3).mean(0))
        mids.append((b, round(top * k)))
    col = np.mean(soil, 0)
    Hc = round(GROUND_H_M * GROUND_PPM)
    gt = round(GRASS_TOP_M * GROUND_PPM)
    pieces = []
    for b, t in mids:
        c = np.zeros((Hc, b.shape[1], 4))
        y0 = gt - t                                                   # grass top on the same line
        src = b[max(0, -y0):Hc - y0]
        dst0 = max(0, y0)
        h = src.shape[0]
        c[..., :3] = soil_col(col, np.arange(Hc) / GROUND_PPM, (dst0 + h - 45) / GROUND_PPM)[:, None, :]
        c[..., 3] = 255
        fade = np.ones(h)
        n_f = 45
        fade[-n_f:] = np.linspace(1, 0, n_f)                         # soft into the soil
        al = src[..., 3:] / 255.0 * fade[:, None, None]
        c[dst0:dst0 + h, :, :3] = src[..., :3] * al + c[dst0:dst0 + h, :, :3] * (1 - al)
        top_a = np.where(np.arange(Hc)[:, None] < dst0, 0, 255)       # above the picture: see-through
        c[..., 3] = np.maximum(top_a, 0)
        c[dst0:dst0 + h, :, 3] = np.where(np.arange(h)[:, None] < (h - n_f), src[..., 3], 255)
        pieces.append(c)
    # join a + b, blending each join over 80 px so it repeats without a seam
    ov = 80
    a_, b_ = pieces
    def blend(l, r):
        w = np.linspace(0, 1, ov)[None, :, None]
        return l[:, -ov:] * (1 - w) + r[:, :ov] * w
    mid = np.concatenate([a_[:, ov:-ov], blend(a_, b_), b_[:, ov:-ov], blend(b_, a_)], 1)
    Image.fromarray(np.clip(mid, 0, 255).astype(np.uint8)).save(os.path.join(out, "ground_mid_grass.png"))
    for old in ("ground_mid_a.png", "ground_mid_b.png", "ground_mid.png", "ground_end_right.png", "ground_end_left.png"):
        if os.path.exists(os.path.join(out, old)):
            os.remove(os.path.join(out, old))
    # end pieces: solid soil under the inner columns
    for n, inner in (("ground_end_right", slice(0, None)), ("ground_end_left", slice(0, None))):
        a0 = np.asarray(pics[n]).astype(float)
        W = a0.shape[1]
        cols = slice(0, W // 2) if n.endswith("right") else slice(W // 2, W)
        _, _, solid = _rows(a0, cols)
        mpr = END_PIC_M / a0.shape[0]                                  # metres per picture row
        Hh = round(GROUND_H_M / mpr)
        a = np.zeros((Hh, W, 4))
        a[:a0.shape[0]] = a0
        sc = soil_col(col, np.arange(Hh) * mpr, solid * mpr)
        for x in range(W):
            if a[solid, x, 3] > 200:
                ys = np.nonzero(a[:, x, 3] > 200)[0]
                y1 = ys.max()
                f = np.linspace(1, 0, 13)[:, None]
                a[y1 - 12:y1 + 1, x, :3] = a[y1 - 12:y1 + 1, x, :3] * f + sc[y1 - 12:y1 + 1] * (1 - f)
                a[y1 + 1:, x, :3] = sc[y1 + 1:]
                a[y1 - 12:, x, 3] = 255
        Image.fromarray(a.astype(np.uint8)).save(os.path.join(out, n + "_grass.png"))
    print("land soil colour", (col / 255).round(3))


def hills_and_islands(out, H):
    """D87: the hills layer and the floating islands, without the grey sky / fog of the picture.
    Hills: everything below the hill line (per column the top of the dark land that reaches the bottom).
    Islands: each dark island (not touching the picture's sides) with its glowing mushrooms."""
    from cutout import components
    src = np.asarray(unmark(Image.open(os.path.join(H, "hills_islands.webp"))).convert("RGB")).astype(float)
    h, w = src.shape[:2]
    val = src.max(2)
    chroma = val - src.min(2)
    dark = val < 128
    lab, sizes = components(dark)
    hill = np.zeros_like(dark)
    isl = []
    for k, n in sizes.items():
        ys, xs = np.nonzero(lab == k)
        if ys.max() >= h - 3:
            hill |= lab == k
        elif n > 600 and xs.min() > 2 and xs.max() < w - 3:
            isl.append((k, xs.min(), xs.max(), ys.min(), ys.max()))
    top = np.array([np.nonzero(hill[:, x])[0].min() if hill[:, x].any() else h for x in range(w)], float)
    # an island that touches a hill: carry the hill line straight under it
    jump = np.nonzero(np.abs(np.diff(top)) > 40)[0]
    for i in range(0, len(jump) - 1, 2):
        a, b = jump[i], jump[i + 1] + 1
        top[a:b + 1] = np.linspace(top[a], top[b], b - a + 1)
    rows = np.arange(h)[:, None]
    alpha = np.clip((rows - top[None, :] + 2) / 4.0, 0, 1)
    # the little grey star painted on a hill: paint it over with hill colour
    fill = np.asarray(Image.fromarray(src.astype(np.uint8)).filter(ImageFilter.MedianFilter(41))).astype(float)
    star = (val - fill.max(2) > 25) & (chroma < 42) & (rows > top[None, :] + 15)
    if star.any():
        grow = np.asarray(Image.fromarray((star * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))) > 0
        src = np.where(grow[..., None], fill, src)
    t0 = int(max(0, top.min() - 4))
    im = np.dstack([src, alpha * 255])[t0:]
    Image.fromarray(im.astype(np.uint8)).save(os.path.join(out, "bg_hills.png"))
    for f in os.listdir(out):
        if f.startswith("bg_island_"):
            os.remove(os.path.join(out, f))
    isl.sort(key=lambda t: -(t[2] - t[1]))
    for i, (k, x0, x1, y0, y1) in enumerate(isl):
        y0 = max(0, y0 - 45)                                        # room for the mushrooms on top
        box = (slice(y0, y1 + 3), slice(max(0, x0 - 4), x1 + 5))
        m = (lab[box] == k) | ((chroma[box] > 28) & (val[box] > 90))
        sub, n = components(m)
        keep = np.zeros_like(m)
        for kk in n:
            if ((sub == kk) & (lab[box] == k)).any():
                keep |= sub == kk
        al = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
        rgba = np.dstack([src[box], np.asarray(al)])
        Image.fromarray(rgba.astype(np.uint8)).save(os.path.join(out, f"bg_island_{i}.png"))
    print("hills", w, h - t0, "islands", len(isl))


LAND_TOP_M = 0.53       # every land picture: its top is this far above the running line (= main.gd GROUND_TOP_M)


def land_set(out, name, ppm, mids, end_r, end_l):
    """D89: one land style from the owner's pictures. Every piece is put on a 4 m tall canvas with the
    surface you run on (given per piece, in picture rows) at the same line; below the picture the
    land goes on as its own dark colour (no sky under the land). Returns that dark colour."""
    a = mids[0][0]                                              # the land's colour near its bottom
    deep = a[int(a.shape[0] * 0.86):int(a.shape[0] * 0.92), int(a.shape[1] * 0.1):int(a.shape[1] * 0.9)]
    dc = deep[deep[..., 3] > 200][:, :3].mean(0) * 0.75
    Hc = round(GROUND_H_M * ppm)

    def canvas(src, surf, fill_all):
        h, w = src.shape[:2]
        off = round(LAND_TOP_M * ppm) - surf
        c = np.zeros((Hc, w, 4))
        y0, sy = max(0, off), max(0, -off)
        hh = min(h - sy, Hc - y0)
        c[y0:y0 + hh] = src[sy:sy + hh]
        for x in range(w):
            col = c[:, x, 3] > 200
            if not col.any():
                continue
            yb = np.nonzero(col)[0].max()
            if fill_all or src[min(h - 1, int(h * 0.85)), x, 3] > 200:     # a cliff, not the broken end
                f = np.linspace(1, 0, 16)[:, None]
                c[yb - 15:yb + 1, x, :3] = c[yb - 15:yb + 1, x, :3] * f + dc * (1 - f)
                c[yb + 1:, x, :3] = dc
                c[yb - 15:, x, 3] = 255
        return c

    # D90: no lines: the cut edge columns are dropped, the pieces and the repeat are blended
    ov = 60
    parts = [canvas(p[:, 6:-6], sf, True) for p, sf in mids]
    mid = parts[0]
    for q in parts[1:]:
        wgt = np.linspace(0, 1, ov)[None, :, None]
        mid = np.concatenate([mid[:, :-ov], mid[:, -ov:] * (1 - wgt) + q[:, :ov] * wgt, q[:, ov:]], 1)
    wgt = np.linspace(0, 1, ov)[None, :, None]
    mid = np.concatenate([mid[:, -ov:] * (1 - wgt) + mid[:, :ov] * wgt, mid[:, ov:-ov]], 1)   # seamless repeat
    Image.fromarray(mid.astype(np.uint8)).save(os.path.join(out, f"ground_mid_{name}.png"))
    # the end pieces fade in on their inner side (the game draws the middle strip under it there)
    for key, (src, sf), keep in (("right", end_r, 0.3), ("left", end_l, 0.4)):
        c = canvas(src, sf, False)
        wd = c.shape[1]
        fpx = int(0.45 * ppm)
        al = np.ones(wd)
        if key == "right":
            e0 = int(wd * (1 - keep))
            al[:e0] = 0
            al[e0:e0 + fpx] = np.linspace(0, 1, fpx)
        else:
            e1 = int(wd * keep)
            al[e1:] = 0
            al[e1 - fpx:e1] = np.linspace(1, 0, fpx)
        c[..., 3] *= al[None, :]
        Image.fromarray(c.astype(np.uint8)).save(os.path.join(out, f"ground_end_{key}_{name}.png"))
    return [round(float(v) / 255, 3) for v in dc]


def lands(out, H):
    """D89: the land styles: frost 0-2 km, purple crystal 2-4 km, stone with tiles 4-7 km (main.gd picks)"""
    def cut(f, i=0):
        return np.asarray(objects(os.path.join(H, f), min_size=20000)[i][1]).astype(float)
    soil = {"grass": [0.047, 0.047, 0.118]}
    soil["frost"] = land_set(out, "frost", 150, [(cut("land_frost_mid.webp"), 40)],
                             (cut("land_frost_end_right.webp"), 25), (cut("land_frost_end_left.webp"), 25))
    soil["purple"] = land_set(out, "purple", 130, [(cut("land_purple_mid.webp"), 30)],
                              (cut("land_purple_ends.webp", 0), 30), (cut("land_purple_ends.webp", 1), 30))
    t0, t1 = cut("land_tile_ends.webp", 0), cut("land_tile_ends.webp", 1)
    soil["tile"] = land_set(out, "tile", 150, [(t0[:, :int(t0.shape[1] * 0.6)], 28), (t1[:, int(t1.shape[1] * 0.42):int(t1.shape[1] * 0.86)], 28)],
                            (t0, 28), (t1, 28))
    with open(os.path.join(out, "lands.json"), "w") as f:
        json.dump({"soil": soil}, f, indent=1)
    print("lands", soil)


def lava_skin(img):
    """D89: the stone wall as dark rock with glowing orange lines between the stones (owner's pick)"""
    a = np.asarray(img.convert("RGBA")).astype(float)
    rgb = a[..., :3]
    lum = rgb @ [0.3, 0.59, 0.11]
    solid = a[..., 3] > 200
    n = np.clip(lum / np.percentile(lum[solid], 95), 0, 1.2)
    p10 = np.percentile(n[solid], 10)
    glow = np.clip((p10 + 0.04 - n) / 0.12, 0, 1)[..., None]
    dark = np.clip(np.array([80.0, 72.0, 100.0])[None, None, :] * n[..., None] ** 1.1, 0, 255)
    out = np.clip(dark * (1 - glow) + np.array([255.0, 125.0, 40.0]) * glow, 0, 255)
    return Image.fromarray(np.dstack([out, a[..., 3]]).astype(np.uint8))


def hd(out):
    from PIL import ImageEnhance, ImageOps
    H = os.path.join(SRC, "hd")
    if not os.path.isdir(H):
        return
    one = lambda n, **k: objects(os.path.join(H, n), min_size=2000, **k)[0][1]
    for name in ("crumble_cracked", "hurdle_crystal", "hurdle_black", "hurdle_egg", "hurdle_thorn",
                 "power_magnet", "power_shield", "power_auto", "power_double", "brick_float", "brick_stone"):
        one(name + ".webp").save(os.path.join(out, name + ".png"))
    # coins: front, a quarter turn, more turned, edge, and the same mirrored back = a full spin.
    # The side views are brightened to the front coin's brightness (owner: "side angle is dim").
    front = one("coin_front.webp")
    def lum(im):
        a = np.asarray(im).astype(float); m = a[..., 3] > 200
        return (a[..., :3][m] @ [0.299, 0.587, 0.114]).mean()
    views = [front]
    for n in ("coin_quarter.webp", "coin_turned.webp", "coin_edge.webp"):
        im = one(n)
        k = lum(front) / max(lum(im), 1.0)
        rgb = ImageEnhance.Brightness(im.convert("RGB")).enhance(k)
        rgb = ImageEnhance.Color(rgb).enhance(1.15)
        im2 = rgb.convert("RGBA"); im2.putalpha(im.getchannel("A")); views.append(im2)
    spin = views + [ImageOps.mirror(views[2]), ImageOps.mirror(views[1])]
    for f in os.listdir(out):
        if f.startswith("coin_"):
            os.remove(os.path.join(out, f))
    for i, im in enumerate(spin):
        im.save(os.path.join(out, f"coin_{i}.png"))
    # ground: two middle strips, the end where land stops (right) and where it starts again (left)
    ground(out, {n: soften(one(n + ".webp")) for n in ("ground_mid_a", "ground_mid_b", "ground_end_right", "ground_end_left")})
    night_glow(one("sea.webp")).save(os.path.join(out, "sea.png"))
    # background: sky (as is), hills (grey removed) and the floating islands as separate pieces
    unmark(Image.open(os.path.join(H, "sky.webp")).convert("RGBA")).save(os.path.join(out, "bg_sky.png"))
    hills_and_islands(out, H)
    lands(out, H)
    # sky effects: meteor, gold shooting star, blue comet, sparkles (left to right in the picture)
    met = sorted(objects(os.path.join(H, "meteors.webp"), min_size=2000, light=150, chroma=14), key=lambda o: o[0][0])
    for name, o in zip(("fx_meteor", "fx_star", "fx_comet", "fx_sparkles"), met):
        soften(o[1], dark=60, lo=4.0, span=30.0).save(os.path.join(out, name + ".png"))


def ring_only(img, keep_dark=True):
    """keep the purple / blue glow and the black inside, drop the teal stone around it"""
    a = np.array(img).astype(int)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    purple = (r > g + 12) & (b > g + 12)
    glow = (b > g + 25) & (b > 150)
    dark = (a[..., :3].max(2) < 55) if keep_dark else np.zeros_like(r, bool)
    m = (purple | glow | dark) & (al > 100)
    lab, sizes = components(m)
    if not sizes:
        return img
    k = max(sizes, key=sizes.get)
    m = fill_holes(lab == k)
    alpha = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    out = img.copy(); out.putalpha(alpha)
    ys, xs = np.nonzero(m)
    return out.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def diamond_glass(w=160, h=2000, seed=7):
    """D100 owner's pick: glass walls as cut diamond (facets), sharp and detailed. Drawn 3x bigger
    and shrunk: crisp facet lines. Mostly see-through, bright edges, a few sparkles, a light rim."""
    k = 3
    W, Hh = w * k, h * k
    rng = np.random.default_rng(seed)
    n = 90
    pts = np.c_[rng.uniform(-0.1 * W, 1.1 * W, n), np.linspace(0, Hh, n) + rng.uniform(-Hh / n, Hh / n, n)]
    yy, xx = np.mgrid[0:Hh:1, 0:W:1].astype(np.float32)
    best = np.full((Hh, W), 1e9, np.float32)
    second = np.full((Hh, W), 1e9, np.float32)
    idx = np.zeros((Hh, W), np.int32)
    for i, (px, py) in enumerate(pts):
        if abs(py - Hh / 2) > Hh:
            continue
        d = np.hypot(xx - px, (yy - py))
        m = d < best
        second = np.where(m, best, np.minimum(second, d))
        idx = np.where(m, i, idx)
        best = np.where(m, d, best)
    shade = rng.uniform(0.45, 1.0, n)[idx]
    tilt = rng.uniform(-1, 1, n)[idx]
    # each facet: icy white-blue, brighter or darker by its angle, a soft gradient inside it
    base = np.array([205, 232, 255], np.float32)
    grad = (1.0 + 0.18 * tilt * ((xx / W) - 0.5) * 2)[..., None]
    rgb = base * (0.55 + 0.5 * shade[..., None]) * grad
    alpha = 70 + 95 * shade
    edge = np.clip(1.0 - (second - best) / (2.2 * k), 0, 1)
    rgb = rgb * (1 - edge[..., None]) + 255 * edge[..., None]
    alpha = np.maximum(alpha, 235 * edge)
    # rainbow fire on a few facets
    fire = (rng.random(n) > 0.85)[idx] * np.clip(np.sin(yy / (40 * k) + xx / (25 * k)), 0, 1) * 0.35
    rainbow = np.stack([0.5 + 0.5 * np.sin(yy / (60 * k) + o) for o in (0, 2.1, 4.2)], -1) * 255
    rgb = rgb * (1 - fire[..., None]) + rainbow * fire[..., None]
    # sparkles
    for _ in range(int(h / 60)):
        cx, cy, r = rng.uniform(0.15, 0.85) * W, rng.uniform(0, Hh), rng.uniform(5, 10) * k
        star = (np.abs(xx - cx) < 0.9 * k) & (np.abs(yy - cy) < r) | (np.abs(yy - cy) < 0.9 * k) & (np.abs(xx - cx) < r)
        rgb[star] = 255
        alpha[star] = 255
    # rim on both sides
    rim = np.clip(1 - np.minimum(xx, W - 1 - xx) / (5 * k), 0, 1)
    rgb = rgb * (1 - rim[..., None] * 0.7) + 255 * rim[..., None] * 0.7
    alpha = np.maximum(alpha, 220 * rim)
    im = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)]).astype(np.uint8))
    im = im.resize((w, h), Image.LANCZOS)
    c = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.0, percent=80, threshold=1)).convert("RGBA")
    c.putalpha(im.getchannel("A"))
    return c


def main():
    os.makedirs(OUT, exist_ok=True)
    col = objects(os.path.join(SRC, "wall_stone_column.webp"))[0][1]
    lava_skin(col).save(os.path.join(OUT, "wall_stone.png"))     # D89: dark + lava look
    ws = objects(os.path.join(SRC, "walls_sheet.webp"))
    ws[3][1].save(os.path.join(OUT, "wall_drop.png"))
    diamond_glass().save(os.path.join(OUT, "wall_glass.png"))     # D100: owner's pick (diamond facets)
    # wood and lava are tiled: keep only their clean middle (no roots / ragged edges)
    wood = ws[0][1]
    wood.crop((int(wood.width * 0.06), int(wood.height * 0.25), int(wood.width * 0.94), int(wood.height * 0.78))).save(os.path.join(OUT, "wall_wood.png"))
    lava = ws[1][1]
    lava.crop((int(lava.width * 0.14), int(lava.height * 0.12), int(lava.width * 0.86), int(lava.height * 0.88))).save(os.path.join(OUT, "wall_lava.png"))
    hs = objects(os.path.join(SRC, "holes_sheet.webp"))
    ring_only(hs[6][1]).save(os.path.join(OUT, "hole_ring.png"))        # frame 15: open
    ring_only(hs[4][1], keep_dark=False).save(os.path.join(OUT, "hole_swirl.png"))   # frame 13: the swirl
    ring_only(hs[1][1]).save(os.path.join(OUT, "hole_tunnel.png"))     # frame 10: tunnel middle
    # D81: items (owner's sheets; object numbers from cut_objects order, checked by eye)
    def obj(sheet, i, min_size=1500):
        return objects(os.path.join(SRC, sheet), min_size=min_size)[i][1]
    coins = objects(os.path.join(SRC, "coins_sheet.webp"), min_size=1500)
    for i in range(8):                                      # the 9th (a big ring) is not a coin
        coins[i][1].save(os.path.join(OUT, f"coin_{i}.png"))
    a = objects(os.path.join(SRC, "items_sheet_a.webp"), min_size=1500)
    b = objects(os.path.join(SRC, "items_sheet_b.webp"), min_size=1500)
    c = objects(os.path.join(SRC, "items_sheet_c.webp"), min_size=1500)
    for name, im in (("hurdle_thorn", a[0][1]), ("hurdle_egg", a[2][1]), ("hurdle_log", b[1][1]),
                     ("hurdle_crystal", c[10][1]), ("hurdle_jelly", c[11][1]), ("hurdle_black", c[12][1]),
                     ("power_magnet", a[9][1]), ("power_double", a[8][1]),
                     ("power_shield", c[1][1]), ("power_auto", c[2][1])):
        im.save(os.path.join(OUT, name + ".png"))
    sp = objects(os.path.join(SRC, "spring_sheet.png"), min_size=1500)
    sp[0][1].save(os.path.join(OUT, "spring_up.png"))
    sp[1][1].save(os.path.join(OUT, "spring_down.png"))
    pl = objects(os.path.join(SRC, "platforms_sheet.webp"), min_size=1500)
    pl[2][1].save(os.path.join(OUT, "brick_float.png"))     # long floating platform
    pl[1][1].save(os.path.join(OUT, "brick_stone.png"))     # stepping stone (short bricks)
    pl[0][1].save(os.path.join(OUT, "brick_sea.png"))
    br = objects(os.path.join(SRC, "bridges_sheet.webp"), min_size=1500)
    br[0][1].save(os.path.join(OUT, "brick_bridge.png"))    # stone bridge with grass
    br[3][1].save(os.path.join(OUT, "crumble_cracked.png"))
    br[2][1].save(os.path.join(OUT, "crumble_breaking.png"))

    # D87: the owner's HD pictures replace the small ones (art_source/hd/)
    hd(OUT)

    # D83: shrink every picture that is drawn at a fixed size to ~2x its size on a 720p screen
    # (120 px per metre) with a good filter: much sharper than the game shrinking it 5-10x on the fly.
    # Pictures that are stretched (platforms, crumbles, glass) keep their full size.
    for f in sorted(os.listdir(OUT)):
        if not f.endswith(".png"):
            continue
        n = f[:-4]
        h_m = DRAWN_H_M.get(n)
        if h_m is None:
            for k, hv in DRAWN_H_M.items():
                if k.endswith("*") and n.startswith(k[:-1]):
                    h_m = hv
        if h_m is None:
            continue
        im = Image.open(os.path.join(OUT, f))
        th = max(8, round(h_m * PX_PER_M))
        if im.height > th:
            im = im.resize((max(1, round(im.width * th / im.height)), th), Image.LANCZOS)
        sharpen(im).save(os.path.join(OUT, f))

    # D90: the owner's clarity picks
    for f in sorted(os.listdir(OUT)):
        if f.endswith(".png") and clarity_mode(f[:-4]):
            p = os.path.join(OUT, f)
            clarity(Image.open(p).convert("RGBA"), clarity_mode(f[:-4])).save(p)
    with open(os.path.join(OUT, "lands.json")) as fh:
        lj = json.load(fh)
    sea = np.asarray(Image.open(os.path.join(OUT, "sea.png")).convert("RGBA")).astype(float)
    lj["sea_deep"] = [round(float(v) / 255, 3) for v in sea[-4:, :, :3].reshape(-1, 3).mean(0)]
    with open(os.path.join(OUT, "lands.json"), "w") as fh:
        json.dump(lj, fh, indent=1)

    for f in sorted(os.listdir(OUT)):
        if f.endswith(".png"):
            im = Image.open(os.path.join(OUT, f)); print(f, im.size)


if __name__ == "__main__":
    main()
