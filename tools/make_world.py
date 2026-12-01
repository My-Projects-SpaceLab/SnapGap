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
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cut_objects import objects  # noqa: E402
from cutout import components, fill_holes  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source")
OUT = os.path.join(HERE, "..", "game", "art", "world")


PX_PER_M = 200.0     # D87: HD pictures keep more detail (big screens, close zoom)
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
    src = np.asarray(Image.open(os.path.join(H, "hills_islands.webp")).convert("RGB")).astype(float)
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

    mid = np.concatenate([canvas(p, sf, True) for p, sf in mids], 1)
    Image.fromarray(mid.astype(np.uint8)).save(os.path.join(out, f"ground_mid_{name}.png"))
    Image.fromarray(canvas(end_r[0], end_r[1], False).astype(np.uint8)).save(os.path.join(out, f"ground_end_right_{name}.png"))
    Image.fromarray(canvas(end_l[0], end_l[1], False).astype(np.uint8)).save(os.path.join(out, f"ground_end_left_{name}.png"))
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
    one("sea.webp").save(os.path.join(out, "sea.png"))
    # background: sky (as is), hills (grey removed) and the floating islands as separate pieces
    Image.open(os.path.join(H, "sky.webp")).convert("RGBA").save(os.path.join(out, "bg_sky.png"))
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


def main():
    os.makedirs(OUT, exist_ok=True)
    col = objects(os.path.join(SRC, "wall_stone_column.webp"))[0][1]
    lava_skin(col).save(os.path.join(OUT, "wall_stone.png"))     # D89: dark + lava look
    ws = objects(os.path.join(SRC, "walls_sheet.webp"))
    for name, i in (("wall_glass", 2), ("wall_drop", 3)):
        ws[i][1].save(os.path.join(OUT, name + ".png"))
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

    for f in sorted(os.listdir(OUT)):
        if f.endswith(".png"):
            im = Image.open(os.path.join(OUT, f)); print(f, im.size)


if __name__ == "__main__":
    main()
