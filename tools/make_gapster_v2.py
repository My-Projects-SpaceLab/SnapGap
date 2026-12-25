"""D160: Gapster's new HD frames from the owner's single pictures (white background, one pose each).

Source pictures: archive/cleanup_d181/art_source/gapster_hd_v2/orig/ (kept as they came; full size for later 2K/4K use).
Out: game/art/gappi/gapster/ (+ every skin folder gapster_<skin>/), sprites.json at ART_PPM 256.
The old set is kept in archive/cleanup_d181/art_source/gapster_v1_backup/ (copied before the first build).
Poses with no new picture (stuck, hit, splash, dizzy, crush, falling) keep their old pictures,
scaled to the new pixels per metre.

Scale: the distance between the two eyes (the same in every pose, also side and flying views):
EYE_M metres in the game. The belly centre is the anchor (like before), or the feet when no belly shows.

Use:  python3 tools/make_gapster_v2.py
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from make_sprites import belly  # noqa: E402
import paint_form_skin  # noqa: E402
import skin_match  # noqa: E402
from make_form_sprites import SKINS  # noqa: E402

ROOT = os.path.join(HERE, "..")
SRC = os.path.join(ROOT, "archive", "cleanup_d181", "art_source", "gapster_hd_v2", "orig")
RAW = os.path.join(ROOT, "archive", "cleanup_d181", "art_source", "gapster_hd_v2", "raw")       # cut, scaled, before colour work
OUT = os.path.join(ROOT, "game", "art", "gappi", "gapster")
BACKUP = os.path.join(ROOT, "archive", "cleanup_d181", "art_source", "gapster_v1_backup")
FORMS = os.path.join(ROOT, "game", "art", "forms")
ART_PPM = 256.0            # D160: 2x the old set: sharp on 2K / 4K (smaller screens use the Lanczos mipmaps)
EYE_M = 0.187              # eye centre to eye centre in metres (old Gapster ran 1.12 m tall)

# frame name -> source picture (owner's pictures, D160)
NEW = {
    "run_1": "p47", "run_2": "p48", "run_3": "p58", "run_4": "p50",
    "run_5": "p47", "run_6": "p49", "run_7": "p48", "run_8": "p50",
    "jump_1": "p54",        # landing, crouched
    "jump_2": "p51",        # take-off
    "jump_3": "p55",        # rising / normal jump top
    "jump_top": "p52",      # long jump / spring: flying stretched
    "jump_5": "p53",        # coming down
    "victory_1": "p57", "victory_2": "p56", "victory_3": "p56", "victory_4": "p57",
    "blow": "blow",
}
EYE_FALLBACK = {"blow": 150.0}       # closed eyes: measured by hand on the picture


def cut_white(path):
    """white background -> transparent: everything near-white joined to the border goes; a soft 1 px edge;
    small loose bits (the generator's star mark) are dropped"""
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(float)
    mn = rgb.min(-1)
    ch = rgb.max(-1) - mn
    whiteish = (mn > 226) & (ch < 26)
    lab, n = ndimage.label(whiteish)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(border))
    fg = ~bg
    lab2, n2 = ndimage.label(fg)
    if n2:
        sz = ndimage.sum(fg, lab2, range(1, n2 + 1))
        fg = np.isin(lab2, [i + 1 for i in range(n2) if sz[i] > 0.02 * sz.max()])
    fg = ndimage.binary_fill_holes(fg)
    # soft edge: the outer ring fades by how white it is
    edge = fg & ~ndimage.binary_erosion(fg, iterations=2)
    alpha = fg.astype(float)
    wness = np.clip((mn - 180) / 70.0, 0, 1) * np.clip(1 - ch / 60.0, 0, 1)
    alpha = np.where(edge, np.clip(1.0 - wness, 0.0, 1.0), alpha)
    alpha = ndimage.gaussian_filter(alpha, 0.5) * fg
    a = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    im = Image.fromarray(a, "RGBA")
    ys, xs = np.nonzero(alpha > 0.02)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def eye_dist(im):
    hsv = np.asarray(im.convert("RGB").convert("HSV")).astype(float)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    e = (v < 0.35) & (h > 230) & (h < 300) & (s > 0.3)
    e = ndimage.binary_opening(e, iterations=2)
    lab, k = ndimage.label(e)
    if k < 2:
        return None
    sz = ndimage.sum(e, lab, range(1, k + 1))
    idx = np.argsort(-sz)[:2]
    if sz[idx[1]] < 200:
        return None
    c = [ndimage.center_of_mass(e, lab, i + 1) for i in idx]
    return abs(c[0][1] - c[1][1])


def defringe(im):
    a = np.array(im).astype(float)
    solid = a[..., 3] > 230
    inner = ndimage.binary_erosion(solid, iterations=2)
    if not inner.any():
        return im
    _, (iy, ix) = ndimage.distance_transform_edt(~inner, return_indices=True)
    near = a[iy, ix, :3]
    ring = (a[..., 3] > 0) & ~inner & (a[..., :3].max(-1) > near.max(-1) + 8)
    a[..., :3] = np.where(ring[..., None], near, a[..., :3])
    return Image.fromarray(a.astype(np.uint8))


def finish(im):
    """owner: sharp, clean, bright, never dim"""
    im = defringe(im)
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.05)
    out = rgb.convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


def main():
    if not os.path.isdir(BACKUP):
        os.makedirs(BACKUP)
        for d in sorted(os.listdir(os.path.dirname(OUT))):
            if d == "gapster" or d.startswith("gapster_"):
                shutil.copytree(os.path.join(os.path.dirname(OUT), d), os.path.join(BACKUP, d),
                                ignore=shutil.ignore_patterns("*.import"))
        print("old set kept in", BACKUP)
    old_meta = json.load(open(os.path.join(BACKUP, "gapster", "sprites.json")))
    os.makedirs(RAW, exist_ok=True)
    meta = {"art_ppm": ART_PPM, "sprites": {}}
    home_fur = paint_form_skin.fur_values(os.path.join(FORMS, "gapster_stand.png"))
    target_eye = EYE_M * ART_PPM
    made = {}
    for name, src in NEW.items():
        if src not in made:
            im = cut_white(os.path.join(SRC, src + ".png"))
            ed = eye_dist(im) or EYE_FALLBACK.get(src)
            k = target_eye / ed
            im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
            im = finish(im)
            im.save(os.path.join(RAW, src + ".png"))
            made[src] = im
            print(f"{src:6} eyes {ed:6.1f}px  -> {im.width}x{im.height}")
        im = made[src]
        b = belly(im)
        if b and name != "blow" or (b and name == "blow" and b[0] < im.width * 0.5):
            anchor = {"x": round(b[0], 1), "y": round(b[1], 1), "on": "belly"}
        else:
            anchor = {"x": round(im.width * 0.3, 1), "y": float(im.height), "on": "feet"}
        meta["sprites"][name] = {"w": im.width, "h": im.height, "anchor": anchor}
        # the same colour depth, light and shadow as the home picture (D138 rule)
        dst = os.path.join(OUT, name + ".png")
        im.save(dst)
        paint_form_skin.paint(dst, dst, 0.5, 1, 1, 0, None, False, home_fur)
    # poses with no new picture: the old ones, scaled to the new pixels per metre
    up = ART_PPM / float(old_meta["art_ppm"])
    for name, m in old_meta["sprites"].items():
        if name in meta["sprites"]:
            continue
        for d in ["gapster"] + ["gapster_" + s[0] for s in SKINS]:
            src = os.path.join(BACKUP, d, name + ".png")
            if os.path.exists(src):
                o = Image.open(src).convert("RGBA")
                o.resize((round(o.width * up), round(o.height * up)), Image.LANCZOS).save(os.path.join(os.path.dirname(OUT), d, name + ".png"))
        meta["sprites"][name] = {"w": round(m["w"] * up), "h": round(m["h"] * up),
                                 "anchor": {"x": round(m["anchor"]["x"] * up, 1), "y": round(m["anchor"]["y"] * up, 1), "on": m["anchor"]["on"]}}
    rb = [(meta["sprites"]["run_%d" % i]["h"] - meta["sprites"]["run_%d" % i]["anchor"]["y"]) / ART_PPM for i in range(1, 9)]
    meta["belly_y_m"] = round(float(np.median(rb)), 3)
    json.dump(meta, open(os.path.join(OUT, "sprites.json"), "w"), indent=1)
    print("belly height above feet (m):", meta["belly_y_m"], " old:", old_meta.get("belly_y_m"))
    # every skin, painted from the new frames
    for sk, hue, s_k, v_k, s_add, ears in SKINS:
        d = OUT + "_" + sk
        os.makedirs(d, exist_ok=True)
        for name, src in NEW.items():
            raw = os.path.join(RAW, src + ".png")
            dst = os.path.join(d, name + ".png")
            # the frame keeps its own size: paint the scaled picture
            paint_form_skin.paint(raw, dst, hue, s_k, v_k, s_add, None, ears)
            skin_match.match(dst, raw, os.path.join(FORMS, "gapster_stand_%s.png" % sk),
                             os.path.join(FORMS, "gapster_stand.png"), dst)
        print("skin", sk, "done")


if __name__ == "__main__":
    main()
