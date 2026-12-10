"""Build Gapster's in-game frames from the owner's sheets (D135) into game/art/gappi/gapster/.

Same rules as tools/make_sprites.py (Gappi): every frame cut out of its sheet, one scale for all
(the galaxy belly has the same size everywhere), the belly centre is the anchor, sprites.json written.
Frames are stored at ART_PPM pixels per metre (2x Gappi's, so they stay sharp on big screens).
Then every skin is painted with tools/paint_form_skin.py (folders gapster_<skin>/).

Use:  python3 tools/make_form_sprites.py RUN_SHEET.png POSES_SHEET.png LEAP.png
  RUN_SHEET: 8 run frames (2 rows of 4)
  POSES_SHEET: row 1 walk (8), row 2 leap / ready / blow / blow, row 3 idle (5), row 4 stuck / oops / splash / dizzy
  LEAP: one big leap picture
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cutout import components, cut  # noqa: E402
from make_sprites import belly  # noqa: E402
import paint_form_skin  # noqa: E402
import skin_match  # noqa: E402

OUT = os.path.join(HERE, "..", "game", "art", "gappi", "gapster")
RAW = os.path.join(HERE, "..", "art_source", "gapster_raw")       # not in the game: source for the skins
RUN_H_M = 1.12          # Gapster runs a little taller than Gappi (1.05 m): he has evolved
ART_PPM = 128.0         # D137: same as Gappi: less shrinking in the game = sharper (was 256)
SKINS = [("coral", 0.036, 1.0, 1.17, 0.02, False), ("lime", 0.238, 0.95, 1.13, 0.02, False),
         ("berry", 0.93, 1.05, 1.12, 0.05, False), ("plum", 0.80, 1.0, 1.0, 0.05, False),
         ("snow", 0.62, 0.12, 1.28, 0.0, True), ("shadow", 0.70, 0.35, 0.62, 0.05, True)]


def frames(path, min_size=3000, row_h=150):
    out, keep = cut(path)
    lab, sizes = components(keep)
    res = []
    a0 = np.array(out)
    for k, s in sizes.items():
        if s < min_size:
            continue
        ys, xs = np.nonzero(lab == k)
        a = a0.copy()
        a[..., 3] = np.where(lab == k, a[..., 3], 0)
        res.append((ys.min(), xs.min(), Image.fromarray(a).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))))
    res.sort(key=lambda t: (t[0] // row_h, t[1]))
    return [r[2] for r in res]


def defringe(im):
    """the light paper edge (outer 3 px) takes the colour just inside it"""
    from scipy import ndimage
    a = np.array(im).astype(float)
    solid = a[..., 3] > 230
    inner = ndimage.binary_erosion(solid, iterations=3)
    if not inner.any():
        return im
    _, (iy, ix) = ndimage.distance_transform_edt(~inner, return_indices=True)
    near = a[iy, ix, :3]
    ring = (a[..., 3] > 0) & ~inner & (a[..., :3].max(-1) > near.max(-1) + 10)
    a[..., :3] = np.where(ring[..., None], near, a[..., :3])
    return Image.fromarray(a.astype(np.uint8))


def finish(im):
    # owner (D135): sharp and clean, not dull and not too bright
    im = defringe(im)
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.6, percent=110, threshold=2))
    rgb = ImageEnhance.Contrast(rgb).enhance(1.06)
    out = rgb.convert("RGBA")
    out.putalpha(im.getchannel("A"))
    return out


def main():
    run_sheet, poses_sheet, leap_pic = sys.argv[1:4]
    os.makedirs(OUT, exist_ok=True)
    run = frames(run_sheet, 20000, 300)
    poses = frames(poses_sheet, 6000, 150)
    leap = frames(leap_pic, 50000, 700)
    print("run", len(run), "poses", len(poses), "leap", len(leap))
    walk, row2, idle, trouble = poses[0:8], poses[8:12], poses[12:17], poses[17:21]
    named = []          # (name, image, sheet frames used for the scale)
    named += [("run_%d" % (i + 1), f, run) for i, f in enumerate(run)]
    # owner (D136): the big, sharp leap for the whole jump; dizzy = the game-over card picture; the win
    # pose = the home picture (both already clean in every skin: art/forms/gapster_*_<skin>.png)
    FORMS = os.path.join(HERE, "..", "game", "art", "forms")
    HOME_FUR = paint_form_skin.fur_values(os.path.join(FORMS, "gapster_stand.png"))
    dizzy = Image.open(os.path.join(FORMS, "gapster_dizzy.png")).convert("RGBA")
    stand = Image.open(os.path.join(FORMS, "gapster_stand.png")).convert("RGBA")
    card = {"dazed": "gapster_dizzy", "dazed_head": "gapster_dizzy", "dazed_flat": "gapster_dizzy",
            "crush_2": "gapster_dizzy", "crush_3": "gapster_dizzy"}
    for j in range(4):
        card["victory_%d" % (j + 1)] = "gapster_stand"
    named += [("jump_1", run[1], run), ("jump_2", leap[0], leap), ("jump_3", leap[0], leap),
              ("jump_5", leap[0], leap), ("jump_top", leap[0], leap), ("falling", trouble[1], poses),
              ("blow", row2[2], poses), ("stuck", trouble[0], poses), ("hit", trouble[1], poses),
              ("headhit", trouble[1], poses), ("bodyhit", trouble[1], poses), ("splash", trouble[2], poses),
              ("dazed", dizzy, [dizzy]), ("dazed_head", dizzy, [dizzy]), ("dazed_flat", dizzy, [dizzy]),
              ("crush_1", trouble[0], poses), ("crush_2", dizzy, [dizzy]), ("crush_3", dizzy, [dizzy])]
    named += [("victory_%d" % (j + 1), stand, [stand]) for j in range(4)]

    def sheet_belly(fs):
        ds = [b[2] for b in (belly(f) for f in fs) if b]
        return float(np.median(ds)) if ds else None

    ref = sheet_belly(run)
    px_per_m = float(np.median([f.height for f in run])) / RUN_H_M
    meta = {"art_ppm": ART_PPM, "sprites": {}}
    sb_cache = {}
    FIX = {"jump_2": 1.35, "jump_3": 1.35, "jump_5": 1.35, "jump_top": 1.35,
           "dazed": 1.3, "dazed_head": 1.3, "dazed_flat": 1.3, "crush_2": 1.3, "crush_3": 1.3}     # the big leap picture: as long as Gapster really is
    for name, img, sheet in named:
        key = id(sheet)
        if key not in sb_cache:
            sb_cache[key] = sheet_belly(sheet)
        sb = sb_cache[key]
        k = (ref / sb) * (ART_PPM / px_per_m) * FIX.get(name, 1.0)
        if name == "splash":
            img = img.crop((0, 0, img.width, int(img.height * 0.82)))     # the game draws its own water
        im = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
        b = belly(im)
        if b and abs(b[2] - sb * k) < 0.35 * sb * k:
            anchor = {"x": round(b[0], 1), "y": round(b[1], 1), "on": "belly"}
        else:
            anchor = {"x": round(im.width / 2, 1), "y": float(im.height), "on": "feet"}
        im = finish(im)
        im.save(os.path.join(OUT, name + ".png"))
        os.makedirs(RAW, exist_ok=True)
        im.save(os.path.join(RAW, name + ".png"))       # the skins are painted from the drawn colours
        if name not in card:
            # D138 owner: the same colour depth, light and shadow as the home picture
            paint_form_skin.paint(os.path.join(OUT, name + ".png"), os.path.join(OUT, name + ".png"), 0.5, 1, 1, 0, None, False, HOME_FUR)
        meta["sprites"][name] = {"w": im.width, "h": im.height, "anchor": anchor}
        print(f"{name:10} {im.width:4}x{im.height:<4} anchor {anchor}")
    rb = [(meta["sprites"]["run_%d" % (i + 1)]["h"] - meta["sprites"]["run_%d" % (i + 1)]["anchor"]["y"]) / ART_PPM for i in range(len(run))]
    meta["belly_y_m"] = round(float(np.median(rb)), 3)
    with open(os.path.join(OUT, "sprites.json"), "w") as f:
        json.dump(meta, f, indent=1)
    print("belly height above feet (m):", meta["belly_y_m"])
    # every skin, painted from these frames
    for sk, hue, s_k, v_k, s_add, ears in SKINS:
        d = OUT + "_" + sk
        os.makedirs(d, exist_ok=True)
        for name in meta["sprites"]:
            if name in card:
                # the same clean skin picture as home / the game-over card, at this frame's size
                src = Image.open(os.path.join(FORMS, "%s_%s.png" % (card[name], sk))).convert("RGBA")
                w, h = meta["sprites"][name]["w"], meta["sprites"][name]["h"]
                finish(src.resize((w, h), Image.LANCZOS)).save(os.path.join(d, name + ".png"))
                continue
            paint_form_skin.paint(os.path.join(RAW, name + ".png"), os.path.join(d, name + ".png"), hue, s_k, v_k, s_add, None, ears)
            # D139 owner: the same colour depth as this skin on the home picture
            skin_match.match(os.path.join(d, name + ".png"), os.path.join(RAW, name + ".png"),
                             os.path.join(FORMS, "gapster_stand_%s.png" % sk), os.path.join(FORMS, "gapster_stand.png"),
                             os.path.join(d, name + ".png"))
        print("skin", sk, "done")
    # D140 owner: the flying picture was made by hand from the full-size original (art_source/gapster_flying);
    # it is used for the whole jump and is never rebuilt from the small sheet
    import shutil
    FLY = os.path.join(HERE, "..", "art_source", "gapster_flying")
    if os.path.isdir(FLY):
        from make_sprites import belly as _b
        f0 = Image.open(os.path.join(FLY, "flying_normal.png")).convert("RGBA"); bb = _b(f0)
        for n in ("jump_2", "jump_3", "jump_5", "jump_top"):
            meta["sprites"][n] = {"w": f0.width, "h": f0.height, "anchor": {"x": round(bb[0], 1), "y": round(bb[1], 1), "on": "belly"}}
            for sk2 in [""] + [x[0] for x in SKINS]:
                shutil.copy(os.path.join(FLY, "flying_%s.png" % (sk2 or "normal")), os.path.join(OUT + ("_" + sk2 if sk2 else ""), n + ".png"))
        with open(os.path.join(OUT, "sprites.json"), "w") as f:
            json.dump(meta, f, indent=1)
    # D140 owner: the high-quality frames made one by one (tools/hq_frame.py) always win over the sheet versions
    HQD = os.path.join(HERE, "..", "art_source", "gapster_hq")
    if os.path.isdir(os.path.join(HQD, "gapster")):
        from make_sprites import belly as _b2
        for fn in os.listdir(os.path.join(HQD, "gapster")):
            n = fn[:-4]
            im0 = Image.open(os.path.join(HQD, "gapster", fn)).convert("RGBA"); b0 = _b2(im0)
            an = {"x": round(b0[0], 1), "y": round(b0[1], 1), "on": "belly"} if b0 else {"x": im0.width / 2, "y": float(im0.height), "on": "feet"}
            meta["sprites"][n] = {"w": im0.width, "h": im0.height, "anchor": an}
            for sk3 in [""] + ["_" + x[0] for x in SKINS]:
                shutil.copy(os.path.join(HQD, "gapster" + sk3, fn), os.path.join(OUT + sk3, fn))
        with open(os.path.join(OUT, "sprites.json"), "w") as f:
            json.dump(meta, f, indent=1)


if __name__ == "__main__":
    main()
