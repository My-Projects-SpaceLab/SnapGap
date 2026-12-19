"""D160 owner: fix white / pale spots one area at a time (no global change, no sharpening, natural).
Areas per picture are in tools/fur_fix_areas.json (teal frame pixels). The same areas fit every skin
(the skins are painted from the teal frame, pixel for pixel). Only pale pixels inside an area change,
with a soft edge; crown, eyes, galaxy belly, nose, dark lines and the keep areas never change.
Use: python3 tools/fur_fix_areas.py POSE TEAL.png SKIN.png OUT.png"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from paint_form_skin import rgb_to_hsv, hsv_to_rgb
import fur_even_skin

AREAS = json.load(open(os.path.join(HERE, "fur_fix_areas.json")))


def ellipse(shape, e, soft=1.5):
    cx, cy, rx, ry = e
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    d = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
    return np.clip((1.0 - d) * max(rx, ry) / soft + 0.5, 0, 1)


def fix(pose, teal, skin, dst, strength=0.8):
    cfg = AREAS.get(pose)
    im = np.array(Image.open(skin).convert('RGBA')).astype(float) / 255
    if not cfg:
        Image.open(skin).save(dst); return
    fur, core, blush, crown = fur_even_skin.masks(teal)
    t = np.array(Image.open(teal).convert('RGB')).astype(float) / 255
    th, ts, tv = np.moveaxis(rgb_to_hsv(t), -1, 0)
    rgb, a = im[..., :3], im[..., 3]
    h, s, v = np.moveaxis(rgb_to_hsv(rgb), -1, 0)
    ang = h[core] * 2 * np.pi
    mh = (np.arctan2(np.sin(ang).mean(), np.cos(ang).mean()) / (2 * np.pi)) % 1.0
    ms, mv = np.median(s[core]), np.median(v[core])
    v70 = np.percentile(v[core], 70)
    # never touched: crown, galaxy (on the teal frame), nose / pads (strong pink), dark lines, keep areas
    galaxy = ndimage.binary_dilation((th > 0.58) & (th < 0.86) & (ts > 0.3), iterations=1)
    nose = ((th < 0.08) | (th > 0.9)) & (ts > 0.3)
    protect = crown | galaxy | nose | (tv < 0.35) | (a < 0.5)
    keep = np.zeros(a.shape)
    for e in cfg.get("keep", []):
        keep = np.maximum(keep, ellipse(a.shape, e))
    ok = (~protect) * (1 - keep)
    nh, ns, nv = h.copy(), s.copy(), v.copy()
    for ar in cfg["areas"]:
        m = ellipse(a.shape, ar["e"]) * ok
        # how pale this pixel is (on the skin): lighter and greyer than normal fur
        pale = np.clip((v - mv) / 0.15, 0, 1) * np.clip((ms - s) / max(ms * 0.6, 0.05), 0, 1)
        st = ar.get("strength", strength)
        w = np.clip(pale, 0, 1) * m * st
        if ar["kind"] == "blush":
            # white cheek -> soft natural blush in the skin's own blush colour (the most coloured cheek pixels),
            # strongest in the middle, fading out to the edge (no blotches)
            inner = ellipse(a.shape, ar["e"]) > 0.5
            cand = inner & ok.astype(bool) & (s > ms * 0.3) & (np.abs(((h - mh + 0.5) % 1.0) - 0.5) > 0.08)
            if cand.sum() >= 3:
                ang2 = h[cand] * 2 * np.pi
                bh = (np.arctan2(np.sin(ang2).mean(), np.cos(ang2).mean()) / (2 * np.pi)) % 1.0
            else:
                bh = 0.97
            cx, cy, rx, ry = ar["e"]
            yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
            fall = np.clip(1.0 - np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2), 0, 1) ** 0.8
            wb = fall * ok * st * np.clip((v - mv + 0.05) / 0.12, 0, 1)
            dh = ((bh - h + 0.5) % 1.0) - 0.5
            nh = (h + dh * wb) % 1.0
            ns = ns + (max(0.30, ms * 0.7) - ns) * wb
            nv = nv + (np.minimum(v, max(mv + 0.12, 0.8)) - nv) * wb
        else:
            if ms < 0.12:
                continue                     # Snow: white fur is its colour
            dh = ((mh - h + 0.5) % 1.0) - 0.5
            nh = (nh + dh * w) % 1.0
            nh = np.where((w > 0.01) & (s < 0.08), mh, nh)   # pure white has no hue: give it the fur hue
            lt = ar.get("light", 0.04)       # how much lighter than normal fur this area may stay (muzzle: a bit)
            ns = ns + (ms * (0.85 - lt) - ns) * w
            nv = nv + (np.minimum(v, v70 + lt) - nv) * w
    out = hsv_to_rgb(np.stack([nh, ns, nv], -1))
    Image.fromarray((np.concatenate([np.clip(out, 0, 1), a[..., None]], -1) * 255 + 0.5).astype(np.uint8)).save(dst)


if __name__ == '__main__':
    fix(*sys.argv[1:5])
