"""Build the character sprites from the owner's picture sheets (art_source/) into game/art/gappi/.

1. Cut every character out of its sheet (tools/cutout.py: paper, labels, arrows, stone, bricks removed).
2. Put all of them at ONE scale: the galaxy belly has the same size in every picture, so the belly
   diameter sets the scale (the run frames are the reference: run height = RUN_H_M metres).
3. Write sprites.json: for every sprite its file, size, and anchor (belly centre, or the feet for the
   poses where the belly is hidden) in pixels, plus ART_PPM (art pixels per metre).

main.gd draws the sprite whose belly sits on the runner's body centre (feet on the ground when running).
Run:  python3 tools/make_sprites.py
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cutout import components, cut  # noqa: E402

SRC = os.path.join(HERE, "..", "art_source")
OUT = os.path.join(HERE, "..", "game", "art", "gappi")
TMP = os.path.join(OUT, "_tmp.png")
RUN_H_M = 1.05          # a run frame is this tall in the game (metres)
ART_PPM = 128.0         # sprites are stored at this many pixels per metre (close to the size on screen: smoother)


def blobs(name, crop=None, min_size=4000, min_h=150, by_x=False):
    path = os.path.join(SRC, name)
    if crop:
        Image.open(path).convert("RGB").crop(crop).save(TMP)
        path = TMP
    out, keep = cut(path)
    lab, sizes = components(keep)
    res = []
    for k, s in sizes.items():
        if s < min_size:
            continue
        ys, xs = np.nonzero(lab == k)
        if ys.max() - ys.min() < min_h:
            continue
        a = np.array(out)
        a[..., 3] = np.where(lab == k, a[..., 3], 0)
        res.append((ys.min(), xs.min(), Image.fromarray(a).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))))
    res.sort(key=lambda t: t[1] if by_x else (t[0] // 150, t[1]))
    return [r[2] for r in res]


def belly(img):
    """centre (x, y) and diameter of the galaxy belly, or None"""
    a = np.asarray(img).astype(int)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    m = (al > 200) & (b > r + 35) & (b > g + 15) & (a[..., :3].max(2) < 215)
    lab, sizes = components(m)
    if not sizes:
        return None
    k = max(sizes, key=sizes.get)
    if sizes[k] < 150:
        return None
    ys, xs = np.nonzero(lab == k)
    return float(xs.mean()), float(ys.mean()), float(max(xs.max() - xs.min(), ys.max() - ys.min()))


def degrey(img):
    """remove left-over grey stone / brick bits (the character has no neutral grey)"""
    a = np.array(img).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    grey = (abs(r - g) < 9) & (abs(g - b) < 9) & (a[..., :3].max(2) < 200)
    xs = np.arange(a.shape[1])[None, :]
    grey &= (xs < 0.22 * a.shape[1]) | (xs > 0.78 * a.shape[1])      # only the stone at the sides
    a[..., 3] = np.where(grey, 0, a[..., 3])
    return Image.fromarray(a.astype(np.uint8))


def main():
    os.makedirs(OUT, exist_ok=True)
    groups = []          # (sheet frames, {name: frame}) : one scale per sheet (drawn at the same size)
    run = blobs("run_sheet.webp")
    groups.append((run, {f"run_{i + 1}": f for i, f in enumerate(run)}))
    jump = blobs("jump_sheet.webp", min_size=2000, min_h=100, by_x=True)
    groups.append((jump, {f"jump_{i + 1}": jump[i] for i in (0, 1, 2, 4)}))
    jt = blobs("jump_top.webp", crop=(250, 60, 1200, 580))
    groups.append((jt, {"jump_top": jt[0]}))
    bl = blobs("blow_sheet.webp")
    groups.append((bl, {"blow": bl[1]}))
    tr = blobs("trouble_sheet.webp")
    d = dict(zip(["stuck", "falling", "splash", "hit"], tr))
    d["hit"] = ImageOps.mirror(d["hit"])                       # bounced back off a wall on the right
    groups.append((tr, d))
    vic = blobs("victory_sheet.webp", min_size=2000, min_h=100, by_x=True)
    groups.append((vic, {f"victory_{j + 1}": vic[i] for j, i in enumerate((0, 1, 3, 4))}))   # no air spin
    dz = blobs("dazed_sit.png", min_size=1500, min_h=60)
    groups.append((dz, {"dazed": dz[0]}))
    # the owner's own hit / dazed pictures (one sheet each: same scale inside a pair)
    hh = blobs("headhit.png", min_size=800, min_h=40)[0]
    bh = blobs("bodyhit.png", min_size=800, min_h=40)[0]
    groups.append(([hh, bh], {"headhit": hh, "bodyhit": bh}))
    dh = blobs("dazed_head.png", min_size=800, min_h=40)[0]
    df = blobs("dazed_flat.png", min_size=800, min_h=20)[0]
    groups.append(([dh, df], {"dazed_head": dh, "dazed_flat": df}))

    def sheet_belly(frames):
        ds = [b[2] for b in (belly(f) for f in frames) if b]
        return float(np.median(ds)) if ds else None

    ref = sheet_belly(run)                                        # belly diameter in the run frames
    px_per_m = float(np.median([f.height for f in run])) / RUN_H_M
    meta = {"art_ppm": ART_PPM, "sprites": {}}

    FIX = {"blow": 1.35, "jump_top": 1.25, "headhit": 0.7, "bodyhit": 0.7, "dazed_flat": 0.85, "dazed": 0.8}       # checked by eye with tools/sprite_lineup.py

    def save(name, img, k, use_belly, sheet_b):
        k *= FIX.get(name, 1.0)
        if name in ("stuck", "hit"):
            img = degrey(img)
        if name == "splash":
            img = img.crop((0, 0, img.width, int(img.height * 0.8)))   # the game draws its own water
        im = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
        b = belly(im) if use_belly else None
        if b and sheet_b and abs(b[2] - sheet_b * k) < 0.35 * sheet_b * k:
            anchor = {"x": round(b[0], 1), "y": round(b[1], 1), "on": "belly"}
        else:
            anchor = {"x": round(im.width / 2, 1), "y": float(im.height), "on": "feet"}
        # D91 owner's pick "B" (sharp + clear): same colours, crisper and a little brighter
        rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=2, percent=160, threshold=1))
        rgb = ImageEnhance.Brightness(ImageEnhance.Contrast(rgb).enhance(1.15)).enhance(1.1)
        sharp = rgb.convert("RGBA"); sharp.putalpha(im.getchannel("A")); im = sharp
        im.save(os.path.join(OUT, name + ".png"))
        meta["sprites"][name] = {"w": im.width, "h": im.height, "anchor": anchor}
        print(f"{name:10} {im.width:4}x{im.height:<4} anchor {anchor}")

    for frames, named in groups:
        sb = sheet_belly(frames)
        k = (ref / sb) * (ART_PPM / px_per_m)
        for name, img in named.items():
            save(name, img, k, name != "splash", sb)
    # crushed: no belly to measure: make the flat body about 1.3 m wide
    crush = blobs("crush_sheet.png", min_size=1500, min_h=30)
    flat = blobs("crush_flat.png", min_size=800, min_h=20)[0]
    for name, img in (("crush_1", crush[0]), ("crush_2", crush[1]), ("crush_3", flat)):
        save(name, img, 1.3 * ART_PPM / img.width if name != "crush_1" else 1.0 * ART_PPM / img.width, False, None)
    shield = blobs("shield_portal.png", min_size=1500, min_h=60)[0]
    sh = shield.resize((round(shield.width * 300 / shield.height), 300), Image.LANCZOS)
    sh.save(os.path.join(OUT, "shield.png"))
    meta["sprites"]["shield"] = {"w": sh.width, "h": sh.height, "anchor": {"x": sh.width / 2, "y": sh.height / 2, "on": "centre"}}
    rb = [(meta["sprites"][f"run_{i + 1}"]["h"] - meta["sprites"][f"run_{i + 1}"]["anchor"]["y"]) / ART_PPM for i in range(len(run))]
    meta["belly_y_m"] = round(float(np.median(rb)), 3)
    with open(os.path.join(OUT, "sprites.json"), "w") as f:
        json.dump(meta, f, indent=1)
    if os.path.exists(TMP):
        os.remove(TMP)
    print("belly height above feet (m):", meta["belly_y_m"])


if __name__ == "__main__":
    main()
