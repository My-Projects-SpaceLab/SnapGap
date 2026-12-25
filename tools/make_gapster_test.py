"""D160 test: the new Gapster into its own folder game/art/gappi/gapster_v2/ (teal only), so it can be
compared in the game with the old one (dev key V). The old set in game/art/gappi/gapster/ is not touched.

Frames: new pictures for run / jump / victory / blow; the tucked run slots (run_2, 7, 8) use the upright
pictures tilted 8 degrees forward. Poses with no new picture (stuck, hit, splash, dazed, crush, falling)
use the old pictures with the light patches removed (fur_even), scaled 2x.
Colour: matched to today's Gapster, then fur_even (no light belly ring / white cheeks).

Use:  python3 tools/make_gapster_test.py   (needs archive/cleanup_d181/art_source/gapster_hd_v2/raw/, made by make_gapster_v2.py)
"""
import json, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_sprites import belly
import paint_form_skin, fur_even

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
RAW = os.path.join(ROOT, "archive", "cleanup_d181", "art_source", "gapster_hd_v2", "raw")      # cut + scaled at EYE 0.187 m, 256 px/m
OLD = os.path.join(ROOT, "game", "art", "gappi", "gapster")
OUT = os.path.join(ROOT, "game", "art", "gappi", "gapster_v2")
FORMS = os.path.join(ROOT, "game", "art", "forms")
ART_PPM = 256.0
SIZE = 1.14            # raw was made at eye 0.187 m; 0.213 m matches today's Gapster size
TILT = 8.0             # degrees forward for the tucked run slots
NEW = {
    "run_1": ("p47", 0), "run_2": ("p48", TILT), "run_3": ("p58", 0), "run_4": ("p50", 0),
    "run_5": ("p47", 0), "run_6": ("p49", 0), "run_7": ("p48", TILT), "run_8": ("p49", TILT),
    "jump_1": ("p54", 0), "jump_2": ("p51", 0), "jump_3": ("p55", 0), "jump_top": ("p52", 0), "jump_5": ("p53", 0),
    "victory_1": ("p57", 0), "victory_2": ("p56", 0), "victory_3": ("p56", 0), "victory_4": ("p57", 0),
    "blow": ("blow", 0),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.join(OUT, "_tmp.png")
    home = paint_form_skin.fur_values(os.path.join(FORMS, "gapster_stand.png"))
    old_meta = json.load(open(os.path.join(OLD, "sprites.json")))
    meta = {"art_ppm": ART_PPM, "sprites": {}}
    for name, (src, tilt) in NEW.items():
        im = Image.open(os.path.join(RAW, src + ".png")).convert("RGBA")
        im = im.resize((round(im.width * SIZE), round(im.height * SIZE)), Image.LANCZOS)
        im.save(tmp)
        paint_form_skin.paint(tmp, tmp, 0.5, 1, 1, 0, None, False, home)
        fur_even.even(tmp, tmp)
        im = Image.open(tmp).convert("RGBA")
        if tilt:
            im = im.rotate(-tilt, resample=Image.BICUBIC, expand=True)
            im = im.crop(im.getbbox())
        dst = os.path.join(OUT, name + ".png")
        im.save(dst)
        b = belly(im)
        if b and (name != "blow" or b[0] < im.width * 0.5):
            anchor = {"x": round(b[0], 1), "y": round(b[1], 1), "on": "belly"}
        else:
            anchor = {"x": round(im.width * 0.5, 1), "y": float(im.height), "on": "feet"}
        meta["sprites"][name] = {"w": im.width, "h": im.height, "anchor": anchor}
        print(f"{name:10} {src:5} {im.width}x{im.height} {anchor}")
    up = ART_PPM / float(old_meta["art_ppm"])
    for name, m in old_meta["sprites"].items():
        if name in meta["sprites"]:
            continue
        fur_even.even(os.path.join(OLD, name + ".png"), tmp)
        o = Image.open(tmp).convert("RGBA")
        o.resize((round(o.width * up), round(o.height * up)), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
        meta["sprites"][name] = {"w": round(m["w"] * up), "h": round(m["h"] * up),
                                 "anchor": {"x": round(m["anchor"]["x"] * up, 1), "y": round(m["anchor"]["y"] * up, 1), "on": m["anchor"]["on"]}}
    os.remove(tmp)
    rb = [(meta["sprites"]["run_%d" % i]["h"] - meta["sprites"]["run_%d" % i]["anchor"]["y"]) / ART_PPM for i in range(1, 9)]
    meta["belly_y_m"] = round(float(np.median(rb)), 3)
    json.dump(meta, open(os.path.join(OUT, "sprites.json"), "w"), indent=1)
    print("belly above feet (m):", meta["belly_y_m"], " old:", old_meta["belly_y_m"])


if __name__ == "__main__":
    main()
