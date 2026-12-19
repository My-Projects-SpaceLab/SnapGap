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
    cx, cy, rx, ry = e[:4]
    t = np.radians(e[4]) if len(e) > 4 else 0.0     # tilt in degrees (for long ears)
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    u = (xx - cx) * np.cos(t) + (yy - cy) * np.sin(t)
    w = -(xx - cx) * np.sin(t) + (yy - cy) * np.cos(t)
    d = np.sqrt((u / rx) ** 2 + (w / ry) ** 2)
    return np.clip((1.0 - d) * max(rx, ry) / soft + 0.5, 0, 1)


def fix(pose, teal, skin, dst, strength=0.8):
    cfg = AREAS.get(pose)
    im = np.array(Image.open(skin).convert('RGBA')).astype(float) / 255
    if not cfg:
        Image.open(skin).save(dst); return
    fur, core, blush, _ = fur_even_skin.masks(teal)
    import crown_mask
    cm, glow = crown_mask.crown_mask(teal)
    crown = ndimage.binary_dilation(cm | glow, iterations=3)      # only the crown and just around it
    t = np.array(Image.open(teal).convert('RGB')).astype(float) / 255
    th, ts, tv = np.moveaxis(rgb_to_hsv(t), -1, 0)
    rgb, a = im[..., :3], im[..., 3]
    h, s, v = np.moveaxis(rgb_to_hsv(rgb), -1, 0)
    ang = h[core] * 2 * np.pi
    mh = (np.arctan2(np.sin(ang).mean(), np.cos(ang).mean()) / (2 * np.pi)) % 1.0
    ms, mv = np.median(s[core]), np.median(v[core])
    v70 = np.percentile(v[core], 70)
    # never touched: crown, galaxy (on the teal frame), nose / pads (strong pink), dark lines, keep areas
    galaxy = (th > 0.58) & (th < 0.86) & (ts > 0.3)
    lab, n = ndimage.label(galaxy)
    if n:      # only the big galaxy belly (and the blow's swirl), not small lavender blush spots
        sz = ndimage.sum(galaxy, lab, range(1, n + 1))
        galaxy = np.isin(lab, [i + 1 for i in range(n) if sz[i] >= 150])
    galaxy = ndimage.binary_dilation(galaxy, iterations=1)
    nose = ((th < 0.08) | (th > 0.9)) & (ts > 0.3)
    pinkish = ndimage.binary_dilation(((th < 0.1) | (th > 0.8)) & (ts > 0.1), iterations=1)   # inner ears, pads, nose
    protect = crown | galaxy | nose | pinkish | (tv < 0.35) | (a < 0.5)
    keep = np.zeros(a.shape)
    for e in cfg.get("keep", []):
        keep = np.maximum(keep, ellipse(a.shape, e))
    ok = (~protect) * (1 - keep)
    nh, ns, nv = h.copy(), s.copy(), v.copy()
    for ar in cfg["areas"]:
        m = ellipse(a.shape, ar["e"], ar.get("soft", 1.5)) * ok
        # how pale this pixel is (on the skin): lighter and greyer than normal fur
        pale = np.clip((v - mv) / 0.15, 0, 1) * np.clip((ms - s) / max(ms * 0.6, 0.05), 0, 1)
        st = ar.get("strength", strength)
        w = np.clip(pale, 0, 1) * m * st
        if ar["kind"] == "cover":
            # owner: no blush / white / odd colour here: plain fur in the colour of the fur right around it;
            # the fur texture (small light / dark changes) stays
            cx, cy, rx, ry = ar["e"][:4]
            free = ~(crown | galaxy | (tv < 0.35) | (a < 0.5))
            ringm = (ellipse(a.shape, [cx, cy, rx * 1.8, ry * 1.8] + list(ar["e"][4:]), 1.0) > 0.5) & (ellipse(a.shape, ar["e"], 1.0) < 0.5) & free
            ringm &= (np.abs(((h - mh + 0.5) % 1.0) - 0.5) < 0.06) | (ms < 0.12)
            if ringm.sum() < 8:
                continue
            ang2 = h[ringm] * 2 * np.pi
            rh = (np.arctan2(np.sin(ang2).mean(), np.cos(ang2).mean()) / (2 * np.pi)) % 1.0
            rs, rv = np.median(s[ringm]), np.median(v[ringm])
            mc = ellipse(a.shape, ar["e"], ar.get("soft", 4.0)) * free * (1 - keep)
            inside = mc > 0.5
            vin = np.median(v[inside]) if inside.any() else rv
            # its own light and shade stay; the whole spot moves only part of the way to the fur around it
            target_v = v - (vin - rv) * ar.get("dark", 0.5)
            wc = mc * ar.get("strength", 1.0)
            nh = (nh + (((rh - nh + 0.5) % 1.0) - 0.5) * wc) % 1.0
            nh = np.where((wc > 0.01) & (s < 0.08), rh, nh)
            ns = ns + (rs - ns) * wc
            # owner: no smooth painted look: the fur strands are copied from real fur next to the spot
            yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
            furlike = free & (np.abs(((h - mh + 0.5) % 1.0) - 0.5) < 0.06) | (free & (ms < 0.12))
            best, bo = -1, None
            for ang_d in range(0, 360, 30):
                for k in (1.4, 1.8, 2.3):
                    dx = int(round(np.cos(np.radians(ang_d)) * rx * k)); dy = int(round(np.sin(np.radians(ang_d)) * ry * k))
                    sy, sx = np.clip(yy + dy, 0, a.shape[0] - 1), np.clip(xx + dx, 0, a.shape[1] - 1)
                    score = furlike[sy, sx][inside].mean() if inside.any() else 0
                    if score > best:
                        best, bo = score, (sy, sx)
            if bo is not None and best > 0.6:
                sy, sx = bo
                hp = v - ndimage.gaussian_filter(v, 1.5)            # fine fur detail of the whole picture
                tex = hp[sy, sx] * ar.get("fur", 1.0)
                target_v = ndimage.gaussian_filter(target_v, 1.5) + tex
            nv = nv + (np.clip(target_v, 0, 1) - nv) * wc
            continue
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
            cx, cy, rx, ry = ar["e"][:4]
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
            dh = ((mh - nh + 0.5) % 1.0) - 0.5
            nh = (nh + dh * w) % 1.0
            nh = np.where((w > 0.01) & (s < 0.08), mh, nh)   # pure white has no hue: give it the fur hue
            lt = ar.get("light", 0.04)       # how much lighter than normal fur this area may stay (muzzle: a bit)
            ns = ns + (ms * (0.85 - lt) - ns) * w
            nv = nv + (np.minimum(v, v70 + lt) - nv) * w
    out = hsv_to_rgb(np.stack([nh, ns, nv], -1))
    # white cut marks: filled in from the fur around them (no colour guess)
    marks = [ar for ar in cfg["areas"] if ar["kind"] == "mark"]
    if marks:
        import cv2
        _, (iy, ix) = ndimage.distance_transform_edt(a < 0.5, return_indices=True)
        base = out[iy, ix]                                    # transparent pixels take the nearest fur colour
        mk = np.zeros(a.shape, bool)
        for ar in marks:
            mk |= (ellipse(a.shape, ar["e"], 1.0) > 0.5) & (v > 0.75) & (s < 0.3) & (a > 0.3) & (keep < 0.5)
        mk = ndimage.binary_dilation(mk, iterations=1) & (a > 0.3)
        u8 = (np.clip(base, 0, 1) * 255 + 0.5).astype(np.uint8)
        fill = cv2.inpaint(u8, mk.astype(np.uint8) * 255, 3, cv2.INPAINT_TELEA).astype(float) / 255
        out = np.where(mk[..., None], fill, out)
    Image.fromarray((np.concatenate([np.clip(out, 0, 1), a[..., None]], -1) * 255 + 0.5).astype(np.uint8)).save(dst)


if __name__ == '__main__':
    fix(*sys.argv[1:5])
