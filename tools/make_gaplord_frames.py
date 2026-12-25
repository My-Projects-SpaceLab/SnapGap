"""D161: Gaplord's own in-game frames, cut from the owner's sheets (art_source/gaplord_hd/orig/, kept as they came).

Out: game/art/gappi/gaplord/ + sprites.json (ART_PPM 256). One look only (no Gaplord skins yet).
Scale: eye centre to eye centre = EYE_M metres (the same as Gapster), so both are the same size in the run.
One scale per sheet (SHEET_EYE).
Anchor: the belly galaxy centre (the biggest blue part BELOW the head, so the galaxy ears are skipped),
or the feet for the blow (like Gapster).

Use:  python3 tools/make_gaplord_frames.py
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from make_gapster_v2 import finish  # noqa: E402

ROOT = os.path.join(HERE, "..")
SRC = os.path.join(ROOT, "art_source", "gaplord_hd", "orig")
RAW = os.path.join(ROOT, "art_source", "gaplord_hd", "raw")
OUT = os.path.join(ROOT, "archive", "cleanup_d181", "art_source", "gaplord_256")   # D161: the game uses the 4K set made from these (tools/hd_upscale.py)
ART_PPM = 256.0
EYE_M = 0.187

# pose name -> (sheet, box x0, y0, x1, y1 in sheet pixels, options)
POSES = {
    "run_a": ("sheet_run8", (51, 27, 359, 359), {}),
    "run_b": ("sheet_run8", (384, 61, 681, 362), {}),
    "run_c": ("sheet_run8", (684, 27, 985, 340), {}),
    "run_d": ("sheet_run8", (995, 25, 1298, 344), {}),
    "run_e": ("sheet_run8", (52, 372, 360, 711), {}),
    "run_f": ("sheet_run8", (380, 414, 674, 713), {}),
    "run_g": ("sheet_run8", (688, 417, 986, 709), {}),
    "run_h": ("sheet_run8", (1004, 368, 1307, 686), {}),
    "takeoff": ("sheet_new6", (70, 35, 365, 368), {}),
    "landing": ("sheet_new6", (511, 66, 828, 366), {}),
    "hit": ("sheet_new6", (940, 46, 1192, 353), {"no_yellow": True, "no_grey": True}),
    "flyout": ("sheet_new6", (74, 430, 384, 742), {}),
    "flat": ("sheet_new6", (465, 530, 863, 726), {"keep_small": 0.002}),
    "headhold": ("sheet_new6", (954, 442, 1257, 721), {"keep_small": 0.002, "clear_pockets": True}),
    "blow": ("sheet_poses8", (347, 56, 687, 365), {}),
    "stuck": ("sheet_poses8", (112, 412, 237, 728), {}),     # just inside the two side walls
    "armsup": ("sheet_poses8", (349, 397, 675, 712), {}),
    "splash": ("sheet_poses8", (692, 426, 1002, 744), {}),
    "dizzy": ("sheet_poses8", (1027, 424, 1306, 727), {"keep_small": 0.002}),
    "leap": ("big_leap_happy", (40, 80, 710, 640), {}),
    "happy": ("big_leap_happy", (730, 40, 1300, 705), {"no_white_star": True}),
}

# eye centre to eye centre in each sheet, measured by hand on the side-view run / front poses
# (the galaxy ears fool the automatic eye finder). The three small sheets are drawn at one size.
SHEET_EYE = {"sheet_run8": 45.0, "sheet_new6": 45.0, "sheet_poses8": 45.0, "big_leap_happy": 95.0}

# poses pinned by the feet (on the ground, or the belly is hidden / an ear would fool the belly finder)
FEET = {"blow", "landing", "hit", "armsup", "dizzy", "headhold", "flat"}

# game frame -> pose
FRAMES = {
    "run_1": "run_a", "run_2": "run_b", "run_3": "run_c", "run_4": "run_d",
    "run_5": "run_e", "run_6": "run_f", "run_7": "run_g", "run_8": "run_h",
    "jump_1": "landing", "jump_2": "takeoff", "jump_3": "leap", "jump_top": "leap", "jump_5": "leap",
    "falling": "flyout", "blow": "blow",
    "stuck": "stuck", "crush_1": "stuck",
    "hit": "hit", "headhit": "hit", "bodyhit": "armsup",
    "splash": "splash",
    "dazed": "dizzy", "dazed_head": "headhold", "dazed_flat": "flat", "crush_2": "dizzy", "crush_3": "flat",
    "victory_1": "happy", "victory_2": "happy", "victory_3": "happy", "victory_4": "happy",
}


def cut(img, keep_small=0.02, no_yellow=False, no_grey=False, clear_pockets=False):
    """near-white (or clear) background joined to the border -> transparent; soft 1 px edge"""
    a = np.asarray(img.convert("RGBA")).astype(float)
    rgb, al = a[..., :3], a[..., 3]
    mn = rgb.min(-1)
    ch = rgb.max(-1) - mn
    bgish = ((mn > 226) & (ch < 26)) | (al < 20)
    if no_yellow:   # the hit burst / star: yellow-orange, and the brick wall (red-brown)
        hsv = np.asarray(img.convert("RGB").convert("HSV")).astype(float)
        h, s = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255
        bgish |= ((h > 15) & (h < 70) & (s > 0.35)) | ((h < 30) & (s > 0.4))
    if no_grey:     # the side walls / the ground shadow: grey, no colour (his fur is teal, the crown purple)
        bgish |= (mn > 120) & (ch < 22)
    lab, n = ndimage.label(bgish)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    fg = ~np.isin(lab, list(border))
    if clear_pockets:   # white spaces shut in by the doodle lines (not on the body)
        sz0 = ndimage.sum(bgish, lab, range(1, n + 1))
        top = np.zeros_like(bgish)
        top[: int(bgish.shape[0] * 0.3)] = True
        for i in range(1, n + 1):
            if i not in border and sz0[i - 1] >= 120 and (top & (lab == i)).any():
                fg &= lab != i
    lab2, n2 = ndimage.label(fg)
    if n2:
        sz = ndimage.sum(fg, lab2, range(1, n2 + 1))
        fg = np.isin(lab2, [i + 1 for i in range(n2) if sz[i] > keep_small * sz.max()])
    holes = ndimage.binary_fill_holes(fg) & ~fg
    hl, hn = ndimage.label(holes)
    for i in range(1, hn + 1):        # a big white space shut in by a doodle line stays clear
        hm = hl == i
        if hm.sum() < 150 or bgish[hm].mean() < 0.8 or not clear_pockets:
            fg |= hm
    edge = fg & ~ndimage.binary_erosion(fg, iterations=2)
    alpha = np.minimum(fg.astype(float), al / 255.0)
    wness = np.clip((mn - 180) / 70.0, 0, 1) * np.clip(1 - ch / 60.0, 0, 1)
    alpha = np.where(edge, np.minimum(alpha, 1.0 - wness), alpha)
    alpha = ndimage.gaussian_filter(alpha, 0.5) * fg
    im = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA")
    ys, xs = np.nonzero(alpha > 0.02)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def belly_lord(im):
    """the belly galaxy centre: the biggest saturated blue part in the lower 70% and middle of the picture"""
    a = np.asarray(im)
    hsv = np.asarray(im.convert("RGB").convert("HSV")).astype(float)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    m = (h > 200) & (h < 270) & (s > 0.45) & (v > 0.25) & (a[..., 3] > 200)
    hh, ww = m.shape
    m[: int(hh * 0.3)] = False
    m = ndimage.binary_opening(m, iterations=2)
    lab, k = ndimage.label(m)
    if not k:
        return None
    sz = ndimage.sum(m, lab, range(1, k + 1))
    best = None
    for i in np.argsort(-sz)[:4]:
        cy, cx = ndimage.center_of_mass(m, lab, i + 1)
        ys, xs = np.nonzero(lab == i + 1)
        # an ear is long and thin; the belly is round
        round_ = (np.ptp(xs) + 1) / max(1, np.ptp(ys) + 1)
        if 0.45 < round_ < 2.6 and sz[i] > 150:
            best = (cx, cy)
            break
    return best


def main():
    os.makedirs(RAW, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    sheets = {}
    cuts = {}
    eyes = {}
    for name, (sheet, box, opt) in POSES.items():
        if sheet not in sheets:
            sheets[sheet] = Image.open(os.path.join(SRC, sheet + ".webp")).convert("RGBA")
        im = cut(sheets[sheet].crop(box), opt.get("keep_small", 0.02), opt.get("no_yellow", False), opt.get("no_grey", False), opt.get("clear_pockets", False))
        if opt.get("no_white_star"):
            im = cut(im, 0.05)
        cuts[name] = im
        eyes[name] = 0
    sheet_eye = SHEET_EYE
    print("sheet eye px:", sheet_eye)
    target = EYE_M * ART_PPM
    made = {}
    for name, (sheet, box, opt) in POSES.items():
        ed = sheet_eye[sheet]       # one scale per sheet: the poses on a sheet are drawn at one size
        k = target / ed
        im = cuts[name]
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        im = finish(im)
        im.save(os.path.join(RAW, name + ".png"))
        made[name] = im
        print(f"{name:9} scale {k:.2f} -> {im.width}x{im.height}")
    meta = {"art_ppm": ART_PPM, "sprites": {}}
    for fr, pose in FRAMES.items():
        im = made[pose]
        b = None if pose in FEET else belly_lord(im)
        if b:
            anchor = {"x": round(float(b[0]), 1), "y": round(float(b[1]), 1), "on": "belly"}
        else:
            al = np.asarray(im)[..., 3] > 128
            rows = np.nonzero(al.any(1))[0]
            low = al[rows[-1] - max(3, int(im.height * 0.06)): rows[-1] + 1]
            fx = float(np.nonzero(low.any(0))[0].mean())      # the middle of what touches the ground
            anchor = {"x": round(fx, 1), "y": float(rows[-1] + 1), "on": "feet"}
        meta["sprites"][fr] = {"w": im.width, "h": im.height, "anchor": anchor}
        im.save(os.path.join(OUT, fr + ".png"))
    rb = [(meta["sprites"]["run_%d" % i]["h"] - meta["sprites"]["run_%d" % i]["anchor"]["y"]) / ART_PPM for i in range(1, 9)]
    meta["belly_y_m"] = round(float(np.median(rb)), 3)
    json.dump(meta, open(os.path.join(OUT, "sprites.json"), "w"), indent=1)
    print("belly height above feet (m):", meta["belly_y_m"])
    for fr, m in meta["sprites"].items():
        print(fr, m)


if __name__ == "__main__":
    main()
